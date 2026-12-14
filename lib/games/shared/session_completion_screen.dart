import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app_audio.dart';

import '../game_catalog.dart';
import 'game_progress.dart';
import 'lesson_definition.dart';
import 'lesson_screen.dart';

const _art = 'assets/images/UI_achievement/';
const _ribbons = [
  '01_place_value',
  '02_regrouping',
  '03_build_and_regroup_1',
  '04_build_and_regroup_2',
  '05_quick_subtract',
  '06_practice_zone_1',
  '07_practice_zone_2',
  '08_story_solver',
];
const _frames = [
  '01_eyes_open',
  '02_fists_lifting',
  '03_cheer',
  '04_eyes_reopening',
];

/// A presentation of the completed run; opening this page never awards points.
class SessionCompletionScreen extends StatefulWidget {
  const SessionCompletionScreen({
    super.key,
    required this.sessionId,
    required this.attempts,
    required this.beforeLeave,
    this.narrationVolume = .58,
  });
  final String sessionId;
  final List<AnswerAttempt> attempts;
  final Future<void> Function() beforeLeave;
  final double narrationVolume;

  @override
  State<SessionCompletionScreen> createState() =>
      _SessionCompletionScreenState();
}

class _SessionCompletionScreenState extends State<SessionCompletionScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController celebration = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  bool warmed = false, leaving = false;
  int get index =>
      lessons.indexWhere((lesson) => lesson.id == widget.sessionId);
  bool get reduced => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppAudio.instance.celebrate();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!warmed) {
      warmed = true;
      Future.wait([
        for (final frame in _frames)
          precacheImage(
            ResizeImage(
              AssetImage('${_art}celebration_frames/$frame.png'),
              width: 900,
            ),
            context,
          ),
      ]).then((_) {
        if (mounted && !reduced) celebration.repeat();
      });
    }
    if (reduced) celebration.stop();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !reduced) {
      celebration.repeat();
    } else {
      celebration.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppAudio.instance.stopCelebration();
    celebration.dispose();
    super.dispose();
  }

  Future<void> _leave({required bool next}) async {
    if (leaving) return;
    setState(() => leaving = true);
    AppAudio.instance.stopCelebration();
    try {
      await widget.beforeLeave();
      await GameProgress.flush();
      if (!mounted) return;
      final navigator = Navigator.of(context);
      if (next && index < lessons.length - 1) {
        await navigator.pushReplacement(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/lesson'),
            builder: (_) => LessonScreen(
              lesson: lessons[index + 1],
              narrationVolume: widget.narrationVolume,
            ),
          ),
        );
      } else {
        navigator.popUntil((route) => route.isFirst);
      }
    } finally {
      if (mounted) setState(() => leaving = false);
    }
  }

  Widget _image(String file) => Image.asset(
    '$_art$file',
    fit: BoxFit.contain,
    gaplessPlayback: true,
    excludeFromSemantics: true,
  );

  Widget _button(String file, String label, VoidCallback? onTap) => Semantics(
    button: true,
    label: label,
    enabled: onTap != null,
    child: Tooltip(
      message: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(30),
          child: Opacity(opacity: leaving ? .6 : 1, child: _image(file)),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final score = earnedSessionStars(widget.attempts);
    final stars = score == 0
        ? 0
        : score >= 25
        ? 3
        : score >= 15
        ? 2
        : 1;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('${_art}background.png', fit: BoxFit.cover),
          SafeArea(
            child: SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: 400,
                  height: 760,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 30,
                        top: 0,
                        width: 340,
                        height: 108,
                        child: _image('header_subraventure.png'),
                      ),
                      Positioned(
                        left: 145,
                        top: 103,
                        width: 110,
                        height: 95,
                        child: AnimatedBuilder(
                          animation: celebration,
                          builder: (_, child) {
                            final t = celebration.value;
                            final angle = reduced || t > .45
                                ? 0.0
                                : math.sin(t / .45 * math.pi * 6) *
                                      .1 *
                                      (1 - t / .45);
                            return Transform.rotate(
                              angle: angle,
                              alignment: Alignment.bottomCenter,
                              child: child,
                            );
                          },
                          child: _image('trope.png'),
                        ),
                      ),
                      Positioned(
                        left: 5,
                        top: 174,
                        width: 390,
                        height: 130,
                        child: AnimatedBuilder(
                          animation: celebration,
                          builder: (_, _) {
                            final ms = celebration.value * 2600 % 520;
                            final frame = reduced
                                ? 2
                                : ms < 160
                                ? 0
                                : ms < 260
                                ? 1
                                : ms < 420
                                ? 2
                                : 3;
                            return Image.asset(
                              '${_art}celebration_frames/${_frames[frame]}.png',
                              cacheWidth: 900,
                              gaplessPlayback: true,
                              fit: BoxFit.contain,
                              excludeFromSemantics: true,
                            );
                          },
                        ),
                      ),
                      Positioned(
                        left: 15,
                        top: 285,
                        width: 370,
                        height: 414,
                        child: _image('congratulations_boarder.png'),
                      ),
                      Positioned(
                        left: 90,
                        top: 350,
                        width: 220,
                        height: 74,
                        child: Semantics(
                          label: '${lessons[index].title} completed',
                          child: Image.asset(
                            '${_art}SubtraVenture_Level_Ribbon_Assets/${_ribbons[index]}.png',
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 99,
                        top: 513,
                        width: 202,
                        height: 75,
                        child: Semantics(
                          label: '$stars out of 3 stars',
                          child: Row(
                            children: [
                              for (var i = 0; i < 3; i++)
                                Expanded(
                                  child: _image(
                                    'SubtraVenture_Star_Assets/star_${i < stars ? 'gold' : 'gray'}_0${i + 1}.png',
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 95,
                        top: 617,
                        width: 210,
                        height: 40,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '$score',
                                  style: const TextStyle(
                                    color: Color(0xff008d52),
                                  ),
                                ),
                                const TextSpan(
                                  text: ' / ',
                                  style: TextStyle(color: Color(0xff9750bb)),
                                ),
                                const TextSpan(
                                  text: '30',
                                  style: TextStyle(color: Color(0xff0866ca)),
                                ),
                              ],
                            ),
                            key: const ValueKey('completion-score'),
                            maxLines: 1,
                            style: const TextStyle(
                              fontFamily: 'Fredoka',
                              fontSize: 34,
                              height: 1.15,
                              letterSpacing: .6,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        right: 12,
                        top: 700,
                        height: 60,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _button(
                                'home_button.png',
                                'Home',
                                leaving ? null : () => _leave(next: false),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: _button(
                                'review_buttons.png',
                                'Review answers',
                                leaving
                                    ? null
                                    : () async {
                                        celebration.stop();
                                        AppAudio.instance.stopCelebration();
                                        await Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) => _AnswerReview(
                                              lesson: lessons[index],
                                              attempts: widget.attempts,
                                            ),
                                          ),
                                        );
                                        if (mounted && !reduced) {
                                          celebration.repeat();
                                        }
                                      },
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: index == lessons.length - 1
                                  ? Tooltip(
                                      message: 'All sessions complete',
                                      child: Opacity(
                                        opacity: .45,
                                        child: _image('next_button.png'),
                                      ),
                                    )
                                  : _button(
                                      'next_button.png',
                                      'Next level',
                                      leaving ? null : () => _leave(next: true),
                                    ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: 110,
                        top: 106,
                        width: 180,
                        height: 95,
                        child: IgnorePointer(
                          child: AnimatedBuilder(
                            animation: celebration,
                            builder: (_, _) => CustomPaint(
                              painter: _SparklePainter(
                                reduced ? 0 : celebration.value,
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
        ],
      ),
    );
  }
}

class _AnswerReview extends StatefulWidget {
  const _AnswerReview({required this.lesson, required this.attempts});
  final LessonDefinition lesson;
  final List<AnswerAttempt> attempts;
  @override
  State<_AnswerReview> createState() => _AnswerReviewState();
}

class _AnswerReviewState extends State<_AnswerReview> {
  int page = 0;
  @override
  Widget build(BuildContext context) {
    final questions = [...widget.lesson.simulate, ...widget.lesson.play];
    final guided = page < widget.lesson.simulate.length;
    final number = guided ? page : page - widget.lesson.simulate.length;
    final attempts = widget.attempts
        .where(
          (a) =>
              a.stage == (guided ? 'simulate' : 'play') && a.question == number,
        )
        .toList();
    final question = questions[page];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Review answers'),
        backgroundColor: const Color(0xffe3f8e4),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('${_art}background.png', fit: BoxFit.cover),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: 340,
                    child: Card(
                      color: const Color(0xfffff8e8),
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${guided ? 'Simulate' : 'Play'} • Question ${number + 1}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              question.prompt,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 24),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              'Correct answer: ${question.answer}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 22,
                                color: Color(0xff008733),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              attempts.isEmpty
                                  ? 'Extra practice question'
                                  : 'Your answers: ${attempts.map((a) => a.answer).join(', ')}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 17),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              question.explanation,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 18),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                IconButton(
                                  tooltip: 'Previous answer',
                                  onPressed: page == 0
                                      ? null
                                      : () => setState(() => page--),
                                  icon: const Icon(Icons.arrow_back_rounded),
                                ),
                                Text('${page + 1} / ${questions.length}'),
                                IconButton(
                                  tooltip: 'Next answer',
                                  onPressed: page == questions.length - 1
                                      ? null
                                      : () => setState(() => page++),
                                  icon: const Icon(Icons.arrow_forward_rounded),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SparklePainter extends CustomPainter {
  const _SparklePainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 6; i++) {
      final phase = (t + i / 6) % 1;
      final x = i.isEven ? 12.0 + i * 3 : size.width - 10 - i * 3;
      final y = 12 + i * 13.0;
      final radius = 2 + math.sin(phase * math.pi) * 3;
      final paint = Paint()
        ..color = const Color(0xfffff193)
            .withValues(alpha: .3 + math.sin(phase * math.pi) * .7);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, y),
          width: radius * 3,
          height: radius,
        ),
        paint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, y),
          width: radius,
          height: radius * 3,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SparklePainter oldDelegate) => oldDelegate.t != t;
}
