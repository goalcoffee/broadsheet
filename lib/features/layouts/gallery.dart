import 'package:flutter/material.dart';

import '../../core/widgets/article_network_image.dart';
import '../../models/feed_item.dart';
import '../library/feed_parser_helper.dart';

class GalleryList extends StatelessWidget {
  final List<FeedItem> categoryArticles;
  final void Function(FeedItem)? onArticleTap;

  const GalleryList({
    super.key,
    required this.categoryArticles,
    this.onArticleTap,
  });

  /// Builds a lazy `SliverGrid` for full-category scrolling without `shrinkWrap`.
  static List<Widget> buildSlivers({
    required List<FeedItem> categoryArticles,
    required double maxWidth,
    void Function(FeedItem)? onArticleTap,
  }) {
    if (categoryArticles.isEmpty) return const [];

    final bool isWide = maxWidth >= 700;
    final int crossAxisCount = isWide ? 4 : 2;
    final double cardWidth =
        (maxWidth - (crossAxisCount - 1) * 16) / crossAxisCount;

    return [
      SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 0.9,
        ),
        delegate: SliverChildBuilderDelegate((context, index) {
          final article = categoryArticles[index];
          return _AdaptiveGalleryCard(
            article: article,
            cardWidth: cardWidth,
            onTap: () => onArticleTap?.call(article),
          );
        }, childCount: categoryArticles.length),
      ),
    ];
  }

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
            return _AdaptiveGalleryCard(
              article: article,
              cardWidth: cardWidth,
              onTap: () => onArticleTap?.call(article),
            );
          },
        );
      },
    );
  }
}

class _AdaptiveGalleryCard extends StatefulWidget {
  final FeedItem article;
  final double cardWidth;
  final VoidCallback onTap;

  const _AdaptiveGalleryCard({
    required this.article,
    required this.cardWidth,
    required this.onTap,
  });

  @override
  State<_AdaptiveGalleryCard> createState() => _AdaptiveGalleryCardState();
}

class _AdaptiveGalleryCardState extends State<_AdaptiveGalleryCard> {
  bool _imageFailed = false;

  @override
  void didUpdateWidget(covariant _AdaptiveGalleryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.article.imageUrl != widget.article.imageUrl) {
      _imageFailed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasUsableImage = widget.article.imageUrl.isNotEmpty && !_imageFailed;

    return InkWell(
      onTap: widget.onTap,
      child: hasUsableImage
          ? GalleryPhotoCard(
              article: widget.article,
              cardWidth: widget.cardWidth,
              onImageError: () {
                if (mounted && !_imageFailed) {
                  setState(() => _imageFailed = true);
                }
              },
            )
          : GalleryTextCard(article: widget.article),
    );
  }
}

class GalleryPhotoCard extends StatelessWidget {
  final FeedItem article;
  final double cardWidth;
  final VoidCallback? onImageError;

  const GalleryPhotoCard({
    super.key,
    required this.article,
    this.cardWidth = 240,
    this.onImageError,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final outlineColor = colorScheme.outline.withValues(alpha: 0.22);

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(side: BorderSide(color: outlineColor)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ArticleNetworkImage(
              imageUrl: article.imageUrl,
              width: double.infinity,
              logicalCacheWidth: cardWidth,
              onError: onImageError,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10.0, 8.0, 10.0, 10.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  article.feed.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.outline,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  article.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    height: 1.2,
                  ),
                ),
              ],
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

  String _resolveExcerpt() {
    final subtitle = article.subtitle.trim();
    if (subtitle.isNotEmpty) return subtitle;
    final cleanedBody = FeedParserHelper.cleanHtmlText(article.body);
    if (cleanedBody == 'Full article body content unavailable.') return '';
    return cleanedBody;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final outlineColor = colorScheme.outline.withValues(alpha: 0.25);
    final excerpt = _resolveExcerpt();

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(side: BorderSide(color: outlineColor)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 3,
            width: double.infinity,
            color: colorScheme.primary.withValues(alpha: 0.7),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.feed.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.5,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    article.title,
                    maxLines: excerpt.isEmpty ? 6 : 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: excerpt.isEmpty ? 17 : 15.5,
                      fontWeight: FontWeight.bold,
                      height: 1.22,
                    ),
                  ),
                  if (excerpt.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Expanded(
                      child: Text(
                        excerpt,
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}