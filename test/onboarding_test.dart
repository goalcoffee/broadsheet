import 'dart:io';

import 'package:broadsheet/features/library/library_provider.dart';
import 'package:broadsheet/features/library/opml_helper.dart';
import 'package:broadsheet/features/onboarding/onboarding_screen.dart';
import 'package:broadsheet/features/onboarding/starter_feeds.dart';
import 'package:broadsheet/models/feed_source.dart';
import 'package:broadsheet/services/article_extractor_service.dart';
import 'package:broadsheet/services/storage_boxes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  group('Starter feeds catalog', () {
    test('contains valid unique HTTPS feeds with valid layouts', () {
      expect(kStarterFeeds, isNotEmpty);

      final ids = <String>{};
      final urls = <String>{};
      int defaultCount = 0;

      for (final feed in kStarterFeeds) {
        expect(ids.add(feed.id), isTrue, reason: 'Duplicate id ${feed.id}');
        expect(
          urls.add(LibraryNotifier.normalizeUrl(feed.url).toLowerCase()),
          isTrue,
          reason: 'Duplicate url ${feed.url}',
        );
        expect(ArticleExtractorService.isValidHttpUrl(feed.url), isTrue);
        expect(feed.url.startsWith('https://'), isTrue);
        expect(OpmlHelper.validLayouts.contains(feed.suggestedLayout), isTrue);
        if (feed.selectedByDefault) {
          defaultCount++;
          expect(feed.licenseLabel, 'Public Domain');
        }
      }

      expect(defaultCount, greaterThanOrEqualTo(3));
    });
  });

  group('Onboarding state & LibraryNotifier with Hive', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('broadsheet_onboarding_');
      Hive.init(tempDir.path);
      await StorageBoxes.init();
    });

    tearDown(() async {
      await Hive.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('fresh install starts with zero feeds and onboarding incomplete', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(libraryProvider).feeds, isEmpty);
      expect(container.read(onboardingCompletedProvider), isFalse);
    });

    test('existing install with saved feeds skips onboarding automatically', () async {
      final existing = FeedSource(
        id: 'existing-1',
        url: 'https://example.org/rss.xml',
        title: 'Existing Feed',
        category: 'News',
      );
      await StorageBoxes.feeds.put(existing.id, existing.toJson());

      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(onboardingCompletedProvider), isTrue);
      expect(container.read(libraryProvider).feeds.length, 1);
    });

    test('addFeedsBatch deduplicates URLs and applies suggested layouts', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(libraryProvider.notifier);
      await notifier.addFeed(
        'Existing Science',
        'https://www.nasa.gov/news-release/feed',
        'Science & Space',
      );
      await notifier.updateCategoryLayout('Science & Space', 'List');

      final added = await notifier.addFeedsBatch(
        [
          for (final feed in kStarterFeeds.where((f) => f.selectedByDefault))
            feed.toFeedSource(),
        ],
        suggestedLayouts: {
          for (final feed in kStarterFeeds.where((f) => f.selectedByDefault))
            feed.category: feed.suggestedLayout,
        },
      );

      final library = container.read(libraryProvider);
      // NASA News Releases was already subscribed (with/without trailing slash).
      expect(added, 3);
      expect(library.feeds.length, 4);
      // Preserves existing category layout while applying suggested layouts to new ones.
      expect(library.layoutForCategory('Science & Space'), 'List');
      expect(library.layoutForCategory('Photography'), 'Gallery');
      expect(library.layoutForCategory('History & Culture'), 'Magazine');
    });

    test('completing onboarding persists even when starting empty', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container
          .read(onboardingCompletedProvider.notifier)
          .completeOnboarding();

      expect(container.read(onboardingCompletedProvider), isTrue);
      expect(
        StorageBoxes.settings.get(OnboardingCompletedNotifier.settingsKey),
        isTrue,
      );
      expect(container.read(libraryProvider).feeds, isEmpty);
    });
  });

  group('OnboardingScreen widget', () {
    testWidgets(
      'pre-selects public-domain feeds and submits chosen feeds on Continue',
      (WidgetTester tester) async {
        final fakeLibrary = _RecordingLibraryNotifier();
        final fakeOnboarding = _RecordingOnboardingNotifier();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              libraryProvider.overrideWith(() => fakeLibrary),
              onboardingCompletedProvider.overrideWith(() => fakeOnboarding),
            ],
            child: const MaterialApp(home: OnboardingScreen()),
          ),
        );

        expect(find.text('WELCOME TO BROADSHEET'), findsOneWidget);
        expect(find.text('Continue with 4 feeds'), findsOneWidget);
        expect(find.text('Import OPML'), findsOneWidget);
        expect(find.text('Start empty'), findsOneWidget);

        // Toggle off one pre-selected feed.
        await tester.tap(find.text('NOAA News'));
        await tester.pump();
        expect(find.text('Continue with 3 feeds'), findsOneWidget);

        // Submit selection.
        await tester.tap(find.text('Continue with 3 feeds'));
        await tester.pumpAndSettle();

        expect(fakeLibrary.addedBatches.length, 1);
        expect(fakeLibrary.addedBatches.single.length, 3);
        expect(
          fakeLibrary.addedBatches.single.map((f) => f.title),
          isNot(contains('NOAA News')),
        );
        expect(fakeLibrary.lastSuggestedLayouts['Photography'], 'Gallery');
        expect(fakeOnboarding.completed, isTrue);
      },
    );

    testWidgets('Start empty completes onboarding without adding feeds', (
      WidgetTester tester,
    ) async {
      final fakeLibrary = _RecordingLibraryNotifier();
      final fakeOnboarding = _RecordingOnboardingNotifier();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            libraryProvider.overrideWith(() => fakeLibrary),
            onboardingCompletedProvider.overrideWith(() => fakeOnboarding),
          ],
          child: const MaterialApp(home: OnboardingScreen()),
        ),
      );

      await tester.tap(find.text('Start empty'));
      await tester.pumpAndSettle();

      expect(fakeLibrary.addedBatches, isEmpty);
      expect(fakeOnboarding.completed, isTrue);
    });

    testWidgets('Import OPML completes onboarding when feeds are imported', (
      WidgetTester tester,
    ) async {
      final fakeLibrary = _RecordingLibraryNotifier(opmlImportResult: 5);
      final fakeOnboarding = _RecordingOnboardingNotifier();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            libraryProvider.overrideWith(() => fakeLibrary),
            onboardingCompletedProvider.overrideWith(() => fakeOnboarding),
          ],
          child: const MaterialApp(home: OnboardingScreen()),
        ),
      );

      await tester.tap(find.text('Import OPML'));
      await tester.pumpAndSettle();

      expect(fakeLibrary.importOpmlCalled, isTrue);
      expect(fakeOnboarding.completed, isTrue);
    });

    testWidgets('Import OPML stays on onboarding when cancelled', (
      WidgetTester tester,
    ) async {
      final fakeLibrary = _RecordingLibraryNotifier(opmlImportResult: 0);
      final fakeOnboarding = _RecordingOnboardingNotifier();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            libraryProvider.overrideWith(() => fakeLibrary),
            onboardingCompletedProvider.overrideWith(() => fakeOnboarding),
          ],
          child: const MaterialApp(home: OnboardingScreen()),
        ),
      );

      await tester.tap(find.text('Import OPML'));
      await tester.pumpAndSettle();

      expect(fakeLibrary.importOpmlCalled, isTrue);
      expect(fakeOnboarding.completed, isFalse);
      expect(find.text('No new feeds imported.'), findsOneWidget);
    });
  });
}

class _RecordingLibraryNotifier extends LibraryNotifier {
  final int opmlImportResult;
  final List<List<FeedSource>> addedBatches = [];
  Map<String, String> lastSuggestedLayouts = const {};
  bool importOpmlCalled = false;

  _RecordingLibraryNotifier({this.opmlImportResult = 0});

  @override
  LibraryState build() => const LibraryState(
    feeds: [],
    categoryOrder: [],
    categoryLayouts: {},
  );

  @override
  Future<int> addFeedsBatch(
    List<FeedSource> newFeeds, {
    Map<String, String> suggestedLayouts = const {},
  }) async {
    addedBatches.add(List<FeedSource>.from(newFeeds));
    lastSuggestedLayouts = Map<String, String>.from(suggestedLayouts);
    return newFeeds.length;
  }

  @override
  Future<int> importOpml() async {
    importOpmlCalled = true;
    return opmlImportResult;
  }
}

class _RecordingOnboardingNotifier extends OnboardingCompletedNotifier {
  bool completed = false;

  @override
  bool build() => false;

  @override
  Future<void> completeOnboarding() async {
    completed = true;
    state = true;
  }
}
