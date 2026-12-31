# T-356 — Trees grow through the Fisher Theater and other landmarks

- **Status:** done · **Category:** visual-design · **Value (1-5):** 3 · **Risk (1-5):** 2
- **Depends on:** T-207 (mapped trees), T-311 (trees off the streets)
- **Refs:** `tools/ames_distill.py` (`clear_trees`), `tools/bake_landmark_footprints.gd`,
  `tools/ames_landmark_footprints.json`, `LandmarkKit.trunk_blockers()`

## Why

The owner saw trees growing through the Fisher Theater. The trees stand where OpenStreetMap has them,
but the landmarks are drawn from photographs and do not match its outlines to the metre. 59 mapped
trees stood inside a landmark (Parks Library 15, Stephens 9, Fisher 3) and 3 inside other buildings.

## What

- The game's own landmark code writes the ground plan of its walls to a file, and the distiller reads it.
- A mapped tree inside a building, or closer to a landmark than its crown reaches (4.5 m), moves to
  the nearest clear spot. None is dropped.
- 390 trees moved, half of them 3 m or less, the farthest 25.8 m.

## Acceptance criteria

- [x] No tree of any layer stands inside a landmark's walls or another building's drawn blocks
      (`no_tree_in_a_building`; the same check finds 62 on the old map)
- [x] No tree is lost, and none lands on a street, in water or in a lot (`ames_tree_canopy`,
      `no_tree_in_a_road`, and the distiller's own keep-outs)
- [x] Seen in the town: Fisher Theater, Gerdin and Parks Library, before and after

## Evidence

- `python tests/tools/landmark_shots.py fisher gerdin parks_lib`: a crown went through Fisher's west
  tower before and the walls are clear now.
- Three moved trees crossed into a boulevard district and changed species, so the pinned mix is
  5022 oak and 3754 boulevard (was 5025 and 3751).
- Not covered: crowns that brush ordinary houses. Those houses are drawn on OSM's own outlines.
