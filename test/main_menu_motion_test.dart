import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/main.dart';

Future<void> warmFrames(WidgetTester tester) async {
  final context = tester.element(find.byType(MainScreen));
  await tester.runAsync(
    () => Future.wait([
      for (var frame = 1; frame <= 8; frame++)
        precacheImage(
          ResizeImage(
            AssetImage(
              '${assets}wave_v2/frame_${frame.toString().padLeft(2, '0')}.png',
            ),
            width: 1100,
          ),
          context,
        ),
    ]),
  );
  await tester.pump();
}

String frameName(WidgetTester tester) =>
    ((tester.widget<Image>(find.byKey(const ValueKey('main-waving-kids'))).image
                    as ResizeImage)
                .imageProvider
            as AssetImage)
        .assetName;

void main() {
  testWidgets('Waving frames loop in a fixed box and pause in the background', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MainScreen()));
    expect(frameName(tester), endsWith('frame_02.png'));
    await warmFrames(tester);
    final box = tester.getRect(find.byKey(const ValueKey('main-waving-kids')));
    expect(frameName(tester), endsWith('frame_02.png'));
    await tester.pump(const Duration(milliseconds: 1050));
    expect(frameName(tester), endsWith('frame_02.png'));
    for (final frame in [3, 4, 3, 2]) {
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        frameName(tester),
        endsWith('frame_${frame.toString().padLeft(2, '0')}.png'),
      );
      expect(
        find.byKey(const ValueKey('main-girl-connected-arm')),
        frame == 3 ? findsOneWidget : findsNothing,
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('main-waving-kids'))),
        box,
      );
    }
    await tester.pump(const Duration(milliseconds: 600));
    expect(frameName(tester), endsWith('frame_02.png'));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    final paused = frameName(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(frameName(tester), paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400));
    expect(frameName(tester), isNot(paused));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Reduced motion keeps a still pose and neutral buttons', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MainScreen(),
        ),
      ),
    );
    await warmFrames(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(frameName(tester), endsWith('frame_04.png'));
    for (final label in ['Start', 'Settings', 'Exit']) {
      final transform = tester.widget<Transform>(
        find.byKey(ValueKey('main-button-motion-$label')),
      );
      expect(transform.transform.storage[0], 1);
      expect(transform.transform.storage[5], 1);
      expect(find.byTooltip(label).hitTestable(), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
