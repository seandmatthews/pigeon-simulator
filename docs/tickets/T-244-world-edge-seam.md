# T-244 — The world edge is a hard seam into void, and the turn-back cue fires kilometres too late

- **Status:** proposed · **Category:** visual-design · **Ring:** QA pass 2026-12-04 ·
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

- [ ] Flying east along z = 0, the "Nothing out there — turn back" hint and
      the nudge engage before the plate seam at x ≈ 4313 (same for the other
      three axes)
- [ ] From 650 m the edge reads as haze, not as a straight cut into another
      colour; the town stays readable to 2 km
- [ ] The off-world fall guard and the respawn are unchanged
- [ ] The nudge/hint scenarios re-pinned to the rectangle; a new fog row in
      VERIFICATION.md; the T-215 floor passes on the gate box
- [ ] Full Gate 1b green
- [ ] Gate 3 (owner): fly east from the stadium at 200 m until turned; then
      the 650 m overview — the horizon reads as distance

## Verification (proposed)

Gate 1b — the rows above. Gate 3 — the line above. Pilot repro: the two
teleports at the top (never `--sound`).

## Related

T-242 (the south spine reads as "the town stops" well before the edge),
T-148 / T-155 / T-156 (the haze history), T-236 (the river that should be
crossing the north-east corner of the box).
