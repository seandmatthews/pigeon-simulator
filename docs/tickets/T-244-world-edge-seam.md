# T-244 — The world edge is a hard seam into void, and the turn-back cue fires kilometres too late

- **Status:** doing · **Category:** visual-design · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 3 · **Risk (1-5):** 2
- **Depends on:** T-023 (the off-world nudge and hint), T-172 (the chunk bake
  and its bounds), T-205 (the v4 box)
- **Routing:** pipeline, not direct loop — the boundary half changes how the
  bird is steered at the edge, and the fog half lands in the same change (the
  owner picked both).
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`world-edge-east.jpg`](../references/qa-2026-12-04/world-edge-east.jpg),
  [`world-edge-south.jpg`](../references/qa-2026-12-04/world-edge-south.jpg),
  [`world-overview-sheet.jpg`](../references/qa-2026-12-04/world-overview-sheet.jpg)
- **Decisions (owner, 2026-12-04):** **both** halves land — the rectangular
  boundary and the fog.

## What the player sees

Fly toward the edge: the town thins out, the ground becomes a flat green
apron, and then the apron ends in a perfectly straight line. Beyond it is a
dark-green void that runs to the horizon. No hint appears at the seam; the
bird just flies on over nothing.

Reproduce: `{"dev":"teleport","x":3500,"y":60,"z":0,"yaw_deg":-90}` (east,
looking out), `{"dev":"teleport","x":0,"y":60,"z":2150,"yaw_deg":180}`
(south).

## Why it happens (verified)

- **The plate.** The core box `CORE = (-93.6590, 42.0030, -93.6070, 42.0780)`
  (`tools/ames_distill.py:106`) gives the bake AABB x −821.8…4063.4,
  z −6136.3…2399.4 (553 tiles). `_build_ground_plate()`
  (`scripts/ames_world.gd:1825-1837`) lays one slab of AABB plus
  `GROUND_MARGIN := 250.0` (`:81`) per side — x −1072…4313, z −6386…2649 — in
  `DISTRICT_GROUND["residential"]` `#61754D` (`scripts/ames_baker.gd:158`).
  That is the apron.
- **Past it there is nothing.** The dark green is the sky's own lower
  hemisphere: `ProceduralSkyMaterial` with
  `ground_horizon_color = Color(0.68, 0.66, 0.56)` and
  `ground_bottom_color = Color(0.24, 0.28, 0.2)` (`scenes/main.tscn:19-21`).
  The Environment has no fog (`scenes/main.tscn:27-32`). The camera's far
  plane is the engine default (4,000 m; `scenes/player.tscn:33-35` sets only
  the fov). The T-148 / T-155 "haze" tickets are a colour lerp on the retired
  Windrow skyline towers, not fog; T-156's far-field fog never landed.
- **A cue exists, but it is a circle around the centre.** `home_radius()`
  (`scripts/ames_world.gd:492-495`) is the half-diagonal of the bounds plus
  the apron margin — about 5,167 m from the bounds centre (1620.8, −1868.5).
  Past it the T-023 nudge (`player.gd:98-99`, wired at `scripts/main.gd:397`,
  applied around `scripts/player.gd:535-548`) and the HUD hint
  `HINT_EDGE := "Nothing out there — turn back"` (`scripts/main.gd:17`,
  shown by the block at `:592-610`) engage. The plate's seams are much closer
  on the short axes: 2,693 m east and west, 4,517 m north and south from the
  centre. So flying east the bird crosses the seam 2.47 km before anything is
  said, and the only other guard is the fall catcher `off_world_y = -5.0`
  (`scripts/player.gd:94`, `:203-206`), which never fires for a bird that
  keeps flying.

## Fix (decided by the owner 2026-12-04: both halves)

1. **Make the boundary a rectangle.** Replace the circle test with "outside
   the plate rectangle minus a margin" so the nudge and the hint engage
   `[300 m]` before the seam on every axis. Instance-free; it touches the
   T-023 contract and its scenario arms (`off_world_fall_respawns`, the nudge /
   hint legs) — re-pin those to the rectangle.
2. **Swallow the seam with depth fog.** `Environment.fog_enabled` with
   exponential depth fog tinted to `sky_horizon_color` (0.85, 0.8, 0.7): the
   apron fades into the horizon colour instead of ending in a line, from any
   altitude. Keep the massing fade band readable (`MASSING_RANGE_END := 1800.0`
   / `MASSING_RANGE_FADE := 250.0`, `scripts/ames_world.gd:98-99`): tune the
   density so ≤ 2 km stays clear. Cost: a full-screen pass — measure on the
   gate box (`tools/gate-box.sh`, the T-215 30 fps floor) and on the web
   build (GL Compatibility: depth fog is supported, volumetric is not — keep
   to depth fog).
3. **[Alternative if fog is too costly]** tint the sky's lower hemisphere
   from `ground_horizon_color` to the apron green so the seam has no contrast
   — one colour change, no pass; it will not hide the straight edge from
   directly above.
