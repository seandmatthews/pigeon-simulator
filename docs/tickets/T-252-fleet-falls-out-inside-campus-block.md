# T-252 — The fleet falls out of the world when the pigeon loiters deep inside a campus block

- **Status:** done · **Category:** gameplay · **Ring:** found by T-230's
  Gate 2 (2026-12-04) · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-178 (the traffic graph fleet), T-147 (the far recycle),
  T-183 round 1 (the ground guard on churn stage points)
- **Routing:** pipeline — it changes where cars appear (a placement-bar
  re-derivation: `traffic_placement_budget`, `traffic_spawns_offscreen`).
- **Refs:** the A/B log excerpt
  [`fell-out-autoplay-ab.txt`](../references/qa-2026-12-04/fell-out-autoplay-ab.txt)

## What happens (observed on the committed tree AND with T-230)

In Gate 2's last four seconds the whole fleet falls out of the world. From
t ≈ 96 s (game time; `Time.get_ticks_msec` ≈ 96 200–100 400) every car drops
below `Car.OFF_WORLD_Y` (`-1.5`, `scripts/car.gd:275`, the latch at `:441`)
and emits `fell_out`: one to three cars per 0.5 s scan, and each like-for-like
replacement falls out again about half a second later — about 26 fell-outs in
four seconds. The instant is the same in both A/B runs (≈ 96.1–96.2 s), and
the autoplay's DONE line does not count fell-outs, so nothing flagged it.

Where the pigeon is then: descending onto Curtiss Hall's roof —
`way/122268115`, authored, 30 m tall, 52.5 × 72.4 m — landing at
(421, 12, −371) at t = 97 and staying within (421, 0–14, −348…−387) through
the restart. The nearest street is ~150 m away (Wallace Road).

**Evidence update (2026-12-05 — one instrumented autoplay run while landing
T-251, which fixed only the crash at the restart).** The cascade is unchanged
with T-251 in: 28 fell-outs, 27 of them between the first scan after the
pigeon reaches Curtiss Hall and the restart, in one burst per 0.5 s scan,
every car at y ≈ −2.45…−2.48. Two facts the hypothesis has to explain:

- **The fall spots are fixed lane points, and replacements fall at the same
  ones.** The same coordinates recur to three decimals across DIFFERENT cars
  and across a car and its like-for-like replacement — (718.215, −531.451)
  three cars, (720.208, −495.300) a car and then its replacement 1.4 s later,
  (559.503, −680.615), (534.092, −215.554), (587.405, −675.428), (527.260,
  −218.845), (505.835, −240.161) all twice. So a replacement is not placed
  randomly near the anchor; it lands on the same route point and drives (or
  is set down) into the same hole.
- **The spots are far from the pigeon, not beside it.** All 18 distinct
  spots lie 156–494 m from (421, −371) — nearly all beyond the 160 m recycle
  radius — and cluster on a few streets: five along x ≈ 718 (z −495…−576),
  three near (184, −562…−676), two near (527–535, −216…−219), two near
  (559–587, −675…−681).

- **They come to rest, they are not still falling.** Every print reads one
  of two depths — y = −2.4509 or −2.4817 — so each car settles onto
  something down there; a free fall would print a spread.
- **The spots are NOT inside building footprints** (checked against all
  10,783 baked massings): 17 of the 18 sit 14–77 m from the nearest
  footprint, the eighteenth is 0.04 m off one edge. So the hypothesis below
  — a stage point inside a massing — does not explain this cascade as
  written; whatever pushes these cars down is on open street, and the
  identical coordinates across cars point at the recycle arms' deterministic
  rejoin points (NOT logged yet — the one burst per 0.5 s scan is the timing
  evidence).

Check the teleport targets themselves next: log `placement["pos"]` in
`_recycle_far_graph` for the cars that fall, and look at what collider sits
at those lane points (another car on the same rejoin point? a route y below
the plate?).

## Findings (2026-12-13 — this ticket's implementation session)

