import 'package:xml/xml.dart';
import '../../models/feed_source.dart';

class OpmlHelper {
  /// Generates a valid OPML XML string grouped by category from a list of feeds.
  static String exportToOpml(List<FeedSource> feeds) {
    final builder = XmlBuilder();
    builder.declaration(encoding: 'UTF-8');
    builder.element('opml', attributes: {'version': '2.0'}, nest: () {
      builder.element('head', nest: () {
        builder.element('title', nest: 'Broadsheet RSS Subscriptions');
      });
      builder.element('body', nest: () {
        // Group feeds by category
        final Map<String, List<FeedSource>> grouped = {};
        for (var feed in feeds) {
          grouped.putIfAbsent(feed.category, () => []).add(feed);
        }

        grouped.forEach((category, categoryFeeds) {
          builder.element('outline', attributes: {
            'text': category,
            'title': category,
          }, nest: () {
            for (var feed in categoryFeeds) {
              builder.element('outline', attributes: {
                'type': 'rss',
                'text': feed.title,
                'title': feed.title,
                'xmlUrl': feed.url,
                'htmlUrl': feed.url,
              });
            }
          });
        });
      });
    });

    return builder.buildDocument().toXmlString(pretty: true);
  }

  /// Parses an OPML XML string into a list of [FeedSource] objects.
  static List<FeedSource> importFromOpml(String xmlString) {
    final document = XmlDocument.parse(xmlString);
    final List<FeedSource> importedFeeds = [];
    
    // Find all outline nodes in the body
    final body = document.findAllElements('body').firstOrNull;
    if (body == null) return importedFeeds;

    // Check if outlines are nested inside category folders or flat
    for (var topOutline in body.findElements('outline')) {
      final categoryText = topOutline.getAttribute('text') ?? topOutline.getAttribute('title') ?? 'General';
      final childOutlines = topOutline.findElements('outline').toList();

      if (childOutlines.isNotEmpty) {
        // Nested structure (Category folder -> Feeds)
        for (var feedOutline in childOutlines) {
          final title = feedOutline.getAttribute('text') ?? feedOutline.getAttribute('title') ?? 'Untitled Feed';
          final url = feedOutline.getAttribute('xmlUrl') ?? feedOutline.getAttribute('htmlUrl');

          if (url != null && url.isNotEmpty) {
            importedFeeds.add(FeedSource(
              id: '${DateTime.now().millisecondsSinceEpoch}${importedFeeds.length}',
              url: url,
              title: title,
              category: categoryText,
            ));
          }
        }
      } else {
        // Flat structure or direct feed outline
        final type = topOutline.getAttribute('type');
        final title = topOutline.getAttribute('text') ?? topOutline.getAttribute('title') ?? 'Untitled Feed';
        final url = topOutline.getAttribute('xmlUrl') ?? topOutline.getAttribute('htmlUrl');

        if (type == 'rss' || url != null) {
          importedFeeds.add(FeedSource(
            id: '${DateTime.now().millisecondsSinceEpoch}${importedFeeds.length}',
            url: url ?? '',
            title: title,
            category: topOutline.getAttribute('category') ?? 'General',
          ));
        }
      }
    }

    return importedFeeds;
  }
}