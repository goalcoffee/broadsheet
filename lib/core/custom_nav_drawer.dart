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
    final categories = ref.watch(orderedCategoriesProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final dividerColor = colorScheme.outline.withValues(alpha: 0.3);

    return Drawer(
      child: Container(
        color: colorScheme.surface,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // --- Header with Close Button ---
            SafeArea(
              bottom: false,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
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
                  _NavDestinationTile(
                    icon: Icons.article_outlined,
                    label: "TODAY'S EDITION",
                    selected: currentIndex == 0,
                    onTap: () {
                      onIndexChanged(0);
                      Navigator.pop(context);
                    },
                  ),
                  const SizedBox(height: 4),
                  _NavDestinationTile(
                    icon: Icons.folder_outlined,
                    label: 'MANAGE LIBRARY',
                    selected: currentIndex == 1,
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
              child: Divider(thickness: 1, color: dividerColor),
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
                  color: colorScheme.outline,
                ),
              ),
            ),
            const SizedBox(height: 4),

            // --- Dynamic Category List ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: Column(
                children: [
                  for (final category in categories)
                    ListTile(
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
                        color: colorScheme.onSurfaceVariant,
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
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 16.0,
              ),
              child: Divider(thickness: 1, color: dividerColor),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                leading: Icon(
                  Icons.settings_outlined,
                  size: 20,
                  color: colorScheme.onSurfaceVariant,
                ),
                title: Text(
                  'SETTINGS',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w500,
                    color: colorScheme.onSurfaceVariant,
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
        ),
      ),
    );
  }
}

class _NavDestinationTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavDestinationTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final foregroundColor = selected
        ? colorScheme.primary
        : colorScheme.onSurfaceVariant;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      selected: selected,
      selectedTileColor: colorScheme.surfaceContainerHighest.withValues(
        alpha: 0.5,
      ),
      leading: Icon(icon, size: 20, color: foregroundColor),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          letterSpacing: 1.5,
          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          color: foregroundColor,
        ),
      ),
      onTap: onTap,
    );
  }
}