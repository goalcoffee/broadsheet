import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/library/library_provider.dart';
import '../services/storage_boxes.dart';
import 'theme.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _clearCache(BuildContext context, WidgetRef ref) async {
    final colorScheme = Theme.of(context).colorScheme;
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
            child: Text('Clear', style: TextStyle(color: colorScheme.error)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await StorageBoxes.articles.clear();
      ref.invalidate(articlesProvider);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Article cache cleared successfully.')),
        );
      }
    }
  }

  String _formatColorThemeLabel(AppColorTheme theme) {
    return switch (theme) {
      AppColorTheme.espresso => 'Espresso',
      AppColorTheme.leaf => 'Leaf',
      AppColorTheme.parchment => 'Parchment',
      AppColorTheme.slate => 'Slate',
      AppColorTheme.terracotta => 'Terracotta',
      AppColorTheme.printingPress => 'Printing Press',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final typoTheme = ref.watch(typographyThemeProvider);
    final colorTheme = ref.watch(colorThemeProvider);
    // Watch articlesProvider so the cached article count updates live after clearing or syncing.
    ref.watch(articlesProvider);
    final cachedArticleCount = StorageBoxes.articles.length;

    final colorScheme = Theme.of(context).colorScheme;
    final outlineColor = colorScheme.outline.withValues(alpha: 0.3);
    final sectionHeaderStyle = TextStyle(
      fontSize: 10,
      letterSpacing: 1.5,
      fontWeight: FontWeight.bold,
      color: colorScheme.outline,
    );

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
          Text('APPEARANCE', style: sectionHeaderStyle),
          const SizedBox(height: 12),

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

          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Color Theme'),
            subtitle: Text(
              'Current: ${_formatColorThemeLabel(colorTheme).toUpperCase()}',
            ),
            trailing: DropdownButton<AppColorTheme>(
              value: colorTheme,
              underline: const SizedBox.shrink(),
              items: AppColorTheme.values
                  .map(
                    (theme) => DropdownMenuItem(
                      value: theme,
                      child: Text(_formatColorThemeLabel(theme)),
                    ),
                  )
                  .toList(),
              onChanged: (theme) {
                if (theme != null) {
                  ref.read(colorThemeProvider.notifier).setColorTheme(theme);
                }
              },
            ),
          ),
          Divider(color: outlineColor),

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
          Text('STORAGE & DATA', style: sectionHeaderStyle),
          const SizedBox(height: 12),

          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Clear Article Cache'),
            subtitle: Text('$cachedArticleCount cached articles stored locally'),
            trailing: OutlinedButton(
              onPressed: () => _clearCache(context, ref),
              child: const Text('Clear Cache'),
            ),
          ),
          Divider(color: outlineColor),

          const SizedBox(height: 32),

          // --- SUBSCRIPTIONS (OPML) SECTION ---
          Text('SUBSCRIPTIONS (OPML)', style: sectionHeaderStyle),
          const SizedBox(height: 12),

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
                  final message = count > 0
                      ? 'Successfully imported $count new feeds.'
                      : (count == 0
                            ? 'No new feeds imported.'
                            : 'Import failed.');
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(message)));
                }
              },
              child: const Text('Import'),
            ),
          ),

          const SizedBox(height: 32),

          // --- ABOUT SECTION ---
          Text('ABOUT', style: sectionHeaderStyle),
          const SizedBox(height: 12),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Broadsheet'),
            subtitle: Text('Version 1.0.0 • Offline-First RSS Reader'),
          ),
        ],
      ),
    );
  }
}