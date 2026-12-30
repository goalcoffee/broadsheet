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

  /// Builds lazy slivers for full-category scrolling so long lists of
  /// magazine vignettes are materialized on demand as the user scrolls.
  static List<Widget> buildSlivers(
    BuildContext context, {
    required List<FeedItem> categoryArticles,
    required double maxWidth,
    void Function(FeedItem)? onArticleTap,
  }) {
    if (categoryArticles.isEmpty) return const [];

    final leadArticle = categoryArticles[0];
    final secondaryArticle = categoryArticles.length > 1
        ? categoryArticles[1]
        : null;
    final tertiaryArticles = categoryArticles.length > 2
        ? categoryArticles.sublist(2)
        : <FeedItem>[];
    final colorScheme = Theme.of(context).colorScheme;
    final bool isWide = maxWidth >= 768;

    return [
      SliverToBoxAdapter(
        child: isWide
            ? SizedBox(
                height: 440,
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: _MagazineWideLeadCard(
                        article: leadArticle,
                        onTap: () => onArticleTap?.call(leadArticle),
                      ),
                    ),
                    if (secondaryArticle != null) ...[
                      const SizedBox(width: 24),
                      Expanded(
                        flex: 2,
                        child: _MagazineWideSecondaryCard(
                          article: secondaryArticle,
                          onTap: () => onArticleTap?.call(secondaryArticle),
                        ),
                      ),
                    ],
                  ],
                ),
              )
            : Column(
                children: [
                  _MagazineNarrowLeadCard(
                    article: leadArticle,
                    maxWidth: maxWidth,
                    onTap: () => onArticleTap?.call(leadArticle),
                  ),
                  if (secondaryArticle != null) ...[
                    const SizedBox(height: 24),
                    _MagazineNarrowSecondaryCard(
                      article: secondaryArticle,
                      onTap: () => onArticleTap?.call(secondaryArticle),
                    ),
                  ],
                ],
              ),
      ),
      if (tertiaryArticles.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 36, bottom: 16),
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
        ),
        if (isWide)
          SliverList.separated(
            itemCount: (tertiaryArticles.length / 3).ceil(),
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (context, rowIndex) {
              final startIndex = rowIndex * 3;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (int j = 0; j < 3; j++) ...[
                    if (j > 0) const SizedBox(width: 24),
                    Expanded(
                      child: (startIndex + j < tertiaryArticles.length)
                          ? _MagazineVignetteCard(
                              article: tertiaryArticles[startIndex + j],
                              onTap: () => onArticleTap?.call(
                                tertiaryArticles[startIndex + j],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              );
            },
          )
        else
          SliverList.separated(
            itemCount: tertiaryArticles.length,
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (context, index) => _MagazineVignetteCard(
              article: tertiaryArticles[index],
              onTap: () => onArticleTap?.call(tertiaryArticles[index]),
            ),
          ),
      ],
    ];
  }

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
                ? SizedBox(
                    height: 440,
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: _MagazineWideLeadCard(
                            article: leadArticle,
                            onTap: () => onArticleTap?.call(leadArticle),
                          ),
                        ),
                        if (secondaryArticle != null) ...[
                          const SizedBox(width: 24),
                          Expanded(
                            flex: 2,
                            child: _MagazineWideSecondaryCard(
                              article: secondaryArticle,
                              onTap: () => onArticleTap?.call(secondaryArticle),
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                : Column(
                    children: [
                      _MagazineNarrowLeadCard(
                        article: leadArticle,
                        maxWidth: constraints.maxWidth,
                        onTap: () => onArticleTap?.call(leadArticle),
                      ),
                      if (secondaryArticle != null) ...[
                        const SizedBox(height: 24),
                        _MagazineNarrowSecondaryCard(
                          article: secondaryArticle,
                          onTap: () => onArticleTap?.call(secondaryArticle),
                        ),
                      ],
                    ],
                  ),

            const SizedBox(height: 36),

            // --- SECTION 2: CURATED VIGNETTES ---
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
                                      ? _MagazineVignetteCard(
                                          article: tertiaryArticles[i + j],
                                          onTap: () => onArticleTap?.call(
                                            tertiaryArticles[i + j],
                                          ),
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
                          _MagazineVignetteCard(
                            article: article,
                            onTap: () => onArticleTap?.call(article),
                          ),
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
}

class _MagazineWideLeadCard extends StatefulWidget {
  final FeedItem article;
  final VoidCallback onTap;

  const _MagazineWideLeadCard({required this.article, required this.onTap});

  @override
  State<_MagazineWideLeadCard> createState() => _MagazineWideLeadCardState();
}

class _MagazineWideLeadCardState extends State<_MagazineWideLeadCard> {
  bool _imageFailed = false;

  @override
  void didUpdateWidget(covariant _MagazineWideLeadCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.article.imageUrl != widget.article.imageUrl) {
      _imageFailed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lead = widget.article;
    final colorScheme = Theme.of(context).colorScheme;
    final outlineColor = colorScheme.outline.withValues(alpha: 0.3);
    final hasUsableImage = lead.imageUrl.isNotEmpty && !_imageFailed;

    return GestureDetector(
      onTap: widget.onTap,
      child: hasUsableImage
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
                    onError: () {
                      if (mounted && !_imageFailed) {
                        setState(() => _imageFailed = true);
                      }
                    },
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
                        if (lead.subtitle.isNotEmpty) ...[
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
                      ],
                    ),
                  ),
                ),
              ],
            )
          : Container(
              padding: const EdgeInsets.all(36),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.35,
                ),
                border: Border.all(color: outlineColor),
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
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    lead.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w500,
                      height: 1.2,
                      letterSpacing: -0.5,
                    ),
                  ),
                  if (lead.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      lead.subtitle,
                      maxLines: 6,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        color: colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _MagazineWideSecondaryCard extends StatefulWidget {
  final FeedItem article;
  final VoidCallback onTap;

  const _MagazineWideSecondaryCard({
    required this.article,
    required this.onTap,
  });

  @override
  State<_MagazineWideSecondaryCard> createState() =>
      _MagazineWideSecondaryCardState();
}

class _MagazineWideSecondaryCardState
    extends State<_MagazineWideSecondaryCard> {
  bool _imageFailed = false;

  @override
  void didUpdateWidget(covariant _MagazineWideSecondaryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.article.imageUrl != widget.article.imageUrl) {
      _imageFailed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final secondary = widget.article;
    final colorScheme = Theme.of(context).colorScheme;
    final outlineColor = colorScheme.outline.withValues(alpha: 0.3);
    final hasUsableImage = secondary.imageUrl.isNotEmpty && !_imageFailed;

    if (!hasUsableImage) {
      return GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.28),
            border: Border.all(color: outlineColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                secondary.feed.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                secondary.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w500,
                  height: 1.25,
                ),
              ),
              if (secondary.subtitle.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  secondary.subtitle,
                  maxLines: 7,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: colorScheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: widget.onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 200,
            width: double.infinity,
            child: ArticleNetworkImage(
              imageUrl: secondary.imageUrl,
              logicalCacheWidth: 480,
              width: double.infinity,
              height: 200,
              onError: () {
                if (mounted && !_imageFailed) {
                  setState(() => _imageFailed = true);
                }
              },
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
          if (secondary.subtitle.isNotEmpty) ...[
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
        ],
      ),
    );
  }
}

