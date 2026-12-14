import 'dart:async';

import 'package:flutter/material.dart';

const storyAssetRoot = 'assets/images/story_solver/';

class StoryArt {
  const StoryArt(
    this.size,
    this.window,
    this.answers,
    this.frames,
    this.count,
    this.options, {
    this.centerSlice,
    this.opaqueWindow = false,
    this.folder = 'simulate_UI',
    this.board,
    this.frameTime = 250,
    this.loop = true,
    this.frameNumbers,
    this.viewportHeight,
  });
  final Size size;
  // Keep the artwork's coordinates while excluding unused trailing space.
  final double? viewportHeight;
  final Rect window;
  final List<Rect> answers;
  final String frames;
  final int count;
  final List<String> options;
  final Rect? centerSlice;
  final bool opaqueWindow;
  final String folder;
  final String? board;
  final int frameTime;
  final bool loop;
  final List<int>? frameNumbers;

  String frame(int index) =>
      '$storyAssetRoot'
      '$folder/$frames${(frameNumbers?[index] ?? index + 1).toString().padLeft(count == 10 ? 3 : 2, '0')}.png';
}

const storyArt = [
  StoryArt(
    Size(1168, 1347),
    Rect.fromLTRB(95, 347, 1071, 730),
    [
      Rect.fromLTWH(90, 940, 480, 135),
      Rect.fromLTWH(598, 940, 480, 135),
      Rect.fromLTWH(90, 1100, 480, 135),
      Rect.fromLTWH(598, 1100, 480, 135),
    ],
    'animated_for_question1/frames/frame_',
    8,
    ['16 books', '26 books', '36 books', '80 books'],
  ),
  StoryArt(
    Size(1194, 1317),
    Rect.fromLTRB(124, 305, 1071, 768),
    [
      Rect.fromLTWH(115, 930, 455, 125),
      Rect.fromLTWH(590, 930, 455, 125),
      Rect.fromLTWH(115, 1080, 455, 125),
      Rect.fromLTWH(590, 1080, 455, 125),
    ],
    'animated_for_question2/frames/frame_',
    8,
    ['23 pesos', '27 pesos', '33 pesos', '43 pesos'],
    opaqueWindow: true,
  ),
  // Compress only the blank middle of the unusually tall supplied board.
  StoryArt(
    Size(984, 1310),
    Rect.fromLTRB(75, 233, 910, 630),
    [
      Rect.fromLTWH(75, 875, 400, 135),
      Rect.fromLTWH(510, 875, 400, 135),
      Rect.fromLTWH(75, 1030, 400, 135),
      Rect.fromLTWH(510, 1030, 400, 135),
    ],
    'animated_for_question3/paper_story_assets/animation_frames/frame_',
    6,
    ['24 sheets', '34 sheets', '44 sheets', '90 sheets'],
    centerSlice: Rect.fromLTRB(120, 925, 860, 1390),
    viewportHeight: 1200,
  ),
  StoryArt(
    Size(1172, 1342),
    Rect.fromLTRB(102, 348, 1070, 927),
    [
      Rect.fromLTWH(100, 980, 470, 125),
      Rect.fromLTWH(600, 980, 470, 125),
      Rect.fromLTWH(100, 1130, 470, 125),
      Rect.fromLTWH(600, 1130, 470, 125),
    ],
    'animated_for_question4/sticker_giveaway_loop_frames/frame_',
    6,
    ['23 stickers', '33 stickers', '43 stickers', '63 stickers'],
    frameNumbers: [1, 2, 3, 4, 3, 2],
  ),
  StoryArt(
    Size(1254, 1254),
    Rect.fromLTRB(86, 187, 1168, 685),
    [
      Rect.fromLTWH(80, 845, 500, 125),
      Rect.fromLTWH(640, 845, 500, 125),
      Rect.fromLTWH(80, 1000, 500, 125),
      Rect.fromLTWH(640, 1000, 500, 125),
    ],
    'animated_for_question5/frame_',
    10,
    ['28 mangoes', '38 mangoes', '48 mangoes', '110 mangoes'],
    frameNumbers: [1, 2, 3, 4, 5, 6, 5, 4, 3, 2],
  ),
];

