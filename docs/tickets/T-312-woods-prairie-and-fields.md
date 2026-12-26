# T-312 — Woods, prairie and farm fields stand where they are mapped

- **Status:** doing · **Category:** visual-design · **Value (1-5):** 5 · **Risk (1-5):** 4
- **Depends on:** T-311
- **Refs:** T-302 (city-wide audit, 2026-12-26, sections 7, 8, 9 and 16)

## Why

Ames sits in belts of woodland along Ioway Creek, Squaw Creek and the South Skunk River, with farm fields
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

- [ ] Shots of Brookside Park, the Skunk River, Ada Hayden and the town from the south show the woods and fields
- [ ] Every wooded patch comes from a mapped polygon, and none covers a road, building, lot or water (Gate 1b)
- [ ] Startup, draw calls, memory and frame rate stay inside the ledger's budgets
- [ ] The bird can land on the canopy or passes through it cleanly: it never sticks
- [ ] Gates 1, 1b and 2 green on the box
