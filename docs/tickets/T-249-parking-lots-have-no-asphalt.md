# T-249 — Parking lots have no asphalt: cars stand on grass (the east-edge lot, CyRide, every residential lot)

- **Status:** proposed · **Category:** worldbuilding · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 3 · **Risk (1-5):** 1
- **Depends on:** T-182 (the parking stock), T-191 (the tailgate-lot flats —
  the painter to reuse), T-205 (the north/east strips)
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`east-edge-lot-from-air.jpg`](../references/qa-2026-12-04/east-edge-lot-from-air.jpg),
  [`east-edge-lot-low.jpg`](../references/qa-2026-12-04/east-edge-lot-low.jpg),
  [`roofs-cyride.jpg`](../references/qa-2026-12-04/roofs-cyride.jpg)

## What the player sees

Rows of multi-coloured parked cars standing on open grass. Clearest at the far
east edge (≈ x 3450–3560, z 550–680), beside the east water tower, where the
lot ends at the world's edge; the same thing at the CyRide depot and on every
dressed lot outside downtown and Campustown.

Reproduce: `{"dev":"teleport","x":3500,"y":70,"z":540,"yaw_deg":180}` and
`{"dev":"teleport","x":3500,"y":14,"z":560,"yaw_deg":180}`.

## Why it happens (verified)

- **No bake family paints a parking lot.** The bake's flat families
  (`FAMILY_KEYS`, `scripts/ames_baker.gd:107-112`) hold street ribbons,
  creek/trail/shore bands, lane dashes and ground cells — nothing for lot
  surfaces. Asphalt exists only as street `ribbons` and as the T-191
  **runtime** tailgate-lot flats (`_build_tailgate_lots()`,
  `scripts/ames_world.gd:5022`; `LOT_ASPHALT #56585C`, `:4440`), whose census
  window is lat < 42.0225, lon −93.6445…−93.6260 (`scripts/ames_parking.gd:93-95`).
- **Ground cells skip residential land.** `ground_quads` are 32 m cells
  painted only where `_district_of() != "residential"`
  (`scripts/ames_baker.gd:1006-1045`, `:1210-1224`); residential cells are
  skipped so the lawn plate shows. The east lot is 159–253 m from the nearest
  "Duff" point and ≥ 525 m from Lincoln Way → residential → no cell:
  `chunk_13_2.json` has 16 ground quads, none under this lot.
- **The cars still come.** `AmesParking._dress_lots()` dresses a lot when it
  is a tailgate lot, inside the Campustown window, or at least
  `LOT_BIG_AREA := 15000.0` m² (`scripts/ames_parking.gd:70`, test at
  `:293-298`). The east lot `way/196544343` is 27,805 m² → dressed; its three
  neighbours are not (`way/845202122` 6,788 m², `way/1496705100` 4,489 m²,
  `way/1108090167` 903 m² — none stage cars). The lot's polygon runs to
  x = 3650, past the core-box east edge (3569); stalls clip to the polygon and
  its guards only (`scripts/ames_parking.gd:341-405`), so some stand past the
  bake entirely.
- The T-193 placeholder `city_water_tank_east` (3480, 620) stands in the same
  lot — correct, it is the real tank site.

## Fix (proposed — defaults in brackets)

**Paint every dressed lot at runtime, no bake.** Extend the T-191 lot-flat
painter (or give `AmesParking` its own) so each lot that receives stalls gets
its polygon filled with a `LOT_ASPHALT`-family flat at the same height law as
the tailgate flats — one MultiMesh family, polygon → triangles (the
lawn/water-tri house style), `[#56585C]`, drawn wherever `parking.lots` has a
dressed entry. Leave undressed lots as lawn `[default]` (an empty grass lot
is honest for the small ones), or paint all `kind: "surface"` lots if the
owner prefers.

Two details to settle inside: stall rows should not run past the core-box edge
(`[clip stalls to x < 3569]`); and the flat must respect the T-220 bounds
invariant if it ever moves into the bake.

## Blast radius

- `ames_parking_census` (`tests/sim_test.gd:6358`) and
  `tailgate_dressing_pins` (`:10273`) if the painter is shared.
- `r5_cutover_ledger` (`tests/sim_test.gd:15967`): one MultiMesh family and
  its instances; `ames_world_render_budget` (inside the ceiling, re-measure).
- `ames_skeleton_palette` if the lot colour gets pinned there.
- The T-182 ticket's statement that lots are visual-only dressing (still true —
  collision is T-243).

## Acceptance criteria (proposed)

- [ ] Every lot that stages cars shows an asphalt surface under the stalls at
      the default boot; no car stands on grass
- [ ] The east-edge lot's surface ends inside the core box and its stalls do
      too
- [ ] One instanced flat family for all lots; the render-budget rows
      re-measured and under the ceilings
- [ ] A Gate 1b leg: dressed lots ⊆ painted lots (read off the world tree)
- [ ] Full Gate 1b green
- [ ] Gate 3 (owner): the east-edge teleports above and one look at the CyRide
      lot

## Verification (proposed)

Gate 1b — the rows above. Gate 3 — the line above.

## Related

T-241 (CyRide's lot is also undressed), T-243 (the cars' collision), T-244
(the world edge right beside this lot).
