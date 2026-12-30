import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../library/library_provider.dart';

/// Opens a quick, calm appearance bottom sheet directly inside the Reader so
/// users can tune text size, line spacing, theme mode, palette, and typography
/// live without leaving their article.
void showReaderAppearanceSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => const _ReaderAppearanceSheet(),
  );
}

class _ReaderAppearanceSheet extends ConsumerWidget {
  const _ReaderAppearanceSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textSize = ref.watch(readerTextSizeProvider);
    final lineSpacing = ref.watch(readerLineSpacingProvider);
    final themeMode = ref.watch(themeModeProvider);
    final colorTheme = ref.watch(colorThemeProvider);
    final typoTheme = ref.watch(typographyThemeProvider);
    final brightness = Theme.of(context).brightness;
    final colorScheme = Theme.of(context).colorScheme;

    final labelStyle = TextStyle(
      fontSize: 10,
      letterSpacing: 1.5,
      fontWeight: FontWeight.bold,
      color: colorScheme.outline,
    );

    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('READING APPEARANCE', style: labelStyle),
                const SizedBox(height: 16),

                // --- Text Size ---
                Row(
                  children: [
                    SizedBox(
                      width: 88,
                      child: Text(
                        'Text Size',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Expanded(
                      child: SegmentedButton<ReaderTextSize>(
                        showSelectedIcon: false,
                        segments: [
                          for (final size in ReaderTextSize.values)
                            ButtonSegment(value: size, label: Text(size.label)),
                        ],
                        selected: {textSize},
                        onSelectionChanged: (selection) {
                          ref
                              .read(readerTextSizeProvider.notifier)
                              .setTextSize(selection.first);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // --- Line Spacing ---
                Row(
                  children: [
                    SizedBox(
                      width: 88,
                      child: Text(
                        'Spacing',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Expanded(
                      child: SegmentedButton<ReaderLineSpacing>(
                        showSelectedIcon: false,
                        segments: [
                          for (final spacing in ReaderLineSpacing.values)
                            ButtonSegment(
                              value: spacing,
                              label: Text(spacing.label),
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
                  ],
                ),
                const SizedBox(height: 12),

                // --- Light / Dark / System ---
                Row(
                  children: [
                    SizedBox(
                      width: 88,
                      child: Text(
                        'Mode',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Expanded(
                      child: SegmentedButton<ThemeMode>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text('System'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text('Light'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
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
                  ],
                ),

                const SizedBox(height: 20),
                Text('PALETTE', style: labelStyle),
                const SizedBox(height: 10),
                SizedBox(
                  height: 62,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: AppColorTheme.values.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final themeOption = AppColorTheme.values[index];
                      final scheme = AppTheme.getColorScheme(
                        brightness,
                        themeOption,
                      );
                      final isSelected = themeOption == colorTheme;

                      return InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => ref
                            .read(colorThemeProvider.notifier)
                            .setColorTheme(themeOption),
                        child: Container(
                          width: 84,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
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
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: scheme.onSurface,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: scheme.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                themeOption.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 18),
                Text('TYPOGRAPHY', style: labelStyle),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final typo in TypographyTheme.values)
                      ChoiceChip(
                        selected: typo == typoTheme,
                        label: Text(
                          typo.label,
                          style: TextStyle(
                            fontFamily: typo.headingFontFamily,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onSelected: (_) => ref
                            .read(typographyThemeProvider.notifier)
                            .setTypographyTheme(typo),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
