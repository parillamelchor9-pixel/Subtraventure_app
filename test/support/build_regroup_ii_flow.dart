import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/games/shared/lesson_definition.dart';
import 'package:subraventure_app/games/shared/question_result_panel.dart';
import 'package:subraventure_app/games/regrouping/regrouping_widgets.dart';

Future<void> runBuildRegroupII(
  WidgetTester tester,
  LessonDefinition lesson,
) async {
  Future<void> press(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(finder);
    await tester.pump(const Duration(milliseconds: 600));
  }

  for (var i = 0; i < lesson.learn.length; i++) {
    await press(find.byTooltip('Next'));
  }
  expect(find.textContaining('43 = 4 tens + 3 ones'), findsOneWidget);
  for (var i = 0; i < 3; i++) {
    await press(find.byTooltip('Next'));
  }
  await press(find.byKey(const ValueKey('ten:2')));
  expect(find.textContaining('43 = 3 tens + 13 ones'), findsOneWidget);
  for (var i = 0; i < 8; i++) {
    await press(find.byKey(ValueKey('one:$i')));
  }
  expect(find.textContaining('35 = 3 tens + 5 ones'), findsOneWidget);
  await press(find.byKey(const ValueKey('ten:3')));
  expect(find.textContaining('25 = 2 tens + 5 ones'), findsOneWidget);
  await press(find.byKey(const ValueKey('count-remaining')));
  final next = find.byKey(const ValueKey('lesson-next'));
  expect(tester.widget<SceneButton>(next).onPressed, isNotNull);
  await press(next);
  for (final questions in [lesson.simulate, lesson.play]) {
    for (var i = 0; i < questions.length; i++) {
      final q = questions[i];
      if (i == 0) {
        final wrong = q.options.firstWhere((value) => value != q.answer);
        await press(find.byKey(ValueKey('answer:$wrong')));
        expect(find.byType(QuestionResultPanel), findsNothing);
      }
      await press(find.byKey(ValueKey('answer:${q.answer}')));
      expect(
        starsForMistakes(
          tester
              .widget<QuestionResultPanel>(find.byType(QuestionResultPanel))
              .mistakes,
        ),
        i == 0 ? 2 : 3,
      );
      await press(find.byKey(const ValueKey('question-result-next')));
    }
  }
  expect(find.byKey(const ValueKey('completion-score')), findsOneWidget);
  final result = GameProgress.results[lesson.id]!;
  expect(result.firstTryCorrect, 4);
  expect(result.simulateStars, 14);
  expect(result.playStars, 14);
  expect(result.totalStars, 28);
  expect(result.attempts, hasLength(12));
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox());
}
