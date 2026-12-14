import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MemoryPracticePreferences extends Fake implements SharedPreferencesAsync {
  final disk = <String, String>{};
  @override
  Future<String?> getString(String key) async => disk[key];
  @override
  Future<void> setString(String key, String value) async {
    disk[key] = value;
  }
}
