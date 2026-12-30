import 'package:flutter/material.dart';

/// Memory-efficient network image widget for feed cards and article views.
///
/// Automatically scales decoded bitmap dimensions via [cacheWidth] so large
/// remote hero photos do not consume unnecessary RAM on Android devices, and
/// gracefully handles broken or unreachable URLs without throwing uncaught
/// image exceptions.
class ArticleNetworkImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double? logicalCacheWidth;
  final Widget? errorWidget;
  final bool showLoadingIndicator;

  const ArticleNetworkImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.logicalCacheWidth,
    this.errorWidget,
    this.showLoadingIndicator = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final double? targetLogicalWidth = logicalCacheWidth ??
        (width != null && width!.isFinite ? width : null);
    final int? cacheWidth = targetLogicalWidth != null
        ? (targetLogicalWidth * dpr).round().clamp(64, 1600)
        : null;

    return Image.network(
      imageUrl,
      width: width,
      height: height,
      fit: fit,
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
      loadingBuilder: showLoadingIndicator
          ? (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                height: height ?? 220,
                width: width ?? double.infinity,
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
        if (errorWidget != null) return errorWidget!;
        return Container(
          width: width,
          height: height,
          color: colorScheme.surfaceContainerHighest,
          child: Icon(
            Icons.image_not_supported_outlined,
            color: colorScheme.outline,
            size: 24,
          ),
        );
      },
    );
  }
}
