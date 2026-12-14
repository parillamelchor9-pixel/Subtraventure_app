// Lesson content from SubtraVenture_Programmer_Guide.docx.
import '../shared/lesson_definition.dart';

const buildAndRegroupILesson = LessonDefinition(
  id: "build_and_regroup_i",
  title: "Build & Regroup I",
  asset: "build&regrouping1_element.png",
  learn: [
    "When subtracting a one-digit number from a two-digit number, begin with the ones place. If there are not enough ones, exchange one ten for ten ones. Then subtract the ones and count the remaining tens.",
    "Let us solve 42 minus 7. The number 42 has 4 tens and 2 ones. Two ones are not enough to take away seven ones, so we exchange one ten.",
    "Now 42 is represented by 3 tens and 12 ones. Twelve minus 7 equals 5. Three tens remain, so 42 minus 7 equals 35.",
    "Now consider 53 minus 6. Exchange one ten to show 53 as 4 tens and 13 ones. Thirteen minus 6 equals 7. Four tens remain, so 53 minus 6 equals 47.",
  ],
  exploreDialogue: [
    "Let us solve 61 minus 8 using blocks. Build 61 with six tens and one one. Exchange one ten for ten ones. Now there are five tens and eleven ones. Take away eight ones. Three ones remain with five tens, so the answer is 53.",
  ],
  simulateIntro: "Let us practise. Remember to exchange one ten whenever the ones you have are not enough to subtract the ones you need.",
  playIntro: "You are ready for the one-digit subtraction challenge! Solve each problem. Remember to regroup when necessary.",
  objectives: [
    "Knowledge: Explain the steps in subtracting a one-digit number from a two-digit number when regrouping is needed.",
    "Skills: Solve two-digit minus one-digit subtraction problems with regrouping.",
    "Affective: Demonstrate confidence and persistence.",
  ],
  exploration: ExplorationKind.subtraction,
  start: 61,
  takeAway: 8,
  simulate: [
    GameQuestion(
      prompt: "What is 42 − 7?",
      answer: "35",
      options: ["45", "35", "36", "34"],
      explanation: "Exchange 1 ten: 42 becomes 3 tens and 12 ones. 12 − 7 = 5 ones; 3 − 0 = 3 tens. 42 − 7 = 35.",
      start: 42,
      takeAway: 7,
    ),
    GameQuestion(
      prompt: "What do we exchange when 2 ones are not enough to subtract 7?",
      answer: "One ten",
      options: ["One one", "Two tens", "One ten"],
      explanation:
          "Exchange one ten for ten ones. The total value stays the same.",
    ),
    GameQuestion(
      prompt: "After regrouping 53, how many ones do we have?",
      answer: "13",
      options: ["14", "12", "23", "13"],
      explanation: "The 3 ones and the 10 exchanged ones make 13 ones. The total is still 53.",
    ),
    GameQuestion(
      prompt: "What is 53 − 6?",
      answer: "47",
      options: ["46", "57", "47", "48"],
      explanation: "Exchange 1 ten: 53 becomes 4 tens and 13 ones. 13 − 6 = 7 ones; 4 − 0 = 4 tens. 53 − 6 = 47.",
      start: 53,
      takeAway: 6,
    ),
    GameQuestion(
      prompt: "What is 61 − 8?",
      answer: "53",
      options: ["63", "53", "54", "52"],
      explanation: "Exchange 1 ten: 61 becomes 5 tens and 11 ones. 11 − 8 = 3 ones; 5 − 0 = 5 tens. 61 − 8 = 53.",
      start: 61,
      takeAway: 8,
    ),
  ],
  play: [
    GameQuestion(
      prompt: "32 − 5",
      answer: "27",
      options: ["28", "26", "37", "27"],
      explanation: "Exchange 1 ten: 32 becomes 2 tens and 12 ones. 12 − 5 = 7 ones; 2 − 0 = 2 tens. 32 − 5 = 27.",
      start: 32,
      takeAway: 5,
    ),
    GameQuestion(
      prompt: "41 − 6",
      answer: "35",
      options: ["34", "45", "35", "36"],
      explanation: "Exchange 1 ten: 41 becomes 3 tens and 11 ones. 11 − 6 = 5 ones; 3 − 0 = 3 tens. 41 − 6 = 35.",
      start: 41,
      takeAway: 6,
    ),
    GameQuestion(
      prompt: "54 − 8",
      answer: "46",
      options: ["56", "46", "47", "45"],
      explanation: "Exchange 1 ten: 54 becomes 4 tens and 14 ones. 14 − 8 = 6 ones; 4 − 0 = 4 tens. 54 − 8 = 46.",
      start: 54,
      takeAway: 8,
    ),
    GameQuestion(
      prompt: "63 − 7",
      answer: "56",
      options: ["56", "57", "55", "66"],
      explanation: "Exchange 1 ten: 63 becomes 5 tens and 13 ones. 13 − 7 = 6 ones; 5 − 0 = 5 tens. 63 − 7 = 56.",
      start: 63,
      takeAway: 7,
    ),
    GameQuestion(
      prompt: "72 − 9",
      answer: "63",
      options: ["64", "62", "73", "63"],
      explanation: "Exchange 1 ten: 72 becomes 6 tens and 12 ones. 12 − 9 = 3 ones; 6 − 0 = 6 tens. 72 − 9 = 63.",
      start: 72,
      takeAway: 9,
    ),
  ],
);
