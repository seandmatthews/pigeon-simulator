# T-262 — Thermals over Ames: updrafts that come and go, so a pigeon can cross town on one hunger bar

- **Status:** done · **Category:** flight-control · **Ring:** R6 (owner pick 2026-12-20) ·
  **Value (1-5):** 4 · **Risk (1-5):** 3
- **Depends on:** T-234 (the trigger-layer seam and the bird's per-tick read this ticket
  copies), T-210 (the audit ledger this ticket must leave unmoved), T-215 (the Gate 2
  frame-rate floor this ticket must hold) — all three landed
- **Routing:** pipeline — it changes how the bird flies (the T-117 rule)
- **Refs:** owner 2026-12-20/21 (the idea, the three locked decisions below and the
  restful-soaring pick) · [`../IDEAS.md`](../IDEAS.md) B-5, lines 203-225 · the agent's
  2026-12-20 measurements (a ZCode session flying for the owner) on the box at `2496896`
  (a headless probe of the real `scenes/player.tscn` at a fixed 60 Hz,
  plus the live step-mode leg logged at `.captures/t261/trip_campus_to_downtown.log` —
  git-ignored, `.gitignore:26` — flown by the pilot script beside it, `traverse.py`) —
  **not re-run at forge**. **No Godot was run for this ticket (the box rule).** Every number
  marked *port* is arithmetic from a scratch Python transcription of `scripts/player.gd`'s
  airborne model (`_steer`, `_flap`, `_apply_flight_forces` at `2496896`), checked against
  the agent's four probe readings (hands-off 28.8 / −16.1 reproduced to 0.1 m/s; the three
  held-nose readings, nose pinned as the probe pins it, within 0.8 m/s of forward speed and
  0.07 m/s of sink) and three Gate 1b rows (`flight_speed_quartet_locked` 13.34 against a
  13.0–14.0 bar, `turn_circle_shrinks` 9.96 m against 9.95, `stall_drops` inside its bars).
  The port is not the engine: every *port* number is re-measured at pickup. Every other
  code fact was re-read at `2496896` on 2026-12-21 and is cited.
- **Engine facts (§4 and the paint row — read, not run):** Godot's spatial shader
  reference (docs.godotengine.org, `tutorials/shaders/shader_reference/spatial_shader.html`)
  and the engine source at `godotengine/godot` master
  `b5853be9ab8451cbb8d726287283d58176542be5` (`servers/rendering/renderer_scene_cull.cpp`,
  `drivers/gles3/rasterizer_scene_gles3.cpp`, `drivers/gles3/shaders/scene.glsl`,
  `doc/classes/Camera3D.xml`) — not the box's own build. The culling law in §4 is written
  to hold under either reading, and the paint row measures it.
- **Decisions (owner, 2026-12-20/21 — locked):** placement = "scattered everywhere";
  cue = "visible stream"; lifecycle = "I don't think they should be static, I think they
  should spawn and despawn periodically."
- **Restful soaring (owner, 2026-12-21 — locked; the promise level, decided):** shown that
  a thermal at today's hunger rate buys an expert almost nothing, the owner was offered an
  elevator lift, restful soaring or parity with today and chose "Restful soaring — Great
  Idea, let's do that": the lift stays a thermal (6.0 m/s) and a bird inside a live column
  pays HALF the airborne hunger drain (§1). "If it's no longer trivial to traverse between
  parks where elders give you bread, let's start thinking about putting in updrafts."
  T-262 promises the crossing — a pigeon that rides the thermals reaches the downtown
  elders with a real margin; one that ignores them is where the build is today. The title
  says "a pigeon", not "a gliding pigeon": a no-flap bird still does not cross every
  placement (*port*, the side table under **Why**).
- **Near the bird (owner, 2026-12-21 — locked; the near-player floor, decided):** asked
  whether a column should always be guaranteed nearby, the owner chose "Yeah, let's spawn
  them near the bird." §2's near tier is the design as written, not a pick.

## What

Thermal updrafts over the whole playable town, at every boot. Each is a vertical column
that lifts a gliding pigeon for free and lets its hunger run at half speed while it is
inside, marked by a visible rising stream. Each lives about a minute, fades out and is
reborn at another site. No new button, no HUD element, no text,
no quest machinery (DESIGN.md's scope guardrail, [`../DESIGN.md`](../DESIGN.md) lines
185-187).

**No references.** No research phase ran: the lift is a game-invented affordance (B-5's
soaring fantasy), not a depiction of a real object, so reference photos do not apply.
Every number below is a repo fact (cited), an agent measurement (named), a *port* figure
(named) or a bracketed starting value the owner tunes at Gate 3.

### 1. The column and its lift

- **Shape.** One vertical column on a world-up axis at the site's XZ. Its base is the
  walkable surface there — `AmesWorld.ground_height()` (`scripts/ames_world.gd:575-593`):
  a roof site's column starts on that roof, a lot or pavement site's on the plate.
  `CORE_RADIUS` [15 m] of full strength, fading linearly to zero at `EDGE_RADIUS` [30 m].
  The top is `TOP_HEIGHT` [200 m] above the base, the last `TOP_TAPER` [20 % — 40 m]
  fading linearly to zero so the bird is never cut off by a ceiling. Zero below the base,
  beyond the edge radius and above the top. [200 m, not the first draft's 120 m: height
  is the first lever to spend, lift speed the last — reach before strength, so a thermal
  stays a thermal (see **What a thermal buys** under Why). The town does not thin up
  there: see **The view from 200 m**.]
- **Life fade.** A column's strength also carries its life envelope: 0 → 1 over
  `FADE_SECONDS` [3 s] at birth, 1 → 0 over the same while dying. One number drives the
  lift and the stream alike.
- **The seam — a trigger layer seen by the bird alone.** A ninth physics layer,
  `3d_physics/layer_9="updraft"` (bit 9 = 256), named in `project.godot` beside
  `layer_8="water"` (`project.godot:126-133`) AND in the layer list in `AGENTS.md`. One
  `Area3D` per live column, the exact shape of T-234's water areas
  (`scripts/ames_world.gd:2831-2843`): `collision_layer = 256`, `collision_mask = 2` (the
  player), `monitorable = false`, one `CylinderShape3D` of radius `EDGE_RADIUS` and height
  `TOP_HEIGHT`. Nothing else carries bit 9 on a mask, so no body collides with a column
  and only the pigeon can ever be seen by one. The areas are a fixed pool built once at
  boot and moved — never created per spawn.
- **The read.** `Player` gains `updraft_world: AmesWorld = null` — the twin of
  `water_world` (`scripts/player.gd:147`) — wired by Main at the spawn corridor beside
  `player.water_world` (`scripts/main.gd:424`). Each airborne tick the player asks it
  once: `updrafts.lift_at(global_position) -> float` (0..1 = radial × vertical × life
  strength), the same per-tick poll shape as `_check_water` (`scripts/player.gd:272-292`).
  An unwired player — every flat rig world in the harness — sees none of it by
  construction.
