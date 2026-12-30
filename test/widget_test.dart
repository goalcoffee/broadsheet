import 'package:broadsheet/features/feeds/feed_home_screen.dart';
import 'package:broadsheet/features/layouts/broadsheet.dart';
import 'package:broadsheet/features/library/feed_parser_helper.dart';
import 'package:broadsheet/features/library/opml_helper.dart';
import 'package:broadsheet/models/feed_item.dart';
import 'package:broadsheet/models/feed_source.dart';
import 'package:broadsheet/services/article_extractor_service.dart';
import 'package:broadsheet/services/readability_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
