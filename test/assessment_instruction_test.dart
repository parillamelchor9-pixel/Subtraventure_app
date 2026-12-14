import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/place_value/place_value_screen.dart';
import 'package:subraventure_app/games/regrouping/regrouping_screen.dart';
import 'package:subraventure_app/games/build_and_regroup_i/build_and_regroup_i_screen.dart'
    as s3;
import 'package:subraventure_app/games/build_and_regroup_ii/build_and_regroup_ii_screen.dart'
    as s4;
import 'package:subraventure_app/games/build_and_regroup_ii/session4_controller.dart';
import 'package:subraventure_app/games/build_and_regroup_ii/session4_progress.dart';
import 'package:subraventure_app/games/quick_subtract/quick_subtract_screen.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_screen.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_controller.dart';
import 'package:subraventure_app/games/practice_zone_ii/practice_zone_ii_screen.dart';
import 'package:subraventure_app/games/practice_zone_ii/practice_zone_ii_controller.dart';
import 'package:subraventure_app/games/story_solver/story_solver_screen.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';

import 'dart:convert';
import 'dart:io';

import 'package:subraventure_app/games/game_catalog.dart';
import 'package:subraventure_app/games/shared/teacher_audio_service.dart';

import 'support/practice_zone_i_preferences.dart';

void main() {
  final recordingKeys = (jsonDecode(
    File('assets/audio/narration_index.json').readAsStringSync(),
  ) as Map).keys.cast<String>().map(canonicalNarrationKey).toSet();
  for (var session = 1; session <= 8; session++) {
    testWidgets(
      'Session $session uses question-only instructions after the first assessment question',
      (tester) async {
        GameProgress.results.clear();
        ChangeNotifier? owned;
        late Widget screen;
        final preferences = MemoryPracticePreferences();
        switch (session) {
          case 1:
            screen = const PlaceValueScreen();
          case 2:
            screen = const RegroupingScreen();
          case 3:
            screen = const s3.BuildAndRegroupIScreen();
          case 4:
            final controller = Session4Controller(
              store: Session4ProgressStore(preferences: preferences),
            );
            await controller.initialize();
            owned = controller;
            screen = s4.BuildAndRegroupIIScreen(controller: controller);
          case 5:
            screen = const QuickSubtractScreen();
          case 6:
            final controller = PracticeZoneIController(
              preferences: preferences,
            );
            await controller.initialize();
            owned = controller;
            screen = PracticeZoneIScreen(controller: controller);
          case 7:
            final controller = PracticeZoneIIController(
              preferences: preferences,
            );
            await controller.initialize();
            owned = controller;
            screen = PracticeZoneIIScreen(controller: controller);
          default:
            screen = StorySolverScreen(preferences: preferences);
        }
        await tester.pumpWidget(MaterialApp(home: screen));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        final finder = find.byType(screen.runtimeType);
        final dynamic state = tester.state(finder);
        final dynamic model = owned ?? state;
        final lesson = lessons[session - 1];
        for (final stage in [2, 3]) {
          switch (session) {
            case 1:
              model.stage = PlaceValueStage.values[stage];
            case 2:
              model.stage = RegroupingStage.values[stage];
            case 3:
              model.stage = s3.BuildRegroupStage.values[stage];
            case 4:
              model.stage = s4.BuildRegroupStage.values[stage];
            case 5:
              model.stage = QuickStage.values[stage];
            case 6:
              model.stage = PracticeStage.values[stage];
            case 7:
              model.stage = PracticeIIStage.values[stage];
            default:
              model.stage = stage;
          }
          final phase = stage == 2 ? 'simulate' : 'play';
          final intro = stage == 2 ? lesson.simulateIntro : lesson.playIntro;
          final questions = session == 5
              ? stage == 2
                    ? lesson.scoredSimulate
                    : lesson.scoredPlay
              : stage == 2
              ? lesson.simulate
              : lesson.play;
          void setQuestion(int index) {
            if ([1, 2, 3, 4, 8].contains(session)) {
              if (stage == 2) {
                model.guidedPage = index;
              } else {
                model.playPage = index;
              }
            } else if (session == 5) {
              model.index = index;
            } else {
              model.questionIndex = index;
            }
            tester.element(finder).markNeedsBuild();
          }

          setQuestion(0);
          await tester.pump();
          expect(model.narration as String, contains(intro));
          final List<AnswerAttempt> attempts = session == 8
              ? model.responses
              : model.attempts;
          attempts.add(AnswerAttempt(phase, 0, questions.first.answer, true));
          for (var index = 1; index < questions.length; index++) {
            setQuestion(index);
            await tester.pump();
            final String text = model.narration;
            expect(text, isNot(contains(intro)));
            expect(text.trim(), isNotEmpty);
            // Existing recorded sentence clips must still cover the shorter text.
            for (final sentence in splitNarration(text)) {
              expect(
                recordingKeys,
                contains(canonicalNarrationKey(sentence)),
                reason:
                    'Session $session $phase question ${index + 1}: $sentence',
              );
            }
            final String bubble = session == 1
                ? state.prompt
                : [2, 3, 4, 8].contains(session)
                ? model.bubble
                : state.prompt;
            expect(bubble, isNot(contains(intro)));
            if (session != 8) expect(bubble, questions[index].prompt);
          }
          setQuestion(0);
          await tester.pump();
          expect(model.narration as String, isNot(contains(intro)));
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        owned?.dispose();
      },
    );
  }
}
