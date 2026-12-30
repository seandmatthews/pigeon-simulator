# T-345 — Visual cue when updraft columns are about to despawn

- **Status:** done
- **Category:** visual-design
- **Priority:** Value 4 / Risk 1
- **Depends on:** T-262, T-340

## Problem

Owner request (2026-12-29): *"Also also, it would be nice if the updraft columns had a visual cue when they were about to despawn"*

Currently an updraft column runs at full `life_strength = 1.0` for its entire 60–90 s lifetime with zero visual warning, then fades out abruptly over `FADE_SECONDS = 3.0 s`. A player gliding toward a distant column has no way to tell it is about to vanish.

## Plan

1. **`scripts/ames_updrafts.gd`:**
   - Add `const WARN_SECONDS := 10.0` (final 10 seconds of natural life before handover).
   - Track `warn: float` and `written_warn: float` on `AmesUpdrafts.Column`.
   - Compute `col.warn = clampf((col.age - (col.lifetime - WARN_SECONDS)) / WARN_SECONDS, 0.0, 1.0)` for living columns (`0.0` when more than `WARN_SECONDS` remain, ramping `0 → 1` over the final 10 s, clamping at `1.0` if held alive by a rider) and `dying.warn = 1.0` for fading handover twins (`out`).
   - Add `uniform float despawn_warn = 0.0;` to `STREAM_SHADER`, written in `_write_stream()` only when changed (`absf(warn - written_warn) > 0.01`).
   - In `STREAM_SHADER` (`vertex()` + `fragment()`): when `despawn_warn > 0.0` (respecting T-340's pure-white resting look when `despawn_warn == 0.0` and avoiding `TIME * varying_freq` phase jumps):
     - Blend a steady `~1.6 Hz` pulse (`10.0 rad/s`) with a per-streamer double-rate sputter harmonic (`20.0 rad/s`) so ribbons visibly flutter and break up as despawn approaches.
     - Thin streamer width down toward `60%` and dissolve the inner shaft faster (`25%`) so the column visibly loses cohesion.
     - Shift tint subtly toward cool muted mist (`vec3(0.62, 0.68, 0.76)`) rather than bright white so a dying thermal reads at a glance from afar.
   - Leave lift physics (`lift_at`), strength conservation (`strength_sum() == 12.0`), and handover timing 100% unchanged.
2. **`scripts/shader_prewarm.gd`:** Initialize `despawn_warn = 0.0` on the `UpdraftStream` prewarm probe.
3. **`tests/sim_test.gd`:** Add `updraft_despawn_cue` scenario (and verify `updraft_lifecycle` & `updraft_perf_budget` stay green) checking `despawn_warn == 0.0` early in life, monotonic ramp `0 → 1` over the final `WARN_SECONDS`, `1.0` on dying twins, reset to `0.0` on newborns, and unchanged `strength_sum() == 12.0`.
4. **`docs/PLAYTEST.md`:** Add one owner look line to judge the despawn flutter/thinning readability in flight.

## Acceptance criteria

- [x] `AmesUpdrafts.WARN_SECONDS` (10 s) drives a smooth `0.0 → 1.0` `despawn_warn` uniform on each column's `ShaderMaterial` over its final 10 seconds before natural handover and `1.0` while fading out
- [x] Columns with `> WARN_SECONDS` remaining have `despawn_warn == 0.0` and keep the exact T-340 white appearance
- [x] `STREAM_SHADER` uses fixed-frequency harmonics (no `TIME * varying_freq` strobe artifact) to sputter, thin, and dim dying columns
- [x] Strength conservation (`strength_sum() == 12.0`), lift physics, and `updraft_lifecycle` / `updraft_perf_budget` invariants remain untouched
- [x] New Gate 1b scenario `updraft_despawn_cue` and full basement box gate green
- [x] Owner eyes-on line added to `docs/PLAYTEST.md`

## Evidence

- **Implementation (`cd31bb9`):** `scripts/ames_updrafts.gd` (`WARN_SECONDS = 10.0`, `_column_warn()`, `despawn_warn` uniform on `STREAM_SHADER` with fixed-frequency `10 rad/s` + `20 rad/s` harmonics, 40% ribbon narrowing, 70% shaft dissolve, cool-mist tint mix), `scripts/shader_prewarm.gd` (`despawn_warn = 0.0` on `UpdraftStream`).
- **Basement box gate (`cd31bb9`):** `GATE1 PASS`, `GATE1B PASS checks=236` (`updraft_despawn_cue` `fresh=0.00 mid=0.50`, `updraft_lifecycle`, `updraft_crossing`, `updraft_perf_budget`, `shader_prewarm` all pass), `GATE2 PASS AUTOPLAY DONE ok=true fps=58 floor=30 fps_low=50`.
- **Unproven / owner check:** live eyes-on readability of the 10 s despawn flutter/thinning cue logged in `docs/PLAYTEST.md`.
