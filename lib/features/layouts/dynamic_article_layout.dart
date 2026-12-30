import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/feed_item.dart';
import '../../services/article_navigation_helper.dart';
import '../library/library_provider.dart';
import 'broadsheet.dart';
import 'gallery.dart';
import 'listview.dart';
import 'magazine.dart';

class DynamicArticleLayout extends ConsumerWidget {
  final List<FeedItem> categoryArticles;

  const DynamicArticleLayout({super.key, required this.categoryArticles});

  /// Builds lazy slivers for a full category page so long feeds avoid
  /// `SingleChildScrollView` + `shrinkWrap: true`.
  static List<Widget> buildSlivers(
    BuildContext context,
    WidgetRef ref, {
    required String categoryLayout,
    required List<FeedItem> categoryArticles,
    required double maxWidth,
  }) {
    if (categoryArticles.isEmpty) return const [];

    void handleTap(FeedItem article) =>
        ArticleNavigationHelper.openArticle(context, ref, article);

    return switch (categoryLayout) {
      'Magazine' => MagazineEditorialLayout.buildSlivers(
        context,
        categoryArticles: categoryArticles,
        maxWidth: maxWidth,
        onArticleTap: handleTap,
      ),
      'Gallery' => GalleryList.buildSlivers(
        categoryArticles: categoryArticles,
        maxWidth: maxWidth,
        onArticleTap: handleTap,
      ),
      'List' => SimpleArticlesList.buildSlivers(
        context,
        categoryArticles: categoryArticles,
        maxWidth: maxWidth,
        onArticleTap: handleTap,
      ),
      'Broadsheet' || _ => BroadsheetFeatureList.buildSlivers(
        context,
        categoryArticles: categoryArticles,
        maxWidth: maxWidth,
        onArticleTap: handleTap,
      ),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (categoryArticles.isEmpty) return const SizedBox.shrink();

    final category = categoryArticles.first.category;
    final categoryLayout = ref.watch(
      libraryProvider.select((s) => s.layoutForCategory(category)),
    );

    void handleTap(FeedItem article) =>
        ArticleNavigationHelper.openArticle(context, ref, article);

    return switch (categoryLayout) {
      'Magazine' => MagazineEditorialLayout(
        categoryArticles: categoryArticles,
        onArticleTap: handleTap,
      ),
      'Gallery' => GalleryList(
        categoryArticles: categoryArticles,
        onArticleTap: handleTap,
      ),
      'List' => SimpleArticlesList(
        categoryArticles: categoryArticles,
        onArticleTap: handleTap,
      ),
      'Broadsheet' || _ => BroadsheetFeatureList(
        categoryArticles: categoryArticles,
        onArticleTap: handleTap,
      ),
    };
  }
}
