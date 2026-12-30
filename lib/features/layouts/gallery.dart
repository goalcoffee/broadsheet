import 'package:flutter/material.dart';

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
    return LayoutBuilder(
      builder: (context, constraints) {
        bool isWide = constraints.maxWidth >= 700;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isWide ? 4 : 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 0.9,
          ),
          itemCount: categoryArticles.length,
          itemBuilder: (context, index) {
            return InkWell(
              onTap: () => onArticleTap?.call(categoryArticles[index]),
              child: categoryArticles[index].imageUrl.isNotEmpty
                  ? GalleryPhotoCard(article: categoryArticles[index])
                  : GalleryTextCard(article: categoryArticles[index]),
            );
          },
        );
      },
    );
  }
}

class GalleryPhotoCard extends StatelessWidget {
  final FeedItem article;

  const GalleryPhotoCard({super.key, required this.article});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Expanded ensures the image takes available space without overflowing
          Expanded(
            child: Image.network(
              article.imageUrl,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: Colors.grey.shade300,
                child: const Icon(
                  Icons.image_not_supported,
                  color: Colors.grey,
                ),
              ),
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
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}