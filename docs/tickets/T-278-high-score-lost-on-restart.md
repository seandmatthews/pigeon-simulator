# T-278 — Restarting mid-run throws away a new high score

- **Status:** done · **Category:** gameplay · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-073
- **Refs:** adversarial review 2026-12-23 · `scripts/game.gd` `_register_hit`, `reset_run`, `_flush_high_score`

## Why

Only the first record-breaking hit in a run is written to disk. Later ones set a "dirty"
flag that is saved at game over or on quit. `reset_run()` clears that flag **without
saving**, and it runs on restart and on return to the menu. Measured on 2026-12-23: four hits
took the score to 1,000; after a restart, the file on disk said 100. The comment above
`reset_run()` says a pending record survives. It doesn't.

## What

Call `_flush_high_score()` at the top of `reset_run()`. Also save when the web page is
hidden or closed, since a browser tab may never send a quit notification.

## Acceptance criteria

- [x] After several record-breaking hits, both restart and return-to-menu leave the full record on disk
- [x] On the web build, closing the tab mid-run keeps the record
- [x] A sim scenario covers restart and return-to-menu, and fails on today's code

## Verification

Gate 1b with the redirected save path. Never touch the real `user://` save on the box.

## Result

- `reset_run()` writes a pending record before it clears the bookkeeping. Restart and
  return-to-menu both go through it, so the scenario tests that call.
- On the web, `pagehide` and `visibilitychange` write it too. `user://` reaches the browser's
  storage on a later frame, which a closing tab never runs, so the record also goes to
  `localStorage`, and loading takes the higher of the two.
- Sim row `highscore_survives_restart`; it fails with the old `reset_run()` (100, want 1000).
- Real browser, exported build with four scripted hits: 100 stored during the run, 1,000 after
  leaving the page, 1,000 loaded on return. Not tried on a phone.
- Gates 1, 1b (215 checks) and 2 (58 fps) pass on the box at `06d5b690`.
