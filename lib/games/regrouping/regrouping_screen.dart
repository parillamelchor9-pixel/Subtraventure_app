import '../shared/session_hint_dialog.dart';
import '../shared/session_completion_screen.dart';
import '../shared/session_layout.dart';
import '../shared/idle_drag_hint.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../shared/fullscreen_session.dart';
import '../shared/game_progress.dart';
import '../shared/lesson_definition.dart';
import '../shared/narration_controller.dart';
import 'regrouping_lesson.dart';
import 'regrouping_widgets.dart';

enum RegroupingStage { learn, explore, simulate, play, complete }

class RegroupingScreen extends StatefulWidget {
  const RegroupingScreen({super.key, this.narrationVolume = 0.58});
  final double narrationVolume;
  @override
  State<RegroupingScreen> createState() => _RegroupingScreenState();
}

class _RegroupingScreenState extends State<RegroupingScreen> {
  final stageAccess = StageAccess(lessonId: 'regrouping');

  RegroupingStage stage = RegroupingStage.learn;
  int learnPage = 0, guidedPage = 0, playPage = 0;
  bool exchanged = false, counted = false;
  int exchangedRod = 0;
  final removedCubes = <int>{};
  int get removed => removedCubes.length;
  String? support;
  final attempts = <AnswerAttempt>[];
  final selections = <String, String>{};
  final solved = <String>{};
  late final voice = NarrationController(volume: widget.narrationVolume);
  double extraSceneHeight = 0;

  Widget position(
    double x,
    double y,
    double width,
    double height,
    Widget child,
  ) {
    if (y >= 980) {
      y += extraSceneHeight;
    } else if (stage == RegroupingStage.simulate && y >= 342) {
      // Leave the same teacher space in all teaching stages, then fit the
      // guided board between that space and the bottom navigation.
      const guidedScale = 555 / 669;
      y = 430 + (y - 342) * guidedScale + extraSceneHeight * .35;
      height *= guidedScale;
    } else {
      final boardTop = stage == RegroupingStage.play
          ? 330
          : stage == RegroupingStage.complete
          ? 350
          : 430;
      if (y >= boardTop) y += extraSceneHeight * .35;
    }
    return Positioned(
      left: x,
      top: y,
      width: width,
      height: height,
      child: child,
    );
  }

  static const learnPrompts = [
    '1 ten = 10 ones.\nWe can exchange one ten when there are not enough ones.',
    'Regrouping changes the representation, not the total value.',
    '32 = 3 tens + 2 ones.\nWe cannot take away 7 ones from only 2 ones.',
    'Exchange 1 ten for 10 ones.\n32 = 2 tens + 12 ones.',
    'Subtract the ones after regrouping.\n12 − 7 = 5. Two tens remain: 25.',
  ];

  bool get assessment =>
      stage == RegroupingStage.simulate || stage == RegroupingStage.play;
  int get questionIndex =>
      stage == RegroupingStage.simulate ? guidedPage : playPage;
  List<GameQuestion> get questions => stage == RegroupingStage.simulate
      ? regroupingLesson.simulate
      : regroupingLesson.play;
  GameQuestion get question => questions[questionIndex];
  String get questionKey => '${stage.name}:$questionIndex';
  bool get correct => assessment && solved.contains(questionKey);
  String? get selected => selections[questionKey];
  int get score => earnedSessionStars(attempts);
  int get simulateStars => earnedStageStars(attempts, 'simulate');
  int get playStars => earnedStageStars(attempts, 'play');
  int get firstTryCorrect => firstTryCorrectForStage(attempts, 'play');

