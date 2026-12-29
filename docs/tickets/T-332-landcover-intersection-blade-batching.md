# T-332 — Draw-call & scene-node consolidation in `Landcover`, `Intersections`, and `StreetBlades`

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-266, T-322
- **Refs:** `scripts/ames_landcover.gd` (`CLUMP_BUCKET_TILES`, `_build_clumps`), `scripts/ames_world.gd` (`INTERSECTION_CELL`, `_spawn_corner_visuals`, `_spawn_bucketed_merged_families`), `scripts/sign_text.gd` (`skip_body_mesh`), `scripts/ames_street_blades.gd` (`_spawn_hardware_buckets`).

## Why

A live scene-tree census on `550473a` shows `City` holds **4,279 `GeometryInstance3D` nodes** (`7,262` total nodes), and three non-chunk branches account for **1,695** of those drawables (**40%** of the entire town):

- **`Landcover`:** `671` `MultiMeshInstance3D` nodes for only `15,292` clumps — an average of **~23 instances per MultiMesh** (`445` casting shadows on desktop) — because `_build_clumps()` still buckets per single 256 m tile and per variant (+ 1 `Canopy` dome MultiMesh per tile), even after T-322 bucketed `Landcover/Ground` into 4×4 super-tiles.
- **`StreetBlades`:** `597` separate `GeometryInstance3D` nodes (`328` `Label3D` + **`269` individual unbatched `BoxMesh` plates and posts** — zero MultiMesh batching).
- **`Intersections`:** `387` `MultiMeshInstance3D` nodes (`23,890` instances) because ~13 static vertex-colored box families (poles, mast arms, signal housings, crosswalk stripes, stop bars, sign backs/borders/posts) are each spawned as a separate `MultiMeshInstance3D` per spatial cell.

On GL Compatibility / WebGL2, draw-call submission and per-node culling overhead scale directly with `GeometryInstance3D` count.

## What

1. **`AmesLandcover._build_clumps()`:** bucket clumps and far canopy domes into 3×3 (`CLUMP_BUCKET_TILES := 3`, 768 m) cells instead of 256 m tiles while keeping per-256 m-tile wood-pair hashes, clump variants, and colliders byte-identical.
2. **`AmesWorld._spawn_corner_visuals()`:** merge static flat paint (`CrosswalkPaint` + `StopLines` → `CornerPaint`) and all 6 static vertex-colored box families (`SignPosts` + `StopFaces` + `StopBorders` + `Plaques` + `Masts` + `Heads` → `CornerFurniture`) into one bulk-buffer `MultiMeshInstance3D` per spatial cell (`INTERSECTION_CELL := 1024.0` desktop, `512.0` mobile), keeping `StopLegends` and dynamic `SignalLamps` separate and preserving all `_corner_*_xfs` queues.
3. **`SignText` + `AmesStreetBlades`:** add `skip_body_mesh` on `SignText` so `AmesStreetBlades` batches all 164 green plates and 105 gray posts into 1024 m bucketed `BladeHardware_*` `MultiMeshInstance3D`s (`AmesMaterials.matte()`) while keeping every `SignText` `Label3D` face and metadata intact.

## Acceptance criteria

- [x] `Landcover` clump/dome `MultiMeshInstance3D` count reduced by **≥ 65%** (`671 → 196`, **-70.8%**) with identical clump count (`7,646` near + `7,646` far = `15,292`) and `woods_where_mapped` passing unchanged
- [x] `Intersections` `MultiMeshInstance3D` count reduced by **≥ 75%** (`387 → 67`, **-82.7%**) with `ames_intersections` passing unchanged
- [x] `StreetBlades` static plates/posts batched into MultiMeshes (`269 → 22`, **-91.8%**) with `street_blades_pins` and `r4_cutover_text_ledger` passing unchanged
- [x] Gate 1 + Gate 1b + Gate 2 green on the basement box (before/after `GeometryInstance3D` census recorded here)

## Verification

Run the scene-tree `GeometryInstance3D` census before/after plus Gate 1 + Gate 1b + Gate 2 on the basement box.

## Record (2026-12-27)

- **Measured consolidation (`draw_call_consolidation` Gate 1b scenario):**
  - `Landcover` MultiMeshes: **671 → 196 (-70.8%, -475 drawables)** (`147` near clump MultiMeshes + `49` far canopy MultiMeshes).
  - `Intersections` MultiMeshes: **387 → 67 (-82.7%, -320 drawables)** (`CornerPaint_*`, `CornerFurniture_*`, `StopLegends_*`, `SignalLamps`).
  - `StreetBlades` non-Label3D drawables: **269 → 22 (-91.8%, -247 drawables)** (`BladeHardware_*` holding all 164 plates + 105 posts).
  - **Combined:** **1,327 → 285 drawables (-78.5%, 1,042 fewer `GeometryInstance3D` nodes)**.
- **Box gate (`7d90d8a`):** `GATE1 PASS · GATE1B PASS checks=225 · GATE2 PASS AUTOPLAY DONE ok=true fps=58 floor=30 fps_low=51` (`fps_low` rose from `40 → 51`, +27.5%).
