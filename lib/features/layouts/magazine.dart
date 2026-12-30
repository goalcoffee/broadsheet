import 'package:flutter/material.dart';

import '../../core/widgets/article_network_image.dart';
import '../../models/feed_item.dart';

class MagazineEditorialLayout extends StatelessWidget {
  final List<FeedItem> categoryArticles;
  final void Function(FeedItem)? onArticleTap;

  const MagazineEditorialLayout({
    super.key,
    required this.categoryArticles,
    this.onArticleTap,
  });

  @override
  Widget build(BuildContext context) {
    if (categoryArticles.isEmpty) return const SizedBox.shrink();

    final leadArticle = categoryArticles[0];
    final secondaryArticle = categoryArticles.length > 1
        ? categoryArticles[1]
        : null;
    final tertiaryArticles = categoryArticles.length > 2
        ? categoryArticles.sublist(2)
        : <FeedItem>[];
    final colorScheme = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isWide = constraints.maxWidth >= 768;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- SECTION 1: LEAD & SECONDARY FEATURE SPREAD ---
            isWide
                ? _buildWideLeadSpread(context, leadArticle, secondaryArticle)
                : Column(
                    children: [
                      _buildNarrowLeadSpread(
                        context,
                        leadArticle,
                        constraints.maxWidth,
                      ),
                      if (secondaryArticle != null) ...[
                        const SizedBox(height: 24),
                        _buildNarrowSecondaryCard(context, secondaryArticle),
                      ],
                    ],
                  ),

            const SizedBox(height: 36),

            // --- SECTION 2: CURATED VIGNETTES WITH THUMBNAILS ---
            if (tertiaryArticles.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  'MORE ${categoryArticles[0].category.toUpperCase()} STORIES',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 2.5,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.outline,
                  ),
                ),
              ),
              isWide
                  ? Column(
                      children: [
                        for (
                          int i = 0;
                          i < tertiaryArticles.length;
                          i += 3
                        ) ...[
                          if (i > 0) const SizedBox(height: 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (int j = 0; j < 3; j++) ...[
                                if (j > 0) const SizedBox(width: 24),
                                Expanded(
                                  child: (i + j < tertiaryArticles.length)
                                      ? _buildThumbnailVignetteCard(
                                          context,
                                          tertiaryArticles[i + j],
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ],
                    )
                  : Column(
                      children: [
                        for (final article in tertiaryArticles) ...[
                          _buildThumbnailVignetteCard(context, article),
                          const SizedBox(height: 16),
                        ],
                      ],
                    ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildWideLeadSpread(
    BuildContext context,
    FeedItem lead,
    FeedItem? secondary,
  ) {
    final bool hasLeadImage = lead.imageUrl.isNotEmpty;
    final colorScheme = Theme.of(context).colorScheme;
    final outlineColor = colorScheme.outline.withValues(alpha: 0.3);

    return SizedBox(
      height: 440,
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: GestureDetector(
              onTap: () => onArticleTap?.call(lead),
              child: hasLeadImage
                  ? Stack(
                      children: [
                        Positioned(
                          top: 0,
                          bottom: 40,
                          left: 0,
                          right: 40,
                          child: ArticleNetworkImage(
                            imageUrl: lead.imageUrl,
                            logicalCacheWidth: 700,
                            width: double.infinity,
                            height: double.infinity,
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          left: 60,
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: colorScheme.surface,
                              border: Border.all(color: outlineColor),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 24,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  lead.feed.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 10,
                                    letterSpacing: 2.0,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.outline,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  lead.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w300,
                                    height: 1.2,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  lead.subtitle,
                                  maxLines: 4,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colorScheme.onSurfaceVariant,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : Container(
                      padding: const EdgeInsets.all(36),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        border: Border.all(color: outlineColor),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            lead.feed.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              letterSpacing: 2.0,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.outline,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            lead.title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w400,
                              height: 1.2,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            lead.subtitle,
                            maxLines: 5,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              color: colorScheme.onSurfaceVariant,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 24),
          if (secondary != null)
            Expanded(
              flex: 2,
              child: GestureDetector(
                onTap: () => onArticleTap?.call(secondary),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (secondary.imageUrl.isNotEmpty)
                      SizedBox(
                        height: 200,
                        width: double.infinity,
                        child: ArticleNetworkImage(
                          imageUrl: secondary.imageUrl,
                          logicalCacheWidth: 480,
                          width: double.infinity,
                          height: 200,
                        ),
                      ),
                    const SizedBox(height: 16),
                    Text(
                      secondary.feed.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 2.0,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.outline,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      secondary.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      secondary.subtitle,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNarrowLeadSpread(
    BuildContext context,
    FeedItem lead,
    double maxWidth,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: () => onArticleTap?.call(lead),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (lead.imageUrl.isNotEmpty)
            SizedBox(
              height: 260,
              width: double.infinity,
              child: ArticleNetworkImage(
                imageUrl: lead.imageUrl,
                logicalCacheWidth: maxWidth,
                width: double.infinity,
                height: 260,
              ),
            ),
          const SizedBox(height: 16),
          Text(
            lead.feed.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 2.0,
              fontWeight: FontWeight.bold,
              color: colorScheme.outline,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            lead.title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w400,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            lead.subtitle,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNarrowSecondaryCard(BuildContext context, FeedItem article) {
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: () => onArticleTap?.call(article),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (article.imageUrl.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: ArticleNetworkImage(
                imageUrl: article.imageUrl,
                width: 100,
                height: 80,
                logicalCacheWidth: 100,
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  article.feed.toUpperCase(),
                  style: TextStyle(
                    fontSize: 9,
                    letterSpacing: 1.5,
                    color: colorScheme.outline,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  article.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  article.subtitle,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: colorScheme.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThumbnailVignetteCard(BuildContext context, FeedItem article) {
    final colorScheme = Theme.of(context).colorScheme;
    final outlineColor = colorScheme.outline.withValues(alpha: 0.3);

    return InkWell(
      onTap: () => onArticleTap?.call(article),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(border: Border.all(color: outlineColor)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (article.imageUrl.isNotEmpty) ...[
              ArticleNetworkImage(
                imageUrl: article.imageUrl,
                width: 70,
                height: 70,
                logicalCacheWidth: 70,
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.feed,
                    style: TextStyle(
                      fontSize: 9,
                      letterSpacing: 1.2,
                      color: colorScheme.outline,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    article.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}