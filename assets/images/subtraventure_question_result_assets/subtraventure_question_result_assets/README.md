# SubtraVenture Question Result Assets

These transparent PNG assets are used for the feedback popup shown after a learner answers a question correctly.

## Included files

- `good_job_panel.png` — success panel containing only **Good Job!**
- `next_button.png` — separate NEXT button
- `yellow_star_1.png`, `yellow_star_2.png`, `yellow_star_3.png` — active earned stars
- `gray_star_1.png`, `gray_star_2.png`, `gray_star_3.png` — inactive stars

## Star-awarding rules

Count only the incorrect attempts made on the current question before the learner gives the correct answer.

- 0 mistakes: show 3 yellow stars
- 1 mistake: show 2 yellow stars and 1 gray star
- 2–3 mistakes: show 1 yellow star and 2 gray stars

Do not infer confidence, persistence, emotion, or other affective outcomes from the star count.

## Display flow

1. Reset `mistakeCount` to `0` when a new question appears.
2. Increase `mistakeCount` by `1` after each incorrect answer.
3. Give a short corrective hint and allow another attempt.
4. When the learner answers correctly, calculate the earned stars.
5. Display `good_job_panel.png`.
6. Place three star assets in a horizontal row above the panel.
7. Display `next_button.png` below the panel.
8. Record the answer, mistake count, and earned stars before opening the next question.

## Example logic

```text
if mistakeCount == 0:
    earnedStars = 3
else if mistakeCount == 1:
    earnedStars = 2
else:
    earnedStars = 1
```

For each of the three positions, use a yellow star when its position is less than or equal to `earnedStars`; otherwise use a gray star.

## Layout guidance

- Arrange the stars across the card's top edge, with the center star larger and raised, following the updated reference.
- Do not stretch the PNG assets; preserve their aspect ratios.
- Keep the popup centered and responsive on mobile screens.
- The app supplies **You earned N stars!** dynamically from the question's actual award; use **1 star** for a single star.
- Use a large NEXT button overlapping the card's lower edge. Keep the complete card inside the screen on phones and in landscape.
