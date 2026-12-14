import 'support/completed_activity_fixture.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/build_and_regroup_i/build_and_regroup_i_lesson.dart';
import 'package:subraventure_app/games/build_and_regroup_i/build_and_regroup_i_screen.dart';
import 'package:subraventure_app/games/regrouping/regrouping_widgets.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/games/shared/lesson_screen.dart';
import 'package:subraventure_app/games/shared/question_result_panel.dart';
import 'package:subraventure_app/games/place_value/place_value_screen.dart';

void separate(WidgetTester tester, Finder first, Finder second) {
  expect(
    tester.getRect(first).overlaps(tester.getRect(second)),
    isFalse,
    reason: '$first overlaps $second',
  );
}

void checkLayout(WidgetTester tester) {
  final background = find.byWidgetPredicate(
    (widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName ==
            '${buildRegroupAssets}background_for_build&regroup.png',
  );
  expect(background, findsOneWidget);
  expect(tester.widget<Image>(background).fit, BoxFit.cover);
  expect(
    tester.getRect(background),
    Offset.zero & (tester.view.physicalSize / tester.view.devicePixelRatio),
  );
  final teacher = find.byKey(const ValueKey('build-regroup-teacher'));
  final instruction = find.byKey(const ValueKey('build-regroup-instruction'));
  final board = find.byKey(const ValueKey('build-regroup-board'));
  if (teacher.evaluate().isNotEmpty) {
    expect(
      tester.getRect(teacher).top,
      lessThan(tester.getRect(instruction).top),
    );
    expect(
      find.ancestor(of: teacher, matching: find.byType(ClipRect)),
      findsNothing,
    );
    final scene = tester.widget<Stack>(
      find.ancestor(of: teacher, matching: find.byType(Stack)).first,
    );
    final teacherLayer = tester.widget<Positioned>(
      find.ancestor(of: teacher, matching: find.byType(Positioned)).first,
    );
    final boardLayer = tester.widget<Positioned>(
      find
          .ancestor(
            of: find.byKey(const ValueKey('session-activity-board')),
            matching: find.byType(Positioned),
          )
          .first,
    );
    expect(
      scene.children.indexOf(teacherLayer),
      lessThan(scene.children.indexOf(boardLayer)),
    );
  }
  separate(tester, instruction, board);
  expect(find.byTooltip('Read aloud'), findsNothing);
  expect(
    find.descendant(of: instruction, matching: find.byType(IconButton)),
    findsNothing,
  );
  final logo = tester.getRect(
    find.byKey(const ValueKey('build-regroup-header')),
  );
  final badge = tester.getRect(
    find.byKey(const ValueKey('build-regroup-score-badge')),
  );
  final score = tester.getRect(
    find.byKey(const ValueKey('build-regroup-score')),
  );
  final media = MediaQuery.of(tester.element(find.byType(LessonScreen)));
  final referenceScale = math.min(
    media.size.width / 941,
    (media.size.height - media.padding.vertical) / 1672,
  );
  final referenceTop =
      media.padding.top +
      (media.size.height - media.padding.vertical - 1672 * referenceScale) / 2;
  expect(logo.top, closeTo(referenceTop + 8 * referenceScale, .1));
  expect(logo.overlaps(badge), isFalse);
  expect(badge.contains(score.topLeft), isTrue);
  expect(badge.contains(score.bottomRight), isTrue);
  separate(
    tester,
    find.byTooltip('Back to map'),
    find.byKey(const ValueKey('build-regroup-header')),
  );
  for (var i = 0; i < 4; i++) {
    final tab = find.byKey(ValueKey('build-regroup-stage-$i'));
    separate(tester, tab, find.byKey(const ValueKey('build-regroup-header')));
    separate(
      tester,
      tab,
      find.byKey(const ValueKey('build-regroup-score-badge')),
    );
    if (i < 3) {
      separate(
        tester,
        tab,
        find.byKey(ValueKey('build-regroup-stage-${i + 1}')),
      );
    }
  }
  final counter = find.byKey(const ValueKey('build-regroup-progress'));
  if (counter.evaluate().isNotEmpty) {
    separate(tester, instruction, counter);
    separate(tester, counter, board);
  }
  separate(tester, find.byTooltip('Previous'), find.byTooltip('Replay'));
  separate(tester, find.byTooltip('Replay'), find.byTooltip('Next'));
  final answers = find.byType(OutlinedButton);
  final question = find.byKey(const ValueKey('build-regroup-question'));
  for (var i = 0; i < answers.evaluate().length; i++) {
    separate(tester, question, answers.at(i));
    for (var j = i + 1; j < answers.evaluate().length; j++) {
      separate(tester, answers.at(i), answers.at(j));
    }
    final feedback = find.byKey(const ValueKey('answer-feedback'));
    if (feedback.evaluate().isNotEmpty) {
      separate(tester, answers.at(i), feedback);
    }
  }
  expect(tester.takeException(), isNull);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    GameProgress.results.clear();
  });

  test('Question stars depend only on the current question mistakes', () {
    expect([0, 1, 2, 3, 8].map(starsForMistakes), [3, 2, 1, 1, 1]);
  });

  for (final size in [
    const Size(320, 568),
    const Size(360, 640),
    const Size(390, 844),
    const Size(393, 873),
    const Size(430, 932),
    const Size(844, 390),
    const Size(768, 1024),
  ]) {
    testWidgets(
      'Session 3 layouts, diagrams, and question results fit at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(1.4),
                padding: const EdgeInsets.only(top: 24, bottom: 20),
              ),
              child: child!,
            ),
            home: const LessonScreen(lesson: buildAndRegroupILesson),
          ),
        );
        await completedActivityFixture(tester);
        await tester.pump();
        for (var page = 0; page < 4; page++) {
          checkLayout(tester);
          final models = tester
              .widgetList<BuildRegroupBlockModel>(
                find.byType(BuildRegroupBlockModel),
              )
              .toList();
          final start = page == 3 ? 53 : 42;
          final take = page == 3 ? 6 : 7;
          expect(models.map((model) => model.tens * 10 + model.ones), [
            start,
            start,
            start - take,
          ]);
          expect(find.byType(QuestionResultPanel), findsNothing);
          await tester.tap(find.byTooltip('Next'));
          await tester.pump();
        }
        checkLayout(tester);
        expect(find.textContaining('61 = 6 tens + 1 one'), findsOneWidget);
        final exploreBoard = tester.getRect(
          find.byKey(const ValueKey('build-regroup-board')),
        );
        for (var i = 0; i < 6; i++) {
          final rod = tester.getRect(find.byKey(ValueKey('ten:$i')));
          expect(
            rod.top,
            greaterThan(exploreBoard.top + exploreBoard.height * .16),
          );
          expect(exploreBoard.contains(rod.bottomRight), isTrue);
        }
        final cube = tester.getRect(find.byKey(const ValueKey('one:0')));
        expect(exploreBoard.contains(cube.topLeft), isTrue);
        expect(exploreBoard.contains(cube.bottomRight), isTrue);
        expect(find.text('Add ten'), findsNothing);
        expect(find.byType(QuestionResultPanel), findsNothing);
        for (var stage = 2; stage < 4; stage++) {
          await tester.tap(find.byKey(ValueKey('build-regroup-stage-$stage')));
          await tester.pump();
          final questions = stage == 2
              ? buildAndRegroupILesson.simulate
              : buildAndRegroupILesson.play;
          for (final question in questions) {
            checkLayout(tester);
            expect(find.byType(QuestionResultPanel), findsNothing);
            await tester.tap(find.byKey(ValueKey('answer:${question.answer}')));
            await tester.pump();
            final popup = tester.widget<QuestionResultPanel>(
              find.byType(QuestionResultPanel),
            );
            expect(starsForMistakes(popup.mistakes), 3);
            final imagePaths = tester
                .widgetList<Image>(
                  find.descendant(
                    of: find.byType(QuestionResultPanel),
                    matching: find.byType(Image),
                  ),
                )
                .map((image) => (image.image as AssetImage).assetName)
                .toList();
            expect(
              imagePaths.where((path) => path.contains('yellow_star_')),
              hasLength(3),
            );
            expect(
              imagePaths.any((path) => path.endsWith('good_job_panel.png')),
              isTrue,
            );
            final popupRect = tester.getRect(find.byType(QuestionResultPanel));
            expect(popupRect.top, greaterThanOrEqualTo(0));
            expect(popupRect.bottom, lessThanOrEqualTo(size.height));
            await tester.tap(
              find.byKey(const ValueKey('question-result-next')),
            );
            await tester.pump();
            expect(tester.takeException(), isNull);
          }
        }
        expect(find.byKey(const ValueKey('completion-score')), findsOneWidget);
        expect(
          GameProgress.results[buildAndRegroupILesson.id]!.firstTryCorrect,
          5,
        );
        expect(
          GameProgress.results[buildAndRegroupILesson.id]!.simulateStars,
          15,
        );
        expect(GameProgress.results[buildAndRegroupILesson.id]!.playStars, 15);
        expect(GameProgress.results[buildAndRegroupILesson.id]!.totalStars, 30);
        expect(find.byType(QuestionResultPanel), findsNothing);
        await tester.pumpWidget(const SizedBox());
        await completedActivityFixture(tester);
      },
    );
  }

  testWidgets(
    'Session 3 teacher matches Session 1 across all teaching stages without cropping',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: PlaceValueScreen()));
      await completedActivityFixture(tester);
      await tester.pump();
      final expectedSize = tester
          .getRect(find.byKey(const ValueKey('teacher-frame-0')))
          .size;
      await tester.pumpWidget(
        const MaterialApp(home: BuildAndRegroupIScreen()),
      );
      await completedActivityFixture(tester);
      await tester.pump();
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byKey(ValueKey('build-regroup-stage-$i')));
        await tester.pump();
        final teacher = find.byKey(const ValueKey('build-regroup-teacher'));
        final actual = tester.getRect(teacher).size;
        expect(actual.width, closeTo(expectedSize.width, 1));
        expect(actual.height, closeTo(expectedSize.height, 1));
        expect(
          find.ancestor(of: teacher, matching: find.byType(ClipRect)),
          findsNothing,
        );
        expect(find.byTooltip('Read aloud'), findsNothing);
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox());
      await completedActivityFixture(tester);
    },
  );

  testWidgets('Exact dialogue, selected-rod drag, eight removals, and reset', (
    tester,
  ) async {
    String spoken() => tester
        .widget<RegroupingTeacher>(find.byType(RegroupingTeacher))
        .narration
        .spokenText;
    await tester.pumpWidget(
      const MaterialApp(home: LessonScreen(lesson: buildAndRegroupILesson)),
    );
    await completedActivityFixture(tester);
    await tester.pump();
    for (final dialogue in buildAndRegroupILesson.learn) {
      expect(spoken(), dialogue);
      await tester.tap(find.byTooltip('Next'));
      await tester.pump();
    }
    expect(spoken(), buildAndRegroupILesson.exploreDialogue.single);
    await tester.tap(find.byKey(const ValueKey('one:0')));
    await tester.pump();
    expect(find.textContaining('61 = 6 tens + 1 one'), findsOneWidget);
    final rod = tester.getCenter(find.byKey(const ValueKey('ten:4')));
    final target = tester.getCenter(
      find.byKey(const ValueKey('exchange-target')),
    );
    await tester.dragFrom(rod, target - rod);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.getSize(find.byKey(const ValueKey('ten:4'))).width, 0);
    expect(find.textContaining('61 = 5 tens + 11 ones'), findsOneWidget);
    for (final index in [10, 3, 8, 1, 5, 9, 2, 0]) {
      await tester.tap(find.byKey(ValueKey('one:$index')));
      await tester.pump();
    }
    expect(find.textContaining('53 = 5 tens + 3 ones'), findsOneWidget);
    expect(
      tester
          .widget<SceneButton>(find.byKey(const ValueKey('lesson-next')))
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const ValueKey('count-remaining')));
    await tester.pump();
    expect(
      tester
          .widget<SceneButton>(find.byKey(const ValueKey('lesson-next')))
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.text('Reset blocks'));
    await tester.pump();
    expect(find.textContaining('61 = 6 tens + 1 one'), findsOneWidget);
    expect(find.byType(QuestionResultPanel), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await completedActivityFixture(tester);
  });

  testWidgets(
    'Retries award one star and a new question resets the star count',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: LessonScreen(lesson: buildAndRegroupILesson)),
      );
      await completedActivityFixture(tester);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('build-regroup-stage-2')));
      await tester.pump();
      final question = buildAndRegroupILesson.simulate.first;
      final wrong = question.options.firstWhere(
        (answer) => answer != question.answer,
      );
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(ValueKey('answer:$wrong')));
        await tester.pump();
        expect(find.byType(QuestionResultPanel), findsNothing);
        expect(
          tester
              .widget<SceneButton>(find.byKey(const ValueKey('lesson-next')))
              .onPressed,
          isNull,
        );
      }
      await tester.tap(find.byKey(ValueKey('answer:${question.answer}')));
      await tester.pump();
      expect(
        tester
            .widget<QuestionResultPanel>(find.byType(QuestionResultPanel))
            .mistakes,
        3,
      );
      final stars = tester
          .widgetList<Image>(
            find.descendant(
              of: find.byType(QuestionResultPanel),
              matching: find.byType(Image),
            ),
          )
          .map((image) => (image.image as AssetImage).assetName);
      expect(
        stars.where((name) => name.contains('yellow_star_')),
        hasLength(1),
      );
      expect(stars.where((name) => name.contains('gray_star_')), hasLength(2));
      await tester.tap(find.byKey(const ValueKey('question-result-next')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('answer:One ten')));
      await tester.pump();
      expect(
        tester
            .widget<QuestionResultPanel>(find.byType(QuestionResultPanel))
            .mistakes,
        0,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await completedActivityFixture(tester);
    },
  );
}
