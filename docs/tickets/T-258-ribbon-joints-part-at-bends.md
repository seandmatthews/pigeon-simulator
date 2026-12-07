# T-258 — Ribbon joints: the creek and the trails part at every bend

- **Status:** proposed · **Category:** visual-design (bake) · **Ring:** split out
  of T-248 (QA pass 2026-12-04) · **Value (1-5):** 3 · **Risk (1-5):** 2
- **Depends on:** T-174 (the creek ribbons), T-205 (the trail layer), the
  bake-identity rows (`BAKE_SHA256`, `MANIFEST_TOTALS`, the r5 ledger)
- **Refs:** the 2026-12-04 QA pass ·
  [`artifact-creek-ribbon-seams.png`](../references/qa-2026-12-04/artifact-creek-ribbon-seams.png),
  [`artifact-path-ribbon-seams.png`](../references/qa-2026-12-04/artifact-path-ribbon-seams.png)

This is part B of T-248, filed as its own ticket when T-248 landed only its
parts C and D (2026-12-06). Nothing here has been changed yet.

## What the player sees

At every bend of College Creek or a park path, a small notch on the OUTER
edge of the ribbon where two straight segments meet — the lawn shows through.
The QA wrote "a small cross-tick at every segment joint"; read at zoom, the
two references show a wedge-shaped nick at the outer edge of each bend, not a
tick across the ribbon.

## Why (code, re-checked 2026-12-06)

The baker extrudes every centerline segment on its own.
`_extrude_quad(a, b, width, y)` (`scripts/ames_baker.gd:1719`) offsets both
ends along the segment's own perpendicular and returns one closed quad
(`"q"`: four points):

- creek centerlines → `creek_quads` at `CREEK_Y` 0.05 (box tops at 0.06),
  default width `CREEK_WIDTH` 6.0 m;
- trail points → `trail_quads` at `TRAIL_Y` 0.06 (tops at 0.07), width by
  trail kind.

Both sit over the lawn flat at 0.04, so the gap shows the darker lawn. No
two quads share a vertex. At a joint whose direction turns by θ, each
rectangle's outer corner stops `(width / 2) × tan(θ/2)` short of the point
where the ribbon's two outer edges should meet — for a 6 m creek about 0.26 m
at a 10° bend and about 0.08 m at 3°. The lawn shows in that wedge.

## Fix (proposed — bake-side, the renderer untouched)

At every interior joint, extend each adjoining segment's end along its own
direction by `(width / 2) × tan(θ/2)` (θ = the turn at that joint). The two
outer corners then meet at that point. Each quad stays a rectangle:
`"q"` keeps four points, the chunk schema does not change, and the unit-box
instances that draw the flats are not touched. The insides of bends overlap
by the same amount — same colour, same height, and overlapping on the inside
of a bend is already how the ribbons draw today.

Two things to decide at pickup:

- **Sharp bends.** The extension grows without bound as θ → 180°. Cap it
  (a joint past about 60° keeps the plain quad, or clamps to one width) and
  say which in the ticket that lands.
- **Who gets it.** The same helper draws the street ribbons, the lane marks,
  the rail ballast and the ties. Whether those nick the same way at their
  corners is UNMEASURED — streets are wider and T-180's corner paint covers
  some joints. The narrow default is the measured pair (creek + trails) with
  the miter as an optional argument.

## Not verified at filing

- The QA's two zooms came from College Creek; the pose was not recorded. Two
  attempts to re-take a creek view on 2026-12-06 landed in the canopy and in
  the ground. **First step at pickup: one recorded low pose over a creek
  bend** (T-248's suggestion `-120,9,-15,180` is unverified) and one over an
  Ada Hayden trail bend.
- Whether a nick is visible at 3° from flight height. The geometry above is
  arithmetic; the read is the owner's.

## Blast radius

- Every chunk carries the quads → `BAKE_SHA256` / `MANIFEST_TOTALS`
  (`tests/sim_test.gd`, the r5 ledger's bake identity),
  `ames_bake_determinism`, `ames_chunk_bounds_cover_flats` (T-220), and the
  T-174 / T-205 rows. Quad COUNTS should not move — still one quad per
  segment (`creek_quads` is pinned to the pack's non-degenerate creek
  segments, `trail_quads` to 924) — but any pinned corner VALUE moves.
- A full re-bake (553 tiles today) and the hosted build's data.

## Acceptance criteria (proposed)

- [ ] No notch on the outer edge of any creek or trail bend in a recorded low
      pass over College Creek and over an Ada Hayden trail (re-take the two
      QA references at their zooms)
- [ ] Still one quad per segment: `creek_quads` and `trail_quads` counts
      unchanged; the four corners of one mitered joint pinned per family
- [ ] Sharp bends behave as decided (no spike)
- [ ] Every bake-identity row re-pinned; full Gate 1b green — the pass count
      compared by number — and the T-215 entry-hardware floor on the box
- [ ] Gate 3 (owner): one low flight along College Creek and one along an
      Ada Hayden trail

## Verification (proposed)

Gate 1b — the rows above. Gate 3 — the line above. Pilot repros (never
`--sound`) to be recorded at pickup.

## Related

T-248 (the batch this was filed in), T-174, T-205, T-236 (the river ribbon
is drawn on the lakes' own path and has no joints to miter).
