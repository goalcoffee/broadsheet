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
import '../layouts/layout_capacity_helper.dart';
import 'feed_parser_helper.dart';
import 'opml_helper.dart';

/// Immutable snapshot of user subscriptions, category ordering, and per-category
/// layout preferences.
@immutable
class LibraryState {
  final List<FeedSource> feeds;
  final List<String> categoryOrder;
  final Map<String, String> categoryLayouts;

  const LibraryState({
    required this.feeds,
    required this.categoryOrder,
    required this.categoryLayouts,
  });

  String layoutForCategory(String category) =>
      categoryLayouts[category] ?? 'Broadsheet';

  LibraryState copyWith({
    List<FeedSource>? feeds,
    List<String>? categoryOrder,
    Map<String, String>? categoryLayouts,
  }) {
    return LibraryState(
      feeds: feeds != null ? List.unmodifiable(feeds) : this.feeds,
      categoryOrder: categoryOrder != null
          ? List.unmodifiable(categoryOrder)
          : this.categoryOrder,
      categoryLayouts: categoryLayouts != null
          ? Map.unmodifiable(categoryLayouts)
          : this.categoryLayouts,
    );
  }
}

/// Summary of a manual or automatic RSS/Atom sync pass so the UI can report
/// honest offline and partial-failure feedback.
@immutable
class SyncResult {
  final int fetchedFeedCount;
  final int failedFeedCount;
  final int fetchedArticleCount;
  final int totalCachedArticles;

  const SyncResult({
    required this.fetchedFeedCount,
    required this.failedFeedCount,
    required this.fetchedArticleCount,
    required this.totalCachedArticles,
  });

  bool get allFailed => fetchedFeedCount == 0 && failedFeedCount > 0;
  bool get hadFailures => failedFeedCount > 0;

  String toStatusMessage() {
    if (allFailed) {
      return totalCachedArticles > 0
          ? 'Offline or feeds unreachable — showing $totalCachedArticles cached articles.'
          : 'Offline or unable to reach feeds.';
    }
    if (hadFailures) {
      final label = failedFeedCount == 1 ? '1 feed' : '$failedFeedCount feeds';
      return 'Updated $fetchedArticleCount articles ($label unreachable).';
    }
    return 'Updated $fetchedArticleCount articles.';
  }
}

