# T-241 — The CyRide depot lot is bare grass: no stalls, no buses

- **Status:** proposed · **Category:** worldbuilding · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 2 · **Risk (1-5):** 1
- **Depends on:** T-182 (the parking stock), T-208 (the static game-day
  dressing — the precedent for a static vehicle silhouette); the roof over it
  is T-231
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`roofs-cyride.jpg`](../references/qa-2026-12-04/roofs-cyride.jpg)

## What the player sees

Ames' bus depot is a building under a giant dark roof (T-231) standing on open
grass. No yard, no parked buses, no marked stalls — while cars drive through
on "Cyride Drive".

Reproduce: `{"dev":"teleport","x":1236,"y":70,"z":-480,"yaw_deg":180}`.

## Why it happens (verified)

The lot exists in the data; three gates keep it empty, and one thing is simply
missing.

- **The lot is in the pack.** Parking entry `way/840622999`, 3,197 m², centre
  (1264, −590) — 34 m from the depot (`way/183344075`, centroid
  (1236.2, −570.8), bbox 120 × 110 m).
- **Gate 1 — lot dressing.** `AmesParking._dress_lots()` dresses a lot only if
  it is a tailgate-zone lot, inside the Campustown window, or at least
  `LOT_BIG_AREA := 15000.0` square metres (`scripts/ames_parking.gd:70`,
  the test at `:293-298`): 3,197 m² fails all three.
- **Gate 2 — curb parking.** `CURB_DISTRICTS := ["downtown", "campustown"]`
  (`scripts/ames_parking.gd:47`); the district here is residential, so no curb
  run is marked and no fleet car stages at the depot.
- **No lot surface is painted anywhere.** The bake has no parking-asphalt
  family (`FAMILY_KEYS`, `scripts/ames_baker.gd:107`), so every lot in a
  residential district shows the lawn plate (same cause as T-249).
- **No bus archetype exists.** The dressing silhouette is the 1.9 × 1.45 × 4.4 m
  car (`DRESS_BODY_SIZE`, `scripts/ames_parking.gd:84`); nothing bus-sized is
  built anywhere.
- "Cyride Drive" (residential, 11 m) is in the street graph, so traffic runs
  through the yard while nothing parks in it.

## Fix (proposed — defaults in brackets)

1. **An adjacency rule in `_dress_lots()`:** dress a lot when an authored
   building whose name contains "CyRide" (or, more generally, an
   `amenity=bus_depot`-class POI if the pack grows one) lies within
   `[80 m]` of the lot's bbox. Runtime dressing — no bake change.
2. **A static bus row as a new dressing role**, in the T-208 static-dress
   style: a two-box silhouette `[12 × 2.5 × 3 m]` (body + a lighter window
   band), `[8–12 buses]` in CyRide's red-and-white-adjacent colours, one
   MultiMesh, no NPCs, nothing interactive. Stalls come from the same stall
   transforms the cars use.
3. **[Optional]** a dark "fleet" body-colour rule so the staged cars at a
   depot lot are not the visitor pastels.
4. Lot asphalt is T-249's job (the runtime lot-flat painter); do not add a
   bake family here.

## Blast radius

- `ames_parking_census` (`tests/sim_test.gd:6358`) — the dressed-lot count and
  the 8,798-stall pin move by this lot's stalls.
- `r5_cutover_ledger` (`tests/sim_test.gd:15967`: `parking_dressed 8798`, the
  MultiMesh / instance / buffer rows) — one new MultiMesh family for buses.
- `ames_world_render_budget` (draws +2 for the bus body and window families —
  inside the ceiling, re-measure).
- The T-182 and T-208 ticket tables; VERIFICATION.md rows above.
- If the buses get collision, that is T-243's pattern (flora layer, one body
  per region) — not this ticket.

## Acceptance criteria (proposed)

- [ ] The CyRide lot (`way/840622999`) is dressed at the default boot: stalls
      hold a static bus row plus the ordinary lot cars
- [ ] The bus silhouette is a two-box MultiMesh family with a pinned count;
      nothing ticks per frame
- [ ] The adjacency rule is data-driven (name/POI based), not a coordinate
      special case
- [ ] `ames_parking_census`, the r5 ledger and the render-budget rows re-pinned;
      full Gate 1b green
- [ ] Gate 3 (owner): one circuit of the depot — it reads as a bus yard

## Verification (proposed)

Gate 1b — the rows above. Gate 3 — the line above. Pilot repro: the teleport
at the top (never `--sound`).

## Related

T-231 (the roof), T-249 (lot asphalt), T-243 (prop collision).
