import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/place_value/place_value_screen.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';

import 'support/completed_activity_fixture.dart';

void main() {
  for (final entry in {1: '5 tens', 2: '74', 3: '60'}.entries) {
    testWidgets('Play ${entry.key + 1} grades only the requested answer', (
      tester,
    ) async {
      GameProgress.results.clear();
      GameProgress.drafts.clear();
      await tester.pumpWidget(const MaterialApp(home: PlaceValueScreen()));
      await completedActivityFixture(tester);
      await tester.tap(find.byTooltip('play'));
      await tester.pump();
      final dynamic state = tester.state(find.byType(PlaceValueScreen));
      state.playPage = entry.key;
      tester.element(find.byType(PlaceValueScreen)).markNeedsBuild();
      await tester.pump();
      expect(find.byKey(const ValueKey('source-one:0')), findsNothing);
      await tester.tap(find.byKey(ValueKey('answer:${entry.value}')));
      await tester.pump();
      await tester.tap(find.byTooltip('Check'));
      await tester.pump();
      expect(state.playChecked, isTrue);
      expect(state.attempts.single.answer, entry.value);
      expect(state.score, 3);
      expect(state.playOnes, 0);
      await tester.pumpWidget(const SizedBox());
      GameProgress.drafts.clear();
    });
  }
}
