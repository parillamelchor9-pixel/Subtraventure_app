import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_lesson.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/games/shared/question_result_panel.dart';

Future<void> runPracticeZoneI(WidgetTester tester) async {
  Future<void> press(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(finder);
    await tester.pump(const Duration(milliseconds: 120));
  }

  final next = find.byKey(const ValueKey('lesson-next'));
  await tester.pump(const Duration(milliseconds: 400));
  await press(next);
  await press(next);
  for (var card = 0; card < 3; card++) {
    await press(find.byKey(ValueKey('practice-card-$card')));
    await press(find.byKey(const ValueKey('practice-start')));
    if (card == 2) {
      await press(find.byKey(const ValueKey('practice-ten-3')));
    }
    final ones = [4, 2, 9][card];
    for (var i = 0; i < ones; i++) {
      final cube = find.byKey(ValueKey('practice-one-$i'));
      if (card == 0 && i == 0) {
        final target = find.byKey(const ValueKey('practice-drop-zone'));
        await tester.ensureVisible(cube);
        await tester.pump();
        await tester.drag(
          cube,
          tester.getCenter(target) - tester.getCenter(cube),
        );
        await tester.pump(const Duration(milliseconds: 100));
      } else {
        await press(cube);
      }
    }
    for (var i = 0; i < [0, 3, 1][card]; i++) {
      await press(find.byKey(ValueKey('practice-ten-$i')));
    }
    await press(find.byKey(const ValueKey('practice-check')));
    await press(next);
  }
  await press(next);
  for (final questions in [
    practiceZoneILesson.simulate,
    practiceZoneILesson.play,
  ]) {
    final play = identical(questions, practiceZoneILesson.play);
    Future<void> enter(String number) async {
      for (var place = 0; place < 2; place++) {
        await press(find.byKey(ValueKey('practice-place-$place')));
        await press(find.byKey(ValueKey('practice-digit-${number[place]}')));
      }
      await press(find.byKey(const ValueKey('practice-submit')));
    }

    for (var i = 0; i < 6; i++) {
      final q = questions[i];
      if (i == 0) {
        if (play) {
          await enter('00');
        } else {
          await press(
            find.byKey(
              ValueKey('answer:${q.options.firstWhere((a) => a != q.answer)}'),
            ),
          );
        }
        expect(find.byType(QuestionResultPanel), findsNothing);
      }
      if (play) {
        await enter(q.answer);
      } else {
        await press(find.byKey(ValueKey('answer:${q.answer}')));
      }
      if (i < 5) {
        expect(find.byType(QuestionResultPanel), findsOneWidget);
        await press(find.byKey(const ValueKey('question-result-next')));
      } else {
        expect(find.byType(QuestionResultPanel), findsNothing);
        await press(find.byKey(const ValueKey('practice-extra-next')));
      }
    }
  }
  expect(find.byKey(const ValueKey('completion-score')), findsOneWidget);
  final result = GameProgress.results['practice_zone_i']!;
  expect(result.totalStars, 28);
  expect(result.firstTryCorrect, 4);
  expect(result.attempts.length, 14);
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox.shrink());
}
