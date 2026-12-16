import '../shared/session_hint_dialog.dart';
import '../shared/session_completion_screen.dart';
import '../shared/session_layout.dart';
import '../shared/idle_drag_hint.dart';
import '../shared/fullscreen_session.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../shared/game_progress.dart';
import '../shared/narration_controller.dart';
import '../shared/question_result_panel.dart';
import 'place_value_blocks.dart';
import 'place_value_lesson.dart';

enum PlaceValueStage { learn, explore, simulate, play }

const _assets = 'assets/images/place_value/';
const _ink = Color(0xff542100);
const _cream = Color(0xfffffbee);
const _numberBlue = Color(0xff005bc5);
const _numberGreen = Color(0xff00782a);
const _numberRed = Color(0xffdf2738);

class PlaceValueScreen extends StatefulWidget {
  const PlaceValueScreen({super.key, this.narrationVolume = 0.58});
  final double narrationVolume;
  @override
  State<PlaceValueScreen> createState() => _PlaceValueScreenState();
}

class _PlaceValueScreenState extends State<PlaceValueScreen> {
  final stageAccess = StageAccess(lessonId: 'place_value');

  PlaceValueStage stage = PlaceValueStage.learn;
  int learnPage = 0, buildPage = 0, guidedPage = 0, playPage = 0;
  int exploreTens = 0, exploreOnes = 0, playTens = 0, playOnes = 0;
  int playAttempts = 0;
  int get score => earnedSessionStars(attempts);
  int get simulateStars => earnedStageStars(attempts, 'simulate');
  int get playStars => earnedStageStars(attempts, 'play');
  int get firstTryCorrect => firstTryCorrectForStage(attempts, 'play');
  int get currentMistakes => mistakesForQuestion(
    attempts,
    stage == PlaceValueStage.simulate ? 'simulate' : 'play',
    stage == PlaceValueStage.simulate ? guidedPage : playPage,
  );
  bool showResult = false;
  bool buildChecked = false,
      guidedChecked = false,
      playChecked = false,
      completed = false;
  String? choice;
  String message = '';
  double displayScale = 1;
  (PlaceValueStage, int)? _dragOrigin;
  (PlaceValueStage, int) get _workspace =>
      (stage, stage == PlaceValueStage.play ? playPage : buildPage);
  bool get _canMoveBlocks =>
      !checked && !(completed && stage == PlaceValueStage.play);
  final attempts = <AnswerAttempt>[];
  late final voice = NarrationController(volume: widget.narrationVolume);
  static const buildTargets = [63, 25, 81];
  static const playTargets = [34, 58, 74, 69, 82];

  bool get usesAnswerChoices =>
      stage == PlaceValueStage.simulate ||
      stage == PlaceValueStage.play &&
          !placeValueLesson.play[playPage].answer.contains('tens and');
  bool get answerChecked =>
      stage == PlaceValueStage.simulate ? guidedChecked : playChecked;

  int get target => stage == PlaceValueStage.play
      ? playTargets[playPage]
      : buildTargets[buildPage];
  int get tens => stage == PlaceValueStage.play ? playTens : exploreTens;
  int get ones => stage == PlaceValueStage.play ? playOnes : exploreOnes;
  bool get checked =>
      stage == PlaceValueStage.play ? playChecked : buildChecked;
  String get board => switch (stage) {
    PlaceValueStage.learn => 'ui_panels/learn_panel.png',
    PlaceValueStage.explore => 'ui_panels/explore_panel.png',
    PlaceValueStage.simulate => 'ui_panels/simulate_panel.png',
    PlaceValueStage.play =>
      usesAnswerChoices
          ? 'ui_panels/simulate_panel.png'
          : 'ui_panels/challenge_panel.png',
  };

