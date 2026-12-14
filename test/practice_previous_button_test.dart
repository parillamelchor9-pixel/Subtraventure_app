import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_screen.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_controller.dart';
import 'package:subraventure_app/games/practice_zone_ii/practice_zone_ii_screen.dart';
import 'package:subraventure_app/games/practice_zone_ii/practice_zone_ii_controller.dart';
import 'package:subraventure_app/games/regrouping/regrouping_widgets.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';

import 'support/practice_zone_i_preferences.dart';

void main() {
  for (final zone in [1, 2]) {
    for (final play in [false, true]) {
      testWidgets(
        'Practice $zone ${play ? "Play" : "Simulate"} uses one full-size Previous button',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final dynamic c = zone == 1
              ? PracticeZoneIController(
                  preferences: MemoryPracticePreferences(),
                )
              : PracticeZoneIIController(
                  preferences: MemoryPracticePreferences(),
                );
          await c.initialize(freshStart: true);
          c.stage = zone == 1
              ? (play ? PracticeStage.play : PracticeStage.simulate)
              : (play ? PracticeIIStage.play : PracticeIIStage.simulate);
          c.questionIndex = 2;
          c.attempts.add(
            AnswerAttempt(play ? 'play' : 'simulate', 0, 'correct', true),
          );
          final score = c.score;
          await tester.pumpWidget(
            MaterialApp(
              home: zone == 1
                  ? PracticeZoneIScreen(
                      controller: c as PracticeZoneIController,
                    )
                  : PracticeZoneIIScreen(
                      controller: c as PracticeZoneIIController,
                    ),
            ),
          );
          await tester.pump();
          final previous = find.byTooltip('Previous');
          expect(previous, findsOneWidget);
          expect(find.byTooltip('Replay'), findsNothing);
          expect(tester.getSize(previous).width, greaterThan(100));
          final button = tester.widget<SceneButton>(
            find.ancestor(of: previous, matching: find.byType(SceneButton)),
          );
          expect(button.useAssetArtwork, isTrue);
          expect(button.asset, endsWith('previous_button.png'));
          await tester.tap(previous);
          await tester.pump();
          expect(c.questionIndex, 1);
          expect(c.score, score);
          expect(c.attempts.length, 1);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
          await c.flush();
          c.dispose();
        },
      );
    }
  }
}