4. **Not recommended:** extending the plate with a skirt of haze-coloured
   boxes — it re-pins every instance ledger and risks the T-088 "fake city"
   read.

The owner's pick is **1 + 2**. 3 is the fallback only: swap it in for 2 if
the depth fog cannot hold the T-215 floor on the gate box or the web build.

## Blast radius — what a fix re-pins

- `off_world_fall_respawns` (VERIFICATION.md:92) and the T-023 nudge / hint
  arms in `tests/sim_test.gd`; `ames_world_api_seam` (`home_radius()` is part
  of the world API).
- The render budget is untouched by 1 and 3; 2 needs a new lighting row in
  VERIFICATION.md (none exists today) and a T-215 gate-box run.
- The r5 cutover's v4 bbox consts stay as they are (the box does not move).
- Docs: `docs/DESIGN.md` if "what is at the edge" becomes a stated rule.

## Acceptance criteria (proposed)

- [x] Flying east along z = 0, the "Nothing out there — turn back" hint and
      the nudge engage before the plate seam at x ≈ 4313 (same for the other
      three axes) — machine-proven by `edge_cue_engages_before_seam` (the law
      pins every engage edge exactly 300 m inside its seam; all four fly-out
      legs read the hint up, never crossed the plate, guard quiet) and the
      agent frames in `.captures/review/` (`cue_east_hint.png`,
      `cue_east_turned.png`)
- [x] From 650 m the edge reads as haze, not as a straight cut into another
      colour; the town stays readable to 2 km — the ROUND-1 close was WRONG
      (its scan measured the flat plate band below the seam and took the hard
      line at the band's top edge for a "horizon ring"; the reviewer's r2
      altitude A/B proved that line moves with the plate edge — it WAS the
      seam). The ROUND-2 close, to the same pixel-scan bar: the ground
      gradient is compressed (curve 0.01) so the void reaches the apron
      family within ~7 degrees of the true horizon and stays flat through
      every seam angle, and the fog terminal equals that flat void — scans
      across the true seams: the centre 650 m frames read flat (126,147,89)
      through the seam region on all four axes, the near-edge 650 m pose
      steps (6,3,0)/(4,2,0) levels (was an 87-level cut), the cue-line 60 m
      pose 2 levels. The owner's Gate 3 judgement below stays open
- [x] The off-world fall guard and the respawn are unchanged — no diff in the
      guard/respawn path (`player.gd` `off_world_y`/`reset_flight` untouched),
      `off_world_fall_respawns` green on the final tree
- [ ] The nudge/hint scenarios re-pinned to the rectangle; a new fog row in
      VERIFICATION.md; the T-215 floor passes on the gate box — the re-pins
      and the new `world_edge_fog_pins` row are landed and green, but the
      T-215 gate-box leg is this workflow's Linux Gate 2 run (not measurable
      from this Windows desktop); it decides when the branch gates
- [x] Full Gate 1b green — final run on the committed tree: 190 passes,
      `SIM SUMMARY: 0 failure(s)`, exit 0, zero `SCRIPT ERROR` (Gate 1
      import + boot also re-run green on the final tree; the only import
      ERROR line is the documented accepted `33 resources still in use`)
- [ ] Gate 3 (owner): fly east from the stadium at 200 m until turned; then
      the 650 m overview — the horizon reads as distance

## Verification (proposed)

Gate 1b — the rows above. Gate 3 — the line above. Pilot repro: the two
teleports at the top (never `--sound`).

## Record (the implementer, 2026-12-15 — both halves landed, Status stays doing for the owner's Gate 3)

**The rectangle (fix 1).** `home_radius()` retired on both worlds for
`home_rect_half()` (`scripts/city.gd` — the square the old Windrow arithmetic
implied, per axis; `scripts/ames_world.gd` — the bake bounds half +
(`GROUND_MARGIN` − the new `AmesWorld.EDGE_CUE_LEAD` 300 m) per axis), so
each engage edge sits exactly 300 m inside the plate seam (the lead exceeds
the margin by 50 m — the cue rectangle sits just inside the bake bounds
themselves). The player's edge model became `home_rect_half: Vector2` plus
ONE shared `past_home_edge()` test that BOTH the nudge bank
(`player.gd` `_home_nudge_bank`) and Main's HUD hint (`main.gd`
`_update_edge_hint`) read — cue and course bend cannot disagree — and the
ramp now measures the Chebyshev overshoot past the nearest rectangle edge
(the per-axis read of the old radial ramp). Landing values on the v4 bake
(the `ames_world_api_seam` SIM DATA line): seams x[−1071.8, 4313.4]
z[−6386.3, 2649.4], engage x[−771.8, 4013.5] z[−6086.3, 2349.4].

