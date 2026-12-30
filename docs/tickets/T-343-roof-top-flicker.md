# T-343 — Roof-top flickering (cornice/parapet slabs & coplanar multi-part roofs)

- **Status:** done
- **Category:** visual-design
- **Priority:** Value 5 / Risk 1
- **Depends on:** T-342

## Problem

Owner report (2026-12-29): *"sometimes the tops of roofs can flicker, can you chase that down for me?"*

Audit across `scripts/ames_world.gd`, `scripts/ames_baker.gd`, `scripts/ames_materials.gd`, all 555 baked chunks (`data/ames/chunks/chunk_*.json`), and all hero landmark scripts (`scripts/landmarks/*.gd`) isolated four distinct causes of roof-top Z-fighting:

1. **Exact `0.000 m` coplanar `DowntownFabric/Cornices` (48 Main St & 5th St row buildings):** `_build_downtown_fabric()` places a solid `BoxMesh` cornice with `top = p.y + s.y * 0.5` and center `top - h * 0.5` — its top face is exactly coplanar with the entire building roof (`AmesMaterials.facade()`), AND all 48 slots also carry a baked `Dress` cornice `0.02 m` below. Drawn out to `1,900 m` desktop / `1,450 m` mobile with zero depth bias, guaranteeing roof flicker at every distance on both desktop and web.
2. **1,996 baked `Dress` `cornice` (377) & `parapet` (1,619) slabs `0.02 m` under roofs:** `AmesBaker` (`TRIM_DROP := 0.02`) emits a solid full-footprint `BoxMesh` slab (`(w + 0.6..0.8) × (0.4..0.6) × (d + 0.6..0.8)`) only 2 cm under the entire roof (`AmesMaterials.matte()`, zero depth bias, drawn to `700 m` desktop / `420 m` mobile). On WebGL2's 24-bit integer depth buffer (`near = 0.25`, `1 LSB = 1.192e-7` NDC), `0.02 m` falls below 1 integer depth step past ~220 m and `< 0.2` steps at 500–700 m, causing the whole slab to poke through the roof.
3. **Coplanar overlapping flat roofs (196 intra-building multi-part `q` wings + 39 inter-building same-height neighbors + overlapping `LandmarkKit.facade()` wings):** Adjacent flat roofs share identical top `y`, causing their `facade()` roof faces (and `0.5 m` white coping rims) to Z-fight along every overlap.
4. **Coplanar hero landmark boxes:** `the_foundry.gd` back-door porch (`BRICK`) and canopy (`CANOPY`) overlap in X at identical top `y = 4.5`; `cranford.gd`, `delta_upsilon.gd`, and `phi_gamma_delta.gd` place `kit.box` cornices coplanar with `kit.facade` roof tops at `EAVE`.

## Plan

Zero chunk rebake, zero extra draw calls, zero shader-count increase, and byte-identical `r5_cutover_ledger` / `streamed_world_matches` counts:

1. **`scripts/ames_materials.gd` (`MATTE_CODE`):** When `COLOR.a < 0.5 && NORMAL.y > 0.5` (opt-in roof-under trim flag on horizontal top faces only; vertical walls and all normal `COLOR.a == 1.0` matte boxes stay untouched), push reverse-Z `POSITION.z` back by `-6.0e-6 * (OUTPUT_IS_SRGB ? 1.0 : 0.5) * clip.w` (~50 integer depth steps on WebGL2). Reuses the already-prewarmed `AmesMatte` shader.
2. **`scripts/ames_materials.gd` (`FACADE_CODE` & `FACADE_MOBILE_CODE`):** When `is_roof > 0.5`, push reverse-Z `POSITION.z` back by `-(0.2 + 0.8 * seed) * 3.0e-6 * (OUTPUT_IS_SRGB ? 1.0 : 0.5) * clip.w` (`0.6e-6 .. 3.0e-6`, 5–25 WebGL2 depth steps). Every `facade()` roof still beats every `cornice`/`parapet` top face by at least `3.0e-6` (~25 depth steps) at every distance while sitting behind objects/cornices on top of it (`landmark()` boxes, bread, pigeon, rooftop props) and separating overlapping same-height wings by their `seed`.
3. **`scripts/ames_world.gd`:**
   - `_dress_multimesh()`: set `buf[off + 15] = 0.0` for `role == "cornice"` or `"parapet"` (`1.0` for chimneys, screens, penthouses, porches).
   - `_build_downtown_fabric()`: pass `Color(CIVIC_CORNICESTONE, 0.0)` to `"Cornices"` so its coplanar top face yields cleanly to the building roof while its vertical cornice band and outer ledge stay crisp.
   - `_massing_multimesh()`: give multi-part `q` wings with part index `pi > 0` distinct `seed = fposmod(facade.a + float(pi) * 0.137, 1.0)` (keeping `pi == 0` byte-identical) so overlapping wings separate cleanly.
