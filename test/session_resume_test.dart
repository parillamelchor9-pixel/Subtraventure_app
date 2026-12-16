import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/games/place_value/place_value_screen.dart';
import 'package:subraventure_app/games/regrouping/regrouping_screen.dart';
import 'package:subraventure_app/games/build_and_regroup_i/build_and_regroup_i_screen.dart'
    as b;
import 'package:subraventure_app/games/quick_subtract/quick_subtract_screen.dart';

void main() {
  for (final config in <(String, Widget, Object)>[
    ('place_value', const PlaceValueScreen(), PlaceValueStage.simulate),
    ('regrouping', const RegroupingScreen(), RegroupingStage.simulate),
    (
      'build_and_regroup_i',
      const b.BuildAndRegroupIScreen(),
      b.BuildRegroupStage.simulate,
    ),
    ('quick_subtract', const QuickSubtractScreen(), QuickStage.simulate),
  ]) {
    testWidgets('${config.$1} restores activity after leaving', (tester) async {
      GameProgress.results.clear();
      GameProgress.drafts.clear();
      await tester.pumpWidget(MaterialApp(home: config.$2));
      await tester.pump();
      dynamic state = tester.state(find.byType(config.$2.runtimeType));
      state.stage = config.$3;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(MaterialApp(home: config.$2));
      await tester.pump();
      state = tester.state(find.byType(config.$2.runtimeType));
      expect(state.stage, config.$3);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      GameProgress.drafts.clear();
    });
  }
}
