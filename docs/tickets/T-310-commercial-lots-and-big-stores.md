# T-310 — Commercial Ames is paved, and its biggest stores stand

- **Status:** doing · **Category:** visual-design · **Value (1-5):** 4 · **Risk (1-5):** 3
- **Depends on:** T-309 (same generator and data)
- **Refs:** T-302 (city-wide audit, 2026-12-26) · T-249 (dressed lots)

## Why

South Duff and North Grand Mall are known for their parking. The game paints only the largest lots, so
stores stand on lawn or tan dirt. Duff's two biggest stores are missing altogether: their centres fall
6 to 14 m outside the map's east edge, and the generator keeps a building only if its centre is inside.

## What

1. Every mapped lot of 0.15 ha or more in the commercial districts is asphalt with stall lines. Only the
   lots dressed today hold parked cars.
2. An east-edge building is kept when its outline reaches into the map.
3. The two big stores and North Grand Mall get their real shapes, colours and pole signs. No business names.

## Acceptance criteria

- [x] Shots of South Duff and the mall show paved lots and both big stores
- [x] No lot paints over a street, a building or water
- [x] Draw counts stay inside the ledger's budgets
- [ ] Gates 1, 1b and 2 green on the box. Run by hand on the working tree, all green (below); the formal
  `box.py gate` needs a pushed ref, which this task forbids, so the box waits for it.

## Evidence (2026-12-26)

**The pavement** (`scripts/ames_paving.gd`, commit `bea9929`)

- The rule as landed: an undressed mapped lot of 0.15 ha or more is paved when a Lincoln Way, Duff Avenue
  or Main Street centreline point lies within the baker's reach of its outline (90 m, 160 m in
  Campustown's band) where the outline's nearest point is commercial, or an edge lies within 40 m of the
  mall's walls (`way/237254809`).
- Each lot is clipped off every street line (one offset ring per traffic run, round at bends), US 30, the
  rail, the ground records' buildings (landmark footprints included), water, park lawns, the dressed lots
  and the ground past the core box.
- 53 lots, 54 pieces, 923 triangles, 4,606 stall lines, 35 tile meshes, 19.6 ha. One ArrayMesh per 256 m
  tile, paint only: no stall, car, tent, RV, bread spot or traffic node joined. The dressed pins did not
  move: 119 lots, 12,639 cars, 352 tents, 81 RVs.
- `commercial_lots_paved` passes: the rule re-derived whole-list equals the builder's set; every piece's
  corners and edge midpoints and every stall line's five samples stand on no street, rail, building,
  water, dressed lot or ground past the core (all six counts 0); mesh = record = report; a second build is
  identical. The build measures 39 to 50 ms warm on an idle box against its 60 ms budget.
- Shots viewed: `s_duff_strip`, `north_grand_mall`, `us30_duff`, `downtown_air`.

**The stores** (`scripts/landmarks/duff_stores.gd`)

- The east-edge rule (`reaches_in_from_east` in `tools/ames_distill.py`): a footprint the centre rule
  leaves out is kept when it straddles the core's east edge and no other, is 2,000 m² or more, and part of
  its outline lies inside the core. It lands exactly `way/98658314` and `way/186655755`
  (`meta.east_edge_kept`); the motel beside them is under the area cut.
- Data regenerated in order: distill → chunks (555, `total_sha256 6a364533…`) → pack cache → chunk
  records (1,029,212 bytes).
- One landmark builds both stores on their OSM outlines: white membrane roofs with 51 plant boxes and a
  dark west strip, a coloured band carrying the plain word STORE, glazed doors facing the lot, a concrete
  apron from each lot's asphalt to the doors, ten pole signs down the avenue (two lettered, eight blank),
  lot lights and cart signs. Nothing is solid but the stores and their plant.
- `duff_stores` passes: both ids are what the rule kept and are authored in the pack; all 43 outline
  edges stand at their store's eave a metre in, and the 13 west-front edges are bare a metre out; 36
  apron probes stand on nothing; the 7 words drawn are STORE and GARDEN; all 23 masts, poles and cart
  signs stand in a mapped lot or on an apron, on bare ground, half a metre clear of every street and
  building box; of the two lots' 1,258 cars and gap slots, none shares a post's ground.
- Shots viewed beside the sources: `duff_stores_air`, `duff_store_south_front`, `duff_store_north_front`,
  `duff_store_south_roof`, `s_duff_strip` (sheet `.captures/landmark_shots/duff_/sheet.jpg`).

**The aerial fault.** Nothing in T-310 was positioned from an aerial: every outline, lot, post and apron
comes from OSM and the pack. Re-read on a true-scale aerial (`aerial_true.py`), three things I had taken
off a squashed picture were corrected: the smaller store's roof (white membrane, brown-stained; I had it
grey-tan), the plant's placing (25 + 26 units where the aerial shows them, around the roofs' edges; 14
invented ones before) and the dark west strips of both roofs. The OSM outlines sit on both buildings there.

**Sources of the fronts.** The larger store: one photograph (tan wall, wide blue band, white entrance
canopies). The smaller store: a photograph of its pickup entrance, found after the first build — grey
precast on a darker base, a red block over the doors rising past the roof line, a thin silver canopy
along the walkway, a beige north wing under a red strip. It has no band, so its front differs from the
brief's generic big-box front; its door bay stands where the photograph and the aerial show it.

**Pins moved, each measured on the tree that merged `audit/ames-likeness` at `3802203`:**

- buildings 10783 → 10785; named 682 → 684; authored 682 → 684; east strip 711 / 58 → 713 / 60 (the two
  stores, named in the survey, filed east of the v1 edge).
- manifest massing 10783 → 10785 (one entry per store); dress 8201 → 8211 and parapet dress 1609 → 1619
  (a parapet on each of their 10 parts; the larger store's outline is nine).
- `residential/parapet` 220 → 222 and residential 9480 → 9482 (their centres lie off every named
  commercial street).
- `crumb_spots` 31402 → 31401 (two named roofs' crumbs become the landmark's one).
- `total_sha256` → `6a364533…` (2 chunks and the manifest); `AUDIT_BUFFER_BYTES` 11811472 → 11813448
  (247 polygon ground-record points: the two outlines and the plant).
- Unmoved: mm_nodes 2045, instances 76661, cruise 882, hover 87, max 12 per chunk; parking_dressed 12639;
  every `paved_*` key; trees 6753.

**Checks on the final tree**

- `python tests/tools/sim_shards.py`: PASS, 209 scenarios, 222 checks, 0 failed, 0 engine errors. The
  pavement's budget and `ames_economy_pins` were added to its `WALL_CLOCK` list: both measure under load
  there (76.6 ms; one pace shot booking two cars) and pass alone.
- Gate 1 by hand: import and boot exit 0, no error but the known "resources still in use" line.
- Gate 2 by hand on an idle box: `AUTOPLAY DONE ok=true`, 57 fps on average, 31 fps in the slowest
  second. A first run beside another checkout's sim slices read 32 fps with slow seconds; it is no verdict.
- Not run: `box.py gate` on a pushed ref; the web build.

**Estimated, not measured:** the eaves (10 m and 11 m), the plant's sizes and heights, the canopy depths,
the exact places of the doors, every pole sign's place and its 19.2 m height. The real masts cannot be
read off the aerial.

**Not provable by a check:** that no logo, bullseye or sunburst is drawn. The kit records the words the
block letters draw and `duff_stores` reads them; shapes are judged from the shots.
