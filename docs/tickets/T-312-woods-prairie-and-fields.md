# T-312 — Woods, prairie and farm fields stand where they are mapped

- **Status:** done · **Category:** visual-design · **Value (1-5):** 5 · **Risk (1-5):** 4
- **Depends on:** T-311
- **Refs:** T-302 (city-wide audit, 2026-12-26, sections 7, 8, 9 and 16)

## Why

Ames sits in belts of woodland along Ioway Creek and the South Skunk River, with farm fields
starting at the last street. The game draws all of it as one mown lawn, so Brookside Park and the river cannot
be recognized. The survey's OSM extract already maps 241 woods, 51 scrub areas, 126 farm fields, 32 grasslands
and 11 wetlands. The generator skips them.

## What

1. The generator adds a `landcover` layer to the pack from those polygons, clipped to the map, with their holes.
2. Woods are a closed canopy of low-poly crown clumps; scrub is lower and thinner. Nothing stands on a street,
   the highway, a trail, a railway, a building, a lot or open water.
3. Fields, grassland and wetland tint the ground: a patchwork of warm greens and tans, prairie at Ada Hayden.
4. Brookside's four ball diamonds show tan infields.

## Acceptance criteria

- [x] Shots of Brookside Park, the Skunk River, Ada Hayden and the town from the south show the woods and fields
- [x] Every wooded patch comes from a mapped polygon, and none covers a road, building, lot or water (Gate 1b)
- [x] Startup, draw calls, memory and frame rate stay inside the ledger's budgets
- [x] The bird can land on the canopy or passes through it cleanly: it never sticks
- [x] Gates 1, 1b and 2 green on the box

## Evidence (2026-12-26)

- 218 mapped patches become 7,657 crown clumps, tinted ground on 256 m tiles and Brookside's four infields
  (`tools/ames_distill.py` -> the pack's `landcover` layer -> `scripts/ames_landcover.gd`).
- Every outline is OSM's. The four infield centres are read off an aerial, good to about 2 m.
- `woods_where_mapped` (Gate 1b) holds each clump to its mapped wood or 22 m past it, off streets, rails, lots,
  lakes and solid things, and proves that every clump in the pack is drawn. A sphere the pigeon's size lands on
  the canopy and takes off again.
- Trunks are drawn but not solid; only the crowns are, and only to the bird.
- Field colours are a pattern, not a record of what grows where. Wood edges are ragged on purpose.
- Gate on `cfbb956`: PASS, 218 checks, 58 fps. Its flight stays near campus, so the woods were flown separately on
  the box: 60 fps over Brookside and the Skunk, high and low, with 340 to 690 draw calls (downtown 610 to 710).
- Not measured: the web build.
