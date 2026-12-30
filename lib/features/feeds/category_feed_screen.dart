import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../layouts/dynamic_article_layout.dart';
import '../library/library_provider.dart';

class CategoryFeedScreen extends ConsumerWidget {
  final String category;

  const CategoryFeedScreen({super.key, required this.category});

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
    final categoryLayout = ref.watch(
      libraryProvider.select((s) => s.layoutForCategory(category)),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          category.toUpperCase(),
          style: const TextStyle(
            fontSize: 14,
            letterSpacing: 2.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          Consumer(
            builder: (context, ref, _) {
              final isRefreshing = ref.watch(isRefreshingProvider);
              return IconButton(
                icon: isRefreshing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                tooltip: 'Refresh Feeds',
                onPressed: isRefreshing
                    ? null
                    : () => _handleRefresh(context, ref),
              );
            },
          ),
        ],
      ),
      body: articlesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.cloud_off,
                  size: 56,
                  color: Theme.of(context).colorScheme.outline,
                ),
                const SizedBox(height: 16),
                Text(
                  'Error loading articles: $err',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () =>
                      ref.read(articlesProvider.notifier).refreshArticles(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (_) {
          final categoryArticles =
              ref.watch(articlesByCategoryProvider)[category.toLowerCase()] ??
              const [];

          if (categoryArticles.isEmpty) {
            return Center(child: Text('No articles found in $category.'));
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final double editorialMaxWidth =
                  constraints.maxWidth > 1120.0 ? 1120.0 : constraints.maxWidth;
              final double horizontalMargin =
                  ((constraints.maxWidth - editorialMaxWidth) / 2) + 16.0;
              final double contentWidth =
                  (editorialMaxWidth - 32.0).clamp(0.0, double.infinity);

              final layoutSlivers = DynamicArticleLayout.buildSlivers(
                context,
                ref,
                categoryLayout: categoryLayout,
                categoryArticles: categoryArticles,
                maxWidth: contentWidth,
              );

              return RefreshIndicator(
                onRefresh: () => _handleRefresh(context, ref),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalMargin,
                        20.0,
                        horizontalMargin,
                        0.0,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '${categoryArticles.length} Stories',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(context).colorScheme.outline,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 28, thickness: 1.0),
                          ],
                        ),
                      ),
                    ),
                    for (final sliver in layoutSlivers)
                      SliverPadding(
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalMargin,
                        ),
                        sliver: sliver,
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 36)),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}