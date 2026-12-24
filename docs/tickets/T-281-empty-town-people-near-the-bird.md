# T-281 — Most of the town is empty: 24 people in 42 square kilometres

- **Status:** proposed · **Category:** gameplay · **Value (1-5):** 5 · **Risk (1-5):** 3
- **Depends on:** T-181, T-267
- **Refs:** adversarial review 2026-12-23 · `scripts/tourist_spawner.gd` `_populate_zones`, `_recycle_far` · `scripts/ames_ped_zones.gd`

## Why

The core is 4.89 × 8.54 km and holds 24 pedestrians. They are pinned to five zones and never
follow the bird: `_recycle_far` still looks for the retired city's block grid, finds nothing
and returns. Distance to the nearest person, measured 2026-12-23:

| Downtown | Spawn | S Duff | Stadium | Reiman Gardens | Ada Hayden |
| - | - | - | - | - | - |
| 38 m | 289 m | 1,250 m | 1,382 m | 1,828 m | 4,397 m |

The targets of the game are absent from most of it, including its own spawn point.

## What

1. Keep the five zones as the busy places.
2. Add a small roaming group that recycles to sidewalks and paths near the bird, out of
   sight, the way traffic already does. Keep the total the CPU budget allows (T-267 made
   each person much cheaper).
3. Weight by place: more people at the stadium lots and campus, few in quiet neighborhoods.
4. Put something to hit within sight of the spawn.

## Acceptance criteria

- [ ] Hovering 10 s over spawn, S Duff, the stadium, Reiman and a north neighborhood, at least 4 people are within 150 m each time
- [ ] A person is visible from the spawn camera without turning
- [ ] Nobody appears or vanishes on screen, or stands in water, a building or a road
- [ ] The visitor/local mix near the bird keeps its intended shares, and fresh visitors arrive so favor stays earnable (T-284)
- [ ] `density_cpu_budget` and Gate 2 stay green

## Verification

A Gate 1b scenario visits those places; a pilot run looks at them.
