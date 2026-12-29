# T-241 — The CyRide depot lot is bare grass: no stalls, no buses

- **Status:** done · **Category:** worldbuilding · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 2 · **Risk (1-5):** 1
- **Depends on:** T-182 (the parking stock), T-208 (the static game-day
  dressing — the precedent for a static vehicle silhouette), T-231 (the roof
  over it); the hero pattern is T-175/T-188's
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`roofs-cyride.jpg`](../references/qa-2026-12-04/roofs-cyride.jpg),
  [`cyride-yard-before-after.jpg`](../references/qa-2026-12-04/cyride-yard-before-after.jpg),
  [`cyride-overview-before-after.jpg`](../references/qa-2026-12-04/cyride-overview-before-after.jpg)
  · the livery reference:
  [`docs/references/cyride-livery/`](../references/cyride-livery/SOURCES.md)

## What the player sees

Before: Ames' bus depot was a flat cream box under a slab (T-231) standing on
open grass. No yard, no parked buses, no marked stalls — while cars drove
through on "Cyride Drive".

Now: the depot is an L — a west wing and a long east–west bar with a row of
angled bay doors on its north face — around an open yard. Twelve buses stand in
rows across the yard, the pastel lot cars around them. **The yard is still
lawn**: no lot in a residential district gets asphalt until T-249.

Reproduce (pilot, never `--sound`):
`{"dev":"teleport","x":1272,"y":22,"z":-634,"yaw_deg":147.4}` (22 m over the
yard, facing the doors) and `{"dev":"teleport","x":1248,"y":38,"z":-676,"yaw_deg":180}`
(38 m up, north of it). The ticket's first teleport (`1236,70,-480,180`) faces
south, away from the depot.

## Why it happens (verified — corrected by the recon)

The ticket's first diagnosis blamed the dressing gates. They were real, but
they were not the cause:

- **The lot is in the pack.** Parking entry `way/840622999`, 6 nodes,
  3,197 m², centre (1264, −590), 34 m from the depot's centroid.
- **THE CAUSE — the yard lay under the depot's own building box.** The bake
  masses every building as its bounding box, and this building's box is
  120.0 × 110.0 × 7 m at (1236.15, −570.76). The mapped outline is an L whose
  open quadrant IS the yard, so **87 of 89 probe points in the lot read 7 m
  deep**, and every stall the dressing could place was culled by the ground
  guard. T-231's parapet slab (120.6 × 110.6 × 0.4 m at 7.2 m) roofed the same
  box.
- **Gate 1 — lot dressing.** `AmesParking._dress_lots()` dressed a lot only if
  it was a tailgate-zone lot, inside the Campustown window, or at least
  `LOT_BIG_AREA` (15,000 m²): 3,197 m² fails all three.
- **Gate 2 — curb parking.** `CURB_DISTRICTS` is downtown + Campustown; the
  district here is residential.
- **No bus archetype existed.** The dressing silhouette is the car.
- "Cyride Drive" (a named way, `residential` class) runs through the yard, so
  the crumb ring and the traffic graph both use it while nothing parked in it.

So the proposed dressing rule alone would have parked cars inside a wall. The
fix was re-scoped: a true-outline hero for the building, then the dressing.

## What landed (2026-12-06)

1. **A true-outline hero** (`AmesWorld._build_cyride_hero`). `way/183344075`
   joins `_hero_ids` at boot, so every massing-family skip applies — render,
   occluder, collision, ground record, roof spots — with **no bake change**.
   The 34-node ring (OSM's 35 nodes, the last closes the ring) is extruded to
   the mapped 7 m: walls in the slot's own baked colour, the roof a shade
   darker, every triangle wound by construction on Godot's front face (T-239's
   law, through a new `_push_face` helper). Collision: one concave shape on the
   chunk's layer-1 body. Ground: a **polygon record** (`_ground_polys` —
   `ground_height` walks it after the boxes; no box expresses an L). The roof
   crumb moves onto the east–west bar.
2. **The parapet retires.** Dress entries are NOT covered by `_hero_ids`: with
   the hero standing, T-231's slab was still rendering over the yard (the
   headless probes passed — it is visual-only — the frames caught it).
   `DRESS_SUPERSEDED_IDS` drops it in `_dress_multimesh`.
3. **The depot rule** (`AmesParking`): a lot within `DEPOT_REACH` (40 m,
   bbox to bbox) of a building whose name carries a depot key — `"cyride"`,
   `"bus depot"`, `"bus garage"` — is dressed unless another set already
   dresses it. Exactly one lot joins: the yard.
4. **The bus row**: stall pitch 3.8 m × depth 14 m on a 9 m aisle; buses
   12.2 × 2.6 × 3.28 m; each candidate held to the car stalls' guard chain at
   NINE points over the body; every car stall under a bus dropped; cap 12.
5. **The livery**: one MultiMesh (`Parking/DepotBuses`, 12 instances) of one
   five-box mesh — underbody `#23242A`, white skirt `#F3F1EA`, gold band
   `#F0A81C`, cardinal body `#C8102E`, glass `#1C222B` — off the Wikimedia
   Commons photo of Gillig #1166 (CC BY-SA 4.0). **Colours only — no marks, no
   logos.** Visual-only: nothing under `Parking/` processes, no colliders.

## Deviations from the proposal

- **Reach 40 m, not the proposed 80.** At 80 m the rule also caught the free
  public lot across the drive (`way/247147451`) — pinned undressed.
