# T-350 — The "F" beside the controls hint looks like a stray button

- **Status:** done · **Category:** ui-ux · **Value (1-5):** 2 · **Risk (1-5):** 1
- **Depends on:** T-105 (the aiming ring)
- **Refs:** T-077, T-246 (the keycap this removes) · `scripts/poop_reticle.gd`

## Why

The owner, playing the web build on a laptop on 2026-12-30: the F button "seems like it's in kind of
a weird spot. Can we just get rid of it?"

It was not a button. It was a light for the one-second wait between drops: bright when F would
work, dim while it would not. Since T-105 the aiming ring says the same thing where the player is
already looking, so the keycap only repeated it. T-246 had already tried to make it read better.

## What

Remove the keycap. The hint line still teaches "F poop", and phones keep their poop button.

## Acceptance criteria

- [x] The keycap is gone from the HUD, with its code and style
- [x] The ring still dims for the whole wait, relights after it, hides on the ground and survives a
      restart (`reticle_main_lifecycle`, which now also fails if it relights early)

## Record (2026-12-30)

- The one case the ring does not cover: with no ground ahead to aim at, past the edge of the town,
  there is no ring and so no sign of the wait.
- `poop_ready_indicator_tracks_cooldown` tested only the keycap and went with it.
