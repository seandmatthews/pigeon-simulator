# T-282 — Thousands of parked cars ignore being pooped on

- **Status:** proposed · **Category:** gameplay · **Value (1-5):** 5 · **Risk (1-5):** 3
- **Depends on:** T-182, T-208
- **Refs:** adversarial review 2026-12-23 · [stadium lot](../references/review-2026-12-23/stadium-lot-scenery-cars.jpg) · `scripts/ames_parking.gd` · `scripts/car_spawner.gd` `park_spots_near`

## Why

The lots hold 8,739 dressed parking stalls whose cars are scenery, against 26 real cars in
the whole town. They look the same. A player who finds the stadium lot, the best target in
the game, hits car after car and gets nothing: no honk, no points, no sign of why. It looks
broken. The tailgate tents beside them have no people either.

## What

Make a hit on a scenery car count. Suggested approach: when a drop lands on one, swap that
instance for a real car at the same spot and colour and run the normal splat, then keep it
in a small pool. That adds cost only for cars actually hit. Give scenery cars the same
visitor/local colours as real ones so the reticle can name them.

Decide favor together with T-283 and T-284: thousands of paying cars would make winning trivial.

## Acceptance criteria

- [ ] A drop on any visible parked car gives a splat, a honk and points
- [ ] The reticle names its class before the drop, and the readout matches
- [ ] Hitting 50 different lot cars in one run causes no visible hitch and stays inside the CPU budget
- [ ] No lot can be farmed past the limits set in T-283

## Verification

A Gate 1b scenario drops on scenery cars in three lots; a pilot run at the stadium.
