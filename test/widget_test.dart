import 'package:subraventure_app/player_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subraventure_app/main.dart';
import 'package:subraventure_app/games/shared/game_progress.dart';
import 'package:subraventure_app/achievement_screen.dart';
import 'package:subraventure_app/map_screen.dart';
import 'package:subraventure_app/games/shared/lesson_screen.dart';
import 'package:subraventure_app/app_settings.dart';

void main() {
  setUp(
    () => PlayerProfiles.current.value = const PlayerProfile(
      avatar: 'liam',
      age: 7,
    ),
  );
  tearDown(() => PlayerProfiles.current.value = null);
  testWidgets('Map achievement and settings icons open their UI', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MapScreen()));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('Sound')), findsOneWidget);
    expect(find.byKey(const ValueKey('Music')), findsOneWidget);
    expect(find.byKey(const ValueKey('Voice/Narration')), findsOneWidget);
    await tester.tap(find.byTooltip('Close settings'));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.tap(find.byKey(const ValueKey('open-achievements')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(AchievementScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Home and map share saved settings and cancel discards changes', (
    tester,
  ) async {
    AppSettings.save([.65, .65, .58]);
    addTearDown(() => AppSettings.save([.65, .65, .58]));
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    tester.widget<Slider>(find.byKey(const ValueKey('Music'))).onChanged!(.2);
    await tester.pump();
    await tester.tap(find.byTooltip('Save settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.tap(find.byTooltip('Start'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byKey(const ValueKey('open-map-settings')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      tester.widget<Slider>(find.byKey(const ValueKey('Music'))).value,
      .2,
    );
    tester
        .widget<Slider>(find.byKey(const ValueKey('Voice/Narration')))
        .onChanged!(.3);
    await tester.pump();
    await tester.tap(find.byTooltip('Save settings'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const ValueKey('open-map-settings')));
    await tester.pump(const Duration(milliseconds: 400));
    tester.widget<Slider>(find.byKey(const ValueKey('Music'))).onChanged!(.9);
    await tester.pump();
    await tester.tap(find.byTooltip('Close settings'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const ValueKey('map-back-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(
      tester.widget<Slider>(find.byKey(const ValueKey('Music'))).value,
      .2,
    );
    expect(
      tester
          .widget<Slider>(find.byKey(const ValueKey('Voice/Narration')))
          .value,
      .3,
    );
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(320, 568), const Size(844, 390)]) {
    testWidgets('Map settings controls stay tappable at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: MapScreen()));
      await tester.tap(find.byKey(const ValueKey('open-map-settings')));
      await tester.pump(const Duration(milliseconds: 400));
      for (final label in ['Sound', 'Music', 'Voice/Narration']) {
        final slider = find.byKey(ValueKey(label));
        expect(slider.hitTestable(), findsOneWidget);
        await tester.drag(slider, const Offset(-15, 0));
      }
      expect(find.byTooltip('Save settings').hitTestable(), findsOneWidget);
      await tester.tap(find.byTooltip('Save settings'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(Slider), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Completed achievements refresh and open at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      GameProgress.results.clear();
      addTearDown(GameProgress.results.clear);
      await tester.pumpWidget(const MaterialApp(home: AchievementScreen()));
      final badge = find.byKey(const ValueKey('achievement-place_value'));
      expect(tester.widget<GestureDetector>(badge).onTap, isNull);
      GameProgress.recordCompletion('place_value', const GameResult(5, 5, []));
      await tester.pump();
      expect(find.text('1 of 8 badges earned'), findsOneWidget);
      expect(tester.widget<GestureDetector>(badge).onTap, isNotNull);
      await tester.tap(badge);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(LessonScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Achievements use completion results for all eight badges', (
    tester,
  ) async {
    GameProgress.results.clear();
    addTearDown(GameProgress.results.clear);
    await tester.pumpWidget(const MaterialApp(home: AchievementScreen()));
    expect(
      find.bySemanticsLabel('Place Value achievement locked'),
      findsOneWidget,
    );
    expect(find.text('0 of 8 badges earned'), findsOneWidget);

    GameProgress.results['place_value'] = const GameResult(5, 5, []);
    await tester.pumpWidget(
      const MaterialApp(home: AchievementScreen(key: ValueKey('earned'))),
    );
    expect(
      find.bySemanticsLabel('Place Value achievement earned'),
      findsOneWidget,
    );
    expect(find.text('1 of 8 badges earned'), findsOneWidget);
  });
  testWidgets('Only completed sessions unlock the next map lesson', (
    tester,
  ) async {
    GameProgress.results.clear();
    addTearDown(GameProgress.results.clear);
    await tester.pumpWidget(
      const MaterialApp(home: MapScreen(unlockAllSessions: false)),
    );
    for (var i = 2; i <= 8; i++) {
      expect(find.byKey(ValueKey('session-lock-$i')), findsOneWidget);
      final node = tester.widget<GestureDetector>(
        find.byKey(ValueKey('map-session-$i')),
      );
      expect(node.onTap, isNull);
    }
    expect(
      tester
          .widget<GestureDetector>(find.byKey(const ValueKey('map-session-1')))
          .onTap,
      isNotNull,
    );
    // A later result cannot bypass an incomplete preceding session.
    GameProgress.results['regrouping'] = const GameResult(5, 5, []);
    await tester.pumpWidget(
      const MaterialApp(
        home: MapScreen(key: ValueKey('refresh-1'), unlockAllSessions: false),
      ),
    );
    expect(find.byKey(const ValueKey('session-lock-2')), findsOneWidget);
    GameProgress.results.remove('regrouping');
    GameProgress.results['place_value'] = const GameResult(5, 5, []);
    await tester.pumpWidget(
      const MaterialApp(
        home: MapScreen(key: ValueKey('refresh-2'), unlockAllSessions: false),
      ),
    );
    expect(find.byKey(const ValueKey('session-lock-2')), findsNothing);
    expect(
      tester
          .widget<GestureDetector>(find.byKey(const ValueKey('map-session-2')))
          .onTap,
      isNotNull,
    );
    expect(find.byKey(const ValueKey('session-lock-3')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final size in [
    const Size(360, 800),
    const Size(390, 844),
    const Size(430, 932),
  ]) {
    testWidgets('Main background fills $size and menu buttons align', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MyApp());
      final background = find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName.endsWith(
              'main_background.png',
            ),
      );
      expect(tester.getRect(background), Offset.zero & size);
      final start = tester.getRect(find.byTooltip('Start'));
      final settings = tester.getRect(find.byTooltip('Settings'));
      final exit = tester.getRect(find.byTooltip('Exit'));
      expect(start.width, closeTo(settings.width, settings.width * .03));
      expect(start.height, closeTo(settings.height, settings.height * .03));
      expect(start.width, closeTo(exit.width, exit.width * .03));
      expect(start.height, closeTo(exit.height, exit.height * .03));
      expect(start.center.dx, closeTo(size.width / 2, 0.01));
      expect(settings.center.dx, closeTo(start.center.dx, 0.01));
      expect(exit.center.dx, closeTo(start.center.dx, 0.01));
      expect(
        settings.top - start.bottom,
        closeTo(exit.top - settings.bottom, 4),
      );
    });
  }
  testWidgets('Start opens horizontal map at Place Value and returns home', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.byTooltip('Start'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(MapScreen), findsOneWidget);
    final map = find.byKey(const ValueKey('adventure-map'));
    final widget = tester.widget<SingleChildScrollView>(map);
    expect(widget.scrollDirection, Axis.horizontal);
    final controller = widget.controller!;
    expect(controller.offset, 0);
    expect(
      find.byKey(const ValueKey('map-session-1')).hitTestable(),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('map-session-2')).hitTestable(),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('map-svg-background')), findsOneWidget);
    await tester.drag(map, const Offset(-240, 0));
    await tester.pump(const Duration(milliseconds: 600));
    expect(controller.offset, greaterThan(0));
    final offset = controller.offset;
    await tester.drag(map, const Offset(160, 0));
    await tester.pump(const Duration(milliseconds: 600));
    expect(controller.offset, lessThan(offset));
    controller.jumpTo(0);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip('Place Value'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LessonScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Back to map'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const ValueKey('map-back-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byType(MapScreen), findsNothing);
    expect(find.byTooltip('Start'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Settings save and cancel', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byType(Slider), findsNWidgets(3));
    final sound = find.byKey(const ValueKey('Sound'));
    tester.widget<Slider>(sound).onChanged!(0.25);
    await tester.pump();
    await tester.tap(find.byTooltip('Save settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(tester.widget<Slider>(sound).value, 0.25);
    tester.widget<Slider>(sound).onChanged!(0.9);
    await tester.pump();
    await tester.tap(find.byTooltip('Close settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(tester.widget<Slider>(sound).value, 0.25);
    expect(tester.takeException(), isNull);
  });
}
