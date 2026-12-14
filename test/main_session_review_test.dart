import 'package:subraventure_app/player_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/main.dart';
import 'package:subraventure_app/map_screen.dart';
import 'package:subraventure_app/games/game_catalog.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';

void main() {
  setUp(
    () => PlayerProfiles.current.value = const PlayerProfile(
      avatar: 'liam',
      age: 7,
    ),
  );
  tearDown(() => PlayerProfiles.current.value = null);
  testWidgets(
    'Home review toggle unlocks and restores locks without changing progress',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      GameProgress.results.clear();
      addTearDown(GameProgress.results.clear);
      GameProgress.results[lessons.first.id] = const GameResult(5, 5, []);
      await tester.pumpWidget(const MyApp());
      final toggle = find.byKey(const ValueKey('toggle-session-review'));
      await tester.tap(toggle);
      await tester.pump();
      expect(find.byTooltip('Restore session locks'), findsOneWidget);
      await tester.tap(find.byTooltip('Start'));
      await tester.pump();
      expect(
        tester.widget<MapScreen>(find.byType(MapScreen)).unlockAllSessions,
        isTrue,
      );
      for (var i = 1; i <= lessons.length; i++) {
        expect(find.byKey(ValueKey('session-lock-$i')), findsNothing);
      }
      final reviewScroll = tester
          .widget<SingleChildScrollView>(
            find.byKey(const ValueKey('adventure-map')),
          )
          .controller!;
      expect(reviewScroll.offset, reviewScroll.position.maxScrollExtent);
      expect(
        find.byKey(const ValueKey('map-session-8')).hitTestable(),
        findsOneWidget,
      );
      Navigator.of(tester.element(find.byType(MapScreen))).pop();
      await tester.pump();
      await tester.tap(toggle);
      await tester.pump();
      expect(
        find.byTooltip('Unlock all sessions for UI review'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Start'));
      await tester.pump();
      expect(
        tester.widget<MapScreen>(find.byType(MapScreen)).unlockAllSessions,
        isFalse,
      );
      expect(find.byKey(const ValueKey('session-lock-2')), findsNothing);
      for (var i = 3; i <= lessons.length; i++) {
        expect(find.byKey(ValueKey('session-lock-$i')), findsOneWidget);
      }
      final normalScroll = tester
          .widget<SingleChildScrollView>(
            find.byKey(const ValueKey('adventure-map')),
          )
          .controller!;
      final expectedOffset =
          (mapStops[1].center.dx * 844 / mapWorld.height - 390 / 2).clamp(
            0.0,
            normalScroll.position.maxScrollExtent,
          );
      expect(normalScroll.offset, closeTo(expectedOffset, .1));
      expect(GameProgress.results.keys, [lessons.first.id]);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      // Review mode is temporary and a fresh home screen starts with normal locks.
      await tester.pumpWidget(const MyApp());
      expect(
        find.byTooltip('Unlock all sessions for UI review'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final size in [const Size(320, 568), const Size(844, 390)]) {
    testWidgets('Discreet review icon remains separate from menu at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MyApp());
      final toggle = find.byKey(const ValueKey('toggle-session-review'));
      final rect = tester.getRect(toggle);
      expect(toggle.hitTestable(), findsOneWidget);
      expect(rect.width, greaterThanOrEqualTo(48));
      expect(rect.height, greaterThanOrEqualTo(48));
      expect(rect.bottom, lessThanOrEqualTo(size.height));
      for (final label in ['Start', 'Settings', 'Exit']) {
        expect(rect.overlaps(tester.getRect(find.byTooltip(label))), isFalse);
      }
      await tester.tap(find.byTooltip('Settings'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(toggle, findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
