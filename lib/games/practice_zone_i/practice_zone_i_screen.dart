import '../shared/session_hint_dialog.dart';
import '../shared/session_completion_screen.dart';
import '../shared/session_layout.dart';

import 'package:flutter/material.dart';

import '../build_and_regroup_ii/session4_widgets.dart'
    show VerticalSubtractionEquation;
import '../regrouping/regrouping_widgets.dart';
import '../shared/fullscreen_session.dart';
import '../shared/game_progress.dart';
import '../shared/idle_drag_hint.dart';
import '../shared/narration_controller.dart';
import '../shared/question_result_panel.dart';
import 'practice_zone_i_controller.dart';
import 'practice_zone_i_audio.dart';
import 'practice_zone_i_lesson.dart';
import 'practice_zone_i_widgets.dart';

class PracticeZoneIScreen extends StatefulWidget {
  const PracticeZoneIScreen({
    super.key,
    this.narrationVolume = .58,
    this.controller,
    this.freshStart = false,
    this.narration,
  });
  final double narrationVolume;
  final bool freshStart;
  final PracticeZoneIController? controller;
  final NarrationController? narration;
  @override
  State<PracticeZoneIScreen> createState() => _PracticeZoneIScreenState();
}

class _PracticeZoneIScreenState extends State<PracticeZoneIScreen> {
  late final c = widget.controller ?? PracticeZoneIController();
  late final voice =
      widget.narration ?? NarrationController(volume: widget.narrationVolume);
  String? _workspaceLastNarration;
  bool _allowPop = false, _leaving = false;
  bool _workspaceKeypad = false;
  @override
  void initState() {
    super.initState();
    c.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!c.ready) await c.initialize(freshStart: widget.freshStart);
      if (mounted) _speak();
    });
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _speak() => voice.speak(
    c.stage == PracticeStage.explore && c.workspaceOpen
        ? _workspaceLastNarration ??
              practiceChallengeAudio[c.selectedCard!].intro
        : c.narration,
  );
  void _sayWorkspace(String text) {
    _workspaceLastNarration = text;
    voice.speak(text);
  }

  void _startChallenge() {
    _workspaceKeypad = false;
    c.startChallenge();
    _sayWorkspace(practiceChallengeAudio[c.selectedCard!].intro);
    _top();
  }

  void _backToCards() {
    c.backToCards();
    _workspaceLastNarration = null;
    _top();
    _speak();
  }

  void _resetWorkspace() {
    setState(() => _workspaceKeypad = false);
    c.resetBlocks();
    _sayWorkspace(practiceChallengeAudio[c.selectedCard!].intro);
  }

  void _showExplanation() {
    c.showExplanation();
    _sayWorkspace(
      c.workspace.explanation
          ? practiceZoneILesson.simulate[c.selectedCard!].explanation
          : practiceWorkspaceAudio['try_first']!,
    );
  }

  void _moveTen(int index) {
    final before = c.workspace.exchangedRod,
        removed = c.workspace.removedTens.length;
    c.tapTen(index);
    final w = c.workspace;
    if (before == null && w.exchangedRod != null) {
      _sayWorkspace(practiceWorkspaceAudio['exchanged']!);
    } else if (w.removedTens.length > removed && w.blocksComplete) {
      _sayWorkspace(practiceWorkspaceAudio['count']!);
    } else if (c.feedback == 'Subtract the ones first.') {
      _sayWorkspace(practiceWorkspaceAudio['ones_first']!);
    } else if (c.feedback == 'Keep the remaining tens. Count your answer.') {
      _sayWorkspace(practiceWorkspaceAudio['keep_tens']!);
    }
  }

  void _moveOne(int index) {
    final removed = c.workspace.removedOnes.length;
    c.tapOne(index);
    final w = c.workspace;
    if (w.removedOnes.length > removed) {
      if (w.blocksComplete) {
        _sayWorkspace(practiceWorkspaceAudio['count']!);
      } else if (!w.takingOnes) {
        _sayWorkspace(
          practiceWorkspaceAudio[c.selectedCard == 1
              ? 'medium_tens'
              : 'challenge_tens']!,
        );
      }
    } else if (c.feedback.startsWith('Not enough ones.')) {
      _sayWorkspace(practiceWorkspaceAudio['exchange_first']!);
    } else if (c.feedback.startsWith('You have removed enough ones.')) {
      _sayWorkspace(practiceWorkspaceAudio['enough_ones']!);
    }
  }

  void _select(PracticeStage stage) {
    c.selectStage(stage);
    _workspaceLastNarration = null;
    _top();
    _speak();
  }

  void _top() {}

  void _next() {
    if (c.stage == PracticeStage.complete) {
      _leave();
      return;
    }
    c.next();
    _top();
    _speak();
  }

  void _previous() {
    c.previous();
    _top();
    _speak();
  }

  void _hint() {
    final text = c.stage == PracticeStage.explore && c.workspaceOpen
        ? practiceChallengeAudio[c.selectedCard!].hint
        : c.hintMessage;
    showSessionHint(
      context,
      message: text,
      onReplay: () => voice.speak(text),
      onClose: () => voice.stop(),
    );
  }

  void _answer(String value) {
    c.answer(value);
    voice.speak(
      '${c.solved ? 'Correct!' : 'Try again.'} ${c.question.explanation}',
    );
  }

  void _submit() {
    if (c.stage == PracticeStage.play) {
      if (!c.inputComplete) {
        c.submitPlay();
        return;
      }
      _answer(int.parse(c.input).toString());
    } else {
      final tries = c.workspace.tries;
      c.submitExplore();
      final clips = practiceChallengeAudio[c.selectedCard!];
      _sayWorkspace(
        c.workspace.solved
            ? clips.correct
            : c.workspace.tries > tries
            ? clips.retry
            : practiceWorkspaceAudio['answer_needed']!,
      );
    }
  }

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    final saved = await c.flush();
    if (!mounted) return;
    if (!saved) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Progress could not be saved'),
          content: const Text(
            'Leave this practice anyway? Your completed lesson results are kept separately.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Stay'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Leave'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (leave != true) {
        _leaving = false;
        return;
      }
    }
    voice.stop();
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  void dispose() {
    c.removeListener(_changed);
    if (widget.controller == null) c.dispose();
    if (widget.narration == null) {
      voice.dispose();
    } else {
      voice.stop();
    }
    super.dispose();
  }

  String get prompt {
    if (c.feedback.isNotEmpty) return c.feedback;
    return switch (c.stage) {
      PracticeStage.learn => 'Check the ones place first.\nRegroup if needed.\nSubtract ones, then tens.\nCheck your answer.',
      PracticeStage.explore =>
        c.workspaceOpen
            ? 'Try the problem first.\nUse the tools if you need help.'
            : 'Choose one challenge.\nTry it first, then view the explanation.',
      PracticeStage.simulate =>
        !showAssessmentIntro(c.questionIndex, c.attempts, 'simulate')
            ? c.question.prompt
            : 'Let us solve mixed problems together.\nUse a hint if you need help.',
      PracticeStage.play =>
        !showAssessmentIntro(c.questionIndex, c.attempts, 'play')
            ? c.question.prompt
            : 'Complete the six-question mission.\nTry again after feedback.',
      PracticeStage.complete =>
        'Well done, Math Explorer!\nYou completed Practice Zone I.',
    };
  }

  @override
  Widget build(BuildContext context) => c.stage == PracticeStage.complete
      ? SessionCompletionScreen(
          sessionId: 'practice_zone_i',
          attempts: List.unmodifiable(c.attempts),
          narrationVolume: widget.narrationVolume,
          beforeLeave: () async {
            voice.stop();
            await c.flush();
          },
        )
      : _buildLesson(context);

  Widget _buildLesson(BuildContext context) => IdleDragHint(
    enabled:
        c.ready &&
        c.stage == PracticeStage.explore &&
        c.workspaceOpen &&
        !c.workspace.solved,
    tapTargetKey:
        c.workspaceOpen && (c.workspace.blocksComplete || c.inputComplete)
        ? const ValueKey('practice-check')
        : null,
    child: PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (popped, result) {
        if (!popped) _leave();
      },
      child: Stack(
        children: [
          Scaffold(
            body: FullscreenSession(
              background: 'assets/images/build&regroup/background_for_build&regroup.png',
              child: SafeArea(
                child: SessionPageLayout(
                  header: _header(),
                  tabs: _tabs(),
                  body: SessionActivity(
                    teacher: RegroupingTeacher(
                      key: const ValueKey('practice-teacher'),
                      narration: voice,
                      assetRoot: practiceAssets,
                    ),
                    message: prompt,
                    bubbleTextKey: c.feedback.isNotEmpty
                        ? const ValueKey('answer-feedback')
                        : null,
                    bubbleKey: const ValueKey('practice_zone_i-speech-bubble'),
                    board: !c.ready
                        ? const Center(child: CircularProgressIndicator())
                        : _body(),
                  ),
                  footer: _footer(),
                ),
              ),
            ),
          ),
          if (c.showResult)
            Positioned.fill(
              child: ColoredBox(
                color: const Color(0x66000000),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: c.extraPractice
                        ? Card(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.check_circle,
                                    color: practiceGreen,
                                    size: 68,
                                  ),
                                  const PracticeLabel(
                                    'Extra practice complete!',
                                    size: 26,
                                  ),
                                  const SizedBox(height: 16),
                                  PracticeAction(
                                    key: const ValueKey('practice-extra-next'),
                                    label: 'NEXT',
                                    icon: Icons.arrow_forward,
                                    onPressed: _next,
                                  ),
                                ],
                              ),
                            ),
                          )
                        : FittedBox(
                            fit: BoxFit.contain,
                            child: QuestionResultPanel(
                              mistakes: c.mistakes,
                              onNext: _next,
                            ),
                          ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _assetButton(
    String label,
    String asset,
    VoidCallback? onPressed, {
    Key? key,
    bool useAssetArtwork = false,
  }) => SizedBox(
    height: 48,
    child: SceneButton(
      key: key,
      label: label,
      useAssetArtwork: useAssetArtwork,
      asset: '$practiceButtons$asset',
      onPressed: onPressed,
    ),
  );
  Widget _header() => SessionHeader(
    fitScore: true,
    onBack: _leave,
    score: c.score,
    logoAsset: '${practiceButtons}subtraventure_header.png',
    scoreAsset: '${practiceButtons}score_star.png',
    backAsset: '${practiceButtons}back_button.png',
    logoKey: const ValueKey('practice-header'),
    scoreKey: const ValueKey('practice-score'),
  );
  Widget _tabs() => SessionStageTabs(
    selected: c.stage.index,
    enabled: c.ready,
    keyPrefix: 'practice-stage-',
    isUnlocked: (i) => c.unlocked(PracticeStage.values[i]),
    onSelect: (i) => _select(PracticeStage.values[i]),
  );
  Widget _body() => switch (c.stage) {
    PracticeStage.learn => Column(
      children: [
        Image.asset(
          '${practiceAssets}panel_for_learn.png',
          fit: BoxFit.contain,
          key: const ValueKey('practice-learn-panel'),
        ),
        const SizedBox(height: 6),
      ],
    ),
    PracticeStage.explore => c.workspaceOpen ? _workspace() : _cards(),
    PracticeStage.simulate => _simulate(),
    PracticeStage.play => _play(),
    PracticeStage.complete => _completion(),
  };
  Widget _cards() => PracticeFrame(
    title: 'CHOOSE A CHALLENGE',
    asset: 'panel_for_explore.png',
    child: Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < 3; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Semantics(
                    button: true,
                    selected: c.selectedCard == i,
                    label:
                        '${PracticeZoneIController.names[i]}: ${c.workspaces[i].start} minus ${c.workspaces[i].takeAway}',
                    child: InkWell(
                      key: ValueKey('practice-card-$i'),
                      onTap: () {
                        c.selectChallenge(i);
                        voice.speak(practiceChallengeAudio[i].selection);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: c.selectedCard == i
                                ? practiceGreen
                                : Colors.transparent,
                            width: 3,
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Stack(
                          children: [
                            Image.asset(
                              '${practiceAssets}choose_challenge/${['easy', 'medium', 'challenge'][i]}.png',
                              fit: BoxFit.contain,
                            ),
                            if (c.completedCards.contains(i))
                              const Positioned(
                                right: 4,
                                bottom: 4,
                                child: Icon(
                                  Icons.check_circle,
                                  color: practiceGreen,
                                  size: 30,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        PracticeSurface(
          color: const Color(0xffe8ffeb),
          border: const Color(0xff91dca2),
          child: PracticeLabel(
            c.selectedCard == null
                ? 'Tap a card to choose your challenge.'
                : 'Selected: ${PracticeZoneIController.names[c.selectedCard!]} • ${c.workspace.start} − ${c.workspace.takeAway}',
            size: 19,
          ),
        ),
        const SizedBox(height: 12),
        PracticeAction(
          key: const ValueKey('practice-start'),
          label: 'START CHALLENGE',
          icon: Icons.play_arrow,
          onPressed: c.selectedCard == null ? null : _startChallenge,
        ),
        const SizedBox(height: 12),
        PracticeLabel(
          '${c.completedCards.length} of 3 challenges completed',
          size: 16,
        ),
      ],
    ),
  );

  Widget _workspace() {
    final w = c.workspace;
    final name = PracticeZoneIController.names[c.selectedCard!];
    final exchange = w.needsExchange && w.exchangedRod == null;
    final entering = _workspaceKeypad || w.blocksComplete;
    Widget tool(String label, VoidCallback action, {Key? key}) => TextButton(
      key: key,
      onPressed: action,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        minimumSize: Size.zero,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900),
        ),
      ),
    );
    final tools = SizedBox(
      height: 30,
      child: Row(
        children: [
          Expanded(
            child: w.tries > 0
                ? tool(
                    'WHY?',
                    _showExplanation,
                    key: const ValueKey('practice-explanation'),
                  )
                : PracticeLabel(name.toUpperCase(), size: 13),
          ),
          tool('HINT', _hint),
          if (entering && !w.blocksComplete)
            IconButton(
              key: const ValueKey('practice-workspace-blocks'),
              tooltip: 'Back to blocks',
              onPressed: () => setState(() => _workspaceKeypad = false),
              padding: const EdgeInsets.all(3),
              constraints: const BoxConstraints.tightFor(width: 30, height: 30),
              icon: const Icon(Icons.view_module_rounded, size: 20),
            ),
          IconButton(
            tooltip: 'Reset blocks',
            onPressed: _resetWorkspace,
            padding: const EdgeInsets.all(3),
            constraints: const BoxConstraints.tightFor(width: 30, height: 30),
            icon: const Icon(Icons.restart_alt_rounded, size: 20),
          ),
        ],
      ),
    );
    return PracticeFrame(
      title: name == 'Challenge'
          ? 'CHALLENGE'
          : '${name.toUpperCase()} CHALLENGE',
      asset:
          'choose_challenge/${['easy', 'medium', 'challenge'][c.selectedCard!]}_boarder.png',
      child: entering
          ? PracticeNumberEntry(
              progress: tools,
              question: PracticeEquation(w.start, w.takeAway, size: 36),
              fields: PracticeAnswerFields(
                compact: true,
                digits: c.digits,
                focus: c.focus,
                onSelect: c.setFocus,
              ),
              onDigit: c.typeDigit,
              onBackspace: c.backspace,
              enabled: !w.solved,
              onSubmit: w.solved ? null : _submit,
              submitKey: const ValueKey('practice-check'),
              submitLabel: w.solved ? 'CORRECT!' : 'CHECK ANSWER',
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                tools,
                SizedBox(
                  height: 40,
                  child: PracticeSurface(
                    child: c.selectedCard == 1
                        ? SessionFit(
                            alignment: Alignment.center,
                            child: VerticalSubtractionEquation(
                              top: w.start,
                              bottom: w.takeAway,
                            ),
                          )
                        : PracticeEquation(w.start, w.takeAway, size: 28),
                  ),
                ),
                const SizedBox(height: 4),
                PracticeSurface(
                  color: const Color(0xfff5fff0),
                  border: const Color(0xff8bd99a),
                  child: PracticeBlockModel(
                    compact: true,
                    tens: w.start ~/ 10,
                    ones: w.cubeCount,
                    workspace: w,
                    onTen: _moveTen,
                    onOne: _moveOne,
                  ),
                ),
                const SizedBox(height: 4),
                DragTarget<int>(
                  hitTestBehavior: HitTestBehavior.opaque,
                  key: const ValueKey('practice-drop-zone'),
                  onWillAcceptWithDetails: (d) =>
                      !w.solved &&
                      (exchange
                          ? d.data < 100
                          : w.takingOnes
                          ? d.data >= 100
                          : d.data < 100 && !w.blocksComplete),
                  onAcceptWithDetails: (d) =>
                      d.data >= 100 ? _moveOne(d.data - 100) : _moveTen(d.data),
                  builder: (context, candidates, rejected) => Container(
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: candidates.isEmpty
                          ? const Color(0xfff0e4ff)
                          : const Color(0xffc2ffbd),
                      border: Border.all(
                        color: const Color(0xff9340f4),
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: PracticeLabel(
                          exchange
                              ? 'DROP 1 TEN TO EXCHANGE'
                              : w.takingOnes
                              ? 'TAKE AWAY ${w.takeAway % 10} ONES'
                              : 'TAKE AWAY ${w.takeAway ~/ 10} TENS',
                          size: 14,
                          color: const Color(0xff6825c4),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 34,
                  child: Row(
                    children: [
                      Expanded(
                        child: PracticeAction(
                          key: const ValueKey('practice-check'),
                          label: 'CHECK BLOCKS',
                          icon: Icons.check_circle_rounded,
                          onPressed: _submit,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: PracticeAction(
                          key: const ValueKey('practice-place-0'),
                          label: 'ANSWER',
                          icon: Icons.dialpad_rounded,
                          onPressed: () {
                            setState(() => _workspaceKeypad = true);
                            c.setFocus(0);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  bool _questionDone(int index) => c.attempts.any(
    (a) => a.stage == c.stage.name && a.question == index && a.correct,
  );
  Widget _progress({bool compact = false}) => Row(
    children: [
      for (var i = 0; i < 6; i++)
        Expanded(
          child: Container(
            height: compact ? 18 : 30,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _questionDone(i)
                  ? practiceGreen
                  : i == c.questionIndex
                  ? const Color(0xffffce3b)
                  : const Color(0xffdbdfe3),
              shape: BoxShape.circle,
            ),
            child: _questionDone(i)
                ? Icon(
                    Icons.check,
                    color: Colors.white,
                    size: compact ? 14 : 20,
                  )
                : Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontSize: compact ? 12 : 14,
                      fontWeight: FontWeight.w900,
                      color: practiceInk,
                    ),
                  ),
          ),
        ),
    ],
  );
  Widget _simulate() => PracticeFrame(
    title: c.extraPractice
        ? 'EXTRA PRACTICE'
        : 'GUIDED QUESTION ${c.questionIndex + 1} OF 6',
    asset: 'panel_for_simulate.png',
    child: Column(
      children: [
        _progress(compact: true),
        const SizedBox(height: 4),
        SizedBox(
          height: 44,
          child: PracticeSurface(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: PracticeEquation(
              c.question.start!,
              c.question.takeAway!,
              size: 36,
            ),
          ),
        ),
        const SizedBox(height: 4),
        PracticeSurface(
          color: const Color(0xffeafaff),
          border: const Color(0xff7dceff),
          child: Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: VerticalSubtractionEquation(
                    top: c.question.start!,
                    bottom: c.question.takeAway!,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: PracticeBlockModel(
                  compact: true,
                  tens: c.question.start! ~/ 10,
                  ones: c.question.start! % 10,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (context, box) => Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final option in c.question.options)
                SizedBox(
                  width: (box.maxWidth - 6) / 2,
                  height: 40,
                  child: ElevatedButton(
                    key: ValueKey('answer:$option'),
                    onPressed: c.solved ? null : () => _answer(option),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      backgroundColor: const Color(0xffdff5ff),
                      foregroundColor: practiceBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Color(0xff28b1f0)),
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: PracticeLabel(
                        option,
                        size: 26,
                        color: practiceBlue,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
  Widget _play() => PracticeFrame(
    title: c.extraPractice
        ? 'EXTRA PRACTICE'
        : 'MISSION ${c.questionIndex + 1} OF 6',
    asset: 'panel_for_play.png',
    child: PracticeNumberEntry(
      progress: _progress(compact: true),
      question: PracticeEquation(
        c.question.start!,
        c.question.takeAway!,
        size: 36,
      ),
      fields: PracticeAnswerFields(
        compact: true,
        digits: c.digits,
        focus: c.focus,
        onSelect: c.setFocus,
      ),
      onDigit: c.typeDigit,
      onBackspace: c.backspace,
      enabled: !c.solved,
      onSubmit: c.solved ? null : _submit,
      submitKey: const ValueKey('practice-submit'),
    ),
  );
  Widget _completion() => PracticeFrame(
    title: 'PRACTICE COMPLETE!',
    asset: 'panel_for_play.png',
    child: Column(
      children: [
        const Icon(Icons.emoji_events, color: Colors.amber, size: 70),
        const PracticeLabel('Great job!', size: 30, color: practiceGreen),
        const PracticeLabel('Practice Zone I Complete', size: 24),
        const SizedBox(height: 14),
        PracticeLabel('${c.score} / 30 stars', size: 28),
        PracticeLabel(
          'Simulate: ${earnedStageStars(c.attempts, 'simulate')} / 15\nPlay: ${earnedStageStars(c.attempts, 'play')} / 15',
          size: 18,
        ),
        const SizedBox(height: 10),
        PracticeLabel(
          '${c.correctAnswers} of 12 questions completed\n${c.attempts.length} answer attempts',
          size: 18,
        ),
        const SizedBox(height: 14),
        PracticeAction(
          label: 'RETURN TO MAP',
          icon: Icons.map,
          onPressed: _leave,
        ),
      ],
    ),
  );
  Widget _footer() {
    final workspace = c.stage == PracticeStage.explore && c.workspaceOpen;
    return SessionFooter(
      left: _assetButton('Hint', 'hint_button.png', _hint),
      middle: c.assessment
          ? _assetButton(
              'Previous',
              'previous_button.png',
              c.ready ? _previous : null,
              useAssetArtwork: true,
            )
          : _assetButton('Replay', 'replay_button.png', _speak),
      right: _assetButton(
        'Next',
        'next_button.png',
        c.ready && c.canNext ? _next : null,
        key: const ValueKey('lesson-next'),
      ),
      secondary: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (c.assessment) const Spacer(),
          if (!c.assessment)
            SizedBox(
              width: 250,
              child: _assetButton(
                'Previous',
                'previous_button.png',
                c.stage == PracticeStage.learn && c.learnPage == 0
                    ? null
                    : _previous,
              ),
            ),
          if (workspace)
            SizedBox(
              width: 325,
              child: _assetButton(
                'Back to cards',
                'previous_button.png',
                _backToCards,
              ),
            ),
          const SizedBox.shrink(),
        ],
      ),
    );
  }
}