class LibraryNotifier extends Notifier<LibraryState> {
  static String normalizeUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return '';
    final hasScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(trimmed);
    final withScheme = hasScheme ? trimmed : 'https://$trimmed';
    return withScheme.endsWith('/') && withScheme.length > 8
        ? withScheme.substring(0, withScheme.length - 1)
        : withScheme;
  }

  List<String> get categoryOrder => state.categoryOrder;
  Map<String, String> get categoryLayouts => state.categoryLayouts;

  @override
  LibraryState build() {
    final feedsBox = StorageBoxes.feeds;
    final settingsBox = StorageBoxes.settings;

    final savedOrder = settingsBox.get('category_order');
    final initialOrder = savedOrder is List
        ? List<String>.from(savedOrder)
        : <String>[];

    final savedLayouts = settingsBox.get('category_layouts');
    final initialLayouts = savedLayouts is Map
        ? Map<String, String>.from(savedLayouts)
        : <String, String>{};

    final List<FeedSource> feeds = feedsBox.isEmpty
        ? const <FeedSource>[]
        : feedsBox.values
              .whereType<Map>()
              .map((e) => FeedSource.fromJson(Map<String, dynamic>.from(e)))
              .toList();

    final normalized = _buildSyncedState(
      feeds: feeds,
      order: initialOrder,
      layouts: initialLayouts,
    );
    unawaited(_saveSettings(normalized));
    return normalized;
  }

  LibraryState _buildSyncedState({
    required List<FeedSource> feeds,
    required List<String> order,
    required Map<String, String> layouts,
  }) {
    final activeCategories = feeds.map((f) => f.category).toSet();
    final nextOrder = [
      for (final cat in order)
        if (activeCategories.contains(cat)) cat,
      for (final cat in activeCategories)
        if (!order.contains(cat)) cat,
    ];
    final nextLayouts = Map<String, String>.from(layouts);
    for (final cat in activeCategories) {
      nextLayouts.putIfAbsent(cat, () => 'Broadsheet');
    }
    return LibraryState(
      feeds: List.unmodifiable(feeds),
      categoryOrder: List.unmodifiable(nextOrder),
      categoryLayouts: Map.unmodifiable(nextLayouts),
    );
  }

  Future<void> _saveSettings(LibraryState nextState) async {
    await StorageBoxes.settings.putAll({
      'category_order': nextState.categoryOrder,
      'category_layouts': nextState.categoryLayouts,
    });
  }

  String getLayoutForCategory(String category) =>
      state.layoutForCategory(category);

  bool hasDuplicateUrl(String candidateUrl, {String? excludeFeedId}) {
    final normalizedCandidate = normalizeUrl(candidateUrl).toLowerCase();
    if (normalizedCandidate.isEmpty) return false;
    return state.feeds.any(
      (f) =>
          f.id != excludeFeedId &&
          normalizeUrl(f.url).toLowerCase() == normalizedCandidate,
    );
  }

  Future<void> updateCategoryLayout(String category, String layout) async {
    final nextLayouts = Map<String, String>.from(state.categoryLayouts)
      ..[category] = layout;
    final nextState = state.copyWith(categoryLayouts: nextLayouts);
    state = nextState;
    await _saveSettings(nextState);
  }

  /// Reorders categories using an already-adjusted [newIndex] (e.g. from
  /// `ReorderableListView.onReorderItem`).
  Future<void> reorderCategories(int oldIndex, int newIndex) async {
    final order = List<String>.from(state.categoryOrder);
    if (oldIndex < 0 ||
        oldIndex >= order.length ||
        newIndex < 0 ||
        newIndex >= order.length ||
        oldIndex == newIndex) {
      return;
    }
    final item = order.removeAt(oldIndex);
    order.insert(newIndex, item);
    final nextState = state.copyWith(categoryOrder: order);
    state = nextState;
    await _saveSettings(nextState);
  }

  Future<void> updateFeed(
    String id,
    String newTitle,
    String newUrl,
    String newCategory, {
    ReadingMode readingMode = ReadingMode.feed,
  }) async {
    final index = state.feeds.indexWhere((f) => f.id == id);
    if (index == -1) return;

    final updatedFeed = state.feeds[index].copyWith(
      title: newTitle,
      url: newUrl,
      category: newCategory,
      readingMode: readingMode,
    );
    await StorageBoxes.feeds.put(id, updatedFeed.toJson());
    final nextFeeds = [
      for (int i = 0; i < state.feeds.length; i++)
        if (i == index) updatedFeed else state.feeds[i],
    ];
    final nextState = _buildSyncedState(
      feeds: nextFeeds,
      order: state.categoryOrder,
      layouts: state.categoryLayouts,
    );
    state = nextState;
    await _saveSettings(nextState);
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
    final nextState = _buildSyncedState(
      feeds: [...state.feeds, newFeed],
      order: state.categoryOrder,
      layouts: state.categoryLayouts,
    );
    state = nextState;
    await _saveSettings(nextState);
  }

  /// Adds multiple feeds in a single Hive write, deduplicating by normalized
  /// URL and applying any [suggestedLayouts] to newly introduced categories.
  Future<int> addFeedsBatch(
    List<FeedSource> newFeeds, {
    Map<String, String> suggestedLayouts = const {},
  }) async {
    if (newFeeds.isEmpty) return 0;

    final existingUrls = state.feeds
        .map((f) => normalizeUrl(f.url).toLowerCase())
        .toSet();
    final existingIds = state.feeds.map((f) => f.id).toSet();
    final feedsToAdd = <FeedSource>[];
    final entriesToPut = <String, Map<String, dynamic>>{};
    final baseTimestamp = DateTime.now().millisecondsSinceEpoch;

    for (int i = 0; i < newFeeds.length; i++) {
      final candidate = newFeeds[i];
      final normalizedUrl = normalizeUrl(candidate.url).toLowerCase();
      if (normalizedUrl.isEmpty || !existingUrls.add(normalizedUrl)) {
        continue;
      }
      final resolvedId =
          candidate.id.isNotEmpty && existingIds.add(candidate.id)
          ? candidate.id
          : '${baseTimestamp}_$i';
      final feed = candidate.copyWith(id: resolvedId);
      feedsToAdd.add(feed);
      entriesToPut[feed.id] = feed.toJson();
    }

    if (feedsToAdd.isEmpty) return 0;

    await StorageBoxes.feeds.putAll(entriesToPut);

    final nextLayouts = Map<String, String>.from(state.categoryLayouts);
    for (final entry in suggestedLayouts.entries) {
      if (OpmlHelper.validLayouts.contains(entry.value)) {
        nextLayouts.putIfAbsent(entry.key, () => entry.value);
      }
    }

    final nextState = _buildSyncedState(
      feeds: [...state.feeds, ...feedsToAdd],
      order: state.categoryOrder,
      layouts: nextLayouts,
    );
    state = nextState;
    await _saveSettings(nextState);
    return feedsToAdd.length;
  }

  /// Restores a previously deleted [feed] (used for Undo in LibraryScreen).
  Future<void> restoreFeed(FeedSource feed) async {
    if (state.feeds.any((f) => f.id == feed.id)) return;
    await StorageBoxes.feeds.put(feed.id, feed.toJson());
    final nextState = _buildSyncedState(
      feeds: [...state.feeds, feed],
      order: state.categoryOrder,
      layouts: state.categoryLayouts,
    );
    state = nextState;
    await _saveSettings(nextState);
  }

  Future<void> deleteFeed(String id) async {
    final feedToDelete = state.feeds.where((f) => f.id == id).firstOrNull;
    await StorageBoxes.feeds.delete(id);
    final nextFeeds = state.feeds.where((f) => f.id != id).toList();
    final nextState = _buildSyncedState(
      feeds: nextFeeds,
      order: state.categoryOrder,
      layouts: state.categoryLayouts,
    );
    state = nextState;
    await _saveSettings(nextState);

    // Purge cached articles belonging only to the removed feed.
    if (feedToDelete != null) {
      final articleBox = StorageBoxes.articles;
      final remainingUrls = nextFeeds.map((f) => f.url).toSet();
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
        state.feeds,
        categoryOrder: state.categoryOrder,
        categoryLayouts: state.categoryLayouts,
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

      final existingUrls = state.feeds
          .map((f) => normalizeUrl(f.url).toLowerCase())
          .toSet();
      final feedsToAdd = <FeedSource>[];
      final entriesToPut = <String, Map<String, dynamic>>{};

      for (final feed in imported.feeds) {
        if (existingUrls.add(normalizeUrl(feed.url).toLowerCase())) {
          feedsToAdd.add(feed);
          entriesToPut[feed.id] = feed.toJson();
        }
      }

      final nextLayouts = Map<String, String>.from(state.categoryLayouts);
      for (final entry in imported.categoryLayouts.entries) {
        if (OpmlHelper.validLayouts.contains(entry.value)) {
          nextLayouts[entry.key] = entry.value;
        }
      }

      List<String> nextOrder = List<String>.from(state.categoryOrder);
      if (imported.categoryOrder.isNotEmpty) {
        final importedSet = imported.categoryOrder.toSet();
        final remainingLocal = nextOrder
            .where((cat) => !importedSet.contains(cat))
            .toList();
        nextOrder = [...remainingLocal, ...imported.categoryOrder];
      }

      final nextFeeds = feedsToAdd.isNotEmpty
          ? [...state.feeds, ...feedsToAdd]
          : state.feeds;

      if (feedsToAdd.isNotEmpty) {
        await StorageBoxes.feeds.putAll(entriesToPut);
      }

      final nextState = _buildSyncedState(
        feeds: nextFeeds,
        order: nextOrder,
        layouts: nextLayouts,
      );
      state = nextState;
      await _saveSettings(nextState);

      return feedsToAdd.length;
    } catch (e) {
      debugPrint('OPML Import Error: $e');
      return -1;
    }
  }
}

