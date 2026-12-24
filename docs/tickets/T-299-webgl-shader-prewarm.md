# T-299 — WebGL2 first-use shader prewarm (eliminate first-flap/splat/updraft hitches)

- **Status:** done (Gate 3 browser check pending) · **Category:** platform · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-225, T-262
- **Refs:** `scripts/shader_prewarm.gd`, `scripts/main.gd` (`_start_shader_prewarm`, `_stop_shader_prewarm`), `scripts/ames_updrafts.gd` (`stream_shader`), `scripts/splash_ring.gd` (`make_material`), `scripts/sign_text.gd`, `scenes/poop.tscn`, `scenes/splat_burst.tscn`, `scenes/feather_poof.tscn`, `scenes/dust_puff.tscn`.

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

- [x] A lightweight prewarm pass renders each dynamic VFX / custom shader material once during boot loading and frees itself cleanly before gameplay starts — `ShaderPrewarm` mounts 10 probes (`SplatBurst`, `FeatherPoof`, `DustPuff`, `PoopBall`, `PoopSplat`, `SplashRing`, `UpdraftStream`, `SignLit`, `SignUnlit`, `SignLabel`) at 1 cm scale inside the active `Camera3D` frustum across the stepped boot's spawner paint frames, then removes and frees itself synchronously before `boot_finished` / `_signal_web_ready()`
- [x] Zero leaked prewarm nodes in `juice_effects`, `poops`, or scene tree after boot completes — verified by Gate 1b `shader_prewarm` (`probes=10 stepped_done=true leaked_juice=0 leaked_poops=0`)
- [x] Gate 1 + Gate 1b + Gate 2 green on the basement box — `box.py gate ames/campaign` (`b545cb0`): GATE1 PASS, GATE1B PASS checks=212 (211 + `shader_prewarm`), GATE2 PASS ok=true fps=58 floor=30
- [ ] Verified in browser WebGL2 (DevTools Performance timeline shows no first-flap / first-poop / first-splat shader compile spike) — pending Gate 3 browser playtest after web deploy (logged in `docs/PLAYTEST.md`)

## Verification

Run Gate 1 + Gate 1b + Gate 2 on the basement box, plus a cold-cache browser session on the testing deploy checking the first flap, poop, splat, and updraft frames.

## Record (2026-12-24)

- **`scripts/shader_prewarm.gd`:** mounts 10 tiny 1 cm proxy visual nodes at `Vector3(0, 0, -2)` under the player's `Camera3D`:
  - Three 1-particle `GPUParticles3D` probes (`SplatBurst`, `FeatherPoof`, `DustPuff`) reading `process_material` and `draw_pass_1` off throwaway unmounted scene instances (never added to the tree, so `OneShotBurst._ready()` never runs and `juice_effects` is untouched).
  - Two `MeshInstance3D` probes (`PoopBall`, `PoopSplat`) reading `BallMesh` and `SplatMesh` off an unmounted `poop.tscn` (never added to `poops`).
  - One `SplashRing` quad probe using `SplashRing.make_material()` (shared factory with `SplashRing._ready()`).
  - One 1-instance `MultiMeshInstance3D` (`UpdraftStream`, `use_custom_data = true`, `extra_cull_margin = 10.0`) bound to the shared `AmesUpdrafts.stream_shader()` resource so WebGL2 compiles the exact `Shader` RID used by all 24 thermal columns.
  - Lit and unlit `SignText._shared_material(...)` quads plus an unshaded Oswald `Label3D`.
- **`scripts/main.gd`:** `_boot_stepped()` calls `_start_shader_prewarm()` right after `_place_pigeon_on_corridor()` so all 10 probes render across the 5+ spawner `_boot_paint()` frames while the web loader covers the viewport (adding zero extra boot frames), then calls `_stop_shader_prewarm()` synchronously before `_finish_boot()` and `_signal_web_ready()` (and in `_exit_tree()` as a teardown backstop).
- **Gate 1b (`shader_prewarm`):** confirms all 10 probes exist with zero `CollisionObject3D` nodes, `UpdraftStream` shares `AmesUpdrafts.stream_shader()`, and a full stepped `Main` boot finishes with `shader_prewarm_done=true`, `shader_prewarm_probes=10`, zero leaked `ShaderPrewarm` nodes, `leaked_juice=0`, `leaked_poops=0`.
- **Unproven:** browser WebGL2 DevTools Performance trace (requires deploying to `/pigeon-simulator/testing/` and checking in a cold-cache browser).
