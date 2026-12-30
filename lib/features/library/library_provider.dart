import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:webfeed_plus/webfeed_plus.dart';
import 'package:file_picker/file_picker.dart';

import '../../core/http_client.dart';
import '../../core/theme.dart';
import '../../models/feed_item.dart';
import '../../models/feed_source.dart';
import '../../services/readability_helper.dart';
import 'feed_parser_helper.dart';
import 'opml_helper.dart';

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
        _categoryLayouts[cat] = 'List';
      }
    }
    _saveSettings();
  }

  Future<void> updateFeed(
    String id,
    String newTitle,
    String newUrl,
    String newCategory, {
    ReadingMode readingMode = ReadingMode.feed,
  }) async {
    final box = await Hive.openBox('feeds_box');
    final index = state.indexWhere((f) => f.id == id);
    if (index != -1) {
      final updatedFeed = state[index].copyWith(
        title: newTitle,
        url: newUrl,
        category: newCategory,
        readingMode: readingMode,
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

  Future<void> addFeed(
    String title,
    String url,
    String category, {
    ReadingMode readingMode = ReadingMode.feed,
  }) async {
    final box = await Hive.openBox('feeds_box');
    final newFeed = FeedSource(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      url: url,
      title: title,
      category: category,
      readingMode: readingMode,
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

  /// Exports current subscriptions to an OPML file saved to local storage
  Future<bool> exportOpml() async {
    try {
      final opmlContent = OpmlHelper.exportToOpml(state);

      Uri? outputFile = await FilePicker.saveFile(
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

  /// Imports subscriptions from a selected OPML file
  Future<int> importOpml() async {
    try {
      final List<PlatformFile> result = await FilePicker.pickFiles(
        type: FileType.any,
        // allowedExtensions: ['opml', 'xml'],
      );

      if (result.isNotEmpty) {
        final PlatformFile file = result.first;
        String? xmlString;

        // Read file contents via path on disk or via readAsBytes() fallback
        if (file.path != null) {
          xmlString = await File(file.path!).readAsString();
        } else {
          final bytes = await file.readAsBytes();
          if (bytes.isNotEmpty) {
            xmlString = utf8.decode(bytes);
          }
        }

        if (xmlString != null && xmlString.isNotEmpty) {
          final importedFeeds = OpmlHelper.importFromOpml(xmlString);

          if (importedFeeds.isNotEmpty) {
            final box = await Hive.openBox('feeds_box');
            int addedCount = 0;

            for (var feed in importedFeeds) {
              // Avoid adding duplicate URLs
              final exists = state.any((f) => f.url == feed.url);
              if (!exists) {
                await box.put(feed.id, feed.toJson());
                state = [...state, feed];
                addedCount++;
              }
            }

            _syncCategories(state);
            return addedCount;
          }
        }
      }
      return 0;
    } catch (e) {
      debugPrint('OPML Import Error: $e');
      return -1;
    }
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

  Future<List<FeedItem>> _fetchAndCacheArticles() async {
    // Automatically flag refreshing state for ANY fetch operation (startup, background, or manual)
    ref.read(isRefreshingProvider.notifier).setRefreshing(true);

    try {
      final feeds = ref.read(libraryProvider);
      final articleBox = await Hive.openBox('articles_box');
      List<FeedItem> allArticles = [];

      // STAGE 1: Fetch and parse feed sources & basic items
      for (var feedSource in feeds) {
        try {
          final client = ref.read(httpClientProvider);
          final response = await fetchFeedString(
            client,
            feedSource.url,
          ).timeout(const Duration(seconds: 10));

          // Properly decode bytes as UTF-8 to prevent special character/mojibake errors
          final bodyString = utf8.decode(response.bodyBytes).trim();

          if (bodyString.startsWith('<!DOCTYPE html>') ||
              bodyString.startsWith('<html')) {
            continue;
          }

          bool parsedSuccessfully = false;

          try {
            final channel = RssFeed.parse(bodyString);
            if (channel.items != null) {
              for (var item in channel.items!) {
                String imageUrl = '';
                if (item.media?.contents?.isNotEmpty ?? false) {
                  imageUrl = item.media!.contents!.first.url ?? '';
                } else if (item.enclosure?.url != null) {
                  imageUrl = item.enclosure!.url!;
                }

                if (imageUrl.isEmpty) {
                  imageUrl =
                      FeedParserHelper.extractFirstImageUrl(
                        item.content?.value,
                      ) ??
                      FeedParserHelper.extractFirstImageUrl(item.description) ??
                      '';
                }

                final itemId =
                    item.guid ?? item.link ?? DateTime.now().toIso8601String();

                final existingData = articleBox.get(itemId);
                String? existingReadability;
                if (existingData != null) {
                  final oldItem = FeedItem.fromJson(
                    Map<String, dynamic>.from(existingData),
                  );
                  existingReadability = oldItem.cachedReadabilityBody;
                }

                final feedItem = FeedItem(
                  id: itemId,
                  link: item.link ?? item.guid ?? '',
                  title: item.title ?? 'Untitled Article',
                  subtitle: FeedParserHelper.cleanHtmlText(item.description),
                  author: item.author ?? feedSource.title,
                  body:
                      item.content?.value ??
                      item.description ??
                      'Full article body content unavailable.',
                  imageUrl: imageUrl,
                  feed: feedSource.title,
                  feedUrl: feedSource.url,
                  category: feedSource.category,
                  publishedAt: FeedParserHelper.parseFeedDate(item.pubDate),
                  isCached: true,
                  cachedReadabilityBody: existingReadability,
                );
                allArticles.add(feedItem);
                await articleBox.put(feedItem.id, feedItem.toJson());
              }
              parsedSuccessfully = true;
            }
          } catch (_) {}

          if (!parsedSuccessfully) {
            try {
              final atomFeed = AtomFeed.parse(bodyString);
              if (atomFeed.items != null) {
                for (var item in atomFeed.items!) {
                  String imageUrl =
                      FeedParserHelper.extractFirstImageUrl(item.content) ??
                      FeedParserHelper.extractFirstImageUrl(item.summary) ??
                      '';

                  final itemId =
                      item.id ??
                      item.links?.first.href ??
                      DateTime.now().toIso8601String();

                  final existingData = articleBox.get(itemId);
                  String? existingReadability;
                  if (existingData != null) {
                    final oldItem = FeedItem.fromJson(
                      Map<String, dynamic>.from(existingData),
                    );
                    existingReadability = oldItem.cachedReadabilityBody;
                  }

                  final feedItem = FeedItem(
                    id: itemId,
                    link: item.links?.first.href ?? item.id ?? '',
                    title: item.title ?? 'Untitled Article',
                    subtitle: FeedParserHelper.cleanHtmlText(
                      item.summary ?? item.content,
                    ),
                    author: item.authors?.first.name ?? feedSource.title,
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
                    ),
                    isCached: true,
                    cachedReadabilityBody: existingReadability,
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

      // STAGE 2: Pre-cache readability content for feeds configured with ReadingMode.reader
      for (int i = 0; i < allArticles.length; i++) {
        final article = allArticles[i];
        final matchingFeed = feeds.firstWhere(
          (f) => f.url == article.feedUrl || f.title == article.feed,
          orElse: () => feeds.first,
        );

        if (matchingFeed.readingMode == ReadingMode.reader &&
            (article.cachedReadabilityBody == null ||
                article.cachedReadabilityBody!.isEmpty)) {
          final candidateUrl = article.link;
          if (candidateUrl.startsWith('http://') ||
              candidateUrl.startsWith('https://')) {
            try {
              String? extractedMarkdown;
              final directResponse = await http
                  .get(
                    Uri.parse(candidateUrl),
                    headers: {
                      'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36',
                    },
                  )
                  .timeout(const Duration(seconds: 8));

              if (directResponse.statusCode == 200) {
                extractedMarkdown = ReadabilityHelper.extractCleanMarkdown(
                  directResponse.body,
                );
              }

              if (extractedMarkdown == null || extractedMarkdown.isEmpty) {
                final proxyUrl = 'https://r.jina.ai/$candidateUrl';
                final proxyResponse = await http
                    .get(
                      Uri.parse(proxyUrl),
                      headers: {
                        'Accept': 'application/json',
                        'X-Engine': 'browser',
                        'X-Proxy': 'auto',
                      },
                    )
                    .timeout(const Duration(seconds: 10));

                if (proxyResponse.statusCode == 200) {
                  final Map<String, dynamic> jsonResponse = jsonDecode(
                    proxyResponse.body,
                  );
                  extractedMarkdown = jsonResponse['data']?['content']?.trim();
                }
              }

              if (extractedMarkdown != null && extractedMarkdown.isNotEmpty) {
                final updatedArticle = article.copyWith(
                  cachedReadabilityBody: extractedMarkdown,
                );
                allArticles[i] = updatedArticle;
                await articleBox.put(
                  updatedArticle.id,
                  updatedArticle.toJson(),
                );
              }
            } catch (e) {
              debugPrint(
                'Failed to pre-cache reader view for ${article.title}: $e',
              );
            }
          }
        }
      }

      if (allArticles.isEmpty && articleBox.isNotEmpty) {
        allArticles = articleBox.values
            .map((e) => FeedItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }

      allArticles.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
      return allArticles;
    } finally {
      // Ensure the refreshing indicator is always reset when fetching completes or fails
      ref.read(isRefreshingProvider.notifier).setRefreshing(false);
    }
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
    _loadTheme();
    return ThemeMode.system;
  }

  Future<void> _loadTheme() async {
    final box = await Hive.openBox('settings_box');
    final savedMode = box.get('theme_mode', defaultValue: 'system');
    state = _parseThemeMode(savedMode);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    final box = await Hive.openBox('settings_box');
    await box.put('theme_mode', mode.name);
  }

  ThemeMode _parseThemeMode(String name) {
    switch (name) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);



// --- Typography Theme Provider (Literature, Space, Cozy) ---
class TypographyThemeNotifier extends Notifier<TypographyTheme> {
  @override
  TypographyTheme build() {
    _loadTypography();
    return TypographyTheme.literature;
  }

  Future<void> _loadTypography() async {
    final box = await Hive.openBox('settings_box');
    final savedTypo = box.get('typography_theme', defaultValue: 'literature');
    state = _parseTypography(savedTypo);
  }

  Future<void> setTypographyTheme(TypographyTheme typo) async {
    state = typo;
    final box = await Hive.openBox('settings_box');
    await box.put('typography_theme', typo.name);
  }

  TypographyTheme _parseTypography(String name) {
    switch (name) {
      case 'space':
        return TypographyTheme.space;
      case 'cozy':
        return TypographyTheme.cozy;
      default:
        return TypographyTheme.literature;
    }
  }
}

final typographyThemeProvider =
    NotifierProvider<TypographyThemeNotifier, TypographyTheme>(
      TypographyThemeNotifier.new,
    );

// --- Color Theme Provider (Espresso, Leaf, Parchment, Slate) ---
class ColorThemeNotifier extends Notifier<AppColorTheme> {
  @override
  AppColorTheme build() {
    _loadColorTheme();
    return AppColorTheme.espresso;
  }

  Future<void> _loadColorTheme() async {
    final box = await Hive.openBox('settings_box');
    final savedColor = box.get('color_theme', defaultValue: 'espresso');
    state = _parseColorTheme(savedColor);
  }

  Future<void> setColorTheme(AppColorTheme theme) async {
    state = theme;
    final box = await Hive.openBox('settings_box');
    await box.put('color_theme', theme.name);
  }

  AppColorTheme _parseColorTheme(String name) {
    switch (name) {
      case 'leaf':
        return AppColorTheme.leaf;
      case 'parchment':
        return AppColorTheme.parchment;
      case 'slate':
        return AppColorTheme.slate;
      case 'terracotta':
        return AppColorTheme.terracotta;
      case 'printingPress':
        return AppColorTheme.printingPress;
      default:
        return AppColorTheme.espresso;
    }
  }
}

final colorThemeProvider =
    NotifierProvider<ColorThemeNotifier, AppColorTheme>(
      ColorThemeNotifier.new,
    );