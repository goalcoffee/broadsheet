import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:webfeed_plus/webfeed_plus.dart';

import '../../core/http_client.dart';
import '../../core/theme.dart';
import '../../models/feed_item.dart';
import '../../models/feed_source.dart';
import '../../services/article_extractor_service.dart';
import '../../services/image_cache_service.dart';
import '../../services/storage_boxes.dart';
import 'feed_parser_helper.dart';
import 'opml_helper.dart';

class LibraryNotifier extends Notifier<List<FeedSource>> {
  List<String> _categoryOrder = [];
  Map<String, String> _categoryLayouts = {};

  List<String> get categoryOrder => List.unmodifiable(_categoryOrder);
  Map<String, String> get categoryLayouts => Map.unmodifiable(_categoryLayouts);

  @override
  List<FeedSource> build() {
    final feedsBox = StorageBoxes.feeds;
    final settingsBox = StorageBoxes.settings;

    final savedOrder = settingsBox.get('category_order');
    if (savedOrder is List) {
      _categoryOrder = List<String>.from(savedOrder);
    }

    final savedLayouts = settingsBox.get('category_layouts');
    if (savedLayouts is Map) {
      _categoryLayouts = Map<String, String>.from(savedLayouts);
    }

    if (feedsBox.isEmpty) {
      final defaultFeeds = [
        FeedSource(
          id: '1',
          url: 'https://www.theguardian.com/world/rss',
          title: 'The Guardian - World News',
          category: 'World News',
        ),
        FeedSource(
          id: '2',
          url: 'https://news.google.com/rss/search?q=site:reuters.com/world',
          title: 'Reuters - World News',
          category: 'World News',
        ),
        FeedSource(
          id: '3',
          url: 'https://www.aljazeera.com/xml/rss/all.xml',
          title: 'Al Jazeera',
          category: 'World News',
        ),
      ];
      feedsBox.putAll({for (final f in defaultFeeds) f.id: f.toJson()});
      _syncCategories(defaultFeeds);
      return defaultFeeds;
    }

    final loaded = feedsBox.values
        .map((e) => FeedSource.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    _syncCategories(loaded);
    return loaded;
  }

  void _syncCategories(List<FeedSource> feeds) {
    final activeCategories = feeds.map((f) => f.category).toSet();

    _categoryOrder.removeWhere((cat) => !activeCategories.contains(cat));

    for (final cat in activeCategories) {
      if (!_categoryOrder.contains(cat)) {
        _categoryOrder.add(cat);
      }
      _categoryLayouts.putIfAbsent(cat, () => 'Broadsheet');
    }
    _saveSettings();
  }

  Future<void> _saveSettings() async {
    final settingsBox = StorageBoxes.settings;
    await settingsBox.putAll({
      'category_order': _categoryOrder,
      'category_layouts': _categoryLayouts,
    });
  }

  String getLayoutForCategory(String category) {
    return _categoryLayouts[category] ?? 'Broadsheet';
  }

  Future<void> updateCategoryLayout(String category, String layout) async {
    _categoryLayouts[category] = layout;
    await _saveSettings();
    ref.notifyListeners();
  }

  /// Reorders categories using an already-adjusted [newIndex] (e.g. from
  /// `ReorderableListView.onReorderItem`).
  Future<void> reorderCategories(int oldIndex, int newIndex) async {
    if (oldIndex < 0 ||
        oldIndex >= _categoryOrder.length ||
        newIndex < 0 ||
        newIndex >= _categoryOrder.length ||
        oldIndex == newIndex) {
      return;
    }
    final item = _categoryOrder.removeAt(oldIndex);
    _categoryOrder.insert(newIndex, item);
    await _saveSettings();
    ref.notifyListeners();
  }

  Future<void> updateFeed(
    String id,
    String newTitle,
    String newUrl,
    String newCategory, {
    ReadingMode readingMode = ReadingMode.feed,
  }) async {
    final index = state.indexWhere((f) => f.id == id);
    if (index == -1) return;

    final updatedFeed = state[index].copyWith(
      title: newTitle,
      url: newUrl,
      category: newCategory,
      readingMode: readingMode,
    );
    await StorageBoxes.feeds.put(id, updatedFeed.toJson());
    state = [
      for (int i = 0; i < state.length; i++)
        if (i == index) updatedFeed else state[i],
    ];
    _syncCategories(state);
  }

  Future<void> addFeed(
    String title,
    String url,
    String category, {
    ReadingMode readingMode = ReadingMode.feed,
  }) async {
    final newFeed = FeedSource(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      url: url,
      title: title,
      category: category,
      readingMode: readingMode,
    );
    await StorageBoxes.feeds.put(newFeed.id, newFeed.toJson());
    state = [...state, newFeed];
    _syncCategories(state);
  }

  Future<void> deleteFeed(String id) async {
    final feedToDelete = state.where((f) => f.id == id).firstOrNull;
    await StorageBoxes.feeds.delete(id);
    state = state.where((f) => f.id != id).toList();
    _syncCategories(state);

    // Purge cached articles belonging only to the removed feed.
    if (feedToDelete != null) {
      final articleBox = StorageBoxes.articles;
      final remainingUrls = state.map((f) => f.url).toSet();
      if (!remainingUrls.contains(feedToDelete.url)) {
        final keysToDelete = <dynamic>[];
        for (final key in articleBox.keys) {
          final raw = articleBox.get(key);
          if (raw is Map && raw['feedUrl'] == feedToDelete.url) {
            keysToDelete.add(key);
          }
        }
        if (keysToDelete.isNotEmpty) {
          await articleBox.deleteAll(keysToDelete);
        }
      }
    }
  }

  /// Exports current subscriptions, category order, and category layouts to an
  /// OPML 2.0 file saved to local storage.
  Future<bool> exportOpml() async {
    try {
      final opmlContent = OpmlHelper.exportToOpml(
        state,
        categoryOrder: _categoryOrder,
        categoryLayouts: _categoryLayouts,
      );

      final Uri? outputFile = await FilePicker.saveFile(
        dialogTitle: 'Export OPML Subscriptions',
        fileName: 'broadsheet_subscriptions.opml',
        bytes: utf8.encode(opmlContent),
      );

      return outputFile != null;
    } catch (e) {
      debugPrint('OPML Export Error: $e');
      return false;
    }
  }

  /// Imports subscriptions from a selected OPML file, restoring category order,
  /// layout preferences, and per-feed reading modes when present.
  Future<int> importOpml() async {
    try {
      final List<PlatformFile> result = await FilePicker.pickFiles(
        type: FileType.any,
      );

      if (result.isEmpty) return 0;

      final PlatformFile file = result.first;
      String? xmlString;

      if (file.path != null) {
        xmlString = await File(file.path!).readAsString();
      } else {
        final bytes = await file.readAsBytes();
        if (bytes.isNotEmpty) {
          xmlString = utf8.decode(bytes, allowMalformed: true);
        }
      }

      if (xmlString == null || xmlString.isEmpty) return 0;

      final imported = OpmlHelper.importDetailedFromOpml(xmlString);
      if (imported.feeds.isEmpty) return 0;

      final existingUrls = state.map((f) => f.url).toSet();
      final feedsToAdd = <FeedSource>[];
      final entriesToPut = <String, Map<String, dynamic>>{};

      for (final feed in imported.feeds) {
        if (existingUrls.add(feed.url)) {
          feedsToAdd.add(feed);
          entriesToPut[feed.id] = feed.toJson();
        }
      }

      // Apply imported category layout preferences for valid layouts.
      for (final entry in imported.categoryLayouts.entries) {
        if (OpmlHelper.validLayouts.contains(entry.value)) {
          _categoryLayouts[entry.key] = entry.value;
        }
      }

      // Merge imported category order while keeping unrelated local categories.
      if (imported.categoryOrder.isNotEmpty) {
        final importedSet = imported.categoryOrder.toSet();
        final remainingLocal = _categoryOrder
            .where((cat) => !importedSet.contains(cat))
            .toList();
        _categoryOrder = [...remainingLocal, ...imported.categoryOrder];
      }

      if (feedsToAdd.isNotEmpty) {
        await StorageBoxes.feeds.putAll(entriesToPut);
        state = [...state, ...feedsToAdd];
      }

      _syncCategories(state);
      ref.notifyListeners();

      return feedsToAdd.length;
    } catch (e) {
      debugPrint('OPML Import Error: $e');
      return -1;
    }
  }
}

final libraryProvider = NotifierProvider<LibraryNotifier, List<FeedSource>>(
  LibraryNotifier.new,
);

/// Ordered list of active categories derived from [libraryProvider].
final orderedCategoriesProvider = Provider<List<String>>((ref) {
  final feeds = ref.watch(libraryProvider);
  final savedOrder = ref.read(libraryProvider.notifier).categoryOrder;
  final activeCategories = feeds.map((f) => f.category).toSet();

  return [
    for (final cat in savedOrder)
      if (activeCategories.contains(cat)) cat,
    for (final cat in activeCategories)
      if (!savedOrder.contains(cat)) cat,
  ];
});

class RefreshNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setRefreshing(bool value) => state = value;
}

