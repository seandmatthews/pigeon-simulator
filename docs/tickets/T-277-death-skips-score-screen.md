# T-277 — Flapping as you starve skips the score screen

- **Status:** done · **Category:** gameplay · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-010
- **Refs:** adversarial review 2026-12-23 · `scripts/game_over_screen.gd` `_open`, `_unhandled_input`

## Why

Space is both "flap" and "fly again". A player about to starve is usually pressing it, so
the next press restarts the run at once. Confirmed on 2026-12-23 with real key presses: the
game went from starving to a new run with score 0, and the score screen was never readable.
The same applies to the pad's A button and to the touch buttons.

## What

Ignore restart and menu input for about 0.8 s after the screen opens, and until the flap
input has been released once. Give the Fly Again button focus only when input is accepted,
because a focused button also reacts to Space. Do the same for the victory screen.

## Acceptance criteria

- [x] Mashing flap through the end of a run leaves the score screen open for at least 0.8 s
- [x] Holding flap through the end does not restart until it is released and pressed again
- [x] After the lockout, one press restarts, on keyboard, pad and touch
- [x] A sim scenario covers mash and hold, for starvation and victory, and fails on today's code

## Verification

Gate 1b, plus one pilot run. The harness holds key presses back while the game is paused,
so send real key events with `xdotool` on the box.

## Result

- `GameOverScreen.input_lockout` is 0.8 s. The buttons are disabled for that long. Space and
  the pad's A restart only once they have been released after it.
- R, M, a click or a tap work as soon as the lockout ends, even with flap still held.
- Sim row `score_screen_survives_flap_mash` covers both endings with keyboard, pad and touch
  events. It fails with the old behaviour put back.
- Real browser, exported build, Space pressed about 8 times a second through starvation: the
  screen stayed up 906 to 934 ms each time. This replaced the pilot run with `xdotool`.
- Gates 1, 1b (215 checks) and 2 (58 fps) pass on the box at `06d5b690`.
