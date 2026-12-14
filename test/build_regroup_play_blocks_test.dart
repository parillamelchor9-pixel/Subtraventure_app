import 'support/completed_activity_fixture.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/build_and_regroup_i/build_regroup_play_blocks.dart';
import 'package:subraventure_app/games/build_and_regroup_i/build_and_regroup_i_screen.dart';
import 'package:subraventure_app/games/shared/question_result_panel.dart';

void main() {
  testWidgets(
    'Child exchanges a prebuilt ten and takes away exactly five ones',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 478,
                height: 182,
                child: BuildRegroupPlayBlocks(start: 32, takeAway: 5),
              ),
            ),
          ),
        ),
      );
      await completedActivityFixture(tester);
      expect(find.byKey(const ValueKey('play-ten-2')), findsOneWidget);
      expect(find.byKey(const ValueKey('play-one-2')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('play-one-0')));
      await tester.pump();
      expect(find.text('Not enough ones yet. Tap a ten!'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('play-ten-1')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('play-ten-1')), findsNothing);
      expect(find.byKey(const ValueKey('play-one-11')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('play-ten-0')));
      await tester.pump();
      expect(find.byKey(const ValueKey('play-one-12')), findsNothing);
      for (final i in [11, 2, 8, 0, 5]) {
        await tester.tap(find.byKey(ValueKey('play-one-$i')));
        await tester.pump();
      }
      expect(
        find.text('Count what remains. Choose your answer!'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.close_rounded), findsNWidgets(5));
      await tester.tap(find.byKey(const ValueKey('play-one-3')));
      await tester.pump();
      expect(find.byIcon(Icons.close_rounded), findsNWidgets(5));
      await tester.tap(find.byKey(const ValueKey('play-reset-blocks')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('play-ten-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('play-one-2')), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await completedActivityFixture(tester);
    },
  );

  testWidgets(
    'Practice blocks do not change stars or erase incorrect attempts',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(home: BuildAndRegroupIScreen()),
      );
      await completedActivityFixture(tester);
      await tester.tap(find.byKey(const ValueKey('build-regroup-stage-3')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('answer:28')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('play-ten-0')));
      await tester.pump(const Duration(milliseconds: 300));
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byKey(ValueKey('play-one-$i')));
        await tester.pump();
      }
      expect(find.byType(QuestionResultPanel), findsNothing);
      await tester.tap(find.byKey(const ValueKey('play-reset-blocks')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const ValueKey('answer:27')));
      await tester.pump();
      final result = tester.widget<QuestionResultPanel>(
        find.byType(QuestionResultPanel),
      );
      expect(starsForMistakes(result.mistakes), 2);
      await tester.tap(find.byKey(const ValueKey('question-result-next')));
      await tester.pump();
      expect(find.byKey(const ValueKey('play-ten-3')), findsOneWidget);
      expect(find.byKey(const ValueKey('play-one-1')), findsNothing);
      expect(
        find.text('Tap a ten to exchange it for 10 ones.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await completedActivityFixture(tester);
    },
  );
}