final isRefreshingProvider = NotifierProvider<RefreshNotifier, bool>(
  RefreshNotifier.new,
);

class ArticlesNotifier extends AsyncNotifier<List<FeedItem>> {
  static const int _maxFeedConcurrency = 5;
  static const int _maxReaderConcurrency = 3;
  static const int _maxReaderPrecachePerSync = 15;
  static const int _maxCachedArticles = 500;

  bool _isSyncing = false;
  int _syncGeneration = 0;

  @override
  Future<List<FeedItem>> build() async {
    final feeds = ref.watch(libraryProvider);
    final cachedArticles = _loadFromCache(feeds);

    if (cachedArticles.isNotEmpty) {
      Future.microtask(_refreshInBackground);
      return cachedArticles;
    }

    if (feeds.isEmpty) return const [];
    return _fetchAndCacheArticles();
  }

  List<FeedItem> _loadFromCache(List<FeedSource> activeFeeds) {
    final articleBox = StorageBoxes.articles;
    final activeUrls = activeFeeds.map((f) => f.url).toSet();
    final feedByUrl = {for (final f in activeFeeds) f.url: f};

    final items = <FeedItem>[];
    for (final raw in articleBox.values) {
      if (raw is! Map) continue;
      final item = FeedItem.fromJson(Map<String, dynamic>.from(raw));
      // Only show articles belonging to currently subscribed feeds.
      if (activeUrls.isNotEmpty && !activeUrls.contains(item.feedUrl)) {
        continue;
      }
      final currentFeed = feedByUrl[item.feedUrl];
      if (currentFeed != null &&
          (item.category != currentFeed.category ||
              item.feed != currentFeed.title)) {
        items.add(
          item.copyWith(
            category: currentFeed.category,
            feed: currentFeed.title,
          ),
        );
      } else {
        items.add(item);
      }
    }

    items.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    return items;
  }

