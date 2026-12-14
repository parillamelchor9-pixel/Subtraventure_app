import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/main.dart';
import 'package:subraventure_app/map_screen.dart';
import 'package:subraventure_app/player_profile.dart';
import 'package:subraventure_app/player_setup_screen.dart';

import 'support/practice_zone_i_preferences.dart';

class _FailingProfilePreferences extends MemoryPracticePreferences {
  final reject = ValueNotifier(true);
  @override
  Future<void> setString(String key, String value) async {
    if (reject.value) throw StateError('Storage temporarily unavailable');
    await super.setString(key, value);
  }
}

void main() {
  late MemoryPracticePreferences preferences;
  setUp(() async {
    preferences = MemoryPracticePreferences();
    await PlayerProfiles.initialize(preferences: preferences);
  });
  tearDown(() => PlayerProfiles.current.value = null);

  for (final fromMap in [false, true]) {
    testWidgets(
      'Settings on ${fromMap ? 'map' : 'home'} can edit the saved explorer',
      (tester) async {
        await PlayerProfiles.save(const PlayerProfile(avatar: 'liam', age: 7));
        await tester.pumpWidget(
          fromMap ? const MaterialApp(home: MapScreen()) : const MyApp(),
        );
        await tester.tap(find.byTooltip('Settings'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('Liam · 7 years old'), findsOneWidget);
        final music = tester.widget<Slider>(
          find.byKey(const ValueKey('Music')),
        );
        music.onChanged!(.23);
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('settings-edit-profile')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(find.byKey(const ValueKey('choose-avatar-sofia')));
        await tester.tap(find.byTooltip('Next age'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const ValueKey('explorer-continue')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 700));
        expect(find.byType(PlayerSetupScreen), findsNothing);
        expect(find.text('Sofia · 8 years old'), findsOneWidget);
        expect(
          tester.widget<Slider>(find.byKey(const ValueKey('Music'))).value,
          .23,
        );
        expect(PlayerProfiles.current.value!.avatar, 'sofia');
        expect(PlayerProfiles.current.value!.age, 8);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets('A failed save keeps the choices and allows retry', (
    tester,
  ) async {
    final disk = _FailingProfilePreferences();
    await PlayerProfiles.initialize(preferences: disk);
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.byKey(const ValueKey('choose-avatar-sofia')));
    await tester.tap(find.byKey(const ValueKey('explorer-continue')));
    await tester.pump();
    expect(PlayerProfiles.current.value, isNull);
    expect(find.text('Could not save. Tap to try again.'), findsOneWidget);
    expect(find.text('Sofia'), findsOneWidget);
    disk.reject.value = false;
    await tester.tap(find.byKey(const ValueKey('explorer-continue')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(PlayerProfiles.current.value!.avatar, 'sofia');
    expect(find.byType(MainScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Age arrows stop at both supported ages', (tester) async {
    for (final age in [minimumExplorerAge, maximumExplorerAge]) {
      await tester.pumpWidget(
        MaterialApp(
          home: PlayerSetupScreen(
            key: ValueKey(age),
            initial: PlayerProfile(avatar: 'liam', age: age),
            onSaved: () {},
          ),
        ),
      );
      final arrow = tester.widget<IconButton>(
        find.byWidgetPredicate(
          (widget) =>
              widget is IconButton &&
              widget.tooltip ==
                  (age == minimumExplorerAge ? 'Previous age' : 'Next age'),
        ),
      );
      expect(arrow.onPressed, isNull);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox());
  });

  test(
    'Explorer and age survive restart; damaged profiles reopen setup',
    () async {
      await PlayerProfiles.save(const PlayerProfile(avatar: 'sofia', age: 9));
      await PlayerProfiles.initialize(preferences: preferences);
      expect(PlayerProfiles.current.value!.name, 'Sofia');
      expect(PlayerProfiles.current.value!.age, 9);
      preferences.disk[PlayerProfiles.storageKey] = jsonEncode({
        'version': 1,
        'avatar': 'missing',
        'age': 9,
      });
      await PlayerProfiles.initialize(preferences: preferences);
      expect(PlayerProfiles.current.value, isNull);
    },
  );

  testWidgets(
    'First launch chooses an avatar and swipes age before entering home',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      expect(find.byType(PlayerSetupScreen), findsOneWidget);
      expect(find.byType(MainScreen), findsNothing);
      expect(
        find.byKey(const ValueKey('explorer-avatar-grid')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('choose-avatar-mia')));
      await tester.pump();
      expect(find.text('Mia'), findsOneWidget);
      expect(find.text('How old are you?'), findsOneWidget);
      await tester.drag(
        find.byKey(const PageStorageKey('age-carousel')),
        const Offset(-170, 0),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.byKey(const ValueKey('explorer-continue')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(PlayerProfiles.current.value!.avatar, 'mia');
      expect(PlayerProfiles.current.value!.age, greaterThan(7));
      expect(find.byType(MainScreen), findsOneWidget);
      expect(find.byType(PlayerSetupScreen), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await PlayerProfiles.initialize(preferences: preferences);
      await tester.pumpWidget(const MyApp());
      expect(find.byType(MainScreen), findsOneWidget);
      expect(find.byType(PlayerSetupScreen), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Existing explorer can change avatar and age from home', (
    tester,
  ) async {
    await PlayerProfiles.save(const PlayerProfile(avatar: 'liam', age: 7));
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.byKey(const ValueKey('edit-player-profile')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const ValueKey('choose-avatar-mia')));
    await tester.tap(find.byTooltip('Next age'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const ValueKey('explorer-continue')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 500));
    expect(PlayerProfiles.current.value!.avatar, 'mia');
    expect(find.byType(PlayerSetupScreen), findsNothing);
    expect(
      tester.widget<MainScreen>(find.byType(MainScreen)).profile!.avatar,
      'mia',
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(844, 390),
  ]) {
    testWidgets('Avatar and age fit $size with larger text', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: PlayerSetupScreen(onSaved: () {}),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('explorer-continue')).hitTestable(),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const PageStorageKey('age-carousel')).hitTestable(),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    });
  }
}
