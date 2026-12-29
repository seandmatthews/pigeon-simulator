# T-265 — Mobile dynamic 3D resolution governor (30 fps floor)

- **Status:** done · **Category:** platform · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-226 (`6e0ebbd` mobile tier)
- **Refs:** 2026-12-23 performance re-review.

## Why

`Main._apply_mobile_diet()` currently chooses one static `Viewport.scaling_3d_scale` (`0.55..0.75`) from DPR at boot. Lower-end phones at 2× DPR can still dip under 30 fps at `0.58×`, while newer high-end phones at 3× DPR stay capped at `0.55×` even with headroom to render sharper.

## What

Add a lightweight 1 Hz rolling-FPS governor in `scripts/main.gd` active only when `Game.is_mobile()` is true and the game is running live (paused/booting/fixed-fps harness runs skip it):
- Samples frame times over 1.0 s windows (ignoring frames > 0.25 s such as tab-switch stalls).
- When rolling FPS < `28.0`: steps `scaling_3d_scale` down by `0.05` (floor `0.45`). If already at floor `0.45` and still < `26.0` for two consecutive windows, disables `Sun.shadow_enabled` as a last-resort 30 fps safeguard.
- When rolling FPS > `42.0` (with 2-window hysteresis to prevent oscillation): re-enables shadows if previously shed, or steps `scaling_3d_scale` up by `0.05` up to the boot target (`mobile_max_render_scale`).
- Keeps 2D HUD and touch controls at native resolution throughout.

## Acceptance criteria

- [ ] Governor is inactive on desktop and during boot/pause/fixed-fps harness runs
- [ ] Exposed helper `step_mobile_fps_governor(avg_fps: float)` allows deterministic Gate 1b unit verification of down-step, shadow shed, hysteresis, and up-step
- [ ] Gate 1b `mobile_perf_tier` pins the governor behavior
- [ ] Full Gate 1 + Gate 1b + Gate 2 green on the basement box

## Record (2026-12-23)

- Landed 1 Hz rolling-FPS governor in `scripts/main.gd` (`step_mobile_fps_governor`) with 0.05 down-steps to floor `0.45`, last-resort shadow shedding after two consecutive `<26 fps` windows, and 2-window hysteresis recovery above `42 fps`.
- Pinned deterministically inside Gate 1b `mobile_perf_tier` (**204 PASS / 0 FAIL / 0 SCRIPT ERROR**).