class _MagazineNarrowLeadCard extends StatefulWidget {
  final FeedItem article;
  final double maxWidth;
  final VoidCallback onTap;

  const _MagazineNarrowLeadCard({
    required this.article,
    required this.maxWidth,
    required this.onTap,
  });

  @override
  State<_MagazineNarrowLeadCard> createState() =>
      _MagazineNarrowLeadCardState();
}

class _MagazineNarrowLeadCardState extends State<_MagazineNarrowLeadCard> {
  bool _imageFailed = false;

  @override
  void didUpdateWidget(covariant _MagazineNarrowLeadCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.article.imageUrl != widget.article.imageUrl) {
      _imageFailed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lead = widget.article;
    final colorScheme = Theme.of(context).colorScheme;
    final outlineColor = colorScheme.outline.withValues(alpha: 0.3);
    final hasUsableImage = lead.imageUrl.isNotEmpty && !_imageFailed;

    if (!hasUsableImage) {
      return GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
            border: Border.all(color: outlineColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                lead.feed.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                lead.title,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w500,
                  height: 1.22,
                ),
              ),
              if (lead.subtitle.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  lead.subtitle,
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: colorScheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: widget.onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 260,
            width: double.infinity,
            child: ArticleNetworkImage(
              imageUrl: lead.imageUrl,
              logicalCacheWidth: widget.maxWidth,
              width: double.infinity,
              height: 260,
              onError: () {
                if (mounted && !_imageFailed) {
                  setState(() => _imageFailed = true);
                }
              },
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
          if (lead.subtitle.isNotEmpty) ...[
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
        ],
      ),
    );
  }
}

