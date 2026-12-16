import '../shared/session_hint_dialog.dart';
import '../shared/session_completion_screen.dart';
import '../shared/session_layout.dart';

import 'package:flutter/material.dart';

import '../build_and_regroup_ii/session4_widgets.dart'
    show BaseTenRod, BaseTenCube, VerticalSubtractionEquation;
import '../regrouping/regrouping_widgets.dart';
import '../shared/fullscreen_session.dart';
import '../shared/game_progress.dart';
import '../shared/lesson_definition.dart';
import '../shared/narration_controller.dart';
import '../shared/question_result_panel.dart';
import 'quick_subtract_lesson.dart';
import 'quick_subtract_explore_board.dart';

const _assets = 'assets/images/quick_subtract/';
const _buttons = '${_assets}icons,button&elements/';
const _ink = Color(0xff542100);
const _blue = Color(0xff005ac7);

enum QuickStage { learn, explore, simulate, play, complete }

class QuickSubtractScreen extends StatefulWidget {
  const QuickSubtractScreen({super.key, this.narrationVolume = .58});
  final double narrationVolume;
  @override
  State<QuickSubtractScreen> createState() => _QuickSubtractScreenState();
}

class _QuickSubtractScreenState extends State<QuickSubtractScreen> {
  final stageAccess = StageAccess(lessonId: 'quick_subtract');

  QuickStage stage = QuickStage.learn;
  int page = 0, index = 0;
  final methods = <int, bool>{};
  final strategies = <int, bool>{};
  final attempts = <AnswerAttempt>[];
  bool showResult = false;
  String hint = '';
  late final voice = NarrationController(volume: widget.narrationVolume);
  List<GameQuestion> get questions => stage == QuickStage.simulate
      ? quickSubtractLesson.scoredSimulate
      : quickSubtractLesson.scoredPlay;
  GameQuestion get question => questions[index];
  bool get assessment =>
      stage == QuickStage.simulate || stage == QuickStage.play;
  bool get solved => attempts.any(
    (a) => a.stage == stage.name && a.question == index && a.correct,
  );
  int get mistakes => mistakesForQuestion(attempts, stage.name, index);
  int get score => earnedSessionStars(attempts);
  bool get canNext =>
      stage == QuickStage.learn ||
      stage == QuickStage.complete ||
      stage == QuickStage.explore && methods.length == 2 ||
      assessment && solved;

  String get dialogue => switch (stage) {
    QuickStage.learn => quickSubtractLesson.learn[page],
    QuickStage.explore => quickSubtractLesson.exploreDialogue.first,
    QuickStage.simulate => quickSubtractLesson.simulateIntro,
    QuickStage.play => quickSubtractLesson.playIntro,
    QuickStage.complete =>
      'Well done, Math Explorer! You completed Quick Subtract.',
  };
  String get prompt => hint.isNotEmpty
      ? hint
      : switch (stage) {
          QuickStage.learn =>
            'Compare the ones digits first.\nRegroup only when needed.',
          QuickStage.explore => 'Choose the correct method\nfor each problem.',
          QuickStage.simulate =>
            !showAssessmentIntro(index, attempts, 'simulate')
                ? question.prompt
                : 'Look at the ones digits.\nChoose a strategy, then solve.',
          QuickStage.play =>
            !showAssessmentIntro(index, attempts, 'play')
                ? question.prompt
                : 'Work carefully. Choose\nthe method, then solve.',
          QuickStage.complete =>
            'Great work! Keep checking\nyour tens and ones.',
        };

