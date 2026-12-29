# T-245 — Stop signs have no STOP legend

- **Status:** done · **Category:** visual-design · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 3 · **Risk (1-5):** 1
- **Depends on:** T-134 (sign discipline), T-143 (the octagon's white border),
  T-180 (the corner furniture), T-197 (SignText and the legibility budget)
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  before — [`stop-sign-blank.jpg`](../references/qa-2026-12-04/stop-sign-blank.jpg);
  before / after —
  [`stop-sign-legend-before-after.jpg`](../references/qa-2026-12-04/stop-sign-legend-before-after.jpg)
  · the real sign: MUTCD Section 2B.04 / the R1-1 standard sheet

## What the player sees

Before: every stop sign in town was a plain red octagon. The thin white rim
was there; the word STOP was not. A red octagon alone still reads as "stop",
but up close it was a blank disc, in a town that letters its street blades
and venue signs.

Now: every stop sign carries a white STOP at the real sign's proportion —
0.25 m caps on the 0.75 m face — and reads from the pavement to 20 m and
past it. Seen from behind, a sign is still just its red back.

Reproduce (pilot, never `--sound`): Chamberlain Street × Welch Avenue
(Campustown, all-way) — `{"dev":"teleport","x":-5.2,"y":2.9,"z":131.3,"yaw_deg":180}`
(6 m short of the sign on Welch) and
`{"dev":"teleport","x":-5.2,"y":3.2,"z":117.3,"yaw_deg":180}` (20 m back).
The ticket's first repro, Lincoln Way × Welch, is a signal corner: it
carries a mast, not a stop sign.

## Why it happens (verified)

- `_queue_corner_stop()` (`scripts/ames_world.gd`) queues, per non-signal
  pinned approach, the post, the red octagon (four MultiMeshed bars, 0.75 m
  across the flats), the white border octagon (0.81 m) and the all-way
  plaque. **No legend text existed anywhere** — the octagon was never a
  SignText.
- **How many:** at pickup the pinned corners were 143 (downtown 20 +
  Campustown 11 + arterial 112) with 40 signals and 103 all-way stops — the
  ticket's 20 / 11 / 83 / 34 / 80 predate T-242. One sign assembly stands on
  every non-signal pinned approach whose run fits: **410 assemblies**
  (measured; the ticket estimated 240–320, then ~280).
- The signs are visual-only corner dressing (the T-134 discipline): no
  colliders.

**What the real sign says:** the R1-1 is a 30 × 30 in face carrying a 10 in
legend (MUTCD Section 2B.04) — the cap height is one third of the face.

## What landed (2026-12-06)

Option A, the ticket's default — **one instanced legend family.**

1. **The bake.** `tools/make_stop_legend.py` renders "STOP" once, in the
   town's own letterform (the bundled Oswald at weight 600 on its 200–700
   axis), into `assets/generated/stop_legend.png`: white on transparent,
   1024 × 512 for a 0.75 × 0.375 m quad, 15.3 KB, imported lossless with
   mipmaps. Caps 0.250 m (341.3 px); ink 0.567 × 0.254 m (the O and the S
   overshoot the cap line), centred on the quad to the pixel. Pillow is the
   maintainer's tool here, the same standing as `tools/gen_sfx.py` — not a
   game dependency.
