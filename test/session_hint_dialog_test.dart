import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/place_value/place_value_screen.dart';
import 'package:subraventure_app/games/regrouping/regrouping_screen.dart';
import 'package:subraventure_app/games/build_and_regroup_i/build_and_regroup_i_screen.dart'
    as s3;
import 'package:subraventure_app/games/build_and_regroup_ii/build_and_regroup_ii_screen.dart'
    as s4;
import 'package:subraventure_app/games/build_and_regroup_ii/session4_controller.dart';
import 'package:subraventure_app/games/build_and_regroup_ii/session4_progress.dart';
import 'package:subraventure_app/games/quick_subtract/quick_subtract_screen.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_screen.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_controller.dart';
import 'package:subraventure_app/games/practice_zone_ii/practice_zone_ii_screen.dart';
import 'package:subraventure_app/games/practice_zone_ii/practice_zone_ii_controller.dart';
import 'package:subraventure_app/games/story_solver/story_solver_screen.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/games/shared/session_hint_dialog.dart';
import 'package:subraventure_app/games/shared/session_layout.dart';

import 'support/practice_zone_i_preferences.dart';

void main() {
  for (var session = 1; session <= 8; session++) {
    testWidgets(
      'Session $session opens a readable hint in all four stages without grading',
      (tester) async {
        GameProgress.results.clear();
        ChangeNotifier? owned;
        late Widget screen;
        final preferences = MemoryPracticePreferences();
        switch (session) {
          case 1:
            screen = const PlaceValueScreen();
          case 2:
            screen = const RegroupingScreen();
          case 3:
            screen = const s3.BuildAndRegroupIScreen();
          case 4:
            final controller = Session4Controller(
              store: Session4ProgressStore(preferences: preferences),
            );
            await controller.initialize();
            owned = controller;
            screen = s4.BuildAndRegroupIIScreen(controller: controller);
          case 5:
            screen = const QuickSubtractScreen();
          case 6:
            final controller = PracticeZoneIController(
              preferences: preferences,
            );
            await controller.initialize();
            owned = controller;
            screen = PracticeZoneIScreen(controller: controller);
          case 7:
            final controller = PracticeZoneIIController(
              preferences: preferences,
            );
            await controller.initialize();
            owned = controller;
            screen = PracticeZoneIIScreen(controller: controller);
          default:
            screen = StorySolverScreen(preferences: preferences);
        }
        await tester.pumpWidget(MaterialApp(home: screen));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        final finder = find.byType(screen.runtimeType);
        final dynamic state = tester.state(finder);
        final dynamic model = owned ?? state;
        for (var stage = 0; stage < 4; stage++) {
          switch (session) {
            case 1:
              model.stage = PlaceValueStage.values[stage];
            case 2:
              model.stage = RegroupingStage.values[stage];
            case 3:
              model.stage = s3.BuildRegroupStage.values[stage];
            case 4:
              model.stage = s4.BuildRegroupStage.values[stage];
            case 5:
              model.stage = QuickStage.values[stage];
            case 6:
              model.stage = PracticeStage.values[stage];
            case 7:
              model.stage = PracticeIIStage.values[stage];
            default:
              model.stage = stage;
          }
          tester.element(finder).markNeedsBuild();
          await tester.pump();
          expect(find.byType(TeacherSpeechSurface), findsOneWidget);
          await tester.tap(find.byTooltip('Hint'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(
            find.byKey(const ValueKey('session-hint-dialog')),
            findsOneWidget,
          );
          final text = tester
              .widget<Text>(find.byKey(const ValueKey('session-hint-message')))
              .data!;
          expect(text.trim(), isNotEmpty);
          if (stage == 3 && [1, 7].contains(session)) {
            expect(text, contains('first'));
          }
          expect(GameProgress.results, isEmpty);
          final List attempts = session == 8 ? model.responses : model.attempts;
          expect(attempts, isEmpty);
          await tester.tap(find.byKey(const ValueKey('close-session-hint')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(
            find.byKey(const ValueKey('session-hint-dialog')),
            findsNothing,
          );
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox());
        owned?.dispose();
      },
    );
  }

  testWidgets(
    'Long hints with large text remain readable and closable on a small phone',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showSessionHint(
                context,
                message: List.filled(
                  12,
                  'Exchange one ten for ten ones. Subtract the ones, then subtract the tens.',
                ).join('\n\n'),
              ),
              child: const Text('Hint'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Hint'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const ValueKey('close-session-hint')).hitTestable(),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('close-session-hint')));
      await tester.pumpWidget(const SizedBox());
    },
  );
}
