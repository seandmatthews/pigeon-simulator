# T-332 — Draw-call & scene-node consolidation in `Landcover`, `Intersections`, and `StreetBlades`

- **Status:** proposed · **Category:** code-optimization · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-266, T-322
- **Refs:** `scripts/ames_landcover.gd` (`_build_clumps`), `scripts/ames_world.gd` (`_build_intersection_furniture`), `scripts/ames_street_blades.gd`.

## Why

A live scene-tree census on `550473a` shows `City` holds **4,279 `GeometryInstance3D` nodes** (`7,262` total nodes), and three non-chunk branches account for **1,695** of those drawables (**40%** of the entire town):

- **`Landcover`:** `671` `MultiMeshInstance3D` nodes for only `15,292` clumps — an average of **~23 instances per MultiMesh** (`445` casting shadows on desktop) — because `_build_clumps()` still buckets per single 256 m tile and per variant (+ 1 `Canopy` dome MultiMesh per tile), even after T-322 bucketed `Landcover/Ground` into 4×4 super-tiles.
- **`StreetBlades`:** `597` separate `GeometryInstance3D` nodes (`328` `Label3D` + **`269` individual unbatched `BoxMesh` plates and posts** — zero MultiMesh batching).
- **`Intersections`:** `387` `MultiMeshInstance3D` nodes (`23,890` instances) because ~13 static vertex-colored box families (poles, mast arms, signal housings, crosswalk stripes, stop bars, sign backs/borders/posts) are each spawned as a separate `MultiMeshInstance3D` per spatial cell.

On GL Compatibility / WebGL2, draw-call submission and per-node culling overhead scale directly with `GeometryInstance3D` count.

## What

1. **`AmesLandcover._build_clumps()`:** bucket clumps and far canopy domes into 2×2 (512 m) cells instead of 256 m tiles (keeping the same `visibility_range_end` / `custom_aabb` semantics), cutting `671` MultiMeshes down to ~170 (~500 fewer scene nodes & draw calls).
2. **`AmesWorld._build_intersection_furniture()`:** merge all static box families that share the same spatial cell and range (poles, arms, housings, crosswalk/stop paint, sign posts/plates) into **one vertex-colored `MultiMeshInstance3D` per bucket cell**, keeping only the phase-animated signal lamps separate — cutting `387` MultiMeshes down to ~40.
3. **`AmesStreetBlades`:** keep the `Label3D` faces as `Label3D`s (or range-culled as today), but batch the `269` static green blade plates and posts into bucketed `MultiMeshInstance3D`s (matching `Intersections`) — eliminating ~250+ individual `MeshInstance3D` draw calls.

## Acceptance criteria

- [ ] `Landcover` clump/dome `MultiMeshInstance3D` count reduced by **≥ 65%** (`671 → ≤ 235`) with identical clump count (`15,292`) and visual/collision invariants
- [ ] `Intersections` `MultiMeshInstance3D` count reduced by **≥ 75%** (`387 → ≤ 95`) with all intersection furniture & signal-lamp Gate 1b scenarios passing unchanged
- [ ] `StreetBlades` static plates/posts batched into MultiMeshes (reducing non-Label3D `StreetBlades` drawables from `269 → ≤ 30`) with all T-200/T-242 blade scenarios passing unchanged
- [ ] Gate 1 + Gate 1b + Gate 2 green on the basement box (before/after `GeometryInstance3D` census recorded here)

## Verification

Run the scene-tree `GeometryInstance3D` census before/after plus Gate 1 + Gate 1b + Gate 2 on the basement box.
