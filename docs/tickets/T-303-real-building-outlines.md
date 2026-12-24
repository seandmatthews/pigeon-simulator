# T-303 — Buildings have their real outlines, turns and heights

- **Status:** done · **Category:** visual-design · **Value (1-5):** 5 · **Risk (1-5):** 3
- **Depends on:** T-206, T-280
- **Refs:** owner 2026-12-24 ("I want to make sure that the look and feel matches Ames"); `tools/ames_distill.py`, `tools/ames_building_facts.csv`, `scripts/ames_baker.gd`, `scripts/ames_world.gd`

## Why

Every building was one box the size of its north-aligned bounding box. An L-shaped house became a
square one, a diagonal one doubled in size, and courtyards were solid. Heights were a guess of 10 m a
storey for 500 named buildings, so Ross Hall stood 70 m tall and Catt Hall 40 m. No row of
houses or campus block looked like the real one.

## What

- The distiller turns each OSM outline into a turn (`yaw`) and up to a dozen rectangles (`parts`). The
  baker and the world draw, collide, shade and roof each rectangle. A house with wings has a gable on each.
- `tools/ames_building_facts.csv` holds storeys, height, colours, roof and window style for 512 named
  buildings, with a source for each. A row marked `guess` never replaces a height OSM maps.
- The 10 m-a-storey heights are gone.
- Houses of up to three storeys stand on 3 m floors, so a two-storey house has 6.4 m walls, not 8 m.
- Cornice and parapet slabs stop just under the wall top. They used to cover the roof they edge.
- Downtown's flat roofs are mostly dark, as on the aerials.
- Three long stretches of College Creek that run in a pipe (59, 190 and 234 m) are no longer drawn as open water.

## Acceptance criteria

- [x] Outline area error: median 10 % or less over all buildings, 5 % or less over named ones (distiller's own report)
- [x] Collision, standing heights, occluders and roof crumbs follow the drawn walls (`survival_boot_speedup`, `ames_world_render_budget`)
- [x] Draw budget stays under 2,100 MultiMesh nodes
- [x] Gates 1, 1b and 2 green on the box (working tree, not a pushed ref; see Record)
- [ ] Every fact row is sourced. **Not met, and unproven where it matters:** 356 of 512 rows are guesses from a building's type and age

## Record

2026-12-24. 10,783 buildings; median outline error 6.0 %, named 2.9 %; 3,911 turned, 2,506 with wings.

Counts that moved because the walls moved, re-pinned in `tests/sim_test.gd`:

| What | Before | Now | Why |
| ---- | ------ | --- | --- |
| Roof prisms | 8,921 | 12,870 | one gable per wing |
| Trim boxes | 7,465 | 8,201 | one slab per wing |
| Parked cars on lots | 8,739 | 8,963 | bounding boxes used to cover their stalls |
| Tailgate tents / RVs / tables | 191 / 47 / 107 | 193 / 48 / 109 | the same |
| Ground crumb spots | 31,415 | 31,523 | the same |
| MultiMesh nodes | 2,092 | 2,065 | fewer parapet families |
| Instances | 65,426 | 78,251 | one per wing |

`ribbon_joint_miter` checked a creek joint inside a piped stretch. It now checks one at (732.63, -306.38).
`ames_filler_variants` counts roofs and trim per part, worked out from the baked outline.

Gates, on the working tree: Gate 1 clean; Gate 2 `ok=true` at 58 fps. Gate 1b ran as six slices side by side. Two
scenarios failed there and passed otherwise: `parking_boot_speedup` measures wall time and passed alone on the
idle box; `dead_scenario_gate` starts a second harness that inherits the slice filter, and passed in the full
unsliced run. `box.py gate` needs a pushed ref and has not been run.