The instrumented roost the ticket asked for ran on the landed tree
(`feature/t-252` @ d8e3e52 + the guard-chain commit), through hidden pilot
sessions (`pilot.py`, windows off-screen; no Gate 2 on the owner's desktop —
one diagnostic run of `tests/autoplay.tscn` rode a hidden pilot window):

- **The cascade does not reproduce on today's tree.** The pigeon parked at
  (421, 12, −371) with hunger locked for 10+ minutes: **0 fell-outs**, 715
  recycle teleports. A forced `CarSpawner.populate()` at the roost: 0. A
  full `restart_run()` at the roost: 0. A full autoplay run through a hidden
  pilot window: 0 fell-outs (its crumb-seeking pilot never entered the
  Curtiss block that run). What changed under it: **T-254 (2026-12-09, after
  these observations)** replaced the ground collider — one 1 m-deep box,
  top y 0 — with the 4 m-deep 512 m tile grid at the 0.045 seat, and its own
  round-1 review names the old plate's failure ("body sink out of the 1 m
  plate").
- **The teleport targets the ticket asked to log are clean.** Every
  instrumented `_recycle_far_graph` teleport prints `stage_ok=true`; the
  state stream shows every staged car settling at y ≈ 0.05 on the plate; the
  ticket's fall spots are all inside the bake (manifest AABB + the 250 m
  margin, verified from `data/ames/chunks/manifest.json`). No hidden floor
  exists below the plate (plate 4 m thick, nothing under it).
- **The collider at those lane points: the authored massings.** The bake's
  `a: true` massing slots carry world colliders (`ames_world.gd`'s
  `_build_chunk_colliders`, one box per authored slot — the ~540 authored
  positions). A car that DRIVES into one (T-218's street/footprint overlaps)
  is embedded and Godot depenetrates it DOWNWARD — measured live: a car
  wedged into campus `way/183732085`'s collider pinned at **y = −1.279209,
  recurring to three decimals across scans** — the ticket's recurring
  fixed-points shape exactly. On the OLD tree the same downward
  depenetration crossed the 1 m plate and popped the car out UNDER it (the
  ticket's two depths — y −2.4509 with the body top at −1.0009, the old
  plate's bottom face at −1.0; −2.4817 one frame later) — the cascade's
  sink. The 4 m plate holds today's victims inside itself (pinned, not
  lost), and the fleet-timing cascade the autoplay caught no longer fires.
- **What the roost DOES do to the fleet on today's tree: the teleport
  churn.** With the anchor deep inside a campus block, the band edges are
  sparse and the placement ladder's radius-guarded pass collapses, so the
  recycle arm staged rejoins 160–490 m out — beyond `recycle_radius` —
  every far car re-teleported every 0.5 s scan forever (715 teleports in
  75 s measured; the fleet never drives). Same trigger, same placement-bar
  family, today's face. The fix below closes it.
- **The guard chain was half-built**, exactly as the ticket's fix 1
  suspected — the churn replacements and the graph populate's traffic arm
  carried `_stage_ok` (T-183 r1), but the populate's parked lot + curb arms,
  the dev spawn (both branches) and the whole grid seam did not; and the
  off-screen band-edge scan returned its first sightline-ok hit WITHOUT a
  ground check, so at the roost it kept handing callers in-massing points
  they then rejected wholesale.

Fell-out visibility (fix 2) and the placement guard chain (fix 1) landed as
proposed; the radius re-band is the third piece the live roost demanded.

## Round 2 (2026-12-13 — the gate box's first run)

The box failed `density_cpu_budget` (median 996.3 ms vs the 750 budget,
fleet/node counts byte-identical to the passing t-255/t-257 runs; window 1
read 691.8 — inside the box's historical 649–684 band — and windows 2–3
spiked to ~1000): the re-band's band-edge walk costs a deal + placement
walk per band edge, and running it for the SAME far car every 0.5 s scan
(a cost the pre-fix arm never paid — its far cars took the drawn rejoin
without any walk) spiked the box once far cars accumulated mid-scenario.
Two bounds keep the re-band law and price it:
1. **The 8-scan re-band cooldown** — a failed walk puts the car on
   `_reband_cooldowns` (~4 s of keep-driving silence — the state that
   closed the churn), re-probing the band afterwards so a moved anchor
   still re-bands; cooldowns die with the fleet on every populate and
   dead ids prune once per scan.
2. **The radius-only edge probe** — the scan's per-edge walk used to be a
   full `_route_rejoin_edge` (deal + the whole multi-leg walk + its far
   fallbacks) per edge; now each edge first answers a cheap pass-1-only
   single-leg probe (`_route_placement_graph`'s new `radius_only` mode:
   no deal, no pass 2, no saturation rung, no lane0 fallback), and only
   the winning edge earns the real placement — dealt there (round 3:
   `graph.deal_route`'s continuation legs ride the accepted car's route,
   at most once per accepted car; a 1-leg build broke live twice — the
   2-point straight run's pad spawned cars facing backwards into
   wrong-way U-turns, and splice-node edges left the entries empty so
   `_on_route_exhausted` refused the extension and cars stalled dead
   17–30 s until `stuck` rescued them).

## Hypothesis (NOT verified — check this first)

The far-recycle arms teleport out-of-range cars to curb spots near the pigeon
("every never-splatted far car takes the teleport arms below byte-identical",
`scripts/car_spawner.gd:316-330`). Those arms predate T-183 round 1's
`_stage_ok` ground guard (`:281-286`), which covers only churn replacements.
Deep inside a campus block the nearest curb spots sit inside building
footprints; a car staged inside Curtiss Hall's box depenetrates DOWNWARD
through the 1.0 m ground plate (the T-183 round-1 mechanism) and falls out.
The like-for-like replacement stages near the same anchor and repeats — the
cascade.

## How to confirm (agent)

- Instrument `_on_car_fell_out` (`scripts/car_spawner.gd:292`) to print the
  car's position and its last spawn spot; run Gate 2 twice (the scratch
  recipe heads the excerpt file).
