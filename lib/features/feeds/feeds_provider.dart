import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:webfeed_plus/webfeed_plus.dart';

import '../../core/http_client.dart';
import '../../models/feed_item.dart';
import '../../models/feed_source.dart';

// --- HTML Image Extraction Helper ---
String? extractFirstImageUrl(String? htmlContent) {
  if (htmlContent == null || htmlContent.trim().isEmpty) return null;

  try {
    final document = html_parser.parse(htmlContent);
    final imgElement = document.querySelector('img');
    if (imgElement != null) {
      final src = imgElement.attributes['src'];
      if (src != null && src.isNotEmpty) {
        // Unescape HTML entities in query string (e.g. &#038; -> &)
        return src.replaceAll('&#038;', '&').replaceAll('&amp;', '&');
      }
    }
  } catch (e) {
    debugPrint('Error parsing image from HTML content: $e');
  }

  return null;
}

class LibraryNotifier extends Notifier<List<FeedSource>> {
  List<String> _categoryOrder = [];
  Map<String, String> _categoryLayouts = {};

  List<String> get categoryOrder => _categoryOrder;
  Map<String, String> get categoryLayouts => _categoryLayouts;

  @override
  List<FeedSource> build() {
    _loadInitialData();
    return [];
  }

  Future<void> _loadInitialData() async {
    final box = await Hive.openBox('feeds_box');
    final settingsBox = await Hive.openBox('settings_box');

    final savedOrder = settingsBox.get('category_order');
    if (savedOrder != null) {
      _categoryOrder = List<String>.from(savedOrder);
    }

    final savedLayouts = settingsBox.get('category_layouts');
    if (savedLayouts != null) {
      _categoryLayouts = Map<String, String>.from(savedLayouts);
    }

    if (box.isEmpty) {
      final defaultFeeds = [
        FeedSource(
          id: '1',
          url: 'https://www.reutersagency.com/feed',
          title: 'Reuters',
          category: 'World News',
        ),
        FeedSource(
          id: '2',
          url: 'https://apnews.com/rss',
          title: 'AP News',
          category: 'World News',
        ),
        FeedSource(
          id: '3',
          url: 'https://www.aljazeera.com/xml/rss/all.xml',
          title: 'Al Jazeera',
          category: 'World News',
        ),
      ];
      for (var feed in defaultFeeds) {
        await box.put(feed.id, feed.toJson());
      }
      state = defaultFeeds;
      _syncCategories(defaultFeeds);
    } else {
      final loaded = box.values
          .map((e) => FeedSource.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      state = loaded;
      _syncCategories(loaded);
    }
  }

  void _syncCategories(List<FeedSource> feeds) {
    final activeCategories = feeds.map((f) => f.category).toSet();

    _categoryOrder.removeWhere((cat) => !activeCategories.contains(cat));

    for (var cat in activeCategories) {
      if (!_categoryOrder.contains(cat)) {
        _categoryOrder.add(cat);
      }
      if (!_categoryLayouts.containsKey(cat)) {
        _categoryLayouts[cat] = 'List'; // Default layout
      }
    }
    _saveSettings();
  }

  Future<void> updateFeed(
    String id,
    String newTitle,
    String newUrl,
    String newCategory,
  ) async {
    final box = await Hive.openBox('feeds_box');
    final index = state.indexWhere((f) => f.id == id);
    if (index != -1) {
      final updatedFeed = state[index].copyWith(
        title: newTitle,
        url: newUrl,
        category: newCategory,
      );
      await box.put(id, updatedFeed.toJson());
      state = [
        for (int i = 0; i < state.length; i++)
          if (i == index) updatedFeed else state[i],
      ];
      _syncCategories(state);
    }
  }

  Future<void> _saveSettings() async {
    final settingsBox = await Hive.openBox('settings_box');
    await settingsBox.put('category_order', _categoryOrder);
    await settingsBox.put('category_layouts', _categoryLayouts);
  }

  String getLayoutForCategory(String category) {
    return _categoryLayouts[category] ?? 'List';
  }

  Future<void> updateCategoryLayout(String category, String layout) async {
    _categoryLayouts[category] = layout;
    await _saveSettings();
    ref.notifyListeners();
  }

  Future<void> reorderCategories(int oldIndex, int newIndex) async {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final item = _categoryOrder.removeAt(oldIndex);
    _categoryOrder.insert(newIndex, item);
    await _saveSettings();
    ref.notifyListeners();
  }

  Future<void> addFeed(String title, String url, String category) async {
    final box = await Hive.openBox('feeds_box');
    final newFeed = FeedSource(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      url: url,
      title: title,
      category: category,
    );
    await box.put(newFeed.id, newFeed.toJson());

    state = [...state, newFeed];
    _syncCategories(state);
  }

  Future<void> deleteFeed(String id) async {
    final box = await Hive.openBox('feeds_box');
    await box.delete(id);
    state = state.where((f) => f.id != id).toList();
    _syncCategories(state);
  }
}

final libraryProvider = NotifierProvider<LibraryNotifier, List<FeedSource>>(
  LibraryNotifier.new,
);

class RefreshNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setRefreshing(bool value) => state = value;
}

final isRefreshingProvider = NotifierProvider<RefreshNotifier, bool>(
  RefreshNotifier.new,
);

