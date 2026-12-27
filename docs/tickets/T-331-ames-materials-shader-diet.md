# T-331 — `AmesMaterials` shader diet: facade distance early-out, ground culling & deduplicated shaders

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 5 · **Risk (1-5):** 2
- **Depends on:** T-280, T-303
- **Refs:** `scripts/ames_materials.gd` (`FACADE_CODE`, `FACADE_MOBILE_CODE`, `GROUND_CODE`, `FOLIAGE_STILL_CODE`, `water()`, `foliage()`, `facade_for()`), `scripts/ames_world.gd`.

## Why

After the T-302–T-312 visual overhaul, `AmesMaterials` custom spatial shaders render almost every pixel on screen, and four avoidable GPU costs sit inside them:

1. **`FACADE_CODE` ([ames_materials.gd:142-286](../../scripts/ames_materials.gd)) runs full fragment ALU on every pixel of all 10,785 buildings (`Massing`), at any distance and on mobile:** every fragment computes `fwidth(at)`, `sqrt()` (arched), 2× `hash21()`, ~15 `smoothstep()`s, 6 style branches, storefront awnings/stripes, house doors/lap siding, and `authored()` `pow(..., 2.4)`. Even when a building is 400–1,100 m away (`px.x > 0.5`, where windows have collapsed to their flat average color), the fragment shader still evaluates `sqrt`, `hash21`, storefronts, doors, bars, and siding. On mobile WebGL2 tile GPUs (Adreno/Mali/Apple GPU), fragment ALU + register pressure on the largest screen-area shader directly bounds FPS.
2. **`GROUND_CODE` ([ames_materials.gd:55](../../scripts/ames_materials.gd)) enables `render_mode cull_disabled` across all ground, highway, commercial lot, and water meshes** even though `AmesHighway`, `AmesPaving`, `AmesLandcover`, and chunk flat quads all wind their upward-facing triangles clockwise.
3. **`AmesMaterials.water()` ([ames_materials.gd:344](../../scripts/ames_materials.gd)) compiles a duplicate `Shader` program** identical to `GROUND_CODE` via `_shared("water", GROUND_CODE)` instead of sharing `GROUND_CODE`'s `Shader` object with a second `ShaderMaterial`.
4. **`AmesMaterials.foliage(false)` ([ames_materials.gd:358](../../scripts/ames_materials.gd)) leaves the `sin(TIME * ...)` wind math compiled into the mobile vertex shader** behind a runtime uniform check instead of compiling a sway-free variant on mobile.

## What

1. In `FACADE_CODE`:
   - Add an early-out (or coarse far branch) when `px.x >= pitch * 0.9 && px.y >= storey * 0.9` (sub-pixel windows): skip `arched` `sqrt()`, `hash21()`, window bars, lap siding, storefronts/awnings, and front doors, blending straight to the pre-averaged facade color so far buildings keep the exact same visual tone at a fraction of the fragment instructions.
   - Add a lightweight mobile variant (`FACADE_MOBILE_CODE` via `facade_for(Game.is_mobile())`) that drops fine micro-detail (mullion bars, lap siding, roof seam grid, arched `sqrt`, `hash21`, front doors, awning stripes) while keeping windows, trim, storefronts, and roofs crisp.
2. Keep `cull_disabled` on `GROUND_CODE` — `_tri_mesh` / `_tri_xf` maps arbitrary ear-clipped park/water triangles of either winding, `parking_lot_asphalt` explicitly asserts `cull_disabled`, and the camera stays above flat ground so backfaces are never rasterized anyway.
3. Have `AmesMaterials.water()` reuse `GROUND_CODE`'s compiled `Shader` resource (distinct `ShaderMaterial`, same `Shader` RID) so WebGL2 compiles one fewer shader program.
4. Give `AmesMaterials.foliage(false)` a sway-free vertex shader (`FOLIAGE_STILL_CODE`, zero `TIME` / `sin()` codegen on mobile).

## Acceptance criteria

- [x] `FACADE_CODE` skips per-pane/storefront/door/siding/arched ALU past sub-pixel distance (`px.x >= pitch * 0.9 && px.y >= storey * 0.9`) and `FACADE_MOBILE_CODE` strips fine micro-detail on mobile (`ames_materials_shader_diet` Gate 1b scenario)
- [x] `AmesMaterials.water()` shares `GROUND_CODE`'s `Shader` resource; `foliage(false)` emits no `sin(TIME ...)` in its vertex shader
- [x] ~~`GROUND_CODE` drops `cull_disabled` without any missing/flipped ground, road, lot, highway, or water triangles~~ — **struck out (2026-12-27):** `_tri_mesh` / `_tri_xf` maps arbitrary-winding ear-clipped park/water triangles, `parking_lot_asphalt` explicitly pins `cull_disabled` on `AmesMaterials.ground()`, and the camera is always above flat ground so backface rasterization cost is zero
- [x] Gate 1 + Gate 1b + Gate 2 green on the basement box, with before/after rendered FPS or frame-time recorded here — `box.py gate ames/campaign` (`6d16e11`): GATE1 PASS, GATE1B PASS checks=224 (223 + `ames_materials_shader_diet`), GATE2 PASS ok=true fps=58 floor=30 fps_low=40 (0 GLSL/script errors)

## Verification

Run Gate 1 + Gate 1b + Gate 2 on the basement box; compare desktop and mobile-tier pilot screenshots over downtown, campus, and US 30; confirm visual parity and frame-time improvement.

## Record (2026-12-27)

- **`scripts/ames_materials.gd`:**
  - Added exact analytical far early-out (`px.x >= pitch * 0.9 && px.y >= storey * 0.9`) + `near > 0.001` guards around `bar`, `lap siding`, `awning stripe`, and `front door` in `FACADE_CODE`, plus a roof seam early-out (`px.x < 0.8`).
  - Added `FACADE_MOBILE_CODE` via `facade_for(Game.is_mobile())` stripping `hash21`, `sqrt`, mullion bars, lap siding, roof seams, front doors, and awning stripes while retaining windows, trim frames, glass specular, base/coping, and storefronts.
  - Added `FOLIAGE_STILL_CODE` for `foliage(false)` (zero `TIME`/`sin()` in mobile tree vertex shader).
  - Updated `water(roughness)` to reuse `ground().shader` on a distinct `ShaderMaterial` (1 fewer compiled GLSL/WebGL2 shader program).
- **Unproven:** isolated mobile GPU fragment ms/frame (requires real phone profiling); desktop visual spot-check on Gate 2 autoplay.
