import 'support/place_value_drag.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/game_catalog.dart';
import 'package:subraventure_app/games/shared/explore_activity.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/games/shared/lesson_definition.dart';
import 'package:subraventure_app/games/shared/lesson_screen.dart';
import 'package:subraventure_app/games/regrouping/regrouping_widgets.dart';
import 'package:subraventure_app/games/shared/question_result_panel.dart';

import 'support/build_regroup_ii_flow.dart';
import 'support/quick_subtract_flow.dart';
import 'support/practice_zone_i_flow.dart';
import 'support/practice_zone_ii_flow.dart';

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> runRegrouping(WidgetTester tester, LessonDefinition lesson) async {
  for (var i = 0; i < lesson.learn.length; i++) {
    await tap(tester, find.byTooltip('Next'));
  }
  final next = find.byKey(const ValueKey('lesson-next'));
  expect(tester.widget<SceneButton>(next).onPressed, isNull);
  // Ones cannot be removed until a ten has been exchanged.
  await tap(tester, find.byKey(const ValueKey('one:0')));
  expect(find.textContaining('42 = 4 tens + 2 ones'), findsOneWidget);
  await tap(tester, find.byKey(const ValueKey('ten:0')));
  await tester.pump(const Duration(milliseconds: 600));
  expect(find.textContaining('42 = 3 tens + 12 ones'), findsOneWidget);
  for (var i = 0; i < 7; i++) {
    await tap(tester, find.byKey(ValueKey('one:$i')));
  }
  expect(tester.widget<SceneButton>(next).onPressed, isNull);
  await tap(tester, find.byKey(const ValueKey('count-remaining')));
  await tap(tester, next);
  for (final questions in [lesson.simulate, lesson.play]) {
    for (var i = 0; i < questions.length; i++) {
      final question = questions[i];
      expect(tester.widget<SceneButton>(next).onPressed, isNull);
      if (i == 0) {
        final wrong = question.options.firstWhere(
          (option) => option != question.answer,
        );
        await tap(tester, find.byKey(ValueKey('answer:$wrong')));
        expect(tester.widget<SceneButton>(next).onPressed, isNull);
        expect(find.byKey(const ValueKey('answer-feedback')), findsOneWidget);
      }
      await tap(tester, find.byKey(ValueKey('answer:${question.answer}')));
      expect(tester.widget<SceneButton>(next).onPressed, isNotNull);
      if (i == 1) {
        await tap(tester, find.byTooltip('Previous'));
        await tap(tester, next);
        expect(tester.widget<SceneButton>(next).onPressed, isNotNull);
      }
      await tap(tester, next);
    }
  }
  expect(find.byKey(const ValueKey('completion-score')), findsOneWidget);
  final result = GameProgress.results['regrouping']!;
  expect(result.firstTryCorrect, 4);
  expect(result.total, 5);
  expect(result.attempts.length, 12);
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox());
}

Future<void> runBuildRegroupI(
  WidgetTester tester,
  LessonDefinition lesson,
) async {
  for (var i = 0; i < lesson.learn.length; i++) {
    await tap(tester, find.byTooltip('Next'));
  }
  final next = find.byKey(const ValueKey('lesson-next'));
  expect(tester.widget<SceneButton>(next).onPressed, isNull);
  expect(find.textContaining('61 = 6 tens + 1 one'), findsOneWidget);
  expect(find.text('Add ten'), findsNothing);
  await tap(tester, find.byKey(const ValueKey('ten:5')));
  await tester.pump(const Duration(milliseconds: 600));
  expect(find.textContaining('61 = 5 tens + 11 ones'), findsOneWidget);
  for (var i = 0; i < 8; i++) {
    await tap(tester, find.byKey(ValueKey('one:$i')));
  }
  expect(find.textContaining('53 = 5 tens + 3 ones'), findsOneWidget);
  expect(tester.widget<SceneButton>(next).onPressed, isNull);
  await tap(tester, find.byKey(const ValueKey('count-remaining')));
  await tap(tester, next);
  for (final questions in [lesson.simulate, lesson.play]) {
    for (var i = 0; i < questions.length; i++) {
      final question = questions[i];
      if (i == 0) {
        final wrong = question.options.firstWhere(
          (answer) => answer != question.answer,
        );
        await tap(tester, find.byKey(ValueKey('answer:$wrong')));
        expect(find.byType(QuestionResultPanel), findsNothing);
        expect(find.byKey(const ValueKey('answer-feedback')), findsOneWidget);
      }
      await tap(tester, find.byKey(ValueKey('answer:${question.answer}')));
      final popup = tester.widget<QuestionResultPanel>(
        find.byType(QuestionResultPanel),
      );
      expect(starsForMistakes(popup.mistakes), i == 0 ? 2 : 3);
      await tap(tester, find.byKey(const ValueKey('question-result-next')));
    }
  }
  expect(find.byKey(const ValueKey('completion-score')), findsOneWidget);
  expect(find.byType(QuestionResultPanel), findsNothing);
  final result = GameProgress.results[lesson.id]!;
  expect(result.firstTryCorrect, 4);
  expect(result.total, 5);
  expect(result.attempts.length, 12);
  expect(
    result.attempts
        .where((attempt) => attempt.stage == 'play' && attempt.correct)
        .map((attempt) => attempt.earnedStars),
    [2, 3, 3, 3, 3],
  );
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox());
}

