# T-281 — Most of the town is empty: 24 people in 42 square kilometres

- **Status:** done (owner look in PLAYTEST.md) · **Category:** gameplay · **Value (1-5):** 5 · **Risk (1-5):** 3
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

- [x] Hovering 10 s over spawn, S Duff, the stadium, Reiman and a north neighborhood, at least 4 people are within 150 m each time
- [x] A person is visible from the spawn camera without turning
- [x] Nobody appears or vanishes on screen, or stands in water, a building or a road
- [x] The visitor/local mix near the bird keeps its intended shares, and fresh visitors arrive so favor stays earnable (T-284)
- [x] `density_cpu_budget` and Gate 2 stay green

## Verification

A Gate 1b scenario visits those places; a pilot run looks at them.

## What landed (2026-12-29)

- The five zones keep their 24 people. Ten roamers come on top and follow the bird
  (`TouristSpawner`, `AmesRoamPaths`): sidewalks, campus walks and stadium-lot aisles.
- Wanted within 130 m of the bird: 8 on campus, downtown, in Campustown and by the stadium
  lots, 5 elsewhere. In fast flight some are also put beyond drawing distance on the way ahead.
- Somebody moves only while unseen at both ends: outside the camera's view, behind a building,
  or too far to be drawn. A moved person counts as somebody new and can pay favor again.
- Four are placed in plain sight of the spawn.
- Far from any street there is still nobody; nobody would walk there.

## Evidence

- Gate 1b scenario `people_near_the_bird`, people within 150 m after 10 s: spawn 10, S Duff 5,
  stadium 8, Reiman Gardens 5, north side 5; 39% visitors; no jump on screen in 50 s.
- The first cut had 16 roamers and searched for spots in one go. Its gate passed at 53 fps, 33
  in the slowest second, so it was cut to 10, with the search spread over ticks (one draw:
  0.1 ms median, 2.1 ms worst).
- Frame rate, autoplay on the gate box, three alternating runs each, this build against
  `cd31bb9`: 56/57/57 fps against 58/58/58; slowest second 40/41/38 against 50/42/49.
  People and lot cars were not told apart reliably; the box was shared.
- Pilot, with the first cut: five people in the first view from the spawn. The scenario counts
  four with the final numbers.
- Not measured on a phone.
