import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/feed_item.dart';
import '../../services/article_navigation_helper.dart';
import 'broadsheet.dart';
import 'gallery.dart';
import 'listview.dart';
import 'magazine.dart';
import '../library/library_provider.dart';

class DynamicArticleLayout extends ConsumerWidget {
  final List<FeedItem> categoryArticles;

  const DynamicArticleLayout({super.key, required this.categoryArticles});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final libraryNotifier = ref.read(libraryProvider.notifier);
    final categoryLayout = libraryNotifier.getLayoutForCategory(
      categoryArticles[0].category,
    );
    return switch (categoryLayout) {
      'Broadsheet' => BroadsheetFeatureList(
        categoryArticles: categoryArticles,
        onArticleTap: (article) =>
            ArticleNavigationHelper.openArticle(context, ref, article),
      ),
      'Magazine' => MagazineEditorialLayout(
        categoryArticles: categoryArticles,
        onArticleTap: (article) =>
            ArticleNavigationHelper.openArticle(context, ref, article),
      ),
      'Gallery' => GalleryList(
        categoryArticles: categoryArticles,
        onArticleTap: (article) =>
            ArticleNavigationHelper.openArticle(context, ref, article),
      ),
      'List' || _ => SimpleArticlesList(
        categoryArticles: categoryArticles,
        onArticleTap: (article) =>
            ArticleNavigationHelper.openArticle(context, ref, article),
      ),
    };
  }
}