Future<void> subtractBlocks(
  WidgetTester tester,
  int start,
  int takeAway,
) async {
  if (start % 10 < takeAway % 10) {
    await tap(tester, find.byKey(const ValueKey('ten:0')));
  }
  for (var i = 0; i < takeAway % 10; i++) {
    await tap(tester, find.byKey(const ValueKey('one:0')));
  }
  for (var i = 0; i < takeAway ~/ 10; i++) {
    await tap(tester, find.byKey(const ValueKey('ten:0')));
  }
  await tap(tester, find.text('Check what remains'));
}

Future<void> explore(WidgetTester tester, LessonDefinition lesson) async {
  switch (lesson.exploration) {
    case ExplorationKind.placeValue:
      for (final target in [63, 25, 81]) {
        for (var i = 0; i < target ~/ 10; i++) {
          await tap(tester, find.text('Add ten'));
        }
        for (var i = 0; i < target % 10; i++) {
          await tap(tester, find.text('Add one'));
        }
        await tap(tester, find.text('Check my blocks'));
      }
    case ExplorationKind.subtraction:
      await subtractBlocks(tester, lesson.start, lesson.takeAway);
    case ExplorationKind.strategy:
      await tap(tester, find.text('No regrouping'));
      await tap(tester, find.text('Regroup'));
    case ExplorationKind.practice:
      for (var i = 0; i < 3; i++) {
        await tap(
          tester,
          find.text(
            ['Easy: 57 − 4', 'Medium: 68 − 32', 'Challenge: 42 − 19'][i],
          ),
        );
        await subtractBlocks(tester, [57, 68, 42][i], [4, 32, 19][i]);
      }
    case ExplorationKind.errorCheck:
      await tap(tester, find.text('42 − 17 = 35'));
    case ExplorationKind.story:
      await tap(tester, find.text('Subtraction'));
      await tap(tester, find.text('33 pencils'));
  }
}

