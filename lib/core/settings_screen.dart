import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../features/library/library_provider.dart';
import '../services/image_cache_service.dart';
import '../services/storage_boxes.dart';
import 'theme.dart';

final appVersionProvider = FutureProvider<String>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    if (info.version.isEmpty) return '1.0.0';
    return info.buildNumber.isNotEmpty
        ? '${info.version} (${info.buildNumber})'
        : info.version;
  } catch (_) {
    return '1.0.0';
  }
});

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const String supportEmail = 'goalcoffee.dev@gmail.com';
  static const String supportUrl =
      'https://jordhewson.github.io/broadsheet/support.html';
  static const String privacyPolicyUrl =
      'https://jordhewson.github.io/broadsheet/privacy.html';

  Future<void> _openExternalUri(
    BuildContext context,
    Uri uri, {
    required String errorMessage,
  }) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorMessage)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorMessage)));
      }
    }
  }

  Future<void> _clearCache(BuildContext context, WidgetRef ref) async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Offline Cache'),
        content: const Text(
          'This will remove all downloaded offline articles and cached images. They will be re-fetched upon your next sync.',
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
      await Future.wait([
        StorageBoxes.articles.clear(),
        ImageCacheService.clearCache(),
      ]);
      ref.invalidate(articlesProvider);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Offline articles and cached images cleared.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final brightness = theme.brightness;

    final themeMode = ref.watch(themeModeProvider);
    final typoTheme = ref.watch(typographyThemeProvider);
    final colorTheme = ref.watch(colorThemeProvider);
    final textSize = ref.watch(readerTextSizeProvider);
    final lineSpacing = ref.watch(readerLineSpacingProvider);
    final dimImages = ref.watch(dimImagesInDarkModeProvider);
    final precacheImages = ref.watch(precacheImagesForOfflineProvider);

    // Watch articlesProvider so cached article count stays live.
    ref.watch(articlesProvider);
    final cachedArticleCount = StorageBoxes.articles.length;

    final sectionHeaderStyle = TextStyle(
      fontSize: 10.5,
      letterSpacing: 1.6,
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
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            children: [
              // --- LIVE READING PREVIEW CARD ---
              Text('PREVIEW', style: sectionHeaderStyle),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BROADSHEET EDITION • ${colorTheme.label.toUpperCase()}',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Calm mornings start with clear typography',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Thoughtful line spacing, gentle contrast, and generous '
                      'margins keep long-form reading effortless from first '
                      'headline to final paragraph.',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontSize: textSize.fontSize,
                        height: lineSpacing.height,
                        letterSpacing: typoTheme.bodyLetterSpacing,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // --- APPEARANCE SECTION ---
              Text('APPEARANCE', style: sectionHeaderStyle),
              const SizedBox(height: 12),

              // Theme Mode Segmented Control
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.brightness_auto_outlined, size: 16),
                      label: Text('System'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_outlined, size: 16),
                      label: Text('Light'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_outlined, size: 16),
                      label: Text('Dark'),
                    ),
                  ],
                  selected: {themeMode},
                  onSelectionChanged: (selection) {
                    ref
                        .read(themeModeProvider.notifier)
                        .setThemeMode(selection.first);
                  },
                ),
              ),

              const SizedBox(height: 22),

              // Visual Color Theme Swatches
              Text(
                'Color Palette — ${colorTheme.label}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                colorTheme.mood,
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final crossAxisCount = constraints.maxWidth >= 460 ? 3 : 2;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      mainAxisExtent: 74,
                    ),
                    itemCount: AppColorTheme.values.length,
                    itemBuilder: (context, index) {
                      final option = AppColorTheme.values[index];
                      final scheme = AppTheme.getColorScheme(
                        brightness,
                        option,
                      );
                      final isSelected = option == colorTheme;

                      return InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => ref
                            .read(colorThemeProvider.notifier)
                            .setColorTheme(option),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSelected
                                  ? colorScheme.primary
                                  : scheme.outlineVariant,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: scheme.onSurface,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: scheme.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: scheme.surfaceContainerHighest,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: scheme.outlineVariant,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  if (isSelected)
                                    Icon(
                                      Icons.check_circle,
                                      size: 16,
                                      color: scheme.primary,
                                    ),
                                ],
                              ),
                              Text(
                                option.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w600,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),

              const SizedBox(height: 24),

              // Visual Typography Pairing Cards
              Text(
                'Typography',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final typo in TypographyTheme.values)
                    _TypographyOptionCard(
                      typo: typo,
                      selected: typo == typoTheme,
                      onTap: () => ref
                          .read(typographyThemeProvider.notifier)
                          .setTypographyTheme(typo),
                    ),
                ],
              ),

              const SizedBox(height: 28),

              // --- READING COMFORT SECTION ---
              Text('READING COMFORT', style: sectionHeaderStyle),
              const SizedBox(height: 12),

              Text(
                'Article Text Size',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<ReaderTextSize>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    padding: WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: 6),
                    ),
                  ),
                  segments: [
                    for (final size in ReaderTextSize.values)
                      ButtonSegment(
                        value: size,
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            size.label,
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                      ),
                  ],
                  selected: {textSize},
                  onSelectionChanged: (selection) {
                    ref
                        .read(readerTextSizeProvider.notifier)
                        .setTextSize(selection.first);
                  },
                ),
              ),

              const SizedBox(height: 16),

              Text(
                'Line Spacing',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<ReaderLineSpacing>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    padding: WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: 6),
                    ),
                  ),
                  segments: [
                    for (final spacing in ReaderLineSpacing.values)
                      ButtonSegment(
                        value: spacing,
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            spacing.label,
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                      ),
                  ],
                  selected: {lineSpacing},
                  onSelectionChanged: (selection) {
                    ref
                        .read(readerLineSpacingProvider.notifier)
                        .setLineSpacing(selection.first);
                  },
                ),
              ),

              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Soften bright images in Dark Mode'),
                subtitle: const Text(
                  'Gently dims article photos at night to reduce glare',
                ),
                value: dimImages,
                onChanged: (value) {
                  ref
                      .read(dimImagesInDarkModeProvider.notifier)
                      .setDimImages(value);
                },
              ),

              const SizedBox(height: 28),

              // --- STORAGE & DATA SECTION ---
              Text('STORAGE & DATA', style: sectionHeaderStyle),
              const SizedBox(height: 12),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Pre-cache images for offline reading'),
                subtitle: const Text(
                  'Download article photos in the background during sync',
                ),
                value: precacheImages,
                onChanged: (value) {
                  ref
                      .read(precacheImagesForOfflineProvider.notifier)
                      .setPrecacheImages(value);
                },
              ),
              const Divider(),

              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Clear Offline Cache'),
                subtitle: Text(
                  '$cachedArticleCount cached articles + saved images',
                ),
                trailing: OutlinedButton(
                  onPressed: () => _clearCache(context, ref),
                  child: const Text('Clear Cache'),
                ),
              ),
              const Divider(),

              const SizedBox(height: 24),

              // --- SUBSCRIPTIONS (OPML) SECTION ---
              Text('SUBSCRIPTIONS (OPML)', style: sectionHeaderStyle),
              const SizedBox(height: 12),

              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Export Subscriptions'),
                subtitle: const Text(
                  'Save feeds, category order, and layouts as OPML',
                ),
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
              const Divider(),

              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Import Subscriptions'),
                subtitle: const Text(
                  'Restore or add feeds from any OPML file',
                ),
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

              const SizedBox(height: 28),

              // --- ABOUT SECTION ---
              Text('ABOUT', style: sectionHeaderStyle),
              const SizedBox(height: 12),
              Consumer(
                builder: (context, ref, _) {
                  final version =
                      ref.watch(appVersionProvider).value ?? '1.0.0';
                  return Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Broadsheet'),
                        subtitle: Text(
                          'Version $version • Offline-First RSS Reader',
                        ),
                      ),
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Support & Contact'),
                        subtitle: const Text(supportEmail),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          showDialog<void>(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              title: const Text('Support & Contact'),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Questions, bug reports, or feedback? Contact the developer directly:',
                                  ),
                                  const SizedBox(height: 12),
                                  SelectableText(
                                    supportEmail,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  SelectableText(
                                    supportUrl,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(dialogContext);
                                    _openExternalUri(
                                      context,
                                      Uri.parse(supportUrl),
                                      errorMessage:
                                          'Could not open support page.',
                                    );
                                  },
                                  child: const Text('Support Page'),
                                ),
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(dialogContext);
                                    _openExternalUri(
                                      context,
                                      Uri(
                                        scheme: 'mailto',
                                        path: supportEmail,
                                        queryParameters: const {
                                          'subject': 'Broadsheet Support',
                                        },
                                      ),
                                      errorMessage:
                                          'No email app found. Contact $supportEmail',
                                    );
                                  },
                                  child: const Text('Email Support'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(dialogContext),
                                  child: const Text('Close'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Privacy & Local Storage'),
                        subtitle: const Text(
                          'No accounts, no tracking, subscriptions stored on-device',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          showDialog<void>(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              title: const Text('Privacy & Local Storage'),
                              content: const Text(
                                'Broadsheet requires no account and collects no '
                                'analytics, advertising identifiers, or personal data.\n\n'
                                'Your feed subscriptions, reading preferences, cached '
                                'articles, and offline images are stored locally on your '
                                'device. Network requests are only made directly to '
                                'fetch the RSS/Atom feeds and articles you choose to read.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(dialogContext);
                                    _openExternalUri(
                                      context,
                                      Uri.parse(privacyPolicyUrl),
                                      errorMessage:
                                          'Could not open Privacy Policy.',
                                    );
                                  },
                                  child: const Text('Privacy Policy'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(dialogContext),
                                  child: const Text('OK'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const Divider(),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Open-Source Licenses'),
                        subtitle: const Text(
                          'Third-party libraries and font licenses',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          showLicensePage(
                            context: context,
                            applicationName: 'Broadsheet',
                            applicationVersion: version,
                            applicationLegalese:
                                'Offline-First RSS & Atom News Reader',
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypographyOptionCard extends StatelessWidget {
  final TypographyTheme typo;
  final bool selected;
  final VoidCallback onTap;

  const _TypographyOptionCard({
    required this.typo,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        width: 196,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? colorScheme.primaryContainer.withValues(alpha: 0.45)
              : colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? colorScheme.primary : colorScheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              typo.label,
              style: TextStyle(
                fontFamily: typo.headingFontFamily,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              typo.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: typo.bodyFontFamily,
                fontSize: 11.5,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}