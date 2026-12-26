# T-308 — Every parked car drives off half a second into a run

- **Status:** proposed · **Category:** gameplay · **Value (1-5):** 4 · **Risk (1-5):** 3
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

- [ ] After a scan, and along a flight across town, parked cars still number `target_parked`
- [ ] Parked visitor cars keep or regain their tailgate bread
- [ ] The scan stays within its cost on the box (T-252), and Gate 2 holds its frame rate
- [ ] Owner playtest: do the streets feel busy enough?
