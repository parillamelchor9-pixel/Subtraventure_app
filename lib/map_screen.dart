import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'achievement_screen.dart';
import 'app_settings.dart';
import 'app_audio.dart';
import 'map_artwork.dart';
import 'map_adventure_button.dart';
import 'settings_panel.dart';
import 'games/game_catalog.dart';
import 'games/shared/game_progress.dart';
import 'games/shared/lesson_definition.dart';
import 'games/shared/lesson_screen.dart';

const _mapAssets = 'assets/images/map_screen/';
const mapWorld = Size(3072, 1536);

/// Coordinates use the original SVG canvas, not phone pixels.
class MapStop {
  const MapStop(
    this.name,
    this.asset,
    this.center,
    this.width,
    this.height,
    this.description,
    this.color,
  );
  final String name, asset, description;
  final Offset center;
  final double width, height;
  final Color color;
}

/// Programmer guide order, from the leftmost island to the rightmost.
const mapStops = [
  MapStop(
    'Place Value',
    'place_value_element.png',
    Offset(300, 1010),
    330,
    220,
    'Recognize and build two-digit numbers using tens and ones.',
    Color(0xff008cdb),
  ),
  MapStop(
    'Regrouping',
    'regrouping_element.png',
    Offset(520, 450),
    330,
    220,
    'Exchange one ten for ten ones without changing the total.',
    Color(0xffef8300),
  ),
  MapStop(
    'Build & Regroup I',
    'build&regrouping1_element.png',
    Offset(975, 980),
    330,
    220,
    'Subtract a one-digit number from a two-digit number with regrouping.',
    Color(0xff942bd3),
  ),
  MapStop(
    'Build & Regroup II',
    'build&regrouping2_element.png',
    Offset(1345, 600),
    330,
    220,
    'Subtract two-digit numbers with aligned tens and ones.',
    Color(0xff7042bf),
  ),
  MapStop(
    'Quick Subtract',
    'quick_subtract_element.png',
    Offset(1740, 990),
    300,
    300,
    'Choose when to regroup and solve mixed subtraction challenges.',
    Color(0xffe73838),
  ),
  MapStop(
    'Practice Zone I',
    'practice_zone1_element.png',
    Offset(2185, 605),
    300,
    300,
    'Guided mixed subtraction practice with optional explanations.',
    Color(0xff4f9e1c),
  ),
  MapStop(
    'Practice Zone II',
    'practice_zone2_element.png',
    Offset(2600, 995),
    300,
    300,
    'Independent practice, missing numbers, and checking mistakes.',
    Color(0xff357324),
  ),
  MapStop(
    'Story Solver',
    'story_solver_element.png',
    Offset(2905, 505),
    310,
    207,
    'Solve everyday subtraction stories and include the correct unit.',
    Color(0xff1760ba),
  ),
];

/// Decode only the pixels that can actually be displayed on this device.
int mapImageCacheWidth(double width, double screenHeight, double pixelRatio) =>
    math.max(1, (width * screenHeight / mapWorld.height * pixelRatio).ceil());

Future<void> preloadMapAssets(BuildContext context) async {
  final media = MediaQuery.of(context);
  final providers = [
    for (final stop in mapStops)
      ResizeImage.resizeIfNeeded(
        mapImageCacheWidth(
          stop.width,
          media.size.height,
          media.devicePixelRatio,
        ),
        null,
        AssetImage('$_mapAssets${stop.asset}'),
      ),
    for (final icon in ['back_button', 'achievement_icon', 'setting_icon'])
      ResizeImage.resizeIfNeeded(
        (74 * media.devicePixelRatio).ceil(),
        null,
        AssetImage('${_mapAssets}icons/$icon.png'),
      ),
    for (final file in ['start_adventure.png', 'continue_button.png'])
      ResizeImage.resizeIfNeeded(
        mapAdventureImageCacheWidth(media.size, media.devicePixelRatio),
        null,
        AssetImage('$_mapAssets$file'),
      ),
  ];
  await Future.wait([
    MapArtwork.prepare().then<void>((_) {}).catchError((Object error) {
      debugPrint('Could not prepare map artwork: $error');
    }),
    for (final provider in [
      ...providers.take(2),
      ...providers.skip(mapStops.length),
    ])
      precacheImage(provider, context, onError: (error, stack) {}),
  ]);
  for (final provider in providers.skip(2).take(mapStops.length - 2)) {
    if (!context.mounted) return;
    await precacheImage(provider, context, onError: (error, stack) {});
  }
}

