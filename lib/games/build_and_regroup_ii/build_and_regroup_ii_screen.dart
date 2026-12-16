import '../place_value/place_value_blocks.dart';
import '../shared/session_hint_dialog.dart';
import '../shared/session_completion_screen.dart';
import '../shared/session_layout.dart';
import '../shared/idle_drag_hint.dart';

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game_catalog.dart';
import '../shared/lesson_screen.dart';
import '../shared/game_progress.dart';
import '../shared/narration_controller.dart';
import '../regrouping/regrouping_widgets.dart' show SceneButton;
import '../shared/question_result_panel.dart';
import '../shared/teacher_audio_service.dart'
    show normalizeNarration, splitNarration;
import 'session4_content.dart';
import 'session4_controller.dart';
import 'session4_widgets.dart';
export 'session4_content.dart' show BuildRegroupStage;
export 'session4_widgets.dart' show BaseTenModel, VerticalSubtractionEquation;

class BuildAndRegroupIIScreen extends StatefulWidget {
  const BuildAndRegroupIIScreen({
    super.key,
    this.narrationVolume = .58,
    this.controller,
    this.freshStart = false,
  });
  final double narrationVolume;
  final bool freshStart;
  final Session4Controller? controller;
  @override
  State<BuildAndRegroupIIScreen> createState() =>
      _BuildAndRegroupIIScreenState();
}

