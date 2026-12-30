import 'package:broadsheet/core/custom_nav_rail.dart';
import 'package:broadsheet/core/theme.dart';
import 'package:broadsheet/features/feeds/category_feed_screen.dart';
import 'package:broadsheet/features/feeds/feed_home_screen.dart';
import 'package:broadsheet/features/layouts/broadsheet.dart';
import 'package:broadsheet/features/layouts/gallery.dart';
import 'package:broadsheet/features/layouts/layout_capacity_helper.dart';
import 'package:broadsheet/features/layouts/magazine.dart';
import 'package:broadsheet/features/library/feed_parser_helper.dart';
import 'package:broadsheet/features/library/library_provider.dart';
import 'package:broadsheet/features/library/opml_helper.dart';
import 'package:broadsheet/features/reader/article_header.dart';
import 'package:broadsheet/features/reader/article_view.dart';
import 'package:broadsheet/features/reader/reader_appearance_sheet.dart';
import 'package:broadsheet/features/reader/reader_markdown_style.dart';
import 'package:broadsheet/models/feed_item.dart';
import 'package:broadsheet/models/feed_source.dart';
import 'package:broadsheet/services/article_extractor_service.dart';
import 'package:broadsheet/services/headless_webview_extractor.dart';
import 'package:broadsheet/services/image_cache_service.dart';
import 'package:broadsheet/services/readability_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

FeedItem _makeArticle({
  required String id,
  required String feed,
  String category = 'World News',
  String imageUrl = '',
  DateTime? publishedAt,
}) {
  return FeedItem(
    id: id,
    link: 'https://example.com/articles/$id',
    title: 'Headline $id',
    subtitle: 'Summary for article $id',
    author: 'Reporter',
    body: '<p>Article body $id</p>',
    imageUrl: imageUrl,
    feed: feed,
    feedUrl: 'https://example.com/feeds/$feed.xml',
    category: category,
    publishedAt: publishedAt ?? DateTime.utc(2026, 1, 1, 12),
    isCached: true,
  );
}

