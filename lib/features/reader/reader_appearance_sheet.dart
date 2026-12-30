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
    builder: (context) => const ReaderAppearanceSheet(),
  );
}

class ReaderAppearanceSheet extends ConsumerWidget {
  const ReaderAppearanceSheet({super.key});

  Widget _segmentLabel(String text) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textSize = ref.watch(readerTextSizeProvider);
    final lineSpacing = ref.watch(readerLineSpacingProvider);
    final themeMode = ref.watch(themeModeProvider);
    final colorTheme = ref.watch(colorThemeProvider);
    final typoTheme = ref.watch(typographyThemeProvider);
    final brightness = Theme.of(context).brightness;
    final colorScheme = Theme.of(context).colorScheme;

    final sectionLabelStyle = TextStyle(
      fontSize: 10,
      letterSpacing: 1.5,
      fontWeight: FontWeight.bold,
      color: colorScheme.outline,
    );

    final controlLabelStyle = TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
      color: colorScheme.onSurfaceVariant,
    );

    const compactSegmentStyle = ButtonStyle(
      visualDensity: VisualDensity.compact,
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 6)),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('READING APPEARANCE', style: sectionLabelStyle),
                const SizedBox(height: 14),

                // --- Text Size ---
                Text('Text Size', style: controlLabelStyle),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ReaderTextSize>(
                    showSelectedIcon: false,
                    style: compactSegmentStyle,
                    segments: [
                      for (final size in ReaderTextSize.values)
                        ButtonSegment(
                          value: size,
                          label: _segmentLabel(size.label),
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
                const SizedBox(height: 14),

                // --- Line Spacing ---
                Text('Line Spacing', style: controlLabelStyle),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ReaderLineSpacing>(
                    showSelectedIcon: false,
                    style: compactSegmentStyle,
                    segments: [
                      for (final spacing in ReaderLineSpacing.values)
                        ButtonSegment(
                          value: spacing,
                          label: _segmentLabel(spacing.label),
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
                const SizedBox(height: 14),

                // --- Light / Dark / System ---
                Text('Theme Mode', style: controlLabelStyle),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    style: compactSegmentStyle,
                    segments: [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: _segmentLabel('System'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: _segmentLabel('Light'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: _segmentLabel('Dark'),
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

                const SizedBox(height: 20),
                Text('PALETTE', style: sectionLabelStyle),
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
                Text('TYPOGRAPHY', style: sectionLabelStyle),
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
