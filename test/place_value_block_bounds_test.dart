import 'support/completed_activity_fixture.dart';
import 'support/place_value_drag.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/place_value/place_value_screen.dart';

void main() {
  for (final size in [const Size(320, 568), const Size(500, 800)]) {
    testWidgets('Placed blocks fit below headings for counts 1 to 9 at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: PlaceValueScreen()));
      await completedActivityFixture(tester);
      for (final stage in ['explore', 'play']) {
        await tester.tap(find.byTooltip(stage));
        await tester.pump(const Duration(milliseconds: 200));
        for (var count = 1; count <= 9; count++) {
          await dragPlaceValueBlock(tester, ten: true);
          await dragPlaceValueBlock(tester, ten: false);
          await tester.pump();
          for (final unit in ['ten', 'one']) {
            final area = tester
                .getRect(find.byKey(ValueKey('placed-$unit-area')))
                .inflate(.5);
            final blocks = <Rect>[];
            for (var i = 0; i < count; i++) {
              final block = tester.getRect(
                find.byKey(ValueKey('placed-$unit:$i')),
              );
              expect(
                area.contains(block.topLeft),
                isTrue,
                reason: '$stage $unit $count above content area',
              );
              expect(
                area.contains(block.bottomRight),
                isTrue,
                reason: '$stage $unit $count below content area',
              );
              for (final other in blocks) {
                expect(
                  block.overlaps(other),
                  isFalse,
                  reason: '$stage $unit blocks overlap',
                );
              }
              blocks.add(block);
            }
          }
          expect(tester.takeException(), isNull);
        }
        await dragPlaceValueBlock(tester, ten: false, returnToTray: true);
        await dragPlaceValueBlock(tester, ten: true, returnToTray: true);
        await tester.pump();
        expect(find.byKey(const ValueKey('placed-one:8')), findsNothing);
        expect(find.byKey(const ValueKey('placed-ten:8')), findsNothing);
      }
      await tester.pumpWidget(const SizedBox());
      await completedActivityFixture(tester);
    });
  }
}
