import 'support/completed_activity_fixture.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/regrouping/regrouping_lesson.dart';
import 'package:subraventure_app/games/shared/lesson_screen.dart';
import 'package:subraventure_app/games/regrouping/regrouping_widgets.dart';
import 'package:subraventure_app/games/place_value/place_value_screen.dart';

void expectSeparate(WidgetTester tester, Finder first, Finder second) {
  expect(
    tester.getRect(first).overlaps(tester.getRect(second)),
    isFalse,
    reason: '$first overlaps $second',
  );
}

void checkInstructionLayout(WidgetTester tester) {
  checkBackground(tester);
  final logo = tester.getRect(find.byKey(const ValueKey('regrouping-header')));
  final badge = tester.getRect(
    find.byKey(const ValueKey('regrouping-score-badge')),
  );
  final score = tester.getRect(find.byKey(const ValueKey('regrouping-score')));
  final size = tester.view.physicalSize / tester.view.devicePixelRatio;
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
  expect(badge.right, lessThanOrEqualTo(size.width));
  expectSeparate(
    tester,
    find.byTooltip('Back to map'),
    find.byKey(const ValueKey('regrouping-header')),
  );
  for (var i = 0; i < 4; i++) {
    final tab = find.byKey(ValueKey('regrouping-stage-$i'));
    expectSeparate(
      tester,
      tab,
      find.byKey(const ValueKey('regrouping-header')),
    );
    expectSeparate(
      tester,
      tab,
      find.byKey(const ValueKey('regrouping-score-badge')),
    );
    if (i < 3) {
      expectSeparate(
        tester,
        tab,
        find.byKey(ValueKey('regrouping-stage-${i + 1}')),
      );
    }
  }
  final teacher = find.byKey(const ValueKey('regrouping-teacher'));
  final instruction = find.byKey(const ValueKey('regrouping-instruction'));
  if (teacher.evaluate().isNotEmpty) {
    expect(
      tester.getRect(teacher).top,
      lessThan(tester.getRect(instruction).top),
    );
    expect(
      find.ancestor(of: teacher, matching: find.byType(ClipRect)),
      findsNothing,
    );
    final board = find.byKey(const ValueKey('regrouping-board'));
    if (board.evaluate().isNotEmpty) {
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
        reason: 'The full teacher is behind the board, never cropped to a short box.',
      );
    }
  }
  expect(find.byTooltip('Read aloud'), findsNothing);
  expect(
    find.descendant(of: instruction, matching: find.byType(IconButton)),
    findsNothing,
  );
  final hint = find.byTooltip('Hint');
  if (hint.evaluate().isNotEmpty) {
    expectSeparate(
      tester,
      find.byKey(const ValueKey('regrouping-instruction-text')),
      hint,
    );
  }
}

void checkBackground(WidgetTester tester) {
  final background = find.byWidgetPredicate(
    (widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName ==
            'assets/images/place_value/backgrounds/place_value_background.png',
  );
  expect(background, findsOneWidget);
  expect(tester.widget<Image>(background).fit, BoxFit.cover);
  final size = tester.view.physicalSize / tester.view.devicePixelRatio;
  expect(tester.getRect(background), Offset.zero & size);
  expect(
    find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName ==
              'assets/images/regrouping/simulate/border.png',
    ),
    findsNothing,
  );
  expect(
    find.byKey(const ValueKey('regrouping-question-progress')),
    findsNothing,
  );
}

