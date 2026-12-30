import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/widgets/article_network_image.dart';
import '../../models/feed_item.dart';

class BroadsheetFeatureList extends StatelessWidget {
  final List<FeedItem> categoryArticles;
  final void Function(FeedItem)? onArticleTap;

  const BroadsheetFeatureList({
    super.key,
    required this.categoryArticles,
    this.onArticleTap,
  });

  @override
  Widget build(BuildContext context) {
    if (categoryArticles.isEmpty) return const SizedBox.shrink();

    int leadIndex = categoryArticles.indexWhere(
      (article) => article.imageUrl.isNotEmpty,
    );
    if (leadIndex == -1) leadIndex = 0;

    final FeedItem leadArticle = categoryArticles[leadIndex];

    final List<FeedItem> supportingArticles = [
      for (int i = 0; i < categoryArticles.length; i++)
        if (i != leadIndex) categoryArticles[i],
    ];

    final colorScheme = Theme.of(context).colorScheme;
    final outlineColor = colorScheme.outline.withValues(alpha: 0.3);
    final mutedTextColor = colorScheme.onSurfaceVariant;
    final subtleMetaColor = colorScheme.outline;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isWide = constraints.maxWidth >= 800;

        if (isWide) {
          final double imageLinkHeight = leadArticle.imageUrl.isNotEmpty
              ? 280.0
              : 0.0;
          final double estimatedLeftHeight = imageLinkHeight + 160.0;

          const double itemHeight = 78.0;
          const double headerHeight = 36.0;

          final int dynamicCapacity = supportingArticles.isEmpty
              ? 0
              : ((estimatedLeftHeight - headerHeight) / itemHeight)
                    .floor()
                    .clamp(
                      math.min(2, supportingArticles.length),
                      supportingArticles.length,
                    );

          final sideArticles = supportingArticles
              .take(dynamicCapacity)
              .toList();
          final bottomArticles = supportingArticles.length > dynamicCapacity
              ? supportingArticles.sublist(dynamicCapacity)
              : <FeedItem>[];

          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.symmetric(
                horizontal: BorderSide(color: outlineColor, width: 1.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 3,
                        child: InkWell(
                          onTap: () => onArticleTap?.call(leadArticle),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (leadArticle.imageUrl.isNotEmpty)
                                Container(
                                  height: 280,
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(bottom: 12),
                                  child: ArticleNetworkImage(
                                    imageUrl: leadArticle.imageUrl,
                                    logicalCacheWidth: 700,
                                    height: 280,
                                    width: double.infinity,
                                  ),
                                ),
                              Text(
                                leadArticle.title,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                leadArticle.subtitle,
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: mutedTextColor,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'By ${leadArticle.author} • ${leadArticle.feed}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: subtleMetaColor,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (sideArticles.isNotEmpty) ...[
                        const SizedBox(width: 24),
                        Container(width: 1, color: outlineColor),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'MORE ${categoryArticles.first.category.toUpperCase()} STORIES',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.2,
                                  color: mutedTextColor,
                                ),
                              ),
                              Divider(
                                thickness: 1.5,
                                color: outlineColor,
                                height: 12,
                              ),
                              for (int i = 0; i < sideArticles.length; i++) ...[
                                if (i > 0)
                                  Divider(height: 14, color: outlineColor),
                                InkWell(
                                  onTap: () =>
                                      onArticleTap?.call(sideArticles[i]),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        sideArticles[i].title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.bold,
                                          height: 1.2,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        sideArticles[i].subtitle,
                                        maxLines: 4,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: mutedTextColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (bottomArticles.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Divider(thickness: 1.5, color: outlineColor, height: 1),
                  const SizedBox(height: 16),
                  Column(
                    children: [
                      for (int i = 0; i < bottomArticles.length; i += 3) ...[
                        if (i > 0) ...[
                          const SizedBox(height: 16),
                          Divider(height: 1, color: outlineColor),
                          const SizedBox(height: 16),
                        ],
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (int j = 0; j < 3; j++) ...[
                              if (j > 0) ...[
                                const SizedBox(width: 20),
                                Container(
                                  width: 1,
                                  height: 90,
                                  color: outlineColor,
                                ),
                                const SizedBox(width: 20),
                              ],
                              Expanded(
                                child: (i + j < bottomArticles.length)
                                    ? InkWell(
                                        onTap: () => onArticleTap?.call(
                                          bottomArticles[i + j],
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              bottomArticles[i + j].title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                                height: 1.25,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              bottomArticles[i + j].subtitle,
                                              maxLines: 4,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: mutedTextColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          );
        } else {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () => onArticleTap?.call(leadArticle),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (leadArticle.imageUrl.isNotEmpty)
                      Container(
                        height: 200,
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ArticleNetworkImage(
                          imageUrl: leadArticle.imageUrl,
                          logicalCacheWidth: constraints.maxWidth,
                          height: 200,
                          width: double.infinity,
                        ),
                      ),
                    Text(
                      leadArticle.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      leadArticle.subtitle,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: mutedTextColor),
                    ),
                  ],
                ),
              ),
              if (supportingArticles.isNotEmpty) ...[
                Divider(height: 32, color: outlineColor),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: supportingArticles.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 24, color: outlineColor),
                  itemBuilder: (context, index) {
                    final article = supportingArticles[index];
                    return InkWell(
                      onTap: () => onArticleTap?.call(article),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            article.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            article.subtitle,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: mutedTextColor,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ],
          );
        }
      },
    );
  }
}