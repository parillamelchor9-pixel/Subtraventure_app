import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

import 'map_screen.dart';
import 'app_settings.dart';
import 'app_audio.dart';
import 'app_audio_host.dart';
import 'settings_panel.dart';
import 'games/shared/game_progress.dart';
import 'player_profile.dart';
import 'player_setup_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GameProgress.initialize();
  await AppSettings.initialize();
  await PlayerProfiles.initialize();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );
  runApp(const MyApp());
}

const assets = 'assets/images/main_screen/';
// 2/8, 3/7 and 4/6 are identical pairs; 1 and 5 use a different scale.
// Use each distinct matching pose once on the outward and return motion.
// Pause with open arms, rather than stopping midway through the gesture.
const _mainWavePoses = [2, 2, 2, 3, 4, 3, 2, 2];

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'SubtraVenture',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: Colors.green),
    navigatorObservers: [AppAudioRouteObserver()],
    builder: (context, child) => AppAudioHost(child: child!),
    home: ValueListenableBuilder<PlayerProfile?>(
      valueListenable: PlayerProfiles.current,
      builder: (context, profile, _) => profile == null
          ? PlayerSetupScreen(onSaved: () {})
          : MainScreen(profile: profile),
    ),
  );
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key, this.profile});
  final PlayerProfile? profile;
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  (double, double)? _preparedMapFor;
  late final _menuMotion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 6400),
  );
  bool _wavePrepared = false, _waveReady = false, _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
  }

  void _syncMotion() {
    if (_waveReady &&
        _foreground &&
        !settings &&
        !MediaQuery.disableAnimationsOf(context)) {
      if (!_menuMotion.isAnimating) _menuMotion.repeat();
    } else {
      _menuMotion.stop();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncMotion();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _menuMotion.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_wavePrepared) {
      _wavePrepared = true;
      Future.wait([
        precacheImage(
          const ResizeImage(
            AssetImage('${assets}wave_v2/frame_03_arm_repair.png'),
            width: 1100,
          ),
          context,
        ),
        for (final frame in const [2, 3, 4])
          precacheImage(
            ResizeImage(
              AssetImage(
                '${assets}wave_v2/frame_${frame.toString().padLeft(2, '0')}.png',
              ),
              width: 1100,
            ),
            context,
          ),
      ]).then((_) {
        if (!mounted) return;
        setState(() => _waveReady = true);
        _syncMotion();
      });
    }
    _syncMotion();
    final media = MediaQuery.of(context);
    final dimensions = (media.size.height, media.devicePixelRatio);
    if (_preparedMapFor == dimensions) return;
    _preparedMapFor = dimensions;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(preloadMapAssets(context));
    });
  }

  bool settings = false;
  bool _reviewAllSessions = false;

  void _toggleSessionReview() {
    setState(() => _reviewAllSessions = !_reviewAllSessions);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            _reviewAllSessions
                ? 'All sessions unlocked for UI review'
                : 'Normal session locks restored',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  List<double> draft = [0.65, 0.65, 0.58];
  void close() {
    AppAudio.instance.clearPreview();
    setState(() => settings = false);
    _syncMotion();
  }

  void open() {
    setState(() {
      draft = List.of(AppSettings.values);
      settings = true;
    });
    _syncMotion();
  }

  Future<void> exit() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit SubtraVenture?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
    if (confirmed == true) await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !settings,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop && settings) close();
    },
    child: Scaffold(
      backgroundColor: const Color(0xff17232d),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final mobile =
              constraints.maxWidth <= 600 ||
              defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS;
          final frameWidth = mobile
              ? constraints.maxWidth
              : constraints.maxHeight * 941 / 1672;
          return Center(
            child: SizedBox(
              width: frameWidth.clamp(0.0, constraints.maxWidth),
              height: constraints.maxHeight,
              child: ClipRect(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      '${assets}main_background.png',
                      fit: BoxFit.cover,
                    ),
                    SafeArea(
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: SizedBox(
                          width: 941,
                          height: 1672,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 480),
                            reverseDuration: const Duration(milliseconds: 220),
                            switchInCurve: Curves.linear,
                            switchOutCurve: Curves.easeIn,
                            transitionBuilder: (child, animation) =>
                                FadeTransition(
                                  opacity: animation.drive(
                                    CurveTween(curve: Curves.easeOut),
                                  ),
                                  child: ScaleTransition(
                                    scale: Tween<double>(begin: 0.88, end: 1)
                                        .animate(
                                          animation.drive(
                                            CurveTween(
                                              curve: Curves.easeOutBack,
                                            ),
                                          ),
                                        ),
                                    child: child,
                                  ),
                                ),
                            child: settings ? panel() : menu(),
                          ),
                        ),
                      ),
                    ),
                    if (!settings)
                      if ((widget.profile ?? PlayerProfiles.current.value)
                          case final PlayerProfile profile)
                        Positioned(
                          left: 12,
                          top: MediaQuery.paddingOf(context).top + 10,
                          child: Tooltip(
                            message: 'Change avatar or age',
                            child: Semantics(
                              label:
                                  '${profile.name}, age ${profile.age}. Change avatar or age',
                              button: true,
                              child: InkWell(
                                key: const ValueKey('edit-player-profile'),
                                borderRadius: BorderRadius.circular(32),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    settings: const RouteSettings(
                                      name: '/explorer',
                                    ),
                                    builder: (context) => PlayerSetupScreen(
                                      initial: profile,
                                      onSaved: () =>
                                          Navigator.of(context).pop(),
                                    ),
                                  ),
                                ),
                                child: Container(
                                  width: 62,
                                  height: 62,
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xfffff5d9),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xffffc63d),
                                      width: 2,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Colors.black26,
                                        blurRadius: 4,
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Image.asset(
                                    profile.image,
                                    cacheWidth: 160,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    if (!settings)
                      Positioned(
                        right: 8,
                        bottom: MediaQuery.paddingOf(context).bottom + 8,
                        child: IconButton(
                          key: const ValueKey('toggle-session-review'),
                          tooltip: _reviewAllSessions
                              ? 'Restore session locks'
                              : 'Unlock all sessions for UI review',
                          onPressed: _toggleSessionReview,
                          style: IconButton.styleFrom(
                            foregroundColor: const Color(0x99542100),
                            minimumSize: const Size(48, 48),
                          ),
                          icon: Icon(
                            _reviewAllSessions
                                ? Icons.lock_open_rounded
                                : Icons.lock_outline_rounded,
                            size: 18,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
  Widget menu() => Stack(
    key: const ValueKey('menu'),
    children: [
      Positioned(
        left: 87,
        top: 180,
        width: 785,
        height: 265,
        child: Image.asset('${assets}subtraventure_logo.png'),
      ),
      Positioned(
        left: 115,
        top: 450,
        width: 770,
        height: 770 * 1024 / 1536,
        child: AnimatedBuilder(
          animation: _menuMotion,
          builder: (context, _) {
            final reduced = MediaQuery.disableAnimationsOf(context);
            final frame = reduced
                ? 4
                : !_waveReady
                ? 2
                : _mainWavePoses[((_menuMotion.value * 6400 + .000001) ~/ 400) %
                      _mainWavePoses.length];
            final original = Image.asset(
              '${assets}wave_v2/frame_${frame.toString().padLeft(2, '0')}.png',
              key: const ValueKey('main-waving-kids'),
              cacheWidth: 1100,
              fit: BoxFit.contain,
              alignment: Alignment.topCenter,
              gaplessPlayback: true,
              excludeFromSemantics: true,
            );
            if (frame != 3) return original;
            // Replace only the malformed arm, preserving the original faces,
            // boy and registration of the animation's other artwork.
            return Stack(
              fit: StackFit.expand,
              children: [
                original,
                ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) =>
                      const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.white],
                      ).createShader(
                        Rect.fromLTWH(
                          0,
                          bounds.height * 680 / 1024,
                          bounds.width,
                          bounds.height * 70 / 1024,
                        ),
                      ),
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (bounds) =>
                        const LinearGradient(
                          colors: [Colors.transparent, Colors.white],
                        ).createShader(
                          Rect.fromLTWH(
                            bounds.width * 1080 / 1536,
                            0,
                            bounds.width * 55 / 1536,
                            bounds.height,
                          ),
                        ),
                    child: Image.asset(
                      '${assets}wave_v2/frame_03_arm_repair.png',
                      key: const ValueKey('main-girl-connected-arm'),
                      cacheWidth: 1100,
                      fit: BoxFit.contain,
                      alignment: Alignment.topCenter,
                      gaplessPlayback: true,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
      button(
        'Start',
        'start_button.png',
        170.5,
        880,
        600,
        195,
        () => Navigator.of(context).push(
          PageRouteBuilder<void>(
            settings: const RouteSettings(name: '/map'),
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
            pageBuilder: (_, animation, secondaryAnimation) =>
                MapScreen(unlockAllSessions: _reviewAllSessions),
          ),
        ),
      ),
      button('Settings', 'setting_button.png', 170.5, 1095, 600, 195, open),
      button('Exit', 'exit_button.png', 170.5, 1310, 600, 195, exit),
    ],
  );
  Widget panel() => SettingsPanel(
    key: const ValueKey('settings'),
    values: draft,
    onChanged: (index, value) => setState(() => draft[index] = value),
    onClose: close,
    onSave: () {
      AppSettings.save(draft);
      setState(() => settings = false);
      _syncMotion();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Settings saved'),
          duration: Duration(seconds: 2),
        ),
      );
    },
  );
  Widget button(
    String label,
    String asset,
    double x,
    double y,
    double width,
    double height,
    VoidCallback onTap,
  ) => Positioned(
    left: x,
    top: y,
    width: width,
    height: height,
    child: AnimatedBuilder(
      animation: _menuMotion,
      builder: (context, child) {
        final reduced = MediaQuery.disableAnimationsOf(context);
        final phase =
            _menuMotion.value * math.pi * 2 +
            (label == 'Start'
                ? 0
                : label == 'Settings'
                ? .8
                : 1.6);
        return Transform.translate(
          offset: Offset(0, reduced ? 0 : math.sin(phase) * 3),
          child: Transform.scale(
            key: ValueKey('main-button-motion-$label'),
            scale: reduced
                ? 1
                : label == 'Start'
                ? 1 + (math.sin(phase) + 1) * .009
                : 1 + math.sin(phase) * .006,
            child: child,
          ),
        );
      },
      child: ImageButton(
        label: label,
        asset: '$assets$asset',
        onTap: () {
          AppAudio.instance.click();
          onTap();
        },
      ),
    ),
  );
}

class ImageButton extends StatefulWidget {
  const ImageButton({
    super.key,
    required this.label,
    required this.asset,
    required this.onTap,
  });
  final String label;
  final String asset;
  final VoidCallback onTap;
  @override
  State<ImageButton> createState() => _ImageButtonState();
}

class _ImageButtonState extends State<ImageButton> {
  bool pressed = false;
  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    button: true,
    child: TooltipVisibility(
      visible: widget.label != 'Start',
      child: Tooltip(
        message: widget.label,
        excludeFromSemantics: widget.label == 'Start',
        child: GestureDetector(
          onTapDown: (_) => setState(() => pressed = true),
          onTapCancel: () => setState(() => pressed = false),
          onTapUp: (_) => setState(() => pressed = false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: pressed ? 0.94 : 1,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 120),
            child: widget.asset.endsWith('/start_button.png')
                ? LayoutBuilder(
                    builder: (context, constraints) => ClipRect(
                      child: OverflowBox(
                        minWidth: constraints.maxWidth * 616 / 496,
                        maxWidth: constraints.maxWidth * 616 / 496,
                        child: Image.asset(widget.asset, fit: BoxFit.fill),
                      ),
                    ),
                  )
                : Image.asset(widget.asset, fit: BoxFit.fill),
          ),
        ),
      ),
    ),
  );
}
