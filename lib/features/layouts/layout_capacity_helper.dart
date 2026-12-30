import '../../models/feed_item.dart';

/// Computes layout-matched article counts for Today's Edition sections so
/// multi-column layouts never end with awkward blank slots.
class LayoutCapacityHelper {
  /// Breakpoints matching each layout widget's responsive width threshold.
  static const double listWideBreakpoint = 700;
  static const double galleryWideBreakpoint = 700;
  static const double magazineWideBreakpoint = 768;
  static const double broadsheetWideBreakpoint = 800;

  /// Snaps [availableWidth] to the discrete responsive breakpoint bucket used
  /// by layouts so memoized providers do not invalidate on sub-breakpoint resizes.
  static double canonicalWidthBucket(double availableWidth) {
    if (availableWidth >= broadsheetWideBreakpoint) {
      return broadsheetWideBreakpoint;
    }
    if (availableWidth >= magazineWideBreakpoint) {
      return magazineWideBreakpoint;
    }
    if (availableWidth >= listWideBreakpoint) {
      return listWideBreakpoint;
    }
    return 0;
  }

  /// Target number of articles to display for a given [layout] and
  /// [availableWidth] on Today's Edition.
  static int targetArticleCount({
    required String layout,
    required double availableWidth,
  }) {
    return switch (layout) {
      'Gallery' => availableWidth >= galleryWideBreakpoint ? 12 : 10,
      'Broadsheet' => availableWidth >= broadsheetWideBreakpoint ? 12 : 10,
      'Magazine' => availableWidth >= magazineWideBreakpoint ? 11 : 10,
      'List' || _ => availableWidth >= listWideBreakpoint ? 12 : 10,
    };
  }

  /// Maximum articles allowed from a single feed before overflow kicks in.
  static int maxPerFeedForTarget(int targetCount) => (targetCount / 2).ceil();

  /// Trims [articles] down to the largest count that forms complete rows for
  /// [layout] at [availableWidth], while preserving all items if there are
  /// fewer than one full row/header group.
  static List<FeedItem> trimToCompleteRows(
    List<FeedItem> articles, {
    required String layout,
    required double availableWidth,
  }) {
    final count = articles.length;
    if (count == 0) return articles;

    final int fittedCount = switch (layout) {
      'Gallery' => _fitGrid(
        count,
        columns: availableWidth >= galleryWideBreakpoint ? 4 : 2,
      ),
      'List' =>
        availableWidth >= listWideBreakpoint ? _fitGrid(count, columns: 3) : count,
      'Magazine' =>
        availableWidth >= magazineWideBreakpoint
            ? _fitHeaderPlusGrid(count, headerCount: 2, columns: 3)
            : count,
      'Broadsheet' =>
        availableWidth >= broadsheetWideBreakpoint
            ? _fitBroadsheetWide(articles)
            : count,
      _ => count,
    };

    if (fittedCount >= count) return articles;
    return articles.sublist(0, fittedCount);
  }

  static int _fitGrid(int count, {required int columns}) {
    if (count < columns) return count;
    return (count ~/ columns) * columns;
  }

  static int _fitHeaderPlusGrid(
    int count, {
    required int headerCount,
    required int columns,
  }) {
    if (count <= headerCount) return count;
    final remaining = count - headerCount;
    return headerCount + (remaining ~/ columns) * columns;
  }

  static int _fitBroadsheetWide(List<FeedItem> articles) {
    final count = articles.length;
    final bool hasImage = articles.any((a) => a.imageUrl.isNotEmpty);
    // Broadsheet wide top section displays 1 lead + 5 side (with image) or
    // 1 lead + 2 side (without image), followed by 3-column bottom rows.
    final int topCount = hasImage ? 6 : 3;
    return _fitHeaderPlusGrid(count, headerCount: topCount, columns: 3);
  }
}
