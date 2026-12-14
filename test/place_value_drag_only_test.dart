import 'support/completed_activity_fixture.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/place_value/place_value_screen.dart';
import 'package:subraventure_app/games/shared/idle_drag_hint.dart';

import 'support/place_value_drag.dart';

void main() {
  for (final stage in ['explore', 'play']) {
    testWidgets(
      '$stage requires dragging and accepts extras back in the tray',
      (tester) async {
        await tester.pumpWidget(const MaterialApp(home: PlaceValueScreen()));
        await completedActivityFixture(tester);
        await tester.tap(find.byTooltip(stage));
        await tester.pump();
        for (final unit in ['ten', 'one']) {
          await tester.tap(find.byKey(ValueKey('source-$unit:0')));
        }
        await tester.pump();
        expect(find.byKey(const ValueKey('placed-ten:0')), findsNothing);
        expect(find.byKey(const ValueKey('placed-one:0')), findsNothing);

        for (final ten in [true, false]) {
          final unit = ten ? 'ten' : 'one';
          await dragPlaceValueBlock(tester, ten: ten);
          final placed = find.byKey(ValueKey('placed-$unit:0'));
          expect(placed, findsOneWidget);
          await tester.tap(placed);
          await tester.pump();
          expect(placed, findsOneWidget);
          final wrongColumn = find.byKey(
            ValueKey(ten ? 'ones-column' : 'tens-column'),
          );
          await tester.drag(
            placed,
            tester.getCenter(wrongColumn) - tester.getCenter(placed),
          );
          await tester.pump();
          expect(placed, findsOneWidget);
          expect(find.byKey(ValueKey('placed-$unit:1')), findsNothing);
          await dragPlaceValueBlock(tester, ten: ten, returnToTray: true);
          expect(placed, findsNothing);
        }

        // Wrong-type tray blocks and drops outside the board are rejected.
        final rod = find.byKey(const ValueKey('source-ten:0'));
        await tester.drag(
          rod,
          tester.getCenter(find.byKey(const ValueKey('ones-column'))) -
              tester.getCenter(rod),
        );
        await tester.pump();
        expect(find.byKey(const ValueKey('placed-ten:0')), findsNothing);
        await tester.drag(rod, const Offset(0, -300));
        await tester.pump();
        expect(find.byKey(const ValueKey('placed-ten:0')), findsNothing);

        for (var i = 0; i < 10; i++) {
          await dragPlaceValueBlock(tester, ten: true);
        }
        expect(find.byKey(const ValueKey('placed-ten:8')), findsOneWidget);
        expect(find.byKey(const ValueKey('placed-ten:9')), findsNothing);
        final hint = tester.widget<IdleDragHint>(find.byType(IdleDragHint));
        expect(hint.dragSourceKey, const ValueKey('placed-ten:0'));
        expect(hint.dragTargetKey, const ValueKey('return-ten-tray'));
        expect(hint.tapTargetKey, isNull);
        await dragPlaceValueBlock(tester, ten: true, returnToTray: true);
        expect(find.byKey(const ValueKey('placed-ten:8')), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await completedActivityFixture(tester);
      },
    );
  }
}