final libraryProvider = NotifierProvider<LibraryNotifier, LibraryState>(
  LibraryNotifier.new,
);

/// Ordered list of active categories derived from [libraryProvider].
final orderedCategoriesProvider = Provider<List<String>>((ref) {
  final library = ref.watch(libraryProvider);
  final activeCategories = library.feeds.map((f) => f.category).toSet();

  return [
    for (final cat in library.categoryOrder)
      if (activeCategories.contains(cat)) cat,
    for (final cat in activeCategories)
      if (!library.categoryOrder.contains(cat)) cat,
  ];
});

/// Groups cached/synced articles once per article list update by lowercased
/// category name so UI widgets do not repeatedly scan the full article list.
final articlesByCategoryProvider = Provider<Map<String, List<FeedItem>>>((ref) {
  final articles = ref.watch(articlesProvider).value;
  if (articles == null || articles.isEmpty) return const {};

  final grouped = <String, List<FeedItem>>{};
  for (final article in articles) {
    grouped
        .putIfAbsent(article.category.toLowerCase(), () => [])
        .add(article);
  }
  return {
    for (final entry in grouped.entries)
      entry.key: List<FeedItem>.unmodifiable(entry.value),
  };
});

/// Computes balanced, layout-matched articles for a category using a pre-filtered
/// category list.
List<FeedItem> selectBalancedCategoryArticles(
  List<FeedItem> categoryArticles, {
  String? layout,
  double? availableWidth,
  int? maxPerFeed,
  int? targetCount,
}) {
  if (categoryArticles.isEmpty) return const [];

  final int resolvedTarget =
      targetCount ??
      (layout != null && availableWidth != null
          ? LayoutCapacityHelper.targetArticleCount(
              layout: layout,
              availableWidth: availableWidth,
            )
          : 10);
  final int resolvedMaxPerFeed =
      maxPerFeed ?? LayoutCapacityHelper.maxPerFeedForTarget(resolvedTarget);

  final Map<String, List<FeedItem>> feedGroups = {};
  for (final article in categoryArticles) {
    feedGroups.putIfAbsent(article.feed, () => []).add(article);
  }

  final List<FeedItem> selectedArticles = [];
  final Map<String, int> cursors = {
    for (final key in feedGroups.keys) key: 0,
  };

  // Pass 1: Round-robin up to resolvedMaxPerFeed per feed.
  bool addedAny;
  do {
    addedAny = false;
    for (final entry in feedGroups.entries) {
      final feedName = entry.key;
      final articles = entry.value;
      final cursor = cursors[feedName]!;

      if (cursor < resolvedMaxPerFeed && cursor < articles.length) {
        selectedArticles.add(articles[cursor]);
        cursors[feedName] = cursor + 1;
        addedAny = true;
        if (selectedArticles.length >= resolvedTarget) break;
      }
    }
  } while (addedAny && selectedArticles.length < resolvedTarget);

  // Pass 2: Fill remaining slots if total < resolvedTarget.
  if (selectedArticles.length < resolvedTarget) {
    for (final entry in feedGroups.entries) {
      final feedName = entry.key;
      final articles = entry.value;
      var cursor = cursors[feedName]!;

      while (cursor < articles.length &&
          selectedArticles.length < resolvedTarget) {
        selectedArticles.add(articles[cursor]);
        cursor++;
      }
      cursors[feedName] = cursor;
      if (selectedArticles.length >= resolvedTarget) break;
    }
  }

  selectedArticles.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));

  if (layout != null && availableWidth != null) {
    return LayoutCapacityHelper.trimToCompleteRows(
      selectedArticles,
      layout: layout,
      availableWidth: availableWidth,
    );
  }

  return selectedArticles;
}

