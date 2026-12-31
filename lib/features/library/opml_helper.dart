import 'package:xml/xml.dart';

import '../../models/feed_source.dart';

/// Structured result returned when parsing an OPML document.
class OpmlImportResult {
  final List<FeedSource> feeds;
  final List<String> categoryOrder;
  final Map<String, String> categoryLayouts;

  const OpmlImportResult({
    required this.feeds,
    this.categoryOrder = const [],
    this.categoryLayouts = const {},
  });
}

class OpmlHelper {
  /// Standard OPML 2.0 extension namespace for Broadsheet-specific attributes
  /// (`broadsheet:layout` on category outlines and `broadsheet:readingMode` on
  /// feed outlines). Other RSS/Atom apps safely ignore unknown namespaced
  /// attributes while reading standard `text`, `title`, `type`, `xmlUrl`, and
  /// `htmlUrl` attributes.
  static const String broadsheetNamespace =
      'https://github.com/goalcoffee/broadsheet/opml';

  static const Set<String> validLayouts = {
    'Broadsheet',
    'Magazine',
    'Gallery',
    'List',
  };

  /// Generates a valid OPML 2.0 XML string grouped by category.
  ///
  /// Categories are emitted in [categoryOrder] (preserving order naturally in
  /// XML document order), and each category `<outline>` carries an optional
  /// `broadsheet:layout` attribute for round-trip restoration in Broadsheet.
  static String exportToOpml(
    List<FeedSource> feeds, {
    List<String> categoryOrder = const [],
    Map<String, String> categoryLayouts = const {},
  }) {
    final builder = XmlBuilder();
    builder.declaration(encoding: 'UTF-8');
    builder.element(
      'opml',
      attributes: {
        'version': '2.0',
        'xmlns:broadsheet': broadsheetNamespace,
      },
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

            final orderedCategories = <String>[
              for (final cat in categoryOrder)
                if (grouped.containsKey(cat)) cat,
              for (final cat in grouped.keys)
                if (!categoryOrder.contains(cat)) cat,
            ];

            for (final category in orderedCategories) {
              final categoryFeeds = grouped[category]!;
              final layout = categoryLayouts[category];
              final categoryAttributes = <String, String>{
                'text': category,
                'title': category,
                if (layout != null && validLayouts.contains(layout))
                  'broadsheet:layout': layout,
              };

              builder.element(
                'outline',
                attributes: categoryAttributes,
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
                        'broadsheet:readingMode': feed.readingMode.name,
                      },
                    );
                  }
                },
              );
            }
          },
        );
      },
    );

    return builder.buildDocument().toXmlString(pretty: true);
  }

  /// Parses an OPML XML string into a list of [FeedSource] objects.
  static List<FeedSource> importFromOpml(String xmlString) {
    return importDetailedFromOpml(xmlString).feeds;
  }

  /// Parses an OPML XML string and preserves category order, Broadsheet layout
  /// preferences, and per-feed reading modes when present.
  static OpmlImportResult importDetailedFromOpml(String xmlString) {
    final document = XmlDocument.parse(xmlString);
    final List<FeedSource> importedFeeds = [];
    final List<String> categoryOrder = [];
    final Map<String, String> categoryLayouts = {};

    final body = document.findAllElements('body').firstOrNull;
    if (body == null) {
      return const OpmlImportResult(feeds: []);
    }

    final baseTimestamp = DateTime.now().millisecondsSinceEpoch;

    void recordCategory(String category, String? layout) {
      if (!categoryOrder.contains(category)) {
        categoryOrder.add(category);
      }
      if (layout != null && validLayouts.contains(layout)) {
        categoryLayouts[category] = layout;
      }
    }

    for (final topOutline in body.findElements('outline')) {
      final categoryText =
          (topOutline.getAttribute('text') ??
                  topOutline.getAttribute('title') ??
                  'General')
              .trim();
      final resolvedCategory = categoryText.isEmpty ? 'General' : categoryText;
      final childOutlines = topOutline.findElements('outline').toList();

      if (childOutlines.isNotEmpty) {
        // Nested structure (Category folder -> Feeds)
        final layoutAttr = _readBroadsheetAttr(topOutline, 'layout');
        bool addedAnyInCategory = false;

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
            final readingMode = _parseReadingMode(
              _readBroadsheetAttr(feedOutline, 'readingMode'),
            );
            importedFeeds.add(
              FeedSource(
                id: '${baseTimestamp}_${importedFeeds.length}',
                url: url,
                title: title.isEmpty ? 'Untitled Feed' : title,
                category: resolvedCategory,
                readingMode: readingMode,
              ),
            );
            addedAnyInCategory = true;
          }
        }

        if (addedAnyInCategory) {
          recordCategory(resolvedCategory, layoutAttr);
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
          final rawCategory =
              (topOutline.getAttribute('category') ?? 'General').trim();
          final flatCategory = rawCategory.isEmpty ? 'General' : rawCategory;
          final readingMode = _parseReadingMode(
            _readBroadsheetAttr(topOutline, 'readingMode'),
          );

          importedFeeds.add(
            FeedSource(
              id: '${baseTimestamp}_${importedFeeds.length}',
              url: url,
              title: title.isEmpty ? 'Untitled Feed' : title,
              category: flatCategory,
              readingMode: readingMode,
            ),
          );
          recordCategory(flatCategory, _readBroadsheetAttr(topOutline, 'layout'));
        }
      }
    }

    return OpmlImportResult(
      feeds: importedFeeds,
      categoryOrder: categoryOrder,
      categoryLayouts: categoryLayouts,
    );
  }

  static String? _readBroadsheetAttr(XmlElement element, String localName) {
    return (element.getAttribute(localName, namespace: broadsheetNamespace) ??
            element.getAttribute('broadsheet:$localName'))
        ?.trim();
  }

  static ReadingMode _parseReadingMode(String? rawMode) {
    if (rawMode == null || rawMode.isEmpty) return ReadingMode.feed;
    return ReadingMode.values.firstWhere(
      (mode) => mode.name == rawMode,
      orElse: () => ReadingMode.feed,
    );
  }
}