/// Paint the complete animation first; the supplied frame and equation stay above it.
const storyPlayArt = [
  StoryArt(
    Size(1238, 1271),
    Rect.fromLTRB(91, 168, 1148, 575),
    [
      Rect.fromLTWH(90, 895, 505, 135),
      Rect.fromLTWH(645, 895, 505, 135),
      Rect.fromLTWH(90, 1055, 505, 135),
      Rect.fromLTWH(645, 1055, 505, 135),
    ],
    'challenge1_animated/frames/frame_',
    10,
    ['28 stickers', '38 stickers', '48 stickers', '74 stickers'],
    folder: 'play_UI',
    board: 'challenge_1boarder.png',
    frameNumbers: [1, 2, 3, 4, 5, 6, 5, 4, 3, 2],
    frameTime: 160,
    loop: true,
  ),
  StoryArt(
    Size(1254, 1254),
    Rect.fromLTRB(81, 370, 1173, 868),
    [
      Rect.fromLTWH(80, 920, 500, 120),
      Rect.fromLTWH(640, 920, 500, 120),
      Rect.fromLTWH(80, 1070, 500, 120),
      Rect.fromLTWH(640, 1070, 500, 120),
    ],
    'challenge2_animated/library_challenge_loop_frames/frame_',
    6,
    ['37 books', '47 books', '57 books', '117 books'],
    folder: 'play_UI',
    board: 'challenge_2boarder.png',
    frameNumbers: [1, 2, 3, 4, 3, 2],
    loop: true,
  ),
  StoryArt(
    Size(1243, 1265),
    Rect.zero,
    [
      Rect.fromLTWH(110, 875, 490, 135),
      Rect.fromLTWH(645, 875, 490, 135),
      Rect.fromLTWH(110, 1035, 490, 135),
      Rect.fromLTWH(645, 1035, 490, 135),
    ],
    '',
    0,
    ['26 pesos', '36 pesos', '40 pesos', '50 pesos'],
    folder: 'play_UI',
    board: 'challenge_3boarder.png',
  ),
  StoryArt(
    Size(1254, 1254),
    Rect.fromLTRB(112, 302, 1141, 732),
    [
      Rect.fromLTWH(90, 825, 500, 150),
      Rect.fromLTWH(640, 825, 500, 150),
      Rect.fromLTWH(90, 1000, 500, 150),
      Rect.fromLTWH(640, 1000, 500, 150),
    ],
    'challenge4_animated/frames/frame_',
    10,
    ['35 mangoes', '45 mangoes', '55 mangoes', '137 mangoes'],
    folder: 'play_UI',
    board: 'challenge_4boarder.png',
    frameNumbers: [1, 2, 3, 4, 5, 6, 5, 4, 3, 2],
    frameTime: 170,
    loop: true,
  ),
  StoryArt(
    Size(1205, 1306),
    Rect.fromLTRB(81, 338, 1126, 869),
    [
      Rect.fromLTWH(80, 920, 500, 130),
      Rect.fromLTWH(630, 920, 500, 130),
      Rect.fromLTWH(80, 1080, 500, 130),
      Rect.fromLTWH(630, 1080, 500, 130),
    ],
    'challenge5_pencil_animated/animation_frames/frame_',
    5,
    ['28 pencils', '38 pencils', '42 pencils', '92 pencils'],
    folder: 'play_UI',
    board: 'challenge5_boarder.png',
    // The supplied frame_03.png is truncated and cannot be decoded.
    frameNumbers: [1, 2, 4, 5, 2],
    loop: true,
  ),
];

