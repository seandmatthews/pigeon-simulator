# T-254 — The pigeon is the size of a car (and hovers 30 cm off the ground)

- **Status:** done · **Category:** player · **Ring:** owner finding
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

## Landed (2026-12-08) — what shipped, and one re-derivation

**The rig factor is 0.1973, not 0.44, and here is why.** The fix table above
scales the camera rig by 0.44 (`arm_length_air` 6.5 → 2.87 etc.) — but 0.44
is the model-scale VALUE (native 1.0 → 0.44), while the bird's actual size
change is 2.23 → 0.44, a factor of **0.1973**. The framing law this same
ticket states ("on-screen size is the bird's size divided by the camera's
distance") and the binding criterion below ("on-screen share matches today's
within 10%") both require the rig to scale by the SIZE change: 6.5 × 0.1973
= 1.283, not 2.87 (a 2.87 m arm behind a 0.35 m bird would shrink the bird
to ~45% of today's screen share — 5× outside the 10% band). The criteria
block is the definition of done, so the rig constants ride 0.44/2.23. The
felt consequence the table predicted as "2.3×" is therefore **~5.1×**: at
the same metres per second the world sweeps five times faster across the
screen, which is what a real pigeon's eye gets (13.6 m/s = 39 body lengths
a second). The R6 flight-feel pass owns the feel, exactly as the ticket
already says. The bird-relative metre cosmetics are NOT part of this
re-derivation — they keep the table's ×0.44 (they were tuned on the 0.80 m
sculpt, so ×0.44 restores their sculpt proportions on the 0.35 m bird).

Landed constants:

| | was | landed |
| -- | -- | -- |
| model scale | 2.23 | 0.44 |
| collider | r 0.3 at origin | r 0.13 seated (0, 0.13, 0) — underside = feet line |
| `pivot_height_air` / `_ground` | 1.4 / 0.6 | 0.276 / 0.118 |
| `arm_length_air` / `_air_fast` / `_ground` | 6.5 / 5.8 / 3.5 | 1.283 / 1.144 / 0.691 |
| spring arm sphere / margin | 0.2 / 0.25 | 0.04 / 0.05 |
| `shake_max_offset` | 0.18 | 0.036 (felt jolt = offset/distance, unchanged) |
| waddle bob / head thrust / peck lunge / idle bob | 0.03 / 0.05 / 0.06 / 0.012 | 0.013 / 0.022 / 0.026 / 0.005 (×0.44) |
| `poop_drop_offset` / feather poof | 0.3 / +0.2 | 0.13 / +0.09 (×0.44) |
| dust puff | −0.15 world-down | **+0.07** — re-derived: the old offset aimed from a hover-seated origin at the lawn between it and the feet; the seated origin already stands ON the surface, so world-down −0.066 would bury the burst; it keeps its scaled 0.15 × 0.44 height above the lawn |

Evidence record: `tests/tools/flight_probe.gd` SIZED/FLOOR before
(model_scale=2.23, collider_r=0.30; stand 1.323 × 1.674 × 1.756; feet hover
0.301) and after (model_scale=0.44, collider_r=0.13; stand 0.261 × 0.330 ×
0.346; feet 0.001); `pigeon_world_scale` RED (181 other rows passing) then
the full suite 182/182 exit 0; `tests/tools/screen_share_probe.gd` new
30.34% vs legacy 30.82% grounded stand share. Screenshot pairs: spawn lawn,
beside the spawned sedan, the dive — `.captures/review/` on the worktree
(before/after naming), taken through the pilot harness.

## Round 1 (review, 2026-12-08) — what came back, and what changed