class MapScreen extends StatefulWidget {
  const MapScreen({
    super.key,
    this.narrationVolume = 0.58,
    this.unlockAllSessions = false,
  });
  final double narrationVolume;

  /// UI review access does not award stars or mark lessons completed.
  final bool unlockAllSessions;
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen>
    with SingleTickerProviderStateMixin {
  // Saved lesson progress determines the opening position, not an old swipe.
  final _scroll = ScrollController(keepScrollOffset: false);
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  );
  int _visibleStop = 0;
  double _scale = 1, _viewWidth = 0;
  late List<double> _mapSettings;
  bool _launching = false;

  int get _adventureSessionIndex {
    final next = lessons.indexWhere(
      (lesson) => !GameProgress.results.containsKey(lesson.id),
    );
    return next < 0 ? lessons.length - 1 : next;
  }

  bool get _adventureComplete =>
      lessons.every((lesson) => GameProgress.results.containsKey(lesson.id));

  @override
  void initState() {
    super.initState();
    _mapSettings = List.of(AppSettings.values);
    if (widget.narrationVolume != 0.58) {
      _mapSettings[2] = widget.narrationVolume;
    }
    _scroll.addListener(_updateVisibleStop);
    GameProgress.changes.addListener(_refreshProgress);
    _focusAdventureSession();
  }

  void _refreshProgress() {
    if (mounted) {
      setState(() {});
      _focusAdventureSession();
    }
  }

