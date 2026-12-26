# T-311 — No tree stands in a road

- **Status:** proposed · **Category:** visual-design · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-309 (same generator and data)
- **Refs:** T-302 (blind landmark test, 2026-12-26) · T-304 (the generated street trees keep clear)

## Why

193 of the 6,753 mapped trees stand inside a drawn road: 83 on Stange Road, 30 on Lincoln Way, 20 on
Bissell Road and 19 on Union Drive. The trees are where OSM has them, but our roads are drawn wider than
the real ones. Cars drive through the trunks, and a tree fills a lane in the Campustown view.

## What

The generator moves each such tree straight out to the verge, a metre past the road's edge. A tree with
no clear spot there, such as one in a narrow median, is dropped and counted.

## Acceptance criteria

- [ ] No tree in any layer stands inside a drawn road (Gate 1b)
- [ ] No moved tree stands in a building, water or another road
- [ ] The generator reports how many trees it moved and dropped
- [ ] Gates 1, 1b and 2 green on the box