void checkQuestionLayout(WidgetTester tester) {
  checkInstructionLayout(tester);
  final heading = find.byKey(const ValueKey('regrouping-question-heading'));
  final prompt = find.byKey(const ValueKey('regrouping-question-prompt'));
  expectSeparate(
    tester,
    find.byKey(const ValueKey('regrouping-instruction')),
    heading,
  );
  expectSeparate(tester, heading, prompt);
  final answers = find.byType(OutlinedButton);
  for (var i = 0; i < answers.evaluate().length; i++) {
    expectSeparate(tester, prompt, answers.at(i));
    for (var j = i + 1; j < answers.evaluate().length; j++) {
      expectSeparate(tester, answers.at(i), answers.at(j));
    }
    final feedback = find.byKey(const ValueKey('answer-feedback'));
    if (feedback.evaluate().isNotEmpty) {
      expectSeparate(tester, answers.at(i), feedback);
    }
  }
  expectSeparate(tester, find.byTooltip('Previous'), find.byTooltip('Next'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final size in [
    const Size(320, 568),
    const Size(360, 640),
    const Size(390, 844),
    const Size(393, 873),
    const Size(430, 932),
    const Size(844, 390),
    const Size(768, 1024),
  ]) {
    testWidgets('Regrouping Learn fits and opens Explore at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(1.6),
              padding: const EdgeInsets.only(top: 24, bottom: 20),
            ),
            child: child!,
          ),
          home: const LessonScreen(lesson: regroupingLesson),
        ),
      );
      await completedActivityFixture(tester);
      await tester.pump();
      checkInstructionLayout(tester);
      final hint = tester.getRect(find.byTooltip('Hint'));
      final replay = tester.getRect(find.byTooltip('Replay'));
      final next = tester.getRect(find.byTooltip('Next'));
      expect(hint.overlaps(replay), isFalse);
      expect(replay.overlaps(next), isFalse);
      expect(next.bottom, lessThanOrEqualTo(size.height));
      expect(find.textContaining('1 ten = 10 ones.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Hint'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const ValueKey('close-session-hint')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Replay'));
      await tester.pump();
      for (var page = 0; page < regroupingLesson.learn.length; page++) {
        await tester.tap(find.byTooltip('Next'));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
      expect(find.byKey(const ValueKey('exchange-target')), findsOneWidget);
      checkInstructionLayout(tester);
      final exploreBoard = tester.getRect(
        find.byKey(const ValueKey('regrouping-board')),
      );
      for (var i = 0; i < 4; i++) {
        final rod = tester.getRect(find.byKey(ValueKey('ten:$i')));
        expect(
          rod.top,
          greaterThan(exploreBoard.top + exploreBoard.height * .20),
        );
        expect(exploreBoard.contains(rod.bottomRight), isTrue);
      }
      for (var i = 0; i < 2; i++) {
        final cube = tester.getRect(find.byKey(ValueKey('one:$i')));
        expect(exploreBoard.contains(cube.topLeft), isTrue);
        expect(exploreBoard.contains(cube.bottomRight), isTrue);
      }
      expectSeparate(
        tester,
        find.byKey(const ValueKey('regrouping-summary')),
        find.byKey(const ValueKey('regrouping-instruction')),
      );
      for (var stage = 2; stage <= 3; stage++) {
        await tester.tap(find.byKey(ValueKey('regrouping-stage-$stage')));
        await tester.pump();
        final questions = stage == 2
            ? regroupingLesson.simulate
            : regroupingLesson.play;
        for (final question in questions) {
          checkQuestionLayout(tester);
          expect(tester.takeException(), isNull);
          await tester.tap(find.byKey(ValueKey('answer:${question.answer}')));
          await tester.pump();
          checkQuestionLayout(tester);
          if (stage == 3) {
            final diagrams = tester
                .widgetList<BlockDiagram>(find.byType(BlockDiagram))
                .toList();
            expect(diagrams, hasLength(2));
            expect(
              diagrams.first.tens * 10 + diagrams.first.ones,
              question.start,
            );
            final needsExchange =
                question.start! % 10 < question.takeAway! % 10;
            expect(
              diagrams.last.tens * 10 + diagrams.last.ones,
              needsExchange
                  ? question.start
                  : question.start! - question.takeAway!,
            );
          }
          expect(tester.takeException(), isNull);
          await tester.tap(find.byTooltip('Next'));
          await tester.pump();
        }
      }
      expect(find.byKey(const ValueKey('completion-score')), findsOneWidget);
      expect(find.byTooltip('Review answers'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await completedActivityFixture(tester);
    });
  }

  testWidgets(
    'Teacher artwork matches Session 1 and keeps its size across teaching stages',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: PlaceValueScreen()));
      await completedActivityFixture(tester);
      await tester.pump();
      final sessionOneSize = tester
          .getRect(find.byKey(const ValueKey('teacher-frame-0')))
          .size;
      await tester.pumpWidget(
        const MaterialApp(home: LessonScreen(lesson: regroupingLesson)),
      );
      await completedActivityFixture(tester);
      await tester.pump();
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(ValueKey('regrouping-stage-$i')));
        await tester.pump();
        final image = find.descendant(
          of: find.byType(RegroupingTeacher),
          matching: find.byType(Image),
        );
        final sessionTwoSize = tester.getRect(image).size;
        expect(sessionTwoSize.width, closeTo(sessionOneSize.width, 1));
        expect(sessionTwoSize.height, closeTo(sessionOneSize.height, 1));
        expect(
          tester.getRect(find.byKey(const ValueKey('regrouping-teacher'))).top,
          lessThan(
            tester
                .getRect(find.byKey(const ValueKey('regrouping-instruction')))
                .top,
          ),
        );
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox());
      await completedActivityFixture(tester);
    },
  );

  testWidgets(
    'Exact Learn dialogue is narrated and dragging exchanges a ten only once',
    (tester) async {
      String spoken() => tester
          .widget<RegroupingTeacher>(find.byType(RegroupingTeacher))
          .narration
          .spokenText;
      await tester.pumpWidget(
        const MaterialApp(home: LessonScreen(lesson: regroupingLesson)),
      );
      await completedActivityFixture(tester);
      await tester.pump();
      for (var page = 0; page < 5; page++) {
        expect(spoken(), regroupingLesson.learn[page]);
        await tester.tap(find.byTooltip('Next'));
        await tester.pump();
      }
      expect(spoken(), regroupingLesson.exploreDialogue.single);
      final rod = tester.getCenter(find.byKey(const ValueKey('ten:0')));
      final target = tester.getCenter(
        find.byKey(const ValueKey('exchange-target')),
      );
      await tester.dragFrom(rod, target - rod);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.textContaining('42 = 3 tens + 12 ones'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('ten:1')));
      await tester.pump();
      expect(find.textContaining('42 = 3 tens + 12 ones'), findsOneWidget);
      expect(
        tester
            .widget<SceneButton>(find.byKey(const ValueKey('lesson-next')))
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await completedActivityFixture(tester);
    },
  );

  testWidgets(
    'Explore provides 42 automatically and removes the selected rod and cubes',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: LessonScreen(lesson: regroupingLesson)),
      );
      await completedActivityFixture(tester);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('regrouping-stage-1')));
      await tester.pump();
      expect(find.text('Add ten'), findsNothing);
      expect(find.text('Add one'), findsNothing);
      expect(find.byKey(const ValueKey('build-ten')), findsNothing);
      expect(find.byKey(const ValueKey('build-one')), findsNothing);
      expect(
        tester
            .widget<GestureDetector>(find.byKey(const ValueKey('ten:0')))
            .onTap,
        isNotNull,
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.textContaining('42 = 4 tens + 2 ones'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('ten:3')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.getSize(find.byKey(const ValueKey('ten:3'))).width, 0);
      expect(
        tester.getSize(find.byKey(const ValueKey('ten:0'))).width,
        greaterThan(0),
      );
      final chosen = [11, 3, 8, 0, 5, 9, 2];
      for (var i = 0; i < chosen.length; i++) {
        await tester.tap(find.byKey(ValueKey('one:${chosen[i]}')));
        await tester.pump(const Duration(milliseconds: 600));
        final opacity = tester.widget<AnimatedOpacity>(
          find.ancestor(
            of: find.byKey(ValueKey('one:${chosen[i]}')),
            matching: find.byType(AnimatedOpacity),
          ),
        );
        expect(opacity.opacity, 0);
        expect(
          find.textContaining('${41 - i} = 3 tens + ${11 - i} ones'),
          findsOneWidget,
        );
        expect(
          tester
              .widget<GestureDetector>(find.byKey(ValueKey('one:${chosen[i]}')))
              .onTap,
          isNull,
        );
      }
      expect(
        tester
            .widget<GestureDetector>(find.byKey(const ValueKey('one:1')))
            .onTap,
        isNull,
      );
      expect(find.textContaining('35 = 3 tens + 5 ones'), findsOneWidget);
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
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.textContaining('42 = 4 tens + 2 ones'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const ValueKey('ten:3'))).width,
        greaterThan(0),
      );
      expect(find.text('Add ten'), findsNothing);
      expect(find.text('Add one'), findsNothing);
      expect(
        tester
            .widget<SceneButton>(find.byKey(const ValueKey('lesson-next')))
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await completedActivityFixture(tester);
    },
  );
}
