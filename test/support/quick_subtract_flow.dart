import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/quick_subtract/quick_subtract_lesson.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/games/shared/question_result_panel.dart';

Future<void> runQuickSubtract(WidgetTester tester) async {
  Future<void> press(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(finder);
    await tester.pump(const Duration(milliseconds: 100));
  }

  final next = find.byKey(const ValueKey('lesson-next'));
  for (var i = 0; i < 4; i++) {
    await press(next);
  }
  await press(find.byKey(const ValueKey('method-0-true')));
  expect(find.textContaining('4 ones are enough'), findsOneWidget);
  await press(find.byKey(const ValueKey('method-0-false')));
  await press(find.byKey(const ValueKey('method-1-true')));
  await press(next);
  for (final questions in [
    quickSubtractLesson.scoredSimulate,
    quickSubtractLesson.scoredPlay,
  ]) {
    final play = identical(questions.first, quickSubtractLesson.play.first);
    for (var i = 0; i < questions.length; i++) {
      final q = questions[i];
      if (play) {
        final regroup = q.start! % 10 < q.takeAway! % 10;
        await press(find.byKey(ValueKey('quick-strategy-$regroup')));
      }
      if (i == 0) {
        await press(
          find.byKey(
            ValueKey('answer:${q.options.firstWhere((a) => a != q.answer)}'),
          ),
        );
        expect(find.byType(QuestionResultPanel), findsNothing);
      }
      await press(find.byKey(ValueKey('answer:${q.answer}')));
      expect(find.byType(QuestionResultPanel), findsOneWidget);
      await press(find.byKey(const ValueKey('question-result-next')));
    }
  }
  expect(find.byKey(const ValueKey('completion-score')), findsOneWidget);
  final result = GameProgress.results['quick_subtract']!;
  expect(result.totalStars, 28);
  expect(result.simulateStars, 14);
  expect(result.playStars, 14);
  expect(result.firstTryCorrect, 4);
  expect(result.attempts.length, 12);
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox.shrink());
}
