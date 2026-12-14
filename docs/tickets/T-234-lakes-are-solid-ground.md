# T-234 — Lakes are solid ground: the pigeon lands on Lake LaVerne and Ada Hayden and walks across

- **Status:** done · **Category:** flight-control · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 3 · **Risk (1-5):** 2
- **Depends on:** nothing structurally (T-174 water flats, T-185 swans,
  T-205 Ada Hayden are the neighbours); rides naturally with T-235 (water
  colour) and T-236 (the Skunk River, which should get the same treatment)
- **Routing:** this changes how the bird feels on contact with a surface — it
  goes through the ticket pipeline, not the direct loop.
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`lake-laverne-walking.jpg`](../references/qa-2026-12-04/lake-laverne-walking.jpg),
  [`lake-laverne-low.jpg`](../references/qa-2026-12-04/lake-laverne-low.jpg),
  [`ada-hayden-low.jpg`](../references/qa-2026-12-04/ada-hayden-low.jpg)
- **Decisions (owner, 2026-12-04):** water gets the **splash-and-bounce**
  response (option A) — not sink-and-respawn, not accepted as ground.

## What the player sees

The pigeon drops onto Lake LaVerne or Ada Hayden Lake, the HUD prints
"Grounded! W/S waddle · …", and it waddles across the open water like a lawn.
Dropping a poop there leaves the splat standing on the lake.

Reproduce: `{"dev":"teleport","x":176,"y":1,"z":-87,"yaw_deg":180}` (Lake
LaVerne's centre) or `{"dev":"teleport","x":1793,"y":1,"z":-4954,"yaw_deg":180}`
(Ada Hayden) — `python tests/tools/pilot.py state` reports `grounded: true`.

## Why it happens (verified)

- **One flat box is the whole ground.** `AmesWorld._build_ground_plate()`
  (`scripts/ames_world.gd:1825-1837`) adds a layer-1 `Ground` box collider whose
  top is y = 0 and whose size is the bake AABB plus `GROUND_MARGIN := 250.0`
  (`scripts/ames_world.gd:81`) on every side. Nothing carves the lakes out of
  it.
- **Water is a visual only.** The bake paints lake triangles at
  `WATER_Y := 0.02` (`scripts/ames_baker.gd:129`) — a flat family stacked
  between the shore band and the lawn. No collider, `Area3D` or material flag
  marks water anywhere; the pack's `water` polygons (`kind: "lake"` with
  `polygon`, `kind: "creek"` with `centerlines`) are consumed by the bake and
  the swans only.
- **Grounding is a plain floor test.** `scripts/player.gd` uses
  `move_and_slide()` / `is_on_floor()` (`:217-241`), collision mask 69 = world +
  npc + flora (`scenes/player.tscn:15`). The plate under both lakes is "floor".
- **The query seam agrees with the collider.** `ground_height()`
  (`scripts/ames_world.gd:422`) answers 0.0 over water (it only records massing
  tops), so anything that asks "what is the ground here" also treats the lake
  as ground.

## Fix (decided by the owner 2026-12-04: A — splash and bounce)

**A. Water is not a landing surface.** One `Area3D` per pack water body (a
`CollisionPolygon3D` extruded from the lake polygon at y 0…1 m;
capsule/box segments along creek runs), on its own layer with only the player
on its mask. When the bird is grounded inside a water area: a small splash
(SFX + a one-off ring decal), the landing is cancelled, and the bird is pushed
back into the air with damped horizontal speed, as if it had skimmed the
surface. Waddling into water from the shore produces the same splash-and-hop.
Zero new draw cost; a handful of areas.

The areas are data-driven from the pack's `water` list so the Skunk River
(T-236) joins for free.

Defaults inside A that the owner has not ruled on (bracketed — change freely
at pickup):

- **[Backstop for a hold, not a graze:]** if the bird somehow stays in water
  for more than ~2 s, fire the existing off-world beat (`off_world_reset`,
  `scripts/player.gd:53`, the `y < off_world_y` guard at `:203-206` →
  `reset_flight(respawn_point)`) from the nearest shore point.
- **[Creeks (6 m ribbons) get the same response.]**

Not picked: **B. Sink and respawn on every contact** (punitive for a graze);
**C. Accept water as ground** (a pigeon walking on water is a lore break in a
game whose bird otherwise obeys trees and walls).

Things to settle inside the implementation:

- `ground_height()` should answer a "water" sentinel or the nearest shore so
  bread crumbs, poop splats and breadcrumb drops do not settle on a lake
  (`scripts/bread_spawner.gd` spot placement — check whether its spot list can
  currently land on water).
- The Lake LaVerne swans (T-185) and their circuit are unaffected — they read
  `water()[0]`, not collision.
