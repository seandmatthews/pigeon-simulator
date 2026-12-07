# T-258 — Ribbon joints: the creek and the trails part at every bend

- **Status:** done · **Category:** visual-design (bake) · **Ring:** split out
  of T-248 (QA pass 2026-12-04) · **Value (1-5):** 3 · **Risk (1-5):** 2
- **Depends on:** T-174 (the creek ribbons), T-205 (the trail layer), the
  bake-identity rows (`BAKE_SHA256`, `MANIFEST_TOTALS`, the r5 ledger)
- **Refs:** the 2026-12-04 QA pass ·
  [`artifact-creek-ribbon-seams.png`](../references/qa-2026-12-04/artifact-creek-ribbon-seams.png),
  [`artifact-path-ribbon-seams.png`](../references/qa-2026-12-04/artifact-path-ribbon-seams.png);
  landing evidence:
  [`ribbon-joints-before-after.jpg`](../references/qa-2026-12-04/ribbon-joints-before-after.jpg)

This is part B of T-248, filed as its own ticket when T-248 landed only its
parts C and D (2026-12-06), and landed the same evening.

## What the player saw

At every bend of College Creek, Ioway Creek or a park path, a sliver of lawn
on the OUTER edge of the ribbon where two straight segments met. The QA
wrote "a small cross-tick at every segment joint"; read at zoom, the two
references show a wedge-shaped notch at the outer edge of each bend, not a
tick across the ribbon.

How many joints, counted from the pack on 2026-12-06:

| Line | joints | turn > 5° | > 15° | > 30° | > 60° |
| ---- | ----- | --------- | ----- | ----- | ----- |
| College Creek | 161 | 112 | 42 | 16 | 1 |
| Ioway Creek | 352 | 241 | 81 | 7 | 0 |
| the four trail parks | 841 | 652 | 275 | 56 | 15 |

## Why (code)

The baker extruded every centerline segment on its own.
`_extrude_quad(a, b, width, y)` (`scripts/ames_baker.gd`) offsets both ends
along the segment's own perpendicular and returns one closed quad. No two
quads shared a vertex. At a joint whose direction turns by θ, each
rectangle's outer corner stopped `(width / 2) × tan(θ / 2)` short of the
point where the ribbon's two outer edges should meet — for a 6 m creek about
0.26 m at a 10° bend. The lawn flat (0.04) showed in that wedge under the
creek top (0.06) or the trail top (0.07).

## What landed (2026-12-06)

**The rule** (`scripts/ames_baker.gd`, `_mitered_segments()` +
`_joint_reach()` + `_joined_runs()`): at each interior joint both adjoining
segments run `(width / 2) × tan(θ / 2)` past it along their own direction, so
the two rectangles' outer corners meet at the geometric miter point. The
reach is HELD to half the shorter adjoining segment. It is zero at the ends
of an open line, on a straight joint (under 1°) and beside a degenerate
segment. Centerline runs that end where another begins are joined first, and
a closed ring miters at its closure too.

**The two decisions left at pickup, taken narrow:**

- *Sharp bends need no special rule.* The hold does it: at the Moore
  Memorial cycleway hairpin (102.8° on a 1.68 m arm) the miter would need
  1.88 m and gets 0.84 — the notch halves and nothing can spike, because no
  segment ever runs further past a joint than half of its shorter neighbour.
- *Only the creeks and the trails miter.* The street ribbons, the lane marks
  and the rail still use the plain quad. Whether they nick at their corners
  is UNMEASURED (streets are wider and T-180's corner paint covers some
  joints); `_mitered_segments()` is there if a corner ever shows it.

**Measured on the re-bake** (`tools/bake_ames_chunks.gd`, 6.5 s): 555 tiles,
every count unchanged — `creek_quads` 525, `trail_quads` 924 — 87 tiles'
bytes moved, +115 bytes in all, and 28 chunk bounds grew (the extended
corners; the bounds are computed from the quads, so the T-220 invariant
holds without a change). Bake identity `e8e1ecf4…` → `62c44523…`.

