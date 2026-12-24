# T-293 — Survival boot speedup (`_build_survival`: 1,895 ms → <150 ms)

- **Status:** proposed · **Category:** code-optimization · **Value (1-5):** 5 · **Risk (1-5):** 2
- **Depends on:** T-225, T-176
- **Refs:** `scripts/ames_world.gd` (`_build_survival`, `_add_ground_rings`, `_add_field_lattice`, `_add_ground_spot`), `scripts/ames_baker.gd`, `T-287`.

## Why

Gate 1 profiling on the Intel HD 530 basement box measured `city_visuals_1` (`_build_survival`) at **1,895 ms** (~5–7 s single-frame freeze on mobile WASM). Every boot recomputes all **31,582 bread spots** from scratch in pure GDScript:

1. `_add_line_ring()` and `_add_field_lattice()` call `_in_polygon(ox, oz, lake)` over Lake LaVerne's full polygon for tens of thousands of points across the entire 6×7 km map without an AABB prefilter.
2. `_add_ground_spot()` runs `ground_height()` + `water_body_at()` + `is_dry_corridor()` tens of thousands of times in GDScript.
3. `_build_survival()` collects all ~22,500 `BreadKind.GROUND` indices and runs a GDScript closure `ground_order.sort_custom(...)` (O(N log N) GDScript lambda calls) just to take `slice(0, BOOT_BREAD_COUNT)`.

Because the survival spot set is a deterministic pure function of the committed data pack and baked footprints, recomputing it from scratch on every player's phone is pure wasted boot time.

## What

Preferred (fastest boot):
1. Precompute the deterministic `bread_spots`, `bread_spot_kinds`, `cafe_spots`, and `boot_bread_spots` during the offline bake (or store them in a compact baked artifact beside `manifest.json`), and load them directly in `_build_survival()` — verifying parity against the existing spot-reach invariants.

Minimum (if kept runtime-computed):
1. Add a Lake LaVerne `Rect2` AABB prefilter before `_in_polygon(..., lake)`.
2. Replace the full ~22,500-element `ground_order.sort_custom()` with a single-pass top-`BOOT_BREAD_COUNT` selection (no closure sort).
3. Batch/simplify `_add_ground_spot()` local-space queries (`ground_height` / `water_body_at`) to avoid redundant `to_global()`/`to_local()` round-trips.

## Acceptance criteria

- [ ] `city_visuals_1` (`_build_survival`) drops from **1,895 ms** to **< 150 ms** on the basement box (before/after recorded here)
- [ ] `boot_bread_spots` and bread reach invariants (`ames_bread_reach`, café tables, roof spots, water exclusion) remain deterministic and pass Gate 1b unchanged
- [ ] Works identically in both resident (desktop) and streamed (web, T-228) modes (note: coordinate with T-272 if roof spots are touched)
- [ ] Gate 1 + Gate 1b + Gate 2 green on the basement box

## Verification

Run Gate 1 boot-slice timing, full Gate 1b (`tests/sim_test.tscn`), and Gate 2 (`tests/autoplay.tscn`) via `python tests/tools/box.py godot`.
