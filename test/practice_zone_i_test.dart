import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_controller.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_screen.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';

import 'support/practice_zone_i_preferences.dart';
import 'support/practice_zone_i_flow.dart';

void main() {
  for (final size in [const Size(320, 568), const Size(430, 932)]) {
    testWidgets(
      'Practice I assets, blocks, six-question keypad flow fit $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        GameProgress.results.clear();
        final c = PracticeZoneIController(
          preferences: MemoryPracticePreferences(),
        );
        await c.initialize();
        await tester.pumpWidget(
          MaterialApp(home: PracticeZoneIScreen(controller: c)),
        );
        expect(find.byKey(const ValueKey('practice-header')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('practice-learn-panel')),
          findsOneWidget,
        );
        await runPracticeZoneI(tester);
        await c.flush();
        c.dispose();
      },
    );
  }
}
