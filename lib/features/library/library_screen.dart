import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/feed_source.dart';
import 'feed_dialogs.dart';
import 'library_provider.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feeds = ref.watch(libraryProvider);
    final libraryNotifier = ref.read(libraryProvider.notifier);
    final bool isWide = MediaQuery.of(context).size.width >= 840;
    const availableLayouts = ['List', 'Gallery', 'Broadsheet', 'Magazine'];

    final Map<String, List<FeedSource>> groupedFeeds = {};
    for (var feed in feeds) {
      groupedFeeds.putIfAbsent(feed.category, () => []).add(feed);
    }

    final categories = libraryNotifier.categoryOrder
        .where((cat) => groupedFeeds.containsKey(cat))
        .toList();

    return Column(
      children: [
        AppBar(
          toolbarHeight: 80.0,
          title: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'FEED REPOSITORY',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 4),
              Text('Library & Layouts', style: TextStyle(fontSize: 16)),
            ],
          ),
          centerTitle: true,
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
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () => showAddFeedDialog(context, ref),
                    tooltip: 'Add Feed',
                  ),
                ]
              : null,
        ),
        Expanded(
          child: feeds.isEmpty
              ? const Center(
                  child: Text('Library is empty. Tap + to add a feed.'),
                )
              : Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: ReorderableListView.builder(
                      padding: const EdgeInsets.all(16.0),
                      itemCount: categories.length,
                      onReorder: (oldIndex, newIndex) {
                        libraryNotifier.reorderCategories(oldIndex, newIndex);
                      },
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        final categoryFeeds = groupedFeeds[category]!;
                        final currentLayout = libraryNotifier
                            .getLayoutForCategory(category);

                        // Key must be directly on the widget returned by itemBuilder
                        return Card(
                          key: ValueKey(category),
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: Border(),
                          elevation: 0,
                          child: ExpansionTile(
                            leading: ReorderableDragStartListener(
                              index: index,
                              child: const Icon(
                                Icons.drag_handle,
                                color: Colors.grey,
                              ),
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    category,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${categoryFeeds.length} active feed(s)',
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  initialValue: currentLayout,
                                  tooltip: 'Change Layout',
                                  onSelected: (String newLayout) {
                                    libraryNotifier.updateCategoryLayout(
                                      category,
                                      newLayout,
                                    );
                                  },
                                  itemBuilder: (BuildContext context) {
                                    return availableLayouts.map((
                                      String layout,
                                    ) {
                                      return PopupMenuItem<String>(
                                        value: layout,
                                        child: Text(
                                          layout,
                                          style: TextStyle(
                                            fontWeight: layout == currentLayout
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                          ),
                                        ),
                                      );
                                    }).toList();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primaryContainer,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        // Layout indicator icon added here
                                        Icon(
                                          Icons.dashboard_outlined,
                                          size: 14,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onPrimaryContainer,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          currentLayout,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onPrimaryContainer,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(
                                          Icons.arrow_drop_down,
                                          size: 16,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onPrimaryContainer,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            children: categoryFeeds.map((feed) {
                              return ListTile(
                                onTap: () =>
                                    showEditFeedDialog(context, ref, feed),
                                title: Text(
                                  feed.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                subtitle: Text(
                                  feed.url,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                trailing: IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed: () {
                                    ref
                                        .read(libraryProvider.notifier)
                                        .deleteFeed(feed.id);
                                    ref
                                        .read(articlesProvider.notifier)
                                        .refreshArticles();
                                  },
                                  tooltip: 'Delete Feed',
                                ),
                              );
                            }).toList(),
                          ),
                        );
                      },
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
