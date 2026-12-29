# T-322 — Fewer draws (`AmesLandcover` ground buckets + mobile canopy domes + `LunchBenches` bucketing)

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-222, T-312
- **Refs:** `scripts/ames_landcover.gd` (`GROUND_BUCKET_TILES`, `_build_ground`, `_build_clumps`, `_by_tile`), `scripts/ames_world.gd` (`_build_lunch_benches`).

## Why

1. `AmesLandcover._build_ground()` emitted 312 individual 256 m `MeshInstance3D` tiles averaging only 77 triangles/draw, costing ~110+ draws at desktop `spawn_ground` and 13 draws on mobile `campustown_strip`.
2. On mobile (`Game.is_mobile()`), `AmesLandcover._build_clumps()` emitted 226 `Tile_*_Canopy` far dome `MultiMeshInstance3D`s whose `[390 m, 450 m]` range was completely overlapped by the near clumps' `[0, 450 m]` band — duplicating the 7,646-instance buffer in VRAM and adding 226 nodes for zero visible change.
3. `AmesLandcover._by_tile()` rebuilt the 7,646-clump tile dictionary twice (`_build_clumps()` and `_build_all_colliders()`).
4. `AmesWorld._build_lunch_benches()` placed all 15 sitters (51,990 triangles across ~600 m from Campus to Downtown) in one unbucketed `MultiMeshInstance3D` per part, so mobile's 220 m range drew all 15 sitters whenever near any single bench.

## What

1. Merged `AmesLandcover` ground tiles into `4×4` (1,024 m) super-tile buckets (`GROUND_BUCKET_TILES := 4`, 312 → 40 `MeshInstance3D`s), preserving exact world-space vertices, normals, colors, and indices with **no `visibility_range_end`** (horizon look unchanged).
2. Skipped building `Tile_*_Canopy` far domes when `Game.is_mobile()` is true (desktop still builds all 226 domes so `_scenario_woods_where_mapped` passes unchanged).
3. Cached `_by_tile()` in `_tile_clumps` (leaving `"clump/%d"` hashing untouched).
4. Bucketed `LunchBenches` sitters by 256 m spatial cell with exact integer XZ local origins (`y = 0`), naming the first bucket `SitBody`/`SitLegs`/`SitHead`/`SitHairCap` and keeping `LunchBenches/BenchSeats` (all 10 seats) and `_lunch_queues` intact so `_scenario_lunch_benches_placed` passes unchanged.

## Acceptance criteria

- [x] Direct old-vs-new equivalence verified: `landcover_ground_tri_count eq=true`, `landcover_ground_tris_sha eq=true` (identical world-space ground triangles), `LunchBenches/SitBody` present, `LunchBenches/BenchSeats` holds all 10 seats, and rendered GL Compatibility readback confirms all 60 bucketed sitter transforms and shirt colors match `lunch_visual_queue` (`lb_sitters=60 lb_eq=true`).
- [x] Measurable draw and triangle reductions at `spawn_ground` (desktop) and `campustown_strip` (mobile) recorded below.
- [x] Full sim suite (`tests/tools/sim_shards.py`) and rendered `tests/autoplay.tscn` green on the basement box with zero test changes.

## Record (2026-12-26)

**Before vs After (rendered GL Compatibility on basement box Intel HD 530 + median of 3 headless runs for `_build_landcover`):**

| Metric | Before (`73e297e`) | After (T-322) | Delta |
| --- | ---: | ---: | ---: |
| Desktop `spawn_ground` draws / prims | 473 / 449,074 | 395 / 417,046 | **-78 draws (-16.5%) / -32,028 prims (-7.1%)** |
| Desktop `campustown_strip` draws / prims | 529 / 469,183 | 486 / 456,933 | **-43 draws (-8.1%) / -12,250 prims (-2.6%)** |
| Mobile `spawn_ground` draws / prims | 140 / 168,629 | 119 / 134,017 | **-21 draws (-15.0%) / -34,612 prims (-20.5%)** |
| Mobile `campustown_strip` draws / prims | 191 / 199,133 | 185 / 186,726 | **-6 draws (-3.1%) / -12,407 prims (-6.2%)** |
| `Landcover/Ground` mesh nodes | 312 | 40 | **-272 nodes (-87.2%)** |
| Mobile `Landcover` `Canopy` dome nodes | 226 | 0 | **-226 MultiMeshes (-0.5 MB VRAM)** |
| `s8` (`_build_landcover`, median of 3) | 78.75 ms | 68.61 ms | **-10.1 ms (-12.9%)** |