  String get explorePrompt => counted
      ? '3 tens and 5 ones remain.\n42 − 7 = 35. Well done!'
      : !exchanged
      ? 'Tap a tens rod to break it into 10 ones.'
      : removed < 7
      ? 'Now take away 7 ones.\nTap the blue cubes: $removed of 7 removed.'
      : 'Count the blocks left.\nHow many tens and ones remain?';
  String get bubble =>
      support ??
      switch (stage) {
        RegroupingStage.learn => learnPrompts[learnPage],
        RegroupingStage.explore => explorePrompt,
        RegroupingStage.simulate =>
          !showAssessmentIntro(guidedPage, attempts, 'simulate')
              ? question.prompt
              : 'Think about what happens when one ten is exchanged.',
        RegroupingStage.play =>
          !showAssessmentIntro(playPage, attempts, 'play')
              ? question.prompt
              : 'Look at the ones digits.\nChoose Regroup or No regrouping.',
        RegroupingStage.complete =>
          'You completed Session 2. Keep practicing and checking your answers.',
      };
  String get narration => switch (stage) {
    RegroupingStage.learn => regroupingLesson.learn[learnPage],
    RegroupingStage.explore => regroupingLesson.exploreDialogue.single,
    RegroupingStage.simulate => assessmentNarration(
      regroupingLesson.simulateIntro,
      question.prompt,
      guidedPage,
      attempts,
      'simulate',
    ),
    RegroupingStage.play => assessmentNarration(
      regroupingLesson.playIntro,
      question.prompt,
      playPage,
      attempts,
      'play',
    ),
    RegroupingStage.complete =>
      'Well done, Math Explorer! You completed Regrouping with $score out of 30 stars. Simulate: $simulateStars out of 15. Play: $playStars out of 15.',
  };

  String get feedbackPrompt {
    if (stage == RegroupingStage.simulate) {
      return [
        'One ten is equal to 10 ones.',
        '42 has 4 tens and 2 ones.',
        'One ten was exchanged, so 4 tens became 3 tens.',
        '2 ones + 10 ones = 12 ones.',
        '12 − 7 = 5 ones. Three tens remain: 35.',
      ][guidedPage];
    }
    final ones = question.start! % 10;
    final take = question.takeAway! % 10;
    final available = '$ones ${ones == 1 ? 'one is' : 'ones are'}';
    return ones < take
        ? '$available not enough to take away $take ones, so regrouping is needed.'
        : '$available enough to take away $take ones. No regrouping is needed.';
  }

