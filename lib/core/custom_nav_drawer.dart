import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/feeds/category_feed_screen.dart';
import '../features/library/library_provider.dart';
import 'settings_screen.dart';

class CustomNavDrawer extends ConsumerWidget {
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;

  const CustomNavDrawer({
    super.key,
    required this.currentIndex,
    required this.onIndexChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Drawer(
      child: Container(
        color: Theme.of(context).colorScheme.surface,
        child: Consumer(
          builder: (context, ref, child) {
            final feeds = ref.watch(libraryProvider);
            final libraryNotifier = ref.read(libraryProvider.notifier);

            final savedOrder = libraryNotifier.categoryOrder;
            final activeCategories = feeds.map((f) => f.category).toSet();

            final categories = <String>[
              for (var cat in savedOrder)
                if (activeCategories.contains(cat)) cat,
              for (var cat in activeCategories)
                if (!savedOrder.contains(cat)) cat,
            ];

            return ListView(
              padding: EdgeInsets.zero,
              children: [
                // --- Header with Close Button ---
                SafeArea(
                  bottom: false,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12.0,
                      vertical: 8.0,
                    ),
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                      tooltip: 'Close Drawer',
                    ),
                  ),
                ),
                const Divider(thickness: 1, height: 1),
                const SizedBox(height: 16),

                // --- Main View Selectors ---
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                        selected: currentIndex == 0,
                        selectedTileColor: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest
                            .withValues(alpha: 0.5),
                        leading: Icon(
                          Icons.article_outlined,
                          size: 20,
                          color: currentIndex == 0
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        title: Text(
                          'TODAY\'S EDITION',
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 1.5,
                            fontWeight: currentIndex == 0
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: currentIndex == 0
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        onTap: () {
                          onIndexChanged(0);
                          Navigator.pop(context);
                        },
                      ),
                      const SizedBox(height: 4),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                        selected: currentIndex == 1,
                        selectedTileColor: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest
                            .withValues(alpha: 0.5),
                        leading: Icon(
                          Icons.folder_outlined,
                          size: 20,
                          color: currentIndex == 1
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        title: Text(
                          'MANAGE LIBRARY',
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 1.5,
                            fontWeight: currentIndex == 1
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: currentIndex == 1
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        onTap: () {
                          onIndexChanged(1);
                          Navigator.pop(context);
                        },
                      ),
                    ],
                  ),
                ),

                // --- Divider between Main Views and Categories ---
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24.0,
                    vertical: 16.0,
                  ),
                  child: Divider(
                    thickness: 1,
                    color: Theme.of(context).colorScheme.outline.withValues(
                      alpha: 0.3,
                    ),
                  ),
                ),

                // --- Categories Header ---
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28.0,
                    vertical: 4.0,
                  ),
                  child: Text(
                    'CATEGORIES',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                ),
                const SizedBox(height: 4),

                // --- Dynamic Category List ---
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Column(
                    children: categories.map((category) {
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                        leading: Icon(
                          Icons.label_outline,
                          size: 18,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        title: Text(
                          category.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 11,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  CategoryFeedScreen(category: category),
                            ),
                          );
                        },
                      );
                    }).toList(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24.0,
                    vertical: 16.0,
                  ),
                  child: Divider(
                    thickness: 1,
                    color: Theme.of(context).colorScheme.outline.withValues(
                      alpha: 0.3,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: ListTile(
                    leading: const Icon(Icons.settings_outlined, size: 20),
                    title: const Text(
                      'SETTINGS',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () {
                      if (Navigator.canPop(context)) Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SettingsScreen(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),
              ],
            );
          },
        ),
      ),
    );
  }
}