  String get prompt {
    if (message.isNotEmpty) return message;
    return switch (stage) {
      PlaceValueStage.learn => placeValueLesson.learn[learnPage],
      PlaceValueStage.explore =>
        'Drag ${target ~/ 10} tens rods into Tens and ${target % 10} ones cubes into Ones. Build $target.',
      PlaceValueStage.simulate => placeValueLesson.simulate[guidedPage].prompt,
      PlaceValueStage.play =>
        completed
            ? 'Mission complete! $score / 30 stars. Simulate: $simulateStars / 15. Play: $playStars / 15. Tap Next to return to the map.'
            : placeValueLesson.play[playPage].prompt,
    };
  }

  @override
  void initState() {
    super.initState();
    final d = GameProgress.drafts['place_value'];
    if (d != null && !GameProgress.canReview('place_value')) {
      try {
        stage = PlaceValueStage.values[d['stage'] as int];
        stageAccess.highest = d['highest'] as int;
        attempts.addAll((d['attempts'] as List).map(AnswerAttempt.fromJson));
        learnPage = d['learnPage'] as int;
        buildPage = d['buildPage'] as int;
        guidedPage = d['guidedPage'] as int;
        playPage = d['playPage'] as int;
        exploreTens = d['exploreTens'] as int;
        exploreOnes = d['exploreOnes'] as int;
        playTens = d['playTens'] as int;
        playOnes = d['playOnes'] as int;
        buildChecked = d['buildChecked'] as bool;
        guidedChecked = d['guidedChecked'] as bool;
        playChecked = d['playChecked'] as bool;
        if (guidedChecked) {
          choice = placeValueLesson.simulate[guidedPage].answer;
        }
      } catch (_) {}
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _replay();
    });
  }

  @override
  void dispose() {
    GameProgress.saveDraft('place_value', {
      'stage': stage.index,
      'highest': stageAccess.highest,
      'attempts': attempts.map((a) => a.toJson()).toList(),
      'learnPage': learnPage,
      'buildPage': buildPage,
      'guidedPage': guidedPage,
      'playPage': playPage,
      'exploreTens': exploreTens,
      'exploreOnes': exploreOnes,
      'playTens': playTens,
      'playOnes': playOnes,
      'buildChecked': buildChecked,
      'guidedChecked': guidedChecked,
      'playChecked': playChecked,
    });
    voice.dispose();
    super.dispose();
  }

  String get narration {
    if (message.isNotEmpty) return message;
    return switch (stage) {
      PlaceValueStage.learn => placeValueLesson.learn[learnPage],
      PlaceValueStage.explore =>
        buildPage == 0 ? placeValueLesson.exploreDialogue.single : prompt,
      PlaceValueStage.simulate => assessmentNarration(
        placeValueLesson.simulateIntro,
        placeValueLesson.simulate[guidedPage].prompt,
        guidedPage,
        attempts,
        'simulate',
      ),
      PlaceValueStage.play =>
        completed
            ? prompt
            : assessmentNarration(
                placeValueLesson.playIntro,
                placeValueLesson.play[playPage].prompt,
                playPage,
                attempts,
                'play',
              ),
    };
  }

  void _replay() => voice.speak(narration);

  void _switch(PlaceValueStage next) {
    setState(() {
      choice = null;
      stage = next;
      showResult = false;
      message = '';
    });
    _replay();
  }

  void _add(bool ten) {
    if (checked || completed && stage == PlaceValueStage.play) return;
    setState(() {
      message = '';
      if (stage == PlaceValueStage.play) {
        if (ten && playTens < 9) playTens++;
        if (!ten && playOnes < 9) playOnes++;
      } else {
        if (ten && exploreTens < 9) exploreTens++;
        if (!ten && exploreOnes < 9) exploreOnes++;
      }
    });
  }

  void _remove(bool ten) {
    if (checked) return;
    setState(() {
      message = '';
      if (stage == PlaceValueStage.play) {
        if (ten && playTens > 0) playTens--;
        if (!ten && playOnes > 0) playOnes--;
      } else {
        if (ten && exploreTens > 0) exploreTens--;
        if (!ten && exploreOnes > 0) exploreOnes--;
      }
    });
  }

  void _reset() {
    setState(() {
      choice = null;
      message = '';
      showResult = false;
      if (stage == PlaceValueStage.explore) {
        exploreTens = exploreOnes = 0;
        buildChecked = false;
      } else if (stage == PlaceValueStage.play) {
        if (completed) {
          completed = false;
          playPage = playAttempts = 0;
          attempts.removeWhere((a) => a.stage == 'play');
        }
        playTens = playOnes = 0;
        playChecked = false;
      } else if (stage == PlaceValueStage.simulate) {
        choice = null;
        guidedChecked = false;
      }
    });
    _replay();
  }

  void _hint() {
    final text = switch (stage) {
      PlaceValueStage.learn => 'The left digit counts tens. The right digit counts ones. Ten ones make one ten.',
      PlaceValueStage.explore =>
        '$target needs ${target ~/ 10} tens and ${target % 10} ones. Drag an extra block back to its tray.',
      PlaceValueStage.simulate =>
        placeValueLesson.simulate[guidedPage].explanation,
      PlaceValueStage.play =>
        playAttempts == 0 && !completed
            ? 'Try building the number on your own first. You can review a hint after your first attempt.'
            : placeValueLesson.play[playPage].explanation,
    };
    showSessionHint(
      context,
      message: text,
      onReplay: () => voice.speak(text),
      onClose: () => voice.stop(),
    );
  }

  void _check() {
    if (showResult) return;
    if (usesAnswerChoices) {
      if (answerChecked) {
        _next();
        return;
      }
      final q = stage == PlaceValueStage.simulate
          ? placeValueLesson.simulate[guidedPage]
          : placeValueLesson.play[playPage];
      if (choice == null) {
        setState(() => message = 'Choose an answer, then tap Check.');
        _replay();
        return;
      }
      final right = choice == q.answer;
      final mistakes = currentMistakes + (right ? 0 : 1);
      attempts.add(
        AnswerAttempt(
          stage.name,
          stage == PlaceValueStage.simulate ? guidedPage : playPage,
          choice!,
          right,
          mistakes: mistakes,
          earnedStars: right ? starsForMistakes(mistakes) : null,
        ),
      );
      setState(() {
        if (stage == PlaceValueStage.simulate) {
          guidedChecked = right;
        } else {
          playChecked = right;
          playAttempts++;
        }
        showResult = right;
        message = '${right ? 'Correct!' : 'Try again.'} ${q.explanation}';
      });
    } else {
      if (checked || completed) {
        _next();
        return;
      }
      final right = tens == target ~/ 10 && ones == target % 10;
      if (stage == PlaceValueStage.play) {
        final mistakes = currentMistakes + (right ? 0 : 1);
        attempts.add(
          AnswerAttempt(
            'play',
            playPage,
            '$tens tens and $ones ones',
            right,
            mistakes: mistakes,
            earnedStars: right ? starsForMistakes(mistakes) : null,
          ),
        );
        playAttempts++;
      }
      setState(() {
        if (stage == PlaceValueStage.play) {
          playChecked = right;
          showResult = right;
        } else {
          buildChecked = right;
        }
        message = right
            ? 'Correct! $target is ${target ~/ 10} tens and ${target % 10} ones.${stage == PlaceValueStage.play ? ' ${placeValueLesson.play[playPage].explanation}' : ''}'
            : 'Try again. Your blocks show ${tens * 10 + ones}. Build $target, then tap Check.';
      });
    }
    _replay();
  }

  void _next() {
    if (showResult) return;
    if (completed && stage == PlaceValueStage.play) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      message = '';
      switch (stage) {
        case PlaceValueStage.learn:
          if (learnPage < placeValueLesson.learn.length - 1) {
            learnPage++;
          } else {
            stage = PlaceValueStage.explore;
          }
        case PlaceValueStage.explore:
          if (!buildChecked) return;
          if (buildPage < buildTargets.length - 1) {
            buildPage++;
            exploreTens = exploreOnes = 0;
            buildChecked = false;
          } else {
            stage = PlaceValueStage.simulate;
          }
        case PlaceValueStage.simulate:
          if (!guidedChecked) return;
          if (guidedPage < placeValueLesson.simulate.length - 1) {
            guidedPage++;
            choice = null;
            guidedChecked = false;
          } else {
            stage = PlaceValueStage.play;
          }
        case PlaceValueStage.play:
          if (!playChecked) return;
          if (playPage < playTargets.length - 1) {
            playPage++;
            choice = null;
            playTens = playOnes = playAttempts = 0;
            playChecked = false;
          } else {
            completed = true;
            GameProgress.recordCompletion(
              'place_value',
              GameResult(
                firstTryCorrect,
                playTargets.length,
                List.unmodifiable(attempts),
              ),
            );
          }
      }
    });
    _replay();
  }

  @override
  Widget build(BuildContext context) =>
      completed && stage == PlaceValueStage.play
      ? SessionCompletionScreen(
          sessionId: 'place_value',
          attempts: List.unmodifiable(attempts),
          narrationVolume: widget.narrationVolume,
          beforeLeave: () async {
            voice.stop();
          },
        )
      : _buildLesson(context);

  Widget _buildLesson(BuildContext context) => IdleDragHint(
    enabled:
        (stage == PlaceValueStage.explore || stage == PlaceValueStage.play) &&
        !checked &&
        !showResult &&
        !completed &&
        (tens != target ~/ 10 || ones != target % 10),
    preferredData: tens < target ~/ 10 ? 10 : 1,
    dragSourceKey: tens > target ~/ 10
        ? const ValueKey('placed-ten:0')
        : ones > target % 10
        ? const ValueKey('placed-one:0')
        : null,
    dragTargetKey: tens > target ~/ 10
        ? const ValueKey('return-ten-tray')
        : ones > target % 10
        ? const ValueKey('return-one-tray')
        : null,
    child: _buildContent(context),
  );

  Widget _buildContent(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff17232d),
    body: FullscreenSession(
      background:
          'assets/images/place_value/backgrounds/place_value_background.png',
      child: SafeArea(
        child: Center(
          child: LayoutBuilder(
            builder: (context, constraints) {
              displayScale = math.min(
                constraints.maxWidth / 941,
                constraints.maxHeight / 1672,
              );
              return FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: 941,
                  height: 1672,
                  child: ClipRect(
                    child: Stack(
                      children: [
                        ..._header(),
                        Positioned(
                          left: 0,
                          top: 255,
                          width: 365,
                          height: 470,
                          child: _TalkingTeacher(narration: voice),
                        ),
                        Positioned(
                          left: 25,
                          top: 555,
                          width: 891,
                          height: 900,
                          child: Image.asset(
                            '$_assets$board',
                            key: const ValueKey('place-value-board'),
                            fit: BoxFit.fill,
                          ),
                        ),
                        _speechBubble(),
                        _textBox(
                          842,
                          80,
                          65,
                          60,
                          '$score',
                          key: const ValueKey('place-value-stars'),
                          size: 40,
                          fill: Colors.transparent,
                        ),
                        _hotspot(
                          'Back to map',
                          25,
                          35,
                          120,
                          120,
                          () => Navigator.pop(context),
                        ),
                        if (stage == PlaceValueStage.learn) ..._learnBoard(),
                        if (stage == PlaceValueStage.explore ||
                            stage == PlaceValueStage.play && !usesAnswerChoices)
                          ..._buildBoard(),
                        if (usesAnswerChoices) ..._simulateBoard(),
                        ..._footer(),
                        if (showResult &&
                            (stage == PlaceValueStage.simulate ||
                                stage == PlaceValueStage.play)) ...[
                          const Positioned.fill(
                            child: ModalBarrier(
                              dismissible: false,
                              color: Color(0x99000000),
                            ),
                          ),
                          Positioned(
                            left: 35,
                            top: 310,
                            width: 871,
                            height: 928,
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: BlockSemantics(
                                child: QuestionResultPanel(
                                  key: const ValueKey('question-result'),
                                  mistakes: currentMistakes,
                                  onNext: () {
                                    setState(() => showResult = false);
                                    _next();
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
              );
            },
          ),
        ),
      ),
    ),
  );

  List<Widget> _header() => [
    Positioned(
      left: 25,
      top: 35,
      width: 120,
      height: 120,
      child: Image.asset('${_assets}buttons/back_button.png'),
    ),
    Positioned(
      left: 170,
      top: 8,
      width: 600,
      height: 170,
      child: Image.asset(
        '${_assets}status/subraventure_elements.png',
        fit: BoxFit.contain,
      ),
    ),
    Positioned(
      left: 780,
      top: 65,
      width: 140,
      height: 90,
      child: Image.asset('${_assets}status/star_score_badge.png'),
    ),
    for (final item in PlaceValueStage.values)
      Positioned(
        left: 25 + item.index * 235,
        top: 185,
        width: 220,
        height: 75,
        child: SessionStageButton(
          index: item.index,
          selected: stage == item,
          onPressed: stageAccess.allows(item.index, stage.index)
              ? () => _switch(item)
              : null,
        ),
      ),
  ];

  Widget _speechBubble() => Positioned(
    left: 265,
    top: 270,
    width: 620,
    height: 275,
    child: TeacherSpeechSurface(
      key: const ValueKey('place-value-speech-bubble'),
      child: AnimatedBuilder(
        animation: voice,
        builder: (context, _) => Center(
          child: SessionFit(
            alignment: Alignment.center,
            child: _narrationText(),
          ),
        ),
      ),
    ),
  );

  Widget _narrationText() {
    final start = voice.spokenText == prompt
        ? voice.wordStart.clamp(0, prompt.length)
        : 0;
    final end = voice.spokenText == prompt
        ? voice.wordEnd.clamp(start, prompt.length)
        : 0;
    final style = const TextStyle(
      color: _ink,
      fontSize: 36,
      height: 1.24,
      fontWeight: FontWeight.w600,
    );
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: prompt.substring(0, start)),
          if (end > start)
            TextSpan(
              text: prompt.substring(start, end),
              style: const TextStyle(
                color: Color(0xff087bd8),
                backgroundColor: Color(0x66ffffff),
              ),
            ),
          TextSpan(text: prompt.substring(end)),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }

  Widget _textBox(
    double x,
    double y,
    double w,
    double h,
    String text, {
    Key? key,
    double size = 34,
    Color? fill,
    Color color = _ink,
    InlineSpan? textSpan,
    bool heavyNumbers = false,
    double radius = 0,
  }) => Positioned(
    key: key,
    left: x,
    top: y,
    width: w,
    height: h,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: w - 14,
            child: Text.rich(
              textSpan ?? TextSpan(text: text),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: size,
                height: 1.15,
                fontWeight: FontWeight.w900,
                color: color,
                shadows: heavyNumbers
                    ? [
                        Shadow(color: color, offset: const Offset(-0.7, 0)),
                        Shadow(color: color, offset: const Offset(0.7, 0)),
                      ]
                    : null,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  List<Widget> _learnBoard() => [
    _textBox(
      306,
      595,
      330,
      90,
      '47',
      size: 85,
      color: _numberBlue,
      heavyNumbers: true,
    ),
    _staticBlocks(100, 838, 350, 215, 4, true),
    _staticBlocks(500, 838, 350, 215, 7, false),
    _textBox(
      100,
      1070,
      350,
      55,
      '4 tens = 40',
      size: 35,
      color: _numberGreen,
      heavyNumbers: true,
    ),
    _textBox(
      500,
      1070,
      350,
      55,
      '7 ones = 7',
      size: 35,
      color: _numberBlue,
      heavyNumbers: true,
    ),
    _textBox(
      168,
      1180,
      606,
      104,
      '40 + 7 = 47',
      size: 60,
      textSpan: const TextSpan(
        children: [
          TextSpan(
            text: '40',
            style: TextStyle(
              color: _numberGreen,
              fontWeight: FontWeight.w900,
              shadows: [
                Shadow(color: _numberGreen, offset: Offset(-0.7, 0)),
                Shadow(color: _numberGreen, offset: Offset(0.7, 0)),
              ],
            ),
          ),
          TextSpan(text: ' + '),
          TextSpan(
            text: '7',
            style: TextStyle(
              color: _numberBlue,
              fontWeight: FontWeight.w900,
              shadows: [
                Shadow(color: _numberBlue, offset: Offset(-0.7, 0)),
                Shadow(color: _numberBlue, offset: Offset(0.7, 0)),
              ],
            ),
          ),
          TextSpan(text: ' = '),
          TextSpan(
            text: '47',
            style: TextStyle(
              color: _numberRed,
              fontWeight: FontWeight.w900,
              shadows: [
                Shadow(color: _numberRed, offset: Offset(-0.7, 0)),
                Shadow(color: _numberRed, offset: Offset(0.7, 0)),
              ],
            ),
          ),
        ],
      ),
    ),
  ];

  Widget _staticBlocks(
    double x,
    double y,
    double w,
    double h,
    int count,
    bool ten,
  ) => Positioned(
    left: x,
    top: y,
    width: w,
    height: h,
    child: Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const SizedBox(width: 16),
              PlaceValueBlock(ten: ten, height: 210, width: 48),
            ],
          ],
        ),
      ),
    ),
  );

  List<Widget> _buildBoard() => [
    _textBox(
      310,
      stage == PlaceValueStage.play ? 741 : 616,
      320,
      84,
      completed ? '$score / 30' : '$target',
      size: 70,
    ),
    if (stage == PlaceValueStage.play)
      _textBox(
        310,
        590,
        340,
        49,
        completed ? 'MISSION COMPLETE!' : 'CHALLENGE ${playPage + 1} / 5',
        size: 28,
      ),
    _dropColumn(true, 95, 858, 350, 244),
    _dropColumn(false, 508, 858, 330, 244),
    _supply(true, 95, 1196, 405, 204),
    _supply(false, 555, 1196, 275, 204),
  ];

  Widget _dropColumn(bool ten, double x, double y, double w, double h) =>
      Positioned(
        left: x,
        top: y,
        width: w,
        height: h,
        child: DragTarget<int>(
          hitTestBehavior: HitTestBehavior.opaque,
          key: ValueKey(ten ? 'tens-column' : 'ones-column'),
          onWillAcceptWithDetails: (details) =>
              _canMoveBlocks &&
              _dragOrigin == _workspace &&
              details.data == (ten ? 10 : 1) &&
              (ten ? tens : ones) < 9,
          onAcceptWithDetails: (_) => _add(ten),
          builder: (context, candidates, rejected) => AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: candidates.isEmpty
                  ? Colors.transparent
                  : const Color(0x553bc573),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              // The illustrated labels and bottom rims are part of the panel.
              // Keep the blocks in the clear space beneath those labels.
              padding: EdgeInsets.fromLTRB(
                10,
                stage == PlaceValueStage.play ? 42 : 12,
                10,
                stage == PlaceValueStage.play ? 16 : 38,
              ),
              child: Center(
                key: ValueKey('placed-${ten ? 'ten' : 'one'}-area'),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ten
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < tens; i++) ...[
                              if (i > 0) const SizedBox(width: 5),
                              _placedBlock(true, i),
                            ],
                          ],
                        )
                      : SizedBox(
                          width: 205,
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 5,
                            runSpacing: 7,
                            children: [
                              for (var i = 0; i < ones; i++)
                                _placedBlock(false, i),
                            ],
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _dragFeedback(bool ten, {bool placed = false}) => SizedBox(
    width: (ten ? (placed ? 32 : 36) : 65) * displayScale,
    height: (ten ? (placed ? 195 : 156) : 65) * displayScale,
    child: FittedBox(
      child: PlaceValueBlock(
        ten: ten,
        height: placed ? 195 : 156,
        width: placed ? 32 : 36,
      ),
    ),
  );

  Widget _placedBlock(bool ten, int index) => Semantics(
    label: 'Drag ${ten ? 'ten' : 'one'} ${index + 1} back to the tray',
    child: Draggable<int>(
      // Test the finger position, independent of where the block was grabbed.
      dragAnchorStrategy: pointerDragAnchorStrategy,
      key: ValueKey('placed-${ten ? 'ten' : 'one'}:$index'),
      data: ten ? -10 : -1,
      maxSimultaneousDrags: _canMoveBlocks ? 1 : 0,
      onDragStarted: () => _dragOrigin = _workspace,
      onDragEnd: (_) => _dragOrigin = null,
      feedback: _dragFeedback(ten, placed: true),
      childWhenDragging: Opacity(
        opacity: .25,
        child: PlaceValueBlock(ten: ten, height: 195, width: 32),
      ),
      child: PlaceValueBlock(ten: ten, height: 195, width: 32),
    ),
  );

  Widget _supply(bool ten, double x, double y, double w, double h) =>
      Positioned(
        left: x,
        top: y,
        width: w,
        height: h,
        child: DragTarget<int>(
          hitTestBehavior: HitTestBehavior.opaque,
          key: ValueKey('return-${ten ? 'ten' : 'one'}-tray'),
          onWillAcceptWithDetails: (details) =>
              _canMoveBlocks &&
              _dragOrigin == _workspace &&
              details.data == (ten ? -10 : -1) &&
              (ten ? tens : ones) > 0,
          onAcceptWithDetails: (_) => _remove(ten),
          builder: (context, candidates, rejected) => AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: candidates.isEmpty
                  ? Colors.transparent
                  : const Color(0x553bc573),
            ),
            child: Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: List.generate(
                  6,
                  (index) => Semantics(
                    label: 'Drag ${ten ? 'a ten' : 'a one'} to its column',
                    child: Draggable<int>(
                      // Test the finger position, independent of where the block was grabbed.
                      dragAnchorStrategy: pointerDragAnchorStrategy,
                      key: ValueKey('source-${ten ? 'ten' : 'one'}:$index'),
                      data: ten ? 10 : 1,
                      maxSimultaneousDrags: _canMoveBlocks ? 1 : 0,
                      onDragStarted: () => _dragOrigin = _workspace,
                      onDragEnd: (_) => _dragOrigin = null,
                      feedback: _dragFeedback(ten),
                      childWhenDragging: Opacity(
                        opacity: .3,
                        child: PlaceValueBlock(
                          ten: ten,
                          height: 156,
                          width: 36,
                        ),
                      ),
                      child: PlaceValueBlock(ten: ten, height: 156, width: 36),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  List<Widget> _simulateBoard() {
    final playing = stage == PlaceValueStage.play;
    final q = playing
        ? placeValueLesson.play[playPage]
        : placeValueLesson.simulate[guidedPage];
    final number = playing
        ? playTargets[playPage]
        : [47, 47, 63, 63, 52][guidedPage];
    return [
      _textBox(
        260,
        585,
        420,
        58,
        '${playing ? 'CHALLENGE' : 'GUIDED QUESTION'} ${(playing ? playPage : guidedPage) + 1} / 5',
        size: 30,
      ),
      _staticBlocks(105, 768, 340, 280, number ~/ 10, true),
      _staticBlocks(490, 768, 340, 280, number % 10, false),
      for (var i = 0; i < q.options.length; i++)
        Positioned(
          left: i.isEven ? 105 : 505,
          top: i < 2 ? 1140 : 1280,
          width: 330,
          height: 100,
          child: Semantics(
            button: true,
            label: q.options[i],
            child: GestureDetector(
              key: ValueKey('answer:${q.options[i]}'),
              onTap: answerChecked
                  ? null
                  : () => setState(() {
                      choice = q.options[i];
                      message = '';
                    }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                decoration: BoxDecoration(
                  color: choice == q.options[i]
                      ? const Color(0xffd9f1c8)
                      : _cream,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        q.options[i],
                        style: const TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                          color: Color(0xff0063bb),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ];
  }

  List<Widget> _footer() {
    final learn = stage == PlaceValueStage.learn;
    final middleLabel = switch (stage) {
      PlaceValueStage.learn => 'Replay',
      PlaceValueStage.explore => 'Reset',
      PlaceValueStage.simulate => 'Back',
      PlaceValueStage.play => 'Clear',
    };
    final right =
        learn ||
        checked && stage != PlaceValueStage.simulate ||
        guidedChecked && stage == PlaceValueStage.simulate ||
        completed;
    return [
      _hotspot('Hint', 25, 1475, 285, 105, _hint),
      _hotspot(middleLabel, 325, 1475, 285, 105, switch (stage) {
        PlaceValueStage.learn => _replay,
        PlaceValueStage.explore => _reset,
        PlaceValueStage.simulate => () => _switch(PlaceValueStage.explore),
        PlaceValueStage.play => _reset,
      }),
      _hotspot(
        right ? 'Next' : 'Check',
        625,
        1475,
        285,
        105,
        learn ? _next : _check,
      ),
    ];
  }

  Widget _hotspot(
    String label,
    double x,
    double y,
    double w,
    double h,
    VoidCallback action,
  ) => Positioned(
    left: x,
    top: y,
    width: w,
    height: h,
    child: Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: action,
          child: label == 'Back to map'
              ? const SizedBox.expand()
              : ['Hint', 'Replay', 'Next'].contains(label)
              ? Image.asset(
                  '${_assets}buttons/${label.toLowerCase()}_button.png',
                  fit: BoxFit.contain,
                )
              : Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xff70ed37),
                        Color(0xff0baa24),
                        Color(0xff007918),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: _cream, width: 4),
                    boxShadow: const [
                      BoxShadow(color: Color(0x66372100), offset: Offset(0, 5)),
                    ],
                  ),
                  child: Text(
                    label.toUpperCase(),
                    style: TextStyle(
                      color: label == 'Hint' ? _ink : Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
        ),
      ),
    ),
  );
}

class _TalkingTeacher extends StatefulWidget {
  const _TalkingTeacher({required this.narration});
  final NarrationController narration;

  @override
  State<_TalkingTeacher> createState() => _TalkingTeacherState();
}

class _TalkingTeacherState extends State<_TalkingTeacher>
    with SingleTickerProviderStateMixin {
  static const _frames = [
    'teacher_talk_01_closed_mouth.png',
    'teacher_talk_02_small_open_mouth.png',
    'teacher_talk_03_wide_open_mouth.png',
    'teacher_talk_02_small_open_mouth.png',
    'teacher_talk_04_smile_talk_mouth.png',
  ];
  late final AnimationController _mouth = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );

  @override
  void initState() {
    super.initState();
    widget.narration.addListener(_syncSpeaking);
    _syncSpeaking();
  }

  void _syncSpeaking() {
    if (widget.narration.speaking) {
      if (!_mouth.isAnimating) _mouth.repeat();
    } else {
      _mouth.stop();
      _mouth.value = 0;
    }
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant _TalkingTeacher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.narration != widget.narration) {
      oldWidget.narration.removeListener(_syncSpeaking);
      widget.narration.addListener(_syncSpeaking);
      _syncSpeaking();
    }
  }

  @override
  void dispose() {
    widget.narration.removeListener(_syncSpeaking);
    _mouth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _mouth,
    builder: (context, _) {
      final index = widget.narration.speaking
          ? (_mouth.value * _frames.length).floor() % _frames.length
          : 0;
      return Image.asset(
        'assets/images/shared/teacher_talking_frames/${_frames[index]}',
        key: ValueKey('teacher-frame-$index'),
        fit: BoxFit.contain,
        alignment: Alignment.bottomLeft,
        gaplessPlayback: true,
      );
    },
  );
}