  Future<void> _refreshInBackground() async {
    try {
      final freshArticles = await _fetchAndCacheArticles();
      if (freshArticles.isNotEmpty) {
        state = AsyncValue.data(freshArticles);
      }
    } catch (e) {
      debugPrint('Background sync error: $e');
    }
  }

  Future<int> refreshArticles() async {
    try {
      final freshArticles = await _fetchAndCacheArticles();
      state = AsyncValue.data(freshArticles);
      return freshArticles.length;
    } catch (e) {
      debugPrint('Manual refresh error: $e');
      return 0;
    }
  }

  /// Persists on-demand extracted readability Markdown into local cache and
  /// updates in-memory state so future opens work offline instantly.
  Future<void> cacheReadabilityBody(String articleId, String markdown) async {
    if (markdown.isEmpty) return;

    final articleBox = StorageBoxes.articles;
    final existingRaw = articleBox.get(articleId);
    if (existingRaw is Map) {
      final updated = FeedItem.fromJson(
        Map<String, dynamic>.from(existingRaw),
      ).copyWith(cachedReadabilityBody: markdown);
      await articleBox.put(articleId, updated.toJson());
    }

    final current = state.value;
    if (current != null) {
      final index = current.indexWhere((a) => a.id == articleId);
      if (index != -1) {
        final updatedList = [...current];
        updatedList[index] = updatedList[index].copyWith(
          cachedReadabilityBody: markdown,
        );
        state = AsyncValue.data(updatedList);
      }
    }

    if (ref.read(precacheImagesForOfflineProvider)) {
      final inlineUrls = ImageCacheService.extractMarkdownImageUrls(markdown);
      if (inlineUrls.isNotEmpty) {
        unawaited(ImageCacheService.precacheUrls(inlineUrls));
      }
    }
  }

