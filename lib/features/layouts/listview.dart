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

    final outlineColor = Theme.of(context).colorScheme.outline.withValues(alpha: 0.3);

    return LayoutBuilder(
      builder: (context, constraints) {
        bool isWide = constraints.maxWidth >= 700;
        int crossAxisCount = isWide ? 3 : 1;

        if (isWide) {
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: 24,
              mainAxisSpacing: 20,
              childAspectRatio: 2.2,
            ),
            itemCount: categoryArticles.length,
            itemBuilder: (context, index) {
              return _buildArticleItem(categoryArticles[index]);
            },
          );
        } else {
          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: categoryArticles.length,
            separatorBuilder: (_, _) => Divider(
              height: 24,
              color: outlineColor,
            ),
            itemBuilder: (context, index) {
              return _buildArticleItem(categoryArticles[index]);
            },
          );
        }
      },
    );
  }

  Widget _buildArticleItem(FeedItem article) {
    return InkWell(
      onTap: () => onArticleTap?.call(article),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                article.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                article.subtitle,
                maxLines: 8,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              ),
              const SizedBox(height: 6),
              Text(
                article.feed,
                style: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}