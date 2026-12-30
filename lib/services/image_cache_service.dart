import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../core/http_client.dart';
import 'article_extractor_service.dart';

/// Persistent disk image cache for offline-first reading.
///
/// Uses a bounded [CacheManager] (max 400 images / 14-day stale window) so
/// viewed and pre-cached images remain available across cold offline launches
/// without growing storage unboundedly.
class ImageCacheService {
  static const String cacheKey = 'broadsheet_article_images';
  static const int maxCacheObjects = 400;
  static const Duration stalePeriod = Duration(days: 14);
  static const Map<String, String> imageHeaders = {
    'User-Agent': browserUserAgent,
  };

  static final RegExp _markdownImageRegex = RegExp(
    r'!\[[^\]]*\]\((https?://[^)\s]+)\)',
  );

  static CacheManager? _instance;

  /// Lazily initialized bounded [CacheManager] instance.
  static CacheManager get cacheManager =>
      _instance ??= CacheManager(
        Config(
          cacheKey,
          stalePeriod: stalePeriod,
          maxNrOfCacheObjects: maxCacheObjects,
        ),
      );

  /// Extracts unique valid HTTP/HTTPS image URLs from Markdown content.
  static List<String> extractMarkdownImageUrls(
    String markdown, {
    int maxCount = 6,
  }) {
    if (markdown.isEmpty || maxCount <= 0) return const [];
    final seen = <String>{};
    final urls = <String>[];
    for (final match in _markdownImageRegex.allMatches(markdown)) {
      final url = match.group(1)?.trim() ?? '';
      if (url.isNotEmpty &&
          ArticleExtractorService.isValidHttpUrl(url) &&
          seen.add(url)) {
        urls.add(url);
        if (urls.length >= maxCount) break;
      }
    }
    return urls;
  }

  /// Downloads and caches [urls] to disk in the background with bounded
  /// concurrency, skipping any images already cached locally.
  static Future<void> precacheUrls(
    Iterable<String> urls, {
    int concurrency = 4,
    int maxUrls = 60,
    BaseCacheManager? manager,
    bool Function()? shouldContinue,
  }) async {
    final targetManager = manager ?? cacheManager;
    final uniqueUrls = <String>[];
    final seen = <String>{};

    for (final raw in urls) {
      final url = raw.trim();
      if (url.isEmpty ||
          !ArticleExtractorService.isValidHttpUrl(url) ||
          !seen.add(url)) {
        continue;
      }
      uniqueUrls.add(url);
      if (uniqueUrls.length >= maxUrls) break;
    }

    if (uniqueUrls.isEmpty) return;

    int nextIndex = 0;

    Future<void> worker() async {
      while (true) {
        if (shouldContinue != null && !shouldContinue()) break;
        final current = nextIndex;
        if (current >= uniqueUrls.length) break;
        nextIndex++;

        final url = uniqueUrls[current];
        try {
          final cached = await targetManager.getFileFromCache(url);
          if (cached != null) continue;

          await targetManager
              .downloadFile(url, authHeaders: imageHeaders)
              .timeout(const Duration(seconds: 8));
        } catch (e) {
          debugPrint('Image pre-cache skipped for $url: $e');
        }
      }
    }

    final workerCount = concurrency < uniqueUrls.length
        ? concurrency
        : uniqueUrls.length;
    await Future.wait(List.generate(workerCount, (_) => worker()));
  }

  /// Clears both the persistent disk image cache and Flutter's in-memory image cache.
  static Future<void> clearCache({BaseCacheManager? manager}) async {
    final targetManager = manager ?? cacheManager;
    await targetManager.emptyCache();
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  }
}
