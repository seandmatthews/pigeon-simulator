# T-222 — Breadcrumbs at benches: lunch benches with seated eaters

- **Status:** done (the owner's exception 2026-12-17 — merged with Gate 2's floor
  print at 29; Gate 3 open) · **Category:** gameplay · **Ring:** R6 (owner pick) ·
  **Value (1-5):** 5 · **Risk (1-5):** 2
- **Depends on:** T-260 — the bread pointer's Ames fix (**landed 2026-12-15**;
  unticketed when this was written on 2026-11-24). Until it landed
  `main.gd _update_bread_pointer` tested the retired Windrow ring
  (`city_span · 0.5` = 117 m around the pack origin), so on nearly the whole map —
  spawn included — the HUD read "city N m" aimed at the spawn point instead of
  pointing at the nearest crumb. Bench crumbs nobody is pointed at fix nothing; that
  is why it went first.
- **Refs:** owner 2026-11-23 — "think about crumb placement. We can always spawn in
  more benches with students eating at them" → 2026-11-24 "another feature for
  aligning breadcrumbs with benches" · the 2026-11-23 difficulty research (numbers
  below; evidence probe `tools/probe_survival.gd`)

## What

Benches with people eating at them, and the breadcrumbs to match — a steady, learnable
food source near where the player actually is.

- **Lunch benches.** New benches, one or two seated eaters each, in the open near
  spawn and along the walked routes. Students on the Central Campus lawn; the shirt
  palette says "local", never visitor black-and-gold.
- **Crumbs at the bench's feet.** Each bench keeps `crumbs_per_bench` crumbs on the
  ground in front of it; an eaten one comes back after `refill_seconds` while a sitter
  is there. They are hand-placed (`BreadSpawner.drop_crumb`, `spot_index` −1) and free
  to eat.
- **Batched and cheap.** Benches and sitters as one MultiMesh per part, the way
  `CafeSpawner` builds its tables and sitters from the baked sitting pose (the T-163
  seat-contact constants). No per-frame cost beyond the refill timers.

### Where they live

A new list on the world (e.g. `city.lunch_benches`), **separate from
`AmesPedZones.Zone.benches`**. The elder seating law puts one favor elder on EVERY
bench of a favor zone (`ElderSpawner._populate_zones`), and several scenarios pin
`zone.benches.size()`. A lunch bench seats a student, not an elder, and must not move
a zone pin.

### Placement law

- **Open ground.** No tree crown over the bench or over a 6 m approach. Today's
  nearest sharing bench is ~94 % under canopy and invisible from 33 m — the measured
  failure this ticket must not repeat.
- **Off the walk line** by `BENCH_SIDE_OFFSET`, ground-guarded
  (`GROUND_COVER_MAX`), clear of roads and of the T-217 tree colliders.
- **First cluster within ~150 m of spawn**, on the Central Campus crossing axes
  (T-187), where the spawn view is an empty lawn today.

## Why (measured 2026-11-23)

- At boot the player has 8 free crumbs within 21–96 m. After those, the nearest crumb
  is 378 m, then 507 m (the first real café table), then past 1 km. Replacements land
  anywhere among 22,703 ground spots across a 4.9 × 8.5 km map: the nearest crumb is
  ~460 m away in the median and over 850 m one time in ten. A crumb buys 67 s of
  flight, so the run turns into a commute between single crumbs.
- Half of this feature already exists in pieces: benches (`AmesPedZones`), a seated-
  eater batch (`CafeSpawner`), and a bread spot in front of a bench
  (`AmesWorld._add_favor_bench_spots`) — but those are filed as café tables, so each
  costs 1 favor to eat.

## Decisions — the bracketed defaults stand (2026-12-16)

The five defaults below were listed to the owner before the queue ran, and
the owner ran it on 2026-12-16 ("run the queue") without overriding any.
Each bracketed default is therefore the build's answer; the reasoning for
each stays with it.

- **How many, where.** *[Default: 10 — 4 within 150 m of spawn on the crossing axes,
  6 along the routes toward the MU corner and the lake.]*
- **Crumbs per bench, refill time.** *[Default: 2 crumbs, back 25 s after eaten.]*
- **Price.** *[Default: free.]* Alternative: 1 favor each, like the café tables.
- **Who sits.** *[Default: static sitters in the civilian shirt palette, from the café
  batch.] Live rigs cost per frame, and the entry-hardware margin is thin —
  measured 2026-12-16 on the gate box, the integration branch WITHOUT T-222 runs
  30.1–30.7 fps against the 30 floor (it printed 31 through 2026-12-14).
