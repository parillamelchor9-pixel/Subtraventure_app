import '../shared/session_hint_dialog.dart';
import '../shared/session_completion_screen.dart';
import '../shared/session_layout.dart';
import '../shared/idle_drag_hint.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../regrouping/regrouping_widgets.dart';
import '../shared/fullscreen_session.dart';
import '../shared/game_progress.dart';
import '../shared/lesson_definition.dart';
import '../shared/narration_controller.dart';
import '../shared/question_result_panel.dart';
import 'build_and_regroup_i_lesson.dart';
import 'build_regroup_play_blocks.dart';

const buildRegroupAssets = 'assets/images/build&regroup/';
const _buttons = '${buildRegroupAssets}icons,button&elements/';

enum BuildRegroupStage { learn, explore, simulate, play, complete }

class BuildAndRegroupIScreen extends StatefulWidget {
  const BuildAndRegroupIScreen({super.key, this.narrationVolume = 0.58});
  final double narrationVolume;
  @override
  State<BuildAndRegroupIScreen> createState() => _BuildAndRegroupIScreenState();
}

class _BuildAndRegroupIScreenState extends State<BuildAndRegroupIScreen> {
  final stageAccess = StageAccess(lessonId: 'build_and_regroup_i');

  BuildRegroupStage stage = BuildRegroupStage.learn;
  int learnPage = 0, guidedPage = 0, playPage = 0, exchangedRod = 0;
  bool exchanged = false, counted = false, showResult = false;
  final removedCubes = <int>{};
  final attempts = <AnswerAttempt>[];
  final answers = <String, String>{};
  final solved = <String>{};
  String? support;
  late final voice = NarrationController(volume: widget.narrationVolume);
  double extraSceneHeight = 0;

  Widget position(
    double x,
    double y,
    double width,
    double height,
    Widget child,
  ) {
    if (y >= 946) {
      y += extraSceneHeight;
    } else if (y >= 410) {
      y += extraSceneHeight * .35;
    }
    return Positioned(
      left: x,
      top: y,
      width: width,
      height: height,
      child: child,
    );
  }

  static const prompts = [
    'Look at the ones place first.\nIf there are not enough ones, regroup.',
    '42 has 4 tens and 2 ones.\nExchange one ten for ten ones.',
    'Subtract the ones, then count the remaining tens.\n12 − 7 = 5; 3 tens remain.',
    '53 becomes 4 tens and 13 ones.\n13 − 6 = 7, so 53 − 6 = 47.',
  ];
  int get removed => removedCubes.length;
  bool get assessment =>
      stage == BuildRegroupStage.simulate || stage == BuildRegroupStage.play;
  int get questionIndex =>
      stage == BuildRegroupStage.simulate ? guidedPage : playPage;
  List<GameQuestion> get questions => stage == BuildRegroupStage.simulate
      ? buildAndRegroupILesson.simulate
      : buildAndRegroupILesson.play;
  GameQuestion get question => questions[questionIndex];
  String get questionKey => '${stage.name}:$questionIndex';
  bool get correct => assessment && solved.contains(questionKey);
  int get mistakes => attempts
      .where(
        (a) =>
            a.stage == stage.name && a.question == questionIndex && !a.correct,
      )
      .length;
  int get score => earnedSessionStars(attempts);
  int get simulateStars => earnedStageStars(attempts, 'simulate');
  int get playStars => earnedStageStars(attempts, 'play');
  int get firstTryCorrect => firstTryCorrectForStage(attempts, 'play');

  String get explorePrompt => counted
      ? '5 tens and 3 ones remain.\n61 − 8 = 53.'
      : !exchanged
      ? '61 is ready: 6 tens and 1 one.\nTap a rod or drag it to the break box.'
      : removed < 8
      ? 'Take away 8 ones.\nTap the blue cubes: $removed / 8 removed.'
      : 'Count the remaining blocks.\n5 tens and 3 ones make 53.';
  String get bubble =>
      support ??
      switch (stage) {
        BuildRegroupStage.learn => prompts[learnPage],
        BuildRegroupStage.explore => explorePrompt,
        BuildRegroupStage.simulate =>
          !showAssessmentIntro(guidedPage, attempts, 'simulate')
              ? question.prompt
              : 'Look at the ones first.\nExchange one ten when you need more ones.',
        BuildRegroupStage.play =>
          !showAssessmentIntro(playPage, attempts, 'play')
              ? question.prompt
              : 'Solve each subtraction problem.\nRegroup when necessary.',
        BuildRegroupStage.complete => 'You completed Build & Regroup I.\nKeep practising the subtraction steps.',
      };
  String get narration => switch (stage) {
    BuildRegroupStage.learn => buildAndRegroupILesson.learn[learnPage],
    BuildRegroupStage.explore => buildAndRegroupILesson.exploreDialogue.single,
    BuildRegroupStage.simulate => assessmentNarration(
      buildAndRegroupILesson.simulateIntro,
      question.prompt,
      guidedPage,
      attempts,
      'simulate',
    ),
    BuildRegroupStage.play => assessmentNarration(
      buildAndRegroupILesson.playIntro,
      question.prompt,
      playPage,
      attempts,
      'play',
    ),
    BuildRegroupStage.complete =>
      'Well done! You completed Build and Regroup One with $score out of 30 stars. Simulate: $simulateStars out of 15. Play: $playStars out of 15.',
  };
  (int, int) get guidedModel => switch (guidedPage) {
    0 || 1 => (42, 7),
    2 || 3 => (53, 6),
    _ => (61, 8),
  };

