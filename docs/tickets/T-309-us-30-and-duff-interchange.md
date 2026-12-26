# T-309 — US 30 and the Duff interchange

- **Status:** doing · **Category:** visual-design · **Value (1-5):** 5 · **Risk (1-5):** 3
- **Depends on:** T-303
- **Refs:** T-302 (city-wide audit, 2026-12-26) · `build_streets` in `tools/ames_distill.py`

## Why

About 4 km of divided highway crosses the south of the map and the game leaves it out. `build_streets`
skips any road without a name, and OSM gives US 30 only a number. The ramps are left out by class. Today
Duff Avenue runs south through empty grass and stops.

## What

1. Both roadways, the median, the ramps and the loop with its trees, on their OSM lines.
2. Duff passes under two bridges. The creek and river crossings inside the map get bridges too.
3. Scenery only: the highway carries no traffic and stays out of the traffic graph. The street census,
   the car fleet and the pedestrians do not change.
4. The bird can land on it, and no car on Duff touches the bridges.

## Acceptance criteria

- [ ] The shots `us30_duff` and one from above show the highway, both bridges and the loop
- [ ] Every line comes from OSM; estimated heights and widths are marked as estimates in the generator
- [ ] A sim scenario checks the position, the clearance over Duff, and landing on the deck
- [ ] The traffic graph's run count does not change
- [ ] Gates 1, 1b and 2 green on the box