**The fog (fix 2, as it landed after two review rounds).**
`scenes/main.tscn`'s Environment + sky: DEPTH-mode fog (the ticket sketched
exponential, but exponential haze grows from the camera out and cannot hold
"clear to 2 km, swallowed at the seam" — the deviation recorded here),
`fog_depth_begin` 2000 (≥ the massing fade band's `MASSING_RANGE_END` 1800 —
the town stays clear to 2 km and the band never competes with fog),
`fog_depth_end` 2400 — fully fogged BEFORE the nearest plate seam (2692.6 m
east/west from the bounds centre on the v4 box), because the centre 650 m
pose can only match a fully-fogged plate side to the void —
`fog_height_density` 0 (holds from any altitude, the ticket's line),
`fog_sky_affect` 0 (the fog never paints the sky). THE TWO REVIEW ROUNDS
BOTH FOUND THE SAME DEFECT, stated exactly: a fog whose far colour never
lands on the sky beyond the seam leaves the plate's outline as a hard line.
Round 0's cream fog rendered the plate (241,235,220) against a (216,208,189)
sky; round 1's dark-green fog matched the void value its scan measured — at
the WRONG line (the r1 scan mistook the seam for a horizon ring; the true
horizon is the smooth bright band ~130 px higher, and the hard line moves
with altitude exactly as the plate edge does — reviewer r2's altitude A/B) —
so the outline survived at the true seams' angles: (155,168,122) void vs
(134,155,76) plate. THE R2 CLOSE: the ticket's named cream horizon
(0.85, 0.8, 0.7) is RESTORED on both sides of the true horizon (round 1 had
also recoloured the whole sky green without an owner decision — reverted;
the reviewer's A/B measured the r1 tree's sky at (176,187,167) against the
r1-tree-previous (236,231,217)), and the ground gradient is compressed
(`ground_curve` 0.01, `ground_bottom_color` (0.4, 0.46, 0.29→0.3) — the
apron family) so the void reaches the apron family within ~7 degrees of the
true horizon and stays FLAT through every seam angle (−6.1° north to −42°
near-edge). The fog terminal (`fog_light_color` (0.4, 0.46, 0.3)) equals
that flat void, so every seam reads one colour on both sides. The pale
horizon band (the compressed cream ring) carries the distance read.

**Evidence (agent frames + pixel scans, `.captures/review/`, sessions
t244c03 on this tree):** `overview_650_east.png` / `overview_650_south.png`
— 650 m over the town centre, the town readable to ~2 km, the horizon a
smooth cream-to-plain gradient (the seam region reads flat (126,147,89) on
all four axes; the worst clean-column row-jump inside the band 0-1 level);
`near_east_650.png` / `near_south_650.png` — 650 m with the seam 713/749 m
out, the pose the r1 review flagged: the plate|sky step measures (6,3,0) /
(4,2,0) levels; `cue_east_hint.png` — the east cue line (x 4100, 213 m
before the seam) with the "Nothing out there — turn back" hint up on a
continuous field (2 levels worst-step); `cue_east_turned.png` — hands-off
later, airborne mid-turn back toward town. Scan method: mean-RGB row
profiles at 2-5 px pitch over clean-air columns, worst row-to-row jump
reported; the round-2 scans were run against the reviewer's coordinates
(the seam line at y≈234-236 east/west, y≈190 north/south) and across the
whole horizon-to-town band.

**Re-pins the blast radius named:** `edge_nudge_turns_home` (a 367 m square
now — byte-identical engagement to the tuned-at circle: 417 − 367 = 50 m
past the +x edge, mid-ramp), `ames_world_api_seam` (the round-1
guard-circle containment arm replaced by the rectangle law: seam/engage
recomputed from the committed bake, all four axes exactly 300 inside — the
containment invariant no longer applies BY DESIGN, the rectangle
deliberately sits 50 m inside the bounds), the Gate 2 prose, and
`docs/DESIGN.md` gained the stated edge rule. NEW rows:
`edge_cue_engages_before_seam` and `world_edge_fog_pins`.

**Open on this ticket:** the Gate 3 owner line — the agent frames above are
the substitute pose, the judgement is the owner's; the T-215 gate-box leg
(the fog's full-screen pass rides Gate 2's 30 fps floor on the 2015 box —
not measurable on this desktop, the workflow's gate-box run decides); the
hosted-web GL Compatibility visual pass (depth fog is supported there per
the ticket, but not exercised from here).

**Honest remainder (by design, not a defect):** with the void in the apron
family, the edge is invisible to the eye at low altitude — the HUD hint and
the nudge are the only tells before a bird that beats the nudge falls
through what reads as visible "ground" (the r2 review's consequence,
recorded here for the owner's Gate 3 read). Nothing fogs within 2 km of the
camera: the near-edge pose's seamlessness comes from the sky marriage (the
void rendering the apron family), not from the fog — its step measures
(6,3,0)/(4,2,0) levels. The pale horizon band (the compressed cream ring)
carries the distance read; the owner's Gate 3 judges whether that read
holds.

## Related

T-242 (the south spine reads as "the town stops" well before the edge),
T-148 / T-155 / T-156 (the haze history), T-236 (the river that should be
crossing the north-east corner of the box).
