# T-320 — Boot freezes (`city_visuals_2/3/6/7`, `AmesLandmarks.within`, finish slice balance)

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 5 · **Risk (1-5):** 1
- **Depends on:** T-225, T-292, T-293, T-294
- **Refs:** `scripts/ames_baker.gd` (`_build_context`, `_district_of`), `scripts/ames_traffic_graph.gd` (`_classify_intersections`, `_pin_anchor`), `scripts/ames_ped_zones.gd` (`_index_pinned_bands`, `_in_any_band`, `_crossing_band`), `scripts/ames_venue_signs.gd` (`collect_bodies_from_chunk`), `scripts/ames_highway.gd` (`_index_streets`), `scripts/landmarks/ames_landmarks.gd` (`within`), `scripts/ames_world.gd` (`finish_slice_count`, `generate_step_finish_slice`, `_mount_chunk`, `_build_venue_signs`), `tests/sim_test.gd` (`_scenario_stepped_boot_pins`).

## Why

After T-292…T-295 eliminated the water/survival/parking boot bottlenecks, the remaining multi-hundred-millisecond boot freezes concentrated in:

1. `city_visuals_2` (`_build_traffic_graph`, 412 ms native / 503 ms web): `AmesBaker._district_of()` linearly scanned ~1,060 street points for all 2,044 runs (149 ms), and `_classify_intersections()` merged 911 junctions in O(N²) while recomputing census/core bounding windows per anchor.
2. `city_visuals_3` (`_build_ped_zones`, 230 ms native / 308 ms web): `_in_any_band()` and `_crossing_band()` recomputed `approach_geometry()` for all pinned anchors on every sidewalk vertex.
3. `city_visuals_7` (544 ms native / 488 ms web): on resident boots, `AmesVenueSigns.read_bodies()` re-opened and re-parsed all 555 chunk JSON files from disk a second time (~346 ms), and landcover + all four sign builders shared one slice.
4. `city_visuals_6` (303 ms native / 403 ms web): bundled 10 builders including `_build_highway`, whose `_index_streets()` indexed all 1,035 Ames streets instead of culling to the US 30 corridor.
5. `city_blocks` (`AmesLandmarks.within()`): called `get_script_constant_map()["AT"]` 46,620 times across 555 chunks (137 ms).

## What

1. Indexed the district street point clouds in `AmesBaker._build_context()` into 160 m spatial grids and accelerated `_district_of()` via `_within_dist()` using the exact same `sqrt(best) < thresh` comparison (preserving ties and strict `<` boundaries).
2. Replaced `_classify_intersections()`'s O(N²) merge loop with a `INTERSECTION_MERGE_RADIUS` spatial grid selecting the lowest matching anchor id, and precomputed census/core windows once before the anchor loop.
3. Precomputed fitted crosswalk bands once in `AmesPedZones._index_pinned_bands()` (preserving anchor → member → edge order) with a 32 m spatial grid for `_in_any_band()` and direct iteration in `_crossing_band()`.
4. Collected signed building bodies during `AmesWorld._mount_chunk()` via `AmesVenueSigns.collect_bodies_from_chunk()`, keeping `AmesVenueSigns.read_bodies()` as the standalone fallback.
5. Culled `AmesHighway._index_streets()` to the highway chain bbox padded by `2 × CELL_M` (128 m), covering every `_street_crosses` and `_in_street` query.
6. Cached `AmesLandmarks` in 256 m tile buckets for `AmesLandmarks.within()`, preserving `ALL` order for arbitrary query rectangles.
7. Split finish slices 6 and 7 into 5 balanced slices (`finish_slice_count()` 8 → 11) with identical builder order, updating `_scenario_stepped_boot_pins`'s exact `vis_slices == 11` check.

## Acceptance criteria

- [x] Direct old-vs-new equivalence verified against `73e297e` golden snapshot: 2,044 run districts, 40,020 dense grid + boundary districts, all 911 intersections (id/head/members/pin/district/signal/streets/classes/max_width), all 5 ped zones & 10 benches, every highway mesh's exact surface bytes, all venue sign bodies, and all 555 `AmesLandmarks.within()` queries — **100% `eq=true`**.
- [x] Median of 3 headless runs on the basement box shows large reductions in finish boot time and peak slice time (recorded below).
- [x] Full sim suite (`tests/tools/sim_shards.py`) and rendered `tests/autoplay.tscn` green on the basement box.

## Record (2026-12-26)

**Before vs After (median of 3 headless runs on the basement box):**

| Metric | Before (`73e297e`) | After (T-320) | Delta |
| --- | ---: | ---: | ---: |
| `blocks` (555 chunks) | 1,781.56 ms | 1,626.06 ms | **-155.5 ms (-8.7%)** |
| `AmesLandmarks.within` (555 tiles) | 136.60 ms | 1.44 ms | **-135.2 ms (-98.9%)** |
| `AmesBaker._district_of` (2,044 runs) | 148.75 ms | 16.70 ms | **-132.1 ms (-88.8%)** |
| `slice_2` (`_build_traffic_graph`) | 411.63 ms | 151.87 ms | **-259.8 ms (-63.1%)** |
| `slice_3` (`_build_ped_zones` + benches) | 230.13 ms | 118.91 ms | **-111.2 ms (-48.3%)** |
| `slice_6` → `s6` + `s7` (corridors + highway) | 303.01 ms | 132.90 + 140.77 ms | **-29.3 ms (-9.7%)**, peak **-162 ms** |
| `slice_7` → `s8` + `s9` + `s10` (landcover + signs) | 544.02 ms | 78.75 + 92.62 + 26.71 ms | **-345.9 ms (-63.6%)**, peak **-451 ms** |
| **Total `finish`** | **2,051.53 ms** | **1,301.83 ms** | **-749.7 ms (-36.5%)** |
| **Peak single finish slice** | **544.02 ms** | **184.00 ms** (`s1`) | **-360.0 ms (-66.2%)** |

**In the browser (testing site, Chrome on the box, one run each, 2026-12-27).** The longest finish step fell from
503 to 304 ms and the finish steps together from 2,402 to 2,095 ms. The whole boot hardly moved: 12,189 → 11,986 ms.
The sign re-read and the full chunk build are native costs that the web never paid, and about 5 s of the web boot
lies between the phases (T-324).

**Merge review.** `box.py gate` on `59186b2`: PASS, 222 checks, 58 fps, fps_low 51. Rebaking `chunk_records.bin` gives
the same bytes. 29 fixed views differ from the old code's by no more than two runs of the old code differ from each
other. Added in review: only a resident world uses the sign bodies collected at mount; a streamed one without
its records reads the files, as before.
