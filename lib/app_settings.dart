import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One set of saved volume levels for both the home screen and the map.
class AppSettings {
  static final changes = ValueNotifier<int>(0);
  static const storageKey = 'subtraventure.audio_settings.v1';
  static List<double> _values = [0.65, 0.65, 0.58];
  static List<double> get values => List.unmodifiable(_values);
  static SharedPreferencesAsync? _preferences;
  static Future<void> _pending = Future.value();

  static Future<void> initialize({SharedPreferencesAsync? preferences}) async {
    await _pending;
    _preferences = preferences ?? SharedPreferencesAsync();
    _values = [0.65, 0.65, 0.58];
    try {
      final stored = await _preferences!.getStringList(storageKey);
      if (stored == null || stored.length != 3) return;
      final parsed = stored.map(double.tryParse).toList();
      if (parsed.every((value) => value != null && value.isFinite)) {
        _values = parsed.map((value) => value!.clamp(0.0, 1.0)).toList();
      }
    } catch (error) {
      debugPrint('Could not restore audio settings: $error');
    } finally {
      changes.value++;
    }
  }

  static Future<void> save(List<double> values) {
    _values = values.map((value) => value.clamp(0.0, 1.0)).toList();
    changes.value++;
    final preferences = _preferences;
    if (preferences == null) return Future.value();
    final snapshot = _values.map((value) => value.toString()).toList();
    _pending = _pending
        .then((_) => preferences.setStringList(storageKey, snapshot))
        .catchError((Object error) {
          debugPrint('Could not save audio settings: $error');
        });
    return _pending;
  }
}