- **Do bench crumbs displace the far random crumbs.** *[Default: yes.] They are
  hand-placed, so `BreadSpawner._budget()` already shrinks the random spot budget one
  for one and the fleet never exceeds `target_count` (40) — fewer useless crumbs 2 km
  away, by construction.

## Acceptance criteria (proposed)

- [x] The lunch benches exist at boot at pinned positions, and every one has a sitter
      seated ON the bench (the sitter's seat line against the bench top, inside the
      T-146 family)
- [x] Each bench keeps `crumbs_per_bench` free crumbs within 2.5 m of its front at
      boot; an eaten one is back after `refill_seconds` (±1 s)
- [x] The crumbs are hand-placed and free: `spot_index == −1`, `favor_delta == 0`,
      and eating one books no favor
- [x] The fleet stays in budget — random spot crumbs drop one for one with bench
      crumbs, the total never exceeds `target_count`, and the `ames_bread_spawner` row
      is re-pinned to the new split
- [x] Canopy-clear: no tree in the committed bake has a crown over any bench or its
      6 m approach (checked against the bake's `trees`, not estimated)
- [x] No zone bench count moves and the elder count stays 12
- [x] Batched: one MultiMesh per part, and the headless CPU cost stays under the
      density budget (`density_cpu_budget`)
- [x] Measured, with the starter crumbs eaten: the nearest-crumb median from spawn
      falls from ~460 m to under 150 m (the `probe_survival` probe, re-run)
- [x] Full Gate 1b green
- [ ] Gate 3 (owner): from spawn a lunch bench with someone eating is visible; land,
      eat, see the crumb come back

## Recorded — the landed build (2026-12-16, agent runs)

Everything below was measured on the landed tree this session; the gate
lines name the exact command that produced each number.

- **Gate 1b (the whole suite)** — `godot --headless --fixed-fps 60 --path .
  res://tests/sim_test.tscn`: 193 scenarios report, `SIM SUMMARY: 0
  failure(s)`, exit 0, zero SCRIPT ERROR lines. The new rows:
  `lunch_benches_placed` (bake trees over the bench regions 1428,
  canopy_ok=true, trunk_ok=true; sitters 15, sit_ok=true, palette_ok=true;
  zone bench counts on the table; elders 12) and `lunch_bench_crumbs_refill`
  (boot fleet 40 = bench 20 + spot 20; refill after **25.02 s** at the
  shipped 25 ± 1; 3 top-ups after refill → 40).
- **Re-pins, landed values.** `ames_bread_spawner`: boot 40 = bench 20 +
  spot 20, nearest 20.6 m, 8 top-ups → 40, ate 3 → 3 top-ups → 40.
  `ames_bread_reach`: first LIVE bread 20.6 m (the boot ring still owns the
  bar; the benches stand 54–96 m out), live split pinned in the same boot.
  `crumbs_respawn`: the smallest honest target moved 12 → 28 — the 20-crumb
  bench stock joins the unconditional seed family beside the 8-spot boot
  ring (the pre-T-222 12 read initial 28 → FAIL, the re-pin's own
  red-before).
- **The nearest-crumb median** (`tools/probe_survival.tscn` re-run over the
  full main boot, then a 4000-draw Monte Carlo over its dump): the
  replacements model — 40 uniform ground crumbs — medians **338 m** on the
  current ground set (22,546 spots; the ticket's ~460 was the v1 map's
  22,703-spot supply — same model, same order); with the benches — 20
  pinned bench crumbs + 20 uniform ground crumbs — the median is **53 m**:
  the nearest bench crumb is always alive, so it IS the median (p90 53 m).
  Under the 150 m bar with 3× margin.
- **Placement, landed values** (the probe's dump): 10/10 benches survive the
  law — the campus cluster at 54 / 54 / 82 / 96 m from spawn (bench 3 slid
  one 12 m ladder step west: the 30 m separation rule pushing it clear of
  the junction's favor bench), the MU walk at 284 / 347 / 401 m, the shore
  ring at 284 / 293 / 391 m; min pairwise separation > 40 m; every crumb
  spot 1.2–1.7 m along its bench's facing.
- **Two placement defects the first draft hit and the landed law fixes**
  (the route benches are a SPACING SCAN, not fractions): a fraction law put
  one MU bench EXACTLY on the zone's own furniture bench (the same fraction
  of the same walk — a visible duplicate), and the LaVerne crescent's ring
  doubles back on itself — one fraction's ±60 m ladder never cleared the
  496–672 m blocked stretch (bench dropped, 9 of 10) and two collapsed onto
  the same lawn 10.7 m apart. The scan walks the arc in 12 m steps and
  places each bench at the first arc that passes the placement law AND the
  30 m separation from every placed bench and zone bench; the next bench
  scans from one spacing (total / (count + 1)) past it.
- **The bench-share reservation** (found by the first gate run): while an
  eaten bench crumb waits out its timer, the class fills consumed its
  budget share with a spot crumb, and the in-place respawn then OVERFLOWED
  the fleet to 41. The slots now reserve their share while dead
  (`BreadSpawner._bench_slots_dead` in `_budget`): the live fleet dips to
  target − dead slots (its share sits empty on purpose) and pops back to
  target exactly at the respawn — the one-for-one displacement now holds
  through the refill cycle, by construction.
- **Sitters** — the café batch's baked sitting pose, root at slab top 0.54 +
  0.08 − hips 0.5179 (the T-146 family cap, the T-163 pin on the bench
  slab), slid `SIT_SLIDE` 0.17 along the facing; even benches seat two
  (±0.35 on the slab), odd one; the civilian `Tourist.SHIRT_PALETTE`
  round-robin. The known honest remainder: the pose's soles ride ~9 cm
  above the ground on the taller bench (the stool drop 0.4514 vs the slab
  0.54) — the seat-contact law pins the SEAT line, and sinking the figure
  to reach the pavement would bury the thighs 0.09 into the slab.
- **Gate-box follow-up (2026-12-16, the autoplay floor).** The box's Gate 2
  measured fps 28 against the 30 floor on this tree (Gate 1 + 1b passed,
  193 checks). The A/B on the dev machine (hidden pilot windows, a
  diagnostic per-state-line render-fps read, never committed): benches ON
  140.9 fps mean vs benches OFF 139.7 — the feature's whole rendered cost
  is ≈ 0.06 ms/frame here — and the box head-to-head then put a NUMBER on
  it (run by the ORCHESTRATING AGENT, not the owner, 2026-12-16 — the same
  Gate 2 command `tools/gate-box.sh` uses, the mean printed to two
  decimals, same hour; six runs per tree, raw per-second traces in
  `docs/references/t-222-gate2-box/box-runs.txt`):

  | condition | integration WITHOUT T-222 (5d195e0) | the T-222 code tip (4daa18ba) |
  | --- | --- | --- |
  | back to back, the gate's command | 30.18 / 30.07 | 29.87 / 29.84 |
  | back to back, frame cap off | 30.52 / 30.61 | 29.92 / 29.85 |
  | first run on a freshly staged tree | 30.72 | 29.42 |
  | first run after the 7½-minute sim suite — the gate's own condition | 30.61 | 29.25 |

  **The measured cost is 0.25–0.8 fps (1–2.5%) when the trees run back to
  back, and about 1.3 fps (4%) in the gate's own condition** — where the
  verdict has been consistent: the code tip printed 29 in both pipeline
  runs on it (rounds 4 and 5) and measured 29.25 above, while the
  integration branch has printed 30 or 31 on every gate tree this week
  (31 through 2026-12-14, 30 since T-244's tree). The gate prints a whole
  number, so ≥ 29.5 prints 30 and passes. In the round-5 run on this
  docs-only tip the pilot loop itself was green (`AUTOPLAY DONE ok=true
  … loop_ok=true`) — the floor print is the only red. A gate-MARGIN
  question: the margin policy belongs to the owner (still open; see
  Risks). The optimizations this ticket
  landed on the way: the four SITTER families cast no shadow (the figures
  sit under/behind the slab — their cast shadow lands inside the bench's
  own), all six lunch families carry a REAL draw band — `LUNCH_RANGE_END`
  1000 − fade 250, measured from the node origin, which for these
  one-node-per-part families IS the pack origin: the whole set lives
  within ~530 m of it, so every bench draws at full quality for any
  player near any bench (worst case ~505 m, well under the 750 m fade
  start) while the set leaves the main pass AND the directional shadow
  pass whenever the bird roams the rest of the core (the autoplay pilot
  chases ground crumbs across the map, so those roams are a large
  fraction of its run). The band replaced the first draft's borrowed
  massing 1800 m — the massing keeps 1800 for its skyline role; a bench
  past 500 m is sub-pixel. `BreadSpawner._bench_slots_dead` is a
  maintained count instead of a per-read scan (`_budget()` runs on every
  top-up tick). Post-optimization local A′: 139.8 fps mean — at baseline
  B's level (139.7), i.e. the feature's rendered cost is below this
  machine's noise. Gate 1b re-run green on each final tree: 193
  scenarios, 0 failures, all lunch rows byte-identical (refill 25.02 s,
  fleet 40 = bench 20 + spot 20, canopy over 1428 bake trees, elders 12);
  local density median 565–633 ms (budget 750).
- **Evidence frames** (`.captures/review/`, pilot sessions `t222shots` /
  `t222shots2` / the post-optimization recapture, hidden windows,
  dev-teleport staging): the bench-0 close-up (two sitters ON the slab,
  both crumbs on the walk in front), the eaten frame (hunger jumped to
  99%, pointer "bread 32 m" — nothing left at the bench) and the refilled
  frame (same pose, both crumbs back, "bread 4 m"), the spawn view toward
  the crossing axes, and the spine-corridor frame where bench 1's sitter
  is plainly visible at 22 m with the pointer at "bread 22 m".

## Acceptance — the owner's exception (2026-12-17)

Shown the three options — a performance ticket to buy the margin back
first, lower the floor to 29, or merge anyway as a one-off — the owner
ruled on 2026-12-17: **merge anyway.** The branch merges into
`ames/campaign` with the gate box reading at the rounding edge; the floor
itself does not move — this is one ticket's exception, not a new bar. On
this ticket's own tree, Gate 2's print read 29 in the gate's own condition
in four of five runs (29.25 measured once). On the merged head (`6fff612`),
two full gate runs with the tree's own runner read **30, then 29** — both
with Gate 1 and the whole Gate 1b suite green (198 checks, 0 failures).
What that costs is recorded rather than argued away: **`ames/campaign` now
carries T-222's frame cost and sits on the rounding edge — it will print 29
on some gate runs and 30 on others until the margin is bought back or the
owner re-decides the floor.** The pipeline's first step gates the
integration branch and has no re-run for a frame-rate miss, so some runs
will stop there until one of those happens (raw lines:
`docs/references/t-222-gate2-box/box-runs.txt`).

What stands on the machine's word before the merge: Gate 1 and the whole
Gate 1b suite green on every review round (193 checks), the autoplay pilot
loop green on the final tree (`AUTOPLAY DONE ok=true … loop_ok=true`) —
only the floor print was red. What does not: the reviewer never issued an
accept verdict (every round ended at the gate), and the Gate 3 line in the
acceptance list is the owner's own flight, still open.

## Verification (proposed)

Gate 1b — `lunch_benches_placed` (positions, sitters, canopy-clear against the bake),
`lunch_bench_crumbs_refill` (free, hand-placed, timer, budget), plus the re-pins
(`ames_bread_spawner`, `ames_bread_reach`). Gate 2 unchanged in shape — its eat loop
should get easier, not harder. Gate 3 the line above.

## Risks

- **The perf margin is thin — T-222 sits under the floor by the owner's
  exception, not by right (see Acceptance above).** Measured 2026-12-16 on the gate box itself (the
  orchestrating agent's run — the same Gate 2 command as `tools/gate-box.sh`):
  the integration branch WITHOUT T-222 (5d195e0) reads 30.07–30.72 fps over
  six runs and has not come near the 29.5 pass line in any condition (31
  printed through 2026-12-14, 30 since T-244's tree); the T-222 code tip
  (4daa18ba) reads 29.25–29.92 — 29.84–29.92 back to back, 29.25 measured
  right after the 7½-minute sim suite, which is the gate's own condition
  and where it has printed 29 every time (the cause of that split is not
  identified). The measured cost is 0.25–0.8 fps (1–2.5%) back to back and
  about 1.3 fps (4%) in the gate's condition; each tree's run-to-run spread
  is ~0.6 fps, so back-to-back runs cannot resolve it more finely than
  that. Everything in the batch is one MultiMesh per part; nothing ticks
  per frame except the refills of eaten crumbs and a maintained dead-slot
  count.
- **Seat contact needs eyes.** T-141's lesson: contact targets get verified against
  owner screenshots, not bone arithmetic.
- **Was blocked on the pointer fix** above — T-260 landed 2026-12-15 and the
  dependency is clear.

## Related, decided but not in this ticket

Owner, 2026-11-24: put one bread-sharing elder on a bench in plain sight at spawn for
now — the near-term half of elder findability (T-221 is the long-term half). It has no
ticket yet.
