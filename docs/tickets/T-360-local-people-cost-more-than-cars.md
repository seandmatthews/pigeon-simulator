# T-360 — Hitting a local costs more than hitting their car

- **Status:** done · **Category:** gameplay · **Value (1-5):** 2 · **Risk (1-5):** 1
- **Depends on:** T-114, T-357
- **Refs:** `scripts/game.gd` (favor exports), `docs/DESIGN.md` favor table

## Why

T-357 made a visitor pay more than a visitor's car. The costs still ran the other way: a local cost 1
favor and a local's car 2. The owner wants people to count for more there too.

## What

- A local costs 2 favor and a local's car 1. A superfan still costs 8, on foot or in a car.

## Acceptance criteria

- [x] A local costs more favor than a local's car (`ames_economy_pins`)
- [x] The popup, the HUD strip and the favor meter all show the new costs (`bad_hits_cost`)
