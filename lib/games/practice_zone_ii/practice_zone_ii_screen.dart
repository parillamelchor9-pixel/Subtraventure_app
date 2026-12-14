import '../shared/session_hint_dialog.dart';
import '../shared/session_completion_screen.dart';
import '../shared/session_layout.dart';

import 'package:flutter/material.dart';

import '../practice_zone_i/practice_zone_i_widgets.dart'
    show
        PracticeLabel,
        PracticeSurface,
        PracticeAction,
        PracticeEquation,
        PracticeAnswerFields,
        PracticeNumberEntry;
import '../build_and_regroup_ii/session4_widgets.dart' show BaseTenModel;
import '../regrouping/regrouping_widgets.dart';
import '../shared/fullscreen_session.dart';
import '../shared/game_progress.dart';
import '../shared/narration_controller.dart';
import '../shared/question_result_panel.dart';
import 'practice_zone_ii_controller.dart';
import 'practice_zone_ii_audio.dart';

const _assets = 'assets/images/practice_zone2/';
const _buttons = '${_assets}icons,button&elements/';
const _blue = Color(0xff004cc4), _green = Color(0xff009b2c);

class PracticeZoneIIScreen extends StatefulWidget {
  const PracticeZoneIIScreen({
    super.key,
    this.narrationVolume = .58,
    this.controller,
    this.freshStart = false,
    this.narration,
  });
  final double narrationVolume;
  final bool freshStart;
  final PracticeZoneIIController? controller;
  final NarrationController? narration;
  @override
  State<PracticeZoneIIScreen> createState() => _PracticeZoneIIScreenState();
}

class _PracticeZoneIIScreenState extends State<PracticeZoneIIScreen> {
  late final c = widget.controller ?? PracticeZoneIIController();
  late final voice =
      widget.narration ?? NarrationController(volume: widget.narrationVolume);
  bool _allowPop = false, _leaving = false;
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

  void _speak() => voice.speak(c.narration);
  void _top() {}

  void _select(PracticeIIStage stage) {
    c.selectStage(stage);
    _top();
    _speak();
  }

