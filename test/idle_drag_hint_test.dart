import 'support/completed_activity_fixture.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/shared/idle_drag_hint.dart';
import 'package:subraventure_app/games/place_value/place_value_screen.dart';

void main() {
  testWidgets('Building 34 switches from tens to ones after three rods', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: PlaceValueScreen()));
    await completedActivityFixture(tester);
    await tester.tap(find.byTooltip('play'));
    await tester.pump();
    expect(
      tester.widget<IdleDragHint>(find.byType(IdleDragHint)).preferredData,
      10,
    );
    final rod = find.byKey(const ValueKey('source-ten:0'));
    final column = find.byKey(const ValueKey('tens-column'));
    for (var i = 0; i < 3; i++) {
      await tester.drag(rod, tester.getCenter(column) - tester.getCenter(rod));
      await tester.pump();
    }
    var hint = tester.widget<IdleDragHint>(find.byType(IdleDragHint));
    expect(hint.preferredData, 1);
    expect(hint.enabled, isTrue);
    final cube = find.byKey(const ValueKey('source-one:0'));
    final onesColumn = find.byKey(const ValueKey('ones-column'));
    for (var i = 0; i < 4; i++) {
      await tester.drag(
        cube,
        tester.getCenter(onesColumn) - tester.getCenter(cube),
      );
      await tester.pump();
    }
    hint = tester.widget<IdleDragHint>(find.byType(IdleDragHint));
    expect(hint.enabled, isFalse);
    await tester.pumpWidget(const SizedBox());
    await completedActivityFixture(tester);
  });

  testWidgets(
    'Hint switches to ones, stays small, and supports removal hints',
    (tester) async {
      Widget activity({int? data, Key? tapKey, bool enabled = true}) =>
          MaterialApp(
            home: Scaffold(
              body: IdleDragHint(
                preferredData: data,
                tapTargetKey: tapKey,
                enabled: enabled,
                child: Column(
                  children: [
                    const Draggable<int>(
                      data: 10,
                      feedback: Text('ten'),
                      child: SizedBox(width: 50, height: 80),
                    ),
                    const Draggable<int>(
                      data: 1,
                      feedback: Text('one'),
                      child: SizedBox(width: 50, height: 40),
                    ),
                    DragTarget<int>(
                      key: const ValueKey('tens-column'),
                      builder: (_, a, b) =>
                          const SizedBox(width: 100, height: 60),
                    ),
                    DragTarget<int>(
                      key: const ValueKey('ones-column'),
                      builder: (_, a, b) =>
                          const SizedBox(width: 100, height: 60),
                    ),
                    const SizedBox(
                      key: ValueKey('placed-ten:0'),
                      width: 50,
                      height: 80,
                    ),
                  ],
                ),
              ),
            ),
          );
      final hand = find.byKey(const ValueKey('idle-drag-hand'));
      await tester.pumpWidget(activity(data: 10));
      await completedActivityFixture(tester);
      await tester.pump(const Duration(seconds: 5));
      final tenPosition = tester.getTopLeft(hand);
      expect(tester.widget<Image>(hand).width, 32);
      expect(tester.widget<Image>(hand).height, 40);
      await tester.pumpWidget(activity(data: 1));
      await completedActivityFixture(tester);
      expect(hand, findsNothing);
      await tester.pump(const Duration(seconds: 5));
      expect(tester.getTopLeft(hand).dy, greaterThan(tenPosition.dy));
      await tester.pump(const Duration(milliseconds: 750));
      final onePathPosition = tester.getTopLeft(hand).dy;
      expect(onePathPosition, greaterThan(tenPosition.dy));
      await tester.pumpWidget(activity(tapKey: const ValueKey('placed-ten:0')));
      await completedActivityFixture(tester);
      await tester.pump(const Duration(seconds: 5));
      expect(hand, findsOneWidget);
      expect(tester.getTopLeft(hand).dy, greaterThan(onePathPosition));
      await tester.pumpWidget(activity(enabled: false));
      await completedActivityFixture(tester);
      await tester.pump(const Duration(seconds: 6));
      expect(hand, findsNothing);
      await tester.pumpWidget(const SizedBox());
      await completedActivityFixture(tester);
    },
  );

  testWidgets('Hand waits five seconds, resets on touch, and repeats', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: IdleDragHint(
            child: Column(
              children: [
                const Draggable<int>(
                  data: 10,
                  feedback: Text('rod'),
                  child: SizedBox(width: 50, height: 80),
                ),
                DragTarget<int>(
                  builder: (_, candidates, rejected) =>
                      const SizedBox(width: 100, height: 100),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await completedActivityFixture(tester);
    final hand = find.byKey(const ValueKey('idle-drag-hand'));
    await tester.pump(const Duration(seconds: 4));
    expect(hand, findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(hand, findsOneWidget);
    final touch = await tester.startGesture(const Offset(20, 20));
    await tester.pump();
    expect(hand, findsNothing);
    await tester.pump(const Duration(seconds: 6));
    expect(hand, findsNothing);
    await touch.up();
    await tester.pump(const Duration(seconds: 4));
    expect(hand, findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(hand, findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(hand, findsNothing);
    await tester.pump(const Duration(seconds: 3));
    expect(hand, findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await completedActivityFixture(tester);
    expect(tester.takeException(), isNull);
  });
}
