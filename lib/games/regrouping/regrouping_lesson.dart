// Lesson content from SubtraVenture_Programmer_Guide.docx.
import '../shared/lesson_definition.dart';

const regroupingLesson = LessonDefinition(
  id: "regrouping",
  title: "Regrouping",
  asset: "regrouping_element.png",
  learn: [
    "Sometimes, we do not have enough ones to subtract the number we need. We can exchange one ten for ten ones. This is called regrouping.",
    "One ten is equal to ten ones. Regrouping changes how the number is shown, but it does not change its total value.",
    "Let us solve 32 minus 7. The number 32 has 3 tens and 2 ones. We cannot take away 7 ones from only 2 ones.",
    "Exchange one ten for ten ones. Now 32 is shown as 2 tens and 12 ones. The total is still 32.",
    "Subtract the ones: 12 minus 7 equals 5. Two tens remain, so the answer is 25. Therefore, 32 minus 7 equals 25.",
  ],
  exploreDialogue: [
    "Look at 42. It has 4 tens and 2 ones. Tap one tens rod to exchange it for ten ones. Now you have 3 tens and 12 ones. Take away 7 ones. Count what remains: 3 tens and 5 ones, which makes 35.",
  ],
  simulateIntro: "Let us check what you know about regrouping. Listen to each question and think about what happens when one ten is exchanged.",
  playIntro: "Look at the ones digits. Decide whether you need to regroup. Choose “Regroup” or “No regrouping” for each subtraction problem.",
  objectives: [
    "Knowledge: Explain that one ten equals ten ones and describe why regrouping is needed.",
    "Skills: Demonstrate regrouping using digital base-ten blocks.",
    "Affective: Show patience and perseverance.",
  ],
  exploration: ExplorationKind.subtraction,
  start: 42,
  takeAway: 7,
  simulate: [
    GameQuestion(
      prompt: "How many ones are in one ten?",
      answer: "10",
      options: ["20", "10", "11", "9"],
      explanation: "One ten is equal to 10 ones.",
    ),
    GameQuestion(
      prompt: "In 42, how many tens and ones are there before regrouping?",
      answer: "4 tens and 2 ones",
      options: ["2 tens and 4 ones", "5 tens and 2 ones", "4 tens and 2 ones"],
      explanation: "The left digit counts tens; the right digit counts ones. The correct representation is 4 tens and 2 ones.",
    ),
    GameQuestion(
      prompt: "After exchanging one ten, how many tens remain?",
      answer: "3 tens",
      options: ["2 tens", "3 tens", "4 tens", "5 tens"],
      explanation: "One ten was exchanged, so 4 tens became 3 tens.",
    ),
    GameQuestion(
      prompt: "After exchanging one ten, how many ones do we have?",
      answer: "12 ones",
      options: ["11 ones", "22 ones", "12 ones", "13 ones"],
      explanation: "The 2 ones and 10 exchanged ones make 12 ones.",
    ),
    GameQuestion(
      prompt: "What is 42 − 7?",
      answer: "35",
      options: ["45", "35", "36", "34"],
      explanation: "Exchange 1 ten: 42 becomes 3 tens and 12 ones. 12 − 7 = 5 ones; 3 − 0 = 3 tens. 42 − 7 = 35.",
      start: 42,
      takeAway: 7,
    ),
  ],
  play: [
    GameQuestion(
      prompt: "Does 35 − 4 need regrouping?",
      answer: "No regrouping",
      options: ["No regrouping", "Regroup"],
      explanation: "No regrouping is needed. 5 − 4 = 1 one; 3 − 0 = 3 tens. 35 − 4 = 31.",
      start: 35,
      takeAway: 4,
    ),
    GameQuestion(
      prompt: "Does 42 − 7 need regrouping?",
      answer: "Regroup",
      options: ["Regroup", "No regrouping"],
      explanation: "Exchange 1 ten: 42 becomes 3 tens and 12 ones. 12 − 7 = 5 ones; 3 − 0 = 3 tens. 42 − 7 = 35.",
      start: 42,
      takeAway: 7,
    ),
    GameQuestion(
      prompt: "Does 56 − 3 need regrouping?",
      answer: "No regrouping",
      options: ["No regrouping", "Regroup"],
      explanation: "No regrouping is needed. 6 − 3 = 3 ones; 5 − 0 = 5 tens. 56 − 3 = 53.",
      start: 56,
      takeAway: 3,
    ),
    GameQuestion(
      prompt: "Does 61 − 8 need regrouping?",
      answer: "Regroup",
      options: ["Regroup", "No regrouping"],
      explanation: "Exchange 1 ten: 61 becomes 5 tens and 11 ones. 11 − 8 = 3 ones; 5 − 0 = 5 tens. 61 − 8 = 53.",
      start: 61,
      takeAway: 8,
    ),
    GameQuestion(
      prompt: "Does 74 − 2 need regrouping?",
      answer: "No regrouping",
      options: ["No regrouping", "Regroup"],
      explanation: "No regrouping is needed. 4 − 2 = 2 ones; 7 − 0 = 7 tens. 74 − 2 = 72.",
      start: 74,
      takeAway: 2,
    ),
  ],
);
