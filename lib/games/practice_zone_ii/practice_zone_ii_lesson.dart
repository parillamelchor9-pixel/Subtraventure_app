// Lesson content from SubtraVenture_Programmer_Guide.docx.
import '../shared/lesson_definition.dart';

const practiceZoneIILesson = LessonDefinition(
  id: "practice_zone_ii",
  title: "Practice Zone II",
  asset: 'practice_zone2_element.png',
  learn: [
    "Mathematicians check their answers to make sure they are correct. We can check subtraction by adding the difference to the number we subtracted. The result should equal the starting number.",
    "Let us check 52 minus 27 equals 25. Add 25 plus 27. The result is 52, which is the starting number, so our subtraction answer is correct.",
    "Now look at this incorrect answer: 52 minus 27 equals 35. This is not correct. We must regroup 52 as 4 tens and 12 ones. Twelve minus 7 equals 5, and 4 tens minus 2 tens equals 2 tens. The correct answer is 25.",
    "When you make a mistake, do not give up. Find the step that needs fixing, correct it, and check the answer again.",
  ],
  exploreDialogue: [
    "Some subtraction solutions contain mistakes. Look carefully at each example and tap the solution that is incorrect. The first example says 42 minus 17 equals 35. Regroup 42 as 3 tens and 12 ones. Twelve minus 7 is 5, and 3 tens minus 1 ten is 2 tens. The correct answer is 25. The other examples, 64 minus 28 equals 36 and 75 minus 23 equals 52, are correct.",
  ],
  simulateIntro: "Let us practise solving and checking. For each question, calculate carefully. For the error question, decide whether the stated answer is correct.",
  playIntro: "This time, answer independently. Read each question carefully. There will be no hint before your first attempt, but you can review the explanation after answering.",
  objectives: [
    "Knowledge: Identify common subtraction errors and explain how addition can check a subtraction answer.",
    "Skills: Solve subtraction problems independently, identify incorrect solutions, and correct errors.",
    "Affective: Demonstrate honesty when checking answers, openness to feedback, and persistence.",
  ],
  exploration: ExplorationKind.errorCheck,
  start: 42,
  takeAway: 17,
  simulate: [
    GameQuestion(
      prompt: "What is 61 − 26?",
      answer: "35",
      options: ["45", "35", "36", "34"],
      explanation: "Exchange 1 ten: 61 becomes 5 tens and 11 ones. 11 − 6 = 5 ones; 5 − 2 = 3 tens. 61 − 26 = 35.",
      start: 61,
      takeAway: 26,
    ),
    GameQuestion(
      prompt: "What is 83 − 41?",
      answer: "42",
      options: ["42", "43", "41", "52"],
      explanation: "No regrouping is needed. 3 − 1 = 2 ones; 8 − 4 = 4 tens. 83 − 41 = 42.",
      start: 83,
      takeAway: 41,
    ),
    GameQuestion(
      prompt: "What is 54 − 19?",
      answer: "35",
      options: ["36", "34", "45", "35"],
      explanation: "Exchange 1 ten: 54 becomes 4 tens and 14 ones. 14 − 9 = 5 ones; 4 − 1 = 3 tens. 54 − 19 = 35.",
      start: 54,
      takeAway: 19,
    ),
    GameQuestion(
      prompt: "What is 72 − 38?",
      answer: "34",
      options: ["33", "44", "34", "35"],
      explanation: "Exchange 1 ten: 72 becomes 6 tens and 12 ones. 12 − 8 = 4 ones; 6 − 3 = 3 tens. 72 − 38 = 34.",
      start: 72,
      takeAway: 38,
    ),
    GameQuestion(
      prompt: "Complete 46 − □ = 21.",
      answer: "25",
      options: ["35", "25", "26", "24"],
      explanation:
          "The missing number is 46 − 21 = 25. Check by adding it to 21.",
    ),
    GameQuestion(
      prompt: "Is 63 − 28 = 45 correct?",
      answer: "No; the correct answer is 35",
      options: [
        "No; answer 45",
        "No; the correct answer is 35",
        "Yes; answer 35",
      ],
      explanation: "Exchange 1 ten: 63 becomes 5 tens and 13 ones. 13 − 8 = 5 ones; 5 − 2 = 3 tens. 63 − 28 = 35.",
      start: 63,
      takeAway: 28,
    ),
  ],
  play: [
    GameQuestion(
      prompt: "74 − 6",
      answer: "68",
      options: ["69", "67", "78", "68"],
      explanation: "Exchange 1 ten: 74 becomes 6 tens and 14 ones. 14 − 6 = 8 ones; 6 − 0 = 6 tens. 74 − 6 = 68.",
      start: 74,
      takeAway: 6,
    ),
    GameQuestion(
      prompt: "65 − 23",
      answer: "42",
      options: ["41", "52", "42", "43"],
      explanation: "No regrouping is needed. 5 − 3 = 2 ones; 6 − 2 = 4 tens. 65 − 23 = 42.",
      start: 65,
      takeAway: 23,
    ),
    GameQuestion(
      prompt: "53 − 27",
      answer: "26",
      options: ["36", "26", "27", "25"],
      explanation: "Exchange 1 ten: 53 becomes 4 tens and 13 ones. 13 − 7 = 6 ones; 4 − 2 = 2 tens. 53 − 27 = 26.",
      start: 53,
      takeAway: 27,
    ),
    GameQuestion(
      prompt: "81 − 46",
      answer: "35",
      options: ["35", "36", "34", "45"],
      explanation: "Exchange 1 ten: 81 becomes 7 tens and 11 ones. 11 − 6 = 5 ones; 7 − 4 = 3 tens. 81 − 46 = 35.",
      start: 81,
      takeAway: 46,
    ),
    GameQuestion(
      prompt: "92 − 51",
      answer: "41",
      options: ["42", "40", "51", "41"],
      explanation: "No regrouping is needed. 2 − 1 = 1 ones; 9 − 5 = 4 tens. 92 − 51 = 41.",
      start: 92,
      takeAway: 51,
    ),
    GameQuestion(
      prompt: "44 − □ = 19",
      answer: "25",
      options: ["24", "35", "25", "26"],
      explanation:
          "The missing number is 44 − 19 = 25. Check by adding it to 19.",
    ),
  ],
);