/// Memoized provider for Today's Edition category sections, keyed by category
/// and snapped responsive width bucket so scrolling/rebuilds never recompute
/// feed balancing or sorting unnecessarily.
final editionCategoryArticlesProvider =
    Provider.family<List<FeedItem>, ({String category, double widthBucket})>((
      ref,
      params,
    ) {
      final categoryArticles =
          ref.watch(articlesByCategoryProvider)[params.category.toLowerCase()];
      if (categoryArticles == null || categoryArticles.isEmpty) {
        return const [];
      }

      final layout = ref.watch(
        libraryProvider.select((s) => s.layoutForCategory(params.category)),
      );

      return List<FeedItem>.unmodifiable(
        selectBalancedCategoryArticles(
          categoryArticles,
          layout: layout,
          availableWidth: params.widthBucket,
        ),
      );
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
    // Only rebuild/resync when the subscribed feeds list changes, not when
    // category layouts or display ordering are edited.
    final feeds = ref.watch(libraryProvider.select((s) => s.feeds));
    final cachedArticles = _loadFromCache(feeds);

    if (cachedArticles.isNotEmpty) {
      Future.microtask(_refreshInBackground);
      return cachedArticles;
    }

    if (feeds.isEmpty) return const [];
    final outcome = await _fetchAndCacheArticles();
    return outcome.articles;
  }

  List<FeedItem> _loadFromCache(List<FeedSource> activeFeeds) {
    if (activeFeeds.isEmpty) return const [];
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
      final outcome = await _fetchAndCacheArticles();
      if (outcome.articles.isNotEmpty) {
        state = AsyncValue.data(outcome.articles);
      }
    } catch (e) {
      debugPrint('Background sync error: $e');
    }
  }

  Future<SyncResult> refreshArticles() async {
    try {
      final outcome = await _fetchAndCacheArticles();
      state = AsyncValue.data(outcome.articles);
      return outcome.result;
    } catch (e) {
      debugPrint('Manual refresh error: $e');
      final cachedCount = state.value?.length ?? 0;
      return SyncResult(
        fetchedFeedCount: 0,
        failedFeedCount: ref.read(libraryProvider).feeds.length,
        fetchedArticleCount: 0,
        totalCachedArticles: cachedCount,
      );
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

  Future<({List<FeedItem> articles, SyncResult result})>
  _fetchAndCacheArticles() async {
    final feeds = ref.read(libraryProvider).feeds;
    if (_isSyncing) {
      final current = state.value ?? _loadFromCache(feeds);
      return (
        articles: current,
        result: SyncResult(
          fetchedFeedCount: feeds.length,
          failedFeedCount: 0,
          fetchedArticleCount: current.length,
          totalCachedArticles: current.length,
        ),
      );
    }

    _isSyncing = true;
    final generation = ++_syncGeneration;
    ref.read(isRefreshingProvider.notifier).setRefreshing(true);

    try {
      if (feeds.isEmpty) {
        return (
          articles: const <FeedItem>[],
          result: const SyncResult(
            fetchedFeedCount: 0,
            failedFeedCount: 0,
            fetchedArticleCount: 0,
            totalCachedArticles: 0,
          ),
        );
      }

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
      final fetchedBatches =
          await _runPooled<FeedSource, ({bool succeeded, List<FeedItem> items})>(
            feeds,
            concurrency: _maxFeedConcurrency,
            task: (feedSource) => _fetchSingleFeed(
              client,
              feedSource,
              existingItems,
            ),
          );

      int succeededFeeds = 0;
      int failedFeeds = 0;
      final Map<String, Map<String, dynamic>> toPersist = {};
      for (final batch in fetchedBatches) {
        if (batch.succeeded) {
          succeededFeeds++;
          for (final item in batch.items) {
            toPersist[item.id] = item.toJson();
          }
        } else {
          failedFeeds++;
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
      if (succeededFeeds > 0) {
        unawaited(_precacheReaderArticles(feeds, mergedArticles, generation));
        if (ref.read(precacheImagesForOfflineProvider)) {
          unawaited(_precacheArticleImages(mergedArticles, generation));
        }
      }

      return (
        articles: mergedArticles,
        result: SyncResult(
          fetchedFeedCount: succeededFeeds,
          failedFeedCount: failedFeeds,
          fetchedArticleCount: toPersist.length,
          totalCachedArticles: mergedArticles.length,
        ),
      );
    } finally {
      _isSyncing = false;
      ref.read(isRefreshingProvider.notifier).setRefreshing(false);
    }
  }

  Future<({bool succeeded, List<FeedItem> items})> _fetchSingleFeed(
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
        return (succeeded: false, items: const <FeedItem>[]);
      }

      final feedUri = Uri.tryParse(feedSource.url);
      final parsedRss = _tryParseRss(
        bodyString,
        feedSource,
        feedUri,
        existingItems,
      );
      if (parsedRss != null) {
        return (succeeded: true, items: parsedRss);
      }

      final parsedAtom = _tryParseAtom(
        bodyString,
        feedSource,
        feedUri,
        existingItems,
      );
      if (parsedAtom != null) {
        return (succeeded: true, items: parsedAtom);
      }
      return (succeeded: false, items: const <FeedItem>[]);
    } catch (e) {
      debugPrint('Network error for ${feedSource.title}: $e');
      return (succeeded: false, items: const <FeedItem>[]);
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
          allowWebViewFallback: false,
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

// --- First-Run Onboarding Completion Provider ---
class OnboardingCompletedNotifier extends Notifier<bool> {
  static const String settingsKey = 'onboarding_completed';

  @override
  bool build() {
    final saved = StorageBoxes.settings.get(settingsKey);
    if (saved is bool) return saved;
    // Existing installs that already have subscriptions skip onboarding.
    return StorageBoxes.feeds.isNotEmpty;
  }

  Future<void> completeOnboarding() async {
    state = true;
    await StorageBoxes.settings.put(settingsKey, true);
  }

  Future<void> resetOnboarding() async {
    state = false;
    await StorageBoxes.settings.put(settingsKey, false);
  }
}

final onboardingCompletedProvider =
    NotifierProvider<OnboardingCompletedNotifier, bool>(
      OnboardingCompletedNotifier.new,
    );