import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/practice_zone_ii/practice_zone_ii_lesson.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';

/// Exercise the dedicated session UI, including its shared images and panels.
Future<void> runPracticeZoneII(WidgetTester tester) async {
  Future<void> press(String key) async {
    final target = find.byKey(ValueKey(key));
    await tester.ensureVisible(target);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(target);
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull, reason: 'After tapping $key');
  }

  await tester.pump(const Duration(milliseconds: 400));
  for (var page = 0; page < 4; page++) {
    await press('lesson-next');
  }
  await press('practice2-card-0');
  await press('practice2-check-choice');
  await press('practice2-show-correction');
  await press('lesson-next');
  for (final questions in [
    practiceZoneIILesson.simulate,
    practiceZoneIILesson.play,
  ]) {
    final play = identical(questions, practiceZoneIILesson.play);
    for (var question = 0; question < questions.length; question++) {
      final answer = questions[question].answer;
      if (play || question == 4) {
        for (final digit in answer.padLeft(2, '0').split('')) {
          await press('practice-digit-$digit');
        }
        await press('practice2-submit');
      } else {
        await press('answer:$answer');
      }
      await press(
        question < questionsPerAssessment
            ? 'question-result-next'
            : 'practice2-extra-next',
      );
    }
  }
  expect(find.byKey(const ValueKey('completion-score')), findsOneWidget);
  expect(GameProgress.results['practice_zone_ii']!.totalStars, 30);
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox());
}
