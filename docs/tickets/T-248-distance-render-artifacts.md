# T-248 — Distance render artifacts: serrated shadow edges, tick seams on ribbons, roof moiré and crosshatch

- **Status:** proposed · **Category:** visual-design · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 3 · **Risk (1-5):** 2
- **Depends on:** T-206 (the gable prisms), T-174 / T-205 (the creek and trail
  ribbons), T-209 / T-215 (the render and fps budgets)
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md)
  (lossless for the zooms):
  [`artifact-shadow-edge-fringe.png`](../references/qa-2026-12-04/artifact-shadow-edge-fringe.png),
  [`artifact-shadow-serrations.jpg`](../references/qa-2026-12-04/artifact-shadow-serrations.jpg),
  [`artifact-creek-ribbon-seams.png`](../references/qa-2026-12-04/artifact-creek-ribbon-seams.png),
  [`artifact-path-ribbon-seams.png`](../references/qa-2026-12-04/artifact-path-ribbon-seams.png),
  [`artifact-roof-crosshatch.png`](../references/qa-2026-12-04/artifact-roof-crosshatch.png),
  [`roofs-lloyd-road-under-roof.jpg`](../references/qa-2026-12-04/roofs-lloyd-road-under-roof.jpg)

Four artifacts, three different causes. Shared renderer context (verified):
desktop boots `forward_plus`, the web build GL Compatibility;
`project.godot:129-131` has `anti_aliasing/quality/msaa_3d=2` (MSAA 4×) and
nothing else — no TAA, no screen-space AA; the Sun (`scenes/main.tscn:61-65`)
is a warm 1.1-energy `DirectionalLight3D` with `shadow_enabled = true` and
every other shadow property at its engine default, rotated in code
(`scripts/main.gd:215`: `rotation_degrees = Vector3(-50.0, -30.0, 0.0)`); the
camera (`scenes/player.tscn:33-35`) sets only the fov (near/far are engine
defaults).

## A. Serrated shadow edges (verified as a shadow-map artifact)

**What the player sees.** Every sunlit/shadow boundary on a wall or on the
pavement is a sawtooth — `artifact-shadow-edge-fringe.png` (a cream wall),
`artifact-shadow-serrations.jpg` (building shadows on Welch Avenue's
pavement).

**Why.** Shadow-map texel density and sampling with all-default light
settings: the stair-stepped edge is the shadow map's resolution, softened by
the default filter.

**Fix (proposed).** Pin the Sun's shadow set instead of inheriting defaults:
`directional_shadow_mode` = PSSM 4 splits, `directional_shadow_max_distance`
≈ 250–300 m (the play distance; the default reaches much further and spreads
the texels thin), `shadow_bias` / `shadow_normal_bias` tuned to kill acne
without peter-panning, `shadow_filter` PCF5 with a small `shadow_blur`.
Read the 4.7.2 defaults off the live Inspector first. Every raise costs fill
on the gate box — re-run `tools/gate-box.sh` (the T-215 30 fps floor) and add
a lighting row to VERIFICATION.md (none exists today).

## B. Tick seams along creek and path ribbons (verified — geometry)

**What the player sees.** A small perpendicular notch across the creek or the
park path every few metres, where two segments meet
(`artifact-creek-ribbon-seams.png`, `artifact-path-ribbon-seams.png`).

**Why.** `_extrude_quad()` (`scripts/ames_baker.gd:1586-1596`) computes the
perpendicular **per segment** (`n := (Vector2(-dir.y, dir.x) / dir.length()) *
(width * 0.5)`) and emits one closed quad per segment. Consecutive segments
share no vertices and get no miter: at every direction change the two ends
sit at different lateral positions and leave a wedge gap. The quads render as
unit-box instances (`FLAT_FAMILIES` → `_flats_multimesh()`,
`scripts/ames_world.gd:2143`), creek tops at y 0.06 (`CREEK_Y := 0.05`,
`scripts/ames_baker.gd:130`) and trail tops at 0.07 (`TRAIL_Y := 0.06`,
`:137`) over the lawn at 0.04 — the gap shows the darker lawn as a tick.

**Fix (proposed).** Bake-side miter: for interior joints of each centerline,
offset the two adjoining quad ends along the joint bisector by
`half-width / cos(θ/2)` (or weld collinear runs before extruding). Same quad
list, no schema change (`"q"` stays four points). Affects `creek_quads`,
`trail_quads` and any other `_extrude_quad` family with bends — re-bake and
re-pin the bake identity; check whether the T-174 / T-205 scenarios pin quad
corner values.

## C. Ring moiré where a roof's bottom meets a neighbour's box top (verified)

**What the player sees.** Concentric rings flicker across the pale roof top
left of the Lloyd gable (`roofs-lloyd-road-under-roof.jpg`, left side).

**Why.** The gable prism is a closed five-face solid whose bottom face is
kept on purpose — "Bottom (never seen from flight, kept for solidity at
grazing angles)" (`scripts/ames_world.gd:7938-7939`) — and the bake parks the
eaves exactly at the massing box top (`"p": [_r(x), _r(h), _r(z)]`,
`scripts/ames_baker.gd:1300-1308`: "eave center at the box top"). So every
prism's bottom is coplanar with its own box top; where two fat envelopes
overlap, one building's prism bottom fights the other's box top. At Vet Med ×
Lloyd: Vet Med's prism bottom (x 1344.6…1609.9, z 1650.4…1897.6, y = 10) lies
over Lloyd's box top (x 1465.5…1619.7, z 1855.7…2008.9, y = 10) in a ~145 ×
42 m strip — pale top (albedo 0.718) against dark bottom (0.263). There are
no placeholder parts on either building; the pair is prism-bottom vs
box-top. T-218 lists Vet Med × Lloyd as an AABB pair but not this z-fight.