  Future<List<FeedItem>> _fetchAndCacheArticles() async {
    if (_isSyncing) {
      return state.value ?? _loadFromCache(ref.read(libraryProvider));
    }

    _isSyncing = true;
    final generation = ++_syncGeneration;
    ref.read(isRefreshingProvider.notifier).setRefreshing(true);

    try {
      final feeds = ref.read(libraryProvider);
      if (feeds.isEmpty) return const [];

      final articleBox = StorageBoxes.articles;
      final client = ref.read(httpClientProvider);

      // Build lookup map of existing cached items so we preserve cached
      // readability bodies and fallback dates without repeated Hive reads.
      final existingItems = <String, FeedItem>{};
      for (final raw in articleBox.values) {
        if (raw is Map) {
          final item = FeedItem.fromJson(Map<String, dynamic>.from(raw));
          existingItems[item.id] = item;
        }
      }

      // STAGE 1: Fetch and parse all feeds concurrently with bounded parallelism.
      final fetchedBatches = await _runPooled<FeedSource, List<FeedItem>>(
        feeds,
        concurrency: _maxFeedConcurrency,
        task: (feedSource) => _fetchSingleFeed(
          client,
          feedSource,
          existingItems,
        ),
      );

      final Map<String, Map<String, dynamic>> toPersist = {};
      for (final batch in fetchedBatches) {
        for (final item in batch) {
          toPersist[item.id] = item.toJson();
        }
      }

      if (toPersist.isNotEmpty) {
        await articleBox.putAll(toPersist);
      }

      // Prune orphaned / excess cached articles so storage stays bounded.
      await _pruneArticleCache(feeds);

      final mergedArticles = _loadFromCache(feeds);

      // STAGE 2: Pre-cache readability content and offline images in the
      // background without blocking the UI or pull-to-refresh indicator.
      unawaited(_precacheReaderArticles(feeds, mergedArticles, generation));
      if (ref.read(precacheImagesForOfflineProvider)) {
        unawaited(_precacheArticleImages(mergedArticles, generation));
      }

      return mergedArticles;
    } finally {
      _isSyncing = false;
      ref.read(isRefreshingProvider.notifier).setRefreshing(false);
    }
  }

  Future<List<FeedItem>> _fetchSingleFeed(
    http.Client client,
    FeedSource feedSource,
    Map<String, FeedItem> existingItems,
  ) async {
    try {
      final response = await fetchFeedString(client, feedSource.url);
      final bodyString = utf8
          .decode(response.bodyBytes, allowMalformed: true)
          .trim();

      if (bodyString.isEmpty ||
          bodyString.startsWith('<!DOCTYPE html>') ||
          bodyString.startsWith('<html') ||
          bodyString.startsWith('<HTML')) {
        return const [];
      }

      final feedUri = Uri.tryParse(feedSource.url);
      final parsedRss = _tryParseRss(
        bodyString,
        feedSource,
        feedUri,
        existingItems,
      );
      if (parsedRss != null) return parsedRss;

      final parsedAtom = _tryParseAtom(
        bodyString,
        feedSource,
        feedUri,
        existingItems,
      );
      return parsedAtom ?? const [];
    } catch (e) {
      debugPrint('Network error for ${feedSource.title}: $e');
      return const [];
    }
  }