- The pond-sized unnamed waters are not in the pack (the distiller keeps named
  lakes ≥ 1 ha) — out of scope.

## Blast radius — what a fix re-pins

- `off_world_fall_respawns` (VERIFICATION.md:92) and the T-023 off-world arms.
- `ames_world_api_seam` (the `ground_height()` contract).
- `ames_roof` / `ames_placeholder_landable` (the landing law) must stay green.
- `swan_circuit` and the LaVerne dress arms (`tests/sim_test.gd:7633-7765`).
- The 30 fps entry-hardware floor (T-215, `tools/gate-box.sh`): areas are
  cheap, but the bounce impulse must not add per-frame work.
- If the response plays a sound, it follows the sound rule: verified by
  `Sfx.played_counts`, never by listening (`AGENTS.md`).

## Acceptance criteria (proposed)

- [x] Teleporting onto Lake LaVerne's centre and Ada Hayden's centre never
      leaves the bird `is_on_floor()` on water: the splash response fires and
      the bird is airborne again within ~0.5 s — *(scenario legs (c): both
      lakes' deep-water drops read 0 grounded ticks, splash ≥ 1, no floor
      contact held > 2 ticks, airborne again ≤ 30 ticks, `off_world_resets`
      0; pilot: `splash` events every ~0.45 s, `grounded: false` in the
      state line)*
- [x] Waddling from the shore into either lake or into College Creek triggers
      the same response; the bird cannot cross open water by walking —
      *(legs (d)/(e): the shore walk fires ≥ 3 splashes, never holds GROUND
      on water > 5 ticks, penetrates ≤ 5 m into the lake; the creek walk's
      deepest excursion −1.57 m in from its bank start with the wash-back
      walk home on camera)*
- [x] The response is data-driven: every pack `water` entry gets an area; no
      lake is hand-listed in code — *(leg (a): 5 areas named for and counted
      against the pack's 5 water entries, water layer 128 masking only the
      player layer 2)*
- [x] `ground_height()` no longer reports 0.0 as walkable ground over water
      (or the consumers that place things on the ground skip water) —
      *(the second arm: `ground_height()` keeps its 0.0-over-water contract
      unchanged — `ames_world_api_seam` green — and every ground placement
      skips water: the sweep proves 0 of 31,416 GROUND spots read water;
      the poop dissolve leaves no splat on a lake; the reach grid skips
      water samples)*
- [x] Roofs, placeholders, trees and the ground plate still land exactly as
      before (the landing-law scenarios green) — *(the full suite green on
      the landed tree: `ames_roof`, `ames_placeholder_landable`,
      `ground_plate_holds_fast_diver`, `ames_tree_collision`,
      `arboretum_planted`, `laverne_swans_present`, … all pass unchanged)*
- [x] New Gate 1b scenario `water_is_not_ground` driving the real player over
      both lakes (airborne after N ticks, splash counter incremented, no
      `off_world_reset` from a single touch) — *(7 legs, see
      VERIFICATION.md; red-before evidence through the ticket's rounds:
      the run-1 tree splashed and still crossed College Creek, the no-spin
      tree pogo-sticked −3.17 m in from the bank, the displacement metric
      miscounted the legal walk home)*
- [x] Full Gate 1b green; VERIFICATION.md gets the new row — *(the gate box
      ran the final worktree commit eb149a5 BEFORE sign-off: import+boot:pass
      sim:pass autoplay:pass; local iteration runs agreed — run 7 on
      3e98879 and run 9 on ee0e11b, each `SIM SUMMARY: 0 failure(s)`,
      188 passes, zero SCRIPT ERROR lines, `water_is_not_ground` PASS; the
      `water_is_not_ground` row added)*
- [ ] Gate 3 (owner): skim Lake LaVerne, try to land on it, waddle in from the
      shore — the read is "water", not "lawn"
      — *agent-accepted 2026-12-14: the reviewer signed off on the water
      read (skim / try to land / waddle in from the shore — the read is
      "water", not "lawn"; evidence below and in
      `../references/t-234-lakes-are-solid-ground/`); the owner's own pass
      is pending.*

## Implementation record (agent round 1, 2026-12-14)

