# T-292 — Water boot triangulation (`_build_water`: 1,789 ms → <50 ms)

- **Status:** proposed · **Category:** code-optimization · **Value (1-5):** 5 · **Risk (1-5):** 1
- **Depends on:** T-225, T-234
- **Refs:** `scripts/ames_world.gd` (`_build_water`, `_queue_prism_faces`, `_queue_ribbon_faces`), `scripts/ames_baker.gd` (`_triangulate`), `T-287` (if `ames_world.gd` splits first).

## Why

Gate 1 profiling on the Intel HD 530 basement box measured `city_visuals_0` (`_build_water`) at **1,789 ms** (~4–6 s single-frame freeze on mobile WASM). Two things dominate it:

1. `_queue_prism_faces()` calls pure-GDScript `AmesBaker._triangulate(ring)` — an O(N³) ear-clipping loop — at **every runtime boot** on multi-hundred-vertex polygons (Ada Hayden Lake, Lake LaVerne, South Skunk River).
2. Both `_queue_prism_faces()` and `_queue_ribbon_faces()` allocate a brand-new temporary `PackedVector3Array` inside every inner triangle/edge iteration (`faces.append_array(PackedVector3Array([...]))`) before uploading into `ConcavePolygonShape3D`.

## What

1. Replace the runtime `AmesBaker._triangulate(ring)` call in `_queue_prism_faces()` with Godot's C++ `Geometry2D.triangulate_polygon(ring)` (falling back only if a degenerate ring returns empty, or pre-baking water prism triangles offline in the baker/manifest).
2. Eliminate inner-loop `PackedVector3Array` allocations in `_queue_prism_faces()` and `_queue_ribbon_faces()` by pre-sizing `faces` (or writing via indexed cursor) and appending directly.
3. Keep every water query (`water_body_at`, `overlaps_water`, `is_water_surface`, `nearest_shore`) and every `WaterAreas` `Area3D` footprint identical.

## Acceptance criteria

- [ ] `_build_water()` no longer invokes pure-GDScript ear-clipping at runtime and removes per-triangle/per-edge temporary `PackedVector3Array` allocations
- [ ] `city_visuals_0` boot slice drops to **< 150 ms** on the basement box (measured and recorded here before/after)
- [ ] All water-related Gate 1b scenarios (including `water_is_not_ground` and shore/creek tests) pass unchanged
- [ ] Gate 1 + Gate 1b + Gate 2 green on the basement box

## Verification

Run Gate 1 with boot-slice timing, full Gate 1b (`tests/sim_test.tscn`), and Gate 2 (`tests/autoplay.tscn`) via `python tests/tools/box.py godot`.