  List<FeedItem>? _tryParseRss(
    String bodyString,
    FeedSource feedSource,
    Uri? feedUri,
    Map<String, FeedItem> existingItems,
  ) {
    try {
      final channel = RssFeed.parse(bodyString);
      final items = channel.items;
      if (items == null) return null;

      final results = <FeedItem>[];
      for (final item in items) {
        String imageUrl = _extractRssImageUrl(item);

        final articleLink = item.link ?? item.guid ?? '';
        final itemBaseUri = Uri.tryParse(articleLink) ?? feedUri;

        if (imageUrl.isEmpty) {
          imageUrl =
              FeedParserHelper.extractFirstImageUrl(
                item.content?.value,
                baseUri: itemBaseUri,
              ) ??
              FeedParserHelper.extractFirstImageUrl(
                item.description,
                baseUri: itemBaseUri,
              ) ??
              '';
        }

        final itemId =
            item.guid ??
            item.link ??
            '${feedSource.url}_${item.title ?? results.length}';
        final existing = existingItems[itemId];

        results.add(
          FeedItem(
            id: itemId,
            link: articleLink,
            title: FeedParserHelper.cleanHtmlText(item.title).isNotEmpty
                ? FeedParserHelper.cleanHtmlText(item.title)
                : 'Untitled Article',
            subtitle: FeedParserHelper.cleanHtmlText(item.description),
            author: (item.author?.trim().isNotEmpty ?? false)
                ? item.author!.trim()
                : feedSource.title,
            body:
                item.content?.value ??
                item.description ??
                'Full article body content unavailable.',
            imageUrl: imageUrl,
            feed: feedSource.title,
            feedUrl: feedSource.url,
            category: feedSource.category,
            publishedAt: FeedParserHelper.parseFeedDate(
              item.pubDate,
              fallback: existing?.publishedAt,
            ),
            isCached: true,
            cachedReadabilityBody: existing?.cachedReadabilityBody,
          ),
        );
      }
      return results;
    } catch (_) {
      return null;
    }
  }

  static String _extractRssImageUrl(RssItem item) {
    final mediaContents = item.media?.contents;
    if (mediaContents != null) {
      for (final media in mediaContents) {
        final url = media.url?.trim() ?? '';
        if (url.isNotEmpty &&
            _isLikelyImageMedia(url, mimeType: media.type, medium: media.medium)) {
          return url;
        }
      }
    }

    final thumbnails = item.media?.thumbnails;
    if (thumbnails != null) {
      for (final thumb in thumbnails) {
        final url = thumb.url?.trim() ?? '';
        if (url.isNotEmpty) return url;
      }
    }

    final enclosureUrl = item.enclosure?.url?.trim() ?? '';
    if (enclosureUrl.isNotEmpty &&
        _isLikelyImageMedia(enclosureUrl, mimeType: item.enclosure?.type)) {
      return enclosureUrl;
    }

    return '';
  }

  static bool _isLikelyImageMedia(
    String url, {
    String? mimeType,
    String? medium,
  }) {
    final normalizedMime = mimeType?.toLowerCase().trim() ?? '';
    if (normalizedMime.isNotEmpty) {
      if (normalizedMime.startsWith('image/')) return true;
      if (normalizedMime.startsWith('audio/') ||
          normalizedMime.startsWith('video/')) {
        return false;
      }
    }

    final normalizedMedium = medium?.toLowerCase().trim() ?? '';
    if (normalizedMedium.isNotEmpty) {
      if (normalizedMedium == 'image') return true;
      if (normalizedMedium == 'audio' || normalizedMedium == 'video') {
        return false;
      }
    }

    final lowerPath = (Uri.tryParse(url)?.path ?? url).toLowerCase();
    const nonImageExtensions = ['.mp3', '.m4a', '.wav', '.ogg', '.mp4', '.mov', '.webm', '.pdf'];
    for (final ext in nonImageExtensions) {
      if (lowerPath.endsWith(ext)) return false;
    }
    return true;
  }

