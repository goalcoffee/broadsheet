import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../library/library_provider.dart';
import '../layouts/dynamic_article_layout.dart';

class CategoryFeedScreen extends ConsumerWidget {
  final String category;

  const CategoryFeedScreen({
    super.key,
    required this.category,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final articlesAsync = ref.watch(articlesProvider);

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
      ),
      body: articlesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error loading articles: $err')),
        data: (articles) {
          // Filter ALL articles for this category (no .take(8) limit)
          final categoryArticles = articles
              .where(
                (a) => a.category.toLowerCase() == category.toLowerCase(),
              )
              .toList();

          if (categoryArticles.isEmpty) {
            return Center(
              child: Text('No articles found in $category.'),
            );
          }

          return RefreshIndicator(
            onRefresh: () =>
                ref.read(articlesProvider.notifier).refreshArticles(),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 20.0,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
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
                      DynamicArticleLayout(categoryArticles: categoryArticles),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}