# T-357 — A person is worth more than a car

- **Status:** done · **Category:** gameplay · **Value (1-5):** 3 · **Risk (1-5):** 2
- **Depends on:** T-114, T-115, T-284
- **Refs:** `scripts/game.gd` (favor exports), `docs/DESIGN.md` favor table

## Why

The owner wants people worth more than cars. Points already did that (100 against 30), but favor, which
wins the game, did the opposite: a visitor paid +3 and a visitor's car +6.

## What

- A visitor pays +6 favor and a visitor's car +3.
- Points stay as they were. So do the costs: a local −1, a local's car −2, a superfan −8.
- 17 visitors on foot now win a run, where it took 34. By cars alone it takes 34, where it took 17.

## Acceptance criteria

- [x] A visitor pays more favor and more points than a visitor's car (`ames_economy_pins`)
- [x] Winning still works from the last hit (`favor_max_ends_run_victory`)
- [x] Seen in a browser: +6 for a visitor, +3 for a visitor's car

## Evidence

- Web export in Chromium: a first splat on a visitor left favor at 6, one on a visitor's lot car at 3.
- Unproven: whether a run now feels too short or too long (line in PLAYTEST.md).
