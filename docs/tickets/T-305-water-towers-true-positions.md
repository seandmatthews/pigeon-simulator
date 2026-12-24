# T-305 — The city's water towers stand where they really are

- **Status:** done · **Category:** visual-design · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-193
- **Refs:** owner 2026-12-24 ("check that the current ames matches the real world ames"); `scripts/ames_baker.gd` `CITY_TANK_NORTH_POS`

## Why

T-175 placed the two city tanks by guess, because OSM maps neither. Public-domain USGS aerials show
both, and neither guess was near a real tower: they were 3.2 km and 4.2 km off.

## What

- The north tank moves to Bloomington Road, (566, -3801), from (2600, -1280).
- The other moves to State Avenue at the south-west edge, (-669, 1315), from (3480, 620). Its id says
  `southwest` now, and its painted diamond faces east, toward town.
- The shape and size are unchanged. The aerials show bulbs about 24 m across; ours are 20 m. Their
  height could not be measured from the aerials.

## Acceptance criteria

- [x] Both tanks are baked at the recorded positions, off every road and building (Gate 1b `ames_placeholder_dims`, `civic_tanks_dims`)
- [x] Gates 1, 1b and 2 green on the box

## Record

2026-12-24: four tiles rebaked, every count unchanged. Gate 2 ran at 58 fps. The full sim passed but for
four scenarios, which then passed on their own after their pins were corrected: `civic_tanks_dims` named the
old tiles, and `ames_world_render_budget`, `r3_cutover_swap_set` and `r5_cutover_ledger` had not been told
about T-302's kit landmarks. The last three now leave out whatever a kit landmark replaces, and
`r3_cutover_swap_set` works out its counts from its own table instead of fixed totals of 94 and 16.
