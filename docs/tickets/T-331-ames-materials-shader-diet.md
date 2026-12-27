# T-331 — `AmesMaterials` shader diet: facade distance early-out, ground culling & deduplicated shaders

- **Status:** proposed · **Category:** code-optimization · **Value (1-5):** 5 · **Risk (1-5):** 2
- **Depends on:** T-280, T-303
- **Refs:** `scripts/ames_materials.gd` (`FACADE_CODE`, `GROUND_CODE`, `FOLIAGE_CODE`, `water()`, `foliage()`), `scripts/ames_world.gd`.

## Why

After the T-302–T-312 visual overhaul, `AmesMaterials` custom spatial shaders render almost every pixel on screen, and four avoidable GPU costs sit inside them:

1. **`FACADE_CODE` ([ames_materials.gd:142-286](../../scripts/ames_materials.gd)) runs full fragment ALU on every pixel of all 10,785 buildings (`Massing`), at any distance and on mobile:** every fragment computes `fwidth(at)`, `sqrt()` (arched), 2× `hash21()`, ~15 `smoothstep()`s, 6 style branches, storefront awnings/stripes, house doors/lap siding, and `authored()` `pow(..., 2.4)`. Even when a building is 400–1,100 m away (`px.x > 0.5`, where windows have collapsed to their flat average color), the fragment shader still evaluates `sqrt`, `hash21`, storefronts, doors, bars, and siding. On mobile WebGL2 tile GPUs (Adreno/Mali/Apple GPU), fragment ALU + register pressure on the largest screen-area shader directly bounds FPS.
2. **`GROUND_CODE` ([ames_materials.gd:55](../../scripts/ames_materials.gd)) enables `render_mode cull_disabled` across all ground, highway, commercial lot, and water meshes** even though `AmesHighway`, `AmesPaving`, `AmesLandcover`, and chunk flat quads all wind their upward-facing triangles clockwise.
3. **`AmesMaterials.water()` ([ames_materials.gd:344](../../scripts/ames_materials.gd)) compiles a duplicate `Shader` program** identical to `GROUND_CODE` via `_shared("water", GROUND_CODE)` instead of sharing `GROUND_CODE`'s `Shader` object with a second `ShaderMaterial`.
4. **`AmesMaterials.foliage(false)` ([ames_materials.gd:358](../../scripts/ames_materials.gd)) leaves the `sin(TIME * ...)` wind math compiled into the mobile vertex shader** behind a runtime uniform check instead of compiling a sway-free variant on mobile.

## What

1. In `FACADE_CODE`:
   - Add an early-out (or coarse far branch) when `px.x > 0.6` (sub-pixel windows): skip `arched` `sqrt()`, `hash21()`, window bars, lap siding, storefronts/awnings, and front doors, blending straight to the pre-averaged facade color so far buildings keep the exact same visual tone at a fraction of the fragment instructions.
   - Add a lightweight mobile variant (or uniform-free mobile compile variant) for `Game.is_mobile()` that drops fine micro-detail (mullion bars, lap siding, roof seam grid) while keeping windows, trim, and roofs crisp.
2. Audit flat winding across `AmesHighway`, `AmesPaving`, `AmesLandcover`, and chunk `Ribbons`/`Water`/`Patches`; remove `cull_disabled` from `GROUND_CODE` once all flat quads are confirmed clockwise facing `+Y`.
3. Have `AmesMaterials.water()` reuse `GROUND_CODE`'s compiled `Shader` resource (distinct `ShaderMaterial`, same `Shader` RID) so WebGL2 compiles one fewer shader program.
4. Give `AmesMaterials.foliage(false)` a sway-free vertex shader (no `TIME` / `sin` codegen on mobile).

## Acceptance criteria

- [ ] `FACADE_CODE` skips per-pane/storefront/door/siding/arched ALU past sub-pixel distance (`px.x` threshold) with no visible pop or color shift (verified by before/after screenshots)
- [ ] `AmesMaterials.water()` shares `GROUND_CODE`'s `Shader` resource; `foliage(false)` emits no `sin(TIME ...)` in its vertex shader
- [ ] `GROUND_CODE` drops `cull_disabled` without any missing/flipped ground, road, lot, highway, or water triangles
- [ ] Gate 1 + Gate 1b + Gate 2 green on the basement box, with before/after rendered FPS or frame-time recorded here

## Verification

Run Gate 1 + Gate 1b + Gate 2 on the basement box; compare desktop and mobile-tier pilot screenshots over downtown, campus, and US 30; confirm visual parity and frame-time improvement.
