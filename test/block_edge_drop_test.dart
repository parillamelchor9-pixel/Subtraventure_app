import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/place_value/place_value_screen.dart';

import 'support/completed_activity_fixture.dart';

void main() {
  for (final stage in ['explore', 'play']) {
    testWidgets('$stage accepts blocks near every tray corner', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: PlaceValueScreen()));
      await completedActivityFixture(tester);
      await tester.tap(find.byTooltip(stage));
      await tester.pump();
      for (final ten in [true, false]) {
        final unit = ten ? 'ten' : 'one';
        final target = tester
            .getRect(find.byKey(ValueKey(ten ? 'tens-column' : 'ones-column')))
            .deflate(4);
        final points = [
          target.topLeft,
          target.topRight,
          target.bottomLeft,
          target.bottomRight,
        ];
        for (var i = 0; i < points.length; i++) {
          final source = find.byKey(ValueKey('source-$unit:0'));
          final sourceRect = tester.getRect(source);
          final start = Offset(sourceRect.center.dx, sourceRect.bottom - 2);
          final gesture = await tester.startGesture(start);
          await gesture.moveBy(const Offset(0, -20));
          await tester.pump();
          await gesture.moveTo(points[i]);
          await tester.pump();
          await gesture.up();
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.byKey(ValueKey('placed-$unit:$i')), findsOneWidget);
        }
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await completedActivityFixture(tester);
    });
  }
}