  void _next() {
    if (c.stage == PracticeIIStage.complete) {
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

  void _checkChoice() {
    c.checkChoice();
    voice.speak(c.feedback);
  }

  void _correction() {
    c.showCorrection();
    voice.speak(c.correctionShown ? practice2CorrectionNarration : c.feedback);
  }

  void _hint() {
    final text = c.hintMessage;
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
      c.solved
          ? 'Correct! ${c.question.explanation}'
          : c.stage == PracticeIIStage.play || c.mistakes > 1
          ? 'Try again. ${c.question.explanation}'
          : 'Try again.',
    );
  }

  void _submit() {
    if (!c.inputComplete) {
      c.submit();
      voice.speak(practice2Audio['input_needed']!);
      return;
    }
    _answer(int.parse(c.input).toString());
  }

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    final saved = await c.flush();
    await GameProgress.flush();
    if (!mounted) return;
    if (!saved) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Progress could not be saved'),
          content: const Text(
            'Leave anyway? Your completed lesson results are kept separately.',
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

  String get prompt => switch (c.stage) {
    PracticeIIStage.learn => [
      'Check subtraction by adding the difference and the number subtracted.',
      'The sum should match the starting number.',
      'Review the step where the mistake happened.',
      'Mistakes help us learn. Correct it, then check again.',
    ][c.learnPage],
    PracticeIIStage.explore =>
      c.correctionShown ? 'Watch the correction. Then check by adding.' : 'Tap the solution that contains an error. Check the ones place first.',
    PracticeIIStage.simulate =>
      !showAssessmentIntro(c.questionIndex, c.attempts, 'simulate')
          ? c.question.prompt
          : 'Solve carefully, then check whether your answer makes sense.',
    PracticeIIStage.play =>
      !showAssessmentIntro(c.questionIndex, c.attempts, 'play')
          ? c.question.prompt
          : 'Answer independently. You can review the explanation after answering.',
    PracticeIIStage.complete => 'Well done! Keep checking your answers.',
  };

  @override
  Widget build(BuildContext context) => c.stage == PracticeIIStage.complete
      ? SessionCompletionScreen(
          sessionId: 'practice_zone_ii',
          attempts: List.unmodifiable(c.attempts),
          narrationVolume: widget.narrationVolume,
          beforeLeave: () async {
            voice.stop();
            await c.flush();
          },
        )
      : _buildLesson(context);

  Widget _buildLesson(BuildContext context) => PopScope(
    canPop: _allowPop,
    onPopInvokedWithResult: (popped, result) {
      if (!popped) _leave();
    },
    child: Stack(
      children: [
        Scaffold(
          body: FullscreenSession(
            background:
                'assets/images/build&regroup/background_for_build&regroup.png',
            child: SafeArea(
              child: SessionPageLayout(
                header: _header(),
                tabs: _tabs(),
                body: SessionActivity(
                  teacher: RegroupingTeacher(
                    key: const ValueKey('practice2-teacher'),
                    narration: voice,
                    assetRoot: _assets,
                  ),
                  message: c.feedback.isNotEmpty ? c.feedback : prompt,
                  bubbleTextKey: c.feedback.isNotEmpty
                      ? const ValueKey('answer-feedback')
                      : null,
                  bubbleKey: const ValueKey('practice_zone_ii-speech-bubble'),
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
                                  color: _green,
                                  size: 70,
                                ),
                                const PracticeLabel(
                                  'Extra practice complete!',
                                  size: 26,
                                ),
                                const SizedBox(height: 16),
                                PracticeAction(
                                  key: const ValueKey('practice2-extra-next'),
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
  );

  Widget _asset(
    String label,
    String file,
    VoidCallback? action, {
    Key? key,
    bool useAssetArtwork = false,
  }) => SizedBox(
    height: 48,
    child: SceneButton(
      key: key,
      label: label,
      useAssetArtwork: useAssetArtwork,
      asset: '$_buttons$file',
      onPressed: action,
    ),
  );
  Widget _header() => SessionHeader(
    fitScore: true,
    onBack: _leave,
    score: c.score,
    logoAsset: '${_buttons}subtraventure_header.png',
    scoreAsset: '${_buttons}score_star.png',
    backAsset: '${_buttons}back_button.png',
    logoKey: const ValueKey('practice2-header'),
    scoreKey: const ValueKey('practice2-score'),
  );
  Widget _tabs() => SessionStageTabs(
    selected: c.stage.index,
    enabled: c.ready,
    keyPrefix: 'practice2-stage-',
    isUnlocked: (i) => c.unlocked(PracticeIIStage.values[i]),
    onSelect: (i) => _select(PracticeIIStage.values[i]),
  );
  Widget _frame(String title, String asset, Widget child) =>
      SessionPanel(asset: '$_assets$asset', title: title, child: child);
  Widget _body() => switch (c.stage) {
    PracticeIIStage.learn => _learn(),
    PracticeIIStage.explore => _explore(),
    PracticeIIStage.simulate || PracticeIIStage.play => _assessment(),
    PracticeIIStage.complete => _complete(),
  };

  Widget _math(String text, {Color color = _blue, double size = 25}) =>
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      );
  Widget _learn() => _frame(
    'CHECK YOUR ANSWER',
    'panel_for_learn.png',
    Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 228,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _lessonCard(true)),
              const SizedBox(width: 8),
              Expanded(child: _lessonCard(false)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const PracticeSurface(
          color: Color(0xffdef4ff),
          border: Color(0xff8ad9ff),
          child: Row(
            children: [
              Icon(Icons.lightbulb_rounded, color: Color(0xffffb800), size: 22),
              SizedBox(width: 6),
              Expanded(
                child: PracticeLabel(
                  'Check: 25 + 27 = 52',
                  size: 15,
                  color: _blue,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  Widget _lessonCard(bool correct) => Container(
    padding: const EdgeInsets.all(7),
    decoration: BoxDecoration(
      color: correct ? const Color(0xffefffeb) : const Color(0xffffefee),
      border: Border.all(
        color: correct ? _green : const Color(0xfff06269),
        width: 2,
      ),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Column(
      children: [
        Container(
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: correct
                  ? [const Color(0xff35dc42), const Color(0xff009126)]
                  : [const Color(0xffff7474), const Color(0xffe92631)],
            ),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  Icon(
                    correct ? Icons.check_circle_rounded : Icons.search_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    correct ? 'CORRECT' : 'FIND THE ERROR',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _math(
          correct ? '52 − 27 = 25' : '52 − 27 = 35',
          color: correct ? _blue : const Color(0xffe92631),
          size: 24,
        ),
        if (correct) ...[
          const Spacer(),
          const Icon(Icons.arrow_downward_rounded, color: _green, size: 28),
          const Spacer(),
          _math('25 + 27 = 52', color: _green, size: 24),
          const Spacer(),
          const PracticeLabel(
            '52 matches!',
            size: 15,
            color: Color(0xff006021),
          ),
          const SizedBox(height: 4),
        ] else ...[
          for (final line in [
            '4 tens + 12 ones',
            '12 − 7 = 5',
            '4 − 2 = 2',
          ]) ...[
            const Expanded(
              child: Icon(
                Icons.arrow_downward_rounded,
                color: Color(0xffe92631),
                size: 8,
              ),
            ),
            Container(
              height: 24,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: const Color(0xffdceeff),
                borderRadius: BorderRadius.circular(7),
              ),
              child: _math(line, size: 18),
            ),
          ],
          const Expanded(
            child: Icon(
              Icons.arrow_downward_rounded,
              color: Color(0xffe92631),
              size: 12,
            ),
          ),
          _math('Answer: 25', color: _green, size: 23),
        ],
      ],
    ),
  );

  Widget _explore() => _frame(
    'FIND THE ERROR',
    'panel_for_explore.png',
    Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < 3; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Semantics(
                    button: true,
                    selected: c.selectedCard == i,
                    label: [
                      '42 minus 17 equals ${c.correctionShown ? 25 : 35}',
                      '64 minus 28 equals 36',
                      '75 minus 23 equals 52',
                    ][i],
                    child: InkWell(
                      key: ValueKey('practice2-card-$i'),
                      onTap: () => c.chooseCard(i),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 174),
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white,
                              [
                                const Color(0xffe8ffe6),
                                const Color(0xffe1f6ff),
                                const Color(0xfffff2dd),
                              ][i],
                            ],
                          ),
                          border: Border.all(
                            color: c.selectedCard == i
                                ? (i == 0 && c.correctionAvailable
                                      ? Colors.red
                                      : _green)
                                : [
                                    const Color(0xff43cf4c),
                                    const Color(0xff57c6ff),
                                    const Color(0xffffb356),
                                  ][i],
                            width: c.selectedCard == i ? 3 : 2,
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _math(
                              ['42 − 17', '64 − 28', '75 − 23'][i],
                              size: 28,
                            ),
                            const SizedBox(height: 8),
                            AnimatedSwitcher(
                              layoutBuilder: (current, previous) =>
                                  current ?? const SizedBox.shrink(),
                              duration: const Duration(milliseconds: 650),
                              transitionBuilder: (child, animation) =>
                                  ScaleTransition(
                                    scale: animation,
                                    child: child,
                                  ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                key: ValueKey(
                                  'card-answer-$i-${i == 0 && c.correctionShown}',
                                ),
                                child: Text(
                                  '= ${i == 0 && c.correctionShown ? 25 : [35, 36, 52][i]}',
                                  style: TextStyle(
                                    color: i == 0 && c.correctionShown
                                        ? _green
                                        : Colors.red,
                                    fontSize: 30,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                            if (i == 0 && c.correctionShown)
                              const Padding(
                                padding: EdgeInsets.only(top: 6),
                                child: PracticeLabel(
                                  '35 was incorrect',
                                  size: 13,
                                  color: Colors.red,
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
          color: const Color(0xffeaffeb),
          border: const Color(0xff9bdda9),
          child: PracticeLabel(
            c.selectedCard == null
                ? 'Choose one solution.'
                : 'Selected: solution ${c.selectedCard! + 1}',
            size: 19,
          ),
        ),
        const SizedBox(height: 10),
        PracticeAction(
          key: const ValueKey('practice2-check-choice'),
          label: 'CHECK MY CHOICE',
          icon: Icons.play_arrow,
          onPressed: _checkChoice,
        ),
        const SizedBox(height: 7),
        PracticeAction(
          key: const ValueKey('practice2-show-correction'),
          label: 'SHOW CORRECTION',
          icon: Icons.lightbulb,
          color: _blue,
          onPressed: c.correctionAvailable ? _correction : null,
        ),
        if (c.correctionShown) ...[
          const SizedBox(height: 10),
          _correctionModel(),
        ],
        if (!c.correctionAvailable)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: PracticeLabel(
              'The correction unlocks after your choice.',
              size: 16,
              color: _blue,
            ),
          ),
      ],
    ),
  );
  Widget _correctionModel() => PracticeSurface(
    color: const Color(0xffeaffed),
    border: const Color(0xff87d394),
    child: Column(
      children: [
        const PracticeLabel('Exchange 1 ten, then subtract.', size: 18),
        const SizedBox(height: 8),
        Row(
          children: [
            const Expanded(
              child: BaseTenModel(
                tens: 3,
                ones: 12,
                caption: 'After regrouping',
              ),
            ),
            const Icon(Icons.arrow_forward, color: Colors.orange),
            Expanded(
              child: TweenAnimationBuilder<double>(
                key: ValueKey('correction-${c.correctionShown}'),
                tween: Tween(begin: .85, end: 1),
                duration: const Duration(milliseconds: 650),
                builder: (context, value, child) =>
                    Transform.scale(scale: value, child: child),
                child: const BaseTenModel(
                  tens: 2,
                  ones: 5,
                  caption: 'After taking away 17',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const PracticeEquation(42, 17, answer: 25, size: 34),
        const SizedBox(height: 5),
        _math('25 + 17 = 42', color: _green, size: 26),
      ],
    ),
  );

  Widget _progress() => Row(
    children: [
      for (var i = 0; i < 6; i++)
        Expanded(
          child: Container(
            height: 12,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: c.solvedAt(c.stage.name, i)
                  ? _green
                  : i == c.questionIndex
                  ? Colors.amber
                  : const Color(0xffd8dce0),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
    ],
  );
  Widget _assessment() => c.stage == PracticeIIStage.play || c.missingNumber
      ? _numberEntry()
      : _frame(
          'GUIDED QUESTION ${c.questionIndex + 1} OF 6',
          'panel_for_simulate.png',
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _progress(),
              const SizedBox(height: 12),
              PracticeSurface(
                color: const Color(0xffe7f8ff),
                border: const Color(0xff8edcff),
                child: c.errorQuestion
                    ? PracticeLabel(c.question.prompt, size: 25, color: _blue)
                    : PracticeEquation(
                        c.question.start!,
                        c.question.takeAway!,
                        size: 47,
                      ),
              ),
              const SizedBox(height: 12),
              _choices(),
            ],
          ),
        );
  Widget _numberEntry() => _frame(
    c.extraPractice
        ? 'EXTRA PRACTICE'
        : '${c.stage == PracticeIIStage.play ? 'MISSION' : 'GUIDED QUESTION'} ${c.questionIndex + 1} OF 6',
    c.stage == PracticeIIStage.play
        ? 'panel_for_play.png'
        : 'panel_for_simulate.png',
    PracticeNumberEntry(
      progress: _progress(),
      question: c.missingNumber
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(child: _math('${c.missingTop} − ', size: 28)),
                    _missingBox(compact: true),
                    Flexible(
                      child: _math(' = ${c.missingRemainder}', size: 28),
                    ),
                  ],
                ),
                if (c.stage == PracticeIIStage.simulate || c.canReview)
                  SizedBox(
                    height: 16,
                    child: _math(
                      '${c.missingRemainder} + ${c.input.isEmpty ? '?' : c.input} = ${c.missingTop}',
                      size: 16,
                    ),
                  ),
              ],
            )
          : PracticeEquation(c.question.start!, c.question.takeAway!, size: 36),
      fields: c.missingNumber
          ? null
          : PracticeAnswerFields(
              compact: true,
              digits: c.digits,
              focus: c.focus,
              onSelect: c.setFocus,
            ),
      onDigit: c.typeDigit,
      onBackspace: c.backspace,
      enabled: !c.solved,
      onSubmit: c.solved ? null : _submit,
      submitKey: const ValueKey('practice2-submit'),
    ),
  );
  Widget _missingBox({bool small = false, bool compact = false}) => Semantics(
    button: true,
    label: 'Missing number ${c.input.isEmpty ? 'empty' : c.input}',
    child: InkWell(
      key: small ? null : const ValueKey('practice2-missing-input'),
      onTap: () => c.setFocus(0),
      child: Container(
        width: compact || small ? 48 : 66,
        height: compact
            ? 40
            : small
            ? 42
            : 58,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xff08a5ff), width: 2),
          borderRadius: BorderRadius.circular(9),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: PracticeLabel(c.input, size: small ? 23 : 30, color: _blue),
        ),
      ),
    ),
  );
  Widget _choices() => LayoutBuilder(
    builder: (context, box) => Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final option in c.question.options)
          SizedBox(
            width: c.errorQuestion ? box.maxWidth : (box.maxWidth - 6) / 2,
            child: ElevatedButton(
              key: ValueKey('answer:$option'),
              onPressed: c.solved ? null : () => _answer(option),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(48, 54),
                padding: const EdgeInsets.all(8),
                backgroundColor: const Color(0xffdef4ff),
                foregroundColor: _blue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xff37b6f6)),
                ),
              ),
              child: PracticeLabel(
                option.replaceAll(';', '.'),
                size: c.errorQuestion ? 18 : 27,
                color: _blue,
              ),
            ),
          ),
      ],
    ),
  );
  Widget _complete() => _frame(
    'PRACTICE COMPLETE!',
    'panel_for_play.png',
    Column(
      children: [
        const Icon(Icons.emoji_events, color: Colors.amber, size: 70),
        const PracticeLabel('Great job!', size: 30, color: _green),
        const PracticeLabel('Practice Zone II Complete', size: 24),
        const SizedBox(height: 15),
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
        const SizedBox(height: 16),
        PracticeAction(
          label: 'RETURN TO MAP',
          icon: Icons.map,
          onPressed: _leave,
        ),
      ],
    ),
  );
  Widget _footer() => SessionFooter(
    left: _asset('Hint', 'hint_button.png', c.ready ? _hint : null),
    middle: c.assessment
        ? _asset(
            'Previous',
            'previous_button.png',
            c.ready ? _previous : null,
            useAssetArtwork: true,
          )
        : _asset('Replay', 'replay_button.png', _speak),
    right: _asset(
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
            child: _asset(
              'Previous',
              'previous_button.png',
              c.stage == PracticeIIStage.learn && c.learnPage == 0
                  ? null
                  : _previous,
            ),
          ),
        const SizedBox.shrink(),
      ],
    ),
  );
}
