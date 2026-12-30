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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (categoryArticles.isEmpty) return const SizedBox.shrink();

    // Watch libraryProvider so category layout updates rebuild immediately.
    ref.watch(libraryProvider);
    final categoryLayout = ref
        .read(libraryProvider.notifier)
        .getLayoutForCategory(categoryArticles.first.category);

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
