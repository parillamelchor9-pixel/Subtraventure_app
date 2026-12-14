import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/map_adventure_button.dart';
import 'package:subraventure_app/map_screen.dart';
import 'package:subraventure_app/games/game_catalog.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/games/shared/lesson_screen.dart';

import 'support/practice_zone_i_preferences.dart';

void main() {
  setUp(GameProgress.results.clear);
  tearDown(GameProgress.results.clear);

  testWidgets(
    'Reopening restores the latest unlocked session from saved progress',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final preferences = MemoryPracticePreferences();
      await GameProgress.initialize(preferences: preferences);
      for (var completed = 1; completed <= lessons.length; completed++) {
        GameProgress.recordCompletion(
          lessons[completed - 1].id,
          const GameResult(5, 5, []),
        );
        await GameProgress.flush();
        // Simulate process memory being lost before the next app launch.
        GameProgress.results.clear();
        await GameProgress.initialize(preferences: preferences);
        await tester.pumpWidget(const MaterialApp(home: MapScreen()));
        await tester.pump();
        final target = completed.clamp(0, lessons.length - 1);
        final scroll = tester
            .widget<SingleChildScrollView>(
              find.byKey(const ValueKey('adventure-map')),
            )
            .controller!;
        final expected =
            (mapStops[target].center.dx * 844 / mapWorld.height - 390 / 2)
                .clamp(0.0, scroll.position.maxScrollExtent);
        expect(scroll.offset, closeTo(expected, .1));
        expect(
          find.byKey(const ValueKey('map-adventure-session')),
          findsNothing,
        );
        expect(find.textContaining('Session '), findsNothing);
        expect(
          tester
              .widget<MapAdventureButton>(find.byType(MapAdventureButton))
              .sessionNumber,
          target + 1,
        );
        scroll.jumpTo(0);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    },
  );

  testWidgets('Start opens first lesson and repeated activation opens once', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MapScreen()));
    final button = tester.widget<MapAdventureButton>(
      find.byType(MapAdventureButton),
    );
    expect(button.continueAdventure, isFalse);
    expect(button.sessionNumber, 1);
    button.onPressed();
    button.onPressed();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LessonScreen), findsOneWidget);
    expect(
      tester.widget<LessonScreen>(find.byType(LessonScreen)).lesson,
      lessons.first,
    );
    Navigator.of(tester.element(find.byType(LessonScreen))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(MapAdventureButton), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Completion advances Continue to first unfinished lesson', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MapScreen()));
    for (var i = 0; i < lessons.length; i++) {
      GameProgress.recordCompletion(lessons[i].id, const GameResult(5, 5, []));
      await tester.pump();
      final button = tester.widget<MapAdventureButton>(
        find.byType(MapAdventureButton),
      );
      expect(button.continueAdventure, isTrue);
      expect(button.sessionNumber, (i + 2).clamp(1, lessons.length));
      expect(button.complete, i == lessons.length - 1);
    }
    await tester.tap(find.byKey(const ValueKey('map-adventure-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      tester.widget<LessonScreen>(find.byType(LessonScreen)).lesson,
      lessons.last,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Existing completion opens next session; review cannot skip progress',
    (tester) async {
      GameProgress.results[lessons[1].id] = const GameResult(5, 5, []);
      await tester.pumpWidget(
        const MaterialApp(home: MapScreen(unlockAllSessions: true)),
      );
      expect(
        tester
            .widget<MapAdventureButton>(find.byType(MapAdventureButton))
            .continueAdventure,
        isFalse,
      );
      GameProgress.recordCompletion(
        lessons.first.id,
        const GameResult(5, 5, []),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('map-adventure-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        tester.widget<LessonScreen>(find.byType(LessonScreen)).lesson,
        lessons[2],
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(844, 390),
  ]) {
    testWidgets('Footer stays centered, visible and tappable on $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: MapScreen()));
      final finder = find.byKey(const ValueKey('map-adventure-button'));
      final rect = tester.getRect(finder);
      expect(rect.center.dx, closeTo(size.width / 2, .1));
      expect(rect.width, lessThanOrEqualTo(300));
      expect(rect.width, lessThanOrEqualTo(size.width * .72));
      expect(rect.bottom, lessThan(size.height));
      expect(rect.height, greaterThanOrEqualTo(48));
      expect(finder.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