Future<void> runPlaceValue(WidgetTester tester, LessonDefinition lesson) async {
  for (var i = 0; i < lesson.learn.length; i++) {
    await tap(tester, find.byTooltip('Next'));
  }
  for (final target in [63, 25, 81]) {
    for (var i = 0; i < target ~/ 10; i++) {
      await dragPlaceValueBlock(tester, ten: true);
    }
    for (var i = 0; i < target % 10; i++) {
      await dragPlaceValueBlock(tester, ten: false);
    }
    await tap(tester, find.byTooltip('Check'));
    await tap(tester, find.byTooltip('Next'));
  }
  for (var i = 0; i < lesson.simulate.length; i++) {
    final question = lesson.simulate[i];
    if (i == 0) {
      final wrong = question.options.firstWhere(
        (value) => value != question.answer,
      );
      await tap(tester, find.byKey(ValueKey('answer:$wrong')));
      await tap(tester, find.byTooltip('Check'));
    }
    await tap(tester, find.byKey(ValueKey('answer:${question.answer}')));
    await tap(tester, find.byTooltip('Check'));
    expect(
      tester
          .widget<QuestionResultPanel>(find.byType(QuestionResultPanel))
          .mistakes,
      i == 0 ? 1 : 0,
    );
    await tap(tester, find.byKey(const ValueKey('question-result-next')));
  }
  const targets = [34, 58, 74, 69, 82];
  for (var q = 0; q < targets.length; q++) {
    if (q == 0) await tap(tester, find.byTooltip('Check'));
    if ([1, 2, 3].contains(q)) {
      final answer = {1: '5 tens', 2: '74', 3: '60'}[q]!;
      await tap(tester, find.byKey(ValueKey('answer:$answer')));
    } else {
      for (var i = 0; i < targets[q] ~/ 10; i++) {
        await dragPlaceValueBlock(tester, ten: true);
      }
      for (var i = 0; i < targets[q] % 10; i++) {
        await dragPlaceValueBlock(tester, ten: false);
      }
    }
    await tap(tester, find.byTooltip('Check'));
    expect(
      tester
          .widget<QuestionResultPanel>(find.byType(QuestionResultPanel))
          .mistakes,
      q == 0 ? 1 : 0,
    );
    await tap(tester, find.byKey(const ValueKey('question-result-next')));
  }
  expect(find.text('MISSION COMPLETE!'), findsOneWidget);
  final result = GameProgress.results[lesson.id]!;
  expect(result.firstTryCorrect, 4);
  expect(result.total, 5);
  expect(result.attempts.length, 12);
  expect(result.simulateStars, 14);
  expect(result.playStars, 14);
  expect(result.totalStars, 28);
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox.shrink());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    GameProgress.results.clear();
  });

  test(
    'Eight named lessons have valid options and subtraction answer keys',
    () {
      expect(lessons.length, 8);
      expect(lessons.map((l) => l.id).toSet().length, 8);
      expect(lessonsForSession('Build & Regroup').length, 2);
      expect(lessonsForSession('Practice Zone').length, 2);
      for (final lesson in lessons) {
        expect(lesson.learn, isNotEmpty);
        for (final q in [...lesson.simulate, ...lesson.play]) {
          expect(q.options.where((option) => option == q.answer).length, 1);
          expect(q.options.toSet().length, q.options.length);
          final equation = RegExp(r'^(?:What is )?(\d+) − (\d+)\??$')
              .firstMatch(q.prompt);
          if (equation != null) {
            expect(
              int.parse(q.answer),
              int.parse(equation[1]!) - int.parse(equation[2]!),
            );
          }
          if (q.unit != null) {
            expect(
              int.parse(q.answer.split(' ').first),
              q.start! - q.takeAway!,
            );
          }
        }
      }
      final quick = lessons.firstWhere((l) => l.id == 'quick_subtract');
      expect(quick.simulate.first.answer, 'No; answer 42');
    },
  );

  for (final lesson in lessons.where((lesson) => lesson.id != 'place_value')) {
    testWidgets(
      '${lesson.title}: Learn → Explore → Simulate → Play → results',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(home: LessonScreen(lesson: lesson)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        if (lesson.id == 'place_value') {
          await runPlaceValue(tester, lesson);
          return;
        }
        if (lesson.id == 'regrouping') {
          await runRegrouping(tester, lesson);
          return;
        }
        if (lesson.id == 'build_and_regroup_i') {
          await runBuildRegroupI(tester, lesson);
          return;
        }
        if (lesson.id == 'build_and_regroup_ii') {
          await runBuildRegroupII(tester, lesson);
          return;
        }
        if (lesson.id == 'quick_subtract') {
          await runQuickSubtract(tester);
          return;
        }
        if (lesson.id == 'practice_zone_i') {
          await runPracticeZoneI(tester);
          return;
        }
        if (lesson.id == 'practice_zone_ii') {
          await runPracticeZoneII(tester);
          return;
        }
        if (lesson.id == 'story_solver') {
          for (var i = 0; i < lesson.learn.length; i++) {
            await tap(tester, find.byKey(const ValueKey('story-Next')));
          }
          await tap(tester, find.byKey(const ValueKey('story-answer:33')));
          await tap(tester, find.byKey(const ValueKey('story-Check')));
          await tap(tester, find.byKey(const ValueKey('story-Next')));
          expect(
            find.byKey(const ValueKey('story-frame-image')),
            findsOneWidget,
          );
          await tap(
            tester,
            find.byKey(const ValueKey('story-answer:26 books')),
          );
          await tap(tester, find.byKey(const ValueKey('story-Check')));
          expect(find.byType(QuestionResultPanel), findsOneWidget);
          await tap(tester, find.byKey(const ValueKey('question-result-next')));
          expect(find.textContaining('Ben spends 8 pesos.'), findsOneWidget);
          expect(GameProgress.results.containsKey(lesson.id), isFalse);
          await tester.pumpWidget(const SizedBox());
          return;
        }
        final next = find.byKey(const ValueKey('lesson-next'));
        for (var i = 0; i < lesson.learn.length; i++) {
          await tap(tester, next);
        }
        expect(find.byType(ExploreActivity), findsOneWidget);
        expect(tester.widget<FilledButton>(next).onPressed, isNull);
        await explore(tester, lesson);
        expect(tester.widget<FilledButton>(next).onPressed, isNotNull);
        await tap(tester, next);
        for (final questions in [lesson.scoredSimulate, lesson.scoredPlay]) {
          for (var i = 0; i < questions.length; i++) {
            final q = questions[i];
            if (i == 0) {
              final wrong = q.options.firstWhere(
                (option) => option != q.answer,
              );
              await tap(tester, find.byKey(ValueKey('answer:$wrong')));
              expect(tester.widget<FilledButton>(next).onPressed, isNull);
              expect(
                find.byKey(const ValueKey('answer-feedback')),
                findsOneWidget,
              );
            }
            await tap(tester, find.byKey(ValueKey('answer:${q.answer}')));
            await tap(tester, next);
          }
        }
        expect(find.byKey(const ValueKey('completion-score')), findsOneWidget);
        final result = GameProgress.results[lesson.id]!;
        expect(result.firstTryCorrect, 4);
        expect(result.total, 5);
        expect(result.simulateStars, 14);
        expect(result.playStars, 14);
        expect(result.totalStars, 28);
        expect(result.attempts.length, 12);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