  @override
  void initState() {
    super.initState();
    final d = GameProgress.drafts['quick_subtract'];
    if (d != null && !GameProgress.canReview('quick_subtract')) {
      try {
        stage = QuickStage.values[d['stage'] as int];
        stageAccess.highest = d['highest'] as int;
        attempts.addAll((d['attempts'] as List).map(AnswerAttempt.fromJson));
        page = d['page'] as int;
        index = d['index'] as int;
        methods.addAll(
          (d['methods'] as Map).map(
            (k, v) => MapEntry(int.parse(k as String), v as bool),
          ),
        );
        strategies.addAll(
          (d['strategies'] as Map).map(
            (k, v) => MapEntry(int.parse(k as String), v as bool),
          ),
        );
      } catch (_) {}
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _speak();
    });
  }

  void _say(String text) => voice.speak(text);
  String get narration => assessment
      ? assessmentNarration(
          dialogue,
          question.prompt,
          index,
          attempts,
          stage.name,
        )
      : dialogue;

  void _speak() => _say(narration);
  @override
  void dispose() {
    GameProgress.saveDraft('quick_subtract', {
      'stage': stage.index,
      'highest': stageAccess.highest,
      'attempts': attempts.map((a) => a.toJson()).toList(),
      'page': page,
      'index': index,
      'methods': methods.map((k, v) => MapEntry(k.toString(), v)),
      'strategies': strategies.map((k, v) => MapEntry(k.toString(), v)),
    });
    voice.dispose();
    super.dispose();
  }

  void _select(QuickStage value) {
    setState(() {
      stage = value;
      page = 0;
      index = 0;
      hint = '';
      showResult = false;
    });
    _speak();
  }

  void _next() {
    if (!canNext) return;
    if (stage == QuickStage.complete) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      hint = '';
      showResult = false;
      if (stage == QuickStage.learn && page < 3) {
        page++;
      } else if (stage == QuickStage.learn) {
        stage = QuickStage.explore;
      } else if (stage == QuickStage.explore) {
        stage = QuickStage.simulate;
        index = 0;
      } else if (index < questions.length - 1) {
        index++;
      } else if (stage == QuickStage.simulate) {
        stage = QuickStage.play;
        index = 0;
      } else {
        stage = QuickStage.complete;
        GameProgress.recordCompletion(
          quickSubtractLesson.id,
          GameResult(
            firstTryCorrectForStage(attempts, 'play'),
            5,
            List.unmodifiable(attempts),
          ),
        );
      }
    });
    _speak();
  }

  void _previous() {
    setState(() {
      hint = '';
      showResult = false;
      if (stage == QuickStage.learn) {
        if (page > 0) page--;
      } else if (assessment && index > 0) {
        index--;
      } else {
        stage = QuickStage.values[stage.index - 1];
        index = 0;
      }
    });
    _speak();
  }

  void _answer(String answer) {
    if (solved) return;
    if (stage == QuickStage.play &&
        strategies[index] != (question.start! % 10 < question.takeAway! % 10)) {
      setState(() => hint = 'Choose whether regrouping is needed first.');
      return;
    }
    final correct = answer == question.answer;
    final count = mistakes;
    setState(() {
      attempts.add(
        AnswerAttempt(
          stage.name,
          index,
          answer,
          correct,
          mistakes: correct ? count : count + 1,
          earnedStars: correct ? starsForMistakes(count) : null,
        ),
      );
      hint = correct
          ? 'Correct! ${question.explanation}'
          : count == 0
          ? 'Try again. Compare ${question.start! % 10} ones with ${question.takeAway! % 10} ones.'
          : 'Let us work together. ${question.explanation}';
      showResult = correct;
    });
    _say(correct ? 'Correct! ${question.explanation}' : question.explanation);
  }

  void _method(int card, bool regroup) {
    if (methods.containsKey(card)) return;
    setState(() {
      if (regroup == (card == 1)) {
        methods[card] = regroup;
        hint = '';
      } else {
        hint = card == 0
            ? '4 ones are enough to take away 2. Try No regrouping.'
            : '4 ones are not enough to take away 8. Try Regroup.';
      }
    });
  }

  Widget _text(String text, {double size = 20, Color color = _ink}) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(fontSize: size, color: color, fontWeight: FontWeight.w800),
  );
  Widget _button(
    String label,
    String asset,
    VoidCallback? action, {
    Key? key,
  }) => SizedBox(
    height: 48,
    child: SceneButton(
      key: key,
      label: label,
      asset: '$_buttons$asset',
      onPressed: action,
    ),
  );

  @override
  Widget build(BuildContext context) => stage == QuickStage.complete
      ? SessionCompletionScreen(
          sessionId: 'quick_subtract',
          attempts: List.unmodifiable(attempts),
          narrationVolume: widget.narrationVolume,
          beforeLeave: () async {
            voice.stop();
          },
        )
      : _buildLesson(context);

  Widget _buildLesson(BuildContext context) => Scaffold(
    body: FullscreenSession(
      background:
          'assets/images/build&regroup/background_for_build&regroup.png',
      child: SafeArea(
        child: SessionPageLayout(
          header: _header(),
          tabs: _tabs(),
          body: SessionActivity(
            teacher: RegroupingTeacher(
              key: const ValueKey('quick-teacher'),
              narration: voice,
              assetRoot: _assets,
            ),
            message: prompt,
            bubbleKey: const ValueKey('quick_subtract-speech-bubble'),
            board: stage == QuickStage.learn
                ? Image.asset(
                    '${_assets}panel_for_learn.png',
                    key: const ValueKey('quick-learn-panel'),
                    fit: BoxFit.contain,
                  )
                : _panel(),
          ),
          footer: _footer(),
        ),
      ),
    ),
  );

  Widget _header() => SessionHeader(
    fitScore: true,
    onBack: () {
      voice.stop();
      Navigator.pop(context);
    },
    score: score,
    logoAsset: '${_buttons}subtraventure_header.png',
    scoreAsset: '${_buttons}score_star.png',
    backAsset: '${_buttons}back_button.png',
    logoKey: const ValueKey('quick-header'),
    scoreKey: const ValueKey('quick-score'),
  );
  Widget _tabs() => SessionStageTabs(
    selected: stage.index,
    enabled: true,
    keyPrefix: 'quick-stage-',
    isUnlocked: (i) => stageAccess.allows(i, stage.index),
    onSelect: (i) => _select(QuickStage.values[i]),
  );
  Widget _panel() {
    final type = stage == QuickStage.explore
        ? 'explore'
        : stage == QuickStage.simulate
        ? 'simulate'
        : 'play';
    final title = stage == QuickStage.explore
        ? 'DOES IT NEED REGROUPING?'
        : stage == QuickStage.complete
        ? 'GREAT JOB!'
        : '${stage == QuickStage.simulate ? 'Guided Question' : 'Quick Challenge'} ${index + 1} of ${questions.length}';
    return AspectRatio(
      aspectRatio: 423 / 425,
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              '${_assets}panel_for_$type.png',
              fit: BoxFit.fill,
              centerSlice: const Rect.fromLTRB(70, 75, 353, 325),
            ),
            Positioned(
              left: box.maxWidth * .25,
              right: box.maxWidth * .25,
              top: 8,
              height: 28,
              child: FittedBox(child: _text(title, size: 20)),
            ),
            Positioned(
              left: box.maxWidth * .075,
              right: box.maxWidth * .075,
              top: box.maxHeight * .12,
              bottom: box.maxHeight * .075,
              child: FittedBox(
                key: ValueKey('quick-panel-$type-$index'),
                fit: BoxFit.contain,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: 400,
                  child: stage == QuickStage.explore
                      ? _explore()
                      : stage == QuickStage.complete
                      ? _completion()
                      : _assessment(),
                ),
              ),
            ),
            if (showResult)
              Positioned.fill(
                child: Container(
                  color: const Color(0x44000000),
                  child: Center(
                    child: FittedBox(
                      child: QuestionResultPanel(
                        mistakes: mistakes,
                        onNext: _next,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _card(Widget child, {Color color = const Color(0xffecfaff)}) =>
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: const Color(0xff67caff)),
          borderRadius: BorderRadius.circular(14),
        ),
        child: child,
      );

  Widget _model(int tens, int ones, {String? caption}) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              children: [
                _text('TENS', size: 14, color: const Color(0xff16813a)),
                SizedBox(
                  height: 65,
                  child: FittedBox(
                    child: Row(
                      children: [
                        for (var i = 0; i < tens; i++)
                          const Padding(
                            padding: EdgeInsets.all(2),
                            child: SizedBox(
                              width: 12,
                              height: 70,
                              child: BaseTenRod(),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                _text('$tens tens', size: 14),
              ],
            ),
          ),
          Expanded(
            child: Column(
              children: [
                _text('ONES', size: 14, color: _blue),
                SizedBox(
                  height: 65,
                  child: Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 3,
                      runSpacing: 3,
                      children: [
                        for (var i = 0; i < ones; i++)
                          const SizedBox(
                            width: 13,
                            height: 15,
                            child: BaseTenCube(color: Color(0xff009cff)),
                          ),
                      ],
                    ),
                  ),
                ),
                _text('$ones ones', size: 14),
              ],
            ),
          ),
        ],
      ),
      if (caption != null) _text(caption, size: 16),
    ],
  );
  Widget _explore() =>
      QuickSubtractExploreBoard(methods: methods, onChoose: _method);

  Widget _assessment() {
    final top = question.start!, bottom = question.takeAway!;
    final regroup = top % 10 < bottom % 10;
    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < questions.length; i++)
              Expanded(
                child: Container(
                  height: 8,
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: i < index
                        ? Colors.green
                        : i == index
                        ? Colors.orange
                        : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
          ],
        ),
        _card(_text(question.prompt, size: 25, color: _blue)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: _card(
                Column(
                  children: [
                    _text('TENS   ONES', size: 15),
                    VerticalSubtractionEquation(top: top, bottom: bottom),
                  ],
                ),
                color: const Color(0xffebffed),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              flex: 3,
              child: _card(
                Column(
                  children: [
                    _text('Place Value → Regrouping', size: 14, color: _blue),
                    _text(
                      '${top % 10} ${regroup ? '<' : '≥'} ${bottom % 10}',
                      size: 24,
                    ),
                    _model(top ~/ 10, top % 10),
                    if (regroup &&
                        (stage == QuickStage.simulate ||
                            strategies[index] == true ||
                            mistakes > 0 ||
                            solved))
                      _model(top ~/ 10 - 1, top % 10 + 10),
                    if (!regroup)
                      _text('NO REGROUPING', size: 14, color: Colors.green),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (stage == QuickStage.play)
          _card(
            Column(
              children: [
                _text('Need regrouping?', size: 18),
                Row(
                  children: [
                    for (final value in [true, false])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: ElevatedButton(
                            key: ValueKey('quick-strategy-$value'),
                            onPressed: solved
                                ? null
                                : () => setState(() {
                                    strategies[index] = value;
                                    hint = value == regroup
                                        ? ''
                                        : 'Compare ${top % 10} and ${bottom % 10}. ${regroup ? 'Exchange one ten.' : 'You have enough ones.'}';
                                  }),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              backgroundColor: strategies[index] == value
                                  ? const Color(0xff9cf5a7)
                                  : const Color(0xffe1e6eb),
                            ),
                            child: Text(value ? 'YES' : 'NO'),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        LayoutBuilder(
          builder: (context, box) => Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final answer in question.options)
                SizedBox(
                  width: question.options.every((a) => int.tryParse(a) != null)
                      ? (box.maxWidth - 18) / 4
                      : (box.maxWidth - 6) / 2,
                  child: ElevatedButton(
                    key: ValueKey('answer:$answer'),
                    onPressed: solved ? null : () => _answer(answer),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(48, 54),
                      padding: const EdgeInsets.all(6),
                      backgroundColor: const Color(0xffe2f5ff),
                      foregroundColor: _blue,
                      disabledBackgroundColor: answer == question.answer
                          ? const Color(0xffaaffb1)
                          : const Color(0xffe2f5ff),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Color(0xff25b5ed)),
                      ),
                    ),
                    child: _text(answer, size: 23, color: _blue),
                  ),
                ),
            ],
          ),
        ),
        if (hint.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _card(
              Text(
                hint,
                key: const ValueKey('answer-feedback'),
                style: const TextStyle(
                  fontSize: 17,
                  color: _ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              color: const Color(0xffefffe9),
            ),
          ),
      ],
    );
  }

  Widget _completion() => Column(
    children: [
      _text('Mission complete!', size: 28, color: Colors.green),
      _text('Quick Subtract', size: 24),
      const SizedBox(height: 12),
      _text('$score / 30 stars', size: 28, color: Colors.orange.shade800),
      _text(
        'Simulate: ${earnedStageStars(attempts, 'simulate')} / 15\nPlay: ${earnedStageStars(attempts, 'play')} / 15',
      ),
      const SizedBox(height: 12),
      _text('Extra guide practice (unscored)', size: 18),
      for (final q in quickSubtractLesson.reviewQuestions)
        ExpansionTile(
          title: Text(q.prompt),
          children: [
            Text('Answer: ${q.answer}. ${q.explanation}'),
            TextButton.icon(
              onPressed: () => _say('${q.prompt} ${q.explanation}'),
              icon: const Icon(Icons.volume_up),
              label: const Text('Listen to the explanation'),
            ),
          ],
        ),
      ElevatedButton(
        onPressed: () {
          voice.stop();
          Navigator.of(context).maybePop();
        },
        child: const Text('Return to map'),
      ),
    ],
  );
  Widget _footer() => SessionFooter(
    left: _button('Hint', 'hint_button.png', () {
      final text = assessment
          ? 'Compare ${question.start! % 10} ones with ${question.takeAway! % 10} ones. Exchange 1 ten only when needed.'
          : 'Look at ones, choose a method, subtract, then check.';
      showSessionHint(
        context,
        message: text,
        onReplay: () => voice.speak(text),
        onClose: () => voice.stop(),
      );
    }),
    middle: _button('Replay', 'replay_button.png', _speak),
    right: _button(
      'Next',
      'next_button.png',
      canNext ? _next : null,
      key: const ValueKey('lesson-next'),
    ),
    secondary: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SizedBox(
          width: 250,
          child: _button(
            'Previous',
            'previous_button.png',
            stage == QuickStage.learn && page == 0 ? null : _previous,
          ),
        ),
        const SizedBox.shrink(),
      ],
    ),
  );
}