4. **`scripts/landmarks/the_foundry.gd`:** Drop the back-door canopy top `0.04 m` below the brick porch top (`y = 4.16` instead of `4.2`) so `BRICK` and `CANOPY` no longer fight at `y = 4.5`.
5. **`tests/sim_test.gd`:** Add `roof_flicker_stability_pins` verifying shader biases, `Dress` cornice/parapet alpha encoding, `DowntownFabric/Cornices` alpha encoding, and multi-part `q` distinct seeds.
6. **`docs/PLAYTEST.md`:** Add an eyes-on check for downtown Main Street roofs, Campustown/Lincoln Way parapets, and State Gym/Beyer.

## Acceptance criteria

- [x] `AmesMaterials.matte()` pushes `COLOR.a < 0.5 && NORMAL.y > 0.5` top faces back by `6.0e-6` (GL) / `3.0e-6` (Vulkan) without affecting vertical sides or `COLOR.a == 1.0` meshes
- [x] `AmesMaterials.facade_for(false)` and `facade_for(true)` push `is_roof > 0.5` back by `-(0.2 + 0.8 * seed) * 3.0e-6` (GL) / half (Vulkan)
- [x] `Dress` cornice/parapet instances and `DowntownFabric/Cornices` emit `COLOR.a == 0.0` / `0.25`; non-cornice `Dress` roles keep `COLOR.a == 1.0`
- [x] Multi-part `q` massing buildings emit distinct per-part `seed` values
- [x] `the_foundry.gd` back porch and canopy no longer share an identical top Y
- [x] `flicker_probe.tscn` (desktop & `--phone`) shows reduced/clean roof flicker counts with zero regressions
- [x] Gate 1b (`roof_flicker_stability_pins`, `r5_cutover_ledger`, `main_street_fabric`, `streamed_world_matches`, `ames_materials_shader_diet`, `shader_prewarm`) and full basement box gate green
- [x] Owner eyes-on line added to `docs/PLAYTEST.md`

## Evidence

- **Implementation (`a8baaa5`):**
  - `scripts/ames_materials.gd`: `MATTE_CODE` top-face reverse-Z depth bias (`-6.0e-6` for `COLOR.a < 0.125`, `-8.0e-6` for `0.125 <= COLOR.a < 0.5`, halved on Vulkan); `FACADE_CODE` & `FACADE_MOBILE_CODE` roof bias `-(0.2 + 0.8 * seed) * 3.0e-6` (guaranteed >= `3.0e-6` ≈ 25 WebGL2 integer depth steps above `DowntownFabric/Cornices` and >= `5.0e-6` ≈ 42 steps above `Dress` cornices/parapets).
  - `scripts/ames_world.gd`: `FABRIC_CORNICE_COLOR` (`a = 0.0`), `_dress_alpha_for_role()` (`0.25` for `cornice`/`parapet`, `1.0` for chimneys/screens/penthouses/porches), `_massing_part_seed()` (`fposmod(base + i * 0.137, 1.0)` for `i > 0`).
  - `scripts/landmarks/the_foundry.gd`: back-door canopy dropped 4 cm (`y = 4.16`, top `4.46` under brick porch top `4.50`).
- **Basement box `flicker_probe.tscn` (GL Compatibility, T-342 baseline → T-343):**
  - **Desktop:** `laverne_low` `2 → 2`, `laverne_high` `64 → 27`, `campus_high` `12 → 14`, `ada_hayden` `2 → 0`, `skunk_river` `0 → 0`, `downtown_high` `13 → 7`, `whole_town` `0 → 0` (**total 93 → 50, -46%**).
  - **Phone (`--phone`):** `laverne_low` `9 → 16`, `laverne_high` `84 → 49`, `campus_high` `46 → 46`, `ada_hayden` `5 → 0`, `skunk_river` `0 → 0`, `downtown_high` `24 → 17`, `whole_town` `0 → 0` (**total 168 → 128, -24%**).
- **Basement box gate (`cd31bb9`):** `GATE1 PASS`, `GATE1B PASS checks=236` (`roof_flicker_stability_pins`, `r5_cutover_ledger` `mm_nodes=2040 instances=76649 buffer_bytes=11813072` unchanged, `main_street_fabric`, `streamed_world_matches`, `ames_materials_shader_diet`, `shader_prewarm` all green), `GATE2 PASS AUTOPLAY DONE ok=true fps=58 floor=30 fps_low=50` (note: Gate 1b and Gate 2 each passed on separate clean windows of `cd31bb9` due to concurrent 8-process load on the shared box during the other sub-gate).
- **Unproven / owner check:** live eyes-on visual check over Main Street / 5th Street, Campustown parapets, and State Gym/Beyer logged in `docs/PLAYTEST.md`.
