import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/feed_item.dart';
import '../layouts/dynamic_article_layout.dart';
import '../layouts/layout_capacity_helper.dart';
import '../library/library_provider.dart';
import 'category_feed_screen.dart';

class FeedHomeScreen extends ConsumerWidget {
  const FeedHomeScreen({super.key});

  static final DateFormat _editionDateFormat = DateFormat('EEEE, MMMM d, yyyy');

  /// Selects balanced articles for a category while limiting any single source
  /// feed to [maxPerFeed] articles unless overflow is needed.
  ///
  /// When [layout] and [availableWidth] are supplied, the target count and
  /// row-completion trimming automatically match the category's chosen layout
  /// so no orphan blank spaces appear.
  static List<FeedItem> getBalancedCategoryArticles(
    List<FeedItem> allArticles,
    String category, {
    String? layout,
    double? availableWidth,
    int? maxPerFeed,
    int? targetCount,
  }) {
    final lowerCategory = category.toLowerCase();
    final filtered = [
      for (final article in allArticles)
        if (article.category.toLowerCase() == lowerCategory) article,
    ];
    return selectBalancedCategoryArticles(
      filtered,
      layout: layout,
      availableWidth: availableWidth,
      maxPerFeed: maxPerFeed,
      targetCount: targetCount,
    );
  }

  Future<void> _handleRefresh(BuildContext context, WidgetRef ref) async {
    final result = await ref.read(articlesProvider.notifier).refreshArticles();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.toStatusMessage()),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final articlesAsync = ref.watch(articlesProvider);
    final categories = ref.watch(orderedCategoriesProvider);
    final bool isWide = MediaQuery.sizeOf(context).width >= 840;

    return articlesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.cloud_off,
                size: 64,
                color: Theme.of(context).colorScheme.outline,
              ),
              const SizedBox(height: 16),
              Text('Failed to sync feeds: $err', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () =>
                    ref.read(articlesProvider.notifier).refreshArticles(),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry Connection'),
              ),
            ],
          ),
        ),
      ),
      data: (articles) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final double editorialMaxWidth =
                constraints.maxWidth > 1120.0 ? 1120.0 : constraints.maxWidth;
            final double horizontalMargin =
                ((constraints.maxWidth - editorialMaxWidth) / 2) + 16.0;
            final double contentWidth =
                (editorialMaxWidth - 32.0).clamp(0.0, double.infinity);
            final double widthBucket = LayoutCapacityHelper.canonicalWidthBucket(
              contentWidth,
            );

            return RefreshIndicator(
              onRefresh: () => _handleRefresh(context, ref),
              child: CustomScrollView(
                slivers: [
                  SliverAppBar(
                    toolbarHeight: 80.0,
                    title: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Text(
                          "TODAY'S EDITION",
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _editionDateFormat.format(DateTime.now()),
                          style: const TextStyle(fontSize: 16),
                        ),
                      ],
                    ),
                    centerTitle: true,
                    floating: true,
                    snap: true,
                    pinned: false,
                    leading: !isWide
                        ? Builder(
                            builder: (context) => IconButton(
                              icon: const Icon(Icons.menu),
                              onPressed: () =>
                                  Scaffold.of(context).openDrawer(),
                              tooltip: 'Open Navigation Menu',
                            ),
                          )
                        : null,
                    actions: !isWide
                        ? [
                            Consumer(
                              builder: (context, ref, child) {
                                final isRefreshing = ref.watch(
                                  isRefreshingProvider,
                                );
                                return IconButton(
                                  icon: isRefreshing
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.refresh),
                                  onPressed: isRefreshing
                                      ? null
                                      : () => _handleRefresh(context, ref),
                                  tooltip: 'Refresh Feeds',
                                );
                              },
                            ),
                          ]
                        : null,
                  ),
                  if (articles.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.all(24.0),
                          child: Text(
                            'No articles found. Add RSS feeds in the Library tab.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalMargin,
                        16.0,
                        horizontalMargin,
                        32.0,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => _EditionCategorySection(
                            category: categories[index],
                            widthBucket: widthBucket,
                          ),
                          childCount: categories.length,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _EditionCategorySection extends ConsumerWidget {
  final String category;
  final double widthBucket;

  const _EditionCategorySection({
    required this.category,
    required this.widthBucket,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoryArticles = ref.watch(
      editionCategoryArticlesProvider((
        category: category,
        widthBucket: widthBucket,
      )),
    );

    if (categoryArticles.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(color: Theme.of(context).colorScheme.outlineVariant),
        Padding(
          padding: const EdgeInsets.only(top: 4.0, bottom: 10.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  category,
                  style: Theme.of(context).textTheme.displaySmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          CategoryFeedScreen(category: category),
                    ),
                  );
                },
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('MORE'),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward_ios_rounded, size: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
        DynamicArticleLayout(categoryArticles: categoryArticles),
        const SizedBox(height: 36),
      ],
    );
  }
}
