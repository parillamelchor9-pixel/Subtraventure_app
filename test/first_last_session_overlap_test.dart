import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/place_value/place_value_screen.dart';
import 'package:subraventure_app/games/place_value/place_value_lesson.dart';
import 'package:subraventure_app/games/story_solver/story_solver_screen.dart';
import 'package:subraventure_app/games/story_solver/story_solver_lesson.dart';

import 'support/practice_zone_i_preferences.dart';
import 'session_ui_review_test.dart' show inspectRegion;

void main() {
  for (final config in [
    (const Size(320, 568), 1.0),
    (const Size(500, 800), 1.0),
    (const Size(844, 390), 1.0),
    (const Size(430, 932), 1.3),
  ]) {
    for (final session in [1, 8]) {
      testWidgets(
        'Session $session text stays separate at ${config.$1}, text ${config.$2}',
        (tester) async {
          tester.view.physicalSize = config.$1;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final Widget screen = session == 1
              ? const PlaceValueScreen()
              : StorySolverScreen(
                  preferences: MemoryPracticePreferences(),
                  freshStart: true,
                );
          await tester.pumpWidget(
            MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(config.$2)),
                child: child!,
              ),
              home: screen,
            ),
          );
          await tester.pump();
          final finder = find.byType(screen.runtimeType);
          final dynamic state = tester.state(finder);
          final issues = <String>[];
          for (var stage = 0; stage < 4; stage++) {
            final pages = stage == 0
                ? (session == 1
                      ? placeValueLesson.learn.length
                      : storySolverLesson.learn.length)
                : stage == 1
                ? (session == 1 ? 3 : 1)
                : 5;
            for (var page = 0; page < pages; page++) {
              if (session == 1) {
                state.stage = PlaceValueStage.values[stage];
                if (stage == 0) state.learnPage = page;
                if (stage == 1) state.buildPage = page;
                if (stage == 2) state.guidedPage = page;
                if (stage == 3) state.playPage = page;
              } else {
                state.stage = stage;
                if (stage == 0) state.page = page;
                if (stage == 2) state.guidedPage = page;
                if (stage == 3) state.playPage = page;
              }
              tester.element(finder).markNeedsBuild();
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 100));
              expect(tester.takeException(), isNull);
              issues.addAll(
                inspectRegion(
                  tester,
                  find.byType(Scaffold),
                  'session $session stage $stage page $page',
                ),
              );
            }
          }
          expect(issues, isEmpty, reason: issues.take(20).join('\n'));
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
