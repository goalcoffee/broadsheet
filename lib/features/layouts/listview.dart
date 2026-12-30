import 'package:flutter/material.dart';

import '../../models/feed_item.dart';

class SimpleArticlesList extends StatelessWidget {
  final List<FeedItem> categoryArticles;
  final void Function(FeedItem)? onArticleTap;

  const SimpleArticlesList({
    super.key,
    required this.categoryArticles,
    this.onArticleTap,
  });

  /// Builds lazy slivers for full-category scrolling without `shrinkWrap`.
  static List<Widget> buildSlivers(
    BuildContext context, {
    required List<FeedItem> categoryArticles,
    required double maxWidth,
    void Function(FeedItem)? onArticleTap,
  }) {
    if (categoryArticles.isEmpty) return const [];

    final colorScheme = Theme.of(context).colorScheme;
    final outlineColor = colorScheme.outline.withValues(alpha: 0.3);
    final bool isWide = maxWidth >= 700;

    if (isWide) {
      return [
        SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 28,
            mainAxisSpacing: 24,
            mainAxisExtent: 156,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) => _buildArticleItemStatic(
              context,
              categoryArticles[index],
              isGridCell: true,
              onArticleTap: onArticleTap,
            ),
            childCount: categoryArticles.length,
          ),
        ),
      ];
    }

    return [
      SliverList.separated(
        itemCount: categoryArticles.length,
        separatorBuilder: (_, _) => Divider(height: 28, color: outlineColor),
        itemBuilder: (context, index) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: _buildArticleItemStatic(
            context,
            categoryArticles[index],
            isGridCell: false,
            onArticleTap: onArticleTap,
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (categoryArticles.isEmpty) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    final outlineColor = colorScheme.outline.withValues(alpha: 0.3);

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isWide = constraints.maxWidth >= 700;

        if (isWide) {
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 28,
              mainAxisSpacing: 24,
              mainAxisExtent: 156,
            ),
            itemCount: categoryArticles.length,
            itemBuilder: (context, index) {
              return _buildArticleItemStatic(
                context,
                categoryArticles[index],
                isGridCell: true,
                onArticleTap: onArticleTap,
              );
            },
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: categoryArticles.length,
          separatorBuilder: (_, _) => Divider(height: 28, color: outlineColor),
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: _buildArticleItemStatic(
                context,
                categoryArticles[index],
                isGridCell: false,
                onArticleTap: onArticleTap,
              ),
            );
          },
        );
      },
    );
  }

  static Widget _buildArticleItemStatic(
    BuildContext context,
    FeedItem article, {
    required bool isGridCell,
    void Function(FeedItem)? onArticleTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: () => onArticleTap?.call(article),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Text(
            article.feed.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colorScheme.outline,
              fontSize: 10,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            article.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 1.25,
              letterSpacing: -0.2,
            ),
          ),
          if (article.subtitle.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              article.subtitle,
              maxLines: isGridCell ? 2 : 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}