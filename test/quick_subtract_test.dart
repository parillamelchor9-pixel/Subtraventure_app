import 'support/completed_activity_fixture.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/quick_subtract/quick_subtract_screen.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/games/quick_subtract/quick_subtract_explore_board.dart';
import 'package:subraventure_app/games/build_and_regroup_ii/session4_widgets.dart';

import 'support/quick_subtract_flow.dart';

void main() {
  for (final width in [260.0, 350.0, 500.0]) {
    testWidgets(
      'Explore aligns methods and exact block models at width $width',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: width,
                  child: const QuickSubtractExploreBoard(
                    methods: {0: false, 1: true},
                    onChoose: _ignore,
                  ),
                ),
              ),
            ),
          ),
        );
        await completedActivityFixture(tester);
        for (var card = 0; card < 2; card++) {
          final yes = find.byKey(ValueKey('method-$card-true'));
          final no = find.byKey(ValueKey('method-$card-false'));
          expect(tester.getCenter(yes).dy, tester.getCenter(no).dy);
          expect(tester.getRect(yes).right, lessThan(tester.getRect(no).left));
        }
        expect(find.text('6 tens = 60'), findsNWidgets(2));
        expect(find.text('4 ones = 4'), findsNWidgets(2));
        expect(find.text('5 tens = 50'), findsOneWidget);
        expect(find.text('14 ones = 14'), findsOneWidget);
        expect(find.byType(BaseTenRod), findsNWidgets(18));
        expect(find.byType(BaseTenCube), findsNWidgets(32));
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final size in [const Size(320, 568), const Size(430, 932)]) {
    testWidgets('Quick Subtract supplied assets and full flow fit $size', (
      tester,
    ) async {
      GameProgress.results.clear();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: QuickSubtractScreen()));
      await completedActivityFixture(tester);
      expect(find.byKey(const ValueKey('quick-learn-panel')), findsOneWidget);
      await runQuickSubtract(tester);
    });
  }
}

void _ignore(int card, bool regroup) {}
