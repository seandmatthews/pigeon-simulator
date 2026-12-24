# T-299 — WebGL2 first-use shader prewarm (eliminate first-flap/splat/updraft hitches)

- **Status:** proposed · **Category:** platform · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-225, T-262
- **Refs:** `scripts/main.gd`, `scripts/ames_updrafts.gd` (`STREAM_SHADER`), `scenes/poop.tscn`, `scripts/one_shot_burst.gd`, `scripts/splash_ring.gd`.

## Why

In Godot's GL Compatibility renderer over WebGL2 (especially ANGLE on Windows and Metal-backed WebGL2 on iOS Safari), GLSL shader programs compile lazily the **first frame** a new shader or material feature permutation enters the camera frustum. Because several gameplay VFX are spawned dynamically mid-flight:

- `SplatBurst`, `FeatherPoof`, `DustPuff`, `SplashRing`
- `Poop` projectile + decal
- `AmesUpdrafts` (`STREAM_SHADER`)
- `SignText` lit/unlit shader variants

players hit noticeable 50–250 ms frame freezes the *first* time they flap, poop, splat, skim water, or enter an updraft.

## What

1. During the boot/loading phase (while the loading screen is still up, before revealing flight), mount a tiny temporary shader-prewarm node inside the camera frustum (e.g. a 1 cm quad/instance per unique runtime material & custom shader placed right in front of the camera at tiny scale for 1–2 rendered frames, then `queue_free()`d).
2. Cover the dynamic VFX & custom shader set (`STREAM_SHADER`, `Poop`, burst/puff/splash materials, lit/unlit sign material) so every WebGL2 program is compiled and linked before the player takes control.
3. Keep headless/sim runs unaffected (skip or complete cleanly in 1 frame with zero leaked nodes or group entries).

## Acceptance criteria

- [ ] A lightweight prewarm pass renders each dynamic VFX / custom shader material once during boot loading and frees itself cleanly before gameplay starts
- [ ] Zero leaked prewarm nodes in `juice_effects`, `poops`, or scene tree after boot completes
- [ ] Gate 1 + Gate 1b + Gate 2 green on the basement box
- [ ] Verified in browser WebGL2 (DevTools Performance timeline shows no first-flap / first-poop / first-splat shader compile spike)

## Verification

Run Gate 1 + Gate 1b + Gate 2 on the basement box, plus a cold-cache browser session on the testing deploy checking the first flap, poop, splat, and updraft frames.
