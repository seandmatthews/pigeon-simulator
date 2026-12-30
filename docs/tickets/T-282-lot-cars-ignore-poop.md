# T-282 — Thousands of parked cars ignore being pooped on

- **Status:** done (owner look in PLAYTEST.md) · **Category:** gameplay · **Value (1-5):** 5 · **Risk (1-5):** 3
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

- [x] A drop on any visible parked car gives a splat, a honk and points
- [x] The reticle names its class before the drop, and the readout matches
- [x] Hitting 50 different lot cars in one run causes no visible hitch and stays inside the CPU budget
- [x] No lot can be farmed past the limits set in T-283 (a lot car already hit pays no more favor; the combo cap is in; a repeat hit still pays *points*, for lot cars as for every car, until the rest of T-283)

## Verification

A Gate 1b scenario drops on scenery cars in three lots; a pilot run at the stadium.

## What landed (2026-12-29)

- `AmesLotCars` draws the 12,639 stalls as one low-poly car per stall, in the traffic car's
  outline, replacing the two boxes. 40% visitors, 5% superfans, the rest locals, fixed per stall.
- The drop asks the world which lot car it meets, as it does for swans. That car becomes a real
  parked `Car` and takes the ordinary hit. At most 24 stand at once; they turn back into
  scenery 90 m from the bird and stay spent for the run.
- The reticle names the class, in a neutral colour once the hit would move no favor.
- **Favor limit, confirmed by the owner 2026-12-30:** two visitor cars per lot pay favor per run
  (`Game.lot_visitor_payouts`); the rest only score. Locals and superfans always cost favor.
- The ×10 combo cap agreed in T-283 went in with this (owner confirmed 2026-12-30), since a full lot would otherwise pay
  without end. The HUD shows "(max)".

Requirements that changed, with their checks: the `LotCabins` family is gone (one mesh per car);
the lot colliders follow the new, lower outline; `highscore_save_throttled` totals 15,500, not
21,000, under the cap; the pace leg of `ames_economy_pins` allows a stray drop to pay for a lot
neighbour.

## Evidence

- Gate 1b scenario `lot_cars_take_hits`: real drops in three lots, then 50 cars in one lot.
  A hit costs 1.5–2.1 ms median, 4.0 ms worst (basement box). It fails with the hit test off.
- Pilot at the stadium lot: the drop gave "Civilian car +30" and favor −2.
- Not measured on a phone or in a browser.
