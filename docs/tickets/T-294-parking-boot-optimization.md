# T-294 — Parking boot & collider optimization (`_build_parking`: 1,397 ms → <200 ms)

- **Status:** proposed · **Category:** code-optimization · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-225, T-182, T-243
- **Refs:** `scripts/ames_parking.gd` (`_mark_curb_runs`, `_street_candidates`, `_guarded_stall`, `_run_aabb`), `scripts/ames_world.gd` (`_build_parking`, `_build_lot_car_colliders`), `T-282`, `T-287`.

## Why

Gate 1 profiling on the Intel HD 530 basement box measured `city_visuals_4` (`_build_parking`) at **1,397 ms** (~3–5 s single-frame freeze on mobile WASM). Three hotspots stack inside it:

1. `_mark_curb_runs()` and `_street_candidates()` recompute `_run_aabb(graph, r)` from scratch inside nested `bays × runs` and `lots × runs` loops instead of precomputing an AABB array once per traffic graph.
2. `_guarded_stall()` tests every stall candidate against every rail segment (`_near_rail`), Lake LaVerne's full polygon (`_in_polygon`) without an AABB prefilter, and allocates a `Dictionary` (`{"kept": ..., "xf": ...}`) per surviving stall.
3. `_build_lot_car_colliders()` constructs **two `CollisionShape3D` scene-tree nodes per parked car** (thousands of `Node3D` objects across every lot in Ames) upfront during boot, even for lots kilometres away from spawn.

## What

1. Precompute and cache per-run `Rect2` AABBs (and per-rail-segment / Lake LaVerne AABBs) once in `AmesParking._init()` so `_mark_curb_runs()`, `_street_candidates()`, and `_guarded_stall()` never recompute them.
2. Remove the per-stall `Dictionary` allocation in `_guarded_stall()` (return a flag/append directly to `dress.stalls` / `dress.gaps`).
3. Reduce scene-tree overhead in `_build_lot_car_colliders()`: attach the shared `body_box` and `cabin_box` shapes via `PhysicsServer3D.body_add_shape()` (or `body.shape_owner_add_shape()` on one `StaticBody3D` per lot / spatial cell) instead of creating two `CollisionShape3D` Nodes per car — keeping the exact same flora-layer two-box collision geometry from T-243 while eliminating thousands of scene nodes.

## Acceptance criteria

- [ ] `AmesParking` caches run AABBs and AABB-prefilters lake/rail checks with no per-stall `Dictionary` allocation
- [ ] `_build_lot_car_colliders()` preserves exact T-243 body + cabin `FLORA_LAYER` collision coverage without instantiating two `CollisionShape3D` nodes per car
- [ ] `city_visuals_4` (`_build_parking`) drops from **1,397 ms** to **< 250 ms** on the basement box (before/after recorded here)
- [ ] All parking and lot-car collision Gate 1b scenarios (`ames_parking_census`, T-243 lot-car solid checks, T-241 bus depot) pass unchanged
- [ ] Gate 1 + Gate 1b + Gate 2 green on the basement box

## Verification

Run Gate 1 boot-slice timing, full Gate 1b (`tests/sim_test.tscn`), and Gate 2 (`tests/autoplay.tscn`) via `python tests/tools/box.py godot`.
