import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/map_screen.dart';
import 'package:subraventure_app/games/game_catalog.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/games/shared/lesson_screen.dart';

void main() {
  testWidgets('UI review unlocks every session without awarding progress', (
    tester,
  ) async {
    GameProgress.results.clear();
    await tester.pumpWidget(
      const MaterialApp(home: MapScreen(unlockAllSessions: true)),
    );
    await tester.pump(const Duration(milliseconds: 800));
    for (var i = 1; i <= lessons.length; i++) {
      expect(find.byKey(ValueKey('session-lock-$i')), findsNothing);
    }
    expect(GameProgress.results, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Default map unlocks one session at a time after completion', (
    tester,
  ) async {
    GameProgress.results.clear();
    addTearDown(GameProgress.results.clear);
    await tester.pumpWidget(const MaterialApp(home: MapScreen()));
    for (var completed = 0; completed <= lessons.length; completed++) {
      final unlocked = (completed + 1).clamp(1, lessons.length);
      for (var session = 1; session <= lessons.length; session++) {
        final node = tester.widget<GestureDetector>(
          find.byKey(ValueKey('map-session-$session')),
        );
        expect(node.onTap, session <= unlocked ? isNotNull : isNull);
        expect(
          find.byKey(ValueKey('session-lock-$session')),
          session <= unlocked ? findsNothing : findsOneWidget,
        );
      }
      if (completed < lessons.length) {
        GameProgress.recordCompletion(
          lessons[completed].id,
          const GameResult(5, 5, []),
        );
        await tester.pump();
      }
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('Eight map stops match the guide and existing lesson flows', () {
    expect(mapWorld, const Size(3072, 1536));
    expect(mapStops.length, 8);
    expect(
      mapStops.map((stop) => stop.name).toList(),
      lessons.map((lesson) => lesson.title).toList(),
    );
    expect(mapStops[2].asset, 'build&regrouping1_element.png');
    expect(mapStops[3].asset, 'build&regrouping2_element.png');
    for (var i = 1; i < 8; i++) {
      expect(mapStops[i].center.dx, greaterThan(mapStops[i - 1].center.dx));
    }
  });

  for (final size in [
    const Size(360, 640),
    const Size(390, 844),
    const Size(844, 390),
  ]) {
    testWidgets('All eight map sessions are reachable sideways on $size', (
      tester,
    ) async {
      GameProgress.results.clear();
      addTearDown(GameProgress.results.clear);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(home: MapScreen(unlockAllSessions: false)),
      );
      await tester.pump(const Duration(milliseconds: 800));
      final map = find.byKey(const ValueKey('adventure-map'));
      final controller = tester.widget<SingleChildScrollView>(map).controller!;
      expect(controller.offset, 0);
      expect(
        find.byKey(const ValueKey('map-session-1')).hitTestable(),
        findsOneWidget,
      );
      for (var i = 0; i < 8; i++) {
        final stop = find.byKey(ValueKey('map-session-${i + 1}'));
        await tester.ensureVisible(stop);
        await tester.pump(const Duration(milliseconds: 100));
        expect(stop, findsOneWidget);
        if (i == 0) {
          await tester.tap(stop);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.byType(LessonScreen), findsOneWidget);
          expect(find.byType(BottomSheet), findsNothing);
          await tester.tap(find.byTooltip('Back to map'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
        } else {
          expect(find.byKey(ValueKey('session-lock-${i + 1}')), findsOneWidget);
        }
      }
      expect(
        controller.offset,
        controller.position.maxScrollExtent > 0 ? greaterThan(0) : equals(0),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('Map swiping works without overlay navigation controls', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MapScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byKey(const ValueKey('next-map-session')), findsNothing);
    expect(find.byKey(const ValueKey('previous-map-session')), findsNothing);
    expect(find.text('Swipe left or right'), findsNothing);
    expect(find.byTooltip('Back to home'), findsOneWidget);
    final map = find.byKey(const ValueKey('adventure-map'));
    await tester.drag(map, const Offset(-300, 0));
    await tester.pump(const Duration(milliseconds: 500));
    final controller = tester
        .widget<SingleChildScrollView>(
          find.byKey(const ValueKey('adventure-map')),
        )
        .controller!;
    expect(controller.offset, greaterThan(0));
    expect(tester.takeException(), isNull);
  });
}
