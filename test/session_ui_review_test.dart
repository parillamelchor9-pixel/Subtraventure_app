import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/game_catalog.dart';
import 'package:subraventure_app/games/shared/lesson_screen.dart';
import 'package:subraventure_app/games/shared/session_layout.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/games/regrouping/regrouping_screen.dart';
import 'package:subraventure_app/games/build_and_regroup_i/build_and_regroup_i_screen.dart'
    as s3;
import 'package:subraventure_app/games/build_and_regroup_ii/build_and_regroup_ii_screen.dart';
import 'package:subraventure_app/games/build_and_regroup_ii/session4_controller.dart';
import 'package:subraventure_app/games/build_and_regroup_ii/session4_progress.dart';
import 'package:subraventure_app/games/build_and_regroup_ii/session4_content.dart'
    as s4;
import 'package:subraventure_app/games/quick_subtract/quick_subtract_screen.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_screen.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_controller.dart';
import 'package:subraventure_app/games/practice_zone_i/practice_zone_i_widgets.dart'
    show PracticeNumberEntry;
import 'package:subraventure_app/games/practice_zone_ii/practice_zone_ii_screen.dart';
import 'package:subraventure_app/games/practice_zone_ii/practice_zone_ii_controller.dart';

import 'support/practice_zone_i_preferences.dart';

const _screenTypes = [
  RegroupingScreen,
  s3.BuildAndRegroupIScreen,
  BuildAndRegroupIIScreen,
  QuickSubtractScreen,
  PracticeZoneIScreen,
  PracticeZoneIIScreen,
];

bool _contains(Rect outer, Rect inner) =>
    outer.inflate(.75).contains(inner.topLeft) &&
    outer.inflate(.75).contains(inner.bottomRight);

List<String> inspectBoard(WidgetTester tester, String name) {
  return [
    ...inspectRegion(
      tester,
      find.byKey(const ValueKey('session-activity-board')),
      '$name board',
    ),
    ...inspectRegion(tester, find.byType(SessionSpeechBubble), '$name speech'),
  ];
}

List<String> inspectRegion(WidgetTester tester, Finder board, String name) {
  final issues = <String>[];
  final area = tester.getRect(board);
  final texts = find.descendant(of: board, matching: find.byType(RichText));
  final painted = <(String, Rect)>[];
  for (var i = 0; i < texts.evaluate().length; i++) {
    final finder = texts.at(i);
    final paragraph = tester.renderObject<RenderParagraph>(finder);
    if (!paragraph.hasSize || paragraph.size.isEmpty) continue;
    final label = paragraph.text
        .toPlainText()
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (label.isEmpty) continue;
    final plain = paragraph.text.toPlainText();
    // Whitespace at a wrapped line end has advance width but paints no glyph.
    final boxes = [
      for (final word in RegExp(r'\S+').allMatches(plain))
        ...paragraph.getBoxesForSelection(
          TextSelection(baseOffset: word.start, extentOffset: word.end),
        ),
    ];
    Rect? ink;
    for (final box in boxes) {
      final rect = Rect.fromPoints(
        paragraph.localToGlobal(Offset(box.left, box.top)),
        paragraph.localToGlobal(Offset(box.right, box.bottom)),
      );
      ink = ink == null ? rect : ink.expandToInclude(rect);
    }
    if (ink == null || ink.isEmpty) continue;
    if (!_contains(area, ink)) {
      issues.add('$name: "$label" crosses the activity bounds');
    }
    // Icon-font selection boxes include font-metric overhang; panel bounds
    // and collisions with neighboring text are checked for icons as well.
    final iconGlyph = plain.runes.every(
      (code) => code >= 0xe000 && code <= 0xf8ff,
    );
    if (!iconGlyph && !_contains(tester.getRect(finder), ink)) {
      issues.add('$name: "$label" overflows its text box');
    }
    final content = find.ancestor(
      of: finder,
      matching: find.byKey(const ValueKey('lesson-panel-content')),
    );
    if (content.evaluate().isNotEmpty &&
        !_contains(tester.getRect(content.first), ink)) {
      issues.add('$name: "$label" crosses the panel content inset');
    }
    for (final other in painted) {
      final overlap = ink.intersect(other.$2);
      if (overlap.width > .9 && overlap.height > .9) {
        issues.add('$name: "$label" overlaps "${other.$1}"');
      }
    }
    painted.add((label, ink));
  }
  return issues;
}