  List<FeedItem>? _tryParseAtom(
    String bodyString,
    FeedSource feedSource,
    Uri? feedUri,
    Map<String, FeedItem> existingItems,
  ) {
    try {
      final atomFeed = AtomFeed.parse(bodyString);
      final items = atomFeed.items;
      if (items == null) return null;

      final results = <FeedItem>[];
      for (final item in items) {
        final firstLinkHref = item.links?.firstOrNull?.href;
        final articleLink = firstLinkHref ?? item.id ?? '';
        final itemBaseUri = Uri.tryParse(articleLink) ?? feedUri;

        final imageUrl =
            FeedParserHelper.extractFirstImageUrl(
              item.content,
              baseUri: itemBaseUri,
            ) ??
            FeedParserHelper.extractFirstImageUrl(
              item.summary,
              baseUri: itemBaseUri,
            ) ??
            '';

        final itemId =
            item.id ??
            firstLinkHref ??
            '${feedSource.url}_${item.title ?? results.length}';
        final existing = existingItems[itemId];
        final firstAuthorName = item.authors?.firstOrNull?.name?.trim();

        results.add(
          FeedItem(
            id: itemId,
            link: articleLink,
            title: FeedParserHelper.cleanHtmlText(item.title).isNotEmpty
                ? FeedParserHelper.cleanHtmlText(item.title)
                : 'Untitled Article',
            subtitle: FeedParserHelper.cleanHtmlText(
              item.summary ?? item.content,
            ),
            author: (firstAuthorName?.isNotEmpty ?? false)
                ? firstAuthorName!
                : feedSource.title,
            body:
                item.content ??
                item.summary ??
                'Full article body content unavailable.',
            imageUrl: imageUrl,
            feed: feedSource.title,
            feedUrl: feedSource.url,
            category: feedSource.category,
            publishedAt: FeedParserHelper.parseFeedDate(
              item.published ?? item.updated,
              fallback: existing?.publishedAt,
            ),
            isCached: true,
            cachedReadabilityBody: existing?.cachedReadabilityBody,
          ),
        );
      }
      return results;
    } catch (_) {
      return null;
    }
  }

  Future<void> _precacheReaderArticles(
    List<FeedSource> feeds,
    List<FeedItem> articles,
    int generation,
  ) async {
    final readerFeedUrls = feeds
        .where((f) => f.readingMode == ReadingMode.reader)
        .map((f) => f.url)
        .toSet();
    if (readerFeedUrls.isEmpty) return;

    final candidates = articles
        .where(
          (a) =>
              readerFeedUrls.contains(a.feedUrl) &&
              (a.cachedReadabilityBody == null ||
                  a.cachedReadabilityBody!.isEmpty) &&
              ArticleExtractorService.isValidHttpUrl(a.link),
        )
        .take(_maxReaderPrecachePerSync)
        .toList();

    if (candidates.isEmpty) return;

    final client = ref.read(httpClientProvider);
    final updatedItems = <String, FeedItem>{};

    await _runPooled<FeedItem, void>(
      candidates,
      concurrency: _maxReaderConcurrency,
      task: (article) async {
        if (generation != _syncGeneration) return;
        final result = await ArticleExtractorService.extractArticle(
          client,
          article.link,
          directTimeout: const Duration(seconds: 8),
          proxyTimeout: const Duration(seconds: 10),
        );
        if (result.hasContent) {
          updatedItems[article.id] = article.copyWith(
            cachedReadabilityBody: result.markdown,
          );
        }
      },
    );

    if (updatedItems.isEmpty || generation != _syncGeneration) return;

    await StorageBoxes.articles.putAll({
      for (final entry in updatedItems.entries)
        entry.key: entry.value.toJson(),
    });

    final current = state.value;
    if (current != null) {
      state = AsyncValue.data([
        for (final article in current) updatedItems[article.id] ?? article,
      ]);
    }

    if (ref.read(precacheImagesForOfflineProvider) &&
        generation == _syncGeneration) {
      final inlineImageUrls = <String>[];
      for (final updated in updatedItems.values) {
        final body = updated.cachedReadabilityBody;
        if (body != null && body.isNotEmpty) {
          inlineImageUrls.addAll(
            ImageCacheService.extractMarkdownImageUrls(body, maxCount: 4),
          );
        }
      }
      if (inlineImageUrls.isNotEmpty) {
        unawaited(
          ImageCacheService.precacheUrls(
            inlineImageUrls,
            maxUrls: 40,
            shouldContinue: () => generation == _syncGeneration,
          ),
        );
      }
    }
  }

