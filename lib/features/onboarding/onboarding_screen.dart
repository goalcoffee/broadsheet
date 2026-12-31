import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../library/library_provider.dart';
import 'starter_feeds.dart';

/// First-run (and optional starter-feed picker) onboarding screen.
///
/// Lets readers start with curated open/public-domain feeds, import an existing
/// OPML subscription file, or begin with an empty library.
class OnboardingScreen extends ConsumerStatefulWidget {
  /// When `true`, renders as the initial full-screen onboarding flow and marks
  /// [onboardingCompletedProvider] complete on finish.
  ///
  /// When `false`, renders with an app bar back button so users who started
  /// empty can browse and add starter feeds later.
  final bool isFirstRun;

  /// Optional list of starter feeds to display (defaults to [kStarterFeeds]).
  final List<StarterFeed> starterFeeds;

  const OnboardingScreen({
    super.key,
    this.isFirstRun = true,
    this.starterFeeds = kStarterFeeds,
  });

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late final Set<String> _selectedIds;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final existingUrls = ref
        .read(libraryProvider)
        .feeds
        .map((f) => LibraryNotifier.normalizeUrl(f.url).toLowerCase())
        .toSet();

    _selectedIds = {
      for (final feed in widget.starterFeeds)
        if (feed.selectedByDefault &&
            !existingUrls.contains(
              LibraryNotifier.normalizeUrl(feed.url).toLowerCase(),
            ))
          feed.id,
    };
  }

  List<StarterFeed> _availableFeeds(Set<String> existingUrls) {
    return [
      for (final feed in widget.starterFeeds)
        if (!existingUrls.contains(
          LibraryNotifier.normalizeUrl(feed.url).toLowerCase(),
        ))
          feed,
    ];
  }

  void _toggleFeed(String id) {
    setState(() {
      if (!_selectedIds.remove(id)) {
        _selectedIds.add(id);
      }
    });
  }

  void _toggleSelectAll(List<StarterFeed> availableFeeds) {
    final availableIds = {for (final f in availableFeeds) f.id};
    final allSelected =
        availableIds.isNotEmpty && _selectedIds.containsAll(availableIds);
    setState(() {
      if (allSelected) {
        _selectedIds.clear();
      } else {
        _selectedIds
          ..clear()
          ..addAll(availableIds);
      }
    });
  }

  Future<void> _finishWithSelectedFeeds() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      final chosen = [
        for (final feed in widget.starterFeeds)
          if (_selectedIds.contains(feed.id)) feed,
      ];

      if (chosen.isNotEmpty) {
        final suggestedLayouts = <String, String>{
          for (final feed in chosen) feed.category: feed.suggestedLayout,
        };
        await ref
            .read(libraryProvider.notifier)
            .addFeedsBatch(
              [for (final feed in chosen) feed.toFeedSource()],
              suggestedLayouts: suggestedLayouts,
            );
      }

      if (widget.isFirstRun) {
        await ref
            .read(onboardingCompletedProvider.notifier)
            .completeOnboarding();
      } else if (mounted) {
        Navigator.of(context).pop(chosen.length);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _startEmpty() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      if (widget.isFirstRun) {
        await ref
            .read(onboardingCompletedProvider.notifier)
            .completeOnboarding();
      } else if (mounted) {
        Navigator.of(context).pop(0);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _handleImportOpml() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      final importedCount = await ref
          .read(libraryProvider.notifier)
          .importOpml();

      if (!mounted) return;

      if (importedCount > 0) {
        if (widget.isFirstRun) {
          await ref
              .read(onboardingCompletedProvider.notifier)
              .completeOnboarding();
        } else {
          Navigator.of(context).pop(importedCount);
        }
      } else {
        final message = importedCount == 0
            ? 'No new feeds imported.'
            : 'Unable to import that OPML file.';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final existingFeeds = ref.watch(libraryProvider.select((s) => s.feeds));
    final existingUrls = {
      for (final f in existingFeeds)
        LibraryNotifier.normalizeUrl(f.url).toLowerCase(),
    };
    final availableFeeds = _availableFeeds(existingUrls);
    final availableIds = {for (final f in availableFeeds) f.id};
    final selectedCount = _selectedIds.where(availableIds.contains).length;
    final allSelected =
        availableIds.isNotEmpty && selectedCount == availableIds.length;

    final sectionHeaderStyle = TextStyle(
      fontSize: 10.5,
      letterSpacing: 1.6,
      fontWeight: FontWeight.bold,
      color: colorScheme.outline,
    );

    return Scaffold(
      appBar: widget.isFirstRun
          ? null
          : AppBar(
              title: const Text(
                'STARTER FEEDS',
                style: TextStyle(
                  fontSize: 13,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              centerTitle: true,
            ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      24,
                      widget.isFirstRun ? 32 : 16,
                      24,
                      20,
                    ),
                    children: [
                      if (widget.isFirstRun) ...[
                        Text(
                          'WELCOME TO BROADSHEET',
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 1.8,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Build your first edition',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Pick from open, public-domain feeds to explore '
                          'Broadsheet right away, import an OPML file, or '
                          'start with an empty library. Subscriptions stay '
                          'private on your device.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 24),
                      ] else ...[
                        Text(
                          'Open & public-domain feeds',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Select any starter feeds below to add them to your '
                          'library. You can customize categories, layouts, or '
                          'remove them at any time.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                      Row(
                        children: [
                          Text('OPEN STARTER FEEDS', style: sectionHeaderStyle),
                          const Spacer(),
                          if (availableFeeds.isNotEmpty)
                            TextButton(
                              onPressed: _isSubmitting
                                  ? null
                                  : () => _toggleSelectAll(availableFeeds),
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                              ),
                              child: Text(
                                allSelected ? 'Clear all' : 'Select all',
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      for (final feed in widget.starterFeeds) ...[
                        _StarterFeedTile(
                          feed: feed,
                          isAlreadySubscribed: existingUrls.contains(
                            LibraryNotifier.normalizeUrl(
                              feed.url,
                            ).toLowerCase(),
                          ),
                          isSelected: _selectedIds.contains(feed.id),
                          onTap: _isSubmitting
                              ? null
                              : () => _toggleFeed(feed.id),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
                Divider(height: 1, color: colorScheme.outlineVariant),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton(
                        onPressed: _isSubmitting
                            ? null
                            : (selectedCount > 0
                                  ? _finishWithSelectedFeeds
                                  : _startEmpty),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                selectedCount > 0
                                    ? (widget.isFirstRun
                                          ? 'Continue with $selectedCount ${selectedCount == 1 ? 'feed' : 'feeds'}'
                                          : 'Add $selectedCount ${selectedCount == 1 ? 'feed' : 'feeds'}')
                                    : (widget.isFirstRun
                                          ? 'Start empty'
                                          : 'Done'),
                              ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _isSubmitting ? null : _handleImportOpml,
                            icon: const Icon(
                              Icons.file_upload_outlined,
                              size: 18,
                            ),
                            label: const Text('Import OPML'),
                          ),
                          if (widget.isFirstRun && selectedCount > 0)
                            TextButton(
                              onPressed: _isSubmitting ? null : _startEmpty,
                              child: const Text('Start empty'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StarterFeedTile extends StatelessWidget {
  final StarterFeed feed;
  final bool isAlreadySubscribed;
  final bool isSelected;
  final VoidCallback? onTap;

  const _StarterFeedTile({
    required this.feed,
    required this.isAlreadySubscribed,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final active = !isAlreadySubscribed && isSelected;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: isAlreadySubscribed ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: active
              ? colorScheme.primaryContainer.withValues(alpha: 0.35)
              : colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? colorScheme.primary : colorScheme.outlineVariant,
            width: active ? 1.5 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: isAlreadySubscribed
                  ? Icon(
                      Icons.check_circle,
                      size: 20,
                      color: colorScheme.outline,
                    )
                  : Icon(
                      active
                          ? Icons.check_box
                          : Icons.check_box_outline_blank,
                      size: 20,
                      color: active ? colorScheme.primary : colorScheme.outline,
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    feed.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isAlreadySubscribed
                          ? colorScheme.onSurfaceVariant
                          : colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    feed.description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _MetaPill(label: feed.category),
                      _MetaPill(label: feed.licenseLabel),
                      if (isAlreadySubscribed)
                        const _MetaPill(label: 'Subscribed'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final String label;

  const _MetaPill({required this.label});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