/// Visits every discussion/question, plus workspace and feedback states.
Future<List<String>> reviewSessions(
  WidgetTester tester,
  Size size, {
  String? exportDirectory,
  double textScale = 1,
  Iterable<int> sessionNumbers = const [2, 3, 4, 5, 6, 7],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  final issues = <String>[];
  final visited = <String>[];
  if (exportDirectory != null) {
    Directory(exportDirectory).createSync(recursive: true);
  }
  for (final session in sessionNumbers) {
    ChangeNotifier? owned;
    Widget home = LessonScreen(lesson: lessons[session - 1]);
    if (session == 4) {
      final controller = Session4Controller(
        store: Session4ProgressStore(preferences: MemoryPracticePreferences()),
      );
      await controller.initialize();
      owned = controller;
      home = BuildAndRegroupIIScreen(controller: controller);
    } else if (session == 6) {
      final controller = PracticeZoneIController(
        preferences: MemoryPracticePreferences(),
      );
      await controller.initialize();
      owned = controller;
      home = PracticeZoneIScreen(controller: controller);
    } else if (session == 7) {
      final controller = PracticeZoneIIController(
        preferences: MemoryPracticePreferences(),
      );
      await controller.initialize();
      owned = controller;
      home = PracticeZoneIIScreen(controller: controller);
    }
    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: home,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    final screen = find.byType(_screenTypes[session - 2]);
    final dynamic state = tester.state(screen);
    final dynamic model = [4, 6, 7].contains(session) ? state.c : state;
    Future<void> inspect(String label, {bool capture = false}) async {
      visited.add(label);
      tester.element(screen).markNeedsBuild();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      Object? error;
      while ((error = tester.takeException()) != null) {
        issues.add('$label: $error');
      }
      final completing = find
          .byKey(const ValueKey('completion-score'))
          .evaluate()
          .isNotEmpty;
      if (!completing) issues.addAll(inspectBoard(tester, label));
      final scoreArea = session == 2 || session == 3
          ? find.byKey(
              ValueKey(
                session == 2
                    ? 'regrouping-score-badge'
                    : 'build-regroup-score-badge',
              ),
            )
          : find.byKey(const ValueKey('session-score-area'));
      issues.addAll(
        inspectRegion(
          tester,
          completing
              ? find.byKey(const ValueKey('completion-score'))
              : scoreArea,
          '$label score',
        ),
      );
      if (find.byType(PracticeNumberEntry).evaluate().isNotEmpty) {
        final panel = tester.getRect(find.byType(SessionPanel));
        final slot = tester.getRect(
          find.byKey(const ValueKey('session-activity-board')),
        );
        if (panel.width < slot.width * .9) {
          issues.add(
            '$label: keypad board is too narrow for the activity area',
          );
        }
      }
      if (capture && exportDirectory != null) {
        final context = tester.element(screen);
        final providers = tester
            .widgetList<Image>(find.byType(Image))
            .map((image) => image.image)
            .toList();
        await tester.runAsync(
          () => Future.wait([
            for (final provider in providers) precacheImage(provider, context),
          ]),
        );
        await tester.pump();
        final boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage();
          final data = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          File('$exportDirectory/$label.png')
              .writeAsBytesSync(data.buffer.asUint8List());
          image.dispose();
        });
      }
    }

    for (var stage = 0; stage < 5; stage++) {
      model.stage = switch (session) {
        2 => RegroupingStage.values[stage],
        3 => s3.BuildRegroupStage.values[stage],
        4 => s4.BuildRegroupStage.values[stage],
        5 => QuickStage.values[stage],
        6 => PracticeStage.values[stage],
        _ => PracticeIIStage.values[stage],
      };
      if (stage == 4) {
        model.attempts.clear();
        for (final phase in ['simulate', 'play']) {
          for (var q = 0; q < 5; q++) {
            model.attempts.add(
              AnswerAttempt(
                phase,
                q,
                'review',
                true,
                mistakes: 0,
                earnedStars: 3,
              ),
            );
          }
        }
      }
      final count = stage == 4
          ? 1
          : stage == 0
          ? [5, 4, s4.session4LearnPrompts.length, 4, 2, 4][session - 2]
          : stage == 1
          ? (session == 4 ? 5 : 1)
          : (model.questions as List).length;
      for (var page = 0; page < count; page++) {
        if (stage == 0) {
          if (session == 5) {
            model.page = page;
          } else {
            model.learnPage = page;
          }
        }
        if (stage == 1 && session == 4) model.exploreStep = page;
        if (stage >= 2) {
          if ([2, 3, 4].contains(session)) {
            model.guidedPage = page;
            model.playPage = page;
          } else if (session == 5) {
            model.index = page;
          } else {
            model.questionIndex = page;
          }
        }
        if ([6, 7].contains(session)) model.feedback = '';
        final label =
            's${session}_${['learn', 'explore', 'simulate', 'play', 'complete'][stage]}_${page + 1}';
        await inspect(
          label,
          capture: page == 0 || (session == 6 && stage == 2),
        );
        if (stage == 3 && [6, 7].contains(session)) {
          model.digits[0] = '9';
          model.digits[1] = '8';
          await inspect('${label}_filled', capture: page == count - 1);
          model.digits[0] = '';
          model.digits[1] = '';
        }
        if ((stage == 2 || stage == 3) && [6, 7].contains(session)) {
          model.feedback = model.question.explanation;
          await inspect('${label}_feedback');
        }
      }
      if (session == 6 && stage == 1) {
        for (var card = 0; card < 3; card++) {
          model.selectedCard = card;
          model.workspaceOpen = true;
          tester.element(screen).markNeedsBuild();
          await tester.pump();
          final blocks = find.byKey(
            const ValueKey('practice-workspace-blocks'),
          );
          if (blocks.evaluate().isNotEmpty) {
            await tester.tap(blocks);
            await tester.pump();
          }
          await inspect('s6_workspace_$card', capture: true);
          if (card == 0) {
            await tester.tap(find.byKey(const ValueKey('practice-place-0')));
            await inspect('s6_workspace_keypad', capture: true);
          }
        }
        model.workspaceOpen = false;
      }
      if ([2, 3].contains(session) && stage == 1) {
        model.exchanged = true;
        model.exchangedRod = 0;
        await inspect('s${session}_explore_exchanged', capture: true);
        model.removedCubes.addAll(
          List.generate(session == 2 ? 7 : 8, (i) => i),
        );
        await inspect('s${session}_explore_remaining', capture: true);
        model.counted = true;
        await inspect('s${session}_explore_checked', capture: true);
      }
      if (session == 4 && stage == 1) {
        model.exchangedRod = 0;
        model.removedOnes.addAll(List.generate(8, (i) => i));
        model.removedTen = 1;
        await inspect('s4_explore_remaining', capture: true);
        model.counted = true;
        await inspect('s4_explore_checked', capture: true);
      }
      if (session == 7 && stage == 1) {
        model.identifiedError = true;
        model.correctionShown = true;
        await inspect('s7_explore_correction', capture: true);
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
    owned?.dispose();
  }
  if (exportDirectory != null) {
    File('$exportDirectory/review.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert({
        'viewport': [size.width, size.height],
        'textScale': textScale,
        'checkedStates': visited.length,
        'states': visited,
        'issues': issues,
      }),
    );
  }
  return issues;
}

void main() {
  for (final (size, scale) in [
    (const Size(320, 568), 1.0),
    (const Size(500, 800), 1.0),
    (const Size(844, 390), 1.0),
    (const Size(430, 932), 1.3),
  ]) {
    testWidgets(
      'Sessions 2–7 keep every question inside its panel at $size, text $scale',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final issues = await reviewSessions(tester, size, textScale: scale);
        expect(issues, isEmpty, reason: issues.take(30).join('\n'));
      },
    );
  }
}
