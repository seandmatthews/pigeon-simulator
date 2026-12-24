# T-294 — Parking boot & collider optimization (`_build_parking`: 1,397 ms → <200 ms)

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-225, T-182, T-243
- **Refs:** `scripts/ames_parking.gd` (`_index_runs`, `_runs_near`, `_street_candidates`, `_near_rail`, `_guarded_stall`), `scripts/ames_world.gd` (`_build_lot_car_colliders`), `scripts/ames_baker.gd` (`slab_edges`, `in_indexed_ring`), `tools/probe_boot_breakdown.gd`, T-282, T-287.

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

- [x] `AmesParking` caches run AABBs and AABB-prefilters lake/rail checks with no per-stall `Dictionary` allocation
- [x] `_build_lot_car_colliders()` preserves exact T-243 body + cabin `FLORA_LAYER` collision coverage without instantiating two `CollisionShape3D` nodes per car
- [x] `city_visuals_4` (`_build_parking`) drops from **1,397 ms** to **< 250 ms** on the basement box (before/after recorded here) — **143 ms**, from 1,366 by the same probe
- [x] All parking and lot-car collision Gate 1b scenarios (`ames_parking_census`, T-243 lot-car solid checks, T-241 bus depot) pass unchanged — all PASS, and every census number they print is the same. Two reads are not literally "unchanged", and neither moves an output: the T-243 counting arm now reads the server's shape list (the requirement — two boxes per kept stall, the body/cabin mix, layer 64 / mask 0 — is the same), and `prop_guard_ok` now takes the T-249 core-box cut (below)
- [x] Gate 1 + Gate 1b + Gate 2 green on the basement box — `box.py gate 7c90d41`: GATE1 PASS, GATE1B PASS checks=207 (206 + this ticket's row), GATE2 PASS ok=true fps=58 floor=30

## Verification

Run Gate 1 boot-slice timing, full Gate 1b (`tests/sim_test.tscn`), and Gate 2 (`tests/autoplay.tscn`) via `python tests/tools/box.py godot`.

## Record (2026-12-24)

**Measured before touching anything** — `tools/probe_boot_breakdown.tscn` on the box, headless:

| Step of `_build_parking` | ms |
| --- | ---: |
| `_street_candidates` over the lots — `_run_aabb` rebuilt per lot × run pair (217k times) | **258** |
| the guard chain on the 10,148 kept stalls (~76 µs each: the whole 120-vertex lake ring, every rail segment, whole street polylines) | **~770** |
| the stall lattice — `_in_polygon` over each lot's whole outline at ~19,000 points (the stadium lots run to hundreds of vertices) | **~110** |
| the collider nodes — 17,478 `CollisionShape3D` under 99 bodies | 77 |
| **the slice** | **1,366** |

The ticket's attributions held. The `Dictionary` it named in item 2 is real but the least of it (~0.2 µs of each stall's ~76).

**What landed, every guard deciding what it decided before:**

1. Every run's centerline box is figured once (`_index_runs`) and filed under 512 m street buckets; a bay or a lot reads only the runs under its own buckets (`_runs_near`), ascending, and its own exact test follows. `_run_aabb` keeps its name and answers from the cache.
2. `_street_candidates` returns the lot's own **street segments** — only those whose reach-grown box overlaps the lot — so a stall never walks a whole polyline. A stall the old whole-run list could catch lies within reach of one of these.
3. The rail segments are filed under 128 m buckets grown by `RAIL_CLEAR`; `_near_rail` reads the point's bucket. The lake clears on its ring's own bounds first.
4. `_guarded_stall` returns the ground height the stall would stand on, or −1.0 — no record.
5. The stall lattice reads its lot polygon's edges by z-slab one row module high. This is T-293's water-ring pair with the slab size opened up, moved to `AmesBaker.slab_edges` / `in_indexed_ring` and shared; the water queries call the same code.
6. The lot cars' two boxes ride the physics server directly — `body_add_shape` on one StaticBody3D per lot. **The server does not own a shape**: it drops one from every body the moment its resource is freed, so each body keeps the two `BoxShape3D` resources alive itself (as meta), exactly as long as it lives. (A first cut held them on the world instead; writing the budget leg — a second collider build while the first bodies stand — showed that cut would have silently stripped the first build's collision.)

**After:** the slice is **143 ms** — the derivation 124, the colliders 38, the node count added by the colliders 17,579 → 99 with the same 17,478 shapes.

**One deliberate alignment, found by the red-proof.** On the committed tree `prop_guard_ok` — the tailgate props' guard — did not take the T-249 core-box cut that the stall chain did; a prop could stand past the edge of its lot's paint. It rides the stall chain now. On the committed bake the two differ at 144 lattice points, all outside the core box and none a prop site: `tailgate_dressing_pins`, the T-243 solids and the R5 ledger print their usual 191 / 47 / 107 / 29.

**The new Gate 1b row, `parking_boot_speedup`,** on a fresh resident world against twins of the pre-T-294 reads: the marked curb set equals a whole-list rebuild (92 of 2,044 runs); at all 18,209 lattice points of every dressed lot the street guard answers the old whole-run list (273 on asphalt); at 4,692 samples along every rail segment the bucket answers a walk of every segment (3,461 near); no point outside Lake LaVerne's bounds reads inside it (1,530 band samples); and `prop_guard_ok` equals the stall chain at all 10,876 in-polygon lattice points — zero misses in each. Then the colliders: each lot body carries two server shapes per kept stall at the stalls' own transforms, no `CollisionShape3D` node, and the first build's bodies still carry theirs after a second build; and the derivation plus collider build re-run on the standing world stays under `PARKING_BUDGET_MS` = 250. **Red-proof, the same row against the committed pre-T-294 scripts in the lane:** the same parity numbers, `1329.4 ms > budget 250.0` and `Parking builds 17478 CollisionShape3D nodes` → FAIL (plus the 144 prop-chain points above). On this tree: 125.7 ms → PASS.

**The T-243 row's counting arm** now reads each lot body's shape list off the server (the engine answers a box with its half extents) instead of its `CollisionShape3D` children. Its physical arms are untouched and pass on the new colliders: the face rays, the held bird-class walk-in at the lot car and its cabin, and the real player waddle stopped 0.11 m short.