  String get correction {
    if (stage == BuildRegroupStage.simulate) {
      return [
        '12 − 7 = 5 ones; 3 tens remain.',
        'Exchange one ten for ten ones.',
        '3 ones + 10 ones = 13 ones.',
        '13 − 6 = 7 ones; 4 tens remain.',
        '11 − 8 = 3 ones; 5 tens remain.',
      ][guidedPage];
    }
    final start = question.start!;
    return '${start % 10 + 10} − ${question.takeAway} = ${(start - question.takeAway!) % 10} ones; ${start ~/ 10 - 1} tens remain.';
  }

  @override
  void initState() {
    super.initState();
    final d = GameProgress.drafts['build_and_regroup_i'];
    if (d != null && !GameProgress.canReview('build_and_regroup_i')) {
      try {
        stage = BuildRegroupStage.values[d['stage'] as int];
        stageAccess.highest = d['highest'] as int;
        attempts.addAll((d['attempts'] as List).map(AnswerAttempt.fromJson));
        learnPage = d['learnPage'] as int;
        guidedPage = d['guidedPage'] as int;
        playPage = d['playPage'] as int;
        exchangedRod = d['exchangedRod'] as int;
        exchanged = d['exchanged'] as bool;
        counted = d['counted'] as bool;
        removedCubes.addAll((d['removedCubes'] as List).cast<int>());
        solved.addAll((d['solved'] as List).cast<String>());
        answers.addAll(Map<String, String>.from(d['answers'] as Map));
      } catch (_) {}
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) voice.speak(narration);
    });
  }

  @override
  void dispose() {
    GameProgress.saveDraft('build_and_regroup_i', {
      'stage': stage.index,
      'highest': stageAccess.highest,
      'attempts': attempts.map((a) => a.toJson()).toList(),
      'learnPage': learnPage,
      'guidedPage': guidedPage,
      'playPage': playPage,
      'exchangedRod': exchangedRod,
      'exchanged': exchanged,
      'counted': counted,
      'removedCubes': removedCubes.toList(),
      'solved': solved.toList(),
      'answers': Map.of(answers),
    });
    voice.dispose();
    super.dispose();
  }

  void replay() {
    setState(() => support = null);
    voice.speak(narration);
  }

  void changeStage(BuildRegroupStage value) {
    setState(() {
      stage = value;
      support = null;
      showResult = false;
    });
    voice.speak(narration);
  }

  void next() {
    if (showResult) return;
    if (stage == BuildRegroupStage.learn) {
      if (learnPage < buildAndRegroupILesson.learn.length - 1) {
        setState(() => learnPage++);
        replay();
      } else {
        changeStage(BuildRegroupStage.explore);
      }
    } else if (stage == BuildRegroupStage.explore && counted) {
      changeStage(BuildRegroupStage.simulate);
    } else if (assessment && correct) {
      if (questionIndex < questions.length - 1) {
        setState(() {
          if (stage == BuildRegroupStage.simulate) {
            guidedPage++;
          } else {
            playPage++;
          }
        });
        replay();
      } else if (stage == BuildRegroupStage.simulate) {
        changeStage(BuildRegroupStage.play);
      } else if (List.generate(5, (i) => 'play:$i').every(solved.contains)) {
        GameProgress.recordCompletion(
          buildAndRegroupILesson.id,
          GameResult(firstTryCorrect, 5, List.unmodifiable(attempts)),
        );
        changeStage(BuildRegroupStage.complete);
      }
    }
  }

  void previous() {
    if (stage == BuildRegroupStage.learn) {
      if (learnPage > 0) {
        setState(() => learnPage--);
        replay();
      }
    } else if (stage == BuildRegroupStage.explore) {
      changeStage(BuildRegroupStage.learn);
    } else if (assessment) {
      if (questionIndex > 0) {
        setState(() {
          if (stage == BuildRegroupStage.simulate) {
            guidedPage--;
          } else {
            playPage--;
          }
        });
        replay();
      } else {
        changeStage(
          stage == BuildRegroupStage.play
              ? BuildRegroupStage.simulate
              : BuildRegroupStage.explore,
        );
      }
    }
  }

  void hint() {
    final text = switch (stage) {
      BuildRegroupStage.learn => 'Look at the ones. Exchange one ten for ten ones, subtract the ones, then count the tens.',
      BuildRegroupStage.explore => explorePrompt,
      BuildRegroupStage.simulate => question.explanation,
      BuildRegroupStage.play =>
        answers.containsKey(questionKey) ? question.explanation : 'Look at the ones. Exchange one ten if you need more ones, then subtract.',
      BuildRegroupStage.complete => 'Review the lesson or return to the map.',
    };
    showSessionHint(
      context,
      message: text,
      onReplay: () => voice.speak(text),
      onClose: () => voice.stop(),
    );
  }

  void exchange(int index) {
    if (exchanged) return;
    setState(() {
      exchanged = true;
      exchangedRod = index;
      support = null;
    });
    voice.speak(
      'Now there are five tens and eleven ones. Take away eight ones.',
    );
  }

  void removeCube(int index) {
    if (!exchanged || removed >= 8 || removedCubes.contains(index)) return;
    setState(() {
      removedCubes.add(index);
      support = null;
    });
    if (removed == 8) {
      voice.speak(
        'Three ones remain with five tens, so the answer is 53. Count the blocks that remain.',
      );
    }
  }

  void answer(String value) {
    if (correct || showResult) return;
    final right = value == question.answer;
    final currentMistakes = mistakes + (right ? 0 : 1);
    attempts.add(
      AnswerAttempt(
        stage.name,
        questionIndex,
        value,
        right,
        mistakes: currentMistakes,
        earnedStars: right ? starsForMistakes(currentMistakes) : null,
      ),
    );
    setState(() {
      answers[questionKey] = value;
      if (right) {
        solved.add(questionKey);
        showResult = true;
        support = null;
      } else {
        support = 'Try again. ${question.explanation}';
      }
    });
    voice.speak(
      '${right ? 'Good job!' : 'Try again.'} ${question.explanation}',
    );
  }

  Widget panel(
    Widget child, {
    Key? key,
    Color color = const Color(0xf2ffffff),
    double padding = 14,
  }) => Container(
    key: key,
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white, width: 2),
    ),
    child: child,
  );
  Widget button(String name, String file, VoidCallback? action, {Key? key}) =>
      SceneButton(
        key: key,
        label: name,
        asset: '$_buttons$file',
        onPressed: action,
      );

  @override
  Widget build(BuildContext context) => stage == BuildRegroupStage.complete
      ? SessionCompletionScreen(
          sessionId: 'build_and_regroup_i',
          attempts: List.unmodifiable(attempts),
          narrationVolume: widget.narrationVolume,
          beforeLeave: () async {
            voice.stop();
          },
        )
      : _buildLesson(context);

  Widget _buildLesson(BuildContext context) => IdleDragHint(
    enabled: stage == BuildRegroupStage.explore && !counted,
    interval: const Duration(seconds: 2),
    handWidth: 42,
    dragSourceKey: !exchanged ? const ValueKey('ten:0') : null,
    dragTargetKey: !exchanged ? const ValueKey('exchange-target') : null,
    tapTargetKey: !exchanged
        ? null
        : removed < 8
        ? ValueKey(
            'one:${List.generate(11, (i) => i).firstWhere((i) => !removedCubes.contains(i))}',
          )
        : const ValueKey('count-remaining'),
    child: _buildContent(context),
  );

  Widget _buildContent(BuildContext context) => Scaffold(
    body: FullscreenSession(
      background: '${buildRegroupAssets}background_for_build&regroup.png',
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = math.min(
              constraints.maxWidth / 634,
              constraints.maxHeight / (634 * 1672 / 941),
            );
            const sceneHeight = 634 * 1672 / 941;
            extraSceneHeight = math.max(0, sceneHeight - 1130);
            return Align(
              alignment: Alignment.center,
              child: SizedBox(
                width: 634 * scale,
                height: sceneHeight * scale,
                child: FittedBox(
                  fit: BoxFit.contain,
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: 634,
                    height: sceneHeight,
                    child: Stack(
                      children: [
                        ...header(),
                        scenePosition(
                          0,
                          270 * 634 / 941,
                          634,
                          1185 * 634 / 941,
                          SessionActivity(
                            teacher: RegroupingTeacher(
                              key: const ValueKey('build-regroup-teacher'),
                              narration: voice,
                              assetRoot: buildRegroupAssets,
                            ),
                            message: bubble,
                            bubbleKey: const ValueKey(
                              'build-regroup-instruction',
                            ),
                            bubbleTextKey: const ValueKey(
                              'build-regroup-instruction-text',
                            ),
                            board: SessionLegacyBoard(
                              bounds: stage == BuildRegroupStage.learn
                                  ? const Rect.fromLTWH(0, 430, 634, 516)
                                  : stage == BuildRegroupStage.complete
                                  ? const Rect.fromLTWH(0, 350, 634, 630)
                                  : const Rect.fromLTWH(0, 350, 634, 630),
                              children: [
                                ...boardProgress(),
                                if (stage == BuildRegroupStage.learn)
                                  ...learnBoard(),
                                if (stage == BuildRegroupStage.explore)
                                  ...exploreBoard(),
                                if (assessment) ...questionBoard(),
                                if (stage == BuildRegroupStage.complete)
                                  ...completion(),
                              ],
                            ),
                          ),
                        ),
                        ...footer(),
                        if (showResult && assessment) ...[
                          const Positioned.fill(
                            child: ModalBarrier(
                              dismissible: false,
                              color: Color(0x99000000),
                            ),
                          ),
                          scenePosition(
                            24,
                            200 + extraSceneHeight * .5,
                            586,
                            620,
                            FittedBox(
                              fit: BoxFit.contain,
                              child: BlockSemantics(
                                child: QuestionResultPanel(
                                  key: const ValueKey('question-result'),
                                  mistakes: mistakes,
                                  onNext: () {
                                    setState(() => showResult = false);
                                    next();
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );

  List<Widget> header() => [
    position(
      25 * 634 / 941,
      35 * 634 / 941,
      120 * 634 / 941,
      120 * 634 / 941,
      button('Back to map', 'back_button.png', () => Navigator.pop(context)),
    ),
    position(
      170 * 634 / 941,
      8 * 634 / 941,
      600 * 634 / 941,
      170 * 634 / 941,
      Image.asset(
        '${_buttons}subtraventure_header.png',
        fit: BoxFit.contain,
        key: const ValueKey('build-regroup-header'),
      ),
    ),
    position(
      780 * 634 / 941,
      65 * 634 / 941,
      140 * 634 / 941,
      90 * 634 / 941,
      Stack(
        key: const ValueKey('build-regroup-score-badge'),
        fit: StackFit.expand,
        children: [
          Image.asset('${_buttons}score_star.png'),
          Positioned(
            left: 52,
            top: 15,
            width: 32,
            height: 32,
            child: SceneText(
              '$score',
              singleLine: true,
              size: 25,
              key: const ValueKey('build-regroup-score'),
            ),
          ),
        ],
      ),
    ),
    for (var i = 0; i < 4; i++)
      scenePosition(
        (25 + i * 235) * 634 / 941,
        185 * 634 / 941,
        220 * 634 / 941,
        75 * 634 / 941,
        SessionStageButton(
          key: ValueKey('build-regroup-stage-$i'),
          index: i,
          selected: stage.index == i,
          onPressed: stageAccess.allows(i, stage.index)
              ? () => changeStage(BuildRegroupStage.values[i])
              : null,
        ),
      ),
  ];

  List<Widget> boardProgress() => [
    if (assessment || stage == BuildRegroupStage.explore)
      position(
        258,
        350,
        355,
        44,
        panel(
          padding: 5,
          SceneText(
            assessment
                ? '${stage == BuildRegroupStage.simulate ? 'Guided question' : 'Question'} ${questionIndex + 1} of 5'
                : '${61 - removed} = ${exchanged ? 5 : 6} tens + ${exchanged ? 11 - removed : 1} ${!exchanged ? 'one' : 'ones'}',
            size: 25,
            color: regroupingBlue,
            singleLine: true,
          ),
          key: const ValueKey('build-regroup-progress'),
        ),
      ),
  ];

  List<Widget> learnBoard() {
    final start = learnPage == 3 ? 53 : 42;
    final take = learnPage == 3 ? 6 : 7;
    return [
      position(
        15,
        430,
        605,
        515,
        Image.asset(
          '${buildRegroupAssets}panel_for_learn.png',
          key: const ValueKey('build-regroup-board'),
          fit: BoxFit.fill,
        ),
      ),
      position(
        169,
        482,
        300,
        45,
        SceneText(
          '$start − $take',
          size: 38,
          color: regroupingBlue,
          singleLine: true,
        ),
      ),
      for (var i = 0; i < 3; i++) ...[
        position(
          56 + i * 187,
          605,
          153,
          155,
          BuildRegroupBlockModel(
            tens: start ~/ 10 - (i == 0 ? 0 : 1),
            ones: start % 10 + (i == 0 ? 0 : 10) - (i == 2 ? take : 0),
          ),
        ),
        position(
          55 + i * 187,
          778,
          157,
          42,
          SceneText(
            i == 0
                ? '${start ~/ 10} tens, ${start % 10} ones'
                : i == 1
                ? '${start ~/ 10 - 1} tens, ${start % 10 + 10} ones'
                : '${start - take}',
            size: i == 2 ? 34 : 19,
            color: regroupingBlue,
          ),
        ),
      ],
    ];
  }

  Widget _blockAction({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback? onPressed,
    Key? key,
  }) => Tooltip(
    message: label,
    child: Semantics(
      button: true,
      label: label,
      enabled: onPressed != null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xffffe781), Color(0xffffa900), Color(0xffbf6500)],
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x663b2500),
              offset: Offset(0, 3),
              blurRadius: 2,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: FilledButton(
            key: key,
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              padding: EdgeInsets.zero,
              backgroundColor: Colors.transparent,
              disabledBackgroundColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(19),
              ),
            ),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(19),
                border: Border.all(color: const Color(0xfffffbdc), width: 2),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: onPressed == null
                      ? const [Color(0xffa6aaa6), Color(0xff616861)]
                      : [
                          Color.lerp(color, Colors.white, .28)!,
                          color,
                          Color.lerp(color, Colors.black, .28)!,
                        ],
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    left: 10,
                    right: 10,
                    top: 4,
                    height: 6,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0x99ffffff),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 27, color: Colors.white),
                          const SizedBox(width: 7),
                          Text(
                            label,
                            style: const TextStyle(
                              fontFamily: 'Fredoka',
                              fontWeight: FontWeight.w600,
                              fontSize: 26,
                              color: Colors.white,
                              shadows: [
                                Shadow(
                                  color: Color(0xff234422),
                                  offset: Offset(0, 2),
                                  blurRadius: 1,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _exploreGuide() => Row(
    key: const ValueKey('block-hand-guide'),
    children: [
      Icon(
        exchanged ? Icons.touch_app_rounded : Icons.swipe_right_alt_rounded,
        size: 52,
        color: const Color(0xff008d40),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: SceneText(
                exchanged
                    ? 'Tap a blue cube to take it away.'
                    : 'Drag 1 ten into the purple box.',
                size: 26,
                color: const Color(0xff542100),
              ),
            ),
            const SizedBox(height: 6),
            if (!exchanged)
              const Expanded(
                child: SceneText(
                  'Follow the moving hand.',
                  size: 23,
                  color: regroupingBlue,
                ),
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 8; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Container(
                        width: 25,
                        height: 25,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < removed
                              ? const Color(0xff00a63b)
                              : const Color(0xffffedb0),
                          border: Border.all(color: const Color(0xffbd8d17)),
                        ),
                        child: Center(
                          child: i < removed
                              ? const Icon(
                                  Icons.check,
                                  size: 19,
                                  color: Colors.white,
                                )
                              : FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '${i + 1}',
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xff542100),
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    ],
  );

  List<Widget> exploreBoard() => [
    position(
      15,
      410,
      605,
      535,
      Image.asset(
        '${buildRegroupAssets}panel_for_explore.png',
        key: const ValueKey('build-regroup-board'),
        fit: BoxFit.fill,
      ),
    ),
    position(
      281,
      536,
      82,
      78,
      DragTarget<int>(
        hitTestBehavior: HitTestBehavior.opaque,
        key: const ValueKey('exchange-target'),
        onWillAcceptWithDetails: (details) =>
            !exchanged && details.data >= 0 && details.data < 6,
        onAcceptWithDetails: (details) => exchange(details.data),
        builder: (context, candidates, rejected) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: candidates.isEmpty
                ? Colors.transparent
                : const Color(0x997ee86f),
            borderRadius: BorderRadius.circular(12),
            border: !exchanged
                ? Border.all(color: const Color(0xffffbd16), width: 3)
                : null,
            boxShadow: !exchanged
                ? const [BoxShadow(color: Color(0x66ffcd33), blurRadius: 10)]
                : null,
          ),
        ),
      ),
    ),
    for (var i = 0; i < 6; i++)
      AnimatedPositioned(
        key: ValueKey('explore-rod-$i'),
        duration: const Duration(milliseconds: 500),
        left: exchanged && exchangedRod == i ? 320 : 65 + i * 28.0,
        top:
            (exchanged && exchangedRod == i ? 560 : 516) +
            extraSceneHeight * .35,
        width: exchanged && exchangedRod == i ? 0 : 24,
        height: exchanged && exchangedRod == i ? 0 : 124,
        child: Semantics(
          label: 'Exchange tens rod ${i + 1}',
          button: !exchanged,
          child: GestureDetector(
            key: ValueKey('ten:$i'),
            onTap: exchanged ? null : () => exchange(i),
            child: Draggable<int>(
              // Test the finger position, independent of where the block was grabbed.
              dragAnchorStrategy: pointerDragAnchorStrategy,
              data: i,
              maxSimultaneousDrags: exchanged ? 0 : 1,
              feedback: const SizedBox(
                width: 20,
                height: 110,
                child: RegroupingBlock(ten: true),
              ),
              childWhenDragging: const SizedBox(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: RegroupingBlock(ten: true, glow: !exchanged && i == 0),
              ),
            ),
          ),
        ),
      ),
    for (var i = 0; i < 11; i++)
      AnimatedPositioned(
        key: ValueKey('explore-cube-$i'),
        duration: const Duration(milliseconds: 500),
        left: exchanged
            ? 403 + (i % 6) * 28.0
            : i == 0
            ? 460
            : 320,
        top:
            (exchanged
                ? 529 + (i ~/ 6) * 40.0
                : i == 0
                ? 579
                : 560) +
            extraSceneHeight * .35,
        width: exchanged || i == 0 ? 24 : 0,
        height: exchanged || i == 0 ? 28 : 0,
        child: ExcludeSemantics(
          excluding: !exchanged && i != 0 || removedCubes.contains(i),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: removedCubes.contains(i) || !exchanged && i != 0 ? 0 : 1,
            child: Semantics(
              label: 'Take away one cube ${i + 1}',
              button: exchanged && removed < 8 && !removedCubes.contains(i),
              child: GestureDetector(
                key: ValueKey('one:$i'),
                onTap: exchanged && removed < 8 && !removedCubes.contains(i)
                    ? () => removeCube(i)
                    : null,
                child: DecoratedBox(
                  key: ValueKey('guided-one-$i'),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    border:
                        exchanged &&
                            removed < 8 &&
                            i ==
                                List.generate(
                                  11,
                                  (j) => j,
                                ).firstWhere((j) => !removedCubes.contains(j))
                        ? Border.all(color: const Color(0xffffbf00), width: 3)
                        : null,
                    boxShadow:
                        exchanged &&
                            removed < 8 &&
                            i ==
                                List.generate(
                                  11,
                                  (j) => j,
                                ).firstWhere((j) => !removedCubes.contains(j))
                        ? const [
                            BoxShadow(
                              color: Color(0xffffd54f),
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: const RegroupingBlock(ten: false),
                ),
              ),
            ),
          ),
        ),
      ),
    position(
      58,
      663,
      527,
      30,
      Container(
        key: const ValueKey('explore-direction'),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xfffff8e7),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.orange, width: 2),
        ),
        child: SceneText(
          !exchanged
              ? 'Step 1: Tap or drag a ten to the break box.'
              : removed < 8
              ? 'Step 2: Take away 8 ones ($removed / 8).'
              : 'Step 3: Count the remaining blocks.',
          size: 20,
          singleLine: true,
        ),
      ),
    ),
    if (removed == 8) ...[
      position(
        134,
        718,
        366,
        88,
        const BuildRegroupBlockModel(tens: 5, ones: 3),
      ),
      position(
        188,
        812,
        258,
        29,
        const SceneText(
          '5 tens + 3 ones = 53',
          size: 27,
          color: regroupingBlue,
        ),
      ),
      position(
        197,
        850,
        240,
        52,
        _blockAction(
          label: counted ? 'Correct!' : 'Check blocks',
          icon: Icons.check_circle_rounded,
          color: const Color(0xff0bb733),
          key: const ValueKey('count-remaining'),
          onPressed: counted
              ? null
              : () {
                  setState(() {
                    counted = true;
                    support = null;
                  });
                  voice.speak('Correct! Five tens and three ones make 53.');
                },
        ),
      ),
    ] else
      position(78, 754, 478, 104, _exploreGuide()),
    position(
      207,
      924,
      220,
      52,
      _blockAction(
        label: 'Reset blocks',
        icon: Icons.restart_alt_rounded,
        color: const Color(0xff008eed),
        key: const ValueKey('reset-blocks'),
        onPressed: () {
          setState(() {
            exchanged = false;
            counted = false;
            removedCubes.clear();
            support = null;
          });
          voice.speak(narration);
        },
      ),
    ),
  ];

  List<Widget> questionBoard() {
    final guided = stage == BuildRegroupStage.simulate;
    if (!guided) return playBoard();
    final (start, take) = guidedModel;
    return [
      position(
        24,
        410,
        586,
        535,
        Image.asset(
          '${buildRegroupAssets}panel_for_${guided ? 'simulate' : 'play'}.png',
          key: const ValueKey('build-regroup-board'),
          fit: BoxFit.fill,
        ),
      ),
      position(
        78,
        451,
        478,
        guided ? 74 : 121,
        panel(
          key: const ValueKey('build-regroup-question'),
          padding: 8,
          color: const Color(0xffe6f6ff),
          SceneText(
            question.prompt,
            size: guided ? 29 : 43,
            color: regroupingBlue,
          ),
        ),
      ),
      if (guided) ...[
        position(
          78,
          542,
          216,
          145,
          BlockDiagram(
            tens: start ~/ 10,
            ones: start % 10,
            label: '$start before regrouping',
          ),
        ),
        position(
          296,
          580,
          42,
          55,
          const Icon(Icons.arrow_forward, color: Colors.orange, size: 40),
        ),
        position(
          340,
          542,
          216,
          145,
          BlockDiagram(
            tens: start ~/ 10 - 1,
            ones: start % 10 + 10,
            label: '$start after regrouping',
          ),
        ),
      ],
      for (var i = 0; i < question.options.length; i++)
        position(
          78 + (i % 2) * 246,
          (guided ? 704 : 610) + (i ~/ 2) * (guided ? 78 : 106),
          232,
          guided ? 70 : 90,
          answerButton(question.options[i]),
        ),
      if (answers.containsKey(questionKey))
        position(
          78,
          guided ? 860 : 825,
          478,
          guided ? 62 : 90,
          panel(
            key: const ValueKey('answer-feedback'),
            padding: 8,
            color: correct ? const Color(0xffe2ffdb) : const Color(0xffffefd4),
            SceneText(
              correct
                  ? 'Correct! ${question.answer}'
                  : 'Try again. $correction',
              size: 22,
              color: correct ? const Color(0xff086a24) : regroupingInk,
            ),
          ),
        ),
    ];
  }

  List<Widget> playBoard() => [
    position(
      24,
      410,
      586,
      535,
      Image.asset(
        '${buildRegroupAssets}panel_for_play.png',
        key: const ValueKey('build-regroup-board'),
        fit: BoxFit.fill,
      ),
    ),
    position(
      78,
      448,
      478,
      34,
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < 5; i++) ...[
            if (i > 0)
              Container(
                width: 27,
                height: 4,
                color: solved.contains('play:${i - 1}')
                    ? const Color(0xff20b24a)
                    : const Color(0xffe3c99a),
              ),
            Semantics(
              label:
                  'Challenge ${i + 1}${solved.contains('play:$i')
                      ? ', completed'
                      : i == playPage
                      ? ', current'
                      : ''}',
              child: AnimatedContainer(
                key: ValueKey('play-trail-$i'),
                duration: const Duration(milliseconds: 250),
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: solved.contains('play:$i')
                      ? const Color(0xff17af44)
                      : i == playPage
                      ? const Color(0xffffcf32)
                      : const Color(0xfffff4d6),
                  border: Border.all(color: const Color(0xffdf9c24), width: 2),
                ),
                child: Center(
                  child: solved.contains('play:$i')
                      ? const Icon(
                          Icons.star_rounded,
                          color: Colors.white,
                          size: 25,
                        )
                      : Text(
                          '${i + 1}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: regroupingInk,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
    position(
      78,
      493,
      478,
      55,
      panel(
        key: const ValueKey('build-regroup-question'),
        padding: 4,
        color: const Color(0xffe6f6ff),
        SceneText(
          question.prompt,
          size: 40,
          color: regroupingBlue,
          singleLine: true,
        ),
      ),
    ),
    position(
      78,
      558,
      478,
      182,
      BuildRegroupPlayBlocks(
        key: ValueKey('play-blocks:$playPage'),
        start: question.start!,
        takeAway: question.takeAway!,
        enabled: !correct && !showResult,
      ),
    ),
    for (var i = 0; i < question.options.length; i++)
      position(
        78 + (i % 2) * 246,
        752 + (i ~/ 2) * 70,
        232,
        60,
        answerButton(question.options[i]),
      ),
    position(
      78,
      891,
      478,
      44,
      panel(
        key: const ValueKey('answer-feedback'),
        padding: 5,
        color: answers.containsKey(questionKey) && !correct
            ? const Color(0xffffefd4)
            : const Color(0xfffff2ba),
        SceneText(
          answers.containsKey(questionKey)
              ? correct
                    ? 'Great work! ${question.answer} is correct!'
                    : 'Try again. $correction'
              : 'Use the blocks if you need them. Tap your answer!',
          size: 20,
          color: regroupingInk,
        ),
      ),
    ),
  ];

  Widget answerButton(String value) {
    final picked = answers[questionKey] == value;
    return OutlinedButton(
      key: ValueKey('answer:$value'),
      onPressed: correct ? null : () => answer(value),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(9),
        backgroundColor: picked
            ? correct
                  ? const Color(0xffb8ffa4)
                  : const Color(0xffffdbbd)
            : const Color(0xffe0f4ff),
        disabledBackgroundColor: picked
            ? const Color(0xffb8ffa4)
            : const Color(0xffe0f4ff),
        side: BorderSide(
          color: picked
              ? correct
                    ? Colors.green
                    : Colors.orange
              : const Color(0xff169ee9),
          width: 2,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      child: Row(
        children: [
          Expanded(child: SceneText(value, size: 31, color: regroupingBlue)),
          if (picked)
            Icon(
              correct ? Icons.check_circle : Icons.refresh,
              color: correct ? Colors.green : Colors.orange,
              size: 28,
            ),
        ],
      ),
    );
  }

  List<Widget> completion() => [
    position(
      24,
      410,
      586,
      535,
      Image.asset('${buildRegroupAssets}panel_for_play.png', fit: BoxFit.fill),
    ),
    position(
      74,
      461,
      486,
      90,
      const SceneText('Mission complete!', size: 44, color: Color(0xff08732d)),
    ),
    position(
      217,
      562,
      200,
      100,
      const Icon(Icons.stars_rounded, size: 100, color: Color(0xffffb900)),
    ),
    position(
      84,
      691,
      466,
      135,
      SceneText(
        '$score / 30 stars\nSimulate: $simulateStars / 15\nPlay: $playStars / 15',
        size: 28,
      ),
    ),
    position(
      178,
      857,
      278,
      52,
      FilledButton(
        onPressed: () => changeStage(BuildRegroupStage.learn),
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('Review the lesson'),
        ),
      ),
    ),
  ];

  List<Widget> footer() {
    final enabled =
        !showResult &&
        (stage == BuildRegroupStage.learn ||
            stage == BuildRegroupStage.explore && counted ||
            assessment && correct);
    if (stage == BuildRegroupStage.complete) {
      return [
        scenePosition(
          198,
          1475 * 634 / 941,
          238,
          105 * 634 / 941,
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to map', style: TextStyle(fontSize: 23)),
          ),
        ),
      ];
    }
    return [
      scenePosition(
        0,
        1475 * 634 / 941,
        634,
        197 * 634 / 941,
        SessionFooter(
          left: button('Hint', 'hint_button.png', hint),
          middle: button('Replay', 'replay_button.png', replay),
          right: button(
            'Next',
            'next_button.png',
            enabled ? next : null,
            key: const ValueKey('lesson-next'),
          ),
          secondary: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SizedBox(
                width: 250,
                child: button(
                  'Previous',
                  'previous_button.png',
                  stage == BuildRegroupStage.learn && learnPage == 0
                      ? null
                      : previous,
                ),
              ),

              const SizedBox.shrink(),
            ],
          ),
        ),
      ),
    ];
  }
}

/// Before/regroup/subtract columns use the same block values as narration.
class BuildRegroupBlockModel extends StatelessWidget {
  const BuildRegroupBlockModel({
    super.key,
    required this.tens,
    required this.ones,
  });
  final int tens, ones;
  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: '$tens tens and $ones ones',
    child: FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: 180,
        height: 144,
        child: Row(
          children: [
            for (var i = 0; i < tens; i++) ...[
              const SizedBox(width: 3),
              const SizedBox(
                width: 14,
                height: 120,
                child: RegroupingBlock(ten: true),
              ),
            ],
            const SizedBox(width: 7),
            Expanded(
              child: Wrap(
                spacing: 3,
                runSpacing: 4,
                children: List.generate(
                  ones,
                  (index) => const SizedBox(
                    width: 13,
                    height: 15,
                    child: RegroupingBlock(ten: false),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
