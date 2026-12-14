import 'session_layout.dart';
import 'fullscreen_session.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'base_ten_blocks.dart';
import 'explore_activity.dart';
import 'game_progress.dart';
import 'lesson_definition.dart';
import 'narration_controller.dart';
import '../place_value/place_value_screen.dart';
import '../regrouping/regrouping_screen.dart';
import '../build_and_regroup_i/build_and_regroup_i_screen.dart';
import '../build_and_regroup_ii/build_and_regroup_ii_screen.dart';
import '../quick_subtract/quick_subtract_screen.dart';
import '../practice_zone_i/practice_zone_i_screen.dart';
import '../practice_zone_ii/practice_zone_ii_screen.dart';
import '../story_solver/story_solver_screen.dart';

enum _Phase { learn, explore, simulate, play, complete }

class LessonScreen extends StatefulWidget {
  const LessonScreen({
    super.key,
    required this.lesson,
    this.retake = false,
    this.narrationVolume = 0.58,
  });
  final LessonDefinition lesson;
  final bool retake;
  final double narrationVolume;
  @override
  State<LessonScreen> createState() => _LessonEntryState();

  Widget buildLesson(BuildContext context) => lesson.id == 'place_value'
      ? PlaceValueScreen(narrationVolume: narrationVolume)
      : lesson.id == 'regrouping'
      ? RegroupingScreen(narrationVolume: narrationVolume)
      : lesson.id == 'build_and_regroup_i'
      ? BuildAndRegroupIScreen(narrationVolume: narrationVolume)
      : lesson.id == 'build_and_regroup_ii'
      ? BuildAndRegroupIIScreen(
          narrationVolume: narrationVolume,
          freshStart: retake,
        )
      : lesson.id == 'quick_subtract'
      ? QuickSubtractScreen(narrationVolume: narrationVolume)
      : lesson.id == 'practice_zone_i'
      ? PracticeZoneIScreen(
          narrationVolume: narrationVolume,
          freshStart: retake,
        )
      : lesson.id == 'practice_zone_ii'
      ? PracticeZoneIIScreen(
          narrationVolume: narrationVolume,
          freshStart: retake,
        )
      : lesson.id == 'story_solver'
      ? StorySolverScreen(narrationVolume: narrationVolume, freshStart: retake)
      : _StandardLessonScreen(lesson: lesson, narrationVolume: narrationVolume);
}

class _LessonEntryState extends State<LessonScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.retake) GameProgress.startRetake(widget.lesson.id);
  }

  @override
  Widget build(BuildContext context) => widget.buildLesson(context);
}