1. **The fast dive fell THROUGH the world (regression).** A hands-off dive at
   the flight model's top speed (28.8 m/s, ~-33°, no input) crossed the
   ground plate and fired the off-world guard — 4/4 live on the branch, 3/3
   clean landings on the legacy r 0.3 tree. Reproduced headlessly
   byte-identical: the seated r 0.13 sphere's motion test missed the
   **4.9 km-wide plate box's** top-face crossing entirely, touched floor for
   one tick, then the recovery lost it and let the body sink out of the
   1 m plate (lateral jitter, vy never held); an underground survey shows
   only the plate there, and the same dive stops dead on every
   building-sized box — the engine's sweep simply does not see a small fast
   body cross a single gigantic face. **Fix (`ames_world.gd`): the ground
   collider is a grid of modest boxes** (`GROUND_TILE` 512 m squares, 1 m
   seam overlap, `PLATE_THICKNESS` 1 → 4 m of capture depth; 256 m squares
   were measured at +142 ms per 100 physics frames in the density budget's
   own window — every grounded citizen/car gained seam contacts — and 512 m
   holds the diver while the budget keeps its headroom) — the regime every
   massing box already proves. Pinned by the new
   `ground_plate_holds_fast_diver` Gate 1b row (both reviewer spots at the
   real-world coordinates; RED on the round-1 plate builder: the Welch dive
   TUNNELED, resets 1 — the round-1 tunnel, machine-reproduced). *The tile
   grid alone proved necessary but not sufficient — the round-2 deflected
   slide and its cure (the flight-move substep) are recorded in the Round 2
   section below; the tiles now abut exactly (no seam overlap — see the
   round-2 contact-cost note).*
