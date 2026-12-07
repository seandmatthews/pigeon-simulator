# T-249 — Parking lots have no asphalt: cars stand on grass (the east-edge lot, CyRide, every residential lot)

- **Status:** done · **Category:** worldbuilding · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 3 · **Risk (1-5):** 1
- **Depends on:** T-182 (the parking stock), T-191 (the tailgate-lot flats —
  the painter reused), T-205 (the north/east strips)
- **Refs:** the 2026-12-04 QA pass · before / after —
  [`parking-lot-asphalt-before-after.jpg`](../references/qa-2026-12-04/parking-lot-asphalt-before-after.jpg)
  · the finding —
  [`east-edge-lot-from-air.jpg`](../references/qa-2026-12-04/east-edge-lot-from-air.jpg),
  [`roofs-cyride.jpg`](../references/qa-2026-12-04/roofs-cyride.jpg)

## What the player sees

Before: rows of multi-coloured parked cars standing on open grass — on every
dressed lot outside the Iowa State Center, clearest at the far east edge
where the lot ran to the world's edge.

Now: every lot that stages cars is one asphalt surface, and at the east edge
the surface and its cars end together in a straight cut where the world's
bake does.

Reproduce (pilot, never `--sound`): `{"dev":"teleport","x":3500,"y":70,"z":540,"yaw_deg":180}`
and `{"dev":"teleport","x":3500,"y":14,"z":560,"yaw_deg":180}`
(the ticket's original repros); the cut, from inside the core looking east:
`{"dev":"teleport","x":3380,"y":40,"z":615,"yaw_deg":270}`; the CyRide yard:
`{"dev":"teleport","x":1272,"y":22,"z":-634,"yaw_deg":147.4}`.

## What it was (verified at pickup)

- **No bake family painted a parking lot.** Asphalt existed only as street
  ribbons and as the T-191 runtime flats for the 18 tailgate lots.
- **The cars still came.** `AmesParking._dress_lots()` dresses the tailgate
  zone, the Campustown window, lots of ≥ `LOT_BIG_AREA` and (T-241) the lots
  beside a named bus depot — but only the tailgate lots were ever paved.
- **Measured on the built world** (a headless probe, 2026-12-06): 106
  dressed lots. The core box — the bake's own footprint, read off the pack's
  `core_bbox_wsen` — runs x −731.9 … 3568.5 and z −6133.5 … 2197.0 in
  pack-local metres. **Two** dressed lots cross it, both on the east edge;
  **123 kept stalls and 21 gap slots** stood outside it. Seven dressed lots
  keep no stall at all after the guards. Lot polygons run 4–77 vertices.

## What landed (2026-12-06)

The ticket's default: paint every dressed lot at runtime, no bake.

1. **The core box as data** (`AmesDataPack.core_rect()`,
   `scripts/ames_data_pack.gd`): the pack's `core_bbox_wsen` through the one
   transform, pack-local metres. `Rect2()` when the pack is missing, and
   callers then skip the clip.
2. **Stalls stop at the edge** (`scripts/ames_parking.gd`,
   `_guarded_stall()`): the core box is the guard chain's first check. The
   bus row rides the same chain at nine points, so buses take the cut too.
   8,862 kept stalls → **8,739**; gap slots → 1,409; the 12 buses unchanged.
3. **One flat family for every dressed lot** (`scripts/ames_world.gd`,
   `_build_lot_asphalt()`): all 106 lots in ONE vertex-colored mesh,
   `ParkingLots/LotFlats`, at the tailgate flats' own level (`LOT_FLAT_Y`
   0.03), in the T-191 painter (`_build_lot_flats`). 1,002 triangles,
   333,650 m².
4. **The clip**: a lot whose polygon leaves the core box is cut to it
   (`Geometry2D.intersect_polygons`), and only that lot meets the clipper.
   Every other lot rides its polygon raw, because the clipper drops
   collinear vertices — a probe took the tailgate count from 396 to 394 by
   passing every lot through it. So T-191's 396 tailgate triangles are
   what they were, triangle for triangle.
5. **The flats left `StadiumLots`.** That family keeps the tailgate lots'
   markings and the T-208 dress; the flats live under the new root
   `ParkingLots`. T-191's ticket carries the note.
6. **Records** for the gate: `lot_flat_tris` now counts every lot (396 →
   1,002), plus `lot_flat_lots` (106) and `lot_flat_clipped` (2) in the ring
   report.

Deviations from the ticket's proposal, recorded: it said "one MultiMesh
family" — a MultiMesh repeats one mesh and these are a hundred different
polygons, so the family is one ArrayMesh; and the proposal clipped stalls to
`x < 3569` only — the guard uses the whole core box, since nothing outside
any edge was ever painted (in practice only the east edge has lots).

