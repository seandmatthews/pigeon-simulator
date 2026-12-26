# T-309 — US 30 and the Duff interchange

- **Status:** done · **Category:** visual-design · **Value (1-5):** 5 · **Risk (1-5):** 3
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

- [x] The shots `us30_duff` and one from above show the highway, both bridges and the loop
- [x] Every line comes from OSM; estimated heights and widths are marked as estimates in the generator
- [x] A sim scenario checks the position, the clearance over Duff, and landing on the deck
- [x] The traffic graph's run count does not change
- [x] Gates 1, 1b and 2 green on the box

## Evidence (2026-12-26)

- `AmesHighway` builds the pack's `highway` layer at boot. Shots `us30_duff` and `us30_duff_air` were
  viewed: divided roadways, the bridge pair over Duff, the loop and its grove all read.
- `us30_duff_interchange` passes: deck top 6.70 m, underside 6.08 m, 12 sweeps along Duff with no hit,
  83 trees, 2,044 traffic runs as before.
- Building it took 243 ms on the box at first and 167 ms after longer pieces on straight roadway.
- The full suite passes on the merged branch. The deck pair is 2 of 6 bridges; the others are the creek
  and river crossings.
- Official gates on `2a721b8`: all pass, 215 checks, 58 fps.
- Not tested: the web build.