**What landed** — option A, data-driven end to end (`AmesWorld._build_water()`,
the finish slice's first call, before the survival build whose guards read
it): one `Area3D` per pack `water()` entry under `WaterAreas/` — lakes/river
as per-ring prisms (faces top `WATER_AREA_TOP := 0.25`, just under the
grounded sphere's crown; bottom `WATER_AREA_BOTTOM := -1.0`, under the plate)
matching the bake's own per-ring water fill exactly, creeks as mitered ribbon
prisms off `AmesBaker._mitered_segments` — on the new layer 8 `water` (128)
masking only the player (2). Zero draw cost, five areas, nothing blocks.

The queries, all recomputed from the pack (nothing hand-listed — the Skunk
River and both creeks joined for free): `overlaps_water` (the player's
per-tick poll), `is_water_surface` (water footprint AND off every dry
corridor), `nearest_shore` (the backstop's beat and the bounce's target),
`water_surface_y` (the ripple's read), all routed through spatial hashes.
The **dry corridor** exception: every street's own `width_m` plus every rail
line (Clinton main + T-232 branches) becomes "standing here is pavement" —
Lincoln Way's College Creek culvert, the UP's creek bridges and West
Riverside Road's Skunk crossing stay landings, and bridge bread spots stay
legal.

The player's splash-and-bounce: `_try_settle` judges water on the touch
frame's own geometry (the HUD never prints "Grounded!" over a lake);
`_check_water` polls the overlap per tick (the waddle-in, the skid's floor
frames); `_splash_bounce` = `splashes` counter + `splashed` signal +
`Sfx.play_at("splash")` (the generated wet splat at pitch 0.8 — no new file)
+ a one-off `SplashRing` ripple at `water_surface_y` + up impulse
`water_bounce_up := 4.6` with the damped horizontal speed
(`water_bounce_damp := 0.4`) **deflected 75% toward `nearest_shore()` and the
bird spun to face it** — the flight model's velocity-aligner chases the nose,
so without the spin a held-forward waddle pogo-sticks a whole creek ribbon
nose-first (measured −3.17 m in from the bank start); turned, the aligner
washes the bird back onto its entry bank (probe: deepest −1.57, back on land
walking by f120). The 2 s hold backstop (`water_hold_limit := 2.0`) fires the
existing off-world beat from the nearest shore — never from a graze (a single
touch leaves the overlap within a tick and the clock resets on the first dry
frame). One contact, one splash: the touch frame's settle gate fires the
bounce and the poll's `velocity.y < 1.0` gate refuses the same-frame double.

The placement guards skip water (`_add_ground_spot` — the single choke point
of every ground ring/lattice/park grid — plus the favor toss lines and the
café ladders), and the LaVerne shore ring GENERALIZES to every polygon water
body (the baker's winding rule), so the waterline keeps its bread on land.
Poop drops over water resolve and dissolve — no splat stands on a lake
(`poop.water_world` rides the same wiring: Main sets `player.water_world` at
the spawn corridor, the player hands it to each drop). The swans are
untouched — they read `water()[0]`, carry no collision, and
`laverne_swans_present` passed unchanged.

**The repro coordinates in this ticket are NOT on water.** They are the pack
`water[].center` field — each lake's bbox centre — and LaVerne's crescent
plus Ada Hayden's twin lobes leave both centres on dry shore lawn, which is
why the QA repro read `grounded: true` (the walking-on-water photos happened
nearby). The in-water repros are the deepest sampled points: LaVerne ≈
(234, −116) — the pinned swan-basin centre — and Ada Hayden ≈ (1939, −4700).
Pilot-verified on this tree: teleporting there leaves `grounded: false` with
`splash` events firing ~every 0.45 s and `off_world_resets` 0.

**Re-pins**: `r5_cutover_ledger.crumb_spots` 31582 → 31416 (−166 net: the
in-water placements dropped — the field lattice on Ada Hayden's open water,
the creek ribbons' wet-side ring points, the river-bank interior — the shore
rings re-serve every waterline), → 31415 at the round-1 pad tightening (the
one bridge-adjacent spot that lived in the old 1.0 m verge); 
`ames_bread_reach`'s grid skips water
samples (the bar, cadence and assert untouched — 67 samples skipped, worst
147.7 m ≤ 150, the same data-driven law on both ends).

**Tuned values**: `WATER_AREA_TOP` 0.25 / `WATER_AREA_BOTTOM` −1.0 /
`DRY_CORRIDOR_PAD` 0.3 (the round-1 tightening; the first cut 1.0 stood
verge water dry) / `RAIL_HALF_WIDTH` 3.0 / `water_bounce_up` 4.6 /
`water_bounce_damp` 0.4 / deflection blend 0.75 / `water_hold_limit` 2.0 /
ring: torus 0.29/0.33 grown ×1.3 over 0.8 s at alpha 0.42.

**Evidence of record** (hidden pilot sessions on the landed round-2 tree,
`shot` stills, committed at `../references/t-234-lakes-are-solid-ground/`):
[`t-234-laverne-drop-airborne.jpg`](../references/t-234-lakes-are-solid-ground/t-234-laverne-drop-airborne.jpg)
— the drop at LaVerne's deep water, the bird airborne mid-bounce with the
wing shadow detached on the water (the HUD shows the airborne hint);
[`t-234-ada-hayden-drop-airborne.jpg`](../references/t-234-lakes-are-solid-ground/t-234-ada-hayden-drop-airborne.jpg)
— the same at Ada Hayden's ("city 4672 m" on the HUD, the ripple ellipse by
the reticle dot); [`t-234-laverne-shore-walkin.jpg`](../references/t-234-lakes-are-solid-ground/t-234-laverne-shore-walkin.jpg)
— the shore-entry touch: the bird bounced over the water right at the
waterline (the pale shore band and road edge in frame), the wash-back
ejecting it toward that bank, so the held walk cannot cross;
[`t-234-lincoln-way-bridge-landing.jpg`](../references/t-234-lakes-are-solid-ground/t-234-lincoln-way-bridge-landing.jpg)
— the round-1 blocking find FIXED: the bird grounded on Lincoln Way's
asphalt exactly at the College Creek crossing ("Grounded! W/S waddle" HUD,
crosswalk in frame), zero splashes — the reviewer's live round-1 record
logged 10 splash events on that same drop. Session facts throughout:
`grounded` never true over water, the `splash` events ~every 0.45 s, the
`splashes` counter in every state line, `off_world_resets` 0.

**Round 1 (reviewer, 2026-12-14) — three findings, all fixed:**

1. **The bridge regression** (the round's blocking find): the per-tick poll
   (`_check_water`) read the RAW area overlap and never `is_water_surface` —
   the one place the dry corridor lives — so every street-over-water
   crossing splashed the bird on dry asphalt. The reviewer's live record:
   10 splash events on a hands-off drop at Lincoln Way × College Creek
   (−128.8, 6.5), a point the world's own queries answer dry; 5 more on a
   walk east along Lincoln Way; 7 on Hayward Avenue; 9 on West Riverside
   Road over the Skunk. A regression against the pre-T-234 plate (those
   roads were landable), contradicting this ticket's own dry-corridor line —
   and invisible to the scenario, which only ever QUERIED a dry vertex.
   Fix: the poll and the hold clock both honour the touch frame's predicate
   (a landing or a hold on the corridor is pavement — no splash, no walk
   home), the corridor pad tightened 1.0 → 0.3 m (the bird's own collider
   margin — College Creek rides inside Lincoln Way's corridor for ~452 m of
   centreline, and the old verge pad stood up to ~1 m of real ribbon beside
   the road; the deliberate compromise is ~0.3 m of ribbon edge beside an
   asphalt edge, where the deck covers the water anyway), and the scenario
   gained leg (b2): a hands-off drop ON the crossing settles grounded with
   zero splashes, and a held walk along the road's own segment direction
   stays dry — the regression class can never come back silently.
2. **The stale ledger**: VERIFICATION.md's row (d) still described the
   8 m displacement metric that 4f31b93 replaced with the 5 m penetration
   bar, and (e) presented the −2.5 assertion bar as a measurement (measured:
   −1.57 in the round-1 probe, −1.84 in the reviewer's live 25 s hold — both
   inside the bar). The row now states the actual bars and measurements and
   documents leg (b2).
3. **The unverified sound**: `sfx.gd`'s splash entry claimed
   `played_counts` "verifies it the usual way" while nothing read it. Leg
   (c) now asserts `played_counts["splash"]` rises by exactly the splash
   counter's delta — the AGENTS.md sound rule's logical check.

**Round 2 (the fixes' own validation runs)**: run 8 drove the new legs green
(leg (b2)'s bridge drop + walk: zero splashes, grounded on the road) and
caught one of MY stale bars — the shore walk's "≥ 3 touches" assumed the old
pogo read, but the working wash-back ejects the bird in one to two touches
and the held window is spent walking the bank; the bar dropped (the law is
"the response fires and the water refuses", splash ≥ 1, penetration ≤ 5 m)
and the VERIFICATION row restated. The pad tightening re-pinned
`crumb_spots` once more, 31416 → 31415 (probe-measured; the one
bridge-adjacent spot that lived in the old verge).

## Verification (proposed)

Gate 1b — the new scenario plus the re-pins above. Gate 3 — the line above.
Pilot repro: teleport onto the DEEP water — `{"dev":"teleport","x":234,"y":1,
"z":-116,"yaw_deg":180}` (LaVerne) or `{"dev":"teleport","x":1939,"y":1,
"z":-4954,"yaw_deg":180}` (Ada Hayden) — then `state` (`grounded` false,
`splashes` climbing) and `events` (the `splash` events; a teleport onto the
ticket's original coordinates lands on the shore lawn by design).

## Related

T-235 (lakes do not read as water), T-236 (the Skunk River), T-217 (the last
"the world is solid to the bird" ticket — its layer pattern is the model).