**What it looks like.** Hidden pilot frames, the same orbit poses either
side of the re-bake (`ribbon-joints-before-after.jpg`): College Creek from
`-408.8,24,280.1,-45` — two wedge-shaped notches in the right bank at 2×, then
a continuous bank; the ISU Arboretum path corner from `-709.2,16,563.9,-135`
at 3× — a gap on the outside of the corner, then a closed corner; a path and
the creek from `-380,30,324,135` at 2× — notched at each bend, then closed.

## Verification

- **Red, final leg on the un-mitered bake, full gate:** Gate 1b exit 1 —
  `SIM FAIL ribbon_joint_miter: 14 failures in one line`: both quads at the
  creek bend (the joint edge AT the joint, 1.30 m short of the miter; no
  corner at the meeting point), both at the run-boundary bend (0.72 m), both
  at the trail bend (0.46 m) and the hairpin's two edges (0.84 m) — 179 pass
  + 1 fail = 180 results, zero script errors. A scratch probe (the leg's
  failure function called from a throwaway scene, seconds instead of six
  minutes) printed the same 14 first and `0 failure(s)` after the bake; its
  files were deleted.
- **Green, final bytes:** Gate 1 exit 0 on both legs; Gate 1b exit 0, **180
  PASS / 0 FAIL / 0 SCRIPT ERROR**, `SIM DATA ribbon_joint_miter: 4 joints
  meet their miter`; `ames_bake_determinism` green on the new hash (the
  in-scenario re-bake reproduces `62c44523…`), every count row green; Gate 2
  `ok=true`. Density windows 455.1 / 459.3 / 503.8 ms against the 750 ms
  budget (median 459.3, 42,436 nodes); the render ledger unchanged at 2,072
  MultiMeshes / 63,726 instances.
- **Entry-hardware floor (the gate box, 2026-12-06, on `918b5df`):** Gate 1
  PASS; Gate 1b **180 / 180** (`checks=180`, zero script errors in either
  log, the leg's own line identical to the local run — `4 joints meet their
  miter` — and `ames_bake_determinism` green on the pushed bake); the
  density leg's windows 533.8 / 550.9 / 567.9 ms against the 750 ms budget
  (median 550.9, 42,436 nodes); Gate 2 `ok=true` at **31 fps** against the
  floor of 30. `GATE-BOX RESULT: PASS`.

## Acceptance criteria

- [x] No notch on the outer edge of the four pinned bends — the creek bend,
  the creek bend on a run boundary, the trail bend and the hairpin, each
  checked against the baked quads (a full miter at the first three, the
  held reach at the hairpin); the before/after frames show the meanders
- [x] Still one quad per segment: `creek_quads` 525 and `trail_quads` 924
  unchanged; every quad read is a rectangle of its family's width
- [x] Sharp bends behave as decided (no spike) — the hold, pinned at the
  hairpin
- [x] Every bake-identity row re-pinned (`BAKE_SHA256`; no count moved);
  full Gate 1b green — 180 results for 180 scenarios, zero script errors
- [x] The T-215 entry-hardware floor on the pushed commit — Gate 1b 180 / 180
      at a 551 ms density median, Gate 2 at 31 fps (the Verification above)
- [ ] Gate 3 (owner): one low flight along College Creek and one along an
  Ada Hayden trail

## Record

Landed direct on the standing "start implementing those tickets" instruction:
part of the original batch (T-248's B), presentation-only (ribbon geometry
in the bake; no feel).

- **Blast radius, as landed:** `scripts/ames_baker.gd` (three helpers, two
  loops), the bake (87 tiles + the manifest), `tests/sim_test.gd` (one
  scenario with four joints, one re-pinned hash), `VERIFICATION.md` (the
  `ribbon_joint_miter` row, one Gate 3 line), `AGENTS.md` (one clause), notes
  in the T-174 and T-205 tickets.
- **Found on the way:** the filing's "first step at pickup" was right — two
  earlier tries at a creek view had landed in the canopy and in the ground.
  The poses that work are an ORBIT 34 m out and 24 m up around a named bend.
  The after pass lost its first two stops to the known first-teleport drop
  (one frame caught the camera before it had settled); four paired poses
  survived, three of them in the sheet.

## Related

T-248 (the batch this was filed in), T-174, T-205, T-220 (the chunk bounds
the extended corners grew), T-236 (the river ribbon is drawn on the lakes'
own path and has no joints to miter).