class _MagazineNarrowSecondaryCard extends StatefulWidget {
  final FeedItem article;
  final VoidCallback onTap;

  const _MagazineNarrowSecondaryCard({
    required this.article,
    required this.onTap,
  });

  @override
  State<_MagazineNarrowSecondaryCard> createState() =>
      _MagazineNarrowSecondaryCardState();
}

class _MagazineNarrowSecondaryCardState
    extends State<_MagazineNarrowSecondaryCard> {
  bool _imageFailed = false;

  @override
  void didUpdateWidget(covariant _MagazineNarrowSecondaryCard oldWidget) {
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

    return GestureDetector(
      onTap: widget.onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasUsableImage)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: ArticleNetworkImage(
                imageUrl: article.imageUrl,
                width: 100,
                height: 80,
                logicalCacheWidth: 100,
                onError: () {
                  if (mounted && !_imageFailed) {
                    setState(() => _imageFailed = true);
                  }
                },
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
                  style: TextStyle(
                    fontSize: hasUsableImage ? 14 : 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (article.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    article.subtitle,
                    maxLines: hasUsableImage ? 3 : 4,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: hasUsableImage ? 11 : 12.5,
                      color: colorScheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MagazineVignetteCard extends StatefulWidget {
  final FeedItem article;
  final VoidCallback onTap;

  const _MagazineVignetteCard({required this.article, required this.onTap});

  @override
  State<_MagazineVignetteCard> createState() => _MagazineVignetteCardState();
}

class _MagazineVignetteCardState extends State<_MagazineVignetteCard> {
  bool _imageFailed = false;

  @override
  void didUpdateWidget(covariant _MagazineVignetteCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.article.imageUrl != widget.article.imageUrl) {
      _imageFailed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final article = widget.article;
    final colorScheme = Theme.of(context).colorScheme;
    final outlineColor = colorScheme.outline.withValues(alpha: 0.3);
    final hasUsableImage = article.imageUrl.isNotEmpty && !_imageFailed;

    return InkWell(
      onTap: widget.onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(border: Border.all(color: outlineColor)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasUsableImage) ...[
              ArticleNetworkImage(
                imageUrl: article.imageUrl,
                width: 70,
                height: 70,
                logicalCacheWidth: 70,
                onError: () {
                  if (mounted && !_imageFailed) {
                    setState(() => _imageFailed = true);
                  }
                },
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.feed.toUpperCase(),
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
                    maxLines: hasUsableImage ? 2 : 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: hasUsableImage ? 13 : 14,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                  if (!hasUsableImage && article.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      article.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colorScheme.onSurfaceVariant,
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}