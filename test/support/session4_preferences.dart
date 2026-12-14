import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MemorySession4Preferences extends Fake implements SharedPreferencesAsync {
  MemorySession4Preferences([Map<String, String>? disk]) : disk = disk ?? {};
  final Map<String, String> disk;
  final _failure = ValueNotifier(false);
  bool get failWrites => _failure.value;
  set failWrites(bool value) => _failure.value = value;
  @override
  Future<String?> getString(String key) async => disk[key];
  @override
  Future<void> setString(String key, String value) async {
    if (failWrites) throw StateError('Storage unavailable');
    disk[key] = value;
  }
}