class _StandardLessonScreen extends StatefulWidget {
  const _StandardLessonScreen({
    required this.lesson,
    required this.narrationVolume,
  });
  final LessonDefinition lesson;
  final double narrationVolume;
  @override
  State<_StandardLessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<_StandardLessonScreen>
    with SingleTickerProviderStateMixin {
  _Phase phase = _Phase.learn;
  int page = 0, questionIndex = 0, firstTryCorrect = 0, attemptsForQuestion = 0;
  bool exploreDone = false, correct = false;
  String? selected;
  String feedback = '';
  final attempts = <AnswerAttempt>[];
  late final _narration = NarrationController(volume: widget.narrationVolume);
  late final _teacher = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat(reverse: true);
  LessonDefinition get lesson => widget.lesson;
  List<GameQuestion> get questions =>
      phase == _Phase.simulate ? lesson.scoredSimulate : lesson.scoredPlay;
  GameQuestion get question => questions[questionIndex];
  int get score => earnedSessionStars(attempts);
  int get simulateStars => earnedStageStars(attempts, 'simulate');
  int get playStars => earnedStageStars(attempts, 'play');

  String get dialogue => switch (phase) {
    _Phase.learn => lesson.learn[page],
    _Phase.explore => lesson.exploreDialogue.join(' '),
    _Phase.simulate =>
      selected == null
          ? showAssessmentIntro(questionIndex, attempts, 'simulate')
                ? lesson.simulateIntro
                : question.prompt
          : feedback,
    _Phase.play =>
      selected == null
          ? showAssessmentIntro(questionIndex, attempts, 'play')
                ? lesson.playIntro
                : question.prompt
          : feedback,
    _Phase.complete =>
      'Well done, Math Explorer! You completed ${lesson.title}. Keep practicing and checking your answers.',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _replay();
    });
  }

  void _replay() {
    final text =
        (phase == _Phase.simulate || phase == _Phase.play) && selected == null
        ? assessmentNarration(
            phase == _Phase.play ? lesson.playIntro : lesson.simulateIntro,
            question.prompt,
            questionIndex,
            attempts,
            phase.name,
          )
        : dialogue;
    _narration.speak(text);
  }

  @override
  void dispose() {
    _narration.dispose();
    _teacher.dispose();
    super.dispose();
  }

  void _advance() {
    setState(() {
      if (phase == _Phase.learn && page < lesson.learn.length - 1) {
        page++;
      } else if (phase == _Phase.simulate || phase == _Phase.play) {
        if (questionIndex < questions.length - 1) {
          questionIndex++;
        } else if (phase == _Phase.simulate) {
          phase = _Phase.play;
          questionIndex = 0;
        } else {
          phase = _Phase.complete;
          GameProgress.recordCompletion(
            lesson.id,
            GameResult(
              firstTryCorrect,
              lesson.scoredPlay.length,
              List.unmodifiable(attempts),
            ),
          );
        }
        correct = false;
        selected = null;
        feedback = '';
        attemptsForQuestion = 0;
      } else {
        phase = _Phase.values[phase.index + 1];
      }
    });
    _replay();
  }

  void _answer(String answer) {
    if (correct) return;
    final right = answer == question.answer;
    final mistakes =
        mistakesForQuestion(attempts, phase.name, questionIndex) +
        (right ? 0 : 1);
    attempts.add(
      AnswerAttempt(
        phase.name,
        questionIndex,
        answer,
        right,
        mistakes: mistakes,
        earnedStars: right ? starsForMistakes(mistakes) : null,
      ),
    );
    setState(() {
      selected = answer;
      if (phase == _Phase.play && attemptsForQuestion == 0 && right) {
        firstTryCorrect++;
      }
      attemptsForQuestion++;
      correct = right;
      feedback = right
          ? 'Correct! ${question.explanation}'
          : 'Try again. ${question.explanation}';
    });
    _replay();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff17232d),
    body: FullscreenSession(
      background: 'assets/images/main_screen/main_background.png',
      tint: const Color(0xeefcf1d8),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: sessionContentWidth(context)),
            child: Stack(
              children: [
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: 'Back to map',
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.arrow_back,
                              color: Color(0xff643509),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              lesson.title,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: Color(0xff643509),
                              ),
                            ),
                          ),
                          Text(
                            '$score / 30 ★',
                            key: const ValueKey('lesson-stars'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xff643509),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          for (var i = 0; i < 4; i++)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: phase.index >= i
                                        ? const Color(0xff397c32)
                                        : const Color(0xffe3d3ad),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    ['Learn', 'Explore', 'Simulate', 'Play'][i],
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: phase.index >= i
                                          ? Colors.white
                                          : const Color(0xff70502b),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: SessionFit(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _teacherCard(),
                            const SizedBox(height: 16),
                            if (phase == _Phase.learn) ..._learn(),
                            if (phase == _Phase.explore)
                              ExploreActivity(
                                lesson: lesson,
                                onCompleted: () =>
                                    setState(() => exploreDone = true),
                              ),
                            if (phase == _Phase.simulate ||
                                phase == _Phase.play)
                              ..._question(),
                            if (phase == _Phase.complete) ..._completion(),
                          ],
                        ),
                      ),
                    ),
                    if (phase != _Phase.complete)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            key: const ValueKey('lesson-next'),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xff397c32),
                              padding: const EdgeInsets.all(16),
                            ),
                            onPressed:
                                phase == _Phase.explore && !exploreDone ||
                                    (phase == _Phase.simulate ||
                                            phase == _Phase.play) &&
                                        !correct
                                ? null
                                : _advance,
                            child: Text(switch (phase) {
                              _Phase.learn =>
                                page < lesson.learn.length - 1
                                    ? 'Next'
                                    : 'Explore with blocks',
                              _Phase.explore => 'Start guided practice',
                              _Phase.simulate =>
                                questionIndex < questions.length - 1
                                    ? 'Next question'
                                    : 'Start challenge',
                              _Phase.play =>
                                questionIndex < questions.length - 1
                                    ? 'Next question'
                                    : 'See my results',
                              _ => 'Next',
                            }),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _teacherCard() => ListenableBuilder(
    listenable: _narration,
    builder: (context, _) => Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xffdfc98e)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedBuilder(
                animation: _teacher,
                builder: (context, child) => Transform.translate(
                  offset: Offset(
                    0,
                    math.sin(_teacher.value * math.pi) *
                        (_narration.speaking ? -5 : -2),
                  ),
                  child: child,
                ),
                child: const CircleAvatar(
                  backgroundColor: Color(0xffd8efd5),
                  child: Text('👩‍🏫', style: TextStyle(fontSize: 28)),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Teacher Maya',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              IconButton(
                tooltip: 'Replay narration',
                onPressed: _replay,
                icon: const Icon(Icons.replay),
              ),
              IconButton(
                tooltip: _narration.muted
                    ? 'Unmute narration'
                    : 'Mute narration',
                onPressed: () {
                  setState(() => _narration.muted = !_narration.muted);
                  if (_narration.muted) {
                    _narration.stop();
                  } else {
                    _replay();
                  }
                },
                icon: Icon(
                  _narration.muted ? Icons.volume_off : Icons.volume_up,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _subtitle(dialogue),
          if (_narration.speaking)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Speaking…',
                style: TextStyle(color: Color(0xff397c32)),
              ),
            ),
          if (_narration.unavailable)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Teacher audio is unavailable. You can read the teacher’s words above.',
                style: TextStyle(fontSize: 12),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _subtitle(String text) {
    final canHighlight =
        _narration.speaking && _narration.spokenText.startsWith(text);
    final start = canHighlight ? _narration.wordStart.clamp(0, text.length) : 0;
    final end = canHighlight ? _narration.wordEnd.clamp(start, text.length) : 0;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: text.substring(0, start)),
          TextSpan(
            text: text.substring(start, end),
            style: const TextStyle(
              backgroundColor: Color(0xffffe47b),
              fontWeight: FontWeight.w800,
            ),
          ),
          TextSpan(text: text.substring(end)),
        ],
      ),
      style: const TextStyle(fontSize: 16, height: 1.5),
    );
  }

  List<Widget> _learn() => [
    Text(
      'Discussion ${page + 1} of ${lesson.learn.length}',
      style: const TextStyle(fontWeight: FontWeight.w700),
    ),
    const SizedBox(height: 12),
    if (lesson.exploration == ExplorationKind.placeValue) ...[
      const Text(
        '47 = 4 tens + 7 ones',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
      ),
      const SizedBox(height: 12),
      const BaseTenBlocks(tens: 4, ones: 7),
    ] else
      Image.asset('assets/images/map_screen/${lesson.asset}', height: 160),
    ExpansionTile(
      title: const Text('What we will learn'),
      children: [
        for (final objective in lesson.objectives)
          Padding(padding: const EdgeInsets.all(8), child: Text(objective)),
      ],
    ),
    if (page > 0)
      TextButton(
        onPressed: () {
          setState(() => page--);
          _replay();
        },
        child: const Text('Previous explanation'),
      ),
  ];

  List<Widget> _question() => [
    Text(
      '${phase == _Phase.simulate ? 'Guided practice' : 'Challenge'} • ${questionIndex + 1} of ${questions.length}',
      style: const TextStyle(fontWeight: FontWeight.w800),
    ),
    const SizedBox(height: 8),
    LinearProgressIndicator(
      value: (questionIndex + (correct ? 1 : 0)) / questions.length,
      color: const Color(0xff397c32),
      backgroundColor: const Color(0xffe1d4ae),
    ),
    const SizedBox(height: 16),
    Text(
      question.prompt,
      style: const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w900,
        color: Color(0xff643509),
      ),
    ),
    if (question.unit != null)
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: List.generate(
            question.start!,
            (i) => Icon(
              switch (question.unit) {
                'books' => Icons.menu_book,
                'pesos' => Icons.monetization_on,
                'pencils' => Icons.edit,
                'mangoes' => Icons.eco,
                _ => Icons.star,
              },
              size: 18,
              color: i < question.takeAway!
                  ? const Color(0xffc2b8a2)
                  : const Color(0xffeea100),
            ),
          ),
        ),
      ),
    const SizedBox(height: 16),
    for (final option in question.options)
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: OutlinedButton(
          key: ValueKey('answer:$option'),
          onPressed: correct ? null : () => _answer(option),
          style: OutlinedButton.styleFrom(
            backgroundColor: selected == option
                ? (correct ? const Color(0xffccebc8) : const Color(0xffffdfbf))
                : Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
            foregroundColor: const Color(0xff643509),
          ),
          child: Text(
            option,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    if (feedback.isNotEmpty)
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: correct ? const Color(0xffd8efd5) : const Color(0xffffdfbf),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          feedback,
          key: const ValueKey('answer-feedback'),
          style: const TextStyle(fontSize: 16),
        ),
      ),
    if (phase == _Phase.simulate)
      TextButton.icon(
        onPressed: () {
          setState(() => feedback = question.explanation);
          _narration.speak(question.explanation);
        },
        icon: const Icon(Icons.lightbulb_outline),
        label: const Text('Show hint'),
      ),
  ];

  List<Widget> _completion() => [
    const Icon(Icons.emoji_events, size: 86, color: Color(0xffe8a000)),
    const Text(
      'Mission complete!',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
    ),
    const SizedBox(height: 12),
    Text(
      '$score / 30 stars\nSimulate: $simulateStars / 15\nPlay: $playStars / 15',
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 20),
    ),
    const Text(
      'You solved every challenge. Review any tricky answers below.',
      textAlign: TextAlign.center,
    ),
    const SizedBox(height: 16),
    for (var i = 0; i < lesson.scoredPlay.length; i++)
      ExpansionTile(
        title: Text(lesson.scoredPlay[i].prompt),
        subtitle: Text('Answer: ${lesson.scoredPlay[i].answer}'),
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(lesson.scoredPlay[i].explanation),
          ),
        ],
      ),
    if (lesson.reviewQuestions.isNotEmpty) ...[
      const Text(
        'Extra practice (unscored)',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      for (final question in lesson.reviewQuestions)
        ExpansionTile(
          title: Text(question.prompt),
          subtitle: const Text('Review the solution'),
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Answer: ${question.answer}. ${question.explanation}',
              ),
            ),
            TextButton.icon(
              onPressed: () => _narration.speak(
                '${question.prompt} ${question.explanation}',
              ),
              icon: const Icon(Icons.volume_up),
              label: const Text('Listen to the explanation'),
            ),
          ],
        ),
    ],
    FilledButton(
      onPressed: () => Navigator.pop(context),
      child: const Text('Back to map'),
    ),
    TextButton(
      onPressed: () {
        setState(() {
          phase = _Phase.learn;
          page = questionIndex = firstTryCorrect = attemptsForQuestion = 0;
          exploreDone = correct = false;
          selected = null;
          feedback = '';
          attempts.clear();
        });
        _replay();
      },
      child: const Text('Play again'),
    ),
  ];
}
