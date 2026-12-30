import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/feed_item.dart';
import '../library/library_provider.dart';
import '../layouts/dynamic_article_layout.dart';
import 'category_feed_screen.dart';

class FeedHomeScreen extends ConsumerWidget {
  const FeedHomeScreen({super.key});

  /// Helper to select up to 10 articles for a category with feed representation limits:
  /// No single feed should make up more than 5 articles unless unavoidable.
  List<dynamic> _getBalancedCategoryArticles(
    List<dynamic> allArticles,
    String category,
  ) {
    // 1. Filter articles belonging to this category
    final categoryArticles = allArticles
        .where((a) => a.category.toLowerCase() == category.toLowerCase())
        .toList();

    if (categoryArticles.isEmpty) return [];

    // 2. Group articles by their source feed
    final Map<String, List<dynamic>> feedGroups = {};
    for (var article in categoryArticles) {
      feedGroups.putIfAbsent(article.feed, () => []).add(article);
    }

    List<dynamic> selectedArticles = [];
    const int maxPerFeed = 5;
    const int targetCount = 10;

    // Pass 1: Take up to `maxPerFeed` from each feed
    bool addedAny;
    do {
      addedAny = false;
      for (var entry in feedGroups.entries) {
        final feedName = entry.key;
        final articles = entry.value;

        // Count how many we already took from this feed
        final currentCountFromFeed = selectedArticles
            .where((a) => a.feed == feedName)
            .length;

        if (currentCountFromFeed < maxPerFeed && articles.isNotEmpty) {
          selectedArticles.add(articles.removeAt(0));
          addedAny = true;
          if (selectedArticles.length >= targetCount) break;
        }
      }
    } while (addedAny && selectedArticles.length < targetCount);

    // Pass 2: If we still haven't reached 10 and some feeds have remaining articles exceeding 5,
    // pull them in to fill up to 10 (unavoidable overflow case)
    if (selectedArticles.length < targetCount) {
      for (var entry in feedGroups.entries) {
        final articles = entry.value;
        while (articles.isNotEmpty && selectedArticles.length < targetCount) {
          selectedArticles.add(articles.removeAt(0));
        }
        if (selectedArticles.length >= targetCount) break;
      }
    }

    // Sort final selection by publication date descending
    selectedArticles.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    return selectedArticles;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final articlesAsync = ref.watch(articlesProvider);
    final feeds = ref.watch(libraryProvider);
    final categories = feeds.map((f) => f.category).toSet().toList();
    final libraryNotifier = ref.read(libraryProvider.notifier);
    final savedOrder = libraryNotifier.categoryOrder;
    final bool isWide = MediaQuery.of(context).size.width >= 840;

    categories.sort((a, b) {
      int indexA = savedOrder.indexOf(a);
      int indexB = savedOrder.indexOf(b);
      if (indexA == -1) indexA = 999;
      if (indexB == -1) indexB = 999;
      return indexA.compareTo(indexB);
    });

    return articlesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_off, size: 64, color: Colors.grey),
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
        return RefreshIndicator(
          onRefresh: () =>
              ref.read(articlesProvider.notifier).refreshArticles(),
          child: CustomScrollView(
            slivers: [
              // Auto-hiding SliverAppBar
              SliverAppBar(
                toolbarHeight: 80.0,
                title: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      'TODAY\'S EDITION',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('EEEE, MMMM d, yyyy').format(DateTime.now()),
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
                          onPressed: () => Scaffold.of(context).openDrawer(),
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
                                  : () async {
                                      final count = await ref
                                          .read(articlesProvider.notifier)
                                          .refreshArticles();
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  '$count articles updated.',
                                                ),
                                                duration: const Duration(
                                                  seconds: 3,
                                                ),
                                              ),
                                            );
                                      }
                                    },
                              tooltip: 'Refresh Feeds',
                            );
                          },
                        ),
                      ]
                    : null,
              ),
              // Category Content List or Empty State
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
                  padding: const EdgeInsets.all(16.0),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final category = categories[index];
                      final categoryArticles = _getBalancedCategoryArticles(
                        articles,
                        category,
                      );

                      if (categoryArticles.isEmpty) {
                        return const SizedBox.shrink();
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Divider(color: Theme.of(context).dividerColor),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  category,
                                  style: Theme.of(context)
                                      .textTheme
                                      .displaySmall,
                                ),
                                TextButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            CategoryFeedScreen(
                                              category: category,
                                            ),
                                      ),
                                    );
                                  },
                                  child: Row(
                                    children: const [
                                      Text('MORE'),
                                      SizedBox(width: 4),
                                      Icon(
                                        Icons.arrow_forward_ios_rounded,
                                        size: 12,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DynamicArticleLayout(
                            categoryArticles: List<FeedItem>.from(
                              categoryArticles,
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      );
                    }, childCount: categories.length),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
