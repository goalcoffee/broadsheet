import 'package:flutter/foundation.dart';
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
      _openBoxSafely(feedsBoxName),
      _openBoxSafely(articlesBoxName),
      _openBoxSafely(settingsBoxName),
    ]);
  }

  /// Opens [name], recovering from on-disk box corruption (e.g., after an abrupt
  /// OS kill during a write) by recreating the corrupted box instead of failing
  /// app launch permanently.
  static Future<Box<dynamic>> _openBoxSafely(String name) async {
    if (Hive.isBoxOpen(name)) {
      return Hive.box<dynamic>(name);
    }
    try {
      return await Hive.openBox<dynamic>(name);
    } catch (e) {
      debugPrint(
        'Hive box "$name" failed to open ($e); resetting corrupted box.',
      );
      try {
        await Hive.deleteBoxFromDisk(name);
      } catch (deleteError) {
        debugPrint('Failed deleting corrupted box "$name": $deleteError');
      }
      return Hive.openBox<dynamic>(name);
    }
  }

  static Box<dynamic> get feeds => Hive.box<dynamic>(feedsBoxName);
  static Box<dynamic> get articles => Hive.box<dynamic>(articlesBoxName);
  static Box<dynamic> get settings => Hive.box<dynamic>(settingsBoxName);
}