class StoryQuestionArt extends StatelessWidget {
  const StoryQuestionArt({
    super.key,
    required this.question,
    required this.replay,
    required this.choice,
    this.play = false,
  });
  final int question, replay;
  final bool play;
  final Widget Function(String answer) choice;
  @override
  Widget build(BuildContext context) {
    final art = (play ? storyPlayArt : storyArt)[question];
    Widget border = Image.asset(
      '$storyAssetRoot${art.folder}/${art.board ?? 'question${question + 1}_boarder.png'}',
      key: const ValueKey('story-board-border'),
      centerSlice: art.centerSlice,
      fit: BoxFit.fill,
      excludeFromSemantics: true,
    );
    // Question 2 has an opaque black placeholder, unlike the other transparent
    // windows. Clip that placeholder at runtime without modifying the source PNG.
    if (art.opaqueWindow) {
      border = ClipPath(clipper: _WindowClipper(art.window), child: border);
    }
    return AspectRatio(
      aspectRatio: art.size.width / (art.viewportHeight ?? art.size.height),
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: art.size.width,
          height: art.viewportHeight ?? art.size.height,
          child: Stack(
            children: [
              if (art.count > 0)
                Positioned.fromRect(
                  rect: art.window.inflate(2),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: ColoredBox(
                      color: const Color(0xffffedce),
                      child: StoryFrames(
                        key: ValueKey('story-frames-$play-$question-$replay'),
                        art: art,
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                top: 0,
                width: art.size.width,
                height: art.size.height,
                child: border,
              ),
              for (var i = 0; i < art.options.length; i++)
                Positioned.fromRect(
                  rect: art.answers[i],
                  child: choice(art.options[i]),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WindowClipper extends CustomClipper<Path> {
  const _WindowClipper(this.window);
  final Rect window;
  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addRRect(
      RRect.fromRectAndRadius(window.deflate(2), const Radius.circular(20)),
    );
  @override
  bool shouldReclip(_WindowClipper oldClipper) => oldClipper.window != window;
}

class StoryFrames extends StatefulWidget {
  const StoryFrames({super.key, required this.art});
  final StoryArt art;
  @override
  State<StoryFrames> createState() => _StoryFramesState();
}

class _StoryFramesState extends State<StoryFrames> with WidgetsBindingObserver {
  Timer? _timer;
  int _index = 0, _loadGeneration = 0;
  bool _loading = false, _ready = false;
  bool _visible = true, _reducedMotion = false;
  bool _foreground = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
    _reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (!_ready && !_loading) _preload();
    _syncPlayback();
  }

  Future<void> _preload() async {
    _loading = true;
    final generation = ++_loadGeneration;
    final art = widget.art;
    await Future.wait([
      for (var i = 0; i < art.count; i++)
        precacheImage(
          AssetImage(art.frame(i)),
          context,
          onError: (error, stack) {},
        ),
    ]);
    if (!mounted || generation != _loadGeneration) return;
    _loading = false;
    _ready = true;
    _syncPlayback();
  }

  @override
  void didUpdateWidget(StoryFrames oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.art != widget.art) {
      _timer?.cancel();
      _timer = null;
      _index = 0;
      _ready = false;
      _preload();
    }
  }

  void _syncPlayback() {
    if (!_ready ||
        !_foreground ||
        !_visible ||
        _reducedMotion ||
        widget.art.count < 2) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    if (_timer != null ||
        (!widget.art.loop && _index == widget.art.count - 1)) {
      return;
    }
    _timer = Timer.periodic(Duration(milliseconds: widget.art.frameTime), (_) {
      if (!mounted) return;
      if (!widget.art.loop && _index == widget.art.count - 1) {
        _timer?.cancel();
        _timer = null;
        return;
      }
      setState(() => _index = (_index + 1) % widget.art.count);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncPlayback();
  }

  @override
  void dispose() {
    _loadGeneration++;
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Image.asset(
    widget.art.frame(_index),
    key: const ValueKey('story-frame-image'),
    fit: BoxFit.contain,
    gaplessPlayback: true,
    filterQuality: FilterQuality.high,
    errorBuilder: (context, error, stack) => const Center(
      child: Icon(Icons.menu_book, color: Colors.brown, size: 70),
    ),
    semanticLabel: 'Animated story picture',
  );
}
