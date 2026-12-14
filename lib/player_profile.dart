import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const explorerNames = [
  'Liam',
  'Mia',
  'Noah',
  'Luna',
  'Leo',
  'Ava',
  'Ethan',
  'Zoe',
  'Lucas',
  'Chloe',
  'Oliver',
  'Sofia',
];
const minimumExplorerAge = 4;
const maximumExplorerAge = 12;

class PlayerProfile {
  const PlayerProfile({required this.avatar, required this.age});
  final String avatar;
  final int age;
  String get name =>
      explorerNames.firstWhere((name) => name.toLowerCase() == avatar);
  String get image => 'assets/images/main_screen/avatars/$avatar.png';
}

/// The chosen explorer and age stay on this device, separate from lesson scores.
class PlayerProfiles {
  static const storageKey = 'subtraventure.explorer.v1';
  static final current = ValueNotifier<PlayerProfile?>(null);
  static SharedPreferencesAsync? _preferences;

  static Future<void> initialize({SharedPreferencesAsync? preferences}) async {
    _preferences = preferences ?? SharedPreferencesAsync();
    current.value = null;
    try {
      final raw = await _preferences!.getString(storageKey);
      if (raw == null) return;
      final decoded = jsonDecode(raw);
      if (decoded case {
        'version': 1,
        'avatar': final String avatar,
        'age': final int age,
      }) {
        if (explorerNames.any((name) => name.toLowerCase() == avatar) &&
            age >= minimumExplorerAge &&
            age <= maximumExplorerAge) {
          current.value = PlayerProfile(avatar: avatar, age: age);
        }
      }
    } catch (error) {
      debugPrint('Could not restore explorer: $error');
    }
  }

  static Future<void> save(PlayerProfile profile) async {
    if (!explorerNames.any((name) => name.toLowerCase() == profile.avatar) ||
        profile.age < minimumExplorerAge ||
        profile.age > maximumExplorerAge) {
      throw ArgumentError('Choose an available explorer and age.');
    }
    final preferences = _preferences ??= SharedPreferencesAsync();
    await preferences.setString(
      storageKey,
      jsonEncode({'version': 1, 'avatar': profile.avatar, 'age': profile.age}),
    );
    current.value = profile;
  }
}
