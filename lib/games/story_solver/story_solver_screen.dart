import '../shared/session_hint_dialog.dart';
import '../shared/session_completion_screen.dart';
import '../shared/session_layout.dart';

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../shared/fullscreen_session.dart';
import '../shared/narration_controller.dart';
import '../shared/question_result_panel.dart';
import '../shared/game_progress.dart';
import 'story_solver_art.dart';
import 'story_solver_lesson.dart';
import 'story_solver_audio.dart';

const _root = 'assets/images/story_solver/';
const _buttons = '${_root}icons,button&elements/';
const _draftKey = 'subtraventure.session8.preview.v1';
const _ink = Color(0xff542100);

/// The guide's complete Story Solver session with persistent question rewards.
class StorySolverScreen extends StatefulWidget {
  const StorySolverScreen({
    super.key,
    this.narrationVolume = .58,
    this.narration,
    this.preferences,
    this.freshStart = false,
  });
  final double narrationVolume;
  final bool freshStart;
  final NarrationController? narration;
  final SharedPreferencesAsync? preferences;
  @override
  State<StorySolverScreen> createState() => _StorySolverScreenState();
}

class _StorySolverScreenState extends State<StorySolverScreen>
    with SingleTickerProviderStateMixin {
  final stageAccess = StageAccess(lessonId: 'story_solver');

  late final voice =
      widget.narration ?? NarrationController(volume: widget.narrationVolume);
  late final animation = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();
  late final preferences = widget.preferences ?? SharedPreferencesAsync();
  Future<void> saveQueue = Future.value();
  int stage = 0, page = 0, guidedPage = 0, playPage = 0, replay = 0;
  String? choice;
  String feedback = '';
  bool explored = false, popup = false, ready = false;
  final responses = <AnswerAttempt>[];
  bool solvedAt(int index, [String section = 'simulate']) => responses.any(
    (a) => a.stage == section && a.question == index && a.correct,
  );
  String get section => stage == 3 ? 'play' : 'simulate';
  int get questionIndex => stage == 3 ? playPage : guidedPage;
  bool get solved => solvedAt(questionIndex, section);
  int get mistakes => mistakesForQuestion(responses, section, questionIndex);
  int get award => earnedSessionStars(responses);
  bool get guidedComplete =>
      List.generate(5, (i) => solvedAt(i)).every((value) => value);
  bool get playComplete =>
      List.generate(5, (i) => solvedAt(i, 'play')).every((value) => value);
  bool get sessionComplete => guidedComplete && playComplete;
  String get currentAnswer =>
      (stage == 3
              ? storySolverLesson.play
              : storySolverLesson.simulate)[questionIndex]
          .answer;
  String get explanation => (stage == 3
      ? storyPlayExplanations
      : storySimulateExplanations)[questionIndex];
  @override
  void initState() {
    super.initState();
    voice.addListener(_voiceChanged);
    _restore();
  }

  Future<void> _restore() async {
    if (widget.freshStart) GameProgress.startRetake(storySolverLesson.id);
    try {
      final raw = widget.freshStart
          ? null
          : await preferences.getString(_draftKey);
      if (raw != null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        if (data['stage'] == 4 &&
            GameProgress.activeRetakes.contains(storySolverLesson.id)) {
          data.clear();
        }
        stage = (data['stage'] as int? ?? 0).clamp(0, 4);
        stageAccess.observe(
          (data['highestStage'] as int? ?? stage).clamp(0, 4),
        );
        page = (data['page'] as int? ?? 0).clamp(0, 4);
        explored = data['explored'] == true;
        guidedPage = (data['guidedPage'] as int? ?? 0).clamp(0, 4);
        playPage = (data['playPage'] as int? ?? 0).clamp(0, 4);
        for (final value in data['attempts'] as List? ?? []) {
          // Preserve answers from the first-question preview draft.
          final attempt = value is String
              ? AnswerAttempt('simulate', 0, value, value == '26 books')
              : AnswerAttempt.fromJson(value);
          if (attempt.question < 5 &&
              !solvedAt(attempt.question, attempt.stage)) {
            responses.add(attempt);
          }
        }
      }
      if (responses.isEmpty &&
          !widget.freshStart &&
          GameProgress.canReview(storySolverLesson.id)) {
        final previous = GameProgress.results[storySolverLesson.id];
        if (previous != null) {
          for (final attempt in previous.attempts) {
            if (attempt.question < 5 &&
                !solvedAt(attempt.question, attempt.stage)) {
              responses.add(attempt);
            }
          }
          if (sessionComplete) stage = 4;
        }
      }
      if (stage == 4 && !sessionComplete) stage = 2;
    } catch (_) {
      /* Invalid drafts must not block opening the lesson. */
    }
    if (!mounted) return;
    if (!widget.freshStart && GameProgress.canReview(storySolverLesson.id)) {
      stage = 0;
      page = 0;
    }
    setState(() {
      ready = true;
      if (solved && (stage == 2 || stage == 3)) {
        feedback =
            'You solved this story: $currentAnswer remain. Tap Next to continue.';
      }
    });
    if (widget.freshStart) _save();
    _speak();
  }

  void _save() {
    stageAccess.observe(stage);
    final value = jsonEncode({
      'stage': stage,
      'highestStage': stageAccess.highest,
      'page': page,
      'explored': explored,
      'guidedPage': guidedPage,
      'playPage': playPage,
      'attempts': responses.map((a) => a.toJson()).toList(),
    });
    saveQueue = saveQueue
        .then((_) => preferences.setString(_draftKey, value))
        .catchError((Object _) {});
  }

  void _voiceChanged() {
    if (mounted) setState(() {});
  }

  void _read(String text) {
    voice.speak(text);
  }

  String get narration => stage == 0
      ? storySolverLesson.learn[page]
      : stage == 1
      ? storySolverLesson.exploreDialogue.single
      : stage == 3
      ? assessmentNarration(
          storySolverLesson.playIntro,
          storySolverLesson.play[playPage].prompt,
          playPage,
          responses,
          'play',
        )
      : stage == 4
      ? storyCompletion
      : assessmentNarration(
          storySolverLesson.simulateIntro,
          storySolverLesson.simulate[guidedPage].prompt,
          guidedPage,
          responses,
          'simulate',
        );

  void _speak() => _read(narration);
  void _switch(int next) {
    voice.stop();
    setState(() {
      stage = next;
      choice = null;
      replay++;
      feedback = (next == 2 || next == 3) && solved
          ? 'You solved this story: $currentAnswer remain. Tap Next to continue.'
          : '';
    });
    _save();
    _speak();
  }

  @override
  void dispose() {
    voice.removeListener(_voiceChanged);
    voice.stop();
    if (widget.narration == null) voice.dispose();
    animation.dispose();
    super.dispose();
  }

  String get bubble => feedback.isNotEmpty
      ? feedback
      : stage == 0
      ? [
          'Find the starting amount, what is taken away, and what we need to find.',
          'Read → Find the start → Find what is taken away → Subtract → Solve → Answer with the unit.',
          'What do we know? What is taken away? What do we need to find?',
          'Start with 64 apples. Take away 28 apples.',
          'Mia has 36 apples left. Include the object in your answer.',
        ][page]
      : stage == 1
      ? 'Listen to the story, then find how many pencils remain.'
      : stage == 3
      ? [
          'Listen, look at the picture, and choose the answer.',
          'How many books stay in the library?',
          'Choose how many pesos Carlo has left.',
          'The farmer sells 46 mangoes. Choose how many remain.',
          'Choose how many pencils the teacher has left.',
        ][playPage]
      : stage == 4
      ? 'You solved and checked all ten stories.'
      : [
          'Listen for the starting amount and the number borrowed.',
          'Ben spends 8 pesos. Choose how much is left.',
          'Pupils use 28 sheets. Choose how many remain.',
          'Fifteen stickers are given away. Choose how many remain.',
          'The store sells 36 mangoes. Choose how many remain.',
        ][guidedPage];

  @override
  Widget build(BuildContext context) => stage == 4
      ? SessionCompletionScreen(
          sessionId: 'story_solver',
          attempts: List.unmodifiable(responses),
          narrationVolume: widget.narrationVolume,
          beforeLeave: () async {
            voice.stop();
            await saveQueue;
          },
        )
      : _buildLesson(context);

  Widget _buildLesson(BuildContext context) => PopScope(
    onPopInvokedWithResult: (didPop, result) {
      if (didPop) voice.stop();
    },
    child: Scaffold(
      body: FullscreenSession(
        background:
            'assets/images/build&regroup/background_for_build&regroup.png',
        child: Stack(
          children: [
            SafeArea(
              child: SessionPageLayout(
                header: _header(),
                tabs: _tabs(),
                body: ready
                    ? stage >= 2
                          ? SessionActivity(
                              teacher: _teacherPortrait(),
                              message: bubble,
                              bubbleKey: const ValueKey('story-speech-bubble'),
                              board: _simulateBoard(),
                            )
                          : SessionFit(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Column(
                                children: [
                                  _teacher(),
                                  stage == 0
                                      ? _learnBoard()
                                      : stage == 1
                                      ? _exploreBoard()
                                      : stage == 4
                                      ? _completionBoard()
                                      : _simulateBoard(),
                                ],
                              ),
                            )
                    : const Center(child: CircularProgressIndicator()),
                footer: _footer(),
              ),
            ),
            if (popup)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black54,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: QuestionResultPanel(
                          mistakes: mistakes,
                          onNext: () {
                            setState(() {
                              popup = false;
                            });
                            _nextQuestion();
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _text(String value, double size, {Color color = _ink}) => Text(
    value,
    textAlign: TextAlign.center,
    style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: color),
  );
  Widget _header() => SessionHeader(
    fitScore: true,
    onBack: () {
      voice.stop();
      Navigator.of(context).maybePop();
    },
    score: award,
    logoAsset: '${_buttons}subtraventure_header.png',
    scoreAsset: '${_buttons}score_star.png',
    backAsset: '${_buttons}back_button.png',
    logoKey: const ValueKey('story-header'),
    scoreKey: const ValueKey('story-score'),
  );
  Widget _tabs() => SessionStageTabs(
    selected: stage,
    enabled: ready,
    keyPrefix: 'story-tab-',
    isUnlocked: (i) => stageAccess.allows(i, stage),
    onSelect: (i) => _switch(i),
  );
  Widget _teacherPortrait() => AnimatedBuilder(
    animation: animation,
    builder: (context, child) {
      final names = [
        '01_closed_mouth',
        '02_small_open_mouth',
        '03_wide_open_mouth',
        '04_smile_talk_mouth',
      ];
      final frame = voice.speaking ? (animation.value * 8).floor() % 4 : 0;
      return Image.asset(
        'assets/images/shared/teacher_talking_frames/teacher_talk_${names[frame]}.png',
        fit: BoxFit.contain,
        alignment: Alignment.topCenter,
        gaplessPlayback: true,
        excludeFromSemantics: true,
      );
    },
  );

  Widget _teacher() => SizedBox(
    height: 165,
    child: LayoutBuilder(
      builder: (context, constraints) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: 0,
            width: constraints.maxWidth * .40,
            height: stage == 2 && guidedPage == 2 ? 230 : 194,
            child: _teacherPortrait(),
          ),
          Positioned(
            left: constraints.maxWidth * .36,
            right: 0,
            top: 8,
            bottom: 17,
            child: TeacherSpeechSurface(
              key: const ValueKey('story-speech-bubble'),
              child: Center(
                child: SessionFit(
                  child: Text(
                    bubble,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 19,
                      height: 1.24,
                      fontWeight: FontWeight.w600,
                      color: _ink,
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

  Widget _board(
    String path,
    double width,
    double height,
    List<Widget> overlays,
  ) => AspectRatio(
    aspectRatio: width / height,
    child: FittedBox(
      fit: BoxFit.fill,
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                '$_root$path',
                fit: BoxFit.fill,
                excludeFromSemantics: true,
              ),
            ),
            ...overlays,
          ],
        ),
      ),
    ),
  );

  Widget _learnBoard() => Semantics(
    label: 'Mia has 64 apples and gives away 28. Regroup six tens and four ones as five tens and fourteen ones. 64 minus 28 equals 36 apples.',
    child: _board('learn_UI/boarder.png', 406, 426, [
      // Decorative hand-off: one symbol illustrates giving away, not a count.
      Positioned(
        left: 195,
        top: 107,
        width: 120,
        height: 45,
        child: ExcludeSemantics(
          child: AnimatedBuilder(
            animation: animation,
            builder: (context, child) => Align(
              alignment: Alignment(-1 + animation.value * 2, .2),
              child: Opacity(
                opacity: (1 - (animation.value - .5).abs() * 2).clamp(0, 1),
                child: child,
              ),
            ),
            child: const Icon(Icons.apple, color: Color(0xffe52113), size: 22),
          ),
        ),
      ),
      // Replace the illustration's miscounted rods/cubes with accurate live blocks.
      Positioned(
        left: 27,
        top: 267,
        width: 352,
        height: 64,
        child: ColoredBox(
          color: const Color(0xfffff8dc),
          child: Row(
            children: [
              Expanded(child: _blocks(6, 4)),
              const Icon(Icons.arrow_forward, color: Colors.orange, size: 22),
              Expanded(child: _blocks(5, 14)),
            ],
          ),
        ),
      ),
    ]),
  );

  Widget _blocks(int tens, int ones) => Semantics(
    label: '$tens tens and $ones ones',
    child: FittedBox(
      child: SizedBox(
        width: 150,
        height: 80,
        child: Row(
          children: [
            for (var i = 0; i < tens; i++)
              Container(
                width: 9,
                height: 78,
                margin: const EdgeInsets.only(right: 3),
                decoration: BoxDecoration(
                  color: const Color(0xffffc928),
                  border: Border.all(color: const Color(0xffb87800)),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Column(
                  children: List.generate(
                    10,
                    (_) => Expanded(
                      child: Container(
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: Color(0xffbd8b00),
                              width: .5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(width: 4),
            Expanded(
              child: Wrap(
                spacing: 3,
                runSpacing: 3,
                children: List.generate(
                  ones,
                  (_) => Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xff40dfff), Color(0xff0075df)],
                      ),
                      border: Border.all(color: const Color(0xff0060b9)),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _exploreBoard() => _board('explore/boarder.png', 503, 548, [
    for (var i = 0; i < 4; i++)
      Positioned(
        left: i.isEven ? 24 : 258,
        top: i < 2 ? 377 : 449,
        width: 220,
        height: 65,
        child: _choice(['23', '33', '43', '57'][i], null),
      ),
  ]);

  Widget _simulateBoard() => Semantics(
    label:
        (stage == 3
                ? storySolverLesson.play
                : storySolverLesson.simulate)[questionIndex]
            .prompt,
    child: StoryQuestionArt(
      question: questionIndex,
      replay: replay,
      play: stage == 3,
      choice: (answer) => _choice(answer, null),
    ),
  );

  Widget _choice(String answer, String? asset) => Semantics(
    button: true,
    selected: choice == answer,
    child: GestureDetector(
      key: ValueKey('story-answer:$answer'),
      onTap: (stage == 2 || stage == 3) && solved
          ? null
          : () => setState(() {
              choice = answer;
              feedback = '';
            }),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(stage >= 2 ? 36 : 15),
          border: choice == answer
              ? Border.all(color: Colors.green, width: stage >= 2 ? 12 : 4)
              : asset == null
              ? Border.all(
                  color: const Color(0xff0099ef),
                  width: stage >= 2 ? 10 : 4,
                )
              : null,
          gradient: asset == null
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: choice == answer
                      ? [const Color(0xffeaffdb), const Color(0xffd4ffdb)]
                      : [Colors.white, const Color(0xffeffaff)],
                )
              : null,
          boxShadow: [
            BoxShadow(
              color: const Color(0x44004b8e),
              offset: Offset(0, stage >= 2 ? 9 : 3),
              blurRadius: stage >= 2 ? 8 : 3,
            ),
          ],
        ),
        child: asset != null
            ? Image.asset(asset, fit: BoxFit.fill, semanticLabel: answer)
            : Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: stage >= 2 ? 22 : 8,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _text(
                      answer,
                      stage >= 2
                          ? (stage == 3
                                        ? storyPlayArt[playPage]
                                        : storyArt[guidedPage])
                                    .size
                                    .width *
                                .075
                          : 34,
                      color: const Color(0xff0055ce),
                    ),
                  ),
                ),
              ),
      ),
    ),
  );

  void _nextQuestion() {
    if (questionIndex < 4) {
      _openQuestion(questionIndex + 1);
    } else if (stage == 2) {
      _switch(3);
    } else {
      _finish();
    }
  }

  void _finish() {
    if (!sessionComplete) {
      _switch(2);
      _openQuestion(List.generate(5, (i) => i).firstWhere((i) => !solvedAt(i)));
      setState(
        () => feedback =
            'Finish the remaining guided stories to complete this session.',
      );
      return;
    }
    GameProgress.recordCompletion(
      storySolverLesson.id,
      GameResult(
        firstTryCorrectForStage(responses, 'play'),
        5,
        List.of(responses),
      ),
    );
    _switch(4);
  }

  void _openQuestion(int index) {
    voice.stop();
    setState(() {
      if (stage == 3) {
        playPage = index;
      } else {
        guidedPage = index;
      }
      choice = solved ? currentAnswer : null;
      popup = false;
      feedback = solved ? explanation : '';
      replay++;
    });
    _save();
    _speak();
  }

  void _check() {
    if (choice == null) {
      setState(() => feedback = 'Choose an answer first, then tap Check.');
      return;
    }
    if (stage == 1) {
      setState(() {
        explored = choice == '33';
        feedback = explored
            ? 'Correct! 45 minus 12 equals 33. There are 33 pencils remaining.'
            : 'Try again. Subtract 2 ones from 5 ones, then 1 ten from 4 tens.';
      });
    } else if (!solved) {
      final right = choice == currentAnswer;
      final errors = mistakes;
      responses.add(
        AnswerAttempt(
          section,
          questionIndex,
          choice!,
          right,
          mistakes: errors,
          earnedStars: right ? starsForMistakes(errors) : null,
        ),
      );
      setState(() {
        if (right) {
          popup = true;
          feedback = 'Correct! $explanation';
        } else {
          feedback = 'Try again. $explanation';
        }
      });
      _read('${right ? 'Correct!' : 'Try again.'} $explanation');
    }
    _save();
  }

  Widget _assetButton(
    String label,
    String asset,
    VoidCallback? onTap, {
    double? width,
  }) => Tooltip(
    message: label,
    child: Semantics(
      button: true,
      label: label,
      enabled: onTap != null,
      child: GestureDetector(
        key: ValueKey('story-$label'),
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? .45 : 1,
          child: SizedBox(
            width: width,
            height: 52,
            child: SessionActionArtwork(
              label: label,
              fallbackAsset: '$_buttons$asset',
            ),
          ),
        ),
      ),
    ),
  );
  Future<void> _backToMap() async {
    await voice.stop();
    await saveQueue;
    await GameProgress.flush();
    if (mounted) Navigator.of(context).maybePop();
  }

  void _goals() => showSessionHint(
    context,
    title: 'Learning goals',
    message: storySolverLesson.objectives.join('\n\n'),
  );

  void _showHint() {
    final text = stage < 2
        ? storySolverLesson.objectives.join('\n\n')
        : explanation;
    showSessionHint(
      context,
      message: text,
      onReplay: () => _read(text),
      onClose: () => voice.stop(),
    );
  }

  Widget _completionBoard() => Container(
    key: const ValueKey('story-completion'),
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: const Color(0xfffffae7),
      border: Border.all(color: Colors.orange, width: 4),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      children: [
        const Icon(Icons.emoji_events, size: 90, color: Color(0xffed9e00)),
        _text('Story Solver Complete!', 28),
        const SizedBox(height: 12),
        _text('$award / 30 stars', 32, color: const Color(0xff007b2d)),
        _text('Simulate: ${earnedStageStars(responses, 'simulate')} / 15', 21),
        _text('Play: ${earnedStageStars(responses, 'play')} / 15', 21),
        const SizedBox(height: 10),
        _text('10 / 10 stories solved', 19),
        _text('${responses.length} answers recorded', 17),
        const SizedBox(height: 12),
        _text('Keep practising and checking your answers.', 19),
        TextButton(
          key: const ValueKey('story-review-play'),
          onPressed: () {
            playPage = 0;
            _switch(3);
          },
          child: const Text('Review the challenges'),
        ),
      ],
    ),
  );

  void _replayStory() {
    setState(() => replay++);
    _speak();
  }

  Widget _footer() {
    if (stage == 4) {
      return Padding(
        padding: const EdgeInsets.all(10),
        child: FilledButton.icon(
          key: const ValueKey('story-return-map'),
          onPressed: _backToMap,
          icon: const Icon(Icons.map),
          label: const Text('BACK TO MAP'),
        ),
      );
    }
    final next =
        stage == 0 ||
        stage == 1 && explored ||
        (stage == 2 || stage == 3) && solved;
    final enabled = ready;
    return SessionFooter(
      left: _assetButton('Hint', 'hint_button.png', ready ? _showHint : null),
      middle: _assetButton(
        'Replay',
        'replay_story_button.png',
        ready ? _replayStory : null,
      ),
      right: _assetButton(
        next ? 'Next' : 'Check',
        next ? 'next_button.png' : 'check_button.png',
        enabled
            ? () {
                if (stage == 0) {
                  if (page < 4) {
                    setState(() => page++);
                    _save();
                    _speak();
                  } else {
                    _switch(1);
                  }
                } else if (stage == 1 && explored) {
                  _switch(2);
                } else if ((stage == 2 || stage == 3) && solved) {
                  _nextQuestion();
                } else {
                  _check();
                }
              }
            : null,
      ),
      secondary: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if ((stage == 2 || stage == 3) && questionIndex > 0)
            SizedBox(
              width: 250,
              child: _assetButton(
                'Previous',
                'previous_button.png',
                () => _openQuestion(questionIndex - 1),
              ),
            ),
          const SizedBox.shrink(),
          IconButton(
            tooltip: 'Learning goals',
            onPressed: _goals,
            icon: const Icon(Icons.info_outline, size: 36),
          ),
        ],
      ),
    );
  }
}
