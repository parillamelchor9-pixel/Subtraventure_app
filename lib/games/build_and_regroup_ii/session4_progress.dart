import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Uses the same local-storage package as GameProgress, under a separate key.
/// It never clears completed lessons, badges, or other sessions' data.
class Session4ProgressStore {
  Session4ProgressStore({this.preferences});
  static const key = 'subtraventure.session4.activity.v1';
  final SharedPreferencesAsync? preferences;
  SharedPreferencesAsync? _instance;
  SharedPreferencesAsync get _storage =>
      _instance ??= preferences ?? SharedPreferencesAsync();
  Future<void> _pending = Future.value();
  bool failed = false;
  Future<Map<String, dynamic>?> load() async {
    try {
      final value = await _storage.getString(key);
      if (value == null) return null;
      final data = jsonDecode(value);
      if (data is Map<String, dynamic> && data['version'] == 1) return data;
    } catch (_) {
      /* Start safely if this activity's draft cannot be read. */
    }
    return null;
  }

  void save(Map<String, dynamic> data) {
    final snapshot = jsonEncode(data);
    _pending = _pending.then((_) async {
      try {
        await _storage.setString(key, snapshot);
        failed = false;
      } catch (_) {
        failed = true;
      }
    });
  }

  Future<bool> flush() async {
    await _pending;
    return !failed;
  }
}
