# T-278 — Restarting mid-run throws away a new high score

- **Status:** proposed · **Category:** gameplay · **Value (1-5):** 4 · **Risk (1-5):** 1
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

- [ ] After several record-breaking hits, both restart and return-to-menu leave the full record on disk
- [ ] On the web build, closing the tab mid-run keeps the record
- [ ] A sim scenario covers restart and return-to-menu, and fails on today's code

## Verification

Gate 1b with the redirected save path. Never touch the real `user://` save on the box.
