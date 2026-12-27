# T-313 — The gates pass over engine errors and stalls

- **Status:** done · **Category:** dev-tooling · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-314 (the one real error the new scan found)
- **Refs:** `tools/gate-box.sh` · `tests/autoplay.gd` · `VERIFICATION.md` · T-257 (the script error scan)

## Why

Gate 1b looked only for `SCRIPT ERROR`, so an engine `ERROR` in its log passed unread. The guide
said Gate 2 fails on `SCRIPT ERROR`, but the runner never looked. Gate 2 also judged only the mean
frame rate, which hides a stall. The guide named one of the four checks that measure real time.

## What

1. Gates 1b and 2 fail on any `ERROR` line. A scenario that provokes one on purpose announces its
   text with `_expect_error`, which holds until that scenario ends.
2. Autoplay reports the slowest second in flight as `fps_low=` and logs each second under 30 fps.
   Gate 2 holds that second to the same 30 fps floor as the mean.
3. The guide lists the real-time checks by pointing at `WALL_CLOCK` in `sim_shards.py`.

## Acceptance criteria

- [x] The scan reports an unannounced engine error and accepts an announced one
- [x] Gate 2 prints the slowest second and fails below the floor
- [x] Gates 1, 1b and 2 green on the box

## Record (2026-12-26)

- The scan was run on a made-up log with an announced error, the same error after its scenario
  ended, an engine, user and script error, and Godot's exit line: it reported the four it should.
- The old Gate 1b log held five `ERROR` lines: four that two scenarios provoke, now announced, and
  the landing fault of T-314.
- A robot flight: 58 fps on average, 46 in the slowest second. The three seconds after the start and
  after the restart are left out, so a stall there is not judged.
- The official gate run on `50b8b01`: PASS, 219 checks, 57 fps on average and 46 in the slowest second. The failing side of the
  slow-second floor was read through, not run.
- The invisible woods of T-312 would still pass: Godot prints nothing when it drops a MultiMesh
  buffer. `woods_where_mapped` and the landmark camera cover that.
