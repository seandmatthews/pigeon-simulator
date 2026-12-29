# T-323 — Tree and landmark colliders without a `CollisionShape3D` node each

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-217, T-294, T-312
- **Refs:** `scripts/ames_world.gd` (`_build_tree_colliders`, `_build_chunk_colliders`), `scripts/landmarks/landmark_kit.gd` (`commit`), `tests/sim_test.gd` (`_scenario_ames_tree_collision`, `_scenario_venue_signs_t1`).

## Why

After T-294 (parking lot cars) and T-312 (landcover canopy clumps) moved off per-shape `CollisionShape3D` nodes, **23,486 `CollisionShape3D` nodes** still remained in `AmesWorld` — **78% of all 30,065 scene tree nodes**:

- 17,948 under chunk `Trees` bodies (`_build_tree_colliders`)
- ~4,591 under chunk `Placeholders` bodies (`_build_chunk_colliders` and `LandmarkKit.commit()`)

Each `CollisionShape3D` node adds scene-tree enter/exit overhead during chunk mount (both desktop boot and web chunk streaming) and holds a full `Node3D` allocation in RAM.

## What

1. Converted `_build_tree_colliders()`, `_build_chunk_colliders()`, and `LandmarkKit.commit()` to attach shapes directly to their `StaticBody3D` via `body.create_shape_owner(body)` + `body.shape_owner_set_transform()` + `body.shape_owner_add_shape()` (the T-312 pattern — `CollisionObject3D` holds a `Ref<Shape3D>` for each owned shape so every shape stays alive for the exact lifetime of `body`).
2. Audited the entire repo (`scripts/`, `tests/`, `tools/`) for `CollisionShape3D`, `shape_idx`, `shape_index`, `local_shape`, `body_shape`, and `Trees` body child walks; zero runtime scripts depend on child `CollisionShape3D` nodes on `Trees` or `Placeholders`.
3. Updated the two `sim_test.gd` tree-body child loops to read the same counts/transforms via the physics server / shape-owner API (same pattern as T-294, zero pin or count changes):
   - `_scenario_ames_tree_collision()` (`tests/sim_test.gd:3112`): `PhysicsServer3D.body_get_shape_count(body.get_rid())`
   - `_scenario_venue_signs_t1()` tree-clearance control (`tests/sim_test.gd:15905`): `body.get_shape_owners()` + `body.shape_owner_get_shape()` + `body.global_transform * body.shape_owner_get_transform()`

## Acceptance criteria

- [x] Direct old-vs-new collider parity verified against `73e297e` golden snapshot across all 306 chunk `StaticBody3D`s (`Trees` + `Placeholders`): identical collision layer, collision mask, shape count, shape type, shape data hash, and shape transforms (`CMP colliders eq=true`).
- [x] `CollisionShape3D` nodes drop from **23,486 → 947 (-96.0%)** and total `AmesWorld` nodes drop from **30,065 → 7,262 (-75.8%)**.
- [x] Median of 3 headless runs on the basement box shows measurable speedup on `blocks` and streamed chunk mounts (recorded below).
- [x] Full sim suite (`tests/tools/sim_shards.py`) and rendered `tests/autoplay.tscn` green on the basement box.

## Record (2026-12-26)

**Before vs After (median of 3 headless runs on the basement box):**

| Metric | Before T-323 (post-T-322) | After (T-323) | Delta |
| --- | ---: | ---: | ---: |
| `AmesWorld` total nodes | 29,801 | 7,262 | **-22,539 (-75.6%)** |
| `AmesWorld` `CollisionShape3D` nodes | 23,486 | 947 | **-22,539 (-96.0%)** |
| `blocks` (555 chunks) | 1,598.16 ms | 1,429.60 ms | **-168.6 ms (-10.5%)** |
| 8-chunk streamed `mount_total` | 81.74 ms | 77.79 ms | **-3.95 ms (-4.8%)** |
| `chunk_4_3` (Jack Trice, 211 hulls) mount | 29.14 ms | 24.78 ms | **-4.36 ms (-15.0%)** |
| `chunk_8_-5` (tree-heavy) mount | 8.14 ms | 7.00 ms | **-1.14 ms (-14.0%)** |
| `chunk_3_1` mount | 5.41 ms | 4.52 ms | **-0.89 ms (-16.5%)** |
| Collider parity across all 306 chunk bodies | baseline | **306/306 exact match** | `eq=true` |
