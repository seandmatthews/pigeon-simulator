# T-308 — Every parked car drives off half a second into a run

- **Status:** doing · **Category:** gameplay · **Value (1-5):** 4 · **Risk (1-5):** 3
- **Depends on:** —
- **Refs:** `CarSpawner._recycle_far_graph` · T-114 (tailgate bread) · T-178 · T-302 (found there)

## Why

The recycle scan sends every car more than 160 m from the bird onto a fresh driving route, parked
or not. The nearest parking to the spawn is farther than that, so the first scan empties it:

- 12 parked cars become 0, and none comes back until the next restart.
- The visitors' tailgate bread (five crumbs at the shipped seed) goes with them, so nobody can steal it.
- 26 cars drive, where the design says 14 drive and 12 park.

Measured on the box: 0 parked cars at spawn and at four stops 420 m apart along Lincoln Way. The scan
is the same on `ames/campaign`.

## What

1. A far parked car takes a free, unseen parking place near the bird, or stays where it is.
2. Judge the traffic again: streets will hold about half as many moving cars as they do today. The
   owner has only ever seen 26, so this may need a higher `target_moving`.

## Acceptance criteria

- [x] After a scan, and along a flight across town, parked cars still number `target_parked`
- [x] Parked visitor cars keep or regain their tailgate bread
- [x] The scan stays within its cost on the box (T-252), and Gate 2 holds its frame rate
- [ ] Owner playtest: do the streets feel busy enough?

## Evidence (2026-12-26)

- `_repark_far` moves far parked cars to free, unseen lot stalls and curbs 60 to 140 m from the pigeon, looking up
  to 60 m ahead of its flight. A car with no place to go stays parked. Moving 12 cars at once took 1.6 to 2.8 ms.
- `parked_cars_stay_parked` hops from Welch to campus, downtown and South Duff: 12 parked and 14 moving at each,
  all 12 near the pigeon, five visitors with their bread, no shared places. The full suite passes.
- The owner chose the fix knowing moving cars fall from 26 to 14 (2026-12-26). What a flight at 13 m/s sees ahead
  within 120 m, one run per count:

| Moving cars | Lincoln Way | Campus | Downtown | South Duff | Old Town |
| ----------- | ----------- | ------ | -------- | ---------- | -------- |
| 14 | 4.2 (0 %) | 2.6 (39 %) | 0.8 (58 %) | 3.2 (30 %) | 0.8 (34 %) |
| 20 | 7.2 (0 %) | 3.0 (39 %) | 3.2 (34 %) | 3.7 (26 %) | 1.6 (30 %) |
| 26 | 8.8 (0 %) | 4.9 (36 %) | 4.2 (34 %) | 5.8 (8 %) | 2.1 (10 %) |

  Average moving cars in view, and the share of views with none.
- The gate passed on `0415007`: 217 checks, 58 fps on Gate 2.
- With 26 moving and 12 parked, `density_cpu_budget` measured 386 ms per 100 frames against its 750 budget.
- **The owner chose 26 moving cars (2026-12-26).** `target_moving` is 26 again on purpose: T-128 set 14, but the
  parked cars driving off had kept 26 on the road. `density_cpu_budget` reads 415 ms with 26 moving and 12 parked.
- `ames_traffic_density` now states its bars as shares of the fleet. The arterial, primary and downtown shares are
  the old ones. The residential one is wider: 10 of 42 cars before, now under a third, since 22 of 78 land there.
