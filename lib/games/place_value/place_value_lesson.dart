// Lesson content from SubtraVenture_Programmer_Guide.docx.
import '../shared/lesson_definition.dart';

const placeValueLesson = LessonDefinition(
  id: "place_value",
  title: "Place Value",
  asset: "place_value_element.png",
  learn: [
    "Hello, Math Explorer! Before we learn subtraction, let us discover how numbers are made.",
    "A digit is a symbol we use to write a number. For example, 4 and 7 are digits in the number 47.",
    "Ones tell us how many individual units we have. Tens tell us how many groups of ten we have. When we group ten ones together, we get one ten.",
    "In a two-digit number, the digit on the left represents tens, and the digit on the right represents ones. Let us look at 47!",
    "The digit 4 is in the tens place, so its value is 40. The digit 7 is in the ones place, so its value is 7. Therefore, 47 means 4 tens and 7 ones. Forty plus seven equals 47.",
  ],
  exploreDialogue: [
    "Let us build the number 63. A tens rod represents 10, and a small cube represents 1. Drag six tens rods into the Tens column and three ones cubes into the Ones column. Six tens are 60, and three ones are 3. Together, 60 plus 3 equals 63. Now try building 25 and 81.",
  ],
  simulateIntro: "Let us practise together. Think about the place of each digit before you answer. You can take your time.",
  playIntro: "It is time for the Build It Right challenge! Answer each question by choosing the correct answer or building the number. Check your tens and ones carefully.",
  objectives: [
    "Knowledge: Identify the tens and ones places in a two-digit number.",
    "Skills: Represent two-digit numbers using tens rods, ones cubes, and a place-value chart.",
    "Affective: Demonstrate attentiveness and willingness to participate.",
  ],
  exploration: ExplorationKind.placeValue,
  start: 63,
  takeAway: 0,
  simulate: [
    GameQuestion(
      prompt: "In 47, how many tens are there?",
      answer: "4 tens",
      options: ["14 tens", "4 tens", "5 tens", "3 tens"],
      explanation: "4 tens. Count the tens and ones carefully.",
    ),
    GameQuestion(
      prompt: "In 47, how many ones are there?",
      answer: "7 ones",
      options: ["7 ones", "8 ones", "6 ones", "17 ones"],
      explanation: "7 ones. Count the tens and ones carefully.",
    ),
    GameQuestion(
      prompt: "What is the value of 6 in 63?",
      answer: "60",
      options: ["61", "59", "70", "60"],
      explanation: "A digit in the tens place is worth ten times the digit; a digit in the ones place is worth the digit itself. Here the value is 60.",
    ),
    GameQuestion(
      prompt: "What is the value of 3 in 63?",
      answer: "3",
      options: ["2", "13", "3", "4"],
      explanation: "A digit in the tens place is worth ten times the digit; a digit in the ones place is worth the digit itself. Here the value is 3.",
    ),
    GameQuestion(
      prompt: "What number is made by 5 tens and 2 ones?",
      answer: "52",
      options: ["62", "52", "53", "51"],
      explanation: "52. Count the tens and ones carefully.",
    ),
  ],
  play: [
    GameQuestion(
      prompt: "Represent 34 using tens and ones.",
      answer: "3 tens and 4 ones",
      options: ["4 tens and 4 ones", "3 tens and 4 ones", "4 tens and 3 ones"],
      explanation: "The left digit counts tens; the right digit counts ones. The correct representation is 3 tens and 4 ones.",
    ),
    GameQuestion(
      prompt: "How many tens are in 58?",
      answer: "5 tens",
      options: ["4 tens", "15 tens", "5 tens", "6 tens"],
      explanation: "5 tens. Count the tens and ones carefully.",
    ),
    GameQuestion(
      prompt: "What number is made by 7 tens and 4 ones?",
      answer: "74",
      options: ["84", "74", "75", "73"],
      explanation: "74. Count the tens and ones carefully.",
    ),
    GameQuestion(
      prompt: "What is the value of 6 in 69?",
      answer: "60",
      options: ["60", "61", "59", "70"],
      explanation: "A digit in the tens place is worth ten times the digit; a digit in the ones place is worth the digit itself. Here the value is 60.",
    ),
    GameQuestion(
      prompt: "Which representation shows 82 correctly?",
      answer: "8 tens and 2 ones",
      options: ["8 tens and 2 ones", "2 tens and 8 ones", "9 tens and 2 ones"],
      explanation: "The left digit counts tens; the right digit counts ones. The correct representation is 8 tens and 2 ones.",
    ),
  ],
);
