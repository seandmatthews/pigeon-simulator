# T-342 — Terrain flickering on Web (WebGL2 depth precision, giant ground plate & coplanar flats)

- **Status:** doing · **Category:** visual-design · **Value (1-5):** 5 · **Risk (1-5):** 2
- **Depends on:** T-280, T-330
- **Refs:** Owner web playtest report (2026-12-28): "it seems like there's still a decent amount of flickering of the terrain."

## Why

Desktop Forward+ uses a 32-bit floating-point Reverse-Z depth buffer (`D32_SFLOAT`), while WebGL2 (GL Compatibility) uses a 24-bit fixed-point integer depth buffer (`DEPTH24_STENCIL8`, uniform `~1.19e-7` NDC per LSB — Reverse-Z gives no extra far precision on integer depth). Four compounding issues break through that depth precision on Web:

1. **`Camera3D.near = 0.05 m`** (`scenes/player.tscn` default) wastes **5× depth precision** across the entire world even though the camera sits on a `1.28 m` spring arm and never approaches within 5 cm of geometry, and caps how strong `GROUND_BIAS` can be without clipping far ground.
2. **Unsubdivided ~12 km × 12 km ground plate** (`scripts/ames_world.gd:_build_ground_plate()`): `BoxMesh` with `subdivide_width = 0, subdivide_depth = 0` draws 2 gigantic triangles whose `float32` clip-space depth interpolation drifts by several LSBs against nearby chunk flats sitting only 4 mm above (`GROUND_Y = 0.004`, only ~8 integer depth steps under `BIAS_PER_METRE = 2.5e-4`).
3. **Coplanar flat layers** sit at the exact same `world_y`, where `GROUND_BIAS` applies the exact same offset to both and cannot separate them at any distance:
   - All `AmesLandcover` kinds (`farmland`, `prairie`, `scrub`, `wood`, `wetland`, `infield`, `infield_grass`) share `GROUND_Y = 0.045` (`scripts/ames_landcover.gd`), so overlapping polygons (including `infield_grass` inside `infield`) Z-fight at every range.
   - Central Campus `SLAB_TRI_Y = 0.07` matches trail box tops (`0.07`), and `PLAZA_TRI_Y = 0.08` matches street `RIBBON_Y = 0.08`.
4. **Tight `GROUND_BIAS` headroom**: with `Camera3D.near = 0.25`, `BIAS_PER_METRE` can safely rise from `2.5e-4` to `6.0e-4` (2.4× stronger layer separation, ~20 LSBs for 4 mm and ~50 LSBs per cm on 24-bit integer depth) while keeping `ground_cut` well past both haze walls (`1,497 m > 1,100 m` mobile, `2,204 m > 1,500 m` desktop).

## What

1. Set `Camera3D.near = 0.25` in `scenes/player.tscn`.
2. Subdivide the drawn ground plate `BoxMesh` in `scripts/ames_world.gd:_build_ground_plate()` (`subdivide_width = 48`, `subdivide_depth = 48` — still 1 draw call, ~250 m sub-quads matching chunk scale).
3. Raise `BIAS_PER_METRE` in `scripts/ames_materials.gd` from `2.5e-4` to `6.0e-4` (keeping `world_edge_fog_pins` green on both desktop and phone tiers).
4. Give each `AmesLandcover` kind its own 1 mm sub-step within `[0.043, 0.049]` (`farmland` 0.043 < `prairie` 0.044 < `scrub` 0.045 < `wood` 0.046 < `wetland` 0.047 < `infield` 0.048 < `infield_grass` 0.049 — strictly between `LAWN_Y = 0.04` and `QUARRY_SHORE_Y` top `0.05` / `CREEK_Y = 0.05`), and nudge Central Campus `SLAB_TRI_Y` (`0.07 → 0.072`) and `PLAZA_TRI_Y` (`0.08 → 0.076`) clear of `0.07` trail tops and `0.08` road ribbons.
5. Add a Gate 1b pin covering `Camera3D.near >= 0.25`, subdivided ground plate, and strictly distinct `AmesLandcover` kind heights; measure `tests/tools/flicker_probe.tscn` before and after on the basement box (Compatibility renderer, desktop + `--phone`).

## Acceptance criteria

- [ ] `Camera3D.near = 0.25`, ground plate subdivided (`48×48`), `BIAS_PER_METRE = 6.0e-4`, `AmesLandcover` kinds staggered, and Central Campus slab/plaza clear of trail/road Y ties.
- [ ] `world_edge_fog_pins` passes on both desktop and phone tiers (`ground_cut` past haze).
- [ ] `tests/tools/flicker_probe.tscn` measured before and after on the basement box (Compatibility renderer).
- [ ] Full basement box gate (`Gate 1`, `Gate 1b`, `Gate 2`) passes.
- [ ] Owner playtest line added to `docs/PLAYTEST.md` for eyes-on WebGL2 terrain stability.

## Verification

- `tests/tools/flicker_probe.tscn` (desktop & `--phone`) on the basement box.
- `tests/sim_test.gd` (`world_edge_fog_pins`, `central_campus_layout`, `terrain_depth_stability_pins`) and full box gate.