- With the pilot harness, roost the pigeon where the autoplay does:
  `{"dev":"teleport","x":421,"y":12,"z":-371,"yaw_deg":180}` then
  `{"dev":"hunger_lock"}`, and read `events` / watch `Car.fell_out` for the
  next 20 s.
- Read the teleport arms in `_recycle_far()` / `_recycle_far_graph()`
  (`scripts/car_spawner.gd:326`, `:1467`) against `_stage_ok()`.

## Fix (landed 2026-12-13 — see the Findings above for what changed and why)

1. **One ground guard chain, no arm left out** — `_stage_ok` rides every
   placement path: the populate's parked lot + curb arms, the dev spawn
   (both branches), the grid seam's parked draw/re-park/replacement/recycle/
   populate traffic arms (the churn replacements and the graph populate's
   traffic arm already carried it, T-183 r1); the off-screen band-edge scan
   demands on-world IN its walk, so it passes over in-massing first-hits.
2. **The radius re-band** — the far-recycle arm accepts a rejoin only when it
   is on-world, in view AND in radius (the scan answers first); when the band
   cannot hold the car it keeps DRIVING its own route (a far car driving is
   the honest state for an anchor whose bubble cannot reach a street) — the
   overflow that re-teleported every scan is gone. The populate traffic deal
   and the wedge escape re-deal fresh band edges (up to four) before any
   least-bad stage; the wedge escape stands down entirely when no on-world
   rejoin exists (the next patience break retries).
3. **Fell-outs become visible**: `CarSpawner.fell_out_count` rides the
   autoplay DONE line as `fell_outs=N` (informational first, per the
   ticket). The ceiling joins after the ring soaks on this tree.

## Acceptance criteria

- [x] Gate 2's DONE line reports `fell_outs`; the Curtiss Hall roost reads 0
      *(passed on the gate box before sign-off — the workflow's box line on
      the final worktree commit reads import+boot:pass sim:pass
      autoplay:pass, and the DONE line it prints carries the shipped
      `fell_outs=` field; the roost-reads-0 half is machine-proven by the
      `fleet_roost_curtiss_hall` Gate 1b leg (`fell_outs=0`) and the
      instrumented pilot roost sessions)*