  Future<void> _precacheArticleImages(
    List<FeedItem> articles,
    int generation,
  ) async {
    final urls = articles
        .map((a) => a.imageUrl)
        .where((url) => url.isNotEmpty);
    await ImageCacheService.precacheUrls(
      urls,
      maxUrls: 60,
      shouldContinue: () => generation == _syncGeneration,
    );
  }

  Future<void> _pruneArticleCache(List<FeedSource> activeFeeds) async {
    final articleBox = StorageBoxes.articles;
    final activeUrls = activeFeeds.map((f) => f.url).toSet();

    final validEntries = <MapEntry<dynamic, DateTime>>[];
    final keysToDelete = <dynamic>[];

    for (final key in articleBox.keys) {
      final raw = articleBox.get(key);
      if (raw is! Map) {
        keysToDelete.add(key);
        continue;
      }
      final feedUrl = raw['feedUrl'] as String? ?? '';
      if (!activeUrls.contains(feedUrl)) {
        keysToDelete.add(key);
        continue;
      }
      final publishedAt = FeedParserHelper.parseFeedDate(raw['publishedAt']);
      validEntries.add(MapEntry(key, publishedAt));
    }

    if (validEntries.length > _maxCachedArticles) {
      validEntries.sort((a, b) => b.value.compareTo(a.value));
      for (final entry in validEntries.skip(_maxCachedArticles)) {
        keysToDelete.add(entry.key);
      }
    }

    if (keysToDelete.isNotEmpty) {
      await articleBox.deleteAll(keysToDelete);
    }
  }

  /// Runs [task] over [items] with at most [concurrency] in-flight operations.
  static Future<List<R>> _runPooled<T, R>(
    List<T> items, {
    required int concurrency,
    required Future<R> Function(T item) task,
  }) async {
    if (items.isEmpty) return <R>[];
    final results = List<R?>.filled(items.length, null);
    int nextIndex = 0;

    Future<void> worker() async {
      while (true) {
        final current = nextIndex;
        if (current >= items.length) break;
        nextIndex++;
        results[current] = await task(items[current]);
      }
    }

    final workerCount = concurrency < items.length ? concurrency : items.length;
    await Future.wait(List.generate(workerCount, (_) => worker()));
    return results.cast<R>();
  }
}

final articlesProvider =
    AsyncNotifierProvider<ArticlesNotifier, List<FeedItem>>(
      ArticlesNotifier.new,
    );

