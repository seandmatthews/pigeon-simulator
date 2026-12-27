# T-314 — After a long flight, landing can snap the bird round to face north

- **Status:** done · **Category:** flight-control · **Value (1-5):** 3 · **Risk (1-5):** 1
- **Depends on:** —
- **Refs:** `scripts/player.gd` `_level_attitude` · T-106 (the levelling step) · T-313 (found it)

## Why

Every turn in flight multiplies the bird's basis by a rotation, and nothing in the air removes
the rounding error that leaves. Once it is large enough, Godot's `Basis.slerp` refuses the basis,
logs an error and starts from identity. The first levelling step on the ground then throws the
bird towards north. The error line had been in the Gate 1b log, where nobody looked.

## What

Orthonormalize the basis before the levelling slerp as well as after it.

## Acceptance criteria

- [x] A landed bird whose basis has drifted keeps its heading through a levelling step
      (`landing_heading_survives_drift`)
- [x] The engine error is gone from the Gate 1b log

## Record (2026-12-26)

- With a basis stretched by 0.04 % at heading 120°, one step turned the bird 108° on the old code.
  With the fix the check's 0.5° bar holds.
- How long a flight must be before this shows in play was not measured.
