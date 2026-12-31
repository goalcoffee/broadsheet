import 'dart:io';

import 'package:broadsheet/core/settings_screen.dart';
import 'package:broadsheet/features/library/library_provider.dart';
import 'package:broadsheet/models/feed_item.dart';
import 'package:broadsheet/services/storage_boxes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  group('SettingsScreen Support & Privacy links', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('broadsheet_settings_');
      Hive.init(tempDir.path);
      await StorageBoxes.init();
    });

    tearDown(() async {
      await Hive.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    testWidgets(
      'displays Support & Contact and Privacy Policy actions in About section',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              articlesProvider.overrideWith(_EmptyArticlesNotifier.new),
              appVersionProvider.overrideWith((ref) async => '1.0.0 (1)'),
            ],
            child: const MaterialApp(home: SettingsScreen()),
          ),
        );
        await tester.pumpAndSettle();

        final listView = find.byType(ListView);
        await tester.scrollUntilVisible(
          find.text('Open-Source Licenses'),
          300,
          scrollable: find
              .descendant(of: listView, matching: find.byType(Scrollable))
              .first,
        );
        await tester.pumpAndSettle();

        expect(find.text('Support & Contact'), findsOneWidget);
        expect(find.text(SettingsScreen.supportEmail), findsOneWidget);

        await tester.tap(find.text('Support & Contact'));
        await tester.pumpAndSettle();

        expect(find.text(SettingsScreen.supportUrl), findsOneWidget);
        expect(find.text('Support Page'), findsOneWidget);
        expect(find.text('Email Support'), findsOneWidget);

        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Privacy & Local Storage'));
        await tester.pumpAndSettle();

        expect(find.text('Privacy Policy'), findsOneWidget);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
      },
    );
  });
}

class _EmptyArticlesNotifier extends ArticlesNotifier {
  @override
  Future<List<FeedItem>> build() async => const [];
}
