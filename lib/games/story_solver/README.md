# Story Solver

The map opens this dedicated session screen. Implemented: all five Learn
dialogues, Explore (45 minus 12), and all five Simulate stories. Play remains
pending review; finishing Simulate does not mark the whole session complete.

The five supplied question boards are used without changing their source files.
Each Simulate question continuously loops its full-scene PNG sequence at 250 ms
per frame. Play uses its supplied 160/170/250 ms timings; Challenge 3 retains its
static picture because no frame sequence is supplied. Play Challenge 5 skips the
supplied truncated `frame_03.png` and loops its five intact poses in order.
Replay restarts the picture
and narration. Playback waits for frame preloading, advances one frame per timer
tick, and pauses when backgrounded, hidden by another route, or reduced motion
is enabled. Timers are canceled on disposal. Frames use BoxFit.contain and are
painted behind the board so the border and
equation remain on top. Question 2's opaque black placeholder is masked at runtime.
Question 3 uses a nine-slice layout to shorten its large blank answer area while
preserving the picture, title, equation and corner decorations.

Reference answer choices are rendered as consistent accessible blue buttons:

1. Books: 53 minus 27 = 26 books.
2. Pesos: 35 minus 8 = 27 pesos.
3. Paper: 62 minus 28 = 34 sheets.
4. Stickers: 48 minus 15 = 33 stickers.
5. Mangoes: 74 minus 36 = 38 mangoes.

Learn retains the supplied illustration, with accurate live yellow tens and blue
ones (6 tens/4 ones to 5 tens/14 ones). Explore asks Decrease, Subtraction, then
33 pencils and supports feedback and retries. The header's incorrect Practice
Zone I label is covered by a Story Solver title without editing the asset.

Existing bundled MP3s narrate the exact guide dialogue and questions. They respect
narration volume and stop on leaving. No device TTS or API is used.

SharedPreferences draft `subtraventure.session8.preview.v1` stores stage, question,
Explore state and every submitted guided answer. Old first-question drafts migrate
without losing attempts or stars. Questions award 3/2/1 stars based on mistakes,
once only, for at most 15 Simulate stars. Reviewing previous questions or reopening
does not duplicate awards. No affective outcome is inferred from answers.

SafeArea protects the header/footer; the main content scrolls on smaller phones.