**Fix (proposed).** Drop the prism's bottom face in `_make_prism_mesh()`
(`scripts/ames_world.gd:7916-7960`): renderer-only, no re-bake; the material
is `CULL_DISABLED` with declared per-face normals (`:7957-7958`), so nothing
opens up from flight. Alternative: sink the eaves 0.02 m (`p.y = h − 0.02`,
bake-side, re-pins the bake identity) — it leaves a visible eave step. Either
kills every own-box-top fight town-wide as well. Add a probe arm to
`tests/tools/building_intersect_probe.py` for coplanar (Δy < 0.01) roof-bottom
/ massing-top pairs so T-218's census carries it.

## D. Fine crosshatch and dot-grid speckle on roof slopes (cause undetermined — diagnose first)

**What the player sees.** A regular crosshatch across a whole gable slope at
close range, and a dot-grid speckle along ridges and slopes at distance
(`artifact-roof-crosshatch.png`: The Cafe's roof from ~20 m; the same frame's
background house roofs show it faintly too).

**Reproduce.** `{"dev":"teleport","x":536,"y":15,"z":-2909,"yaw_deg":180}` —
The Cafe, `massing:way/114039922` (33 × 11 × 18 m, `gable_hi`), roof prism
`{"a": "x", "p": [537.34, 11.0, -2881.33], "s": [33.5, 19.3, 6.755]}` in
`data/ames/chunks/chunk_2_-12.json`; a `the_cafe` fixup placeholder
(12 × 8 × 10 m) sits inside the same massing.

**What is ruled out.** The prism mesh has no duplicated triangles
(`_make_prism_mesh()` lists 8 triangles once each), the roofs carry no
texture (`_make_vertex_color_material()`: vertex colour albedo, roughness 1.0,
`scripts/ames_world.gd:7963-7967`), and the visibility-range dither only
starts at 1,550 m (`MASSING_RANGE_END 1800 − MASSING_RANGE_FADE 250`,
`scripts/ames_world.gd:98-99`).

**Candidates, in order.** (1) The fixup placeholder coplanar with part of the
prism or the box (read its `p.y` and compare against the eave height 11.0).
(2) Depth precision of the default near/far planes making the slope fight the
box top or the prism bottom across more of the slope than the eave line.
(3) An MSAA resolve artefact on the high-contrast ridge.

**Diagnostic plan (do this before choosing a fix).** With the repro above:
rotate the camera — a pattern fixed to the screen is a pass artefact, one
fixed to the roof is geometry; toggle `shadow_enabled`, MSAA and the prism
bottom face one at a time; hide the fixup placeholder; move the camera to
5 m and to 60 m and note when the pattern appears. Record the result in the
ticket; the fix follows from which toggle removes it.

## Blast radius

- **B (and any bake-side variant of C/D):** every chunk carries the quads →
  `BAKE_SHA256` / `MANIFEST_TOTALS` (`tests/sim_test.gd:16037-16042`),
  `ames_bake_determinism`, `r5_cutover_ledger` bake identity,
  `ames_chunk_bounds_cover_flats` (T-220), the T-174 / T-205 rows.
- **A:** a new VERIFICATION.md lighting row; the T-215 gate-box floor; the
  web build's shadow atlas is halved to 2048 (`scripts/main.gd` web branch) —
  check both targets.
- **C (drop the bottom face):** renderer-only; Gate 3 eyes-on from grazing
  angles (the face's comment claims a purpose — prove it does not have one).
- **D:** per the diagnosis.

## Acceptance criteria (proposed)

- [ ] A: wall and pavement shadow boundaries are smooth at 10 m in a
      default-boot frame (re-take `artifact-shadow-serrations`); no acne on
      roofs or grass; the T-215 floor passes
- [ ] B: no tick at any joint along College Creek and the Ada Hayden trail
      ring in a low pass (re-take `artifact-creek-ribbon-seams`)
- [ ] C: no moiré on the Lloyd roof top from the repro frame
- [ ] D: the cause is recorded with the A/B that proved it, and the crosshatch
      is gone from The Cafe's roof (or the item is closed as by-design with
      the evidence)
- [ ] All bake-identity rows re-pinned after any re-bake; full Gate 1b green
- [ ] Gate 3 (owner): one low flight over College Creek, one pass along Welch
      Avenue, the Lloyd and The Cafe frames

## Verification (proposed)

Gate 1b — the rows above. Gate 3 — the line above. Pilot repros (never
`--sound`): College Creek `{"dev":"teleport","x":-120,"y":9,"z":-15,"yaw_deg":180}`;
Lloyd `{"dev":"teleport","x":1640,"y":12,"z":1935,"yaw_deg":90}`; The Cafe as
in D.

## Related

T-231 (the giant prisms that make C's strip 145 m long), T-218 (the overlap
census), T-236 (the river ribbon B should miter too).
