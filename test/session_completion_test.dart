import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/app_audio.dart';
import 'package:subraventure_app/games/game_catalog.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/games/shared/session_completion_screen.dart';

import 'support/fake_teacher_player.dart';

List<AnswerAttempt> perfectRun() => [
  for (final stage in ['simulate', 'play'])
    for (var i = 0; i < 5; i++) AnswerAttempt(stage, i, '12', true),
];

void main() {
  testWidgets(
    'Cheer plays once on completion and does not replay after review',
    (tester) async {
      final audio = AppAudio.instance;
      await audio.stop();
      final players = <FakeTeacherPlayer>[];
      AppAudio.playerFactory = () {
        final player = FakeTeacherPlayer();
        players.add(player);
        return player;
      };
      audio.selectScene(AppMusic.none);
      await audio.start();
      await tester.pumpWidget(
        MaterialApp(
          home: SessionCompletionScreen(
            sessionId: lessons.first.id,
            attempts: perfectRun(),
            beforeLeave: () async {},
          ),
        ),
      );
      await audio.flush();
      int cheers() => players
          .expand((p) => p.calls)
          .where((call) => call == 'play:${AppAudio.celebrationAsset}')
          .length;
      expect(cheers(), 1);
      await tester.pump(const Duration(milliseconds: 700));
      await tester.tap(find.byTooltip('Review answers'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await audio.flush();
      expect(players.single.calls.last, 'stop');
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await audio.flush();
      expect(cheers(), 1);
      await tester.pumpWidget(const SizedBox());
      await audio.stop();
      AppAudio.playerFactory = FakeTeacherPlayer.new;
    },
  );

  testWidgets(
    'Kids follow the supplied frames and reduced motion uses a still',
    (tester) async {
      Widget screen(bool reduced) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: SessionCompletionScreen(
            sessionId: lessons.first.id,
            attempts: perfectRun(),
            beforeLeave: () async {},
          ),
        ),
      );
      await tester.pumpWidget(screen(false));
      final context = tester.element(find.byType(SessionCompletionScreen));
      await tester.runAsync(
        () => Future.wait([
          for (final frame in [
            '01_eyes_open',
            '02_fists_lifting',
            '03_cheer',
            '04_eyes_reopening',
          ])
            precacheImage(
              ResizeImage(
                AssetImage(
                  'assets/images/UI_achievement/celebration_frames/$frame.png',
                ),
                width: 900,
              ),
              context,
            ),
        ]),
      );
      await tester.pump();
      String frameName() =>
          (tester
                      .widget<Image>(
                        find.byWidgetPredicate(
                          (widget) =>
                              widget is Image && widget.image is ResizeImage,
                        ),
                      )
                      .image
                  as ResizeImage)
              .imageProvider
              .toString();
      expect(frameName(), contains('01_eyes_open'));
      await tester.pump(const Duration(milliseconds: 180));
      expect(frameName(), contains('02_fists_lifting'));
      await tester.pump(const Duration(milliseconds: 120));
      expect(frameName(), contains('03_cheer'));
      await tester.pumpWidget(screen(true));
      await tester.pump(const Duration(seconds: 1));
      expect(frameName(), contains('03_cheer'));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Every session fits portrait, small phone and landscape', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    for (final size in [
      const Size(500, 800),
      const Size(320, 568),
      const Size(844, 390),
    ]) {
      tester.view.physicalSize = size;
      for (final lesson in lessons) {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                disableAnimations: true,
                textScaler: TextScaler.linear(1.3),
              ),
              child: SessionCompletionScreen(
                key: ValueKey('${lesson.id}$size'),
                sessionId: lesson.id,
                attempts: perfectRun(),
                beforeLeave: () async {},
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('30 / 30'), findsOneWidget);
        expect(find.byTooltip('Home'), findsOneWidget);
        expect(find.byTooltip('Review answers'), findsOneWidget);
        expect(
          find.byTooltip(
            lesson == lessons.last ? 'All sessions complete' : 'Next level',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull, reason: '${lesson.id} $size');
      }
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Review displays real attempts without changing earned progress',
    (tester) async {
      final attempts = [
        const AnswerAttempt('simulate', 0, 'wrong', false),
        ...perfectRun(),
      ];
      final before = Map.of(GameProgress.results);
      await tester.pumpWidget(
        MaterialApp(
          home: SessionCompletionScreen(
            sessionId: lessons.first.id,
            attempts: attempts,
            beforeLeave: () async {},
          ),
        ),
      );
      await tester.pump();
      expect(find.text('29 / 30'), findsOneWidget);
      await tester.tap(find.byTooltip('Review answers'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Your answers: wrong, 12'), findsOneWidget);
      expect(find.textContaining('Correct answer:'), findsOneWidget);
      expect(GameProgress.results, before);
      await tester.tap(find.byTooltip('Next answer'));
      await tester.pump();
      expect(find.text('Simulate • Question 2'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Home saves before returning to the root screen', (tester) async {
    var saved = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SessionCompletionScreen(
                  sessionId: lessons.first.id,
                  attempts: perfectRun(),
                  beforeLeave: () async {
                    saved = true;
                  },
                ),
              ),
            ),
            child: const Text('Open completion'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open completion'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byTooltip('Home'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(saved, isTrue);
    expect(find.text('Open completion'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
