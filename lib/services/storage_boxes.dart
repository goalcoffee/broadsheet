import 'package:hive/hive.dart';

/// Centralized access to pre-opened Hive boxes.
///
/// Call [init] once at startup (after `Hive.initFlutter()`) so providers can read
/// persisted preferences and cached data synchronously without startup flicker
/// or repeated `Hive.openBox` overhead.
class StorageBoxes {
  static const String feedsBoxName = 'feeds_box';
  static const String articlesBoxName = 'articles_box';
  static const String settingsBoxName = 'settings_box';

  static Future<void> init() async {
    await Future.wait([
      if (!Hive.isBoxOpen(feedsBoxName)) Hive.openBox<dynamic>(feedsBoxName),
      if (!Hive.isBoxOpen(articlesBoxName))
        Hive.openBox<dynamic>(articlesBoxName),
      if (!Hive.isBoxOpen(settingsBoxName))
        Hive.openBox<dynamic>(settingsBoxName),
    ]);
  }

  static Box<dynamic> get feeds => Hive.box<dynamic>(feedsBoxName);
  static Box<dynamic> get articles => Hive.box<dynamic>(articlesBoxName);
  static Box<dynamic> get settings => Hive.box<dynamic>(settingsBoxName);
}
