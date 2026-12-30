import 'package:flutter/material.dart';

import '../../core/widgets/article_network_image.dart';
import '../../models/feed_item.dart';

class GalleryList extends StatelessWidget {
  final List<FeedItem> categoryArticles;
  final void Function(FeedItem)? onArticleTap;

  const GalleryList({
    super.key,
    required this.categoryArticles,
    this.onArticleTap,
  });

  @override
  Widget build(BuildContext context) {
    if (categoryArticles.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isWide = constraints.maxWidth >= 700;
        final int crossAxisCount = isWide ? 4 : 2;
        final double cardWidth =
            (constraints.maxWidth - (crossAxisCount - 1) * 16) / crossAxisCount;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 0.9,
          ),
          itemCount: categoryArticles.length,
          itemBuilder: (context, index) {
            final article = categoryArticles[index];
            return InkWell(
              onTap: () => onArticleTap?.call(article),
              child: article.imageUrl.isNotEmpty
                  ? GalleryPhotoCard(article: article, cardWidth: cardWidth)
                  : GalleryTextCard(article: article),
            );
          },
        );
      },
    );
  }
}

class GalleryPhotoCard extends StatelessWidget {
  final FeedItem article;
  final double cardWidth;

  const GalleryPhotoCard({
    super.key,
    required this.article,
    this.cardWidth = 240,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ArticleNetworkImage(
              imageUrl: article.imageUrl,
              width: double.infinity,
              logicalCacheWidth: cardWidth,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              article.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GalleryTextCard extends StatelessWidget {
  final FeedItem article;

  const GalleryTextCard({super.key, required this.article});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Text(
          article.title,
          maxLines: 5,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}