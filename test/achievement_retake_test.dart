import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/achievement_screen.dart';
import 'package:subraventure_app/games/game_catalog.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/games/shared/lesson_screen.dart';
import 'package:subraventure_app/games/shared/session_completion_screen.dart';
import 'package:subraventure_app/games/build_and_regroup_ii/session4_controller.dart';
import 'package:subraventure_app/games/build_and_regroup_ii/session4_progress.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_controller.dart';
import 'package:subraventure_app/games/practice_zone_ii/practice_zone_ii_controller.dart';
import 'package:subraventure_app/games/story_solver/story_solver_screen.dart';

import 'support/practice_zone_i_preferences.dart';

GameResult runWithMistakes(int errors) {
  final attempts = <AnswerAttempt>[
    for (final stage in ['simulate', 'play'])
      for (var i = 0; i < 5; i++) ...[
        for (var wrong = 0; wrong < errors; wrong++)
          AnswerAttempt(stage, i, 'wrong', false),
        AnswerAttempt(stage, i, 'correct', true),
      ],
  ];
  return GameResult(errors == 0 ? 5 : 0, 5, attempts);
}

void main() {
  setUp(GameProgress.results.clear);
  tearDown(GameProgress.results.clear);

  test(
    'Retakes keep the best stars and persist an improvement to 30/30',
    () async {
      final preferences = MemoryPracticePreferences();
      await GameProgress.initialize(preferences: preferences);
      GameProgress.recordCompletion('place_value', runWithMistakes(1));
      GameProgress.recordCompletion('regrouping', runWithMistakes(1));
      await GameProgress.flush();
      expect(GameProgress.results['place_value']!.totalStars, 20);
      GameProgress.recordCompletion('place_value', runWithMistakes(2));
      await GameProgress.flush();
      expect(GameProgress.results['place_value']!.totalStars, 20);
      expect(GameProgress.results.containsKey('regrouping'), isTrue);
      GameProgress.recordCompletion('place_value', runWithMistakes(0));
      await GameProgress.flush();
      await GameProgress.initialize(preferences: preferences);
      expect(GameProgress.results['place_value']!.totalStars, 30);
      expect(GameProgress.results['regrouping']!.totalStars, 20);
    },
  );

  test(
    'Fresh retake ignores completed drafts without erasing the earned result',
    () async {
      final result = runWithMistakes(1);
      final draft = jsonEncode({
        'version': 1,
        'stage': 'complete',
        'learnCompleted': true,
        'exploreCompleted': true,
        'attempts': result.attempts.map((a) => a.toJson()).toList(),
      });
      final preferences = MemoryPracticePreferences();
      preferences.disk[Session4ProgressStore.key] = draft;
      preferences.disk[PracticeZoneIController.storageKey] = draft;
      preferences.disk[PracticeZoneIIController.storageKey] = draft;
      for (final id in [
        'build_and_regroup_ii',
        'practice_zone_i',
        'practice_zone_ii',
      ]) {
        GameProgress.results[id] = result;
      }
      final s4 = Session4Controller(
        store: Session4ProgressStore(preferences: preferences),
      );
      final s6 = PracticeZoneIController(preferences: preferences);
      final s7 = PracticeZoneIIController(preferences: preferences);
      await s4.initialize(freshStart: true);
      await s6.initialize(freshStart: true);
      await s7.initialize(freshStart: true);
      expect(s4.stage.name, 'learn');
      expect(s4.attempts, isEmpty);
      expect(s6.stage.name, 'learn');
      expect(s6.attempts, isEmpty);
      expect(s7.stage.name, 'learn');
      expect(s7.attempts, isEmpty);
      await s4.store.flush();
      await s6.flush();
      await s7.flush();
      for (final value in GameProgress.results.values) {
        expect(value.totalStars, 20);
      }
      s4.dispose();
      s6.dispose();
      s7.dispose();
    },
  );

  testWidgets(
    'Story Solver retake starts at Learn despite a completed draft and badge',
    (tester) async {
      final preferences = MemoryPracticePreferences();
      final result = runWithMistakes(1);
      GameProgress.results['story_solver'] = result;
      preferences.disk['subtraventure.session8.preview.v1'] = jsonEncode({
        'stage': 4,
        'attempts': result.attempts.map((a) => a.toJson()).toList(),
      });
      await tester.pumpWidget(
        MaterialApp(
          home: StorySolverScreen(preferences: preferences, freshStart: true),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      final dynamic state = tester.state(find.byType(StorySolverScreen));
      expect(state.stage, 0);
      expect(state.responses, isEmpty);
      expect(find.byType(SessionCompletionScreen), findsNothing);
      expect(GameProgress.results['story_solver']!.totalStars, 20);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final lesson in lessons) {
    testWidgets('${lesson.title} shows 20/30 and opens a fresh retake', (
      tester,
    ) async {
      GameProgress.results[lesson.id] = runWithMistakes(1);
      await tester.pumpWidget(const MaterialApp(home: AchievementScreen()));
      final retry = find.byKey(ValueKey('retake-${lesson.id}'));
      await tester.scrollUntilVisible(retry.hitTestable(), 250);
      expect(
        tester
            .widget<Text>(
              find.byKey(ValueKey('achievement-score-${lesson.id}')),
            )
            .data,
        '20 / 30',
      );
      await tester.tap(retry);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        tester.widget<LessonScreen>(find.byType(LessonScreen)).retake,
        isTrue,
      );
      expect(find.byType(SessionCompletionScreen), findsNothing);
      expect(GameProgress.results[lesson.id]!.totalStars, 20);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
