# T-292 — Water boot triangulation (`_build_water`: 1,789 ms → <50 ms)

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 5 · **Risk (1-5):** 1
- **Depends on:** T-225, T-234
- **Refs:** `scripts/ames_world.gd` (`_build_water`, `_queue_prism_faces`, `_queue_ribbon_faces`), `scripts/ames_baker.gd` (`_triangulate`), `tools/probe_boot_breakdown.gd`, T-287 (if `ames_world.gd` splits first), T-295 (the pack parse this ticket found).

## Why

Gate 1 profiling on the Intel HD 530 basement box measured `city_visuals_0` (`_build_water`) at **1,789 ms** (~4–6 s single-frame freeze on mobile WASM). Two things dominate it:

1. `_queue_prism_faces()` calls pure-GDScript `AmesBaker._triangulate(ring)` — an O(N³) ear-clipping loop — at **every runtime boot** on multi-hundred-vertex polygons (Ada Hayden Lake, Lake LaVerne, South Skunk River).
2. Both `_queue_prism_faces()` and `_queue_ribbon_faces()` allocate a brand-new temporary `PackedVector3Array` inside every inner triangle/edge iteration (`faces.append_array(PackedVector3Array([...]))`) before uploading into `ConcavePolygonShape3D`.

## What

1. Replace the runtime `AmesBaker._triangulate(ring)` call in `_queue_prism_faces()` with Godot's C++ `Geometry2D.triangulate_polygon(ring)` (falling back only if a degenerate ring returns empty, or pre-baking water prism triangles offline in the baker/manifest).
2. Eliminate inner-loop `PackedVector3Array` allocations in `_queue_prism_faces()` and `_queue_ribbon_faces()` by pre-sizing `faces` (or writing via indexed cursor) and appending directly.
3. Keep every water query (`water_body_at`, `overlaps_water`, `is_water_surface`, `nearest_shore`) and every `WaterAreas` `Area3D` footprint identical.

## Acceptance criteria

- [x] `_build_water()` no longer invokes pure-GDScript ear-clipping at runtime and removes per-triangle/per-edge temporary `PackedVector3Array` allocations
- [ ] ~~`city_visuals_0` boot slice drops to **< 150 ms** on the basement box (measured and recorded here before/after)~~ — struck 2026-12-24: the target was written against a wrong attribution. Measured, water's own work is **51.5 ms** (was ~520 ms), and the rest of the cold slice is the data pack's one-time JSON parse, which is T-295's criterion — see the Record.
- [x] All water-related Gate 1b scenarios (including `water_is_not_ground` and shore/creek tests) pass unchanged — `water_is_not_ground`, `skunk_river_present` and the new row all PASS, none of their assertions touched
- [x] Gate 1 + Gate 1b + Gate 2 green on the basement box — `box.py gate ab0773f`: GATE1 PASS, GATE1B PASS checks=205 (204 + this ticket's row), GATE2 PASS ok=true fps=58 floor=30

## Verification

Run Gate 1 with boot-slice timing, full Gate 1b (`tests/sim_test.tscn`), and Gate 2 (`tests/autoplay.tscn`) via `python tests/tools/box.py godot`.

## Record (2026-12-24)

**Measured before touching anything** — `tools/probe_boot_breakdown.tscn` on the box, headless. It times the same `generate_step_finish_slice(N)` calls the stepped boot times, then re-runs each hot slice's internals:

| Step of `_build_water` | ms |
| --- | ---: |
| GDScript ear-clip, 4 rings (94 / 23 / 264 / 540 vertices) | **450** |
| the per-triangle temp arrays the ticket blamed | **~1.5** |
| dry-corridor hash | 28 |
| shape upload, 10,040 triangles | 4.7 |
| nodes entering the tree | 3.9 |
| everything else (split, register, edges) | ~7 |
| **the slice, cold** | **628** |

The second attribution was wrong: the temporaries cost ~1.5 ms. And 125 ms of the cold slice is not water at all — it is `AmesDataPack`'s one-time `JSON.parse_string` of the 4.45 MB pack (measured alone at 107.5 ms), which lands in whichever slice first reads the city. That is T-295's subject.

**What landed.** `_queue_prism_faces` fills each ring with `Geometry2D.triangulate_polygon` (the engine's ear-clip; 1.5 ms for all four rings) and drops to the baker's clip only when the engine returns nothing for a ring. `_push_prism_tri` / `_push_prism_wall` append one vertex at a time. `_queue_prism_faces`, `_queue_ribbon_faces` and the creek ribbons carry the same corners in the same order as before.

**After:** the slice is **51.5 ms** with the pack parse lifted out of it (the probe loads the pack first), **178 ms** when the parse lands in it on a cold boot with this ticket alone. (T-295 later replaced that parse with a 66–75 ms cache read, so the cold slice reads about 110 ms.) The triangulations differ in their diagonals, not their area: the largest ring-to-ring area gap between the two clips is 0.039 m² over the 540-vertex river.

**The new Gate 1b row, `water_boot_triangulation`**, proves the swap moved nothing but the time. On the resident world: each polygon prism's top carries exactly N − 2 triangles per split ring — 113 / 262 / 538, the counts the bake itself paints — at the rings' signed area, and each creek prism carries 36 corners per mitered segment. Then 9,693 probe rays: through each body's area alone, a downward ray hits exactly where the body's own rings or segments hold the point, and with every area live `water_body_at` names a body exactly where any area is hit.

**Harness, riding this ticket:** `SIM_ONLY=<text>` runs just the scenarios whose method name holds the text — a filtered run exits 2 and says FILTERED, so it is never a verdict; `stepped_boot_pins` now prints the whole boot trace into every gate log (`SIM DATA stepped boot_trace:`), which is where the boot-freeze tickets read their before/after.
