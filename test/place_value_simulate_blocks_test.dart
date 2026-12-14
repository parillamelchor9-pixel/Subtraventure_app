import 'support/completed_activity_fixture.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/place_value/place_value_blocks.dart';
import 'package:subraventure_app/games/place_value/place_value_lesson.dart';
import 'package:subraventure_app/games/place_value/place_value_screen.dart';

void main() {
  for (final size in [const Size(320, 568), const Size(390, 844)]) {
    testWidgets('All guided block groups stay above answers at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: PlaceValueScreen()));
      await completedActivityFixture(tester);
      await tester.pump();
      await tester.tap(find.byTooltip('simulate'));
      await tester.pump(const Duration(milliseconds: 200));
      final numbers = [47, 47, 63, 63, 52];
      for (var i = 0; i < numbers.length; i++) {
        final blocks = find.byType(PlaceValueBlock);
        expect(blocks, findsNWidgets(numbers[i] ~/ 10 + numbers[i] % 10));
        final answerTop = tester
            .getRect(
              find.byKey(
                ValueKey(
                  'answer:${placeValueLesson.simulate[i].options.first}',
                ),
              ),
            )
            .top;
        final rods = <Rect>[];
        for (final element in blocks.evaluate()) {
          final rect = tester.getRect(find.byWidget(element.widget));
          expect(rect.bottom, lessThan(answerTop));
          if ((element.widget as PlaceValueBlock).ten) rods.add(rect);
        }
        // Every tens rod belongs to one row, including the sixth rod in 63.
        for (final rod in rods) {
          expect(rod.top, closeTo(rods.first.top, 0.01));
        }
        await tester.tap(
          find.byKey(ValueKey('answer:${placeValueLesson.simulate[i].answer}')),
        );
        await tester.tap(find.byTooltip('Check'));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.byKey(const ValueKey('question-result-next')));
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await completedActivityFixture(tester);
    });
  }
}