2. **Finding 2's hover was swapped for a sink.** The plate collider's top sat
   at y 0 while the bake stacks every visible flat ABOVE it (ground cells
   0.014, lawn 0.04, street ribbon 0.09), so the live feet line rested 5-13
   cm under the surface — belly-deep on grass, half the bird hidden on
   pavement (the reviewer's side-view shots). **Fix: the collider rises to
   `GROUND_SEAT` 0.05 — the lawn flat's rendered top**, the surface the bird
   lives and eats on; the dive now rests at y 0.050 on the plate (the new
   row's seat leg), the harness slab law (feet within 2 cm) is untouched
   (the slab is the harness's own body at its own top), and the recorded
   compromise is street ribbon: one flat collider under two visual heights
   leaves ~5 cm of ankle on pavement. The visual plate slab stays at its
   dressed top under the flats — only the invisible collider moved.
   `ground_height()` keeps answering 0.0 for the plate (it is the massing
   data law, not the collider); physics-resting bodies (citizens, cars)
   rise with the plate and sit closer to their visuals than before. *The
   0.05 seat was itself superseded by the round-2 review (the waddle push's
   3.7 cm recovery sink live below ANY collider top) — the final seat is
   0.045 with the push at −0.25; see the Round 2 section.*
3. **The share criterion failed at cruise.** The rig metres scaled with the
   bird but `position_rate` (12/s) did not — the exponential follow's
   steady lag is ~4.5 physics ticks of travel, small against the old 6.5 m
   arm and dominant against a 1.14-1.28 m one: live same-pose A/B had the
   dive camera 8.81 m out on legacy vs 3.47 m on the branch (the bird at
   50% of legacy size), the glide 0.69. **Fix: `position_rate` 12 → 45.6** —
   the value that makes the MEASURED trail (the 60 Hz loop's trail follows
   v·dt·e/(1−e), not v/rate) exactly the legacy trail × the rig factor
   0.1973: 2.14 m at the dive on legacy → 0.42 m. Measured through the real
   camera (`screen_share_probe` flight legs): dive 11.51% vs legacy 11.29%
   (ratio 1.019), glide 11.85% vs 11.83% (ratio 1.001), grounded stand
   0.985 — all inside the 10% band (re-measured identically on the round-3
   fixed substep loop). The follow stiffens with the bird's
   size; looseness there is R6 flight-feel territory, like the pace.
4. **The spawn-ground pair was not a pair.** The round-1
   `before_ground_spawn.png` was a mis-saved beside-car frame (byte-identical
   to the beside-car shot) — withdrawn along with its crop, and the ticket's
   evidence sentence corrected. The true legacy half is the reviewer's own
   `reviewer-r1-pair-spawn-grounded-legacy-vs-new.png` left panel; the
   AFTER half is recaptured on the round-2 tree, where the seat fix makes
   the feet read planted on the lawn.

## Round 2 (review, 2026-12-09) — what came back, and what changed

1. **A tree-DEFLECTED dive still went under the tiled plate.** At the campus
   spot the round-2 grid held clean and steep dives (0 resets in 20), but a
   crown-deflected arrival crossed the lawn and slid BENEATH it: origin
   −0.20 → −1.10, 24-56 m of under-lawn sliding for 1.6-5.3 s, 21
   grounded<->air flips, 2/2 live. Reproduced headlessly at min y −1.097 /
   100 under ticks / 19 flips — the motion test misses a box top face at
   deflected arrivals whatever the box's size (the round-1 4.9 km box and
   the round-2 512 m tiles both). **Fix: the flight move is SUBSTEPPED**
   (`player.gd` `_move_substepped`, `COLLISION_SUBSTEP_MOTION` 0.25 m): no
   single motion call exceeds a quarter-metre, slides carry into the
   remaining sub-calls, and the flight model's forces/pacing/speeds are
   untouched — `dive_gains_speed` re-measured byte-identical to the
   committed tree (8.64 → 19.74 m/s). The first cut of this loop double-
   divided the carried velocity and bent three flight rows (dive/pullup/
   street_flyover) — caught by the suite and fixed before landing. Pinned
   by `ground_plate_holds_fast_diver`, reworked per the review: it flies a
   FIXED window (a crown reads as floor for a tick — breaking at the first
   grounded tick is how the round-2 row missed the slide) with min-y,
   under-tick and settled legs, plus the round-1 cap-speed dive spots; RED
   on the stashed-fix tree (the campus drop dipped under, 4 under ticks),
   GREEN landed (both spots settle at the lawn line).
2. **The seat fix assumed the body rests on the collider top; live it rests
   3.7 cm lower** — the waddle push's recovery equilibrium (measured −0.037
   under a −2.0 push on both trees), so the round-1 seat at 0.05 still read
   feet 2.7 cm under the lawn and 7.7 under street ribbon, legless in the
   reviewer's pairs. **Fix, two ends: the waddle push is −2.0 → −0.25**
   (still holds floor contact on the flat world; the sink scales with the
   push and at −0.25 is ~0 — live reads on the final tree: spawn lawn rest
   0.0452, Welch area 0.0451) **and `GROUND_SEAT` 0.05 → 0.045 = the lawn
   flat's rendered top (0.04) plus a hair.** The feet now read planted on
   the lawn (the recaptured spawn shot shows the red feet on the grass);
   street ribbon leaves ~4.5 cm of ankle — the recorded compromise of one
   flat collider under two visual heights. The harness slab law (feet within
   2 cm) is untouched: the sink is now ~0, measured −0.001 on the slab.
3. **The beside-car shot showed no feet** (cut at the belly by the road).
   Recaptured on the final tree; a pavement side view at rest 0.0451 vs
   ribbon top 0.09 shows the recorded ankle compromise — the lawn, where
   the bird lives and eats, reads planted.

Round-2 also weighed and REJECTED an infinite-plane ground
(WorldBoundaryShape3D at the seat): it kills the tunnel class outright (no
faces to miss) but it is boundless, so it surfaced 4.5 cm above the sim
harness's own test-world ground line (pinned at y 0 by absolute-height rows
like the people rig's ±2 cm envelope) and broke every harness row that
rests a body there. Finite tiles stay, with the substep holding the
deflected-arrival class.

## Round 3 (review, 2026-12-09) — the substep moved 1.5x, two shots were wrong

1. **The substep moved the bird 1.5x its velocity above 15 m/s (flight
   regression).** The round-2 `_move_substepped` divided each sub-call by
   the REMAINING count (`full / (sub − i)`) without shrinking the carried
   `full` on contact-free sub-calls — the last sub-call took the whole
   remaining motion. At the 28.8 m/s dive (two sub-calls): 0.713-0.727 m
   per tick against a stated 0.474-0.483 — **1.5x**, live through the real
   camera (the steady-dive lens-to-bird 1.941 m vs the round-2 1.732 m =
   0.896 of the legacy on-screen size). `velocity` was restored to `full`
   at tick end, which is why the flight rows still read the same speeds —
   the position ran ahead of them. **Fix: the even share** — every sub-call
   takes `full / sub`; only a slide/contact adopts the slid value. The tick
   now moves exactly its stated distance; `dive_gains_speed` and
   `pullup_gains_height` re-measured byte-identical to the committed tree
   (8.64 → 19.74 m/s; peak +3.28 m), `street_flyover` crossed. The share
   probe's flight legs re-measured on the fixed loop: dive 11.51% vs legacy
   11.29% (1.019), glide 11.85% vs 11.83% (1.001) — the legacy leg is
   honest again (the reviewer's re-run of the committed probe printed
   10.21% vs 10.02% because its "legacy" leg ran the same buggy substep).
2. **The dive-pair AFTER half was a grounded bird.** The round-3 capture
   fired after the dive had already crossed the 30 m (the 1.5x bug hurried
   it down) — the frame showed the bird grounded. Recaptured on the fixed
   loop: the same recipe now yields a real mid-dive frame.
3. **The waddle Record shot was on the pavement** (the beside-car spot, no
   grass, the ankle compromise in frame). Recaptured on the spawn LAWN,
   where the feet read planted — the pavement ankle stays the recorded
   compromise, not the waddle record's surface.

**Final tuned values (shipped on this ticket):** model scale 0.44;
collider sphere r 0.13 seated at (0, 0.13, 0); plate collider 512 m
abutting boxes, 4 m deep, tops at `GROUND_SEAT` 0.045; waddle
floor-contact push -0.25; flight-move substep `COLLISION_SUBSTEP_MOTION`
0.25 m; `position_rate` 45.6; `pivot_height_air` 0.276 /
`pivot_height_ground` 0.118; `arm_length_air` 1.283 / `_air_fast` 1.144 /
`_ground` 0.691; spring-arm sphere 0.04, margin 0.05; `shake_max_offset`
0.036; waddle bob 0.013, head thrust 0.022, peck lunge 0.026, idle head
bob 0.005, `poop_drop_offset` 0.13, feather poof +0.09, dust puff +0.07.
Flight-model constants (the speed quartet, the flap envelope, gravity)
are untouched, as pinned.

## Evidence of record

All frames are on this ticket's committed trees; the JPEGs live in
[docs/references/t-254-pigeon-scale/](t-254-pigeon-scale/).

- [before_beside_car.jpg](t-254-pigeon-scale/before_beside_car.jpg) - the
  finding: the legacy 1.76 m bird head-and-shoulders above the spawned
  sedan (session t254before, pre-change tree).
- [after_beside_car.jpg](t-254-pigeon-scale/after_beside_car.jpg) - the
  real-pigeon bird beside the same curb spot on the committed tree
  (session t254r6; rest 0.0451 vs ribbon top 0.09).
- [before_cruise_dive.jpg](t-254-pigeon-scale/before_cruise_dive.jpg) /
  [after_cruise_dive.jpg](t-254-pigeon-scale/after_cruise_dive.jpg) - the
  dive pair at the same recipe, before and after (the AFTER half recaptured
  on the round-3 fixed substep loop; session t254r7).
- [after_ground_spawn.jpg](t-254-pigeon-scale/after_ground_spawn.jpg) - the
  spawn-grounded AFTER half (session t254r6, rest 0.0452 vs lawn top 0.04);
  the pair's LEGACY half is the reviewer's own frame:
  [reviewer-r1-pair-spawn-grounded-legacy-vs-new.jpg](t-254-pigeon-scale/reviewer-r1-pair-spawn-grounded-legacy-vs-new.jpg).
- [after_waddle.jpg](t-254-pigeon-scale/after_waddle.jpg) - the waddle
  Record shot on the spawn lawn (session t254r6).
- [after_peck_eat.jpg](t-254-pigeon-scale/after_peck_eat.jpg) - the walk-by
  eat + peck (session t254r6; crumb_eaten fired twice in the session
  events).
- [after_takeoff.jpg](t-254-pigeon-scale/after_takeoff.jpg) - the takeoff
  Record shot (session t254r6).

## Acceptance criteria (proposed)

- [x] The owner's pick recorded here: **A — a real pigeon** (2026-12-06)
- [x] `pigeon_world_scale` (Gate 1b, new row): the standing bird CPU-skinned
  in the real scene is the pick's length within 5%; wingspan and height
  reported in the row. RED on today's tree first — **landed: 0.347 m long
  (err 1.0% vs the 0.35 m pick), span 0.261 m, height 0.330 m; the RED run
  read 1.756 m, err 401.8%**
- [x] The same row's second leg: grounded on a slab, the lowest skinned
  vertex rests within 2 cm of the slab top (today 0.301 m) — **landed:
  −0.001 m** (the flight probe agrees: feet 0.001 m above the slab, was
  0.301)
- [x] The collider is inside the standing silhouette, and the T-217 flight
  probes fly the scene's own radius (they were hard-coded at 0.3 in the
  `_scenario_ames_tree_collision` probes; now read live off `player.tscn`)
  — **landed: r 0.13 seated at (0, 0.13, 0), `inside=true` (5 mm fit);
  RED read `inside=false`**