2. **The family.** `_queue_corner_stop()` queues one more transform per
   assembly — the octagon's own face plane, 0.75 × 0.375, 0.063 m out along
   the face normal (half the 0.086 red thickness + 0.02: 2 cm clear of the
   red's front) — and `_spawn_corner_legends()` builds
   `Intersections/StopLegends`: a unit `QuadMesh` under one
   `StandardMaterial3D` (the texture, roughness 1 like the paint, alpha
   blend, back-culled). 410 instances, 820 triangles, one node, one draw.
3. **The gate.** `ames_intersections_present` counts the legend queue with
   the assemblies, syncs it to its node and snapshots it across a rebuild;
   the new `stop_sign_legend` leg re-derives every legend's placement from
   the graph and re-measures the PNG.

## Deviations from the proposal

- **Caps 0.25 m, not ~0.18 m.** The proposal's cap "fits inside the face";
  the real proportion fills it. On the plaque budget (140 m per metre of
  cap height) that reads to ~35 m — the leg pins ≥ 20 m.
- **0.02 m proud of the RED, not of the border.** The border's front sits
  0.015 m out from the face plane and the red bars' 0.043 m; a quad 0.02 m
  off the border plane would be buried inside the red. Landed at the face
  centre + 0.063 m.
- **Alpha blend, back-culled.** Blending lets the strokes thin into the red
  at distance instead of cutting out; culling keeps a sign's back its own
  red, not a mirrored word.
- **Oswald, not the FHWA alphabet.** Series B is wider: Oswald at the same
  cap height gives a 0.567 m legend, 76% of the face.
- **A committed PNG, not a boot-time `TextLine` bake.** The image is then a
  file the gate can re-measure, and the lettering cannot drift with a
  font-stack change.

## Blast radius (what moved — measured)

- `ames_intersections_present`: the furniture list gains 410 legends; the
  sync loop and the rebuild snapshot gain a tenth queue. Counts
  20 / 11 / 112 / 40 / 103 unchanged.
- New leg `stop_sign_legend` (178 scenarios).
- Not moved: `ames_world_render_budget` and `r5_cutover_ledger` (their
  audit counts the bake's chunk MultiMeshes; the corner families live
  outside it), `r4_cutover_text_ledger` (228 texts — the legend is
  furniture, not a venue name), the bake, the traffic stop set.
- Cost: one MultiMeshInstance3D, 410 instances, 820 triangles, a
  1024 × 512 lossless texture.

## Record

**Gate runs (2026-12-06):**

- **Red-before**, the legend toggle off: **2 failures / 176 passes** —
  `stop_sign_legend` fails on the family and the count (no `StopLegends`, 0
  legends against 410 assemblies), and `ames_intersections_present` on
  furniture + sync. Nothing else moves.
- **Green**: **178 / 178** (the 177 legs + the new one), exit 0.
- **Gate 1**: import exit 0 (one accepted "resources still in use at exit"
  line), boot exit 0, zero script errors.
- **Gate 2**: `AUTOPLAY DONE ok=true` at 141 fps, zero script errors.

The leg's data line: `legends=410 assemblies=410 expected=410 on_face=410
image=true(1024x512 cap=0.254m ink=0.567m centre=(512.0, 255.5) white=true)`.

**One leg bug caught by the first green run.** The data line read
`on_face=0` with 410 legends placed: the leg searched for each legend within
2 cm of the sign's post, but the legend's origin sits its 0.063 m proud
offset off the post axis. The search now takes the nearest unmatched legend
within 0.1 m and the checks pin the offset exactly. Both runs above are on
the corrected leg.

**Evidence:** two hidden pilot sessions on the same poses — the fix-off
build, then the fix-on build — at Chamberlain × Welch: from the pavement
6 m short of the sign and 20 m back, with 8× crops of both. The sign is
36 px wide in the 6 m frame and 15 px in the 20 m frame (720p, measured
off the red); STOP reads in both. The chase camera trails the pigeon by several metres, so
this is the size a player actually sees.

**Not done — the all-way plaque.** The small white plate under each sign is
real Ames's "ALL WAY" tab and still carries no letters. Not in this
ticket's criteria; a second quad on the same law would do it.

**Unchanged, noticed:** the back of a sign shows a lit red rim around a
shaded centre — in the before and the after frames alike, so it predates
this ticket.

**The entry-hardware floor (the gate box, 2026-12-06, on `341ac7e`):** Gate 1
PASS; Gate 1b **178 / 178** — the legend leg read the same on Linux
(`on_face=410`, the PNG re-measured true); the density leg's windows 529.1 /
539.8 / 553.8 ms against the 750 ms budget (median 539.8, 42,432 nodes — two
more than T-242's 42,430, the median inside the 535.0–543.4 band of the last
three runs); Gate 2 `ok=true` at **31 fps** (floor 30). `GATE-BOX RESULT:
PASS`.

**Pending human pass:** Gate 3 — land at an all-way stop and read the sign
from the pavement.

## Acceptance criteria

- [x] Every stop sign assembly carries a STOP legend, centred on the
      octagon, white on red, legible to ~20 m in a default-boot frame
      (410 of 410; reads in a 720p pilot frame at 20 m)
- [x] The legend is one instanced family (no per-sign node);
      `ames_world_render_budget` and `r5_cutover_ledger` stay green
      untouched
- [x] The sign assemblies stay visual-only (no colliders — T-243 leaves sign
      posts alone)
- [x] The pinned-corner counts are unchanged: 20 / 11 / 112 / 40 / 103 (the
      ticket's 20 / 11 / 83 / 34 / 80 predate T-242)
- [x] A Gate 1b leg: legend instance count equals the sign assembly count
- [x] Full Gate 1b green (178 / 178)
- [x] The T-215 entry-hardware floor on the pushed commit — Gate 1b 178 / 178
      at a 540 ms density median, Gate 2 at 31 fps (the Record)
- [ ] Gate 3 (owner): land at an all-way stop (e.g. a Campustown corner) and
      read the sign from the pavement

## Verification

Gate 1b — the `stop_sign_legend` row (VERIFICATION.md) and the re-pinned
`ames_intersections_present` row. Gate 3 — the line above. Pilot repro: the
two teleports at the top.

## Related

T-242 (the corners whose signs joined the count), T-134 / T-143 (the sign
and its relief), T-197 (the legibility budget it borrows), T-232 (the
crossbucks — the other bare sign family), T-243 (sign-post collision).
