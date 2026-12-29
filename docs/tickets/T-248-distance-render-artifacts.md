# T-248 — Distance render artifacts: serrated shadow edges, tick seams on ribbons, roof moiré and crosshatch

- **Status:** done — parts C and D landed; A split to T-259, B to T-258 ·
  **Category:** visual-design · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 3 · **Risk (1-5):** 2
- **Depends on:** T-206 (the gable prisms), T-239 (the winding audit)
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md)
  (lossless for the zooms):
  [`artifact-shadow-edge-fringe.png`](../references/qa-2026-12-04/artifact-shadow-edge-fringe.png),
  [`artifact-shadow-serrations.jpg`](../references/qa-2026-12-04/artifact-shadow-serrations.jpg),
  [`artifact-creek-ribbon-seams.png`](../references/qa-2026-12-04/artifact-creek-ribbon-seams.png),
  [`artifact-path-ribbon-seams.png`](../references/qa-2026-12-04/artifact-path-ribbon-seams.png),
  [`artifact-roof-crosshatch.png`](../references/qa-2026-12-04/artifact-roof-crosshatch.png),
  [`roofs-lloyd-road-under-roof.jpg`](../references/qa-2026-12-04/roofs-lloyd-road-under-roof.jpg);
  landing evidence:
  [`gable-prism-winding-before-after.jpg`](../references/qa-2026-12-04/gable-prism-winding-before-after.jpg),
  [`roof-crosshatch-shadow-toggles.jpg`](../references/qa-2026-12-04/roof-crosshatch-shadow-toggles.jpg)

Four artifacts, three different causes. Shared renderer context (verified at
filing): desktop boots `forward_plus`, the web build GL Compatibility;
`project.godot:129-131` has `anti_aliasing/quality/msaa_3d=2` (MSAA 4×) and
nothing else — no TAA, no screen-space AA; the Sun (`scenes/main.tscn:78-82`)
is a warm 1.1-energy `DirectionalLight3D` with `shadow_enabled = true` and
every other shadow property at its engine default, rotated in code
(`scripts/main.gd:215`: `rotation_degrees = Vector3(-50.0, -30.0, 0.0)` — its
light travels (+0.32, −0.77, −0.56): the sun stands 50° up, toward −x and
+z); the camera (`scenes/player.tscn:33-34`) sets only the fov (near/far are
engine defaults). Line numbers re-checked at landing.

## What landed (2026-12-06): the gable prism was wound inside-out

The ticket's diagnostic plan said "record the result; the fix follows from
which toggle removes it". It removed more than the crosshatch.

**D's cause.** The unit gable prism behind every anonymous roof in town
(`_make_prism_mesh()`, 8,921 instances) was wound INSIDE-OUT on all 8
triangles — the defect T-239 fixed on the heroes and never looked for here —
and drawn double-sided, so the renderer flipped each slope's normal:

- every anonymous gable shaded **inverted**: a sun-facing slope dark, a
  sun-away slope lit;
- The Cafe's slope, facing away from the sun and rendered lit, met the sun at
  a grazing angle and carried **shadow acne** — the crosshatch.

**The evidence, in order.**

1. *Audit probe on the old mesh (scratch scene, not committed):* 8 triangles,
   24 vertices, every one winding toward its own normal.
2. *Cull test, old mesh (hidden pilot session, temporary hook):* under
   `CULL_BACK` both slopes vanish — the camera had been looking at back faces
   all along.
