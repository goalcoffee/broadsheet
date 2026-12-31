import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/feed_source.dart';
import '../onboarding/onboarding_screen.dart';
import 'feed_dialogs.dart';
import 'library_provider.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  static const _availableLayouts = [
    'Broadsheet',
    'Magazine',
    'Gallery',
    'List',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(libraryProvider);
    final feeds = library.feeds;
    final categories = ref.watch(orderedCategoriesProvider);
    final libraryNotifier = ref.read(libraryProvider.notifier);
    final bool isWide = MediaQuery.sizeOf(context).width >= 840;
    final colorScheme = Theme.of(context).colorScheme;

    final Map<String, List<FeedSource>> groupedFeeds = {};
    for (final feed in feeds) {
      groupedFeeds.putIfAbsent(feed.category, () => []).add(feed);
    }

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
                    onPressed: () => showAddFeedDialog(context),
                    tooltip: 'Add Feed',
                  ),
                ]
              : null,
        ),
        Expanded(
          child: feeds.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.rss_feed_outlined,
                            size: 40,
                            color: colorScheme.outline,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Your library is empty',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Add an RSS or Atom feed URL, pick from open starter feeds, or import an OPML file.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: colorScheme.onSurfaceVariant),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              FilledButton.icon(
                                onPressed: () => showAddFeedDialog(context),
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Add feed'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const OnboardingScreen(
                                        isFirstRun: false,
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(
                                  Icons.explore_outlined,
                                  size: 18,
                                ),
                                label: const Text('Starter feeds'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: ReorderableListView.builder(
                      padding: const EdgeInsets.all(16.0),
                      itemCount: categories.length,
                      onReorderItem: (oldIndex, newIndex) {
                        libraryNotifier.reorderCategories(oldIndex, newIndex);
                      },
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        final categoryFeeds =
                            groupedFeeds[category] ?? const [];
                        final currentLayout = library.layoutForCategory(
                          category,
                        );

                        return Card(
                          key: ValueKey(category),
                          margin: const EdgeInsets.only(bottom: 12),
                          clipBehavior: Clip.antiAlias,
                          color: colorScheme.surfaceContainerLow,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(color: colorScheme.outlineVariant),
                          ),
                          elevation: 0,
                          child: ExpansionTile(
                            leading: ReorderableDragStartListener(
                              index: index,
                              child: Icon(
                                Icons.drag_handle,
                                color: colorScheme.outline,
                              ),
                            ),
                            title: Text(
                              category,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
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
                                    return _availableLayouts.map((layout) {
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
                                      color: colorScheme.primaryContainer,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.dashboard_outlined,
                                          size: 14,
                                          color: colorScheme.onPrimaryContainer,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          currentLayout,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color:
                                                colorScheme.onPrimaryContainer,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(
                                          Icons.arrow_drop_down,
                                          size: 16,
                                          color: colorScheme.onPrimaryContainer,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            children: categoryFeeds.map((feed) {
                              return ListTile(
                                onTap: () => showEditFeedDialog(context, feed),
                                title: Text(
                                  feed.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                subtitle: Text(
                                  feed.url,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                trailing: IconButton(
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: colorScheme.error,
                                  ),
                                  onPressed: () async {
                                    await ref
                                        .read(libraryProvider.notifier)
                                        .deleteFeed(feed.id);
                                    if (!context.mounted) return;
                                    final messenger = ScaffoldMessenger.of(
                                      context,
                                    );
                                    messenger.hideCurrentSnackBar();
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Removed "${feed.title}".',
                                        ),
                                        action: SnackBarAction(
                                          label: 'Undo',
                                          onPressed: () {
                                            ref
                                                .read(libraryProvider.notifier)
                                                .restoreFeed(feed);
                                          },
                                        ),
                                      ),
                                    );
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