- **One mesh in one MultiMesh**, not a two-box body in two families: one draw,
  and the five boxes carry the livery read.
- **The optional fleet-colour rule for the staged cars was not done** — the
  cars at the depot stay the visitor pastels; the buses carry the read.
- The buses do NOT stand against the doors: the mapped lot runs up under the
  bay doors' saw-tooth, so the guard chain holds the nearest row 13–27 m off
  the walls.

## Blast radius (what moved)

- `ames_parking_census`: 105 → **106** kept lots, 8,798 → **8,862** stalls.
- `r5_cutover_ledger`: crumb spots 31,572 → **31,582**; the audit
  2,072 / 63,728 / 10,530,160 → **2,072 / 63,726 / 10,529,688** (poses
  unchanged at 838 / 80).
- `ames_world_render_budget` and `r3_cutover_swap_set`: the cross-feet.
- `hero_mesh_winding`: 18 / 7 / 98 → **19 heroes / 8 surfaces / 198 triangles**.
- No bake change: the bake hash, the tile set and every manifest total stand.

## Record

**The byte cross-foot, every term accounted** (a probe boot per toggle):
−128 B (the authored box and its parapet entry leave the chunk's MultiMeshes),
−40 B (the box's ground record, filed in two tiles), −576 B (the box's 48
occluder vertices), +272 B (the hero's polygon ground record) = **−472 B**. The
fix-off tree reproduces 10,530,160 exactly. The parking families sit outside
this metric (their 140 new instances cost it nothing).

**The +10 crumb spots**: the old slab sat on the ground-guarded street ring —
it had been swallowing **Cyride Drive's 9 curb-line spots and University
Boulevard's 1** (a scratch replay of every ground-crumb layer around the
depot, old record against new, lands on exactly ten; the field lattice's one
point in the box sits inside the west wing and stays dropped).

**Gate runs (2026-12-06):**

- **Red-before**, the hero / dress skip / depot rule switched off:
  **5 failures / 171 passes** — `cyride_depot_yard` (every arm: 0 hero roots,
  the yard reading 7.00 by record and by ray, one crumb floating over it, no
  rule lot, no buses), `ames_parking_census`, `ames_world_render_budget`
  (63,728 ≠ 63,726), `r3_cutover_swap_set`, `r5_cutover_ledger` — and the
  fix-off world reproduces every pre-T-241 value exactly.
- **Green**, the fix on: **176 / 176**, exit 0.
- **Gate 1**: import exit 0 (one accepted "resources still in use at exit"
  line), boot exit 0, zero script errors.
- **Gate 2**: `AUTOPLAY DONE ok=true`, 141 fps, zero script errors.

The leg's data line: `ring 34 pts 7105 m2 (54% of bbox), hero verts 300, chunk
4_-3 massing 5 dress 6, ground worst 0.000, crumb on bar 1 over yard 0, rule
lots ["way/840622999"] dressed ["way/840622999"], buses 12 cars 64, bus mesh
inside-out 0, ticking 0 colliders 0`. The swap-set ledger: the depot's record
live, 0.1 m off its slot.

**Worth a follow-up ticket:** the depot's true footprint fills **54 %** of its
bounding box. Every strongly non-convex named building in town gets the same
treatment from the bake — a box over its own courtyard, driveway or yard.

**Entry-hardware run (the Linux gate box, 2026-12-06, against `adb69ed`):**
GATE1 PASS, GATE1B PASS 176/176 — the density leg's windows 539.9 / 543.4 /
547.9 ms per 100 physics frames (median 543.4 against the 750 budget, flat
like T-240's idle re-run; 42,108 nodes, six more than that run) — and GATE2
PASS `ok=true fps=32` (floor 30).

**Pending human pass:** Gate 3 — one circuit of the depot.

## Acceptance criteria

- [x] The CyRide lot (`way/840622999`) is dressed at the default boot: 64 car
      stalls around a twelve-bus row
- [x] The bus silhouette is ONE MultiMesh family (one five-box mesh) with a
      pinned count of 12; nothing ticks per frame (amended from the proposed
      "two-box" — see Deviations)
- [x] The adjacency rule is data-driven (building NAME keys), not a coordinate
      special case
- [x] *(added by the re-scope)* The depot stands on its true outline: the yard
      answers open ground by the record AND by a physics ray, the L is solid
      where it stands
- [x] *(added by the re-scope)* The T-231 parapet no longer roofs the yard
- [x] `ames_parking_census`, the r5 ledger, the render-budget row and the R3
      swap-set row re-pinned; full Gate 1b green (176/176)
- [x] The entry-hardware 30 fps floor (T-215, `tools/gate-box.sh`) on the
      pushed commit `adb69ed` (2026-12-06): Gate 1 PASS, Gate 1b **176/176**
      (the density leg at 543.4 ms per 100 frames against a 750 budget,
      flat across its three windows), Gate 2 PASS at **32 fps** (floor 30)
- [ ] Gate 3 (owner): one circuit of the depot — it reads as a bus yard

## Verification

Gate 1b — the `cyride_depot_yard` row (VERIFICATION.md) and the four re-pinned
rows. Gate 3 — the line above. Pilot repro: the two teleports at the top.

## Related

T-231 (the roof — its parapet retired here), T-249 (lot asphalt — the yard is
still lawn), T-243 (prop collision — the buses are scenery the pigeon flies
through; pipeline-routed).