Rules kept: undressed lots stay lawn (the proposal's default); visual-only
dressing — no colliders (collision is T-243); no bake change.

## Record

**Gate runs (2026-12-06):**

- **Red-before, on the final leg** (the asphalt builder stood down, the
  stall clip live, the pins not yet re-pinned; the world file restored
  byte-exactly, md5-checked, before the green): **175 passes + 4 failures —
  179 results**, exit 1, zero script errors.
  - `parking_lot_asphalt`: "no asphalt family (parking=true root=false
    flats=false) — the dressed lots stand on grass"
  - `ames_parking_census`: `dress=false` — 8,739 kept stalls against the
    old pin of 8,862
  - `r5_cutover_ledger`: "report parking_dressed=8739 want 8862 — a ring
    moved, re-pin; report lot_flat_tris=0 want 396 — a ring moved, re-pin;
    ring root 'ParkingLots' missing on the default boot"
  - `r3_cutover_swap_set`: "R3 non-slot hero T-191: the tailgate lot dress
    never built" — the builder standing down, not a moved pin; green again
    with it on.
- **Green**: **179 / 179** — 179 results for 179 scenarios, the suite one
  scenario larger — exit 0, zero script errors. The leg's own line:
  `lots=106 clipped=2 tris=1002 tailgate=396 area=333650/333650 stalls=8739
  gaps=1409 buses=12 east_stalls=612 off_paint=0 outside=0`. The bake render
  audit did not move (2,072 MultiMeshes / 63,726 instances / 10,529,688 B,
  838 cruise and 80 hover draws against the 1,800 pose budget) — the flats
  are runtime dress, outside the bake metric, and they are still one mesh.
  The density leg's windows 553.2 / 573.8 / 584.0 ms against the 750 ms
  budget (median 573.8, 42,436 nodes).
- **Gate 1**: import exit 0 (one accepted "resources still in use at exit"
  line), boot exit 0, zero script errors.
- **Gate 2**: `AUTOPLAY DONE ok=true` at 141 fps, zero script errors.

**The pins re-pinned in the same change-set**, each seen red first:
`ames_parking_census` (8,862 → 8,739), the ring report's `parking_dressed`
and `lot_flat_tris` plus the two new keys, `RING_ROOTS` (+ `ParkingLots`).
Two legs were re-pointed, not re-pinned: `stadium_complex_dims` loses the
flats' recount and colour law to the new leg and now asserts `StadiumLots`
carries no `LotFlats`; `tailgate_dressing_pins` drops `LotFlats` from its
family list.

**Evidence:** two hidden pilot sessions — before, after — the same script,
five poses each; the sheet pairs four of them (the east lot from 70 m, the
cut from inside the core, the lot at 14 m, the CyRide yard).

**Not done, and what the owner should know:**

- **Seven dressed lots keep no stall** that survived the guards, and are
  paved anyway — they are dressed lots, and an empty paved lot is the
  honest read. They are also why "no car stands on grass" and "every lot is
  painted" are two different checks in the leg.
- **The stall lines stay tailgate-only.** The 88 other lots are plain
  asphalt — no white markings. Not in this ticket; a possible follow-up.
- **The lot tone is darker than the streets** (`#56585C` against the lighter
  ribbon grey). That is how the tailgate lots already read; it now applies
  town-wide.
- **The east lot's cut is the bake's boundary.** Beyond it is the bare
  plate — the world-edge seam is T-244's.
- The flats carry no collision (T-243).

**The entry-hardware floor (the gate box, 2026-12-06, on `a2fb5e0`):** Gate 1
PASS; Gate 1b **179 / 179** (`checks=179`, zero script errors in either log,
and the leg's own line identical to the local run — `off_paint=0
outside=0`); the density leg's windows 526.1 / 538.5 / 540.2 ms against the
750 ms budget (median 538.5, 42,436 nodes); Gate 2 `ok=true` at **31 fps**
against the floor of 30. `GATE-BOX RESULT: PASS`.

## Acceptance criteria

- [x] Every lot that stages cars shows an asphalt surface under the stalls
      at the default boot; no car stands on grass — all 8,739 kept stalls,
      1,409 gap slots and 12 buses stand inside a triangle of the mesh
- [x] The east-edge lot's surface ends inside the core box and its stalls do
      too — it clips to x 3568.5 and keeps 612 of its 718 stalls; no stall,
      gap slot, bus or mesh vertex stands outside the box
- [x] One instanced flat family for all lots — one ArrayMesh, 1,002
      triangles; the render-budget rows re-measured and unchanged
- [x] A Gate 1b leg: dressed lots ⊆ painted lots (read off the world tree)
      — `parking_lot_asphalt`, red before, green after
- [x] Full Gate 1b green — 179 results for 179 scenarios, zero script errors
- [x] The T-215 entry-hardware floor on the pushed commit — Gate 1b 179 / 179
      at a 539 ms density median, Gate 2 at 31 fps (the Record)
- [ ] Gate 3 (owner): the east-edge teleports above and one look at the CyRide
      lot

## Verification

Gate 1b — the `parking_lot_asphalt` row (VERIFICATION.md), the re-pinned
`ames_parking_census` and `r5_cutover_ledger` rows, and the two re-pointed
legs (`stadium_complex_dims`, `tailgate_dressing_pins`). Gate 3 — the line
above. Pilot repro: the teleports under *What the player sees*.

## Related

T-241 (CyRide's lot was also undressed), T-243 (the cars' collision), T-244
(the world edge right beside this lot), T-191 (the painter and the family
the flats left).