void main() {
  group('FeedParserHelper', () {
    test('extractFirstImageUrl resolves relative src and decodes entities', () {
      const html = '<p><img data-src="/images/hero.jpg?a=1&amp;b=2" /></p>';
      final result = FeedParserHelper.extractFirstImageUrl(
        html,
        baseUri: Uri.parse('https://news.example.com/story/123'),
      );
      expect(result, 'https://news.example.com/images/hero.jpg?a=1&b=2');
    });

    test('cleanHtmlText strips markup and normalizes whitespace', () {
      const html = '<p>Hello   <strong>world</strong>\n\tfrom Broadsheet.</p>';
      expect(
        FeedParserHelper.cleanHtmlText(html),
        'Hello world from Broadsheet.',
      );
    });

    test('parseFeedDate parses ISO-8601, RFC-822, and respects fallback', () {
      final fallback = DateTime.utc(2025, 6, 1);

      expect(
        FeedParserHelper.parseFeedDate('2026-03-15T10:30:00Z'),
        DateTime.utc(2026, 3, 15, 10, 30),
      );
      expect(
        FeedParserHelper.parseFeedDate('Wed, 21 Oct 2026 07:28:00 GMT'),
        DateTime.utc(2026, 10, 21, 7, 28),
      );
      expect(
        FeedParserHelper.parseFeedDate(null, fallback: fallback),
        fallback,
      );
    });
  });

  group('ReadabilityHelper', () {
    test('removes clutter and resolves relative links and images', () {
      final html = '''
        <html>
          <body>
            <nav>Menu links</nav>
            <article>
              <h1>Breaking Story</h1>
              <p>Lead paragraph with <a href="/more">details</a> and <strong></strong>.</p>
              <img src="/img/photo.jpg" alt="Photo" />
              <blockquote>An important quote.</blockquote>
              <p>${'Body text content for readability threshold. ' * 6}</p>
            </article>
            <footer>Copyright notice</footer>
          </body>
        </html>
      ''';

      final markdown = ReadabilityHelper.extractCleanMarkdown(
        html,
        baseUri: Uri.parse('https://example.org/2026/story'),
      );

      expect(markdown, contains('# Breaking Story'));
      expect(markdown, contains('[details](https://example.org/more)'));
      expect(markdown, contains('![Photo](https://example.org/img/photo.jpg)'));
      expect(markdown, contains('> An important quote.'));
      expect(markdown, isNot(contains('Menu links')));
      expect(markdown, isNot(contains('Copyright notice')));
      expect(markdown, isNot(contains('****')));
    });
  });

  group('OpmlHelper', () {
    test('exportToOpml and importFromOpml round-trip grouped feeds', () {
      final feeds = [
        FeedSource(
          id: '1',
          url: 'https://example.com/world.xml',
          title: 'World Wire',
          category: 'World',
        ),
        FeedSource(
          id: '2',
          url: 'https://example.com/tech.xml',
          title: 'Tech Daily',
          category: 'Tech',
        ),
      ];

      final opml = OpmlHelper.exportToOpml(feeds);
      final imported = OpmlHelper.importFromOpml(opml);

      expect(imported.length, 2);
      expect(imported[0].title, 'World Wire');
      expect(imported[0].url, 'https://example.com/world.xml');
      expect(imported[0].category, 'World');
      expect(imported[1].category, 'Tech');
    });
  });

  group('ArticleExtractorService', () {
    test('isValidHttpUrl validates http and https URLs strictly', () {
      expect(
        ArticleExtractorService.isValidHttpUrl('https://example.com/rss'),
        isTrue,
      );
      expect(
        ArticleExtractorService.isValidHttpUrl('http://example.com/feed.xml'),
        isTrue,
      );
      expect(ArticleExtractorService.isValidHttpUrl('not a url'), isFalse);
      expect(ArticleExtractorService.isValidHttpUrl('ftp://example.com'), isFalse);
      expect(ArticleExtractorService.isValidHttpUrl('https://'), isFalse);
    });
  });

  group('FeedHomeScreen.getBalancedCategoryArticles', () {
    test('caps each feed at 5 when multiple feeds provide enough articles', () {
      final articles = [
        for (int i = 0; i < 8; i++)
          _makeArticle(
            id: 'a$i',
            feed: 'Feed A',
            publishedAt: DateTime.utc(2026, 1, 10, 12, i),
          ),
        for (int i = 0; i < 8; i++)
          _makeArticle(
            id: 'b$i',
            feed: 'Feed B',
            publishedAt: DateTime.utc(2026, 1, 9, 12, i),
          ),
      ];

      final balanced = FeedHomeScreen.getBalancedCategoryArticles(
        articles,
        'World News',
      );

      expect(balanced.length, 10);
      expect(balanced.where((a) => a.feed == 'Feed A').length, 5);
      expect(balanced.where((a) => a.feed == 'Feed B').length, 5);
      expect(
        balanced.first.publishedAt.isAfter(balanced.last.publishedAt),
        isTrue,
      );
    });

    test('allows single feed to overflow up to 10 when no other feeds exist', () {
      final articles = [
        for (int i = 0; i < 12; i++)
          _makeArticle(
            id: 'solo$i',
            feed: 'Solo Feed',
            publishedAt: DateTime.utc(2026, 1, 10, i),
          ),
      ];

      final balanced = FeedHomeScreen.getBalancedCategoryArticles(
        articles,
        'World News',
      );

      expect(balanced.length, 10);
    });
  });

  group('BroadsheetFeatureList widget', () {
    testWidgets('renders single article on wide layout without throwing', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1200, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final singleArticle = [_makeArticle(id: 'only1', feed: 'Daily Paper')];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BroadsheetFeatureList(categoryArticles: singleArticle),
            ),
          ),
        ),
      );

      expect(find.text('Headline only1'), findsOneWidget);
    });
  });

  group('LayoutCapacityHelper', () {
    test('picks complete-row target counts for wide and narrow layouts', () {
      expect(
        LayoutCapacityHelper.targetArticleCount(
          layout: 'List',
          availableWidth: 900,
        ),
        12,
      );
      expect(
        LayoutCapacityHelper.targetArticleCount(
          layout: 'Gallery',
          availableWidth: 900,
        ),
        12,
      );
      expect(
        LayoutCapacityHelper.targetArticleCount(
          layout: 'Gallery',
          availableWidth: 400,
        ),
        10,
      );
      expect(
        LayoutCapacityHelper.targetArticleCount(
          layout: 'Broadsheet',
          availableWidth: 900,
        ),
        12,
      );
      expect(
        LayoutCapacityHelper.targetArticleCount(
          layout: 'Magazine',
          availableWidth: 900,
        ),
        11,
      );
    });

    test('trims partial trailing rows while keeping undersized categories', () {
      final tenWithImage = [
        _makeArticle(
          id: 'img0',
          feed: 'Feed A',
          imageUrl: 'https://example.com/1.jpg',
        ),
        for (int i = 1; i < 10; i++) _makeArticle(id: 'a$i', feed: 'Feed A'),
      ];

      expect(
        LayoutCapacityHelper.trimToCompleteRows(
          tenWithImage,
          layout: 'Gallery',
          availableWidth: 900,
        ).length,
        8,
      );
      expect(
        LayoutCapacityHelper.trimToCompleteRows(
          tenWithImage,
          layout: 'List',
          availableWidth: 900,
        ).length,
        9,
      );
      expect(
        LayoutCapacityHelper.trimToCompleteRows(
          tenWithImage,
          layout: 'Magazine',
          availableWidth: 900,
        ).length,
        8,
      );
      expect(
        LayoutCapacityHelper.trimToCompleteRows(
          tenWithImage,
          layout: 'Broadsheet',
          availableWidth: 900,
        ).length,
        9,
      );

      // Categories with fewer than 1 row keep all articles.
      final twoArticles = tenWithImage.sublist(0, 2);
      expect(
        LayoutCapacityHelper.trimToCompleteRows(
          twoArticles,
          layout: 'Gallery',
          availableWidth: 900,
        ).length,
        2,
      );
    });

    test('getBalancedCategoryArticles fills wide Gallery with 12 articles', () {
      final articles = [
        for (int i = 0; i < 15; i++)
          _makeArticle(
            id: 'g$i',
            feed: i.isEven ? 'Feed A' : 'Feed B',
            publishedAt: DateTime.utc(2026, 2, 1, i),
          ),
      ];

      final balanced = FeedHomeScreen.getBalancedCategoryArticles(
        articles,
        'World News',
        layout: 'Gallery',
        availableWidth: 900,
      );

      expect(balanced.length, 12);
    });
  });

  group('CustomNavRail icon alignment', () {
    testWidgets('centers all icons horizontally when collapsed', (
      WidgetTester tester,
    ) async {
      final controller = AnimationController(
        vsync: const TestVSync(),
        duration: const Duration(milliseconds: 200),
      );
      addTearDown(controller.dispose);
      final widthAnimation = Tween<double>(begin: 72, end: 250).animate(
        controller,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            orderedCategoriesProvider.overrideWithValue(const ['World News']),
            isRefreshingProvider.overrideWith(_FakeRefreshNotifier.new),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: CustomNavRail(
                currentIndex: 0,
                onIndexChanged: (_) {},
                isSidebarExpanded: false,
                sidebarController: controller,
                widthAnimation: widthAnimation,
                onToggleSidebar: () {},
              ),
            ),
          ),
        ),
      );

      final menuCenterX = tester.getCenter(find.byIcon(Icons.menu)).dx;
      final editionCenterX = tester
          .getCenter(find.byIcon(Icons.article_outlined))
          .dx;
      final libraryCenterX = tester
          .getCenter(find.byIcon(Icons.folder_outlined))
          .dx;
      final settingsCenterX = tester
          .getCenter(find.byIcon(Icons.settings_outlined))
          .dx;
      final refreshCenterX = tester
          .getCenter(find.byIcon(Icons.refresh_outlined))
          .dx;

      expect(menuCenterX, closeTo(36.0, 0.5));
      expect(editionCenterX, closeTo(36.0, 0.5));
      expect(libraryCenterX, closeTo(36.0, 0.5));
      expect(settingsCenterX, closeTo(36.0, 0.5));
      expect(refreshCenterX, closeTo(36.0, 0.5));
    });
  });

  group('OPML order & layout metadata', () {
    test('preserves category order, layouts, and readingMode on round-trip', () {
      final feeds = [
        FeedSource(
          id: '1',
          url: 'https://example.com/world.xml',
          title: 'World Wire',
          category: 'World',
          readingMode: ReadingMode.feed,
        ),
        FeedSource(
          id: '2',
          url: 'https://example.com/tech.xml',
          title: 'Tech Daily',
          category: 'Tech',
          readingMode: ReadingMode.reader,
        ),
      ];

      final opml = OpmlHelper.exportToOpml(
        feeds,
        categoryOrder: const ['Tech', 'World'],
        categoryLayouts: const {'Tech': 'Magazine', 'World': 'Broadsheet'},
      );

      final result = OpmlHelper.importDetailedFromOpml(opml);
      expect(result.categoryOrder, ['Tech', 'World']);
      expect(result.categoryLayouts, {
        'Tech': 'Magazine',
        'World': 'Broadsheet',
      });
      expect(result.feeds.length, 2);
      expect(result.feeds.first.title, 'Tech Daily');
      expect(result.feeds.first.readingMode, ReadingMode.reader);
    });

    test('imports standard third-party OPML without Broadsheet attributes', () {
      const thirdPartyOpml = '''
<?xml version="1.0" encoding="UTF-8"?>
<opml version="2.0">
  <head><title>External Reader</title></head>
  <body>
    <outline text="Science" title="Science">
      <outline type="rss" text="Science Daily" xmlUrl="https://example.org/sci.xml" />
    </outline>
  </body>
</opml>
''';

      final result = OpmlHelper.importDetailedFromOpml(thirdPartyOpml);
      expect(result.feeds.length, 1);
      expect(result.categoryOrder, ['Science']);
      expect(result.categoryLayouts, isEmpty);
      expect(result.feeds.first.readingMode, ReadingMode.feed);
    });
  });

  group('Image-less layouts & unified ArticleHeader', () {
    testWidgets('GalleryTextCard shows feed, title, and excerpt', (
      WidgetTester tester,
    ) async {
      final article = _makeArticle(id: 'txt1', feed: 'The Review');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 220,
              height: 240,
              child: GalleryTextCard(article: article),
            ),
          ),
        ),
      );

      expect(find.text('THE REVIEW'), findsOneWidget);
      expect(find.text('Headline txt1'), findsOneWidget);
      expect(find.text('Summary for article txt1'), findsOneWidget);
      expect(find.byIcon(Icons.image_not_supported_outlined), findsNothing);
    });

    testWidgets('MagazineEditorialLayout renders image-less articles cleanly', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1200, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final articles = [
        _makeArticle(id: 'm1', feed: 'Alpha'),
        _makeArticle(id: 'm2', feed: 'Beta'),
        _makeArticle(id: 'm3', feed: 'Gamma'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MagazineEditorialLayout(categoryArticles: articles),
            ),
          ),
        ),
      );

      expect(find.text('Headline m1'), findsOneWidget);
      expect(find.text('Headline m2'), findsOneWidget);
      expect(find.text('Headline m3'), findsOneWidget);
      expect(find.byIcon(Icons.image_not_supported_outlined), findsNothing);
    });

    testWidgets('ArticleHeader keeps date and author consistent across modes', (
      WidgetTester tester,
    ) async {
      final article = _makeArticle(
        id: 'hdr1',
        feed: 'Broadsheet Daily',
        publishedAt: DateTime.utc(2026, 4, 12),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ArticleHeader(article: article, isWebReader: false)),
        ),
      );

      expect(find.text('BROADSHEET DAILY • April 12, 2026'), findsOneWidget);
      expect(find.text('Headline hdr1'), findsOneWidget);
      expect(find.text('By Reporter'), findsOneWidget);
      expect(find.text('WEB READER'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ArticleHeader(article: article, isWebReader: true)),
        ),
      );

      expect(find.text('BROADSHEET DAILY • April 12, 2026'), findsOneWidget);
      expect(find.text('Headline hdr1'), findsOneWidget);
      expect(find.text('By Reporter'), findsOneWidget);
      expect(find.text('WEB READER'), findsOneWidget);
    });
  });

  group('AppTheme & Reader typography', () {
    double contrastRatio(Color a, Color b) {
      final l1 = a.computeLuminance();
      final l2 = b.computeLuminance();
      final lighter = l1 > l2 ? l1 : l2;
      final darker = l1 > l2 ? l2 : l1;
      return (lighter + 0.05) / (darker + 0.05);
    }

    test('all 9 light and dark color schemes meet WCAG AA/AAA targets', () {
      for (final colorTheme in AppColorTheme.values) {
        for (final brightness in Brightness.values) {
          final scheme = AppTheme.getColorScheme(brightness, colorTheme);
          expect(
            contrastRatio(scheme.surface, scheme.onSurface),
            greaterThanOrEqualTo(10.0),
            reason: '${colorTheme.name} ($brightness) onSurface contrast',
          );
          expect(
            contrastRatio(scheme.surface, scheme.onSurfaceVariant),
            greaterThanOrEqualTo(5.5),
            reason: '${colorTheme.name} ($brightness) onSurfaceVariant contrast',
          );
          expect(
            contrastRatio(scheme.surface, scheme.outline),
            greaterThanOrEqualTo(4.5),
            reason: '${colorTheme.name} ($brightness) outline contrast',
          );
          expect(
            contrastRatio(scheme.surface, scheme.primary),
            greaterThanOrEqualTo(5.0),
            reason: '${colorTheme.name} ($brightness) primary contrast',
          );
        }
      }
    });

    test('all 5 typography themes and reader sizing build cleanly', () {
      for (final typo in TypographyTheme.values) {
        final rawTheme = AppTheme.getTheme(
          Brightness.light,
          typo,
          colorTheme: AppColorTheme.nordMist,
        );
        final theme = ThemeData.localize(
          rawTheme,
          rawTheme.typography.geometryThemeFor(ScriptCategory.englishLike),
        );
        expect(theme.textTheme.headlineMedium?.fontFamily, typo.headingFontFamily);
        expect(theme.textTheme.bodyLarge?.fontFamily, typo.bodyFontFamily);

        final mdStyle = buildReaderMarkdownStyleSheet(
          theme,
          typoTheme: typo,
          textSize: ReaderTextSize.large,
          lineSpacing: ReaderLineSpacing.relaxed,
        );
        expect(mdStyle.p?.fontSize, ReaderTextSize.large.fontSize);
        expect(mdStyle.p?.height, ReaderLineSpacing.relaxed.height);
      }
    });

    testWidgets('ArticleView renders subtitle in body font under Literature theme', (
      WidgetTester tester,
    ) async {
      final article = _makeArticle(id: 'sub1', feed: 'Literary Review');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            typographyThemeProvider.overrideWith(_FixedLiteratureNotifier.new),
            readerTextSizeProvider.overrideWith(_FixedTextSizeNotifier.new),
            readerLineSpacingProvider.overrideWith(
              _FixedLineSpacingNotifier.new,
            ),
            dimImagesInDarkModeProvider.overrideWith(_FixedDimImagesNotifier.new),
          ],
          child: MaterialApp(
            theme: AppTheme.getTheme(
              Brightness.light,
              TypographyTheme.literature,
            ),
            home: Scaffold(body: ArticleView(article: article)),
          ),
        ),
      );

      final subtitleWidget = tester.widget<Text>(
        find.text('Summary for article sub1'),
      );
      expect(subtitleWidget.style?.fontFamily, 'Merriweather');
      expect(subtitleWidget.style?.fontStyle, FontStyle.italic);
    });

    testWidgets(
      'ReaderAppearanceSheet keeps segment labels single-line on 360px phone',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              themeModeProvider.overrideWith(_FixedThemeModeNotifier.new),
              colorThemeProvider.overrideWith(_FixedColorThemeNotifier.new),
              typographyThemeProvider.overrideWith(_FixedLiteratureNotifier.new),
              readerTextSizeProvider.overrideWith(_FixedTextSizeNotifier.new),
              readerLineSpacingProvider.overrideWith(
                _FixedLineSpacingNotifier.new,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.getTheme(
                Brightness.light,
                TypographyTheme.literature,
              ),
              home: const Scaffold(body: ReaderAppearanceSheet()),
            ),
          ),
        );

        final mediumSize = tester.getSize(find.text('Medium'));
        final comfortableSize = tester.getSize(find.text('Comfortable'));
        expect(mediumSize.height, lessThan(26));
        expect(comfortableSize.height, lessThan(26));
      },
    );
  });

  group('ImageCacheService', () {
    test('extractMarkdownImageUrls extracts unique valid http(s) URLs', () {
      const md = '''
# Story
![Hero](https://example.com/hero.jpg)
![Duplicate](https://example.com/hero.jpg)
![Inline](http://example.com/diagram.png)
![Ignored](data:image/png;base64,abc)
![Third](https://example.com/third.webp)
''';

      expect(
        ImageCacheService.extractMarkdownImageUrls(md, maxCount: 2),
        [
          'https://example.com/hero.jpg',
          'http://example.com/diagram.png',
        ],
      );
    });

    test('precacheUrls skips cached entries, deduplicates, and filters invalid URLs', () async {
      final fakeManager = _FakeCacheManager(
        alreadyCached: {'https://example.com/cached.jpg'},
      );

      await ImageCacheService.precacheUrls(
        [
          'https://example.com/cached.jpg',
          'https://example.com/new1.jpg',
          'https://example.com/new1.jpg',
          'not-a-url',
          'https://example.com/new2.jpg',
        ],
        manager: fakeManager,
      );

      expect(fakeManager.downloadedUrls, [
        'https://example.com/new1.jpg',
        'https://example.com/new2.jpg',
      ]);
    });
  });

  group('Production readiness & resilience', () {
    test('FeedItem.fromJson tolerates malformed dates and missing fields', () {
      final item = FeedItem.fromJson({
        'id': 42,
        'title': '',
        'publishedAt': 'not-a-valid-date',
        'isCached': 'yes',
      });

      expect(item.id, '42');
      expect(item.title, 'Untitled Article');
      expect(item.category, 'General');
      expect(item.isCached, isTrue);
      expect(item.publishedAt, isA<DateTime>());
    });

    test('SyncResult formats offline, partial failure, and clean messages', () {
      const offlineWithCache = SyncResult(
        fetchedFeedCount: 0,
        failedFeedCount: 3,
        fetchedArticleCount: 0,
        totalCachedArticles: 24,
      );
      expect(
        offlineWithCache.toStatusMessage(),
        'Offline or feeds unreachable — showing 24 cached articles.',
      );

      const partialFailure = SyncResult(
        fetchedFeedCount: 2,
        failedFeedCount: 1,
        fetchedArticleCount: 18,
        totalCachedArticles: 40,
      );
      expect(
        partialFailure.toStatusMessage(),
        'Updated 18 articles (1 feed unreachable).',
      );

      const allGood = SyncResult(
        fetchedFeedCount: 3,
        failedFeedCount: 0,
        fetchedArticleCount: 30,
        totalCachedArticles: 45,
      );
      expect(allGood.toStatusMessage(), 'Updated 30 articles.');
    });

    test('LibraryNotifier.normalizeUrl adds https scheme and trims slash', () {
      expect(
        LibraryNotifier.normalizeUrl('  example.com/rss/  '),
        'https://example.com/rss',
      );
      expect(
        LibraryNotifier.normalizeUrl('http://legacy.example.org/feed.xml'),
        'http://legacy.example.org/feed.xml',
      );
      expect(LibraryNotifier.normalizeUrl('   '), '');
    });

    test('LayoutCapacityHelper.canonicalWidthBucket snaps to breakpoints', () {
      expect(LayoutCapacityHelper.canonicalWidthBucket(360), 0);
      expect(LayoutCapacityHelper.canonicalWidthBucket(720), 700);
      expect(LayoutCapacityHelper.canonicalWidthBucket(780), 768);
      expect(LayoutCapacityHelper.canonicalWidthBucket(1080), 800);
    });

    testWidgets('CategoryFeedScreen renders lazily with CustomScrollView', (
      WidgetTester tester,
    ) async {
      final manyArticles = [
        for (int i = 0; i < 40; i++)
          _makeArticle(
            id: 'cat$i',
            feed: 'World Wire',
            category: 'World News',
            publishedAt: DateTime.utc(2026, 5, 1, 0, i),
          ),
      ];

      for (final layout in const ['Broadsheet', 'Magazine', 'Gallery', 'List']) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              libraryProvider.overrideWith(
                () => _FixedLibraryNotifier(
                  LibraryState(
                    feeds: [
                      FeedSource(
                        id: '1',
                        url: 'https://example.com/feeds/World Wire.xml',
                        title: 'World Wire',
                        category: 'World News',
                      ),
                    ],
                    categoryOrder: const ['World News'],
                    categoryLayouts: {'World News': layout},
                  ),
                ),
              ),
              articlesProvider.overrideWith(
                () => _FixedArticlesNotifier(manyArticles),
              ),
              isRefreshingProvider.overrideWith(_FakeRefreshNotifier.new),
            ],
            child: const MaterialApp(
              home: CategoryFeedScreen(category: 'World News'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(CustomScrollView), findsOneWidget);
        expect(find.text('40 Stories'), findsOneWidget);
        expect(find.text('Headline cat0'), findsOneWidget);
      }
    });
  });

  group('On-device Tier 1 & Tier 2 article extraction (zero jina.ai)', () {
    test('extracts JSON-LD articleBody when DOM is JS-only', () {
      const html = '''
        <html>
          <head>
            <script type="application/ld+json">
              {
                "@context": "https://schema.org",
                "@type": "NewsArticle",
                "headline": "Deep Sea Discovery",
                "articleBody": "Researchers aboard an ocean exploration vessel have discovered a previously unknown hydrothermal vent ecosystem thriving two miles below the surface. Scientists say the new species shed light on how life adapts to extreme pressure and darkness without sunlight."
              }
            </script>
          </head>
          <body><div id="root">Loading...</div></body>
        </html>
      ''';

      final markdown = ReadabilityHelper.extractCleanMarkdown(html);
      expect(markdown, contains('hydrothermal vent ecosystem'));
      expect(ReadabilityHelper.isSubstantialArticle(markdown), isTrue);
    });

    test('discovers amphtml link and extracts picture + figcaption', () {
      final html = '''
        <html>
          <head><link rel="amphtml" href="/2026/story/amp" /></head>
          <body>
            <article>
              <figure>
                <picture>
                  <source srcset="/img/small.jpg 400w, /img/large.jpg 1200w" />
                  <img alt="Harbor view" />
                </picture>
                <figcaption>Morning fog over the harbor.</figcaption>
              </figure>
              <p>${'Long editorial prose with commas, detail, and narrative depth. ' * 5}</p>
            </article>
          </body>
        </html>
      ''';

      final base = Uri.parse('https://news.example.org/2026/story');
      expect(
        ReadabilityHelper.extractAmpUrl(html, baseUri: base),
        'https://news.example.org/2026/story/amp',
      );
      final md = ReadabilityHelper.extractCleanMarkdown(html, baseUri: base);
      expect(md, contains('![Harbor view](https://news.example.org/img/large.jpg)'));
      expect(md, contains('*Morning fog over the harbor.*'));
    });

    test('falls back from thin HTML to Tier 1B AMP without external proxies', () async {
      final requestedUrls = <String>[];
      final mockClient = MockClient((request) async {
        requestedUrls.add(request.url.toString());
        if (request.url.path == '/story') {
          return http.Response(
            '<html><head><link rel="amphtml" href="/story/amp" /></head>'
            '<body><div>Please enable JavaScript to view this page.</div></body></html>',
            200,
          );
        }
        if (request.url.path == '/story/amp') {
          return http.Response(
            '<html><body><article>'
            '<h1>AMP Full Story</h1>'
            '<p>${'Clean static AMP article text with plenty of reporting detail, quotes, and context. ' * 4}</p>'
            '</article></body></html>',
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final result = await ArticleExtractorService.extractArticle(
        mockClient,
        'https://news.example.org/story',
        allowWebViewFallback: false,
      );

      expect(result.hasContent, isTrue);
      expect(result.markdown, contains('# AMP Full Story'));
      expect(requestedUrls.any((u) => u.contains('jina.ai')), isFalse);
      expect(requestedUrls, [
        'https://news.example.org/story',
        'https://news.example.org/story/amp',
      ]);
    });

    test('falls back to Tier 2 on-device WebView on HTTP 403 without jina.ai', () async {
      final requestedUrls = <String>[];
      final mockClient = MockClient((request) async {
        requestedUrls.add(request.url.toString());
        return http.Response('Forbidden', 403);
      });

      HeadlessWebViewExtractor.debugExtractorOverride = (
        String url, {
        required Duration timeout,
      }) async {
        return HeadlessWebViewResult(
          html:
              '<div><h2>Hydrated Headline</h2><p>${'Extracted locally via bundled Mozilla Readability.js inside the locked-down headless WebView. ' * 3}</p></div>',
          finalUri: Uri.parse(url),
        );
      };
      addTearDown(() => HeadlessWebViewExtractor.debugExtractorOverride = null);

      final result = await ArticleExtractorService.extractArticle(
        mockClient,
        'https://protected.example.org/article',
      );

      expect(result.hasContent, isTrue);
      expect(result.markdown, contains('## Hydrated Headline'));
      expect(result.markdown, contains('Mozilla Readability.js'));
      expect(requestedUrls.any((u) => u.contains('jina.ai')), isFalse);
    });
  });
}

class _FixedLibraryNotifier extends LibraryNotifier {
  final LibraryState _fixedState;

  _FixedLibraryNotifier(this._fixedState);

  @override
  LibraryState build() => _fixedState;
}

class _FixedArticlesNotifier extends ArticlesNotifier {
  final List<FeedItem> _items;

  _FixedArticlesNotifier(this._items);

  @override
  Future<List<FeedItem>> build() async => _items;
}

class _FakeCacheManager extends Fake implements BaseCacheManager {
  final Set<String> alreadyCached;
  final List<String> downloadedUrls = [];

  _FakeCacheManager({this.alreadyCached = const {}});

  @override
  Future<FileInfo?> getFileFromCache(
    String key, {
    bool ignoreMemCache = false,
  }) async {
    if (alreadyCached.contains(key)) {
      return _FakeFileInfo();
    }
    return null;
  }

  @override
  Future<FileInfo> downloadFile(
    String url, {
    String? key,
    Map<String, String>? authHeaders,
    bool force = false,
  }) async {
    downloadedUrls.add(url);
    return _FakeFileInfo();
  }
}

class _FakeFileInfo extends Fake implements FileInfo {}

class _FakeRefreshNotifier extends RefreshNotifier {
  @override
  bool build() => false;
}

class _FixedThemeModeNotifier extends ThemeModeNotifier {
  @override
  ThemeMode build() => ThemeMode.light;
}

class _FixedColorThemeNotifier extends ColorThemeNotifier {
  @override
  AppColorTheme build() => AppColorTheme.espresso;
}

class _FixedLiteratureNotifier extends TypographyThemeNotifier {
  @override
  TypographyTheme build() => TypographyTheme.literature;
}

class _FixedTextSizeNotifier extends ReaderTextSizeNotifier {
  @override
  ReaderTextSize build() => ReaderTextSize.medium;
}

class _FixedLineSpacingNotifier extends ReaderLineSpacingNotifier {
  @override
  ReaderLineSpacing build() => ReaderLineSpacing.comfortable;
}

class _FixedDimImagesNotifier extends DimImagesInDarkModeNotifier {
  @override
  bool build() => true;
}
