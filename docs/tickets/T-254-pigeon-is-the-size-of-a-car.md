# T-254 — The pigeon is the size of a car (and hovers 30 cm off the ground)

- **Status:** proposed · **Category:** player · **Ring:** owner finding
  2026-12-06 ("The pigeon is too large" … "it's the size of a car") ·
  **Value (1-5):** 5 · **Risk (1-5):** 4
- **Depends on:** T-229 (the swap that set the 2.23× instance scale), T-002
  (the chase camera), T-044 (the bird must read at cruise), T-003 (land, walk,
  take off), T-217 (the canopy is solid to the bird class)
- **Routing:** pipeline — the collider and the camera rig are flight feel, and
  a dozen gate bars re-derive.
- **Owner decision (2026-12-06):** **A — a real pigeon** ("Yes, let's go real
  pigeon"). The B and C rows stay in the table as the record of the options.
- **Refs:** [the evidence folder](../references/owner-findings-2026-12-06/research.md)
  (five shots, the probe's recorded output, the capture recipes) ·
  [Cornell Lab, All About Birds — Rock Pigeon](https://www.allaboutbirds.org/guide/Rock_Pigeon/id)
  (length 30–36 cm, wingspan 50–67 cm, 265–380 g) · `tests/tools/flight_probe.gd`
  (the `SIZED` and `FLOOR` lines)

## What happens (measured on the committed tree `ff5094b`)

The owner's words: "it's the size of a car". It is. The bird CPU-skinned
inside the real `player.tscn`, at the game's 2.23× instance scale:

| pose | length, beak to tail | wingspan | height |
| -- | -- | -- | -- |
| standing | 1.76 m | 1.32 m | 1.67 m |
| gliding | 1.95 m | 2.26 m | 1.18 m |
| diving | 1.76 m | 1.52 m | 1.58 m |

Against the town's to-scale references:

| | the game's pigeon | a real rock pigeon |
| -- | -- | -- |
| length | 1.76–1.95 m | 0.30–0.36 m |
| wingspan | 2.26 m | 0.50–0.67 m |
| beside a person (the people rig stands 1.75 m) | 95% of their height | about a fifth |
| beside a car (1.9 × 1.45 × 4.4 m) | 40–44% of its length, taller than its roof, a wider wingspan than its body | 8% of its length, a quarter of its height |

The bird is about **five times a real pigeon**. In
[`pigeon-beside-car.jpg`](../references/owner-findings-2026-12-06/pigeon-beside-car.jpg)
it stands on the road next to a parked sedan, head level with the roof. On
the ground camera arm it fills about 30% of the screen height
([`pigeon-chase-cam-grounded.jpg`](../references/owner-findings-2026-12-06/pigeon-chase-cam-grounded.jpg)).

**How it got here.** T-229's plan read "scale re-derived to the pigeon
reference (36 cm body)". What landed was 2.23×, recorded as "body length
matches the old sculpt's 0.80 m gameplay read". Neither number describes the
result. The pack's model is already 0.79 m long at 1.0× — it is not authored
at real size — so 2.23× made it 1.76–1.95 m. And the old sculpt's 0.80 m
(T-107) was a readability choice for the procedural Windrow city, which was
never to scale. No gate pins the size: `pigeon_muteassets_visual` checks the
model's source path, its mesh count and the pivot sweeps.

## Finding 2 — the bird hovers 0.30 m above whatever it stands on

The collider is a 0.30 m sphere centred on the player origin. The model's
feet are also at its origin. So the sphere's underside is what reaches the
ground and the feet hang a full radius above it. Dropped onto a slab, the
probe reads: grounded, `player.y = 0.300`, lowest skinned vertex `0.301` —
**a 0.301 m hover**. In the world the grounded origin sits at y = 0.30 on the
lawn and 0.26 on the road.

The old sculpt was dropped −0.292 to reach under that same sphere. T-229
removed the drop ("the model's feet sit on its origin") — true of the new
model, but its origin is not the ground. T-229's flight pass graded "feet
planted" from the chase camera, where a 0.30 m hover is a few pixels; from
standing height it is plain in both road shots.

## Why it matters

Ames is the to-scale town — people 1.75 m, cars 4.4 m, the campanile
33.5 m — and the player is a five-times pigeon. Every near-ground
read is distorted by it: benches, crumbs, the elders who share bread, the
bird's own shadow. The hover doubles the damage on the ground, where the
bird spends its eating and waddling time.

Readability is why the bird was big (T-016, T-024, T-044: it must read at
cruise), and that stays true. On-screen size is the bird's size divided by
the camera's distance, so the rig has to come in with the bird: the framing
the game has today is kept, and the world grows around it.

## Fix (proposed)

**1. The target size — A, the owner's pick (2026-12-06).** Native (model
scale 1.0) is 0.79 m long; today is 2.23.

| option | model scale | length | wingspan (glide) | standing height | rig scale | air arm |
| -- | -- | -- | -- | -- | -- | -- |
| today | 2.23 | 1.76 m | 2.26 m | 1.67 m | 1.00 | 6.5 m |
| **A — a real pigeon (the owner's pick)** | 0.44 | 0.35 m | 0.45 m | 0.33 m | 0.44 | 2.9 m |
| B — a quarter bigger | 0.56 | 0.44 m | 0.57 m | 0.42 m | 0.56 | 3.6 m |
| C — twice a real pigeon | 0.89 | 0.70 m | 0.90 m | 0.67 m | 0.89 | 5.8 m |

- **A** matches the town and T-229's own intent. Its wings will read a little
  short: the low-poly model's span is 1.29× its body length where a real
  pigeon's is about 1.8×, so a 0.35 m body carries a 0.45 m span (Cornell's
  0.50–0.67 m). The cost is feel: at the same metres per second the town
  moves 2.3× faster across the screen, which is true to a real pigeon
  (13.6 m/s is 39 body lengths a second; today's bird manages 8) but will
  feel quick.
- **B** hedges the feel by being 25% large — crow-sized.
- **C** is the smallest change (the camera barely moves) and still leaves a
  goose where a pigeon should be.

**If A feels too fast in play, the answer is the R6 flight-feel pass (master
plan §9 d), not a bigger bird.**

**2. Scale the rig by the same factor** (`scripts/chase_camera.gd`, the
`player.tscn` spring arm). For A: `pivot_height_air` 1.4 → 0.62,
`pivot_height_ground` 0.6 → 0.27, `arm_length_air` 6.5 → 2.87,
`arm_length_air_fast` 5.8 → 2.56, `arm_length_ground` 3.5 → 1.55,
`shake_max_offset` 0.18 → 0.08, the spring arm's sphere 0.2 → 0.09 (and its
margin in proportion). The FOV kick stays: it is angular.

**3. Re-seat the collider.** A sphere that fits the body — for A about r 0.13
— centred on the body, so its underside is the feet line. That closes the
hover by construction and puts the origin on the ground.

**4. Scale the metre cosmetics** that were tuned on the 0.80 m sculpt:
`pigeon_visual.gd` (`waddle_bob_height` 0.03, `head_thrust` 0.05,
`peck_head_lunge` 0.06, `idle_head_bob` 0.012) and `player.gd`'s offsets
(`poop_drop_offset` 0.3, the dust puff's −0.15, the feather poof's +0.2).
Unitless tunables (`grounded_squat`, the rates) stay.

**5. Pin it** — see the first two criteria.

## Acceptance criteria (proposed)

- [x] The owner's pick recorded here: **A — a real pigeon** (2026-12-06)
- [ ] `pigeon_world_scale` (Gate 1b, new row): the standing bird CPU-skinned
  in the real scene is the pick's length within 5%; wingspan and height
  reported in the row. RED on today's tree first
- [ ] The same row's second leg: grounded on a slab, the lowest skinned
  vertex rests within 2 cm of the slab top (today 0.301 m)
- [ ] The collider is inside the standing silhouette, and the T-217 flight
  probes fly the scene's own radius (today they hard-code a 0.3 m sphere at
  `tests/sim_test.gd:2469` and `:2500`)
- [ ] The bird's on-screen share at cruise and on the ground matches today's
  within 10% — a before/after pair at the same pose
- [ ] Every row whose bar moved is re-pinned with the reason in the row (the
  list under *What re-derives*); a row that did not move says so. Full Gate
  1b green
- [ ] A walk-by still eats (`crumb_eaten_grounded_only`: the crumb's eat
  sphere is 1.1 m, so this should hold — confirm, don't assume); takeoff,
  waddle and peck read right at the new scale (Record shots)
- [ ] Gate 2 ok=true
- [ ] Gate 3 (owner): spawn → Lincoln Way → a roof landing → a waddle beside
  a parked car. *Does the town feel right around this bird?*

## What re-derives (the blast radius)

- **Scenes and scripts:** `scenes/pigeon_visual.tscn` (the Model scale),
  `scenes/player.tscn` (both sphere radii, the `Shape` seat),
  `scripts/chase_camera.gd`, `scripts/pigeon_visual.gd`, `scripts/player.gd`.
  The spawn is world-owned (`city.spawn_point`) and needs nothing.
- **Gate rows that read the rig:** `camera_fov_kick` (pins `arm_length < 6.2`),
  `camera_tucks_in_grounded` (`< 4.5`), `camera_follows_yaw`.
- **Gate rows that read the bird's height off the ground:** `hard_landing_skids`
  (`min y > 0.1 m`), `roof_landing`, `bench_landing`, `ames_roof_landable`,
  the campanile cap landing, `natural_glide_touch_dust`,
  `trim_glide_lands_clean`, `juice_dust_puff_on_landing`,
  `juice_landing_shake_decays`, `juice_feather_poofs_on_hard_flap`.
- **Gate rows that replicate the collider:** the T-217 bird-class probes.
- **Not moved, by construction:** every flight-model constant (T-133's speed
  quartet, T-015/T-043's flap envelope) and the rows that pin them.

## Verification (proposed)

Gate 1b — the new row plus the re-pins above. Gate 2 — the autoplay. Gate 3 —
the flight above, flown at the new scale. Evidence — the probe's `SIZED` and
`FLOOR` lines before/after, and the before/after pair at the
`pigeon-beside-car.jpg` pose.

## Related

T-229 (the swap whose scale this re-derives), T-255 (the flap lurch — its
Gate 3 flight happens at this scale, because the closer rig makes the
per-flap bob 2.3× bigger on screen), T-016 / T-024 / T-044 (the readability
law this keeps), R6 flight-feel (master plan §9 d).