3. *Toggles at The Cafe* (`536,15,-2909,180`;
   `roof-crosshatch-shadow-toggles.jpg`, one 200 × 100 px crop at 3×):
   shadows off → uniform (the weave is a shadow); a 512 atlas → the slope
   reads uniformly shaded; hard / medium / high filter → the weave survives
   all three (it is not the filter); max distance 40 m → the weave becomes
   rings (it follows the shadow map's texel size); normal bias 6.0 + bias 0.3
   → uniform, and the SAME tone as shadows-off (pixel (660,145): (168,160,143)
   against (169,160,143)) — the slope was shadowing itself; no MSAA → the
   weave unchanged.
4. *The fix, measured at the same pixels* (same poses, hidden pilot frames,
   before → after):

   | Where | Before | After |
   | ----- | ------ | ----- |
   | The Cafe's slope, (660,145) | (107,105,96) light, crosshatched | (65,70,74) shade, clean |
   | the roof under the 55 m camera, (640,650) | (124,120,109) crosshatched | (66,71,75) clean |
   | Welch, left roof (300,300) | (182,173,156) lit | (67,71,74) shade |
   | Welch, right roof (800,330) | (68,72,71) dark | (172,164,149) lit |

   The two Welch gables trade tones: the left roof's slope faces +x, almost
   edge-on to the sun; the right's faces −x, toward it. The shading now agrees
   with the sun's direction.

5. *The double-sided question, settled the other way.* With the winding
   corrected and the material set `CULL_DISABLED` again (temporary edit,
   reverted, md5-checked), the Cafe slope reads (65,70,74) — identical to the
   landed build — and the 55 m and Welch frames look the same. **The winding
   was the whole cause.** Single-sided is not what removed the acne; it
   follows from the winding (a correctly wound closed solid has no back faces
   to draw) and it makes the winding what the renderer culls by. An earlier
   draft of the code comment and of the harness message claimed otherwise; the
   test corrected both before commit.

**C's fix, by construction.** The prism's bottom face is gone. It sat exactly
on the prism's own box top (the bake parks the eaves there) and on a
neighbour's box top where two envelopes overlap — the coplanar pair behind
the QA's Lloyd roof-top rings. The massing box closes the building, so nothing
opens under the eaves.

**C has no before/after, and is flagged for that.** The QA's rings no longer
reproduce: T-231 changed the giant prisms that made that strip, and stills of
the Lloyd pose taken before the fix show no rings either side. The audit pins
the construction (0 downward faces); whether the rings are gone cannot be
shown from today's bake.

**What changed in the code.** `_make_prism_mesh()` (`scripts/ames_world.gd`):
six triangles re-wound clockwise seen from outside, no bottom, the material
single-sided. Renderer-only: no re-bake, no instance moves (the render ledger
reads the same 2,072 MultiMeshes / 63,726 instances). `hero_mesh_winding`
(`tests/sim_test.gd`) now walks this mesh too.

**For the owner's eye.** The fix REVERSED the shading of every anonymous
gable in town. What looked lit before is now in shade and the other way round,
so roofs read darker from the north and east than they did on 2026-12-05.

## Verification

- **Red, final leg on the old mesh:** `SIM FAIL hero_mesh_winding` — four arms
  in one line: `not single-sided`, `carries 24 vertices`, `8 of its triangles
  wind toward their own normal`, `kept 2 downward faces`; 178 pass + 1 fail =
  179 results, zero script errors. (Run before the cull arm's message was
  reworded after finding 5; the arm's condition did not change.)
- **Green, final bytes:** Gate 1 exit 0 both legs; Gate 1b exit 0, **179 PASS /
  0 FAIL / 0 SCRIPT ERROR**, `SIM DATA hero_mesh_winding: heroes 19, surfaces
  8, triangles 198, inside-out surfaces 0; prism 6 tris`; Gate 2 `ok=true`.
  Density windows 446.8 / 470.7 / 526.1 ms against the 750 ms budget (median
  470.7, 42,436 nodes); the render ledger unchanged at 2,072 MultiMeshes /
  63,726 instances / 838 cruise / 80 hover draws.
- **Entry-hardware floor (the gate box, 2026-12-06, on `dd85f2b`):** Gate 1
  PASS; Gate 1b **179 / 179** (`checks=179`, zero script errors in either
  log, the leg's own line identical to the local run — `inside-out surfaces
  0; prism 6 tris`); the density leg's windows 533.2 / 538.2 / 538.5 ms
  against the 750 ms budget (median 538.2, 42,436 nodes); Gate 2 `ok=true`
  at **30 fps** — exactly the floor, the band's low edge, where T-246 and
  T-247 also read (T-249 and T-250 read 31). The box was idle around the
  run (no other Godot process, load 0.24 after). `GATE-BOX RESULT: PASS`.

**Later the same day — the instances pinned.** The single-sided material is
safe only while every prism INSTANCE keeps a proper basis: a mirrored one
flips the winding and the renderer culls the slopes. That is measured, not
formal —
[`prism-instance-mirror.jpg`](../references/qa-2026-12-04/prism-instance-mirror.jpg)
pairs the landed build against the Z basis mirrored by a temporary edit
(never committed): a pale box top where a gable belongs. Nothing bakes a
mirrored basis today, but that lived in a code comment. `_roof_basis()`
(`scripts/ames_world.gd`) is now the one function that makes a gable
instance's basis — the same two bases, built in one place — and
`hero_mesh_winding` runs every baked roof record through it: 8,921 proper,
0 mirrored.

**The first draft of that arm was vacuous, and only its red showed it.** It
read the built instances (`MultiMesh.get_instance_transform`), and with the
Z basis mirrored the gate came back 180 PASS / 0 FAIL. Probed: on 4.7.2's
headless path a MultiMesh built through `set_instance_transform` does not
hand its data back — the read is identity, `buffer` is empty and the
RenderingServer reports 0 instances — in a bare script and in the harness
world alike. So the arm walks the builder. What it cannot catch: a future
edit that builds a roof basis without going through `_roof_basis()`.

- **Red, final leg on the mirrored helper:** `SIM FAIL hero_mesh_winding:
  3930 of 8921 baked roofs get a mirrored basis from _roof_basis — the first
  at chunk_-3_-24.json p=[-606.14, 11.0, -6088.75] — single-sided culling
  hides their slopes`; 179 pass + 1 fail = 180 results, exit 1, zero script
  errors. The helper was restored and md5-checked before the green chain.
- **Green, final bytes:** Gate 1 exit 0 both legs; Gate 1b exit 0, **180
  PASS / 0 FAIL / 0 SCRIPT ERROR**, `prism 6 tris, 8921 roof bases, 0
  mirrored`; Gate 2 `ok=true` at 140 fps. Density windows 569.3 / 593.8 /
  621.4 ms against the 750 ms budget (median 593.8, 42,436 nodes).
- **The extraction is look-neutral by construction** (the same two bases),
  and was photographed anyway: the sheet's poses re-taken on the
  refactored build show the same roofs in the same places.
- **Entry-hardware floor (the gate box, 2026-12-06, on `3a574c1`):** Gate 1
  PASS; Gate 1b **180 / 180** (`checks=180`, zero script errors in either
  log, the arm's own line identical to the local run — `8921 roof bases, 0
  mirrored`); the density leg's windows 535.0 / 537.6 / 547.7 ms against
  the 750 ms budget (median 537.6, 42,436 nodes); Gate 2 `ok=true` at
  **31 fps** against the floor of 30. The box was idle around the run (no
  other Godot process before the launch). `GATE-BOX RESULT: PASS`.

## A → T-259, B → T-258 (not landed here)

**A — serrated shadow edges.** The filing's premise was wrong. 4.7.2's
defaults, read off the live light: `directional_shadow_mode` is ALREADY PSSM
with 4 splits (max distance 100 m, splits 0.1 / 0.2 / 0.5, no blend), bias
0.1 / normal bias 2.0, blur 1.0; the soft filter is a project setting
(`soft_shadow_filter_quality`, default Soft Low), not a light property. At 12
m above a lawn the default shadow edge is smooth. The lever is the filter
quality, and it costs fill on the gate box. Measurements in T-259.

**B — ribbon ticks.** Geometry, as filed: `_extrude_quad()`
(`scripts/ames_baker.gd:1719`) offsets each segment's ends along its own
perpendicular, so at every bend the outer corners of two neighbouring
rectangles part by `width × tan(θ/2)`. The fix is bake-side (every segment's
ends extended by `half-width × tan(θ/2)`; the quads stay rectangles), which
re-pins the bake identity. Measurements and the design in T-258.

## Acceptance criteria

- [x] D: the cause is recorded with the A/B that proved it (findings 1–5
      above) and the crosshatch is gone from The Cafe's roof — the pixel
      sample and the 3× crop in the before/after sheet
- [x] Every anonymous gable shades with its own normal — `hero_mesh_winding`
      walks the prism: 0 triangles winding toward their normal
- [x] C: closed by construction — no bottom face on the prism (audit: 0
      downward faces). NOT shown by a before/after: the QA's rings do not
      reproduce on today's bake
- [x] Full Gate 1b green — 179 results for 179 scenarios, zero script errors
- [x] The T-215 entry-hardware floor on the pushed commit — Gate 1b 179 / 179
      at a 538 ms density median, Gate 2 at 30 fps (the Verification above)
- [ ] Gate 3 (owner): The Cafe from `536,15,-2909,180`, the same spot from
      `536,55,-2909,180`, and the Welch lawn at `-20,12,180,0`
- moved to T-259: A's wall and pavement shadow boundaries
- moved to T-258: B's ribbon joints

## Record

Landed direct on the standing "start implementing those tickets" instruction
(presentation-only: one mesh's winding and material; no feel, no bake).

- **Blast radius, as landed:** `scripts/ames_world.gd` (one function),
  `tests/sim_test.gd` (one scenario, four arms), `VERIFICATION.md` (the
  `hero_mesh_winding` row, one Gate 3 line), `AGENTS.md` (the T-206 clause).
  No bake-identity row moved.
- **Later the same day (the instance pin):** `scripts/ames_world.gd`
  (`_roof_basis()` — the same two bases, built in one place),
  `tests/sim_test.gd` (the builder arm), `VERIFICATION.md` (the row), the
  paired sheet and its research row. No re-bake, no look change.
- **Found on the way:** an evidence sheet that reads well at 640 px can still
  be labelled wrong — the first draft of the Welch row named "the north
  slope", which the camera's yaw rules out. The labels were re-derived from
  pixel samples before commit.

## Related

T-206 (the prism this fixed), T-239 (the winding law it now falls under),
T-231 (the giant prisms that made C's strip — and unmade its repro),
T-218 (the overlap census), T-258 and T-259 (the two parts split out).
