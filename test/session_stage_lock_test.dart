import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_controller.dart';
import 'package:subraventure_app/games/practice_zone_ii/practice_zone_ii_controller.dart';

import 'support/practice_zone_i_preferences.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/game_catalog.dart';
import 'package:subraventure_app/games/shared/lesson_screen.dart';
import 'package:subraventure_app/games/shared/session_layout.dart';

void main() {
  test('Stage access preserves reached activities while reviewing', () {
    final access = StageAccess();
    expect(access.allows(2, 0), isFalse);
    expect(access.allows(1, 0), isFalse);
    expect(access.allows(1, 1), isTrue);
    expect(access.allows(2, 0), isFalse);
    expect(access.allows(2, 2), isTrue);
    expect(access.allows(2, 0), isTrue);
    expect(access.allows(3, 0), isFalse);
  });
  for (final zone in [1, 2]) {
    test(
      'Practice $zone guards controller entry and preserves unlocked review tabs after reload',
      () async {
        final prefs = MemoryPracticePreferences();
        dynamic create() => zone == 1
            ? PracticeZoneIController(preferences: prefs)
            : PracticeZoneIIController(preferences: prefs);
        final dynamic c = create();
        await c.initialize(freshStart: true);
        final learn = zone == 1 ? PracticeStage.learn : PracticeIIStage.learn;
        final simulate = zone == 1
            ? PracticeStage.simulate
            : PracticeIIStage.simulate;
        final play = zone == 1 ? PracticeStage.play : PracticeIIStage.play;
        c.selectStage(play);
        expect(c.stage, learn);
        c.selectStage(simulate);
        expect(c.stage, learn);
        // Represents an attempt which has legitimately finished Learn and Explore.
        c.stageAccess.observe(2);
        c.selectStage(simulate);
        expect(c.stage, simulate);
        c.selectStage(learn);
        await c.flush();
        c.dispose();
        final dynamic restored = create();
        await restored.initialize();
        expect(restored.unlocked(simulate), isTrue);
        expect(restored.unlocked(play), isFalse);
        restored.selectStage(simulate);
        expect(restored.stage, simulate);
        await restored.flush();
        restored.dispose();
        final dynamic retake = create();
        await retake.initialize(freshStart: true);
        expect(retake.unlocked(simulate), isFalse);
        await retake.flush();
        retake.dispose();
      },
    );
  }
  for (final lesson in lessons) {
    testWidgets('${lesson.title} cannot skip Learn or Explore using tabs', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(home: LessonScreen(lesson: lesson, retake: true)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      List<SessionStageButton> tabs() => tester
          .widgetList<SessionStageButton>(find.byType(SessionStageButton))
          .toList();
      expect(tabs(), hasLength(4));
      expect(tabs()[0].onPressed, isNotNull);
      for (final tab in tabs().skip(1)) {
        expect(tab.onPressed, isNull);
      }
      await tester.tap(find.byType(SessionStageButton).at(2));
      await tester.pump();
      expect(tabs()[0].selected, isTrue);
      for (var i = 0; i < lesson.learn.length; i++) {
        await tester.tap(find.byTooltip('Next'));
        await tester.pump();
      }
      expect(tabs()[1].selected, isTrue);
      expect(tabs()[2].onPressed, isNull);
      expect(tabs()[3].onPressed, isNull);
      await tester.tap(find.byType(SessionStageButton).at(3));
      await tester.pump();
      expect(tabs()[1].selected, isTrue);
      await tester.tap(find.byType(SessionStageButton).at(0));
      await tester.pump();
      expect(tabs()[0].selected, isTrue);
      expect(tabs()[1].onPressed, isNotNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
