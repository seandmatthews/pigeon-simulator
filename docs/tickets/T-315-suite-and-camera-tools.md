# T-315 — The parallel sim runner and the landmark camera are one command each

- **Status:** done · **Category:** dev-tooling · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-313 (the announced errors the runner reads)
- **Refs:** `tests/tools/sim_shards.py` · `tests/tools/landmark_shots.py` · T-292 (`SIM_ONLY`) · T-302

## Why

Gate 1b takes over six minutes in one process, and the script that ran it in parallel lived in a
temporary folder. The landmark camera is the only tool that judges what the town looks like;
neither guide named it, and it needed a hand-built archive to bring its pictures back.

## What

1. `sim_shards.py` cuts the scenarios, in order, into slices of about equal time and runs them side
   by side. Only the checks that measure real time get a second run, alone.
2. `landmark_shots.py` shoots views by name prefix and makes a contact sheet.
3. `VERIFICATION.md` says when to use each.

## Acceptance criteria

- [x] The runner reports the same checks as Gate 1b, and a failing scenario fails it
- [x] The camera brings back a sheet of the views asked for

## Record (2026-12-26)

- The full suite: 206 scenarios, 219 checks passed, in 184 s with eight slices. In the same run
  `parking_boot_speedup` went over its time budget beside the others and passed alone.
- `landing_heading_survives_drift` against the code before T-314: the runner exits 1 and prints both
  the failed check and the engine error.
- Three Campanile views and their sheet: 10 s.