  @override
  void initState() {
    super.initState();
    final d = GameProgress.drafts['regrouping'];
    if (d != null && !GameProgress.canReview('regrouping')) {
      try {
        stage = RegroupingStage.values[d['stage'] as int];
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
        selections.addAll(Map<String, String>.from(d['selections'] as Map));
      } catch (_) {}
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) replay();
    });
  }

  @override
  void dispose() {
    GameProgress.saveDraft('regrouping', {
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
      'selections': Map.of(selections),
    });
    voice.dispose();
    super.dispose();
  }

  void replay() {
    setState(() => support = null);
    voice.speak(narration);
  }

  void changeStage(RegroupingStage value) {
    setState(() {
      stage = value;
      support = null;
    });
    voice.speak(narration);
  }

  void next() {
    if (stage == RegroupingStage.learn) {
      if (learnPage < 4) {
        setState(() => learnPage++);
        replay();
      } else {
        changeStage(RegroupingStage.explore);
      }
    } else if (stage == RegroupingStage.explore && counted) {
      changeStage(RegroupingStage.simulate);
    } else if (assessment && correct) {
      if (questionIndex < 4) {
        setState(() {
          if (stage == RegroupingStage.simulate) {
            guidedPage++;
          } else {
            playPage++;
          }
        });
        replay();
      } else if (stage == RegroupingStage.simulate) {
        changeStage(RegroupingStage.play);
      } else if (List.generate(5, (i) => 'play:$i').every(solved.contains)) {
        GameProgress.recordCompletion(
          'regrouping',
          GameResult(firstTryCorrect, 5, List.unmodifiable(attempts)),
        );
        changeStage(RegroupingStage.complete);
      }
    }
  }

  void previous() {
    if (stage == RegroupingStage.learn) {
      if (learnPage > 0) {
        setState(() => learnPage--);
        replay();
      }
    } else if (stage == RegroupingStage.explore) {
      changeStage(RegroupingStage.learn);
    } else if (assessment) {
      if (questionIndex > 0) {
        setState(() {
          if (stage == RegroupingStage.simulate) {
            guidedPage--;
          } else {
            playPage--;
          }
        });
        replay();
      } else {
        changeStage(
          stage == RegroupingStage.play
              ? RegroupingStage.simulate
              : RegroupingStage.explore,
        );
      }
    }
  }

  void hint() {
    final text = switch (stage) {
      RegroupingStage.learn => 'One ten has the same value as ten ones. Exchange one ten, then subtract the ones.',
      RegroupingStage.explore => explorePrompt,
      RegroupingStage.simulate => question.explanation,
      RegroupingStage.play =>
        selected == null
            ? 'Compare the ones digits. Do you have enough ones to subtract?'
            : question.explanation,
      RegroupingStage.complete => 'Try another session from the map.',
    };
    showSessionHint(
      context,
      message: text,
      onReplay: () => voice.speak(text),
      onClose: () => voice.stop(),
    );
  }

  void exchange(int rod) {
    if (exchanged) return;
    setState(() {
      exchanged = true;
      exchangedRod = rod;
      support = null;
    });
    voice.speak('Now you have 3 tens and 12 ones. Take away 7 ones.');
  }

  void takeOne(int cube) {
    if (!exchanged || removed == 7 || removedCubes.contains(cube)) return;
    setState(() {
      removedCubes.add(cube);
      support = null;
    });
    if (removed == 7) {
      voice.speak('Count what remains: 3 tens and 5 ones, which makes 35.');
    }
  }

  void answer(String value) {
    if (correct) return;
    final right = value == question.answer;
    final mistakes =
        mistakesForQuestion(attempts, stage.name, questionIndex) +
        (right ? 0 : 1);
    attempts.add(
      AnswerAttempt(
        stage.name,
        questionIndex,
        value,
        right,
        mistakes: mistakes,
        earnedStars: right ? starsForMistakes(mistakes) : null,
      ),
    );
    setState(() {
      selections[questionKey] = value;
      support = null;
      if (right) solved.add(questionKey);
    });
    voice.speak('${right ? 'Correct!' : 'Try again.'} ${question.explanation}');
  }

  Widget panel(
    Widget child, {
    Color color = const Color(0xedffffff),
    Key? key,
    EdgeInsets padding = const EdgeInsets.all(15),
  }) => Container(
    key: key,
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: Colors.white, width: 3),
    ),
    child: child,
  );
  Widget button(
    String label,
    String file,
    VoidCallback? onPressed, {
    Key? key,
  }) => SceneButton(
    key: key,
    label: label,
    asset: '$regroupingButtons$file',
    onPressed: onPressed,
  );

  @override
  Widget build(BuildContext context) => stage == RegroupingStage.complete
      ? SessionCompletionScreen(
          sessionId: 'regrouping',
          attempts: List.unmodifiable(attempts),
          narrationVolume: widget.narrationVolume,
          beforeLeave: () async {
            voice.stop();
          },
        )
      : _buildLesson(context);

  Widget _buildLesson(BuildContext context) => IdleDragHint(
    enabled: stage == RegroupingStage.explore && !counted,
    tapTargetKey: !exchanged
        ? null
        : removed < 7
        ? ValueKey(
            'one:${List.generate(12, (i) => i).firstWhere((i) => !removedCubes.contains(i))}',
          )
        : const ValueKey('count-remaining'),
    child: _buildContent(context),
  );

  Widget _buildContent(BuildContext context) => Scaffold(
    body: FullscreenSession(
      background:
          'assets/images/place_value/backgrounds/place_value_background.png',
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
                              key: const ValueKey('regrouping-teacher'),
                              narration: voice,
                              assetRoot: regroupingAssets,
                            ),
                            message: bubble,
                            bubbleKey: const ValueKey('regrouping-instruction'),
                            bubbleTextKey: const ValueKey(
                              'regrouping-instruction-text',
                            ),
                            board: SessionLegacyBoard(
                              bounds: switch (stage) {
                                RegroupingStage.learn => const Rect.fromLTWH(
                                  0,
                                  430,
                                  634,
                                  540,
                                ),
                                RegroupingStage.explore => const Rect.fromLTWH(
                                  0,
                                  319,
                                  634,
                                  661,
                                ),
                                RegroupingStage.simulate => const Rect.fromLTWH(
                                  0,
                                  430,
                                  634,
                                  555,
                                ),
                                RegroupingStage.play => const Rect.fromLTWH(
                                  0,
                                  330,
                                  634,
                                  655,
                                ),
                                RegroupingStage.complete => const Rect.fromLTWH(
                                  0,
                                  350,
                                  634,
                                  630,
                                ),
                              },
                              children: [
                                ...boardProgress(),
                                if (stage == RegroupingStage.learn)
                                  ...learnBoard(),
                                if (stage == RegroupingStage.explore)
                                  ...exploreBoard(),
                                if (assessment) ...questionBoard(),
                                if (stage == RegroupingStage.complete)
                                  ...completion(),
                              ],
                            ),
                          ),
                        ),
                        ...footer(),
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
        '${regroupingButtons}header_subraventure.png',
        key: const ValueKey('regrouping-header'),
      ),
    ),
    position(
      780 * 634 / 941,
      65 * 634 / 941,
      140 * 634 / 941,
      90 * 634 / 941,
      Stack(
        key: const ValueKey('regrouping-score-badge'),
        fit: StackFit.expand,
        children: [
          Image.asset('${regroupingButtons}star_score.png'),
          Positioned(
            left: 52,
            top: 15,
            width: 32,
            height: 32,
            child: SceneText(
              '$score',
              singleLine: true,
              size: 25,
              key: const ValueKey('regrouping-score'),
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
          key: ValueKey('regrouping-stage-$i'),
          index: i,
          selected: stage.index == i,
          onPressed: stageAccess.allows(i, stage.index)
              ? () => changeStage(RegroupingStage.values[i])
              : null,
        ),
      ),
  ];

  List<Widget> boardProgress() => [];

  List<Widget> learnBoard() => [
    position(
      15,
      430,
      605,
      540,
      Semantics(
        image: true,
        label: '32 minus 7. Before: 3 tens and 2 ones. After exchanging: 2 tens and 12 ones. 12 minus 7 is 5. The answer is 25.',
        child: Image.asset(
          key: const ValueKey('regrouping-board'),
          '${regroupingAssets}learn/border.png',
          fit: BoxFit.fill,
        ),
      ),
    ),
  ];

  List<Widget> exploreBoard() => [
    position(
      258,
      319,
      355,
      83,
      panel(
        key: const ValueKey('regrouping-summary'),
        SceneText(
          '${42 - removed} = ${exchanged ? 3 : 4} tens + ${exchanged ? 12 - removed : 2} ones',
          size: 32,
          color: regroupingBlue,
        ),
      ),
    ),
    position(
      15,
      430,
      605,
      480,
      Image.asset(
        '${regroupingAssets}explore/border.png',
        fit: BoxFit.fill,
        key: const ValueKey('regrouping-board'),
      ),
    ),
    // A ten can be exchanged by tapping a rod or dragging it into the purple target.
    position(
      281,
      583,
      82,
      115,
      DragTarget<int>(
        hitTestBehavior: HitTestBehavior.opaque,
        key: const ValueKey('exchange-target'),
        onWillAcceptWithDetails: (details) =>
            details.data >= 0 && details.data < 4 && !exchanged,
        onAcceptWithDetails: (details) => exchange(details.data),
        builder: (context, candidates, rejected) => AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: candidates.isEmpty
                ? Colors.transparent
                : const Color(0x997ee86f),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    ),
    for (var i = 0; i < 4; i++)
      AnimatedPositioned(
        key: ValueKey('explore-rod-$i'),
        duration: const Duration(milliseconds: 500),
        left: exchanged && i == exchangedRod ? 311 : 64 + i * 44.0,
        top:
            (exchanged && i == exchangedRod ? 608 : 554) +
            extraSceneHeight * .35,
        width: exchanged && i == exchangedRod ? 0 : 28,
        height: exchanged && i == exchangedRod ? 0 : 170,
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
                height: 100,
                child: RegroupingBlock(ten: true),
              ),
              childWhenDragging: const SizedBox(),
              child: RegroupingBlock(ten: true, glow: !exchanged && i == 0),
            ),
          ),
        ),
      ),
    for (var i = 0; i < 12; i++)
      AnimatedPositioned(
        key: ValueKey('explore-cube-$i'),
        duration: const Duration(milliseconds: 500),
        left: exchanged
            ? 413 + (i % 6) * 28.0
            : i < 2
            ? 447 + i * 48.0
            : 311,
        top:
            (exchanged
                ? 577 + (i ~/ 6) * 42.0
                : i < 2
                ? 649
                : 608) +
            extraSceneHeight * .35,
        width: exchanged || i < 2 ? 26 : 0,
        height: exchanged || i < 2 ? 30 : 0,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: removedCubes.contains(i) || !exchanged && i >= 2 ? 0 : 1,
          child: Semantics(
            excludeSemantics: removedCubes.contains(i),
            button: exchanged && removed < 7 && !removedCubes.contains(i),
            label: removedCubes.contains(i)
                ? 'Removed cube'
                : 'Take away one cube ${i + 1}',
            child: GestureDetector(
              key: ValueKey('one:$i'),
              onTap: exchanged && !removedCubes.contains(i) && removed < 7
                  ? () => takeOne(i)
                  : null,
              child: const RegroupingBlock(ten: false),
            ),
          ),
        ),
      ),
    // Cover the asset's static drag instruction with the current task.
    position(
      53,
      786,
      534,
      99,
      Container(
        key: const ValueKey('regrouping-explore-direction'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xfffff8df),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.orange, width: 2),
        ),
        child: SceneText(
          !exchanged
              ? 'Break a ten: tap a rod or drag it to the purple box.'
              : removed < 7
              ? 'Take away 7 ones: $removed / 7'
              : '3 tens + 5 ones = 35',
          size: 26,
        ),
      ),
    ),
    if (removed == 7)
      position(
        162,
        920,
        310,
        52,
        FilledButton(
          key: const ValueKey('count-remaining'),
          onPressed: counted
              ? null
              : () {
                  setState(() {
                    counted = true;
                    support = null;
                  });
                  voice.speak(
                    'Correct! Three tens and five ones make thirty five.',
                  );
                },
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              counted ? 'Correct! 42 − 7 = 35' : 'Check what remains',
            ),
          ),
        ),
      ),
  ];

  List<Widget> questionBoard() {
    final guided = stage == RegroupingStage.simulate;
    final options = question.options;
    final answered = selected != null;
    return [
      position(
        18,
        guided ? 342 : 330,
        598,
        guided ? 669 : 649,
        Image.asset(
          '${regroupingAssets}play/border.png',
          fit: BoxFit.fill,
          key: const ValueKey('regrouping-board'),
        ),
      ),
      position(
        guided ? 158 : 194,
        guided ? 350 : 335,
        guided ? 316 : 245,
        46,
        KeyedSubtree(
          key: const ValueKey('regrouping-question-heading'),
          child: SceneText(
            '${guided ? 'GUIDED QUESTION' : 'Question'} ${questionIndex + 1} of 5',
            singleLine: true,
            size: guided ? 25 : 27,
            color: guided ? regroupingBlue : regroupingInk,
          ),
        ),
      ),
      position(
        62,
        guided ? 435 : 425,
        510,
        guided ? 80 : 130,
        panel(
          key: const ValueKey('regrouping-question-prompt'),
          padding: guided
              ? const EdgeInsets.symmetric(horizontal: 14, vertical: 8)
              : const EdgeInsets.all(15),
          SceneText(
            question.prompt,
            size: guided ? 27 : 36,
            color: regroupingBlue,
          ),
          color: guided ? const Color(0xfffff4cc) : const Color(0xffe3f6ff),
        ),
      ),
      if (guided) ...[
        position(
          66,
          527,
          228,
          140,
          BlockDiagram(
            tens: guidedPage == 0
                ? 1
                : guidedPage == 4
                ? 3
                : 4,
            ones: guidedPage == 0
                ? 0
                : guidedPage == 4
                ? 12
                : 2,
            label: guidedPage == 0
                ? '1 ten'
                : guidedPage == 4
                ? '3 tens   12 ones'
                : '4 tens   2 ones',
          ),
        ),
        position(
          294,
          560,
          45,
          54,
          const Icon(Icons.arrow_forward, size: 44, color: Color(0xffffa000)),
        ),
        position(
          340,
          527,
          228,
          140,
          BlockDiagram(
            tens: guidedPage == 0
                ? 0
                : guidedPage == 1
                ? 4
                : 3,
            ones: guidedPage == 0
                ? 10
                : guidedPage == 1
                ? 2
                : guidedPage == 4
                ? 5
                : 12,
            label: guidedPage == 0
                ? '10 ones'
                : guidedPage == 1
                ? '42 = 4 tens + 2 ones'
                : guidedPage == 4
                ? '3 tens + 5 ones = 35'
                : '3 tens   12 ones',
          ),
        ),
      ],
      for (var i = 0; i < options.length; i++)
        position(
          64 + (i % 2) * 255,
          (guided ? 680 : 568) + (i ~/ 2) * 74,
          248,
          guided ? 65 : 103,
          answerButton(options[i]),
        ),
      if (answered)
        position(
          64,
          guided ? 838 : 687,
          505,
          guided ? 109 : 114,
          Container(
            key: const ValueKey('answer-feedback'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: correct
                  ? const Color(0xffe7ffdf)
                  : const Color(0xffffefd5),
              border: Border.all(
                color: correct ? Colors.green : Colors.orange,
                width: 2,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Icon(
                  correct ? Icons.check_circle : Icons.lightbulb,
                  size: 58,
                  color: correct ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SceneText(
                    '${correct ? 'Correct!' : 'Try again.'}\n$feedbackPrompt',
                    size: 24,
                    align: TextAlign.left,
                    color: correct ? const Color(0xff075a10) : regroupingInk,
                  ),
                ),
              ],
            ),
          ),
        ),
      // In independent practice, show the corrective block model only after an attempt.
      if (!guided && answered)
        position(
          64,
          816,
          505,
          137,
          panel(
            Row(
              children: [
                Expanded(
                  child: BlockDiagram(
                    tens: question.start! ~/ 10,
                    ones: question.start! % 10,
                    label: '${question.start} before subtraction',
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(
                    Icons.arrow_forward,
                    color: Colors.orange,
                    size: 35,
                  ),
                ),
                Expanded(
                  child: BlockDiagram(
                    tens: question.start! % 10 < question.takeAway! % 10
                        ? question.start! ~/ 10 - 1
                        : (question.start! - question.takeAway!) ~/ 10,
                    ones: question.start! % 10 < question.takeAway! % 10
                        ? question.start! % 10 + 10
                        : (question.start! - question.takeAway!) % 10,
                    label: question.start! % 10 < question.takeAway! % 10
                        ? '${question.start} after regrouping'
                        : '${question.start! - question.takeAway!} after subtraction',
                  ),
                ),
              ],
            ),
            color: const Color(0xffe9f8ff),
          ),
        ),
    ];
  }

  Widget answerButton(String option) {
    final picked = selected == option;
    final isRight = picked && correct;
    return OutlinedButton(
      key: ValueKey('answer:$option'),
      onPressed: correct ? null : () => answer(option),
      style: OutlinedButton.styleFrom(
        backgroundColor: picked
            ? isRight
                  ? const Color(0xffbbffad)
                  : const Color(0xffffd7ba)
            : const Color(0xffdff4ff),
        disabledBackgroundColor: isRight
            ? const Color(0xffbbffad)
            : const Color(0xffeef8ff),
        side: BorderSide(
          color: picked
              ? isRight
                    ? Colors.green
                    : Colors.orange
              : const Color(0xff139df1),
          width: isRight ? 4 : 2,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        padding: const EdgeInsets.all(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: SceneText(
              option,
              size: 31,
              color: isRight ? const Color(0xff075a10) : regroupingBlue,
            ),
          ),
          if (picked)
            Icon(
              isRight ? Icons.check_circle : Icons.refresh,
              color: isRight ? Colors.green : Colors.orange,
              size: 30,
            ),
        ],
      ),
    );
  }

  List<Widget> completion() => [
    position(
      18,
      350,
      598,
      600,
      Image.asset(
        '${regroupingAssets}play/border.png',
        fit: BoxFit.fill,
        key: const ValueKey('regrouping-board'),
      ),
    ),
    position(
      130,
      423,
      374,
      85,
      const SceneText('Mission complete!', size: 42, color: Color(0xff07852a)),
    ),
    position(
      170,
      525,
      294,
      100,
      const Icon(Icons.stars_rounded, size: 100, color: Color(0xffffb800)),
    ),
    position(
      84,
      654,
      466,
      120,
      SceneText(
        '$score / 30 stars\nSimulate: $simulateStars / 15\nPlay: $playStars / 15',
        size: 28,
      ),
    ),
    position(
      160,
      808,
      314,
      58,
      FilledButton(
        onPressed: () => changeStage(RegroupingStage.learn),
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('Review the lesson'),
        ),
      ),
    ),
  ];

  List<Widget> footer() {
    final enabled =
        stage == RegroupingStage.learn ||
        stage == RegroupingStage.explore && counted ||
        assessment && correct;
    if (stage == RegroupingStage.complete) {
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
                  stage == RegroupingStage.learn && learnPage == 0
                      ? null
                      : previous,
                ),
              ),
              if (stage == RegroupingStage.explore)
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: TextButton(
                      onPressed: () {
                        setState(() {
                          exchanged = false;
                          counted = false;
                          removedCubes.clear();
                          support = null;
                        });
                        voice.speak(narration);
                      },
                      child: const Text(
                        "Reset blocks",
                        style: TextStyle(fontSize: 28),
                      ),
                    ),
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