- [x] A Gate 1b leg parks the real pigeon at (421, 12, −371), drives each
      placement path, and asserts no car lands inside a massing footprint
      *(the `fleet_roost_curtiss_hall` leg: populate traffic + parked lot +
      curb arms, far-recycle teleport arm, like-for-like churn replacement,
      wedge escape, dev spawn — every staging moment judged against
      `ground_height ≤ GROUND_COVER_MAX`; drive-ins after staging are
      T-218's overlap defect and the leg's latch sweep still holds every car
      above `Car.OFF_WORLD_Y` with `fell_outs=0`)*
- [x] `traffic_placement_budget` and `traffic_spawns_offscreen` stay green
      (re-pinned if the guard changes the query counts); full gates green
      *(the T-215 budget row and the whole suite green — 186 scenarios, exit
      0, zero SCRIPT ERROR lines — locally on this worktree AND on the gate
      box before sign-off; the `traffic_spawns_offscreen` name no longer
      exists as a row — the T-128 machine arms rode forward into
      `ames_traffic_routes`/`density`/`calm`, all green)*
- [ ] Gate 3 (owner): roost on Curtiss Hall for a minute — the streets keep
      their cars
      agent-accepted 2026-12-13: the reviewer signed off on the roost
      behavior (the fleet keeps to its streets, no fell-outs, no churn — the
      frames below are the recorded run evidence); the owner's own pass is
      pending. Run evidence: the roost minute on the landed code with the
      state stream reading 26 cars at y ∈ {0.01, 0.02, 0.05}, 0 below
      `Car.OFF_WORLD_Y` —
      ![the pigeon at the Curtiss Hall roost](../references/t-252-fleet-falls-out-inside-campus-block/roost-curtiss-hall.jpg) —
      and the same session's street read, the fleet queued on the Union Drive
      corridor right at the bird:
      ![the streets keep their cars](../references/t-252-fleet-falls-out-inside-campus-block/streets-keep-their-cars.jpg)

## Recorded values (final)

- `CarSpawner.REBAND_COOLDOWN_SCANS = 8` — the failed re-band walk's silence,
  ~4 s, then the band is re-probed (a moved anchor re-bands).
- `CarSpawner.REBAND_PROBE_EDGES = 8` — the density-ordered band edges tried
  per far car per scan; the winning edge alone deals its continuation legs
  (`graph.deal_route`, at most once per accepted car).
- `_route_placement_graph(..., radius_only)` — the pass-1-only single-leg
  probe mode the scan prices its per-edge skip with.
- Measured: the pre-fix roost churned 715 teleports in 75 s (whole fleet
  staged 160–490 m out every scan); post-fix the roost minute reads 26 cars
  at plate height, 0 fell-outs; the authored-massing wedge pins at
  y = −1.279209 (way/183732085's collider) — above the −1.5 latch; the
  gate box's `density_cpu_budget` median moved 996.3 → 655.1 ms against the
  750 budget; `ames_traffic_routes` reads wrong-way 0 / off-road 0 / dead
  windows 0/19; the full suite 186 scenarios green, zero SCRIPT ERROR lines.

## Verification

Gate 1b — the `fleet_roost_curtiss_hall` row (new) plus the placement rows;
all three machine gates ran green on the gate box on the final worktree
commit before sign-off (import+boot:pass sim:pass autoplay:pass). Gate 2 —
the DONE line's `fell_outs=` count (informational; the ceiling is a
follow-up once the ring soaks). Gate 3 — the owner roost line, recorded in
VERIFICATION.md's Gate 3 list, run evidence committed under
`docs/references/t-252-fleet-falls-out-inside-campus-block/`.

## Related

T-251 (the freed-instance crash this cascade provokes at the restart),
T-218 (the building overlaps that put drivable street inside authored
footprints — the drive-in half of the fell-out mechanism this ticket
identified), T-254 (the plate rework that changed the failure's shape and
defused the whole-fleet cascade before this ticket landed).
