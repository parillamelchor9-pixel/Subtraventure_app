const questionsPerAssessment = 5;
const maxQuestionStars = 3;
const maxStageStars = questionsPerAssessment * maxQuestionStars;
const maxSessionStars = maxStageStars * 2;

int starsForMistakes(int mistakes) => mistakes <= 0
    ? 3
    : mistakes == 1
    ? 2
    : 1;
