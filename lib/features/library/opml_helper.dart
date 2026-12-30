import 'package:xml/xml.dart';

import '../../models/feed_source.dart';

class OpmlHelper {
  /// Generates a valid OPML XML string grouped by category from a list of feeds.
  static String exportToOpml(List<FeedSource> feeds) {
    final builder = XmlBuilder();
    builder.declaration(encoding: 'UTF-8');
    builder.element(
      'opml',
      attributes: {'version': '2.0'},
      nest: () {
        builder.element(
          'head',
          nest: () {
            builder.element('title', nest: 'Broadsheet RSS Subscriptions');
          },
        );
        builder.element(
          'body',
          nest: () {
            final Map<String, List<FeedSource>> grouped = {};
            for (final feed in feeds) {
              grouped.putIfAbsent(feed.category, () => []).add(feed);
            }

            grouped.forEach((category, categoryFeeds) {
              builder.element(
                'outline',
                attributes: {'text': category, 'title': category},
                nest: () {
                  for (final feed in categoryFeeds) {
                    builder.element(
                      'outline',
                      attributes: {
                        'type': 'rss',
                        'text': feed.title,
                        'title': feed.title,
                        'xmlUrl': feed.url,
                        'htmlUrl': feed.url,
                      },
                    );
                  }
                },
              );
            });
          },
        );
      },
    );

    return builder.buildDocument().toXmlString(pretty: true);
  }

  /// Parses an OPML XML string into a list of [FeedSource] objects.
  static List<FeedSource> importFromOpml(String xmlString) {
    final document = XmlDocument.parse(xmlString);
    final List<FeedSource> importedFeeds = [];

    final body = document.findAllElements('body').firstOrNull;
    if (body == null) return importedFeeds;

    final baseTimestamp = DateTime.now().millisecondsSinceEpoch;

    for (final topOutline in body.findElements('outline')) {
      final categoryText =
          (topOutline.getAttribute('text') ??
                  topOutline.getAttribute('title') ??
                  'General')
              .trim();
      final childOutlines = topOutline.findElements('outline').toList();

      if (childOutlines.isNotEmpty) {
        // Nested structure (Category folder -> Feeds)
        for (final feedOutline in childOutlines) {
          final title =
              (feedOutline.getAttribute('text') ??
                      feedOutline.getAttribute('title') ??
                      'Untitled Feed')
                  .trim();
          final url =
              (feedOutline.getAttribute('xmlUrl') ??
                      feedOutline.getAttribute('htmlUrl') ??
                      '')
                  .trim();

          if (url.isNotEmpty) {
            importedFeeds.add(
              FeedSource(
                id: '${baseTimestamp}_${importedFeeds.length}',
                url: url,
                title: title.isEmpty ? 'Untitled Feed' : title,
                category: categoryText.isEmpty ? 'General' : categoryText,
              ),
            );
          }
        }
      } else {
        // Flat structure or direct feed outline
        final title =
            (topOutline.getAttribute('text') ??
                    topOutline.getAttribute('title') ??
                    'Untitled Feed')
                .trim();
        final url =
            (topOutline.getAttribute('xmlUrl') ??
                    topOutline.getAttribute('htmlUrl') ??
                    '')
                .trim();

        if (url.isNotEmpty) {
          final category =
              (topOutline.getAttribute('category') ?? 'General').trim();
          importedFeeds.add(
            FeedSource(
              id: '${baseTimestamp}_${importedFeeds.length}',
              url: url,
              title: title.isEmpty ? 'Untitled Feed' : title,
              category: category.isEmpty ? 'General' : category,
            ),
          );
        }
      }
    }

    return importedFeeds;
  }
}