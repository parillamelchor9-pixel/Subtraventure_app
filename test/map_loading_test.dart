import 'package:subraventure_app/player_profile.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:subraventure_app/main.dart';
import 'package:subraventure_app/map_artwork.dart';
import 'package:subraventure_app/map_screen.dart';
import 'package:vector_graphics/vector_graphics.dart' as vector;

Future<ui.Image> rasterize(vector.PictureInfo picture) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(.25);
  canvas.drawPicture(picture.picture);
  final scaled = recorder.endRecording();
  final image = await scaled.toImage(768, 384);
  scaled.dispose();
  return image;
}

void main() {
  setUp(
    () => PlayerProfiles.current.value = const PlayerProfile(
      avatar: 'liam',
      age: 7,
    ),
  );
  tearDown(() => PlayerProfiles.current.value = null);
  testWidgets('Prepared map is visually identical and decoded once', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final prepared = await MapArtwork.prepare();
      expect(identical(prepared, await MapArtwork.prepare()), isTrue);
      final original = await vector.vg.loadPicture(
        SvgStringLoader(
          File('assets/images/map_screen/background.svg').readAsStringSync(),
        ),
        null,
      );
      expect(prepared.size, original.size);
      final before = await rasterize(original);
      final after = await rasterize(prepared);
      final beforeBytes = (await before.toByteData())!.buffer.asUint8List();
      final afterBytes = (await after.toByteData())!.buffer.asUint8List();
      var differences = 0;
      for (var i = 0; i < beforeBytes.length; i++) {
        if (beforeBytes[i] != afterBytes[i]) differences++;
      }
      before.dispose();
      after.dispose();
      original.picture.dispose();
      expect(
        differences,
        0,
        reason: 'Preparing the map must preserve every rendered pixel.',
      );
    });
  });

  testWidgets(
    'Warm map opens on the first frame without an entrance transition',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MyApp());
      final context = tester.element(find.byType(MainScreen));
      await tester.runAsync(() => preloadMapAssets(context));
      await tester.pump();
      await tester.tap(find.byTooltip('Start'));
      await tester.pump();
      expect(find.byType(MapScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey('map-session-1')).hitTestable(),
        findsOneWidget,
      );
      final background = find.byType(MapBackground);
      expect(
        find.descendant(of: background, matching: find.byType(CustomPaint)),
        findsOneWidget,
      );
      final route = ModalRoute.of(tester.element(find.byType(MapScreen)))!;
      expect(route.transitionDuration, Duration.zero);
      expect(route.reverseTransitionDuration, Duration.zero);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  test('Map icons retain enough decoded pixels for the device display', () {
    expect(mapImageCacheWidth(330, 844, 3), 544);
    expect(mapImageCacheWidth(330, 390, 3), 252);
    expect(mapImageCacheWidth(330, 844, 3), lessThan(1536));
  });
}
