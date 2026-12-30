import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../core/theme.dart';
import '../features/library/library_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<int> _getCacheCount() async {
    final box = await Hive.openBox('articles_box');
    return box.length;
  }

  Future<void> _clearCache(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Article Cache'),
        content: const Text(
          'This will remove all downloaded offline articles. They will be re-fetched upon your next sync.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final box = await Hive.openBox('articles_box');
      await box.clear();
      // Refresh articles provider state
      ref.invalidate(articlesProvider);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Article cache cleared successfully.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final typoTheme = ref.watch(typographyThemeProvider);
    final colorTheme = ref.watch(colorThemeProvider);
    final outlineColor = Theme.of(context).colorScheme.outline
        .withValues(alpha: 0.3);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'SETTINGS',
          style: TextStyle(
            fontSize: 14,
            letterSpacing: 1.5,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        children: [
          // --- APPEARANCE SECTION ---
          const Text(
            'APPEARANCE',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 1.5,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 12),

          // App Theme Mode Selector (System / Light / Dark)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Theme Mode'),
            subtitle: Text('Current: ${themeMode.name.toUpperCase()}'),
            trailing: DropdownButton<ThemeMode>(
              value: themeMode,
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(
                  value: ThemeMode.system,
                  child: Text('System'),
                ),
                DropdownMenuItem(value: ThemeMode.light, child: Text('Light')),
                DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
              ],
              onChanged: (mode) {
                if (mode != null) {
                  ref.read(themeModeProvider.notifier).setThemeMode(mode);
                }
              },
            ),
          ),
          Divider(color: outlineColor),

          // Color Theme Selector (Espresso, Leaf, Parchment, Slate)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Color Theme'),
            subtitle: Text('Current: ${colorTheme.name.toUpperCase()}'),
            trailing: DropdownButton<AppColorTheme>(
              value: colorTheme,
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(
                  value: AppColorTheme.espresso,
                  child: Text('Espresso'),
                ),
                DropdownMenuItem(
                  value: AppColorTheme.leaf,
                  child: Text('Leaf'),
                ),
                DropdownMenuItem(
                  value: AppColorTheme.parchment,
                  child: Text('Parchment'),
                ),
                DropdownMenuItem(
                  value: AppColorTheme.slate,
                  child: Text('Slate'),
                ),
                DropdownMenuItem(
                  value: AppColorTheme.terracotta,
                  child: Text('Terracotta'),
                ),
                DropdownMenuItem(
                  value: AppColorTheme.printingPress,
                  child: Text('Printing Press'),
                ),
              ],
              onChanged: (theme) {
                if (theme != null) {
                  ref.read(colorThemeProvider.notifier).setColorTheme(theme);
                }
              },
            ),
          ),
          Divider(color: outlineColor),

          // Typography Theme Selector
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Typography Theme'),
            subtitle: Text('Current: ${typoTheme.name.toUpperCase()}'),
            trailing: DropdownButton<TypographyTheme>(
              value: typoTheme,
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(
                  value: TypographyTheme.literature,
                  child: Text('Literature'),
                ),
                DropdownMenuItem(
                  value: TypographyTheme.space,
                  child: Text('Space'),
                ),
                DropdownMenuItem(
                  value: TypographyTheme.cozy,
                  child: Text('Cozy'),
                ),
              ],
              onChanged: (typo) {
                if (typo != null) {
                  ref
                      .read(typographyThemeProvider.notifier)
                      .setTypographyTheme(typo);
                }
              },
            ),
          ),

          const SizedBox(height: 32),

          // --- STORAGE & DATA SECTION ---
          const Text(
            'STORAGE & DATA',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 1.5,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 12),

          FutureBuilder<int>(
            future: _getCacheCount(),
            builder: (context, snapshot) {
              final count = snapshot.data ?? 0;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Clear Article Cache'),
                subtitle: Text('$count cached articles stored locally'),
                trailing: OutlinedButton(
                  onPressed: () => _clearCache(context, ref),
                  child: const Text('Clear Cache'),
                ),
              );
            },
          ),
          Divider(color: outlineColor),

          const SizedBox(height: 32),

          // --- ABOUT SECTION ---
          const Text(
            'ABOUT',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 1.5,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 12),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Newspaper Reader'),
            subtitle: Text('Version 1.0.0 • Offline-First RSS Client'),
          ),
          const SizedBox(height: 32),
          const Text(
            'SUBSCRIPTIONS (OPML)',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 1.5,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 12),

          // Export OPML Tile
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Export Subscriptions'),
            subtitle: const Text('Save your feeds as an OPML file'),
            trailing: OutlinedButton(
              onPressed: () async {
                final success = await ref
                    .read(libraryProvider.notifier)
                    .exportOpml();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        success
                            ? 'OPML exported successfully.'
                            : 'Export cancelled or failed.',
                      ),
                    ),
                  );
                }
              },
              child: const Text('Export'),
            ),
          ),
          Divider(color: outlineColor),

          // Import OPML Tile
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Import Subscriptions'),
            subtitle: const Text('Restore or add feeds from an OPML file'),
            trailing: OutlinedButton(
              onPressed: () async {
                final count = await ref
                    .read(libraryProvider.notifier)
                    .importOpml();
                if (context.mounted) {
                  String message = count > 0
                      ? 'Successfully imported $count new feeds.'
                      : (count == 0
                            ? 'No new feeds imported.'
                            : 'Import failed.');
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(message)));
                }
              },
              child: const Text('Import'),
            ),
          ),
        ],
      ),
    );
  }
}