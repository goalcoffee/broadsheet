import 'package:flutter/material.dart';

/// Memory-efficient network image widget for feed cards and article views.
///
/// Automatically scales decoded bitmap dimensions via [cacheWidth] so large
/// remote hero photos do not consume unnecessary RAM on Android devices.
///
/// When [onError] is provided, failed loads notify the parent layout after the
/// current frame so the card can adapt to a clean text-only design instead of
/// displaying a broken-image placeholder.
class ArticleNetworkImage extends StatefulWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double? logicalCacheWidth;
  final Widget? errorWidget;
  final VoidCallback? onError;
  final bool showLoadingIndicator;
  final bool dimInDarkMode;

  const ArticleNetworkImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.logicalCacheWidth,
    this.errorWidget,
    this.onError,
    this.showLoadingIndicator = false,
    this.dimInDarkMode = false,
  });

  @override
  State<ArticleNetworkImage> createState() => _ArticleNetworkImageState();
}

class _ArticleNetworkImageState extends State<ArticleNetworkImage> {
  bool _notifiedError = false;

  @override
  void didUpdateWidget(covariant ArticleNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _notifiedError = false;
    }
  }

  void _handleError() {
    if (_notifiedError || widget.onError == null) return;
    _notifiedError = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onError?.call();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final double? targetLogicalWidth =
        widget.logicalCacheWidth ??
        (widget.width != null && widget.width!.isFinite ? widget.width : null);
    final int? cacheWidth = targetLogicalWidth != null
        ? (targetLogicalWidth * dpr).round().clamp(64, 1600)
        : null;

    Widget image = Image.network(
      widget.imageUrl,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      cacheWidth: cacheWidth,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded) return child;
        return AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: child,
        );
      },
      loadingBuilder: widget.showLoadingIndicator
          ? (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                height: widget.height ?? 220,
                width: widget.width ?? double.infinity,
                color: colorScheme.surfaceContainerHighest,
                child: Center(
                  child: CircularProgressIndicator(
                    value: loadingProgress.expectedTotalBytes != null
                        ? loadingProgress.cumulativeBytesLoaded /
                              (loadingProgress.expectedTotalBytes ?? 1)
                        : null,
                  ),
                ),
              );
            }
          : null,
      errorBuilder: (context, error, stackTrace) {
        _handleError();
        if (widget.errorWidget != null) return widget.errorWidget!;
        return const SizedBox.shrink();
      },
    );

    if (widget.dimInDarkMode && theme.brightness == Brightness.dark) {
      image = ColorFiltered(
        colorFilter: ColorFilter.mode(
          Colors.black.withValues(alpha: 0.12),
          BlendMode.darken,
        ),
        child: image,
      );
    }

    return image;
  }
}
