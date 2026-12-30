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
              crossAxisSpacing: 24,
              mainAxisSpacing: 20,
              childAspectRatio: 2.2,
            ),
            itemCount: categoryArticles.length,
            itemBuilder: (context, index) {
              return _buildArticleItem(context, categoryArticles[index]);
            },
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: categoryArticles.length,
          separatorBuilder: (_, _) => Divider(height: 24, color: outlineColor),
          itemBuilder: (context, index) {
            return _buildArticleItem(context, categoryArticles[index]);
          },
        );
      },
    );
  }

  Widget _buildArticleItem(BuildContext context, FeedItem article) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: () => onArticleTap?.call(article),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Text(
            article.title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            article.subtitle,
            maxLines: 6,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 6),
          Text(
            article.feed,
            style: TextStyle(
              color: colorScheme.outline,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}