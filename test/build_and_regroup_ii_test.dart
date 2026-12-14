import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/build_and_regroup_ii/build_and_regroup_ii_screen.dart';
import 'package:subraventure_app/games/build_and_regroup_ii/build_and_regroup_ii_lesson.dart';
import 'package:subraventure_app/games/build_and_regroup_ii/session4_controller.dart';
import 'package:subraventure_app/games/build_and_regroup_ii/session4_progress.dart';
import 'package:subraventure_app/games/build_and_regroup_ii/session4_widgets.dart';
import 'package:subraventure_app/games/shared/question_result_panel.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/games/shared/lesson_screen.dart';
import 'package:subraventure_app/map_screen.dart';

import 'support/session4_preferences.dart';
import 'support/build_regroup_ii_flow.dart';

Future<void> press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 400));
}

void unlockAssessment(Session4Controller c) {
  for (var i = 0; i < 7; i++) {
    c.next();
  }
  c.tapTen(2);
  for (var i = 0; i < 8; i++) {
    c.tapOne(i);
  }
  c.tapTen(3);
  c.checkExplore();
  c.next();
}

void main() {
  setUp(GameProgress.results.clear);
  test('Existing recorded minus-sign keys remain compatible', () {
    const clean = 'What is 52 \u2212 27?',
        legacy = 'What is 52 \u00e2\u02c6\u2019 27?';
    expect(
      compatibleSession4Narration(clean, {
        legacy: ['q.mp3'],
      }),
      legacy,
    );
    expect(
      compatibleSession4Narration(clean, {
        clean: ['q.mp3'],
      }),
      clean,
    );
  });
  for (final size in [const Size(320, 568), const Size(430, 932)]) {
    testWidgets(
      'Supplied assets, stage locks, touch targets, and full flow fit $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final c = Session4Controller(
          store: Session4ProgressStore(
            preferences: MemorySession4Preferences(),
          ),
        );
        await c.initialize();
        addTearDown(c.dispose);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(1.3),
                padding: const EdgeInsets.only(top: 24, bottom: 20),
              ),
              child: child!,
            ),
            home: BuildAndRegroupIIScreen(controller: c),
          ),
        );
        await tester.pump();
        final background = find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName == 'assets/images/build&regroup/background_for_build&regroup.png',
        );
        expect(background, findsOneWidget);
        expect(tester.widget<Image>(background).fit, BoxFit.cover);
        expect(tester.getRect(background), Offset.zero & size);
        expect(
          tester
              .widget<Image>(
                find.byKey(const ValueKey('build-regroup-ii-board')),
              )
              .fit,
          BoxFit.contain,
        );
        final scale = math.min(size.width / 941, (size.height - 44) / 1672);
        for (var i = 0; i < 4; i++) {
          final rect = tester.getRect(
            find.byKey(ValueKey('build-regroup-ii-stage-$i')),
          );
          expect(rect.height, closeTo(75 * scale, .1));
          expect(rect.width, closeTo(220 * scale, .1));
        }
        await press(
          tester,
          find.byKey(const ValueKey('build-regroup-ii-stage-3')),
        );
        expect(c.stage, BuildRegroupStage.learn);
        expect(
          find.text('Finish the previous activity to open this part.'),
          findsNothing,
        );
        for (final name in ['Previous', 'Hint', 'Replay', 'Next']) {
          final rect = tester.getRect(find.byTooltip(name));
          expect(
            rect.height,
            closeTo((name == 'Previous' ? 54 : 105) * scale, .1),
          );
          expect(
            rect.width,
            closeTo((name == 'Previous' ? 250 : 285) * scale, .1),
          );
        }
        await runBuildRegroupII(tester, buildAndRegroupIILesson);
        expect(c.score, 28);
        expect(c.stage, BuildRegroupStage.complete);
        expect(c.correctAnswers, 10);
        await c.store.flush();
      },
    );
  }
  testWidgets(
    'Guided feedback escalates, hints do not grade, and replay preserves attempts',
    (tester) async {
      final c = Session4Controller(
        store: Session4ProgressStore(preferences: MemorySession4Preferences()),
      );
      await c.initialize();
      unlockAssessment(c);
      addTearDown(c.dispose);
      await tester.pumpWidget(
        MaterialApp(home: BuildAndRegroupIIScreen(controller: c)),
      );
      await tester.pump();
      expect(find.byType(ProgressIndicatorBar), findsOneWidget);
      final wrong = c.choices.firstWhere(
        (v) => v != c.question.question.answer,
      );
      await press(tester, find.byKey(ValueKey('answer:$wrong')));
      expect(c.attempts, hasLength(1));
      expect(c.hintText, c.question.firstHint);
      await press(tester, find.byTooltip('Hint'));
      await press(tester, find.byTooltip('Replay hint'));
      await press(tester, find.byKey(const ValueKey('close-session-hint')));
      await press(tester, find.byTooltip('Replay'));
      expect(c.attempts, hasLength(1));
      expect(c.selected, wrong);
      await press(tester, find.byKey(ValueKey('answer:$wrong')));
      expect(c.hintText, c.question.correctiveExplanation);
      expect(find.byType(BaseTenModel), findsOneWidget);
      await press(
        tester,
        find.byKey(ValueKey('answer:${c.question.question.answer}')),
      );
      expect(
        starsForMistakes(
          tester
              .widget<QuestionResultPanel>(find.byType(QuestionResultPanel))
              .mistakes,
        ),
        1,
      );
      await press(tester, find.byKey(const ValueKey('question-result-next')));
      expect(c.questionIndex, 1);
      expect(c.mistakes, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'Explore keeps equation visible and scales block targets with the session frame',
    (tester) async {
      final c = Session4Controller(
        store: Session4ProgressStore(preferences: MemorySession4Preferences()),
      );
      await c.initialize();
      for (var i = 0; i < 7; i++) {
        c.next();
      }
      addTearDown(c.dispose);
      await tester.pumpWidget(
        MaterialApp(home: BuildAndRegroupIIScreen(controller: c)),
      );
      await tester.pump();
      final equation = find.byKey(const ValueKey('session4-vertical-equation'));
      expect(equation, findsOneWidget);
      expect(
        tester
            .widget<BaseTenModel>(
              find.byKey(const ValueKey('session4-subtrahend')),
            )
            .color,
        session4Blue,
      );
      await tester.ensureVisible(find.byKey(const ValueKey('ten:2')));
      await tester.pump();
      final rect = tester.getRect(find.byKey(const ValueKey('ten:2')));
      expect(
        tester.getSize(find.byKey(const ValueKey('ten:2'))),
        const Size(48, 144),
      );
      expect(rect.width, greaterThan(0));
      expect(rect.height / rect.width, closeTo(3, .001));
      final board = tester.getRect(
        find.byKey(const ValueKey('build-regroup-ii-board')),
      );
      expect(board.contains(rect.topLeft), isTrue);
      expect(board.contains(rect.bottomRight), isTrue);
      expect(find.byKey(const ValueKey('ten:2')).hitTestable(), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsNothing);
      await press(tester, find.byKey(const ValueKey('ten:2')));
      expect(c.ones, 13);
      expect(c.tens, 3);
      expect(find.byKey(const ValueKey('ten:2')), findsNothing);
      for (var i = 0; i < 8; i++) {
        await press(tester, find.byKey(ValueKey('one:$i')));
        expect(equation, findsOneWidget);
      }
      await press(tester, find.byKey(const ValueKey('ten:3')));
      expect((c.tens, c.ones), (2, 5));
      await press(tester, find.byKey(const ValueKey('count-remaining')));
      expect(c.exploreCompleted, isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('Back confirms only if unsaved work could be lost', (
    tester,
  ) async {
    final prefs = MemorySession4Preferences();
    final c = Session4Controller(
      store: Session4ProgressStore(preferences: prefs),
    );
    await c.initialize();
    addTearDown(c.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => BuildAndRegroupIIScreen(controller: c),
                ),
              ),
              child: const Text('Open lesson'),
            ),
          ),
        ),
      ),
    );
    await press(tester, find.text('Open lesson'));
    prefs.failWrites = true;
    c.next();
    await c.store.flush();
    await tester.pump();
    await press(tester, find.byTooltip('Back to map'));
    expect(find.text('Leave this activity?'), findsOneWidget);
    await press(tester, find.text('Stay'));
    expect(find.byType(BuildAndRegroupIIScreen), findsOneWidget);
    prefs.failWrites = false;
    c.save();
    await c.store.flush();
    await press(tester, find.byTooltip('Back to map'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Open lesson'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });
  testWidgets(
    'Completion review preserves the earned score and next session remains unlocked',
    (tester) async {
      for (final id in ['place_value', 'regrouping', 'build_and_regroup_i']) {
        GameProgress.results[id] = const GameResult(0, 5, []);
      }
      final c = Session4Controller(
        store: Session4ProgressStore(preferences: MemorySession4Preferences()),
      );
      await c.initialize();
      unlockAssessment(c);
      for (var i = 0; i < 10; i++) {
        c.answer(c.question.question.answer);
        c.dismissResult();
      }
      addTearDown(c.dispose);
      await tester.pumpWidget(
        MaterialApp(home: BuildAndRegroupIIScreen(controller: c)),
      );
      await tester.pump();
      expect(find.text('30 / 30'), findsOneWidget);
      await press(tester, find.byTooltip('Review answers'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Review answers'), findsOneWidget);
      expect(c.stage, BuildRegroupStage.complete);
      expect(c.score, 30);
      expect(GameProgress.results['build_and_regroup_ii']!.totalStars, 30);
      await tester.pumpWidget(const MaterialApp(home: MapScreen()));
      await tester.pump();
      expect(find.byKey(const ValueKey('session-lock-5')), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'Continue uses the existing next lesson route and narration volume',
    (tester) async {
      final c = Session4Controller(
        store: Session4ProgressStore(preferences: MemorySession4Preferences()),
      );
      await c.initialize();
      unlockAssessment(c);
      for (var i = 0; i < 10; i++) {
        c.answer(c.question.question.answer);
        c.dismissResult();
      }
      addTearDown(c.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: BuildAndRegroupIIScreen(controller: c, narrationVolume: .31),
        ),
      );
      await tester.pump();
      await press(tester, find.byTooltip('Next level'));
      await tester.pump(const Duration(milliseconds: 600));
      final lesson = tester.widget<LessonScreen>(find.byType(LessonScreen));
      expect(lesson.lesson.id, 'quick_subtract');
      expect(lesson.narrationVolume, .31);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
