import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/main.dart';
import 'package:subraventure_app/player_profile.dart';

void main() {
  testWidgets('Main screen hides session review control', (tester) async {
    PlayerProfiles.current.value = const PlayerProfile(avatar: 'liam', age: 7);
    await tester.pumpWidget(const MyApp());
    expect(find.byKey(const ValueKey('toggle-session-review')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    PlayerProfiles.current.value = null;
  });
}
