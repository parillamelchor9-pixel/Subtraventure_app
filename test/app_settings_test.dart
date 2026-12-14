import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subraventure_app/app_settings.dart';

class _Preferences extends Fake implements SharedPreferencesAsync {
  final disk = <String, List<String>>{};

  @override
  Future<List<String>?> getStringList(String key) async => disk[key];

  @override
  Future<void> setStringList(String key, List<String> value) async {
    disk[key] = List.of(value);
  }
}

void main() {
  test(
    'Saved volume levels survive reload and do not retain the draft list',
    () async {
      final preferences = _Preferences();
      await AppSettings.initialize(preferences: preferences);
      final draft = [.2, .4, .6];
      await AppSettings.save(draft);
      draft[0] = .9;
      await AppSettings.initialize(preferences: preferences);
      expect(AppSettings.values, [.2, .4, .6]);
    },
  );

  test(
    'Invalid stored settings restore defaults; valid levels are clamped',
    () async {
      final preferences = _Preferences();
      preferences.disk[AppSettings.storageKey] = ['NaN', '.4', '.6'];
      await AppSettings.initialize(preferences: preferences);
      expect(AppSettings.values, [.65, .65, .58]);
      preferences.disk[AppSettings.storageKey] = ['-1', '2', '.6'];
      await AppSettings.initialize(preferences: preferences);
      expect(AppSettings.values, [0, 1, .6]);
    },
  );
}