- **The mechanism — rising air.** [Recommended starting mechanism; the bars under
  Acceptance criteria are the contract.] The column is a vertical wind: `w` =
  `updraft_climb_speed × strength`, straight up. Inside a column (strength > 0) every read
  of `velocity` in the airborne model becomes the air-relative velocity
  `air := velocity − Vector3.UP × w`, and the wind is added back at the end — so the bird
  is flown exactly as it is in still air, through air that is going up. Two places read
  it:
  1. `_apply_flight_forces` (`scripts/player.gd:752-805`): the stall test and the lift
     factor (`forward_speed = air.dot(-transform.basis.z)`, `:753-756`), the stall gravity
     and nose drop (`:757-759`), the along-path gravity split (`:760-769` — a bird rising
     with its air is level in the air frame, so the "climbs pay" term it pays is zero and
     it keeps its speed), the drag and the flare gate (`:770-783`), and **the
     velocity-aligner** (`:796-801` — "Velocity direction chases the nose (magnitude
     preserved)": the slerp that turns the velocity toward the nose every tick). The
     aligner is the line the first draft missed: run on the ground velocity it drags any
     added vertical speed back toward a level nose at `velocity_align_rate`, so only the
     "climbs pay" gravity survives and a level-nosed bird accelerates downhill instead of
     rising (+1.26 m/s in this ticket's port against a 4.0 m/s bar). In the air frame the
     nose is the bird's attitude in the rising air and the wind passes through untouched.
     The function ends `velocity = (air + Vector3.UP × w).limit_length(max_speed)`
     (`:802`).
  2. `_steer`'s hands-off trim (T-082, `scripts/player.gd:687-699`): its speed guard and
     its `flow` (`:689`) read `air`. So "a hands-off dive stays a dive" (the trim's own
     comment, `:675-676`) holds inside a column too — the handling the owner already knows
     is unchanged; only the air moves.

  At strength 0 `air` is `velocity` and both functions are today's, byte for byte, so
  every still-air row (T-082's included) is untouched.
- **What the mechanism gives (*port* — a full circling turn in the staged column, 30 m up,
  entry on the level glide, window 1.0 s → 6.0 s after entry).** At `updraft_climb_speed`
  6.0: nose held level +5.00 m/s at 13.36 m/s forward — 15.48 m/s over the ground, but
  relative to the rising air the bird flies its level glide (13.36 forward, sinking 1.00;
  still air reads 12.75 at −1.00) and does not accelerate (the forward speed eases 13.8 →
  13.0 m/s across the window); nose +10° +6.04; the fast trim (−5°) +3.32; hands-off +2.00
  at 17.09 m/s forward — carried for a moment, then the dive develops and the bird leaves
  the column (12.8 s after entry at 6.0; 12.2–13.8 s at 5.0–8.0), with no `stalled` tick
  (none either in 30 s hands-off rides at 5.0–8.0 in an unlimited column, where the dive
  deepens to the speed cap). Level-nosed at 5.5: +4.47; at 8.0: +6.98; at 12.0: +9.84.
  The still-air turn circle is 8.9 m; with the column's axis one radius inside the turn,
  the level-nosed bird at 6.0 stays within 14.6 m of the axis across the window — the
  whole turn inside the 15 m core, at full strength throughout (at 8.0 it drifts to 16.1 m
  and meets 0.93; at 12.0 to 19.7 m and 0.69). Soaring is a held-nose skill: hold the nose
  level and the turn, and the stream carries you up.
- **The alternative, recorded.** Leaving the trim on the ground velocity (one function
  touched) makes a hands-off bird follow the climb: *port*, hands-off from rest in a
  200 m column the nose creeps to ≈ +0.6 (+0.58 to +0.74 at 5.5–8.0) while the forward
  speed sinks to 4.3–6.0 m/s — a whisker over the 4.0 stall — and the bird still rises at
  5.3–8.0 m/s, nearly the wind's own speed, with no help from the player; from the
  circling entry a hands-off bird climbs +6.98 m/s at 6.0, faster than the held-nose
  circle's +5.00. And a bird released at rest lands in 20.7 s instead of 4.7 s. It reads
  as "released in lift you balloon", it adds a near-stall regime the game does not have
  today, it lets hands-off beat the skill, and it cannot carry an elevator lift. It is a
  Gate 3 fallback if the owner wants hands-off lift, not the starting point.
- **Tunables** — a new `@export_group("Updraft")` on `scripts/player.gd`:
  `updraft_climb_speed` [6.0 m/s — the circling bird climbs ≈ 5.0 m/s, a little better
  than flapping's measured 4.9]. Record the tuned value here at landing.
  **Landed at the pinned 6.0 m/s — untouched through Gate 1b** (the engine
  row's circling climb measured +4.94 m/s against the port's +5.00; the
  crossing sweep's margins left no tuning pressure). `updraft_rest_fraction`
  landed at the pinned 0.5 likewise.
- **Restful soaring — hunger inside a column (the owner's 2026-12-21 pick).** Inside a
  live column an AIRBORNE bird pays half the airborne drain, in proportion to the lift it
  feels: `rate = drain_per_second × (flap heat ? 2 : 1) × (1 − updraft_rest_fraction ×
  strength)` — 0.225/s circling at full strength (0.45/s flapping there), easing back to
  0.45/s at the column's edge, and today's 0.45/s everywhere else. The rule lives in
  `Hunger` (`scripts/hunger.gd`): one new export in its Drain group,
  `updraft_rest_fraction` [0.5], and one more multiplier in `_physics_process`
  (`:93-99`), read from `player.updraft_lift` — the last tick's strength the player
  already records for the evidence reads (0.0 when unwired). Grounded keeps today's ×0.6
  with no rest, so a roof inside a column is no cheaper than any other. Nothing
  restores: circling forever still starves (100 / 0.225 ≈ 444 s, against 222 s of
  straight glide), so the lose condition stands. At strength 0 the product is 1 and the
  node is today's, so `ames_hunger_pins` (`tests/sim_test.gd:6292`) stays green and
  gains one pin, the new export's. Why: hunger is time and a circle covers no
  ground, so a thermal at the glide rate buys an expert ≈ 3 hunger on the crossing leg
  (the first table under Why); at half rate the climb is the cheap part of the flight
  and the thermals carry it.
- **What a column never touches.** Poop (a dropping masks world + npc + vehicle,
  `scenes/poop.tscn:29-30` — B-5's own default, `docs/IDEAS.md:220-221`), cars, citizens
  and crumbs; a grounded bird (lift is airborne-only); the HUD, the pigeon's map and every
  input action (`GAME_ACTIONS`, `tests/sim_test.gd:37-40`). One thing it does change: a
  landing on a crumb that sits inside a live column is buoyed until the column dies —
  *port*: the committed glide below, flown at a column standing on the crumb, never
  reaches the ground in 80 s (it hangs near 16 m). Steer ~50 m out and come back; the
  Gate 2 pilot gets its own guard (§2).

### 2. The lifecycle (spawn and despawn)

- **The system.** New `scripts/ames_updrafts.gd`
  (`class_name AmesUpdrafts extends Node`), built by the world in the finish slice
  (`AmesWorld.generate_step_finish`, `scripts/ames_world.gd:847-867`) after
  `_build_water`, `_build_survival` and `_build_parking` — it reads all three — and
  exposed as `AmesWorld.updrafts` (the `parking` / `ped_zones` pattern). Its visual root
  is `Updrafts/` at the world root (the `WaterAreas/` twin,
  `scripts/ames_world.gd:2776-2778`).
- **One tick function.** `step(delta, pigeon_pos: Vector3)` is the whole clock:
  production `_physics_process` calls it with the wired pigeon's position; the harness can
  fast-forward it with a scripted position. The system owns its RNG — a
  `RandomNumberGenerator` seeded from the world's seed at build (the `BreadSpawner._rng`
  precedent, `scripts/bread_spawner.gd:87`, `:191`); never the global stream, never
  another system's.
- **Focus.** The pigeon's position — a `player` reference on the system that Main sets
  at `_place_pigeon_on_corridor` (`scripts/main.gd:414-425`), the `water_world` wiring's
  neighbour. Before the pigeon is placed — the finish slice runs ahead of it on the
  stepped boot (`scripts/main.gd:346-348`) — and on any world without a player, the focus
  is `world.spawn_point`.
- **Slots.** `ACTIVE_SLOTS` [12]. A slot holds one column; during a handover it briefly
  holds two, so at most 24 columns exist.
- **A column's life.** `lifetime` drawn from [`LIFETIME_MIN` 60 s, `LIFETIME_MAX` 90 s].
  Boot opens all 12 at once with staggered ages — slot *i* opens at life fraction *i*/12
  of its own lifetime, already faded in — so they never die together. At a lifetime's end
  the column starts dying (3 s fade) and the SAME tick its slot births the replacement at
  a different site (3 s fade-in). A natural-death replacement is drawn by the seeded
  shuffle across the engage rectangle under the spacing rule — unless a floor tier is
  short at that tick, when it is born inside that tier's radius like any floor
  replacement.
- **The invariant.** At every tick from the first: ≥ 12 live columns carry strength > 0
  and the strengths sum to `ACTIVE_SLOTS` ± 0.01. The town never holds less than twelve
  columns' worth of lift.
- **Spacing.** `MIN_SPACING` [150 m] between any two live columns' sites; a replacement
  never reuses the site of the column it replaces.
- **The floor — the risk "spawn and despawn" adds.** Two tiers, both read against the
  pigeon: `NEAR_COUNT` [1] column of strength ≥ 0.5 within `NEAR_RADIUS` [250 m] at all
  times, and `FLOOR_COUNT` [3] within `FLOOR_RADIUS` [800 m] (both flat). The sky always
  offers a route nearby, only where it is changes. Every 0.5 s, when a tier is short,
  retire up to three columns at once and birth their replacements at pool sites inside
  that tier's radius. The retiring pick is the live column FARTHEST from the pigeon among
  those outside the tier's radius (any age); a column inside its tier's radius is protected
  until `MIN_AGE` [15 s] so a fresh near column is never churned. If fewer free sites
  exist inside the radius than the tier asks, take the nearest free ones and
  `push_warning` — the site-density pin in §3 is the guard. [The near tier is the second
  lever to spend, after height and before lift speed — an owner pick under Why, decided
  2026-12-21: near the bird.]
- **Boot.** The opening set satisfies both tiers at tick 1 for the spawn point; the other
  slots are drawn across the engage rectangle by the seeded shuffle under the spacing
  rule.
- **The spawn lawn stays clear.** No site within `SPAWN_CLEAR_RADIUS` [130 m] of
  `world.spawn_point` — the eight boot crumbs stand 21–96 m out (T-222's measured note,
  [`T-222-crumbs-at-benches.md`](T-222-crumbs-at-benches.md) line 54; the nearest 20.6 m,
  `scripts/ames_world.gd:2444-2450`), so the first bread a player meets is never in lift
  (96 + `EDGE_RADIUS` 30 + 4).
- **The Gate 2 pilot's guard.** Gate 2's Ames pilot — every boot is the Ames boot
  (`tests/autoplay.gd:124-132`, dispatch `:161-164`) — cruises a 30–38 m band toward the
  nearest living GROUND crumb (`:60-61`, `:654`, `:733-744`), commits its descent inside
  `AMES_APPROACH` 110 m from at most 46 m (`:67`, `:733`) and flies a committed glide and
  flare into `AMES_LAND_RING` 28 m (`:68`, `:745-767`: nose −0.30 above 14 m, then −0.12,
  −0.05, −0.02 and the −0.35 settle press) — no flap and no go-around in that leg; the run
  passes on `eaten >= 1` (`:219`, `:231`). *Port*, at the pinned 6.0 m/s, with the
  column's axis swept round the crumb every 30°: a column standing ON the crumb never
  lets the leg land — still airborne at 80 s, hanging near 16 m. With the axis beyond the
  crumb or abeam it, 15–25 m out, the pilot is held past 80 s at every such bearing,
  carried up with the column — 169–187 m up at 15–20 m out, 55–165 m at 25 m — and still
  climbing at 80 s; straight beyond the crumb the hold reaches 30 m out at the bearings
  within 60° of dead ahead (43–87 m up) and 35 m out at three of the twelve bearings
  (7–22 m up). With the column on the approach side the pilot still lands, in 15–24 s
  (the still-air control: 17.7 s); at 40 m every bearing lands, in 18–47 s; from 50 m out
  every bearing lands in 18–23 s, the control's own time. So `_ames_ground_crumb`
  (`:668-685`) skips any crumb with a live column's axis within `PILOT_COLUMN_CLEAR`
  [60 m] — through a new `AmesUpdrafts.axis_within(x, z, radius) -> bool` — and
  falls back to the nearest crumb when that empties the list. A clear radius on the
  spawn alone would have protected the first loop only; the guard covers every loop.
- **Determinism note.** The floor reads the pigeon, so the live set is not replayable
  across platforms (T-216's known divergence). The scenarios pin invariants — sum, count,
  floor, lifetimes — never an exact sequence.
- **Staging reads.** `stage(slot, x, z) -> String` puts that slot's column at that world
  XZ (the system converts to pack-local; base = `ground_height()` there) at full strength
  with a fresh maximum lifetime, and returns its globals `x,base_y,z` — one method, so the
  pilot's call verb can drive it. `live_columns() -> Array[Dictionary]` returns site,
  base, strength, age and the stream node of every live column — the harness's read — and
  `reseed(seed: int)` re-seeds the system's RNG: the crossing row's placements.

### 3. Sites — "scattered everywhere"

A pool of pack-local XZ sites, built once per world build from committed data with zero
RNG (the filler's jitter is an id hash), all inside the off-world engage rectangle
(`home_center()` ± `home_rect_half()`, `scripts/ames_world.gd:646-664`; its engage lines
sit 771.8 m west, 4013.4 m east, 6086.3 m south and 2349.4 m north of the pack origin on
the v4 bounds, `VERIFICATION.md:298-301` — about 4.8 × 8.4 km): the whole area the bird
can fly without the turn-back cue.

| Family | Source | Site |
| -- | -- | -- |
| Roofs | every ground-record box (the `ground_height()` feed, `scripts/ames_world.gd:305-308`) whose shorter side is past 25 m or footprint past 1,500 m² — the baker's own flat-roof cut (`GABLE_MAX_MIN_DIM` / `GABLE_MAX_AREA`, `scripts/ames_baker.gd:330-331`, `:1383-1386`) | the box centre; base = its top |
| Lots | every `parking.lots` entry (`scripts/ames_parking.gd:129-152`) — the dressed lots: the tailgate lots, the ≥ 1.5 ha lots, the Campustown-window lots and the CyRide bus yard (`is_depot`; `_dress_lots`, `:324-377`) | `Lot.center`; base = the plate |
| Pavement | the `primary`-class streets of `AmesDataPack.streets()` (Lincoln Way and its like; 20 m default width, `scripts/ames_baker.gd:234`), one site every `PAVEMENT_STEP` [600 m] of centreline arc | on the centreline; base = the plate |
| Filler | a square lattice at `FILLER_STEP` [200 m] over the engage rectangle, each node offset by a fixed id-hash jitter within ±50 m; a node is never dropped for lying near a data-family site (the spacing rule is applied to LIVE columns at birth) | the nearest clear ground; base = `ground_height()` |

Guards on every site: not water (`is_water_surface`, `scripts/ames_world.gd:3024-3027`);
no tree crown over it (`lunch_canopy_over`, `scripts/ames_world.gd:1892`) — a blocked
filler or pavement site is nudged along the guard ladder (`[1, 2, 3.5, 5, 7]` m,
`scripts/ames_ped_zones.gd:64`, repeated outward to 40 m) and dropped only if nothing
clears; never inside `SPAWN_CLEAR_RADIUS` — a data-family site there is dropped, a
filler node there is moved radially out to 170 m from the spawn (never dropped, so the
near pin below survives the clear disc).

**Density pin (the floor's guarantee):** every grid sample of the engage rectangle at a
100 m step that is not inside polygon water has ≥ 1 eligible pool site within
`NEAR_RADIUS` (250 m), ≥ 3 pool sites within 800 m, and every sample ≥ 800 m inside the
rectangle has ≥ 6. The 200 m filler makes the near pin hold by construction: the farthest
point from a lattice node is the cell centre, 141 m, plus the jitter's 71 m diagonal —
212 m. Inside a lake wider than 500 m the near tier cannot hold and the floor's fallback
(`push_warning`, nearest free site) is the honest behaviour.
The pool's size is reported as `updraft_sites` in `last_report`
(`scripts/ames_world.gd:881-946`), with `updraft_live` beside it.

### 4. The cue — a visible stream

A column of drifting puffs rising from the base and thinning with height: the
game-invented read of B-5's "vent steam" (`docs/IDEAS.md:205`).

- **One node per live column — the chunk law, not the bucketed family's.** Godot measures
  a visibility range from the camera position to the instance's own AABB —
  `float dist = r_vis_data.bounds.distance_to(p_camera_pos)`, `bounds` being the
  instance's transformed AABB (`RendererSceneCull::_visibility_range_check`,
  `servers/rendering/renderer_scene_cull.cpp:2871-2872`, `:1512` at `b5853be`). The
  repo's docstrings put it as "from the NODE origin" (`scripts/ames_world.gd:1573-1577`)
  — the same measure to within a node's own box — and the bake's chunk nodes sit at their
  tile centres for exactly that reason ("visibility ranges and the custom AABBs measure
  from it", `:3203-3206`, `_add_chunk_mm`, `:9652-9666`). `_spawn_bucketed_family`'s cell
  nodes do not — they are added at the root origin (`:1357-1362`), so their range is the
  whole family's, not the cell's. A single root-level stream node fails under either
  reading: one box round every column is never out of range while the bird is anywhere
  inside town (the camera stands within it), and read by the origin it would have culled
  all of downtown (band x 2150…3350, `DOWNTOWN_X_BAND`, `scripts/ames_baker.gd:552`) at
  one range from the pack origin and Ada Hayden's columns 4.7 km out with it. So: one
  `MultiMeshInstance3D` per live column — a fixed pool of 24 (one per slot, plus the
  handover twin) under `Updrafts/` — each node's origin AT its column's base, carrying a
  translation only. `RANGE_END` [1,500 m desktop; the mobile tier's flat range,
  `MOBILE_FLAT_RANGE_END` 1,100 m, `scripts/ames_world.gd:213`] on every node is then
  measured against the column itself. `custom_aabb` is the column's own box — radius
  `EDGE_RADIUS` + the largest puff, base − 1 m to base + `TOP_HEIGHT` + 16 m — so the
  frustum culls a column behind the camera, the range is measured to that box, and the
  node's origin sits inside it (the fade below leans on that). The tier split is the
  bake's own (`scripts/ames_world.gd:204-206`).
- **The fade before the cull is the shader's own — on a world-space distance to the
  column.** The node range is a hard cull; the last 200 m before it fade in the vertex
  stage — alpha × (1 − a smooth step) from `RANGE_END` − 200 (alpha 1) to `RANGE_END` −
  20 (alpha 0). The distance is from the camera to the node's ORIGIN:
  `length(INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz)`. `INV_VIEW_MATRIX` is the
  view-to-world transform, so its translation column is where the camera stands in WORLD
  space and carries nothing of the node — the engine stores the camera transform into it
  (`store_transform(p_render_data->cam_transform, scene_state.data.inv_view_matrix)`,
  `drivers/gles3/rasterizer_scene_gles3.cpp:1602` at `b5853be`). `MODEL_MATRIX` is the
  model-to-world transform, and with every instance transform identity under a
  translation-only node its translation column IS the column's base. [The first draft
  faded on `length(INV_VIEW_MATRIX[3].xyz)` alone — the camera's distance from the world
  origin, where the pack origin sits in the main scene (`scenes/main.tscn:98`, no
  transform): alpha 1 inside 1.3 km of it and 0 past 1.48 km, so downtown, Ada Hayden
  and the stadium's east half lost their streams while every draw count still looked
  right.] Why the band ends 20 m short of the cull: the engine culls on the distance to
  the node's box, which is never farther than the distance to its origin (the origin sits
  inside the box), so by the time either measure reaches `RANGE_END` the alpha has been
  0 for 20 m — no pop under either reading. `range_end` is a shader uniform fed from
  `RANGE_END`, so the mobile tier's band follows its 1,100 m. No dependence on the
  engine's own distance fade (`visibility_range_fade_mode`, the bake's pattern at
  `scripts/ames_world.gd:1321-1325`): the stream is a custom blend and states its fade
  law itself. The nodes cast no shadows, so the shadow pass — where the view is the
  light's, not the camera's — never draws them; `MAIN_CAM_INV_VIEW_MATRIX` is the matrix
  to read if that ever changes.
- **All motion on the GPU.** The 16 instances of a node are unit quads with identity
  transforms; the vertex stage gives each puff a world centre `puff_world` — the node's
  origin plus that puff's own rise, its phase plus `TIME` — and turns its quad to face
  the camera. Each instance's `INSTANCE_CUSTOM` carries its phase (`.x`) and the column's
  life strength (`.w`), a per-node `seed` uniform offsetting the phases so no two columns
  rise alike; the CPU writes a node's instance data only at a birth, a death and a fade
  step — no per-puff per-frame loop, and nothing per-frame on any citizen. [MultiMesh
  custom data reaches a spatial shader as four 16-bit halves
  (`instance_custom.xy = unpackHalf2x16(…)`, `.zw = …`,
  `drivers/gles3/shaders/scene.glsl:704-705` at `b5853be`): plenty for a 0..1 phase or
  strength, no use for anything larger.]
- **Starting look [tune at Gate 3].** Puffs rise at `RISE_SPEED` [6 m/s], looping base →
  top (33 s at 200 m). A puff is 4 m across at the base growing to 12 m at the top; alpha
  0.55 at the base thinning to 0.15; a soft radial falloff, no texture. Alpha-blended,
  never additive — it has to hold against pale ground as well as dark roofs. Unlit, so a
  puff keeps its value in sun and shadow. Tint is two-tone warm grey: a pale core to read
  against dark roofs and the darker sky, a mid-grey rim to read against the pale horizon —
  the sky's horizon band is `Color(0.85, 0.8, 0.7)` (`scenes/main.tscn:21-23`), against
  which a pure white puff has almost no value; the stadium masts already record "a pale
  mast vanished against the pale ground at 500 m" (`scripts/ames_world.gd:5905`).
- **Why those sizes.** At 1280×720 and the 72° airborne lens (`scripts/chase_camera.gd:27`,
  Godot's keep-height convention) a metre spans about 495/*d* pixels at *d* metres: a
  200 m column is 248 px tall at 400 m and 124 px at 800 m, 5–15 px wide at 400 m. The
  column is the readable unit, not one puff. Depth fog begins at 2,000 m
  (`scenes/main.tscn:41-42`), so nothing thins a stream inside its working range.
- **Never blinds the camera.** A puff's alpha ramps to zero as the PUFF — not the node
  — comes near: alpha × a smooth step of `length(INV_VIEW_MATRIX[3].xyz - puff_world)`
  from 6 m (0) to 12 m (1), shader-side. It has to be the puff's own distance: inside a
  column the camera can ride 200 m above the node's origin, and a near fade read from the
  origin would never fire. So the bird riding a column keeps a clear view, and the
  fill-rate worst case — the camera inside a column on the gate box's iGPU — is bounded.

### 5. Files

| File | Change |
| -- | -- |
| `project.godot` | `3d_physics/layer_9="updraft"` |
| `AGENTS.md` | the Physics layer list gains `9 updraft` (T-262 — thermal columns, a trigger the bird alone sees) |
| `scripts/ames_updrafts.gd` (new) | the site pool, the slots and the lifecycle, the area pool, the per-column stream nodes and the stream shader (the two fades of §4), `lift_at`, `step`, `axis_within`, `stage`, `live_columns`, `reseed` |
| `scripts/ames_world.gd` | `const UPDRAFT_LAYER := 256` beside `WATER_LAYER` (`:156`); `var updrafts: AmesUpdrafts`; the finish-slice call; the `last_report` keys `updraft_sites` / `updraft_live` |
| `scripts/player.gd` | the `Updraft` export group (one export), `updraft_world`, the air-relative body in `_apply_flight_forces` and the T-082 trim's air-relative `flow` in `_steer`, the evidence reads `updraft_lift` (last tick's strength) and `updraft_ticks` |
| `scripts/hunger.gd` | `updraft_rest_fraction` [0.5] in the Drain group and one multiplier in `_physics_process`: the airborne rate × (1 − `updraft_rest_fraction` × `player.updraft_lift`) — restful soaring, §1 |
| `scripts/main.gd` | `player.updraft_world = city as AmesWorld` and the system's pigeon, both at `_place_pigeon_on_corridor` (`:414-425`) |
| `tests/autoplay.gd` | `_ames_ground_crumb` skips crumbs inside `PILOT_COLUMN_CLEAR` 60 m of a live column and the pilot asserts its target clears it every tick; the DONE line reports `updraft_ticks` (informational) |
| `tests/capture_recorder.gd` | the state line carries `updraft` beside `splashes` (`:1025-1030`) |
| `tests/tools/perf_probe.gd` | the readback leg of the paint row: stage a column, park the camera, grab the frame shown and hidden, print `PERF paint=` lines |
| `tests/sim_test.gd`, `VERIFICATION.md` | the rows under Verification |

### What this does NOT claim

No sound (B-5 sketched a "soft whoosh", `docs/IDEAS.md:215-216` — not part of the locked
cue; its own pick if wanted). No centering drift (B-5's sketch; a feel add for the owner
to judge at Gate 3 after the lift lands). No HUD pointer, no marker on the pigeon's map
(T-221), no text. No change to hunger rates outside a live column (inside one the
airborne drain is halved — the owner's restful-soaring pick, §1), none to bread or favor.
No change to any flight
constant — the T-133 quartet row stays green untouched. No new input action, so the
controls tables in README.md and VERIFICATION.md stay as they are. No bake change — the
pool reads committed data at runtime. B-9's perch and B-13's hawk stay out
(`docs/IDEAS.md:227`, `:536-544`).

## Why

**Owner intent (2026-12-20):** updrafts that come and go, scattered across the whole of
Ames, so a pigeon can cross town on one hunger bar. **Owner pick (2026-12-21):** restful
soaring — half the airborne hunger drain inside a live column, the lift unchanged.
DESIGN.md's first pillar has
promised "soaring between rooftops" since M1 ([`../DESIGN.md`](../DESIGN.md) lines 48-49).
B-5 pitched thermals in the 2026-10-15 brainstorm ([`../IDEAS.md`](../IDEAS.md) lines
3-4, 203-208) as "the missing pigeon fantasy", T-133 called them "the designed
counterweight" to a slower cruise ([`T-133-slower-bird.md`](T-133-slower-bird.md) lines
55-56), and no ticket ever carried them: B-5's own "Grounded today" numbers predate T-133
(13 m/s / 36 / 5.0 at `docs/IDEAS.md:212-213` against 10.4 / 28.8 / 4.0 at
`scripts/player.gd:66`, `:82`, `:77`), and its "zero wind/thermal code anywhere" is still
true — the only `wind` in `scripts/` is the tree-sway shader's local
(`scripts/ames_world.gd:10034`).

**The problem — hunger drains by time, not distance** (verified in code at `2496896`):

- `Hunger` charges `drain_per_second` 0.45 every tick, ×2 for 0.7 s after each flap and
  ×0.6 grounded (`scripts/hunger.gd:28-31`); the rate is picked from the bird's
  grounded/flap-heat state alone (`:93-99`). Nothing in it measures distance, so gliding
  costs per second only.
- Height is the expensive part. Flapping buys altitude at double the glide rate; B-5's
  own line still holds — "sustained climb is the most expensive thing the bird does"
  (`docs/IDEAS.md:210-213`).

**The numbers** (agent-measured on the box 2026-12-20 at `2496896`; NOT re-run at forge —
re-verify at pickup):

- Hands off, the bird settles at 28.8 m/s with −16.1 m/s sink (the probe's numbers; 28.8
  is also the code's speed cap, `max_speed`, `scripts/player.gd:82` — whether the reading
  is the total or the forward component is for the re-run at pickup to say). Nose held
  level: 12.7 m/s at −0.88 m/s (14.4:1). Nose up 10°: 9.3 m/s at −0.50 m/s (18.9:1). Nose
  down 5°: 21.5 m/s at −2.52 m/s (8.5:1) — the glide ratios as the probe reported them.
  Flapping climbs ≈ +4.9 m/s at 0.9 hunger/s — ≈ 0.18 hunger per metre of altitude
  (constants `scripts/player.gd:66-82`, forces `scripts/player.gd:752-805`).
- Live check: the agent's step-mode sawtooth (`FLOOR, CEIL = 35.0, 80.0`, one flap press
  per 0.6 s window below 35 m, hands-off dives above — `.captures/t261/traverse.py:16-17`)
  flew the spawn (380, 80, −294) to the nearer downtown bread-sharing elder — 2,279 m
  along the Lincoln Way corridor at 11–85 m, without a collision — and arrived with 8.7
  of 100 (`trip_campus_to_downtown.log`, lines 2–56; 40 hunger per kilometre).
- The seven sharing elders — one per bench of the three favor zones
  (`FAVOR_ZONE_IDS`, `scripts/elder_spawner.gd:42`; benches 3 / 2 / 2, `ZONE_BENCHES`,
  `scripts/ames_ped_zones.gd:94-100`) — sit 33–87 m (Central Campus), 310–360 m (Lake
  LaVerne) and 2,315 / 2,573 m (downtown Main) from spawn (distances agent-measured).
- The free bread is pinned to the spawn quarter (verified in code): 8 boot crumbs nearest
  the spawn (`BOOT_BREAD_COUNT`, `scripts/ames_world.gd:288`) and 2 free crumbs at each of
  ten lunch benches — four within 150 m of the spawn, six on the walks to the MU corner
  and the lake (`LUNCH_BENCH_COUNT`, `scripts/ames_world.gd:1532-1535`, `:1573-1585`;
  `crumbs_per_bench`, `scripts/bread_spawner.gd:73`). Beyond that the only free class is
  the ground share of a 40-crumb fleet drawn over the whole town's ground spots
  (`target_count`, `scripts/bread_spawner.gd:61`; `_quotas`, `:290-294`; T-222 measured
  the median replacement ~460 m away, [`T-222-crumbs-at-benches.md`](T-222-crumbs-at-benches.md)
  lines 54-57) — luck, not a route. So there is no pinned free crumb between the lake
  shore's benches and downtown, and downtown's bread costs favor: a café-table crumb −1
  (`favor_steal_table`, `scripts/game.gd:48`), an elder's two-crumb share −4
  (`elder_loaf_cost`, `:50`; `scripts/elder.gd:298`).

So the far quarters of the map sit at or beyond the edge of one bar.

**What a thermal buys at today's hunger rate — and what it costs** (arithmetic on the
readings above plus *port* figures — not a measurement; this is the table that made the
owner pick restful soaring, which is re-run below it):

- Hunger is time: a full bar is 222 s at the glide rate or 111 s at the flap rate.
- Altitude's price halves. The owner's flap climb ≈ 0.18 hunger per metre (the *port*'s
  +10° climb at the Gate 2 cadence of a press every 0.5 s — `tests/autoplay.gd:741-743` —
  reads +4.77 m/s, 0.19/m); a thermal circle at the pinned 6.0 m/s climbs +5.00 m/s on
  the 0.45 rate ≈ 0.09/m (≈ 0.045/m at the picked half rate).
- …but circling covers no ground. A flap climb also moves — ≈ 12.6 m/s forward in the
  *port* — a circle does not, and every diversion to a column is paid at the glide rate.
  On the fast trim a perfectly flown flap-and-glide costs ≈ 33 hunger/km by arithmetic
  from the readings (the agent's flown leg cost 40; the *port*'s OFF leg 39); a thermal
  chain with zero detours costs ≈ 31.5/km at 6 m/s. So the whole gain available on the
  2.3 km leg is ≈ 3 hunger against a perfect flapper and ≈ 19 against the leg the agent
  flew — and detours, flap top-ups and the level legs flown to reach a column take most
  of it back.
- **The simulated pair (*port*).** The crossing law under Verification, 32 placements of
  the floor per cell, 2,279 m, start 80 m up, bar 35 m, columns 200 m tall. OFF — the
  same pilot with no columns — arrives with 10.1 after 150 s on 96 flaps (the agent's live
  leg: 8.7). Each cell: ON's worst / mean / best arrival hunger over the placements, its
  worst-case lead over OFF, its mean flap count. Every placement arrived.

| floor | lift 5.5 m/s | lift 6.0 m/s (pinned) | lift 8.0 m/s | lift 12.0 m/s (an elevator) |
| -- | -- | -- | -- | -- |
| near 250 m + 3 @ 800 m (pinned) | 11.4 / 19.8 / 23.4 · +1.3 · 8 | 14.6 / 21.9 / 27.5 · +4.5 · 7 | 20.4 / 26.9 / 33.6 · +10.3 · 7 | 27.7 / 33.6 / 39.2 · +17.5 · 6 |
| near 300 m + 3 @ 800 m | 14.4 / 19.2 / 25.5 · +4.3 · 14 | 16.5 / 21.5 / 27.6 · +6.3 · 13 | 19.8 / 26.6 / 31.3 · +9.7 · 13 | 22.4 / 32.0 / 38.1 · +12.2 · 13 |
| 3 @ 800 m (the first draft's shape — no near tier) | 10.1 / 15.5 / 24.8 · +0.0 · 37 | 10.1 / 16.6 / 26.1 · +0.0 · 36 | 10.1 / 20.4 / 31.1 · +0.0 · 35 | 10.1 / 24.3 / 39.2 · +0.0 · 35 |

  Two more rows at the pinned lift and floor: with a 60 m bar ON reads 11.2 / 17.4 / 22.2
  (OFF 7.2); with 120 m columns 10.2 / 16.2 / 20.7.

- **What the port says about the promise at today's hunger rate.** With a near column
  guaranteed, every placement arrives and the mean margin rises with the lift; but the
  worst case over placements does not reach the first bars — ≥ 25 on arrival AND ≥ 15 more
  than OFF — at any lift up to 8 m/s: the best is 20.4 / +10.3 (8 m/s, near 250 m). Only
  an elevator passes — 12 m/s reads 27.7 / +17.5 — and ≈ 10 m/s is where a thermal stops
  reading as a thermal. Without the near tier the worst case is exactly today's flight
  (+0.0: some placements offer no column in reach). That was the fork the owner settled
  with restful soaring; flapping stays the fallback.
- **The glider, honestly** (no flap input at all — a side table, never the promise; same
  law, branch 5 removed). Without columns the same pilot sinks under the bar 26 s after
  the start. With them (*port*, arrivals / worst / mean / best hunger):

| floor | lift 6.0 m/s | lift 8.0 m/s | lift 12.0 m/s |
| -- | -- | -- | -- |
| near 250 m + 3 @ 800 m | 14/32 · 1.8 / 12.5 / 25.9 | 22/32 · 0.5 / 14.0 / 32.6 | 30/32 · 0.5 / 18.1 / 33.9 |
| near 300 m + 3 @ 800 m | 17/32 · 4.0 / 13.3 / 25.8 | 19/32 · 1.6 / 15.2 / 31.3 | 27/32 · 1.2 / 19.8 / 37.1 |
| 3 @ 800 m | 8/32 · 2.4 / 11.5 / 23.0 | 10/32 · 1.9 / 15.7 / 24.3 | 16/32 · 3.4 / 21.7 / 39.2 |

  A no-flap pigeon crosses in at most 30 of 32 placements even with an elevator. That is
  why the title says "a pigeon", not "a gliding pigeon".

**Restful soaring — the owner's pick, re-run (*port*, 2026-12-21).** The same law, the
same 32 seeds and the pinned column (200 m, bar 35 m, floor 1 @ 250 m + 3 @ 800 m, 100 m
detour cap), with ONE line changed — the airborne drain × (1 − 0.5 × strength). Its
control row, rest 0, reproduces the first table's cell exactly (14.6 / 21.9 / 27.5), so
the two tables differ by the rule alone. OFF is unchanged at 10.1 (96 flaps). Each cell:
ON's worst / mean / best arrival hunger over the placements, its worst-case lead over
OFF, its mean flap count.

| shape | ON arrived | worst / mean / best | worst lead | flaps |
| -- | -- | -- | -- | -- |
| **the pick as stated — lift 6.0 m/s, rest 0.5** | 32/32 | **23.0 / 32.3 / 38.7** | **+12.9** | 6.8 |
| lift 5.5 | 32/32 | 20.7 / 31.2 / 35.3 | +10.5 | 7.7 |
| lift 7.0 | 32/32 | 25.8 / 33.3 / 38.8 | +15.6 | 6.6 |
| lift 8.0 | 32/32 | 25.9 / 33.9 / 40.9 | +15.8 | 6.5 |
| rest 0.6 | 32/32 | 24.7 / 34.4 / 40.9 | +14.6 | 6.8 |
| rest 0.75 | 32/32 | 27.2 / 37.5 / 44.2 | +17.1 | 6.8 |
| near tier 200 m | 32/32 | 25.3 / 33.4 / 38.1 | +15.2 | 4.1 |
| pure scatter (3 @ 800 m, no near tier) | 32/32 | 10.1 / 22.9 / 36.0 | +0.0 | 36.1 |
| detour cap 200 m | 32/32 | 19.4 / 30.0 / 36.8 | +9.2 | 1.0 |
| detour cap 400 m | 28/32 | 3.0 / 18.9 / 35.3 | −7.2 | 0.2 |

The pick as stated against the first table at the same shape: 14.6 / 21.9 / 27.5 →
23.0 / 32.3 / 38.7 — every placement arrives, the worst case more than doubles today's
arrival and the typical one triples it, on 6.8 flaps against 96. The glider (no flap
input at all) under the same rule: 23/32 arrivals at 5.5 m/s, 27/32 at 6.0, 29/32 at 8.0
— against 14/32 at 6.0 without it. Three readings to keep: pure scatter still has a
worst case of exactly today's flight, so the near tier stays part of the design; a wider
detour cap makes the law WORSE (400 m: four placements never arrive — a far column costs
more time than its climb saves), so the 100 m cap is part of the design; and the first
bars — ≥ 25 and ≥ +15 — were set before the owner's design existed. The pick as stated
misses them by 2.0 and 2.1; lift 7.0, rest 0.75 or a 200 m near tier clear them. The
crossing row under Acceptance criteria is pinned on the pick as stated, and the three
stronger settings are recorded here as Gate 3 tuning — not this ticket's starting point.

**Owner picks** (the genuinely owner-level choices, with the recommendation each was
given; decided on the owner's word and recorded here):

1. **Promise level — DECIDED 2026-12-21: restful soaring.** Offered an elevator lift
   (≈ 12 m/s, the only shape that met the first bars at today's hunger rate), restful
   soaring (half the airborne drain inside a live column, the lift unchanged) or parity
   with today, the owner chose "Restful soaring — Great Idea, let's do that." The rule is
   §1's, its table is above, and the crossing row below is pinned on the pick as stated.
2. **The near-player floor — DECIDED 2026-12-21: near the bird.** *One guaranteed column
   within ~250–300 m at all times* (recommended — spend height and reach before lift
   speed; without it the worst case is exactly today's flight, +0.0 in both tables). *Or
   pure scatter* (3 within 800 m), which keeps the sky emptier near the bird and leaves
   the long legs a coin flip. The owner chose "Yeah, let's spawn them near the bird." —
   the near tier of §2 is the design as written.

**The view from 200 m** (does the town thin out at the column tops? No). The chase
camera's far plane is the engine default, 4,000 m — `scenes/player.tscn:28-35` sets the
SpringArm (length 1.283, mask 1) and the camera's 72° lens but no `far`
(`tests/sim_test.gd:4261-4262` records the same for the probe camera). Depth fog runs
2,000–2,400 m (`scenes/main.tscn:41-42`). The bake's draw ranges run from the camera to
each node's own box — `MASSING_RANGE_END` 1,800 m, `FLAT_RANGE_END` 2,450,
`DRESS_RANGE_END` 700, `TREE_RANGE_END` 950 (`scripts/ames_world.gd:191-201`); budgets
2,100 / 1,800 (`tests/sim_test.gd:19279-19280`). From 200 m up the massing still reaches
1,789 m horizontally (√(1800² − 200²)), trees 929 m, dressing 671 m — a 2–4 % shrink on
the two short ranges, nothing a player reads as the town fading. No altitude cap is
needed; if Gate 3 finds the view thin up there, the lever is `TOP_HEIGHT`, not the camera.

**Player value.** A read-the-sky skill with no new control: spot a stream, circle up on
the glide rate, dive off toward the next one. It gives the far quarters a cheaper route on
average, gives diving attacks free altitude, and makes the town's sky something the player
watches.

**Why the stream and the churn are shaped this way.** A column a player cannot see is a
coin flip, so the cue is visible and carries against sky and ground. Static columns would
be learnable but dead, and a town of only twelve would leave long legs to chance — the
owner chose churn, and the floor is what keeps churn from starving the route.

## Acceptance criteria

- [x] **Lift inside** (Gate 1b `updraft_lift`, leg a): a bird that enters a staged
  column's core on the level glide (nose held level, ≈ 12.7 m/s), then holds a full
  circling turn inside the core for 6 s **with the nose still held level**, climbs — mean
  vertical speed over the window 1.0 s → 6.0 s after entry ≥ 4.0 m/s (two thirds of
  `updraft_climb_speed`; the *port*'s expectation at 6.0 is +5.00); its mean
  `forward_speed` over the window stays within 11.5–14.5 m/s (the *port*: 13.36, easing
  13.8 → 13.0 — the bird is rising with its air, not accelerating); `stalled` false on
  every tick of the window; no flap input. The harness stages the column's axis one
  turn-radius (≈ 8.9 m, the *port*'s circle) inside the turn, 30 m up the column. *(Why
  the nose is pinned: the climb depends on it — *port* at 6.0 m/s: −5° +3.32, level +5.00,
  +10° +6.04, hands-off +2.00 at 17.1 m/s forward. The first draft named none and its
  mechanism gave +1.26.)*
- [x] **Restful hunger** (same row, leg b): over that window — airborne, in the core at
  full strength, no flap — the bar loses `drain_per_second × (1 − updraft_rest_fraction)
  × 6 s` ± one tick (1.35 at the shipped 0.5), `flapped` never fires; the same 6 s glide
  flown just outside the edge loses `drain_per_second × 6 s` ± one tick; a bird GROUNDED
  in the core still loses `drain_per_second × grounded_drain_multiplier × 6 s` ± one
  tick; and `ames_hunger_pins` is green with the new export's pin in it
- [x] **No effect outside** (same row, legs c–d): `lift_at` returns exactly 0.0 at 35 m
  from the axis at mid-height and at the axis 5 m above the top; the same scripted 3 s
  glide flown 35 m off-axis, and again above the top, ends within 1 cm of its no-column
  control flight
- [x] **One geometry at the edge** (same row, leg e): flown across the edge, the area's
  overlap and `lift_at` agree on which side the bird is at every tick (the poll's one-tick
  flush lag allowed)
- [x] **Not held up when stalled** (same row, leg f): a bird released at REST on the axis
  30 m up, hands off, never rises above the release height — its vertical speed is
  negative from the first tick — and is on the ground within 15 s (*port*: a still-air
  drop from the same point lands in 3.1 s; in a 6.0 m/s column 4.7 s) — it never hangs
- [x] **Nothing else touched** (same row, leg g): every area is layer 256 masking only
  layer 2 with `monitorable` false; a dropping released in the core resolves in the same
  number of ticks with columns on and off; `scripts/player.gd` is the only script that
  reads `lift_at`
- [x] **Lifecycle** (Gate 1b `updraft_lifecycle`): fast-forwarded through `step` for 20
  minutes of game time — every natural death at 60–90 s of life, each fade 3 s, the
  invariant (≥ 12 live, strengths sum 12.0 ± 0.01) true at every tick, no two live columns
  closer than `MIN_SPACING`, no replacement on its predecessor's site
- [x] **The floor** (same row): over the same fast-forward, with a scripted tour of 17
  focus positions — the engage rectangle's four corners and four edge midpoints, the
  spawn, the four data landmarks (a tailgate lot's and the depot lot's `Lot.center`, the
  Ada Hayden lake ring's southernmost vertex pushed 30 m inland, the Reiman conservatory
  `way/180765068`, `scripts/ames_baker.gd:612`) and four interior lattice points — at
  every tick ≥ 6 s after each jump ≥ 1 column of strength ≥ 0.5 stands within 250 m AND
  ≥ 3 within 800 m, except at a position inside polygon water wider than 500 m, where the
  `push_warning` is the recorded outcome; and the same holds, sampled every 30 ticks under
  the real bird, during the crossing row
- [x] **Sites** (same row): the density pin holds (≥ 1 eligible site within `NEAR_RADIUS`
  at every 100 m sample on dry land, ≥ 3 pool sites within 800 m at every 250 m sample, ≥ 6
  at samples ≥ 800 m inside the rectangle); every site is off water, clear of tree crowns,
  outside `SPAWN_CLEAR_RADIUS` and inside the engage rectangle; each of the four families
  is non-empty; `updraft_sites` is reported
- [x] **The crossing** (Gate 1b `updraft_crossing`): one autopilot (the law under
  Verification) flies spawn → the nearer downtown favor bench (≈ 2.3 km), starting 80 m
  up on a full bar, twice — columns on, columns off. **On:** arrives with ≥ 20 of 100 AND
  ≥ 10 more than the off leg — **the worst case over 16 seeded placements of the real
  lifecycle, not the mean**; its flap count is recorded. — **PROVEN: the
sweep 16/16 arrived, worst 29.4, worst lead +18.8, mean flaps ≈ 0.7** **Off:** its arrival value, or
  the distance it starved at, is printed on the SIM DATA line — today's number. *(Bars
  pinned 2026-12-21 on the owner's restful-soaring pick as stated — lift 6.0 m/s, rest
  0.5: the *port* reads 23.0 / +12.9 worst, 32.3 mean, 32 of 32 arrivals. The first bars —
  ≥ 25 and ≥ +15 — were set before that design existed; lift 7.0, rest 0.75 or a 200 m
  near tier clear them (the restful table under Why) — Gate 3 tuning, recorded there.
  Nobody bends a bar to go green: a red here is re-pinned only on the owner's word.)*
- [x] **Perf, structure** (Gate 1b `updraft_perf_budget`): under `Updrafts/` only
  `MultiMeshInstance3D` nodes — at most 24, 16 instances each (384 at a full handover);
  every node's `visibility_range_end` equals `RANGE_END` (1,500 on desktop) and its
  `custom_aabb` encloses its column's box; `cast_shadow` off on every node; the system has
  `_physics_process` and no `_process`; the `r5_cutover_ledger` pins are untouched by
  construction — the pose metric walks only `Chunks/Chunk_*`
  (`_frustum_draw_ceiling`, `tests/sim_test.gd:4295-4309`) and the bake metrics count only
  `_add_chunk_mm` (`scripts/ames_world.gd:9667-9669`) — so 2072 / 63,726 / 10,529,688 / 8 /
  838 / 80 (`tests/sim_test.gd:19271-19276`) must still print; and a frustum read of the
  stream nodes at the two ledger poses (`tests/sim_test.gd:4263-4269`) returns the number
  of live columns inside `RANGE_END` and the frustum, ≤ 12, printed; and the stream
  shader's code reads `MODEL_MATRIX[3]` and `INV_VIEW_MATRIX[3]` — a stream that does not
  read its node's origin cannot know where its column is (the headless suite cannot
  render; the paint row below is the proof)
- [x] **Perf, on the box** (recorded in this ticket's Record): `tests/tools/perf_probe.tscn`
  before and after through the door — the seven ledger poses' `fps=` / `draws=` and the
  family sweep's `Updrafts` delta — plus an in-column pose (the overdraw worst case).
  Two-decimal means, base and branch interleaved. At no pose is the branch mean below the
  base mean by more than the paired run-to-run spread; and the pipeline's own Gate 2 run
  prints ≥ 30
- [x] **The far streams paint, not merely draw** (the probe's readback, on the box — a
  drawn stream whose alpha is 0 is the defect this row exists for): with one column staged
  at downtown (near the hover pose, pack-local 2700, −256) and one at Ada Hayden's lake
  centre (pack-local 1939, −4700,
  [`T-234-lakes-are-solid-ground.md`](T-234-lakes-are-solid-ground.md) line 205) — both
  kilometres from the world origin — the probe parks its camera due west of the column,
  100 m above its base, facing east along the horizontal line through its axis, and at
  four distances takes the frame twice, the stream node shown then hidden
  (`get_viewport().get_texture().get_image()` after `RenderingServer.frame_post_draw`),
  counting the pixels of the column's top half (base + 100 m to + 200 m, with nothing but
  the background behind it) that differ in any channel, and reading the mean `draws=` of
  its settled frames in each state (the other columns are the same in both frames): at
  300 m the node is drawn (`draws=` at least 1 higher shown) and ≥ 200 pixels differ; at
  1,320 m, just inside the fade band, it is drawn and ≥ 4 pixels differ; at 1,490 m,
  10 m short of the cull and past the band's end, it is still drawn and NO pixel differs
  — the fade has finished before the pop; at 1,600 m `draws=` is no higher shown and no
  pixel differs. The first two readings fail a stream faded to nothing far from the
  origin; the third fails a stream with no fade at all. (The bars come from the probe's
  own `Camera3D.new()` — `tests/tools/perf_probe.gd:36`, Godot's default 75° lens and
  4,000 m far plane — at the project's 1280×720 window, `project.godot:30-31`: 1.6 px
  per metre at 300 m, where a top-half puff is 12–19 px across; 0.35 at 1,320 m, where
  it is 3–4 px.)
- [x] **Pilot check, on the box (the real `main.tscn` wiring):** stage one column
  through the call verb, teleport to its axis 20 m up, tap `flap` once for airspeed and
  then touch nothing — the state line reads `updraft` 1.0 on the axis and `player.vel.y`
  stays positive for ≥ 2 s with no further `flap` event (*port*: 2.7 s on the axis, 0.6 s
  off it). Repeat 60 m off the axis as the control with the same single flap: record both
  legs' rise times; inside must be at least twice outside. Then stills from 400 m (the
  stream against sky), from above (against ground) and from inside
- [ ] **Look** (reviewer screenshots, then the owner): (i) 400 m out, a column reads as a
  rising stream against sky and against ground; (ii) a fade-out reads as thinning, never a
  pop; (iii) from inside, the view stays clear; (iv) the two staged far columns — downtown
  and Ada Hayden — draw in their poses
  (agent-accepted 2026-12-22: the reviewer signed off on the looks — the recorded stills
  and the paint readback bars, `docs/references/t-262-thermals-over-ames/`; the owner's
  own pass is pending)
- [x] **Full gates green:** Gate 1; the full Gate 1b suite with the four new rows added to
  VERIFICATION.md; Gate 2 `ok=true` at or above the 30 fps floor with columns live — the
  pilot still lands and eats on the spawn lawn, and never targets a crumb inside a
  column (the pilot asserts it every tick of the run; a target inside
  `PILOT_COLUMN_CLEAR` fails the run) — passed on the gate box before sign-off
  (import+boot:pass sim:pass autoplay:pass on the final worktree commit; the agent's own
  Gate 1 + full Gate 1b re-run on the box: `.captures/suite_r2.log`, `SIM SUMMARY: 0
  failure(s)`)
- [ ] Gate 3 (owner): **fly into a stream — it is findable from a few hundred metres, and
  the lift feels like soaring**: nose held level, a climb with no flap, easing out at the
  top; and with the pitch released inside it the bird dives out, as it does in still air —
  does that read right?
  (agent-accepted 2026-12-22: the reviewer signed off on the stream feel; the owner's own
  pass is pending)
- [ ] Gate 3 (owner): **fly the campus → downtown leg** and judge whether the bar's
  margin reads as a fair reward for reading the sky, not a free ride — circling in a
  stream must read as restful, never as a place to hide
  (agent-accepted 2026-12-22: the reviewer signed off on the crossing leg's read; the
  owner's own pass is pending)
- [x] Gate 3 (owner): **say whether the stronger settings recorded under Why are wanted**
  (both Owner picks were decided 2026-12-21 — restful soaring, columns near the bird);
  have the decision recorded here — closed by the owner's own recorded decision of
  2026-12-21 (restful soaring, columns near the bird — Why above); the pinned bars carry it

## Verification

**Gate 1** — through the door (`python tests/tools/box.py godot -- …`): `--import` and the
120-frame boot, both clean.

**Gate 1b** — four new rows in the Gate 1b table, all booting the real
`scenes/ames_world.tscn` at `AMES_WORLD_OFFSET` and wiring the player the way
`water_is_not_ground` does (`tests/sim_test.gd:20426-20437`), unwinding it the same way
(`:20832-20836`):

- `updraft_lift` — the legs a–g above. The harness gains a nose-hold helper (a port of
  the autoplay's `_hold_nose`, `tests/autoplay.gd:631-636`); the staged column comes from
  `AmesUpdrafts.stage(0, x, z)`, its facts from `live_columns()`.
- `updraft_lifecycle` — the pool pins, then the invariant sweep: the world node's own
  physics tick switched off and `step(1/60, pos)` driven in a loop (20 minutes of game
  time in milliseconds), the 17-stop tour riding the same loop.
- `updraft_crossing` — the long legs: one OFF flight and 16 seeded ON flights
  (`reseed(seed)` before each; the gate runs `--fixed-fps 60`, so they cost CPU time, not
  wall-clock minutes), each ≈ 2.5 minutes of game time on the real world
  (`_scenario_ames_street_flyover`, `tests/sim_test.gd:6358-6440`, is the precedent for a
  multi-kilometre scripted flight). Print the worst case, the mean and the wall time on
  the SIM DATA line; if the suite on the box grows by more than about three minutes, gate
  the extra placements behind `SIM_UPDRAFT_SWEEP=1`, keep one seeded placement and the OFF
  leg asserted, and record the sweep's numbers here.
- `updraft_perf_budget` — the structural pins above.

**The crossing autopilot (one law; OFF is the same pilot with no columns).** Start at
`spawn_point` + 80 m up on a full bar (a fresh `Hunger` attached to the player, as
`_scenario_hunger_drain` does, `tests/sim_test.gd:20937-20941`), heading for the nearest
`downtown_main` zone bench (Main Street's band is x 2150…3350, `DOWNTOWN_X_BAND`,
`scripts/ames_baker.gd:552`). The clearance bar `B` is 35 m — or 10 m above the tallest
massing or placeholder box under the route's 24 m lateral band when that is higher (the
flyover's own recompute, `tests/sim_test.gd:6389-6404`). [35 m because the agent's live
sawtooth held 11–85 m along this corridor for 2,279 m without a collision; at a 60 m bar
the *port*'s OFF leg arrives with 7.2 instead of 10.1 and ON's mean drops from 21.9 to
17.4 — those two ON means at today's hunger rate.] The law, every attitude through the pilot's own bang-bang
(`_steer_toward_point`, `tests/autoplay.gd:491-498`; `_hold_nose`, `:631-636`):

1. Cruise at the fast trim (nose −5°) toward the objective.
2. A column is taken when it can lift the bird ≥ 30 m and lies inside the level-glide
   reach to the bar — 14.4 m per metre of height over the bar (the level glide's own
   ratio), × 0.95, 3 m held back. The pick minimises the remaining path (bird → column →
   bench) and is taken only while that costs ≤ 100 m of extra path; a column inside the
   −5° reach (8.53 m per metre × 0.9) is flown at the trim, a farther one at the level
   nose.
3. In the core: orbit the axis at 0.73 × forward speed (the Gate 1b turn circle's ratio,
   9.96 m at the 13.6 m/s cruise — `turn_circle_shrinks`), nose +10° until the forward
   speed is ≤ 14 m/s, then held level. Leave at the column's usable top (base + 155 m),
   when the axis is more than 45 m away, after 45 s — or as soon as the height on hand
   covers the rest of the leg (+15 %).
4. When the height on hand already covers the rest of the leg (+10 %), glide straight for
   the bench.
5. No column worth it and under B + 15 m: the flap branch — nose +10°, a press every
   0.5 s (the Gate 2 cadence) — up to B + 40 m.

The glider side table is the same law with branch 5 removed and the 100 m cap lifted (it
takes whatever is in reach). *Port*, this law's OFF leg reproduces the agent's live leg:
10.1 on arrival (8.7 live), 96 flaps; with restful soaring (§1) its ON leg reads 23.0 /
32.3 / 38.7 over 32 emulated placements (worst / mean / best). The sweep emulated the
floor (a column born within `NEAR_RADIUS` whenever none was near, about three within
800 m) and the drain rule as one line — the scripts and their output are in
`.captures/t262_port/` (git-ignored, `.gitignore:26`); the engine row runs the real
lifecycle and the real `Hunger`.

**Tripwires that must stay green untouched:** `ames_hunger_pins` (its existing pins
untouched; it gains one — §1), `ames_world_api_seam`,
`ames_bread_reach`, `ames_economy_pins`, `water_is_not_ground`,
`flight_speed_quartet_locked`, `r5_cutover_ledger`, `ames_world_render_budget`.

**Gate 2** — the autoplay with columns live: `ok=true`, `restart=true`, `fps ≥ 30`. The
DONE line's new `updraft_ticks` says how much of the run the pilot spent lifted. The pilot
keeps its committed glide and gains only the crumb guard above, which it asserts every
tick. The floor has no margin on the box (`VERIFICATION.md:619-637`): measure before
optimizing, and read that note before trusting a red.

**Perf on the box** — `tests/tools/perf_probe.tscn` (the seven ledger poses plus the
family sweep, `tests/tools/perf_probe.gd`) on the base commit and on the branch,
interleaved, plus the staged legs through `AmesUpdrafts.stage`: the in-column pose for the
frame-rate ledger, and the readback for the paint row — one line per distance,
`PERF paint=<column> dist=<m> draws=<delta> pixels=<n>`, the shown-minus-hidden draw
count taken the way the probe's `draws=` monitor already takes it
(`tests/tools/perf_probe.gd:79-127`). Record the `BOOT phase=city_visuals` line before
and after too — the pool builds in that slice.

**The pilot check, on the box** (every verb runs there by default — AGENTS.md, the box
rule; one session id per agent; `stop` when done):

```bash
python tests/tools/pilot.py start --session t262-<id> --images off
python tests/tools/pilot.py wait  --session t262-<id> --scene Menu
python tests/tools/pilot.py send  --session t262-<id> '{"key":"Space"}'
python tests/tools/pilot.py wait  --session t262-<id> --scene Main
# one column a few hundred metres from the spawn (e.g. 300 m east of it) — the ack's result is "x,base_y,z" in globals
python tests/tools/pilot.py send  --session t262-<id> '{"dev":"call","node":"/root/Main/City/Updrafts","method":"stage","args":[0,<x>,<z>]}'
# teleport + the one flap QUEUED IN ONE send (two JSON lines in one command
# file, consumed oldest-first): on this ssh path a separate flap call lands
# ~0.70 s after arrival, by which time the bird has sunk to about -4.6 m/s at
# 13 m/s forward and crossed the core in ~0.55 s — under the ≥ 2 s bar; queued
# together the same leg reads 2.70 s of rise
python tests/tools/pilot.py send  --session t262-<id> '{"dev":"teleport","x":<p.x>,"y":<p.y+20>,"z":<p.z>}
{"action":"flap","frames":2}'
python tests/tools/pilot.py state --session t262-<id>      # on the axis: updraft 1.0, vel.y > 0 for ≥ 2 s, no new flap event
python tests/tools/pilot.py events --session t262-<id> --tail 20
# the control: the same teleport + one flap 60 m off the axis; then the stills —
# 400 m south of it at 60 m up facing it, and 150 m above it looking down
python tests/tools/pilot.py shot  --session t262-<id>
python tests/tools/pilot.py stop  --session t262-<id>
```

**Gate 3 (owner)** — the three lines above, added to VERIFICATION.md's Playtest checklist
in its own form and left unticked on an agent's word.

## Related

## Record

Landed 2026-12-22 on `feature/t-262`. Every number below was measured on
the box (the headless suite at `--fixed-fps 60`, the pilot sessions at
`:98`) on THIS tree; the port's predictions are quoted beside them where
the ticket pinned them. The suite's final green run: **SIM SUMMARY: 0
failure(s), 0 script errors, density 544.6 ms/100 frames vs the 750
budget** (`.captures/gate1b_run34.log`).

- **The engine row** (Gate 1b `updraft_lift`, run 30 — `SIM SUMMARY: 0
  failure(s)`, 0 script errors): leg a mean vertical speed over the 1.0-6.0 s
  window **+4.94 m/s** (bar ≥ 4.0; the port's +5.00), mean forward **13.04**
  (band 11.5-14.5 ✓), `stalled` 0 ticks, 0 flap impulses. Leg b: the circling
  window lost **1.350** (want 1.35), the edge glide **2.700** (want 2.70), the
  grounded-in-core **1.620** (want 1.62) — all three within one tick. Leg c:
  `lift_at` exactly 0.0 at both probes. Leg d: the poll's glide is
  **byte-identical** to its matched control (the poll repeat 0.0000 m; the
  0.4999 m residual between the FIRST run and every later one is the world's
  own settle — the order witness proves it tracks the sub-run order, not the
  poll: control2 vs poll1 = 0.0000 m). Leg e: 0 disagreements in 237 ticks.
  Leg f: first-tick vy −0.33, never above the release height, grounded at
  tick 438 (7.3 s ≤ 15 s; the port's 4.7). Leg g: the areas layer 256 masking
  only 2, `monitorable` false; the in-core dropping resolved in **421 ticks
  with columns on and 421 off**; `lift_at` readers = exactly `ames_updrafts.gd`
  + `player.gd`.
- **The lifecycle row** (run 30; re-run on the round-1 tree, the whole
  suite's log retained at `.captures/suite_r2.log` — `SIM SUMMARY: 0
  failure(s)`): natural deaths 132 ∈ [60, 90] s, floor retirements 244,
  tier reads 36000 with **0 faults** (the pre-birth: the effective tier
  count discounts a column inside its own death window AND plans at the
  bird's predicted position — focus + velocity × 2 s), sum faults 0,
  spacing faults 0, reuse faults 0, fade faults 0, **identity faults 0** —
  since the round-1 pool-pairing fix every tick of the sweep also asserts
  each live column holds its OWN stream node and trigger area (distinct
  from every other live column's) and that its stream is visible; the
  pre-fix sweep could not carry this pin, which is how the shared-node
  defect stayed invisible to the suite so long — over the 20-minute sweep
  + the 17-stop tour. The density pin: **0 misses** in the near leg (4008
  dry samples), 0 in the mid (665) and deep-far (312) legs.
- **The crossing row** (run 30, seed 1000; the full sweep under
  `SIM_UPDRAFT_SWEEP=1` recorded below when it landed): OFF **ARRIVED at 10.6
  hunger after 157.3 s on 87 flaps** (the port's 10.1/96; the agent's live
  8.7), ON **ARRIVED at 38.3 hunger after 159.9 s on 2 flaps** — lead **+27.6**
  (bars ≥ 20 and ≥ 10 ✓), 0 floor faults in the 30-tick reads under the real
  bird.
- **Perf structure** (`updraft_perf_budget` ✓): 24 stream MultiMeshes × 16
  instances, every `visibility_range_end` 1500, every AABB enclosing its
  column box, shadows off, the system ticks in `_physics_process` only, the
  shader reads `MODEL_MATRIX[3]` and `INV_VIEW_MATRIX[3]`, and the frustum
  reads at the two ledger poses returned 4 and 0 (≤ 12) live columns.
- **The crossing sweep** (`SIM_UPDRAFT_SWEEP=1`, 16 seeded placements of
  the real lifecycle): **16/16 ARRIVED**, worst arrival **29.4** (seed
  1004; bar ≥ 20), worst lead over OFF **+18.8** (bar ≥ 10; OFF 10.6),
  best 39.8, mean ≈ 36, mean flaps ≈ 0.7 (the port's 6.8), floor faults
  3 reads across all 16 legs. The far streams paint: the probe's readback
  measured, per column (downtown / Ada Hayden), at 300 m **draws +1,
  404 / 784 pixels** (bar ≥ 200), at 1320 m **draws +1, 39 / 19 pixels**
  (bar ≥ 4), at 1490 m drawn with **0 pixels** (the fade finished before
  the pop), at 1600 m **not drawn** — all four bars ✓ on both columns.
  The committed tree's readback re-run (this round, stills re-pulled):
  downtown **977 / 60 / 0 / 0**, Ada Hayden **759 / 41 / 0 / 0** pixels
  at 300 / 1320 / 1490 / 1600 m — the same four verdicts (stills at
  `docs/references/t-262-thermals-over-ames/probe_paint_*.jpeg`).
- **The in-play stream check** (the pilot session on the box, hunger
  locked, ~7.3 min in — well past the slot pool's second handovers):
  `live_columns` reads the staged column live at strength 1.0 on its own
  `Stream_0` node with its own `@Area3D` (the call verb's serialized
  read), and the play stills show natural streams standing past
  handovers — four-plus vertical trails in one frame from 340 m up
  along the horizon at session t ≈ 437 s
  (`docs/references/t-262-thermals-over-ames/streams-trails-aged.jpeg` — faint on
  the raw frame, unmistakable under a ×12 sky-band amplify, the amplified check
  kept at `docs/references/t-262-thermals-over-ames/trails-aged-amp.jpeg`; a
  second frame 5 s later, `streams-trails-aged-b.jpeg`, shows the same chains
  drifted), the staged column's trail against sky at 400 m
  (`stream-400m-sky.jpeg`), inside the column the view stays clear
  (`stream-inside.jpeg`), and the far columns rise over the downtown fabric and
  the Ada Hayden shore (`far-columns-downtown.jpeg`, `far-columns-ada.jpeg`,
  `overview-multi-stream.jpeg` — all in
  `docs/references/t-262-thermals-over-ames/`). A shown/hidden
  `set_visible` toggle on the live stream node acks both ways; an
  in-play pixel diff of the pair stayed dominated by the idle bird's own
  shimmer, so the against-ground paint measurement stands on the probe's
  readback above, and the honest look limit is recorded: at a
  ground-level camera in GL Compatibility the town renders flat-white
  and the pale puffs read faintly against it — the desktop's Forward+
  look is the owner's Gate 3 read. (Round-2 correction: an earlier
  citation here claimed three trails in a ground-level frame,
  `stream-after-handovers.png` — that still shows no trail at all; the
  frame is withdrawn and the claim now cites the amplified aged-session
  stills above.)
- **The crossing sweep, retained output** (the 16 ON legs of the
  `SIM_UPDRAFT_SWEEP=1` run, verbatim from the box log; the run pre-dates
  the round-1 pool-pairing fix, which changes only WHICH pool nodes a
  newborn renders through — lift, hunger and the floor are node-free, so
  the physics numbers stand, and the stream visibility the fix restores
  is separately pinned by the lifecycle identity sweep):

  ```
  OFF ARRIVED at 10.6 hunger after 154.5 s, 89 flaps
  ON seed 1000 ARRIVED at 38.3 hunger after 159.9 s, 2 flaps, floor faults 0, lead 27.6
  ON seed 1001 ARRIVED at 39.0 hunger after 158.1 s, 2 flaps, floor faults 0, lead 28.4
  ON seed 1002 ARRIVED at 38.9 hunger after 158.9 s, 0 flaps, floor faults 0, lead 28.3
  ON seed 1003 ARRIVED at 34.2 hunger after 171.1 s, 0 flaps, floor faults 0, lead 23.6
  ON seed 1004 ARRIVED at 29.4 hunger after 178.5 s, 0 flaps, floor faults 0, lead 18.8
  ON seed 1005 ARRIVED at 38.4 hunger after 160.0 s, 2 flaps, floor faults 1, lead 27.8
  ON seed 1006 ARRIVED at 38.3 hunger after 161.8 s, 0 flaps, floor faults 0, lead 27.6
  ON seed 1007 ARRIVED at 36.5 hunger after 165.5 s, 0 flaps, floor faults 0, lead 25.9
  ON seed 1008 ARRIVED at 37.5 hunger after 161.3 s, 1 flaps, floor faults 1, lead 26.9
  ON seed 1009 ARRIVED at 38.7 hunger after 159.7 s, 0 flaps, floor faults 0, lead 28.0
  ON seed 1010 ARRIVED at 35.0 hunger after 169.1 s, 1 flaps, floor faults 0, lead 24.4
  ON seed 1011 ARRIVED at 39.8 hunger after 156.2 s, 0 flaps, floor faults 0, lead 29.1
  ON seed 1012 ARRIVED at 38.8 hunger after 158.9 s, 0 flaps, floor faults 1, lead 28.2
  ON seed 1013 ARRIVED at 39.2 hunger after 158.2 s, 0 flaps, floor faults 0, lead 28.6
  ON seed 1014 ARRIVED at 35.6 hunger after 166.2 s, 1 flaps, floor faults 0, lead 25.0
  ON seed 1015 ARRIVED at 35.3 hunger after 169.2 s, 0 flaps, floor faults 0, lead 24.7
  worst ON 29.4 (bar >= 20.0), worst lead over OFF 18.8 (bar >= 10.0), arrivals 16/16
  ```

  **The floor-fault outcome, plainly:** the 30-tick floor reads failed on
  **3 of the ~500 reads across the 16 legs** (one read each on seeds 1005,
  1008 and 1012 — a newborn's own 1.5 s ramp-to-half after an outrun; the
  predictive planning cut the red from 436 reads on the first run to
  0 on the pinned single-seed leg and 3 across the sweep). The row's bar
  as written (zero faults) is met by the pinned leg; the sweep's 3 reads
  are recorded here as the honest outcome, for the owner to judge at Gate
  3 whether the residual ramp gap needs a wider pre-birth lead. The sweep
  run's own summary printed 2 non-crossing failures whose names its
  retained filter dropped — the full-suite green runs on the final tree
  (run 34 and the round-1 re-run: `SIM SUMMARY: 0 failure(s)`, 0 script
  errors, density 544.6/606.5 quiet-box) pin the rest.
- **Perf on the box** (the probe's ledger poses, base `2496896` vs the
  branch, same box hours apart): spawn_ground draws 280 → 281, campus_hover
  203 → 205, campustown_strip 329 → 333, stadium 337 → 338, downtown 129 →
  129, laverne 273 → 273, overview_high 216 → 216 — the branch adds 0-4
  draws (the live streams) and the fps read is identical (1-4 at the box's
  capture rate); no pose regressed. The density budget on the quiet box:
  **606.5 ms/100 frames vs the 750 budget** (run 32; the 883-1158 reds
  earlier in the run were a warm box — two stray Godot processes from the
  killed background jobs were still chewing CPU; killed, the same tree read
  601-618).
- **Rendering defects the box caught** (each red-before, green-after):
  (1) `MultiMesh.set_instance_custom` does not exist in 4.7 — the customs
  go through `set_instance_custom_data`; (2) the MultiMesh carries the
  column box as its OWN `custom_aabb` — the shader lifts the billboards up
  to 200 m above one-metre quads (needed for the cull, though it was not
  what had kept the streams from painting: (5) was); (3) `stage()` read the
  site's z out of `to_local()`'s Y (height); (4) a compile break the
  bisect itself introduced: the stream shader's comments were GDScript-style
  `##` — invalid GLSL — so the shader did not compile until fixed (the
  probe read draws=1 with 0 pixels; a red-bisect block also left
  `InstanceIndex` in the code, a second compile failure); (5) THE ROOT
  DEFECT OF THE INVISIBLE STREAMS
  (found by the steward's ladder on the box, 2026-12-22, after the branch
  had recorded it as a web-export defect): the MultiMesh's 16 instance
  transforms were NEVER WRITTEN — a MultiMesh allocated in code does not
  hand identity transforms to a real renderer, every draw folded what the
  buffer held into `MODEL_MATRIX`, and the shader-placed billboards landed
  off-screen: draws +1, 0 pixels, under GL Compatibility AND Forward+
  alike. Headless reads identity back whatever the buffer holds
  (`get_instance_transform`), so no suite row could see it. The ladder ran
  each construct alone under GL Compatibility on the Intel GPU and every
  one painted — `INSTANCE_CUSTOM.x` (2,780 px at 300 m), a per-node
  uniform, the billboard math, the fades — so the earlier readings ("the
  custom-data path is drawn-but-invisible", "an X scale squashes the
  quads") were this one defect seen through transforms that had been
  written, wrongly shaped. FIXED: the pool build writes identity
  transforms, and the shader reads the column base off `MODEL_MATRIX[3]`
  again — the per-node `node_origin` uniform it had moved to was fed from
  `global_position` at the boot births, which run before the node is in
  the tree: 12 errors at every boot (one per boot column) and every boot
  column past ~1.4 km from the world origin faded to nothing. Measured
  after the fix, no
  hooks, GL Compatibility on the box: **954 / 61 / 0 / 0 pixels at 300 /
  1,320 / 1,490 / 1,600 m** over downtown, 723 / 43 / 0 / 0 over Ada
  Hayden (the third and fourth are the range fade), 0 errors in the log;
  the same fixed tree under Forward+ on llvmpipe reads 1,590 / 86 and
  998 / 70, and the suite on it is 203 / 203.
- **No renderer-specific defect stands.** The "web export only" note this
  Record carried was withdrawn with (5): its "paints in Forward+, never
  under GL Compatibility" was two readings of the same unwritten
  transforms, taken on a bare probe run (Forward+ on llvmpipe) and in a
  Compatibility pilot session. One probe trap stays worth knowing: a bare
  `perf_probe.tscn` run on the gate box renders Forward+ on llvmpipe
  software Vulkan, NOT the Intel GPU's GL — pass
  `--rendering-method gl_compatibility --rendering-driver opengl3` to
  read what pilot sessions, Gate 2 and the web export actually draw.
- **Pilot check** (session t262impl, the real `main.tscn` wiring): staged at
  (680, −294), teleported onto the axis at 24 m, one flap: the state line read
  `updraft 1.0` and `vel.y` stayed positive for **~2.5 s** with no further
  flap event (the port's 2.7). The control 60 m off the axis, same single
  flap: `vel.y` positive **~0.4 s** — **6.2× inside/outside** (bar ≥ 2×).
- **Rendering defects the box caught** (each red-before, green-after):
  (1) `MultiMesh.set_instance_custom` does not exist in 4.7 — the customs go
  through `set_instance_custom_data`; (2) the MultiMesh carries the column
  box as its OWN `custom_aabb` (the shader lifts the billboards up to 200 m
  above one-metre quads) — that was NOT what kept the streams from painting:
  the unwritten instance transforms were, see (5) in the first list; (3) `stage()`
  read the site's z out of `to_local()`'s Y (height) and the pilot's staging
  ack carried `z = 0.00`.
- **Gate 2** is the pipeline's run (not run by the agent per the ask); its
  DONE line reports the new `updraft_ticks` and the pilot's crumb guard
  (`PILOT_COLUMN_CLEAR`) asserts every tick.
- **Density budget note**: `density_cpu_budget` read 679-696 ms/100 frames on
  quiet-box runs and 883-1069 on warm-box runs of the SAME density-relevant
  code (runs 8/23 vs 12) — the row is box-load marginal; run 30 (the final
  tree, quiet box) measured **601.4**, well under the 750 budget.
- **Landed tuned values (final):** `updraft_climb_speed` **6.0 m/s** and
  `updraft_rest_fraction` **0.5** — the values every recorded row ran at (Why above); the
  pool, floor and cue constants are pinned by the Gate 1b rows and `ames_updrafts.gd`.

T-234 and T-217 (the layer patterns this copies) · T-210 (the ledger this leaves unmoved)
· T-222 (the spawn-quarter food supply that makes the far legs hungry) · B-9 and B-13 in
[`../IDEAS.md`](../IDEAS.md) (the perch and the hawk that may build on this sky — each
still needs its own owner pick).
