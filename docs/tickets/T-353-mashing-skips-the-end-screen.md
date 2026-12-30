# T-353 — A player still flapping never sees why the run ended

- **Status:** done · **Category:** gameplay · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-277
- **Refs:** `scripts/game_over_screen.gd` (`flap_rest`)

## Why

T-277 made the score screen deaf for 0.8 s. Someone tapping flap as they starve is still tapping
after that, and the next tap means "fly again". In a browser run on 2026-12-30 "STARVED!" was gone
about a second after it appeared.

## What

Flap restarts only after it has been left alone for 0.6 s, however long the mashing goes on.
R, a click and a tap on the button still work as soon as the 0.8 s is over.

## Acceptance criteria

- [x] Tapping 2.5 times a second for three lockouts leaves both end screens up, on Space and on the
      pad's A (`score_screen_survives_flap_mash`; it fails with the rest set to 0)
- [x] After the rest, one press restarts
- [x] A player who was not flapping waits no longer than before
