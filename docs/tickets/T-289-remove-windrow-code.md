# T-289 — Remove the retired city's leftover code

- **Status:** proposed · **Category:** code-optimization · **Value (1-5):** 3 · **Risk (1-5):** 2
- **Depends on:** T-281
- **Refs:** adversarial review 2026-12-23 · T-177 · `scripts/city.gd`, `scripts/elder.gd`, `scripts/band_spawner.gd`, `scripts/car_spawner.gd`, `scripts/tourist_spawner.gd`

## Why

The procedural city was retired in November, but its code still runs beside the new one. The
game even loads the old scene at boot, only to swap it out. Elder migration, block loops and
grid routes can't be reached in Ames, because there are no block centers. The dead branches
hide real bugs: T-281's empty town comes from one that quietly returns.

## What

1. Load `ames_world.tscn` directly from `main.tscn`.
2. Reduce `city.gd` to the interface that gameplay reads, and delete the generator.
3. Delete grid-only branches in the spawners and `car.gd`, and the elders' migration.
4. Delete the tests and accepted settings that only served the old city.

## Acceptance criteria

- [ ] No reference to `block_centers`, `sidewalk_loop` or elder migration remains in `scripts/`
- [ ] The old city scene is never loaded at boot
- [ ] Lines removed are recorded here
- [ ] Gates 1, 1b and 2 pass, and boot is no slower

## Verification

A code search for the names above, and all gates.