class ArticlesNotifier extends AsyncNotifier<List<FeedItem>> {
  @override
  Future<List<FeedItem>> build() async {
    ref.watch(libraryProvider);

    final cachedArticles = await _loadFromCache();

    if (cachedArticles.isNotEmpty) {
      Future.microtask(() => _refreshInBackground());
      return cachedArticles;
    }

    return _fetchAndCacheArticles();
  }

  Future<List<FeedItem>> _loadFromCache() async {
    final articleBox = await Hive.openBox('articles_box');
    List<FeedItem> items = articleBox.values
        .map((e) => FeedItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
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

  // Manual refresh keeps cached data visible while syncing
  Future<int> refreshArticles() async {
    ref.read(isRefreshingProvider.notifier).setRefreshing(true);
    try {
      final freshArticles = await _fetchAndCacheArticles();
      state = AsyncValue.data(freshArticles);
      return freshArticles.length;
    } catch (e) {
      debugPrint('Manual refresh error: $e');
      return 0;
    } finally {
      ref.read(isRefreshingProvider.notifier).setRefreshing(false);
    }
  }

  Future<List<FeedItem>> _fetchAndCacheArticles() async {
    final feeds = ref.read(libraryProvider);
    final articleBox = await Hive.openBox('articles_box');
    List<FeedItem> allArticles = [];

    for (var feedSource in feeds) {
      try {
        final client = ref.read(httpClientProvider);
        final response = await fetchFeedString(
          client,
          feedSource.url,
        ).timeout(const Duration(seconds: 10));

        final bodyString = response.body.trim();

        // Guard against HTML anti-bot challenge pages
        if (bodyString.startsWith('<!DOCTYPE html>') ||
            bodyString.startsWith('<html')) {
          debugPrint(
            'Server for ${feedSource.title} returned HTML. Using cache.',
          );
          continue;
        }

        bool parsedSuccessfully = false;

        // Try RSS 2.0
        try {
          final channel = RssFeed.parse(bodyString);
          if (channel.items != null) {
            for (var item in channel.items!) {
              // Image Extraction Logic for RSS
              String imageUrl = '';
              if (item.media?.contents?.isNotEmpty ?? false) {
                imageUrl = item.media!.contents!.first.url ?? '';
              } else if (item.enclosure?.url != null) {
                imageUrl = item.enclosure!.url!;
              }

              // Fallback: Parse image from CDATA / HTML content
              if (imageUrl.isEmpty) {
                imageUrl = extractFirstImageUrl(item.content?.value) ??
                    extractFirstImageUrl(item.description) ??
                    '';
              }

              final feedItem = FeedItem(
                id: item.guid ?? item.link ?? DateTime.now().toIso8601String(),
                link: item.link ?? item.guid ?? '',
                title: item.title ?? 'Untitled Article',
                subtitle: item.description ?? '',
                author: item.author ?? feedSource.title,
                body:
                    item.content?.value ??
                    item.description ??
                    'Full article body content unavailable.',
                imageUrl: imageUrl,
                feed: feedSource.title,
                feedUrl: feedSource.url,
                category: feedSource.category,
                publishedAt: _parseFeedDate(item.pubDate),
                isCached: true,
              );
              allArticles.add(feedItem);
              await articleBox.put(feedItem.id, feedItem.toJson());
            }
            parsedSuccessfully = true;
          }
        } catch (_) {}

        // Fallback to Atom Feed
        if (!parsedSuccessfully) {
          try {
            final atomFeed = AtomFeed.parse(bodyString);
            if (atomFeed.items != null) {
              for (var item in atomFeed.items!) {
                // Image Extraction Logic for Atom
                String imageUrl = '';

                // Fallback: Parse image from CDATA / HTML content
                imageUrl = extractFirstImageUrl(item.content) ??
                    extractFirstImageUrl(item.summary) ??
                    '';

                final feedItem = FeedItem(
                  id:
                      item.id ??
                      item.links?.first.href ??
                      DateTime.now().toIso8601String(),
                  link: item.links?.first.href ?? item.id ?? '',
                  title: item.title ?? 'Untitled Article',
                  subtitle: item.summary ?? item.content ?? '',
                  author: item.authors?.first.name ?? feedSource.title,
                  body:
                      item.content ??
                      item.summary ??
                      'Full article body content unavailable.',
                  imageUrl: imageUrl,
                  feed: feedSource.title,
                  feedUrl: feedSource.url,
                  category: feedSource.category,
                  publishedAt: _parseFeedDate(item.published ?? item.updated),
                  isCached: true,
                );
                allArticles.add(feedItem);
                await articleBox.put(feedItem.id, feedItem.toJson());
              }
            }
          } catch (_) {}
        }
      } catch (e) {
        debugPrint('Network error for ${feedSource.title}: $e');
      }
    }

    // Fallback to full local cache if network returned nothing
    if (allArticles.isEmpty && articleBox.isNotEmpty) {
      allArticles = articleBox.values
          .map((e) => FeedItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    allArticles.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    return allArticles;
  }

  DateTime _parseFeedDate(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString()) ?? DateTime.now();
  }
}

final articlesProvider =
    AsyncNotifierProvider<ArticlesNotifier, List<FeedItem>>(
      ArticlesNotifier.new,
    );