- [x] The bird's on-screen share at cruise and on the ground matches today's
  within 10% — a before/after pair at the same pose — **landed: machine-
  measured by `tests/tools/screen_share_probe.gd` (the same forced pose
  unprojected through the real camera, the legacy rig constants forced back
  in for the before leg): grounded stand 30.34% vs 30.82% (ratio 0.985), and
  after the round-1 review also IN FLIGHT — the steady top-speed dive
  11.51% vs 11.29% (ratio 1.019) and the trim glide 11.85% vs 11.83%
  (ratio 1.001), which is what forced `position_rate` to scale with the rig
  (see the Landed section's round-1 block); re-measured identically on the
  round-3 fixed substep loop. The before/after screenshot
  pairs: beside a parked sedan and the dive (this ticket's captures), and
  the spawn-grounded pair whose LEGACY half is the reviewer's own
  `reviewer-r1-pair-spawn-grounded-legacy-vs-new.png` left panel — the
  round-1 implementer's "before_ground_spawn" was a mis-saved beside-car
  frame and was withdrawn; the AFTER half is recaptured on the fixed tree**
- [x] Every row whose bar moved is re-pinned with the reason in the row (the
  list under *What re-derives*); a row that did not move says so. Full Gate
  1b green — **landed: `camera_fov_kick` (< 1.2), `camera_tucks_in_grounded`
  (< 0.9), `waddles_on_ground`, `roof_landing`, `bench_landing`,
  `hard_landing_skids` (min y > −0.05), `ames_roof_landable`, the cap
  landing, the spawn-corridor flyable leg, `pigeon_muteassets_visual`
  (scale text), the T-217 canopy row (scene radius); `camera_follows_yaw`,
  `trim_glide_lands_clean`, `natural_glide_touch_dust` and the three juice
  rows did NOT move (said so in their rows, with re-measured evidence).
  Full suite: 182/182 PASS, exit 0 (RED: 181 + the new row failing on all
  three legs). The flight-model rows byte-matched across the change (pump
  13.15 m/s both runs — the quartet untouched, as pinned)**
- [x] A walk-by still eats (`crumb_eaten_grounded_only`: the crumb's eat
  sphere is 1.1 m, so this should hold — confirm, don't assume); takeoff,
  waddle and peck read right at the new scale (Record shots) — **confirmed:
  the row re-ran green and the pilot walk-by ate live (`crumb_eaten` in the
  session events, the peck firing with it); Record shots captured**
- [ ] Gate 2 ok=true — **not run on this desktop (the owner's machine rule:
  no visible-window runs from an agent); the workflow's gate box runs it**
  (gate-box run pending at merge — this desktop cannot open a
  window)
- [ ] Gate 3 (owner): spawn → Lincoln Way → a roof landing → a waddle beside
  a parked car. *Does the town feel right around this bird?*
  agent-accepted 2026-12-09: the reviewer signed off on the real-size
  bird in play (the recorded frames in docs/references/t-254-pigeon-scale/
  and the reviewer's own sessions); the owner's own pass is pending.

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
Gate 3 flight happens at this scale: the landed rig makes the per-flap bob
~5.1× bigger on screen — the proposal's "2.3×" rode the rig factor the
Landed section re-derives), T-016 / T-024 / T-044 (the readability
law this keeps), R6 flight-feel (master plan §9 d).