class _BuildAndRegroupIIScreenState extends State<BuildAndRegroupIIScreen> {
  late final Session4Controller c = widget.controller ?? Session4Controller();
  late final voice = _Session4NarrationController(
    volume: widget.narrationVolume,
  );
  bool _precached = false, _allowPop = false, _leaving = false;
  @override
  void initState() {
    super.initState();
    c.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!c.ready) await c.initialize(freshStart: widget.freshStart);
      if (mounted) _speak();
    });
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precached) return;
    _precached = true;
    final paths = [
      'assets/images/build&regroup/background_for_build&regroup.png',
      for (final stage in ['learn', 'explore', 'simulate', 'play'])
        '${session4Assets}panel_for_$stage.png',
      for (final file in [
        'back_button',
        'hint_button',
        'next_button',
        'previous_button',
        'score_star',
        'subtraventure_header',
      ])
        '$session4Elements$file.png',
      for (final frame in [
        '01_closed_mouth',
        '02_small_open_mouth',
        '03_wide_open_mouth',
        '04_smile_talk_mouth',
      ])
        'assets/images/shared/teacher_talking_frames/teacher_talk_$frame.png',
    ];
    for (final path in paths) {
      precacheImage(AssetImage(path), context);
    }
  }

  @override
  void dispose() {
    c.removeListener(_refresh);
    voice.dispose();
    if (widget.controller == null) c.dispose();
    super.dispose();
  }

  void _speak() => voice.speak(c.hintText ?? c.narration);
  void _select(BuildRegroupStage stage) {
    if (!c.ready) return;
    if (!c.changeStage(stage)) {
      c.invalid('Finish the previous activity to open this part.');
      return;
    }
    _speak();
  }

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    final saved = await c.store.flush();
    if (!mounted) return;
    if (!saved) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Leave this activity?'),
          content: const Text(
            'The latest progress could not be saved. Stay here to keep working, or leave the activity.',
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
      if (leave != true) {
        _leaving = false;
        return;
      }
    }
    if (!mounted) return;
    voice.stop();
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> _resetSession() async {
    final reset = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replay the whole session?'),
        content: const Text(
          'Start these activities again? Your completed map unlock stays available.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep progress'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Start again'),
          ),
        ],
      ),
    );
    if (reset == true && mounted) {
      c.resetSession();
      _speak();
    }
  }

  Future<void> _continue() async {
    final index = lessons.indexWhere(
      (lesson) => lesson.id == 'build_and_regroup_ii',
    );
    if (index < 0 || index + 1 >= lessons.length) return;
    await c.store.flush();
    await GameProgress.flush();
    voice.stop();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => LessonScreen(
          lesson: lessons[index + 1],
          narrationVolume: widget.narrationVolume,
        ),
      ),
    );
  }

  bool get _hasNextSession {
    final index = lessons.indexWhere(
      (lesson) => lesson.id == 'build_and_regroup_ii',
    );
    return index >= 0 && index + 1 < lessons.length;
  }

  @override
  Widget build(BuildContext context) => c.stage == BuildRegroupStage.complete
      ? SessionCompletionScreen(
          sessionId: 'build_and_regroup_ii',
          attempts: List.unmodifiable(c.attempts),
          narrationVolume: widget.narrationVolume,
          beforeLeave: () async {
            voice.stop();
            await c.store.flush();
          },
        )
      : _buildLesson(context);

  Widget _buildLesson(BuildContext context) => IdleDragHint(
    interval: const Duration(seconds: 2),
    handWidth: 42,
    dragSourceKey: c.exchangedRod == null ? const ValueKey('ten:0') : null,
    dragTargetKey: c.exchangedRod == null
        ? const ValueKey('exchange-target')
        : null,
    enabled:
        c.stage == BuildRegroupStage.explore &&
        c.exploreStep >= 3 &&
        !c.counted,
    tapTargetKey: c.exchangedRod == null
        ? null
        : c.removedOnes.length < 8
        ? ValueKey(
            'one:${List.generate(13, (i) => i).firstWhere((i) => !c.removedOnes.contains(i))}',
          )
        : c.removedTen == null
        ? ValueKey(
            'ten:${List.generate(4, (i) => i).firstWhere((i) => i != c.exchangedRod)}',
          )
        : const ValueKey('count-remaining'),
    child: _buildContent(context),
  );

  Widget _buildContent(BuildContext context) => PopScope(
    canPop: _allowPop,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) _leave();
    },
    child: Stack(
      children: [
        Session4Scaffold(
          header: Session4Header(score: c.score, onBack: _leave),
          tabs: Session4StageTabs(
            stage: c.stage,
            unlocked: c.unlocked,
            onSelect: _select,
          ),
          footer: c.ready ? _footer() : const SizedBox(height: 48),
          body: !c.ready
              ? const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              : SessionActivity(
                  teacher: AnimatedTeacher(narration: voice),
                  message: c.bubble,
                  bubbleKey: const ValueKey('build-regroup-ii-instruction'),
                  board: _stagePanel(),
                ),
        ),
        if (c.showResult && c.assessment) ...[
          const Positioned.fill(
            child: ModalBarrier(dismissible: false, color: Color(0x99000000)),
          ),
          Positioned.fill(
            child: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: BlockSemantics(
                      child: QuestionResultPanel(
                        key: const ValueKey('question-result'),
                        mistakes: c.mistakes,
                        onNext: () {
                          c.dismissResult();
                          _speak();
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );

  Widget _stagePanel() {
    if (c.stage == BuildRegroupStage.complete) {
      return Session4Panel(
        stage: c.stage,
        title: 'SESSION COMPLETE',
        child: Session4CompletionDialog(
          stars: c.score,
          correct: c.correctAnswers,
          attempts: c.attempts.length,
          onReplay: _resetSession,
          onMap: _leave,
          onContinue: _hasNextSession ? _continue : null,
        ),
      );
    }
    if (c.stage == BuildRegroupStage.learn) return _learn();
    if (c.stage == BuildRegroupStage.explore) return _explore();
    return _assessment();
  }

  Widget _learn() {
    final top = c.learnPage == 3 ? 64 : 52;
    final bottom = c.learnPage == 3 ? 28 : 27;
    return Session4Panel(
      stage: c.stage,
      title: 'LEARN ${c.learnPage + 1} / 4',
      pinned: Row(
        children: [
          Expanded(
            child: Text(
              '$top − $bottom',
              style: const TextStyle(
                fontSize: 46,
                fontWeight: FontWeight.w900,
                color: session4Blue,
              ),
            ),
          ),
          SizedBox(
            height: 110,
            width: 130,
            child: FittedBox(
              fit: BoxFit.contain,
              child: VerticalSubtractionEquation(top: top, bottom: bottom),
            ),
          ),
        ],
      ),
      child: Column(
        children: [
          TweenAnimationBuilder<double>(
            key: ValueKey('learn:${c.learnPage}:${c.replayToken}'),
            tween: Tween(begin: .5, end: 1),
            duration: const Duration(milliseconds: 350),
            builder: (context, value, child) =>
                Opacity(opacity: value, child: child),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final step
                    in (c.learnPage == 0
                        ? [0]
                        : c.learnPage == 1
                        ? [0, 1]
                        : c.learnPage == 2
                        ? [1, 2]
                        : [0, 1, 2]))
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Column(
                        children: [
                          FittedBox(
                            child: Text(
                              ['BEFORE', 'REGROUP', 'SUBTRACT'][step],
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: session4Blue,
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 230,
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: SizedBox(
                                width: 150,
                                child: BaseTenModel(
                                  captionSize: 20,
                                  tens: step == 0
                                      ? top ~/ 10
                                      : top ~/ 10 -
                                            1 -
                                            (step == 2 ? bottom ~/ 10 : 0),
                                  ones:
                                      top % 10 +
                                      (step == 0 ? 0 : 10) -
                                      (step == 2 ? bottom % 10 : 0),
                                  caption: step == 2
                                      ? 'Answer: ${top - bottom}'
                                      : '${top ~/ 10 - (step == 0 ? 0 : 1)} tens\n${top % 10 + (step == 0 ? 0 : 10)} ones',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 5,
            runSpacing: 5,
            children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0)
                  const Icon(
                    Icons.arrow_forward,
                    size: 18,
                    color: session4Blue,
                  ),
                Text(
                  ['Line up', 'Regroup', 'Subtract ones', 'Subtract tens'][i],
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: session4Ink,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _exploreTray(String title, Color tint, Widget blocks) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: tint,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xffe9b742), width: 2),
    ),
    child: Column(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w900,
            color: session4Ink,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(height: 148, child: Center(child: blocks)),
      ],
    ),
  );

  Widget _exploreTen(int i) => Semantics(
    label: c.exchangedRod == null
        ? 'Exchange tens rod ${i + 1}'
        : 'Take away tens rod ${i + 1}',
    button: true,
    child: GestureDetector(
      key: ValueKey('ten:$i'),
      onTap: () => c.tapTen(i),
      child: Draggable<int>(
        // Test the finger position, independent of where the block was grabbed.
        dragAnchorStrategy: pointerDragAnchorStrategy,
        data: i,
        maxSimultaneousDrags: c.exploreStep >= 3 && c.exchangedRod == null
            ? 1
            : 0,
        feedback: const Material(
          color: Colors.transparent,
          child: SizedBox(
            width: 48,
            height: 144,
            child: Center(
              child: SizedBox(
                width: 30,
                height: 130,
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: PlaceValueBlock(ten: true),
                ),
              ),
            ),
          ),
        ),
        childWhenDragging: const SizedBox(width: 48, height: 144),
        child: const SizedBox(
          width: 48,
          height: 144,
          child: Center(
            child: SizedBox(
              width: 30,
              height: 130,
              child: FittedBox(
                fit: BoxFit.contain,
                child: PlaceValueBlock(ten: true),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _exploreOne(int i) => Semantics(
    label: 'Take away one cube ${i + 1}',
    button: true,
    child: InkWell(
      key: ValueKey('one:$i'),
      onTap: () => c.tapOne(i),
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 48,
        height: 44,
        child: Center(
          child: TweenAnimationBuilder<double>(
            key: ValueKey('cube:$i'),
            tween: Tween(begin: .4, end: 1),
            duration: const Duration(milliseconds: 300),
            builder: (context, value, child) =>
                Transform.scale(scale: value, child: child),
            child: const SizedBox(
              width: 34,
              height: 34,
              child: FittedBox(
                fit: BoxFit.contain,
                child: PlaceValueBlock(ten: false),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _explore() => Session4Panel(
    stage: c.stage,
    title: 'EXPLORE ${c.exploreStep + 1} / 5',
    pinned: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xffe6f5ff),
              borderRadius: BorderRadius.circular(14),
            ),
            child: c.exploreStep >= 1
                ? const SizedBox(
                    height: 118,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: SizedBox(
                        width: 180,
                        child: BaseTenModel(
                          key: ValueKey('session4-subtrahend'),
                          tens: 1,
                          ones: 8,
                          color: session4Blue,
                          caption: 'Take away 18',
                        ),
                      ),
                    ),
                  )
                : const SizedBox(
                    height: 118,
                    child: Center(
                      child: Text(
                        '43 is ready!',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                          color: session4Ink,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 18),
        const Column(
          children: [
            Text(
              'T   O',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: session4Ink,
              ),
            ),
            SizedBox(height: 6),
            VerticalSubtractionEquation(
              key: ValueKey('session4-vertical-equation'),
              top: 43,
              bottom: 18,
            ),
          ],
        ),
      ],
    ),
    child: Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
          decoration: BoxDecoration(
            color: const Color(0xfffff0b7),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${c.tens * 10 + c.ones} = ${c.tens} tens + ${c.ones} ones',
            key: const ValueKey('build-regroup-ii-progress'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              color: session4Ink,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 4,
              child: _exploreTray(
                'TENS',
                const Color(0xfffff8df),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 4; i++)
                      if (i != c.exchangedRod && i != c.removedTen)
                        _exploreTen(i),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 5,
              child: _exploreTray(
                'ONES',
                const Color(0xfffff8df),
                Wrap(
                  spacing: 2,
                  runSpacing: 4,
                  alignment: WrapAlignment.center,
                  children: [
                    for (var i = 0; i < (c.exchangedRod == null ? 3 : 13); i++)
                      if (!c.removedOnes.contains(i)) _exploreOne(i),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (c.exploreStep >= 3 && c.exchangedRod == null)
          DragTarget<int>(
            hitTestBehavior: HitTestBehavior.opaque,
            key: const ValueKey('exchange-target'),
            onWillAcceptWithDetails: (details) =>
                details.data >= 0 && details.data < 4 && c.exchangedRod == null,
            onAcceptWithDetails: (details) => c.tapTen(details.data),
            builder: (context, candidates, rejected) => Container(
              height: 62,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: candidates.isEmpty
                    ? const Color(0xfff2e3ff)
                    : const Color(0xffb8f5ab),
                border: Border.all(color: const Color(0xffb364e1), width: 2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'Drop 1 ten here',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Color(0xff7831a5),
                ),
              ),
            ),
          ),
        if (c.exchangedRod != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xffeaffdf),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              c.counted
                  ? 'Correct! 2 tens + 5 ones = 25'
                  : c.finalBlocksReady
                  ? 'Count the remaining tens and ones. Tap Check.'
                  : 'Take away: ${c.removedOnes.length} / 8 ones   |   ${c.removedTen == null ? 0 : 1} / 1 ten',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xff096f2b),
              ),
            ),
          ),
        const SizedBox(height: 10),
        SizedBox(
          height: 48,
          width: 200,
          child: SceneButton(
            key: const ValueKey('reset-explore'),
            label: 'Reset',
            asset: '${session4Elements}replay_button.png',
            onPressed: () {
              c.resetExplore();
              _speak();
            },
          ),
        ),
      ],
    ),
  );

  Widget _assessment() {
    final q = c.question.question;
    final top = q.start ?? 43, bottom = q.takeAway ?? 18;
    return Session4Panel(
      stage: c.stage,
      title:
          '${c.stage == BuildRegroupStage.simulate ? 'Guided Question' : 'Challenge'} ${c.questionIndex + 1} of 5',
      pinned: Column(
        children: [
          ProgressIndicatorBar(
            current: c.questionIndex,
            solved: (i) => c.solved(c.stage.name, i),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SizedBox(
                  height: 112,
                  child: SessionFit(
                    child: Text(
                      q.prompt,
                      key: const ValueKey('build-regroup-ii-question'),
                      style: const TextStyle(
                        fontSize: 21,
                        color: session4Blue,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              VerticalSubtractionEquation(top: top, bottom: bottom),
            ],
          ),
        ],
      ),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final value in c.choices)
                  SizedBox(
                    width: (constraints.maxWidth - 8) / 2,
                    child: AnswerChoiceButton(
                      value: value,
                      selected: c.selected == value,
                      correct: c.correct,
                      enabled: !c.correct,
                      onTap: () {
                        c.answer(value);
                        _speak();
                      },
                    ),
                  ),
              ],
            ),
          ),
          if (c.selected != null || c.hintText != null) ...[
            const SizedBox(height: 10),
            FeedbackPanel(
              text:
                  c.hintText ??
                  (c.correct
                      ? 'Correct!'
                      : c.mistakes >= 2
                      ? c.question.correctiveExplanation
                      : c.question.firstHint),
              correct: c.correct,
            ),
          ],
          if (c.mistakes >= 2 && !c.correct) ...[
            const SizedBox(height: 10),
            BaseTenModel(
              tens: top ~/ 10 - 1,
              ones: top % 10 + 10,
              caption: 'After exchanging one ten. Now subtract the ones, then the tens.',
            ),
          ],
        ],
      ),
    );
  }

  Widget _footer() => SessionFooter(
    left: SceneButton(
      label: 'Hint',
      asset: '${session4Elements}hint_button.png',
      onPressed: c.stage == BuildRegroupStage.complete
          ? null
          : () {
              final text = c.hintMessage;
              showSessionHint(
                context,
                message: text,
                onReplay: () => voice.speak(text),
                onClose: () => voice.stop(),
              );
            },
    ),
    middle: SceneButton(
      label: 'Replay',
      asset: '${session4Elements}replay_button.png',
      onPressed: () {
        c.replay();
        _speak();
      },
    ),
    right: c.stage == BuildRegroupStage.complete
        ? FilledButton(
            onPressed: _leave,
            child: const Text('Map', style: TextStyle(fontSize: 34)),
          )
        : c.stage == BuildRegroupStage.explore &&
              c.exploreStep == 4 &&
              !c.counted
        ? SceneButton(
            key: const ValueKey('count-remaining'),
            label: 'Check',
            asset: '${session4Elements}next_button.png',
            onPressed: c.finalBlocksReady
                ? () {
                    c.checkExplore();
                    _speak();
                  }
                : null,
          )
        : SceneButton(
            key: const ValueKey('lesson-next'),
            label: 'Next',
            asset: '${session4Elements}next_button.png',
            onPressed: c.canNext
                ? () {
                    c.next();
                    _speak();
                  }
                : null,
          ),
    secondary: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SizedBox(
          width: 250,
          child: SceneButton(
            label: 'Previous',
            asset: '${session4Elements}previous_button.png',
            onPressed:
                c.showResult ||
                    c.stage == BuildRegroupStage.complete ||
                    c.stage == BuildRegroupStage.learn && c.learnPage == 0
                ? null
                : () {
                    c.previous();
                    _speak();
                  },
          ),
        ),
        const SizedBox.shrink(),
      ],
    ),
  );
}

String compatibleSession4Narration(String text, Map<String, dynamic> index) {
  final normalized = normalizeNarration(text);
  if (index.containsKey(normalized)) return normalized;
  return splitNarration(normalized)
      .map((sentence) {
        if (index.containsKey(sentence)) return sentence;
        final legacy = sentence.replaceAll('\u2212', '\u00e2\u02c6\u2019');
        return index.containsKey(legacy) ? legacy : sentence;
      })
      .join(' ');
}

class _Session4NarrationController extends NarrationController {
  _Session4NarrationController({required super.volume});
  Map<String, dynamic>? _catalog;
  int _lookupRequest = 0;
  bool _closed = false;
  @override
  Future<void> speak(String text) async {
    final request = ++_lookupRequest;
    try {
      _catalog ??= jsonDecode(
        await rootBundle.loadString('assets/audio/narration_index.json'),
      ) as Map<String, dynamic>;
    } catch (_) {
      /* Readable instructions remain available. */
    }
    if (_closed || request != _lookupRequest) return;
    await super.speak(compatibleSession4Narration(text, _catalog ?? {}));
  }

  @override
  Future<void> stop() {
    _lookupRequest++;
    return super.stop();
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
