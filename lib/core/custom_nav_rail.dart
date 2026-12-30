import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/feeds/category_feed_screen.dart';
import '../features/library/feed_dialogs.dart';
import '../features/library/library_provider.dart';
import 'settings_screen.dart';

class CustomNavRail extends ConsumerWidget {
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;
  final bool isSidebarExpanded;
  final AnimationController sidebarController;
  final Animation<double> widthAnimation;
  final VoidCallback onToggleSidebar;

  const CustomNavRail({
    super.key,
    required this.currentIndex,
    required this.onIndexChanged,
    required this.isSidebarExpanded,
    required this.sidebarController,
    required this.widthAnimation,
    required this.onToggleSidebar,
  });

  Future<void> _handleRefresh(BuildContext context, WidgetRef ref) async {
    final count = await ref.read(articlesProvider.notifier).refreshArticles();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$count articles updated.'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _openSettings(BuildContext context) {
    if (Navigator.canPop(context)) Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SettingsScreen()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(orderedCategoriesProvider);
    final isRefreshing = ref.watch(isRefreshingProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: sidebarController,
      builder: (context, child) {
        final bool showText = sidebarController.value > 0.5;

        return Container(
          width: widthAnimation.value,
          color: colorScheme.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- Header / Toggle Button (aligned with 80px AppBar height) ---
              SizedBox(
                height: 80,
                child: isSidebarExpanded
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chevron_left),
                              onPressed: onToggleSidebar,
                              tooltip: 'Collapse Sidebar',
                            ),
                          ],
                        ),
                      )
                    : Center(
                        child: IconButton(
                          icon: const Icon(Icons.menu),
                          onPressed: onToggleSidebar,
                          tooltip: 'Expand Sidebar',
                        ),
                      ),
              ),
              const Divider(height: 1, thickness: 1.5),

              // --- Scrollable Navigation Content ---
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(
                    vertical: 16.0,
                    horizontal: showText ? 12.0 : 0.0,
                  ),
                  children: [
                    // --- Main View Selectors ---
                    _RailDestinationTile(
                      icon: Icons.article_outlined,
                      label: "TODAY'S EDITION",
                      tooltip: "Today's Edition",
                      selected: currentIndex == 0,
                      showText: showText,
                      onTap: () => onIndexChanged(0),
                    ),
                    const SizedBox(height: 4),
                    _RailDestinationTile(
                      icon: Icons.folder_outlined,
                      label: 'MANAGE LIBRARY',
                      tooltip: 'Manage Library',
                      selected: currentIndex == 1,
                      showText: showText,
                      onTap: () => onIndexChanged(1),
                    ),

                    // --- Categories Section (Expanded Only) ---
                    if (showText) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.0,
                          vertical: 16.0,
                        ),
                        child: Divider(thickness: 1),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12.0,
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
                      for (final category in categories)
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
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
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () {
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
                  ],
                ),
              ),

              // --- Footer Settings Action (centered when collapsed, aligned with tiles when expanded) ---
              const Divider(height: 1, thickness: 1),
              if (showText)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 4.0,
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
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
                    title: const Text(
                      'SETTINGS',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => _openSettings(context),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Center(
                    child: IconButton(
                      icon: Icon(
                        Icons.settings_outlined,
                        size: 20,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      tooltip: 'Settings',
                      onPressed: () => _openSettings(context),
                    ),
                  ),
                ),

              // --- Footer Primary Action (Refresh / Add Feed) ---
              const Divider(height: 1, thickness: 1),
              Padding(
                padding: EdgeInsets.symmetric(
                  vertical: 12.0,
                  horizontal: showText ? 16.0 : 0.0,
                ),
                child: Center(
                  child: currentIndex == 0
                      ? (showText
                            ? TextButton.icon(
                                onPressed: isRefreshing
                                    ? null
                                    : () => _handleRefresh(context, ref),
                                icon: isRefreshing
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.refresh_outlined,
                                        size: 18,
                                      ),
                                label: const Text('Refresh All'),
                                style: TextButton.styleFrom(
                                  minimumSize: const Size.fromHeight(40),
                                ),
                              )
                            : IconButton(
                                icon: isRefreshing
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.refresh_outlined,
                                        size: 20,
                                      ),
                                onPressed: isRefreshing
                                    ? null
                                    : () => _handleRefresh(context, ref),
                                tooltip: 'Refresh All',
                              ))
                      : (showText
                            ? ElevatedButton.icon(
                                onPressed: () => showAddFeedDialog(context),
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                  size: 18,
                                ),
                                label: const Text('Add Feed'),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(40),
                                ),
                              )
                            : IconButton(
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                  size: 20,
                                ),
                                onPressed: () => showAddFeedDialog(context),
                                tooltip: 'Add Feed',
                              )),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RailDestinationTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String tooltip;
  final bool selected;
  final bool showText;
  final VoidCallback onTap;

  const _RailDestinationTile({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.selected,
    required this.showText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final foregroundColor = selected
        ? colorScheme.primary
        : colorScheme.onSurfaceVariant;
    final selectedBg = colorScheme.surfaceContainerHighest.withValues(
      alpha: 0.5,
    );

    if (!showText) {
      return Center(
        child: Tooltip(
          message: tooltip,
          child: Material(
            color: selected ? selectedBg : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onTap,
              child: SizedBox(
                width: 48,
                height: 44,
                child: Center(
                  child: Icon(icon, size: 20, color: foregroundColor),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      selected: selected,
      selectedTileColor: selectedBg,
      leading: Icon(icon, size: 20, color: foregroundColor),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          letterSpacing: 1.5,
          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          color: foregroundColor,
        ),
        overflow: TextOverflow.ellipsis,
      ),
      onTap: onTap,
    );
  }
}
