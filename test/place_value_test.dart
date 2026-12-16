import 'support/completed_activity_fixture.dart';
import 'support/place_value_drag.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/place_value/place_value_screen.dart';
import 'package:subraventure_app/games/place_value/place_value_lesson.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/games/shared/question_result_panel.dart';

void main() {
  testWidgets(
    'Place Value tabs, blocks, guided checking and challenge results',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: PlaceValueScreen()));
      await completedActivityFixture(tester);
      await tester.pump();
      Future<void> press(Finder finder) async {
        await tester.tap(finder);
        await tester.pump(const Duration(milliseconds: 200));
      }

      for (final tab in ['learn', 'explore', 'simulate', 'play']) {
        expect(find.byTooltip(tab), findsOneWidget);
      }
      await press(find.byTooltip('explore'));
      final bubble = find.byKey(const ValueKey('place-value-speech-bubble'));
      expect(tester.getRect(bubble).left, greaterThan(100));
      expect(find.textContaining('Remember:'), findsNothing);
      final bubbleText = find.descendant(
        of: bubble,
        matching: find.byType(Text),
      );
      expect(tester.widget<Text>(bubbleText).textSpan!.style!.fontSize, 36);
      expect(
        find.descendant(
          of: bubble,
          matching: find.byType(SingleChildScrollView),
        ),
        findsNothing,
      );
      final bubbleBounds = tester.getRect(bubble).inflate(.1);
      final textBounds = tester.getRect(bubbleText);
      expect(bubbleBounds.contains(textBounds.topLeft), isTrue);
      expect(bubbleBounds.contains(textBounds.bottomRight), isTrue);
      await press(find.byTooltip('Check'));
      expect(find.textContaining('Try again.'), findsOneWidget);
      for (var i = 0; i < 6; i++) {
        await dragPlaceValueBlock(tester, ten: true);
      }
      for (var i = 0; i < 3; i++) {
        await dragPlaceValueBlock(tester, ten: false);
      }
      await press(find.byTooltip('Check'));
      expect(find.byTooltip('Next'), findsOneWidget);
      await press(find.byTooltip('simulate'));
      for (final q in placeValueLesson.simulate) {
        await press(find.byKey(ValueKey('answer:${q.answer}')));
        await press(find.byTooltip('Check'));
        expect(
          tester
              .widget<QuestionResultPanel>(find.byType(QuestionResultPanel))
              .mistakes,
          0,
        );
        await press(find.byKey(const ValueKey('question-result-next')));
      }
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('place-value-stars')),
          matching: find.text('15'),
        ),
        findsOneWidget,
      );
      for (final target in [34, 58, 74, 69, 82]) {
        if ([58, 74, 69].contains(target)) {
          final answer = {58: '5 tens', 74: '74', 69: '60'}[target]!;
          await press(find.byKey(ValueKey('answer:$answer')));
        } else {
          for (var i = 0; i < target ~/ 10; i++) {
            await dragPlaceValueBlock(tester, ten: true);
          }
          for (var i = 0; i < target % 10; i++) {
            await dragPlaceValueBlock(tester, ten: false);
          }
        }
        await press(find.byTooltip('Check'));
        expect(
          tester
              .widget<QuestionResultPanel>(find.byType(QuestionResultPanel))
              .mistakes,
          0,
        );
        await press(find.byKey(const ValueKey('question-result-next')));
      }
      expect(GameProgress.results['place_value']!.firstTryCorrect, 5);
      expect(GameProgress.results['place_value']!.simulateStars, 15);
      expect(GameProgress.results['place_value']!.playStars, 15);
      expect(GameProgress.results['place_value']!.totalStars, 30);
      expect(find.text('30 / 30'), findsOneWidget);
      expect(find.byKey(const ValueKey('completion-score')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await completedActivityFixture(tester);
    },
  );
}
