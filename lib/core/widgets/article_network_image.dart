import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../../services/image_cache_service.dart';

/// Disk-cached, memory-efficient network image widget for feed cards and
/// article views.
///
/// Images are persisted in [ImageCacheService.cacheManager] so viewed and
/// pre-cached photos remain available when the app launches offline, while
/// decoded GPU/RAM bitmaps are scaled via [memCacheWidth].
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
  final BaseCacheManager? cacheManager;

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
    this.cacheManager,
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
    final int? memCacheWidth = targetLogicalWidth != null
        ? (targetLogicalWidth * dpr).round().clamp(64, 1600)
        : null;

    Widget image = CachedNetworkImage(
      imageUrl: widget.imageUrl,
      cacheManager: widget.cacheManager ?? ImageCacheService.cacheManager,
      httpHeaders: ImageCacheService.imageHeaders,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      memCacheWidth: memCacheWidth,
      fadeInDuration: const Duration(milliseconds: 180),
      fadeOutDuration: const Duration(milliseconds: 120),
      placeholder: widget.showLoadingIndicator
          ? null
          : (context, url) => const SizedBox.shrink(),
      progressIndicatorBuilder: widget.showLoadingIndicator
          ? (context, url, progress) => Container(
              height: widget.height ?? 220,
              width: widget.width ?? double.infinity,
              color: colorScheme.surfaceContainerHighest,
              child: Center(
                child: CircularProgressIndicator(value: progress.progress),
              ),
            )
          : null,
      errorWidget: (context, url, error) {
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
