# T-311 — No tree stands in a road

- **Status:** done · **Category:** visual-design · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-309 (same generator and data)
- **Refs:** T-302 (blind landmark test, 2026-12-26) · T-304 (the generated street trees keep clear)

## Why

232 of the 6,753 mapped trees stand inside a drawn road: 84 on Stange Road, 31 on Lincoln Way, 25 on
Union Drive and 22 on Bissell Road. The trees are where OSM has them, but our roads are drawn wider than
the real ones. Cars drive through the trunks, and a tree fills a lane in the Campustown view.

## What

The generator moves each such tree to the nearest clear spot, at least a metre past the road's edge. None
is dropped: the bake seeds each tree's shape from its place in the list, so a gap would reshape every tree
after it.

## Acceptance criteria

- [x] No tree in any layer stands inside a drawn road (Gate 1b)
- [x] No moved tree stands in a building, water or another road
- [x] The generator reports how many trees it moved and dropped
- [x] Gates 1, 1b and 2 green on the box

## Evidence (2026-12-26)

- The generator moved 232 trees and dropped none. Half moved 2.5 m or less; the farthest went 22 m. The long
  moves are median trees on Stange Road and Lincoln Way, whose drawn roads leave no median: they line the verge.
- `no_tree_in_a_road` checks 8,974 trees in all four layers: none stands on drawn asphalt.
- A separate check of the 232 new spots found none in a building's box, in water or in a parking lot.
- Three trees changed kind with their district (oak 5,025, boulevard 3,751, shore 115). Two fewer tree meshes and
  two fewer cruise draws. Six road views were looked at and the lanes are clear.
- Official gates on `ab95841`: all pass, 216 checks, 58 fps.