  void _focusAdventureSession() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final focusIndex = widget.unlockAllSessions
          ? mapStops.length - 1
          : _adventureSessionIndex;
      if (!mounted || !_scroll.hasClients || focusIndex == 0) {
        return;
      }
      final center = mapStops[focusIndex].center.dx * _scale;
      final offset = (center - _viewWidth / 2).clamp(
        0.0,
        _scroll.position.maxScrollExtent,
      );
      _scroll.jumpTo(offset);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _animation.stop();
      _animation.value = 0;
    } else if (!_animation.isAnimating) {
      _animation.repeat();
    }
  }

  void _updateVisibleStop() {
    if (!_scroll.hasClients) return;
    final center = (_scroll.offset + _viewWidth / 2) / _scale;
    var closest = 0;
    for (var i = 1; i < mapStops.length; i++) {
      if ((mapStops[i].center.dx - center).abs() <
          (mapStops[closest].center.dx - center).abs()) {
        closest = i;
      }
    }
    if (_visibleStop != closest) setState(() => _visibleStop = closest);
  }

  @override
  void dispose() {
    GameProgress.changes.removeListener(_refreshProgress);
    _animation.dispose();
    _scroll.removeListener(_updateVisibleStop);
    _scroll.dispose();
    super.dispose();
  }

  int get _unlockedCount {
    if (widget.unlockAllSessions) return lessons.length;
    var count = 1;
    while (count < lessons.length &&
        GameProgress.results.containsKey(lessons[count - 1].id)) {
      count++;
    }
    return count;
  }

  Future<void> _launch(LessonDefinition lesson) async {
    final index = lessons.indexOf(lesson);
    if (_launching || index < 0 || index >= _unlockedCount) return;
    setState(() => _launching = true);
    AppAudio.instance.click();
    try {
      await AppAudio.instance.silenceMusic();
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/lesson'),
          builder: (_) =>
              LessonScreen(lesson: lesson, narrationVolume: _mapSettings[2]),
        ),
      );
    } finally {
      if (mounted) {
        // Next Level replaces the lesson route and completes its old push
        // future while another lesson is still open.
        if (ModalRoute.of(context)?.isCurrent == true) {
          AppAudio.instance.selectScene(AppMusic.map);
        }
        setState(() => _launching = false);
      }
    }
  }

  Future<void> _showSettings() async {
    final draft = List<double>.of(_mapSettings);
    final saved = await showDialog<List<double>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430, maxHeight: 760),
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: 941,
                height: 1672,
                child: SettingsPanel(
                  values: draft,
                  onChanged: (index, value) =>
                      setDialogState(() => draft[index] = value),
                  onClose: () => Navigator.pop(dialogContext),
                  onSave: () =>
                      Navigator.pop(dialogContext, List<double>.of(draft)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    AppAudio.instance.clearPreview();
    if (saved != null && mounted) {
      AppSettings.save(saved);
      setState(() => _mapSettings = saved);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Settings saved')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff5dc9df),
    body: SizedBox.expand(
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Fill the phone height and reveal the full landscape by sideways swiping.
          _scale = constraints.maxHeight / mapWorld.height;
          _viewWidth = constraints.maxWidth;
          final width = math.max(constraints.maxWidth, mapWorld.width * _scale);
          return Stack(
            children: [
              Listener(
                onPointerSignal: (event) {
                  if (event is! PointerScrollEvent || !_scroll.hasClients) {
                    return;
                  }
                  GestureBinding.instance.pointerSignalResolver.register(
                    event,
                    (_) {
                      final delta = event.scrollDelta.dx != 0
                          ? event.scrollDelta.dx
                          : event.scrollDelta.dy;
                      _scroll.jumpTo(
                        (_scroll.offset + delta).clamp(
                          0.0,
                          _scroll.position.maxScrollExtent,
                        ),
                      );
                    },
                  );
                },
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(
                    dragDevices: {
                      PointerDeviceKind.touch,
                      PointerDeviceKind.mouse,
                      PointerDeviceKind.trackpad,
                      PointerDeviceKind.stylus,
                    },
                  ),
                  child: SingleChildScrollView(
                    key: const ValueKey('adventure-map'),
                    controller: _scroll,
                    scrollDirection: Axis.horizontal,
                    physics: const ClampingScrollPhysics(),
                    child: SizedBox(
                      width: width,
                      height: constraints.maxHeight,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                          width: mapWorld.width * _scale,
                          height: constraints.maxHeight,
                          child: FittedBox(
                            fit: BoxFit.contain,
                            child: SizedBox(
                              width: mapWorld.width,
                              height: mapWorld.height,
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: RepaintBoundary(
                                      child: const MapBackground(
                                        key: ValueKey('map-svg-background'),
                                      ),
                                    ),
                                  ),
                                  Positioned.fill(
                                    child: IgnorePointer(
                                      child: CustomPaint(
                                        painter: _TrailPainter(
                                          _animation,
                                          _unlockedCount - 1,
                                        ),
                                      ),
                                    ),
                                  ),
                                  for (var i = 0; i < mapStops.length; i++)
                                    _node(i),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 12,
                top: 12 + MediaQuery.paddingOf(context).top,
                child: Tooltip(
                  message: 'Back to home',
                  child: GestureDetector(
                    key: const ValueKey('map-back-button'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(context).maybePop(),
                    child: SizedBox(
                      width: 74,
                      height: 74,
                      child: Center(
                        child: Image.asset(
                          '${_mapAssets}icons/back_button.png',
                          cacheWidth:
                              (74 * MediaQuery.devicePixelRatioOf(context))
                                  .ceil(),
                          width: 54,
                          height: 54,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 12,
                top: 12 + MediaQuery.paddingOf(context).top,
                child: Semantics(
                  button: true,
                  label: 'Open achievements',
                  child: Tooltip(
                    message: 'Achievements',
                    child: InkWell(
                      key: const ValueKey('open-achievements'),
                      borderRadius: BorderRadius.circular(22),
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            settings: const RouteSettings(
                              name: '/achievements',
                            ),
                            builder: (_) => const AchievementScreen(),
                          ),
                        );
                        if (mounted) setState(() {});
                      },
                      child: SizedBox(
                        width: 74,
                        height: 74,
                        child: Image.asset(
                          '${_mapAssets}icons/achievement_icon.png',
                          cacheWidth:
                              (74 * MediaQuery.devicePixelRatioOf(context))
                                  .ceil(),
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 12,
                top: 98 + MediaQuery.paddingOf(context).top,
                child: Semantics(
                  button: true,
                  label: 'Open settings',
                  child: Tooltip(
                    message: 'Settings',
                    child: InkWell(
                      key: const ValueKey('open-map-settings'),
                      borderRadius: BorderRadius.circular(22),
                      onTap: _showSettings,
                      child: SizedBox(
                        width: 74,
                        height: 74,
                        child: Image.asset(
                          '${_mapAssets}icons/setting_icon.png',
                          cacheWidth:
                              (74 * MediaQuery.devicePixelRatioOf(context))
                                  .ceil(),
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom:
                    MediaQuery.paddingOf(context).bottom +
                    (constraints.maxHeight < 500 ? 12 : 24),
                child: Center(
                  child: SizedBox(
                    width: mapAdventureButtonWidth(constraints.biggest),
                    child: MapAdventureButton(
                      key: const ValueKey('map-adventure-cta'),
                      continueAdventure: _adventureSessionIndex > 0,
                      sessionNumber: _adventureSessionIndex + 1,
                      sessionTitle: lessons[_adventureSessionIndex].title,
                      complete: _adventureComplete,
                      enabled: !_launching,
                      onPressed: () => _launch(lessons[_adventureSessionIndex]),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget _node(int index) {
    final stop = mapStops[index];
    final locked = index >= _unlockedCount;
    return Positioned(
      left: stop.center.dx - stop.width / 2,
      top: stop.center.dy - stop.height / 2,
      width: stop.width,
      height: stop.height,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) => Transform.translate(
          offset: Offset(
            0,
            (locked || MediaQuery.of(context).disableAnimations)
                ? 0
                : math.sin(_animation.value * math.pi * 4 + index) * 7,
          ),
          child: child,
        ),
        child: Semantics(
          button: true,
          enabled: !locked,
          label:
              'Session ${index + 1}: ${stop.name}${locked ? ', locked' : ''}',
          child: Tooltip(
            message: locked
                ? 'Complete ${mapStops[index - 1].name} to unlock'
                : stop.name,
            child: GestureDetector(
              key: ValueKey('map-session-${index + 1}'),
              behavior: HitTestBehavior.opaque,
              onTap: locked ? null : () => _launch(lessons[index]),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _SessionSparklesPainter(
                          _animation,
                          index,
                          stop.color,
                          locked || MediaQuery.of(context).disableAnimations,
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Opacity(
                      opacity: locked ? .55 : 1,
                      child: Image.asset(
                        '$_mapAssets${stop.asset}',
                        cacheWidth: mapImageCacheWidth(
                          stop.width,
                          _scale * mapWorld.height,
                          MediaQuery.devicePixelRatioOf(context),
                        ),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  if (locked)
                    Center(
                      child: SizedBox(
                        key: ValueKey('session-lock-${index + 1}'),
                        width: 104,
                        height: 112,
                        child: CustomPaint(
                          painter: _LiquidLockPainter(
                            _animation,
                            MediaQuery.of(context).disableAnimations,
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.lock_rounded,
                              color: Colors.white,
                              size: 56,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rounded stepping stones, with a warm light travelling between the islands.
class _TrailPainter extends CustomPainter {
  _TrailPainter(this.animation, this.unlockedConnections)
    : super(repaint: animation);
  final int unlockedConnections;
  final Animation<double> animation;

  static final _stones = _makeStones();

  static List<({Offset center, double progress, int connection})>
  _makeStones() {
    // Trace the actual road centres and bridges in background.svg.
    // Coordinates below are on a half-size (1536 x 768) tracing canvas.
    final path = Path()
      ..moveTo(mapStops.first.center.dx, mapStops.first.center.dy);
    final connectionEnds = <double>[];
    void road(double x1, double y1, double x2, double y2, double x, double y) {
      path.cubicTo(x1 * 2, y1 * 2, x2 * 2, y2 * 2, x * 2, y * 2);
      if (mapStops.skip(1).any((stop) => stop.center == Offset(x * 2, y * 2))) {
        connectionEnds.add(path.computeMetrics().first.length);
      }
    }

    // Place Value -> Regrouping, crossing the first wooden bridge.
    road(210, 510, 241, 455, 221, 408);
    road(213, 390, 163, 354, 151, 342);
    road(166, 303, 175, 278, 207, 277);
    road(232, 271, 247, 252, 260, 225);
    // Regrouping -> Build & Regroup I, around the rice field.
    road(307, 237, 355, 275, 374, 318);
    road(410, 390, 388, 453, 398, 502);
    road(406, 552, 451, 557, 496, 547);
    road(529, 540, 550, 528, 548, 515);
    road(535, 502, 512, 495, 487.5, 490);
    // Build & Regroup I -> II, up the road beside the upper island.
    road(518, 469, 554, 455, 571, 422);
    road(588, 390, 580, 354, 605, 337);
    road(623, 325, 650, 313, 672.5, 300);
    // Build & Regroup II -> Quick Subtract, around the village houses.
    road(706, 302, 749, 318, 767, 355);
    road(787, 398, 779, 443, 810, 455);
    road(833, 464, 855, 465, 870, 495);
    // Quick Subtract -> Practice Zone I, following the uphill bend.
    road(910, 523, 950, 539, 963, 509);
    road(976, 477, 953, 454, 977, 414);
    road(1005, 365, 1004, 317, 1045, 294);
    road(1064, 284, 1081, 292, 1092.5, 302.5);
    // Practice Zone I -> II, down the right-hand winding road.
    road(1136, 303, 1175, 316, 1199, 353);
    road(1229, 391, 1203, 433, 1237, 449);
    road(1259, 461, 1287, 469, 1300, 497.5);
    // Practice Zone II -> Story Solver, up the final bend.
    road(1350, 526, 1402, 535, 1398, 492);
    road(1393, 465, 1381, 449, 1388, 412);
    road(1396, 377, 1376, 340, 1384, 307);
    road(1391, 277, 1428, 270, 1452.5, 252.5);
    final metric = path.computeMetrics().first;
    final stones = <({Offset center, double progress, int connection})>[];
    for (double d = 0; d < metric.length; d += 66) {
      final center = metric.getTangentForOffset(d)!.position;
      // Keep the artwork and its label clear of the stepping stones.
      final underIsland = mapStops.any((stop) {
        final dx = (center.dx - stop.center.dx) / (stop.width * .56);
        final dy = (center.dy - stop.center.dy) / (stop.height * .58);
        return dx * dx + dy * dy < 1;
      });
      if (!underIsland) {
        stones.add((
          center: center,
          progress: d / metric.length,
          connection: connectionEnds.indexWhere((end) => d <= end),
        ));
      }
    }
    return stones;
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < _stones.length; i++) {
      final stone = _stones[i];
      // Three staggered waves make even the far end of the map feel alive.
      final phase = (stone.progress * 3 - animation.value + 1) % 1;
      final distance = math.min(phase, 1 - phase);
      final light =
          stone.connection >= 0 && stone.connection < unlockedConnections
          ? math.pow(math.max(0.0, 1 - distance / .12), 2).toDouble()
          : 0.0;
      final center = stone.center - Offset(0, light * 3);
      final bounds = Rect.fromCenter(
        center: center,
        width: 43 + (i % 3) * 2,
        height: 37 + (i % 2) * 2,
      );
      canvas.drawOval(
        bounds.shift(const Offset(0, 5)),
        Paint()..color = const Color(0x5060442a),
      );
      if (light > .01) {
        canvas.drawOval(
          bounds.inflate(7),
          Paint()..color = Color.fromRGBO(255, 215, 86, light * .3),
        );
      }
      canvas.drawOval(
        bounds,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(
                const Color(0xffaaa99e),
                const Color(0xffffe894),
                light,
              )!,
              Color.lerp(
                const Color(0xff727a75),
                const Color(0xffeab94c),
                light,
              )!,
            ],
          ).createShader(bounds),
      );
      canvas.drawOval(
        bounds,
        Paint()
          ..color = const Color(0xfff7ebc9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      canvas.drawArc(
        bounds.deflate(5),
        math.pi * 1.12,
        math.pi * .6,
        false,
        Paint()
          ..color = const Color(0x66ffffff)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_TrailPainter oldDelegate) =>
      oldDelegate.animation != animation ||
      oldDelegate.unlockedConnections != unlockedConnections;
}

/// Each of the eight islands has its own staggered sparkle rhythm.
class _SessionSparklesPainter extends CustomPainter {
  _SessionSparklesPainter(
    this.animation,
    this.index,
    this.color,
    this.reducedMotion,
  ) : super(repaint: animation);
  final Animation<double> animation;
  final int index;
  final Color color;
  final bool reducedMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final phase = animation.value * math.pi * 4 + index;
    final pulse = reducedMotion ? .5 : (math.sin(phase) + 1) / 2;
    final halo = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * .78),
      width: size.width * (.88 + pulse * .04),
      height: size.height * .28,
    );
    canvas.drawOval(
      halo,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: .18 + pulse * .12),
            color.withValues(alpha: 0),
          ],
        ).createShader(halo),
    );
    if (reducedMotion) return;
    for (var i = 0; i < 5; i++) {
      final t = (animation.value * 2 + i / 5 + index * .13) % 1;
      final opacity = math.sin(t * math.pi);
      final x = size.width * (.08 + i * .21);
      final y = size.height * (.72 - t * .64);
      final radius = (4 + opacity * 5) * (i.isEven ? 1 : .7);
      final center = Offset(x, y);
      final star = Path();
      for (var point = 0; point < 8; point++) {
        final angle = point * math.pi / 4;
        final r = point.isEven ? radius : radius * .28;
        final pos = center + Offset(math.cos(angle) * r, math.sin(angle) * r);
        if (point == 0) {
          star.moveTo(pos.dx, pos.dy);
        } else {
          star.lineTo(pos.dx, pos.dy);
        }
      }
      star.close();
      canvas.drawCircle(
        center,
        radius * 1.8,
        Paint()..color = Color.fromRGBO(255, 220, 95, opacity * .14),
      );
      canvas.drawPath(
        star,
        Paint()..color = Color.fromRGBO(255, 246, 176, opacity * .9),
      );
    }
  }

  @override
  bool shouldRepaint(_SessionSparklesPainter oldDelegate) =>
      oldDelegate.animation != animation ||
      oldDelegate.index != index ||
      oldDelegate.color != color ||
      oldDelegate.reducedMotion != reducedMotion;
}

/// A glass badge with a slow liquid wave beneath the white lock symbol.
class _LiquidLockPainter extends CustomPainter {
  _LiquidLockPainter(this.animation, this.reducedMotion)
    : super(repaint: animation);
  final Animation<double> animation;
  final bool reducedMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = (Offset.zero & size).deflate(4);
    final shell = RRect.fromRectAndRadius(bounds, const Radius.circular(30));
    canvas.drawRRect(
      shell.shift(const Offset(0, 5)),
      Paint()..color = const Color(0x50304258),
    );
    canvas.drawRRect(
      shell,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xeea9dded), Color(0xee376b98)],
        ).createShader(bounds),
    );
    canvas.save();
    canvas.clipRRect(shell);
    final phase = reducedMotion ? 0.0 : animation.value * math.pi * 2;
    final wave = Path()..moveTo(bounds.left, size.height * .62);
    for (double x = bounds.left; x <= bounds.right; x += 2) {
      wave.lineTo(x, size.height * .62 + math.sin(x / 24 + phase) * 6);
    }
    wave.lineTo(bounds.right, bounds.bottom);
    wave.lineTo(bounds.left, bounds.bottom);
    wave.close();
    canvas.drawPath(
      wave,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x9966d9f5), Color(0xdd2469b3)],
        ).createShader(bounds),
    );
    canvas.restore();
    canvas.drawRRect(
      shell,
      Paint()
        ..color = const Color(0xccdcf7ff)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawLine(
      const Offset(24, 16),
      const Offset(51, 12),
      Paint()
        ..color = const Color(0x99ffffff)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_LiquidLockPainter oldDelegate) =>
      oldDelegate.animation != animation ||
      oldDelegate.reducedMotion != reducedMotion;
}
