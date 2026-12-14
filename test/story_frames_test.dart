import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/games/story_solver/story_solver_art.dart';

Future<void> preload(WidgetTester tester, StoryArt art) async {
  await tester.pumpWidget(const MaterialApp(home: SizedBox()));
  final context = tester.element(find.byType(SizedBox).first);
  await tester.runAsync(
    () => Future.wait([
      for (var i = 0; i < art.count; i++)
        precacheImage(AssetImage(art.frame(i)), context),
    ]),
  );
}

String currentFrame(WidgetTester tester) =>
    (tester.widget<Image>(find.byKey(const ValueKey('story-frame-image'))).image
            as AssetImage)
        .assetName;

void main() {
  for (final section in {'Simulate': storyArt, 'Play': storyPlayArt}.entries) {
    for (var question = 0; question < section.value.length; question++) {
      final art = section.value[question];
      if (art.count == 0) continue;
      testWidgets(
        '${section.key} ${question + 1} displays every frame and loops',
        (tester) async {
          expect(art.loop, isTrue);
          for (var frame = 0; frame < art.count; frame++) {
            expect(File(art.frame(frame)).existsSync(), isTrue);
          }
          await preload(tester, art);
          await tester.pumpWidget(MaterialApp(home: StoryFrames(art: art)));
          await tester.pump();
          for (var step = 0; step < art.count * 2 + 1; step++) {
            expect(currentFrame(tester), art.frame(step % art.count));
            await tester.pump(Duration(milliseconds: art.frameTime));
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }

  testWidgets('Frames pause while backgrounded or hidden and reset on replay', (
    tester,
  ) async {
    final art = storyPlayArt.first;
    await preload(tester, art);
    Widget player({
      bool visible = true,
      int replay = 0,
      bool reduced = false,
    }) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: TickerMode(
          enabled: visible,
          child: StoryFrames(key: ValueKey(replay), art: art),
        ),
      ),
    );
    final tick = Duration(milliseconds: art.frameTime);
    await tester.pumpWidget(player());
    await tester.pump();
    await tester.pump(tick);
    expect(currentFrame(tester), art.frame(1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 5));
    expect(currentFrame(tester), art.frame(1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(tick);
    expect(currentFrame(tester), art.frame(2));
    await tester.pumpWidget(player(visible: false));
    await tester.pump(const Duration(seconds: 5));
    expect(currentFrame(tester), art.frame(2));
    await tester.pumpWidget(player());
    await tester.pump(tick);
    expect(currentFrame(tester), art.frame(3));
    await tester.pumpWidget(player(replay: 1));
    await tester.pump();
    expect(currentFrame(tester), art.frame(0));
    await tester.pump(tick);
    expect(currentFrame(tester), art.frame(1));
    await tester.pumpWidget(player(replay: 1, reduced: true));
    await tester.pump(const Duration(seconds: 5));
    expect(currentFrame(tester), art.frame(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(tick);
    expect(tester.takeException(), isNull);
  });
}
