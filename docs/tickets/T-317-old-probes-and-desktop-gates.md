# T-317 — Six probes are broken, and two gate scripts start Godot on the owner's desktop

- **Status:** done · **Category:** dev-tooling · **Value (1-5):** 2 · **Risk (1-5):** 1
- **Depends on:** —
- **Refs:** T-261 (Godot runs on the box) · `tools/probe_*.gd` · `tests/tools/perf_probe.gd`

## Why

All 25 probes were run on the box on 2026-12-26. Six hit script errors: `perf_probe` hid a node
that cannot be hidden, `probe_sit_geometry` called a removed engine function, and four ran without
the project's autoloads. `sim_gate.mjs` and `storm_gate.mjs` defaulted to the desktop's Godot,
which hard rule 1 forbids. Eleven tool headers gave a desktop command line.

## What

1. Fix the two calls. Turn the four into scenes, which have the autoloads.
2. The two gate scripts refuse Windows, and refuse to run without `GODOT_BIN`.
3. The tool headers give the `box.py` command.

## Acceptance criteria

- [x] The six probes run to the end without a script error
- [x] Both gate scripts refuse on this desktop and start nothing

## Record (2026-12-26)

- The six ran again on the box, each to the end with exit 0 and no error line. `perf_probe` ran
  rendered, in 36 s.
- Not run: `flight_probe` and `bird_probe`, which need inputs. `colour_check` and `sign_gallery`
  need the display and were only started headless.
