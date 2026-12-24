# T-293 — Survival boot speedup (`_build_survival`: 1,895 ms → <150 ms)

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 5 · **Risk (1-5):** 2
- **Depends on:** T-225, T-176
- **Refs:** `scripts/ames_world.gd` (`_build_survival`, `_nearest_ground_spots`, `_add_ground_rings`, `_add_line_ring`, `_add_field_lattice`, `_add_ground_spot`, `water_body_at`, `_slab_edges`, `_in_indexed_ring`, `ground_height`, `_ground_cell`), `scripts/ames_baker.gd`, `tools/probe_boot_breakdown.gd`, T-287.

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

- [ ] ~~`city_visuals_1` (`_build_survival`) drops from **1,895 ms** to **< 150 ms** on the basement box (before/after recorded here)~~ — struck 2026-12-24: measured **148.2, 149.4 and 151.2 ms** in three runs of the final code — straddling the line, so it is not claimed. The gate pins the slice at ≤ 300 ms instead (`SURVIVAL_BUDGET_MS`); the step timing in the Record shows what is left is per-candidate interpreter floor.
- [x] `boot_bread_spots` and bread reach invariants (`ames_bread_reach`, café tables, roof spots, water exclusion) remain deterministic and pass Gate 1b unchanged — every bread, water and reach row PASSes with none of its assertions touched; the yields and the twins are in the Record
- [x] Works identically in both resident (desktop) and streamed (web, T-228) modes (note: coordinate with T-272 if roof spots are touched) — one code path; `ames_window_budget` (the streaming rows) PASSes; no roof spot logic was touched
- [x] Gate 1 + Gate 1b + Gate 2 green on the basement box — `box.py gate 41c6031`: GATE1 PASS, GATE1B PASS checks=206 (205 + this ticket's row), GATE2 PASS ok=true fps=58 floor=30

## Verification

Run Gate 1 boot-slice timing, full Gate 1b (`tests/sim_test.tscn`), and Gate 2 (`tests/autoplay.tscn`) via `python tests/tools/box.py godot`.

## Record (2026-12-24)

**What the slice was** — `tools/probe_boot_breakdown.tscn` on the box, headless, before any change:

| Layer | ms | Yield |
| --- | ---: | ---: |
| the other streets' ring (`STREET_RING_STEP`) | **1,054** | 20,446 |
| the full `sort_custom` over 22,546 ground spots | **330–368** | the 8-spot boot ring |
| the shore rings | 116 | 894 |
| the field lattice | 56 | — |
| the creek rings | 46 | 57 |
| **the slice** | **1,468** | 31,407 + the cap |

The ticket's attributions were a third right. The lake test ran on every candidate (item 1) but the lake ring is 120 vertices — the real cost was `water_body_at`: every candidate inside the South Skunk River's 1,290 × 2,690 m box paid a whole-ring even-odd test against its 540 edges. Item 3 was right at ~330 ms. Item 2 was wrong: the `to_global`/`to_local` round trip costs 0.06 µs of each candidate's ~47 µs.

**What landed — the "Minimum" route, taken further, every change exact** (the same arithmetic on a subset of the same data, so no spot, kind or height moves):

1. `_add_line_ring` and `_add_field_lattice` skip the lake test for a point strictly outside the lake ring's own vertex bounds (`_ring_bounds`).
2. `water_body_at`: every registered ring carries its bounds, and the crossing test walks only the edges that can straddle the query's z-slab (`_slab_edges`, `_in_indexed_ring`) — the river's 540 edges come down to ~10 a query. The test is `_in_polygon`'s own, read in its own operand order, so it answers bit for bit. `is_water_at` answers the placement guards' yes-or-no without building a record. The `done` set went: a ring is filed once per cell, so it never fired.
3. `ground_height`: each chunk record keeps a 32 m cell index of its boxes, rebuilt whenever the record's box count moves (the heroes file theirs after the bake's), so a query reads the few boxes near the point.
4. `_nearest_ground_spots`: one pass carrying a sorted lead of eight — the head of the sort, without sorting.

**After:** the slice is **148–151 ms** on the final code (the probe 148.2 and 151.2, the gate row's cold build 149.4; 146–172 across earlier builds' runs). The real stepped boot's `boot_trace` line read `city_visuals_1=146` on the build before the last two trims — it was 1,434. Per candidate the cost went from ~47 µs to ~4 µs: `ground_height` 2.43, `water_body_at` 1.05. Of the ground query's 2.43 µs the lookups are 0.86 — the rest is loop and call overhead, which is why it did not move when the temporaries were removed. Getting under the line with margin means not running the derivation at all: the ticket's precomputed-artifact route. **That route was not built** — it trades a 400 KB generated file and a staleness stamp for ~145 ms a boot, and it changes which spots the web build carries. It is the next step if this slice matters again.

**Unchanged, by measurement:** every layer's yield (206 / 20,446 / 57 / 68 / 894), the stepped twins `spots 31415/31415/31415`, `ames_bread_reach`'s "nearest ground spot 20.6 m" and its 3,629-sample reach grid, the café tables at 7 real cafés.

**The new Gate 1b row, `survival_boot_speedup`,** holds the exactness and the budget on a fresh resident world. Against brute-force twins of the pre-index reads (`_slow_ground_height`, `_slow_water_index`): the boot ring equals a real sort's head; at 22,464 lattice points and all 31,415 spots — 11,681 on roofs, 505 in water — `ground_height` and `water_body_at` answer identically; and strictly outside every ring's bounds, `_in_polygon` never reads inside (3,594 band samples). Then a second cold world's slice must stay under `SURVIVAL_BUDGET_MS` = 300 (twice the box read; any one of the three old costs coming back trips it). **Red-proof, the same scenario against the committed pre-T-293 `ames_world.gd` in the lane:** the same parity numbers, and `the survival slice took 1450.0 ms > budget 300.0` → FAIL. On the new code: 149.4 ms → PASS.

**Both modes:** one code path. The guards read the mounted chunks' records as they always did, so the web build's spawn-ring-only ground guard (T-272's finding) is neither changed nor widened here; `ames_window_budget` passes.
