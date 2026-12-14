import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'games/game_catalog.dart';
import 'games/shared/game_progress.dart';
import 'games/shared/lesson_screen.dart';
import 'app_settings.dart';
import 'app_audio.dart';

const _root = 'assets/images/achievement_screen/';
const _badgesRoot = '${_root}all_session_badges_dynamic_stars/';

class _BadgeSpec {
  const _BadgeSpec(this.lessonId, this.fileStem, {this.lockSuffix = 'locked'});
  final String lessonId;
  final String fileStem;
  final String lockSuffix;
}

const _badges = [
  _BadgeSpec('place_value', 'session_01_place_value'),
  _BadgeSpec('regrouping', 'session_02_regrouping'),
  _BadgeSpec('build_and_regroup_i', 'session_03_build_regroup_i'),
  _BadgeSpec('build_and_regroup_ii', 'session_04_build_regroup_ii'),
  _BadgeSpec('quick_subtract', 'session_05_quick_subtract'),
  _BadgeSpec('practice_zone_i', 'session_06_practice_zone_i'),
  _BadgeSpec('practice_zone_ii', 'session_07_practice_zone_ii'),
  _BadgeSpec('story_solver', 'session_08_story_solver', lockSuffix: 'lock'),
];

class AchievementScreen extends StatefulWidget {
  const AchievementScreen({super.key});

  @override
  State<AchievementScreen> createState() => _AchievementScreenState();
}

class _AchievementScreenState extends State<AchievementScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );

  bool _opening = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.stop();
      _animation.value = 0;
    } else if (!_animation.isAnimating) {
      _animation.repeat();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: GameProgress.changes,
    builder: (context, _) => _buildAchievements(context),
  );

  Widget _buildAchievements(BuildContext context) {
    final completed = _badges
        .where((badge) => GameProgress.results.containsKey(badge.lessonId))
        .length;
    return Scaffold(
      backgroundColor: const Color(0xff40c4ed),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/place_value/backgrounds/place_value_background.png',
            fit: BoxFit.cover,
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => Column(
                children: [
                  SizedBox(
                    height: math.min(150, constraints.maxHeight * .18),
                    child: Stack(
                      children: [
                        Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: 390,
                              height: 150,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Image.asset(
                                    'assets/images/main_screen/subtraventure_logo.png',
                                    width: 280,
                                    height: 75,
                                    fit: BoxFit.contain,
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xffbd692d),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: const Color(0xff74340e),
                                        width: 2,
                                      ),
                                    ),
                                    child: const Text(
                                      'Learn • Practice • Solve • Succeed!',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '$completed of 8 badges earned',
                                    style: const TextStyle(
                                      color: Color(0xff542100),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 10,
                          top: 8,
                          child: Semantics(
                            button: true,
                            label: 'Back to map',
                            child: GestureDetector(
                              key: const ValueKey('achievement-back'),
                              onTap: () => Navigator.of(context).pop(),
                              child: Image.asset(
                                '${_badgesRoot}back_button.png',
                                width: 70,
                                height: 70,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                      child: GridView.builder(
                        physics: const ClampingScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: .84,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                            ),
                        itemCount: _badges.length,
                        itemBuilder: (context, index) {
                          final badge = _badges[index];
                          return _badge(
                            badge,
                            index,
                            GameProgress.results.containsKey(badge.lessonId),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _retake(String lessonId) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      await AppAudio.instance.silenceMusic();
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/lesson'),
          builder: (_) => LessonScreen(
            lesson: lessons.firstWhere((lesson) => lesson.id == lessonId),
            narrationVolume: AppSettings.values[2],
            retake: true,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Widget _scoreLabel(String lessonId, int? score) {
    if (score == null) {
      return const Text(
        'Not earned yet',
        style: TextStyle(
          color: Color(0xff542100),
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      );
    }
    return Semantics(
      label: 'Best score $score out of 30 stars',
      excludeSemantics: true,
      child: Tooltip(
        message: 'Best score',
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xfffff4d7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xffecc559)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.star_rounded,
                color: Color(0xffedaa00),
                size: 23,
              ),
              const SizedBox(width: 4),
              Text(
                '$score / 30',
                key: ValueKey('achievement-score-$lessonId'),
                style: const TextStyle(
                  fontFamily: 'Fredoka',
                  fontSize: 23,
                  fontWeight: FontWeight.w600,
                  color: Color(0xff00752e),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(_BadgeSpec badge, int index, bool unlocked) {
    final lesson = lessons.firstWhere((item) => item.id == badge.lessonId);
    final title = lesson.title;
    final suffix = unlocked ? 'unlocked' : badge.lockSuffix;
    final score = GameProgress.results[badge.lessonId]?.totalStars;
    final VoidCallback? retry = unlocked && !_opening
        ? () => _retake(badge.lessonId)
        : null;
    return Semantics(
      label: '$title achievement ${unlocked ? 'earned' : 'locked'}',
      explicitChildNodes: true,
      image: true,
      button: unlocked,
      child: GestureDetector(
        key: ValueKey('achievement-${badge.lessonId}'),
        behavior: HitTestBehavior.opaque,
        onTap: retry,
        child: Column(
          children: [
            Expanded(
              child: AnimatedBuilder(
                animation: _animation,
                child: Image.asset(
                  '$_badgesRoot${badge.fileStem}_$suffix.png',
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
                builder: (context, child) {
                  if (!unlocked || MediaQuery.disableAnimationsOf(context)) {
                    return child!;
                  }
                  final phase = _animation.value * math.pi * 2 + index * .75;
                  return Transform.translate(
                    offset: Offset(0, math.sin(phase) * 3),
                    child: Transform.scale(
                      scale: 1 + (math.sin(phase) + 1) * .01,
                      child: child,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 30,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _scoreLabel(badge.lessonId, score),
              ),
            ),
            SizedBox(
              height: 48,
              child: unlocked
                  ? TextButton.icon(
                      key: ValueKey('retake-${badge.lessonId}'),
                      onPressed: retry,
                      icon: const Icon(Icons.replay_rounded, size: 19),
                      label: const Text(
                        'Retake',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xff006d2c),
                        backgroundColor: const Color(0xfffff4d7),
                        minimumSize: const Size(110, 36),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
