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

  /// Builds lazy slivers for full-category scrolling so long categories only
  /// lay out visible supporting rows instead of using `shrinkWrap: true`.
  static List<Widget> buildSlivers(
    BuildContext context, {
    required List<FeedItem> categoryArticles,
    required double maxWidth,
    void Function(FeedItem)? onArticleTap,
  }) {
    if (categoryArticles.isEmpty) return const [];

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
    final bool isWide = maxWidth >= 800;

    if (isWide) {
      final double imageLinkHeight =
          leadArticle.imageUrl.isNotEmpty ? 280.0 : 0.0;
      final double estimatedLeftHeight = imageLinkHeight + 160.0;
      const double itemHeight = 78.0;
      const double headerHeight = 36.0;

      final int dynamicCapacity = supportingArticles.isEmpty
          ? 0
          : ((estimatedLeftHeight - headerHeight) / itemHeight).floor().clamp(
              math.min(2, supportingArticles.length),
              supportingArticles.length,
            );

      final sideArticles = supportingArticles.take(dynamicCapacity).toList();
      final bottomArticles = supportingArticles.length > dynamicCapacity
          ? supportingArticles.sublist(dynamicCapacity)
          : <FeedItem>[];

      final int rowCount = (bottomArticles.length / 3).ceil();

      return [
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: outlineColor, width: 1.5),
                bottom: BorderSide(color: outlineColor, width: 1.5),
              ),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 3,
                    child: _BroadsheetLeadCard(
                      article: leadArticle,
                      isWide: true,
                      availableWidth: maxWidth * 0.6,
                      onTap: () => onArticleTap?.call(leadArticle),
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
                            if (i > 0) Divider(height: 14, color: outlineColor),
                            InkWell(
                              onTap: () => onArticleTap?.call(sideArticles[i]),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                                  if (sideArticles[i].subtitle.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      sideArticles[i].subtitle,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: mutedTextColor,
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
                  ],
                ],
              ),
            ),
          ),
        ),
        if (bottomArticles.isNotEmpty) ...[
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
          SliverList.separated(
            itemCount: rowCount,
            separatorBuilder: (_, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Divider(height: 1, color: outlineColor),
            ),
            itemBuilder: (context, rowIndex) {
              final startIndex = rowIndex * 3;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int j = 0; j < 3; j++) ...[
                      if (j > 0) ...[
                        const SizedBox(width: 20),
                        Container(width: 1, height: 90, color: outlineColor),
                        const SizedBox(width: 20),
                      ],
                      Expanded(
                        child: (startIndex + j < bottomArticles.length)
                            ? InkWell(
                                onTap: () => onArticleTap?.call(
                                  bottomArticles[startIndex + j],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      bottomArticles[startIndex + j].title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        height: 1.25,
                                      ),
                                    ),
                                    if (bottomArticles[startIndex + j]
                                        .subtitle
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        bottomArticles[startIndex + j].subtitle,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: mutedTextColor,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ];
    }

    return [
      SliverToBoxAdapter(
        child: _BroadsheetLeadCard(
          article: leadArticle,
          isWide: false,
          availableWidth: maxWidth,
          onTap: () => onArticleTap?.call(leadArticle),
        ),
      ),
      if (supportingArticles.isNotEmpty) ...[
        SliverToBoxAdapter(child: Divider(height: 32, color: outlineColor)),
        SliverList.separated(
          itemCount: supportingArticles.length,
          separatorBuilder: (_, _) => Divider(height: 24, color: outlineColor),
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
                  if (article.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      article.subtitle,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: mutedTextColor),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    ];
  }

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
                        child: _BroadsheetLeadCard(
                          article: leadArticle,
                          isWide: true,
                          availableWidth: constraints.maxWidth * 0.6,
                          onTap: () => onArticleTap?.call(leadArticle),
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
                                      if (sideArticles[i]
                                          .subtitle
                                          .isNotEmpty) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          sideArticles[i].subtitle,
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: mutedTextColor,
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
                                            if (bottomArticles[i + j]
                                                .subtitle
                                                .isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(
                                                bottomArticles[i + j].subtitle,
                                                maxLines: 3,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: mutedTextColor,
                                                ),
                                              ),
                                            ],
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
              _BroadsheetLeadCard(
                article: leadArticle,
                isWide: false,
                availableWidth: constraints.maxWidth,
                onTap: () => onArticleTap?.call(leadArticle),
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
                          if (article.subtitle.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              article.subtitle,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: mutedTextColor,
                              ),
                            ),
                          ],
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

class _BroadsheetLeadCard extends StatefulWidget {
  final FeedItem article;
  final bool isWide;
  final double availableWidth;
  final VoidCallback onTap;

  const _BroadsheetLeadCard({
    required this.article,
    required this.isWide,
    required this.availableWidth,
    required this.onTap,
  });

  @override
  State<_BroadsheetLeadCard> createState() => _BroadsheetLeadCardState();
}

class _BroadsheetLeadCardState extends State<_BroadsheetLeadCard> {
  bool _imageFailed = false;

  @override
  void didUpdateWidget(covariant _BroadsheetLeadCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.article.imageUrl != widget.article.imageUrl) {
      _imageFailed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final article = widget.article;
    final colorScheme = Theme.of(context).colorScheme;
    final hasUsableImage = article.imageUrl.isNotEmpty && !_imageFailed;

    return InkWell(
      onTap: widget.onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: hasUsableImage
            ? MainAxisAlignment.start
            : MainAxisAlignment.center,
        children: [
          if (hasUsableImage)
            Container(
              height: widget.isWide ? 280 : 200,
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              child: ArticleNetworkImage(
                imageUrl: article.imageUrl,
                logicalCacheWidth: widget.availableWidth,
                height: widget.isWide ? 280 : 200,
                width: double.infinity,
                onError: () {
                  if (mounted && !_imageFailed) {
                    setState(() => _imageFailed = true);
                  }
                },
              ),
            )
          else ...[
            Text(
              article.feed.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.8,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            article.title,
            style: TextStyle(
              fontSize: hasUsableImage
                  ? (widget.isWide ? 22 : 18)
                  : (widget.isWide ? 28 : 22),
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
              height: 1.18,
            ),
          ),
          if (article.subtitle.isNotEmpty) ...[
            SizedBox(height: hasUsableImage ? 8 : 12),
            Text(
              article.subtitle,
              maxLines: hasUsableImage ? 4 : (widget.isWide ? 7 : 5),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: hasUsableImage
                    ? (widget.isWide ? 14 : 13)
                    : (widget.isWide ? 15.5 : 14),
                color: colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'By ${article.author} • ${article.feed}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: colorScheme.outline,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}