// --- App Theme Mode Provider (System, Light, Dark) ---
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final savedMode =
        StorageBoxes.settings.get('theme_mode', defaultValue: 'system')
            as String? ??
        'system';
    return _parseThemeMode(savedMode);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await StorageBoxes.settings.put('theme_mode', mode.name);
  }

  ThemeMode _parseThemeMode(String name) {
    return switch (name) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

// --- Typography Theme Provider (Literature, Cozy, Modern Sans, Clarity, Space) ---
class TypographyThemeNotifier extends Notifier<TypographyTheme> {
  @override
  TypographyTheme build() {
    final savedTypo =
        StorageBoxes.settings.get(
              'typography_theme',
              defaultValue: 'literature',
            )
            as String? ??
        'literature';
    return TypographyTheme.values.firstWhere(
      (t) => t.name == savedTypo,
      orElse: () => TypographyTheme.literature,
    );
  }

  Future<void> setTypographyTheme(TypographyTheme typo) async {
    state = typo;
    await StorageBoxes.settings.put('typography_theme', typo.name);
  }
}

final typographyThemeProvider =
    NotifierProvider<TypographyThemeNotifier, TypographyTheme>(
      TypographyThemeNotifier.new,
    );

// --- Color Theme Provider (9 WCAG-verified calming palettes) ---
class ColorThemeNotifier extends Notifier<AppColorTheme> {
  @override
  AppColorTheme build() {
    final savedColor =
        StorageBoxes.settings.get('color_theme', defaultValue: 'espresso')
            as String? ??
        'espresso';
    return AppColorTheme.values.firstWhere(
      (t) => t.name == savedColor,
      orElse: () => AppColorTheme.espresso,
    );
  }

  Future<void> setColorTheme(AppColorTheme theme) async {
    state = theme;
    await StorageBoxes.settings.put('color_theme', theme.name);
  }
}

final colorThemeProvider = NotifierProvider<ColorThemeNotifier, AppColorTheme>(
  ColorThemeNotifier.new,
);

// --- Reader Text Size Provider (Small, Medium, Large, XL) ---
class ReaderTextSizeNotifier extends Notifier<ReaderTextSize> {
  @override
  ReaderTextSize build() {
    final saved =
        StorageBoxes.settings.get('reader_text_size', defaultValue: 'medium')
            as String? ??
        'medium';
    return ReaderTextSize.values.firstWhere(
      (s) => s.name == saved,
      orElse: () => ReaderTextSize.medium,
    );
  }

  Future<void> setTextSize(ReaderTextSize size) async {
    state = size;
    await StorageBoxes.settings.put('reader_text_size', size.name);
  }
}

final readerTextSizeProvider =
    NotifierProvider<ReaderTextSizeNotifier, ReaderTextSize>(
      ReaderTextSizeNotifier.new,
    );

// --- Reader Line Spacing Provider (Compact, Comfortable, Relaxed) ---
class ReaderLineSpacingNotifier extends Notifier<ReaderLineSpacing> {
  @override
  ReaderLineSpacing build() {
    final saved =
        StorageBoxes.settings.get(
              'reader_line_spacing',
              defaultValue: 'comfortable',
            )
            as String? ??
        'comfortable';
    return ReaderLineSpacing.values.firstWhere(
      (s) => s.name == saved,
      orElse: () => ReaderLineSpacing.comfortable,
    );
  }

  Future<void> setLineSpacing(ReaderLineSpacing spacing) async {
    state = spacing;
    await StorageBoxes.settings.put('reader_line_spacing', spacing.name);
  }
}

final readerLineSpacingProvider =
    NotifierProvider<ReaderLineSpacingNotifier, ReaderLineSpacing>(
      ReaderLineSpacingNotifier.new,
    );

// --- Dark-Mode Image Dimming Provider ---
class DimImagesInDarkModeNotifier extends Notifier<bool> {
  @override
  bool build() {
    final saved = StorageBoxes.settings.get(
      'dim_images_dark_mode',
      defaultValue: true,
    );
    return saved is bool ? saved : true;
  }

  Future<void> setDimImages(bool enabled) async {
    state = enabled;
    await StorageBoxes.settings.put('dim_images_dark_mode', enabled);
  }
}

final dimImagesInDarkModeProvider =
    NotifierProvider<DimImagesInDarkModeNotifier, bool>(
      DimImagesInDarkModeNotifier.new,
    );

// --- Offline Image Pre-caching Provider ---
class PrecacheImagesNotifier extends Notifier<bool> {
  @override
  bool build() {
    final saved = StorageBoxes.settings.get(
      'precache_images_offline',
      defaultValue: true,
    );
    return saved is bool ? saved : true;
  }

  Future<void> setPrecacheImages(bool enabled) async {
    state = enabled;
    await StorageBoxes.settings.put('precache_images_offline', enabled);
  }
}

final precacheImagesForOfflineProvider =
    NotifierProvider<PrecacheImagesNotifier, bool>(
      PrecacheImagesNotifier.new,
    );