import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/feed_item.dart';
import '../layouts/dynamic_article_layout.dart';
import '../library/library_provider.dart';
import 'category_feed_screen.dart';

class FeedHomeScreen extends ConsumerWidget {
  const FeedHomeScreen({super.key});

  static final DateFormat _editionDateFormat = DateFormat('EEEE, MMMM d, yyyy');

  /// Selects up to [targetCount] articles for a category while limiting any
  /// single source feed to [maxPerFeed] articles unless overflow is needed.
  static List<FeedItem> getBalancedCategoryArticles(
    List<FeedItem> allArticles,
    String category, {
    int maxPerFeed = 5,
    int targetCount = 10,
  }) {
    final lowerCategory = category.toLowerCase();
    final Map<String, List<FeedItem>> feedGroups = {};

    for (final article in allArticles) {
      if (article.category.toLowerCase() == lowerCategory) {
        feedGroups.putIfAbsent(article.feed, () => []).add(article);
      }
    }

    if (feedGroups.isEmpty) return const [];

    final List<FeedItem> selectedArticles = [];
    final Map<String, int> cursors = {
      for (final key in feedGroups.keys) key: 0,
    };

    // Pass 1: Round-robin up to maxPerFeed per feed.
    bool addedAny;
    do {
      addedAny = false;
      for (final entry in feedGroups.entries) {
        final feedName = entry.key;
        final articles = entry.value;
        final cursor = cursors[feedName]!;

        if (cursor < maxPerFeed && cursor < articles.length) {
          selectedArticles.add(articles[cursor]);
          cursors[feedName] = cursor + 1;
          addedAny = true;
          if (selectedArticles.length >= targetCount) break;
        }
      }
    } while (addedAny && selectedArticles.length < targetCount);

    // Pass 2: Fill remaining slots if total < targetCount.
    if (selectedArticles.length < targetCount) {
      for (final entry in feedGroups.entries) {
        final feedName = entry.key;
        final articles = entry.value;
        var cursor = cursors[feedName]!;

        while (cursor < articles.length &&
            selectedArticles.length < targetCount) {
          selectedArticles.add(articles[cursor]);
          cursor++;
        }
        cursors[feedName] = cursor;
        if (selectedArticles.length >= targetCount) break;
      }
    }

    selectedArticles.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    return selectedArticles;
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
        return RefreshIndicator(
          onRefresh: () =>
              ref.read(articlesProvider.notifier).refreshArticles(),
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
                      final categoryArticles = getBalancedCategoryArticles(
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
                                Expanded(
                                  child: Text(
                                    category,
                                    style: Theme.of(context)
                                        .textTheme
                                        .displaySmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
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
                                  child: const Row(
                                    children: [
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
                            categoryArticles: categoryArticles,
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
