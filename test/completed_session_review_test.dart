import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/game_catalog.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/games/shared/lesson_screen.dart';
import 'package:subraventure_app/games/shared/session_layout.dart';
import 'package:subraventure_app/games/shared/session_completion_screen.dart';

import 'support/practice_zone_i_preferences.dart';

GameResult perfectResult() => GameResult(5, 5, [
  for (final phase in ['simulate', 'play'])
    for (var i = 0; i < 5; i++) AnswerAttempt(phase, i, 'correct', true),
]);

void main() {
  tearDown(() {
    GameProgress.results.clear();
    GameProgress.activeRetakes.clear();
  });
  testWidgets(
    'All eight sessions open completed review and preserve retake locks after reload',
    (tester) async {
      for (final lesson in lessons) {
        final prefs = MemoryPracticePreferences();
        await GameProgress.initialize(preferences: prefs);
        GameProgress.recordCompletion(lesson.id, perfectResult());
        await GameProgress.flush();
        Future<void> open({bool retake = false}) async {
          await tester.pumpWidget(
            MaterialApp(
              home: LessonScreen(lesson: lesson, retake: retake),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));
        }

        List<SessionStageButton> tabs() => tester
            .widgetList<SessionStageButton>(find.byType(SessionStageButton))
            .toList();

        await open();
        expect(find.byType(SessionCompletionScreen), findsNothing);
        expect(tabs(), hasLength(4));
        for (final tab in tabs()) {
          expect(tab.onPressed, isNotNull);
        }
        expect(find.textContaining(RegExp(r'^[1-4] / 4$')), findsNothing);
        await tester.tap(find.byType(SessionStageButton).at(2));
        await tester.pump();
        expect(tabs()[2].selected, isTrue);
        await tester.pumpWidget(const SizedBox());

        await open(retake: true);
        expect(tabs()[0].selected, isTrue);
        for (final tab in tabs().skip(1)) {
          expect(tab.onPressed, isNull);
        }
        expect(GameProgress.results[lesson.id]!.totalStars, 30);
        await tester.pumpWidget(const SizedBox());
        await GameProgress.flush();
        await GameProgress.initialize(preferences: prefs);
        expect(GameProgress.activeRetakes, contains(lesson.id));
        await open();
        expect(find.byType(SessionCompletionScreen), findsNothing);
        for (final tab in tabs().skip(1)) {
          expect(tab.onPressed, isNull);
        }
        expect(find.textContaining(RegExp(r'^[1-4] / 4$')), findsNothing);
        await tester.pumpWidget(const SizedBox());
        GameProgress.recordCompletion(lesson.id, perfectResult());
        await GameProgress.flush();
        expect(GameProgress.activeRetakes, isNot(contains(lesson.id)));
        await open();
        for (final tab in tabs()) {
          expect(tab.onPressed, isNotNull);
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    },
  );
}
