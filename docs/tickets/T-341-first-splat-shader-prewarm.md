# T-341 — First car splat causes a massive frame drop on Web (missing shader prewarm)

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 5 · **Risk (1-5):** 1
- **Depends on:** T-299, T-335
- **Refs:** Owner web playtest report (2026-12-28): "the first time you splat a car, there's a massive frame drop."

## Why

On WebGL2 (GL Compatibility), three graphics pipelines fire for the very first time on the player's first scored car splat and were not covered by `ShaderPrewarm`:

1. **`HitMarker` (`scenes/hit_marker.tscn`)** — a `GPUParticles3D` with a unique ring `ParticleProcessMaterial` (`emission_shape = 6`, `color_ramp`, `radial_velocity`) and billboard alpha draw material (`billboard_mode = 3`) is omitted from `ShaderPrewarm`, causing a synchronous WebGL2 transform-feedback + draw shader compile on the first scored hit.
2. **`ScorePopup` (`scenes/score_popup.tscn`)** — a billboarded, shaded `Label3D` (`font_size = 96`, `outline_size = 28`, default font) is omitted from `ShaderPrewarm` (`SignLabel` uses unshaded non-billboarded Oswald at `32 px`, `outline_size = 0`), forcing both synchronous 96 px + 28 px outline glyph rasterization/atlas upload and a new `Label3D` shader compile on the first scored hit.
3. **`Car.honk()` toggles `StandardMaterial3D.emission_enabled` live** (`false` → `true` in `scripts/car.gd`), switching the shadow-casting car body material into a brand-new `USE_EMISSION` WebGL2 shader permutation mid-flight.

## What

1. Keep `Car`'s per-instance body `StandardMaterial3D` with `emission_enabled = true`, `emission = HONK_TINT`, and `emission_energy_multiplier = 0.0` at rest (`_ready()`), and in `honk()` tween `emission_energy_multiplier` `1.6 → 0.0` without toggling `emission_enabled` off/on (zero live shader permutation switch).
2. Add three probes to `ShaderPrewarm` (`scripts/shader_prewarm.gd`):
   - `HitMarker` — 1-particle emitting `GPUParticles3D` using `scenes/hit_marker.tscn`'s `process_material` and `draw_pass_1`.
   - `ScorePopup` — plain `Label3D` matching `scenes/score_popup.tscn`'s `billboard`, `shaded`, `font_size`, `outline_size`, and `pixel_size`, populated with the popup digit/symbol/word alphabet so both the shader and 96 px outlined glyph atlas warm during boot.
   - `CarHonk` — tiny `MeshInstance3D` carrying `car_paint.res` with `emission_enabled = true` and `cast_shadow = ON` so the lit+emission car body permutation compiles during boot.
3. Update `shader_prewarm` and `parked_cars_sleep` in `tests/sim_test.gd` to pin all three new probes and the always-armed `emission_enabled` / `0.0` rest energy contract.

## Acceptance criteria

- [x] `Car._ready()` leaves `emission_enabled = true` at `emission_energy_multiplier = 0.0`, and `Car.honk()` flashes via `emission_energy_multiplier` without flipping `emission_enabled`.
- [x] `ShaderPrewarm` mounts `HitMarker`, `ScorePopup`, and `CarHonk` proxies with zero physics bodies or leaked group entries after stepped boot.
- [x] Full basement box gate (`Gate 1`, `Gate 1b`, `Gate 2`) passes.
- [x] Owner playtest line added to `docs/PLAYTEST.md` for eyes-on web verification of the first car splat.

## Verification

- `tests/sim_test.gd` (`shader_prewarm`, `parked_cars_sleep`) and full box gate (`python tests/tools/box.py gate <ref>`).

## Evidence (2026-12-29, `16e44bd` / gated on `0b9cce2`)

- **Car body emission pre-armed (`scripts/car.gd`):** `_ready()` enables `emission_enabled = true` with `emission = HONK_TINT` and `emission_energy_multiplier = 0.0`; `honk()` tweens `emission_energy_multiplier` `1.6 → 0.0` without toggling `emission_enabled` off/on (zero live shader permutation switch).
- **Boot prewarm probes (`scripts/shader_prewarm.gd`):** added `HitMarker` (1-particle emitting `GPUParticles3D` from `scenes/hit_marker.tscn`), `ScorePopup` (outlined billboard `Label3D` at `96 px` / `28 px` outline with the popup alphabet `+0123456789 ×!STYLEVISITORCIVILIANSUPERFAN`), and `CarHonk` (`car_paint.res` with `emission_enabled = true`, `cast_shadow = ON`). Total probes: `18 → 21`, `leaked_juice=0`, `leaked_poops=0`.
- **Tests (`tests/sim_test.gd`):** updated `shader_prewarm` and `parked_cars_sleep` to pin all three new probes and the pre-armed 0.0 rest emission contract.
- **Full box gate (`0b9cce2`):** `GATE1 PASS · GATE1B PASS checks=233 · GATE2 PASS AUTOPLAY DONE ok=true fps=58 floor=30 fps_low=45`.
- **Unproven / owner check:** live cold-cache browser first-splat feel is logged in `docs/PLAYTEST.md`.
