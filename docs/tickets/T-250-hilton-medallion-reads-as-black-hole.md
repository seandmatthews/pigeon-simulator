# T-250 — Hilton Coliseum's medallion reads as a black hole on the east wall

- **Status:** done · **Category:** visual-design · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 2 · **Risk (1-5):** 1
- **Depends on:** T-190 / T-191 (the medallion law and the Hilton hero)
- **Refs:** the 2026-12-04 QA pass · before / after —
  [`hilton-medallion-relief-before-after.jpg`](../references/qa-2026-12-04/hilton-medallion-relief-before-after.jpg)
  · the finding —
  [`hilton-black-disc.jpg`](../references/qa-2026-12-04/hilton-black-disc.jpg)

## What the player sees

Before: a featureless black disc about 3 m across on Hilton Coliseum's east
wall, above the entry canopy — a hole or a missing texture.

Now: the same disc is a seal — a dark ring around an inner face a step proud
of it and a tone lighter. Measured in the close frame (1280 × 720): the disc
was one colour, `(29, 29, 25)`; it is now ring `(19, 18, 15)` and face
`(42, 42, 36)`, against the wall's `(112, 114, 106)`. The read is real but
subdued — the medallion law keeps the whole disc dark (under **Not done**).

Reproduce (pilot, never `--sound`):
`{"dev":"teleport","x":1378,"y":14,"z":198,"yaw_deg":90}` — the original
repro, a target 37 m east of the face (x ≈ 1341; the bird settles about a
metre nearer) — and, close,
`{"dev":"teleport","x":1356,"y":13.5,"z":197.5,"yaw_deg":90}` (15 m off the
face). Two pilot traps: the first teleport of a session can be dropped (read
the position back and retry), and the bird sinks after a teleport — pause
within half a second.

## What it is (verified)

The disc is the seal medallion: `SealDisc`, a `MeshInstance3D` built in
`_build_hilton_hero()` (`scripts/ames_world.gd:5081-5088`) from
`_row_taper_mesh(HILTON_SEAL_R, …)`, `HILTON_SEAL_R := 1.6` (`:4689`), turned
to face east at `HILTON_SEAL_POS := Vector3(69.1, 13.0, 0.0)` (`:4688`). It
was dark on purpose — the T-190 medallion law (no bright sign-like discs on
the water tanks or the drum; luminance ≤ 0.45) at one tone,
`Color(0.38, 0.36, 0.33)`. It carries no emission and no seal detail; the
cast letters were deferred to the R4 legal pass.

So the finding was a deliberate silhouette that failed its read, and the
read failed for a reason the law had not weighed: **the east wall is in the
sun's shade for the whole run.** The sun is set once, at `_ready`
(`scripts/main.gd:215`, rotation −50° / −30°), and never moves — it sits in
the south-west sky, so no east-facing surface is ever lit, and a 0.38
albedo there renders near-black.

## What landed (2026-12-06)

Option **A**, the ticket's default — plus one thing A did not spell out.

1. **The relief** (`scripts/ames_world.gd:5089-5098`): a second taper,
   `SealFace`, inside the ring — `HILTON_SEAL_FACE_R := 1.22` (0.76 of the
   ring, the Marston `MedallionRing` / `MedallionDisc` proportion of
   1.15 / 1.5), 0.12 m thick, its centre `HILTON_SEAL_FACE_STEP := 0.05` m
   east of the ring's, so its face stands **0.07 m proud** of the ring's.
   It is a named mesh extra beside `SealDisc` — not "two instances on the
   existing hero MultiMesh", as the ticket's default line said: a disc
   cannot ride the box path (the T-190 extras law).
2. **Two tones, both inside the law** (`:4592-4593`): the ring darkened to
   `Color(0.30, 0.28, 0.255)` (luma 0.283) and the face set at
   `Color(0.46, 0.44, 0.41)` — luma 0.4425, the law's ceiling being 0.45.
   This goes beyond A's letter, which was relief with the luminance kept.
   The reason is the shade: with no light raking that wall, there is nothing
   to shade a step, so the tone split carries the read. That is an
   inference from the light's fixed direction — **no relief-only build was
   captured**, so "a step alone reads as nothing" is not a measured claim.
3. **The retained record** (`:5141-5147`): a second `hilton_seal` entry for
   the face, so the record walk still covers every mesh. It moves one pin:
   the ring report's `hilton_parts` **17 → 18** (`tests/sim_test.gd:17555`).
4. **The gate.** `stadium_complex_dims`' seal arms gain the relief
   (`tests/sim_test.gd:11357` ff.): `SealFace` exists and is a cylinder
   with a material; it stands 0.03–0.10 m proud of the ring; its radius is
   0.6–0.85 of the ring's; both are straight cylinders; concentric within
   0.1 m and facing east; both tones ≤ 0.45 luma, the face at least 0.08
   lighter than the ring.

Rules kept: the medallion law unchanged in letter — the T-190 ticket carries
a relief clause; no emission, no letters, no mark.

## Record

**Gate runs (2026-12-06):**

- **Red-before, on the final leg** (the face's node name hidden, so the leg
  sees the known-bad "no inner face" state; the world file restored
  byte-exactly, md5-checked, before the green): **1 failure / 177 passes**, exit 1 — `stadium_complex_dims`: "the seal
  has no inner face (SealFace missing) - a bare disc reads as a hole";
  zero script errors.
- **The pin move, seen red**: the relief landed and the slot table still at
  17 — `r5_cutover_ledger: report hilton_parts=18 want 17 — a ring moved,
  re-pin`, 1 failure. Re-pinned.
- **Green**: **178 / 178** — 178 result lines for 178 scenarios — exit 0, zero
  script errors. The render audit did not move (2,072 MultiMeshes /
  63,726 instances: the face is a named mesh, not a MultiMesh); the
  density leg's windows 473.2 / 502.5 / 506.0 ms against the 750 ms
  budget (median 502.5, 42,434 nodes).
- **Gate 1**: import exit 0 (one accepted "resources still in use at exit"
  line), boot exit 0, zero script errors.
- **Gate 2**: `AUTOPLAY DONE ok=true` at 140 fps, zero script errors.

**A leg bug the first almost-green caught.** The leg as first written read
`CylinderMesh.radius`, a property that does not exist (it is `top_radius` /
`bottom_radius`). The red-before never reached that line — it stopped at
the first arm — so the first run with the face present died there: a
`SCRIPT ERROR`, no result line for `stadium_complex_dims`, 177 results for
178 scenarios — and `SIM SUMMARY` did not notice. It was caught by comparing
the pass count against 178, not by the summary. The leg now reads
`top_radius` / `bottom_radius` and also checks the tapers are straight; both
the red and the green above are on that final leg. The harness gap itself is
T-257.

**Evidence:** two hidden pilot sessions — before, after — the same script,
the ticket's repro and the close pose, the tree paused at each; the sheet
adds a 3 × crop of the disc.

**Not done, and what the owner should know:**

- **The read is subdued by construction.** The face sits at the law's
  ceiling and still displays at about a third of the wall's value (42
  against 112), although its albedo is about 0.7 of the wall's (0.44 against
  0.62 luma). Why the displayed ratio is so much steeper was not diagnosed
  here — the scene tone-maps with ACES and the taper's material is roughness
  1.0; either or both could account. Inside the law two levers remain, a
  darker ring and a wider face. A brighter medallion means raising the
  T-190 ceiling: the owner's call, not this ticket's.
- The cast letters stay the R4 legal pass's deferred item.
- Marston's medallion (ring and disc at one tone, relief only) is untouched.

**The entry-hardware floor (the gate box, 2026-12-06, on `4b734d0`):** Gate 1
PASS; Gate 1b **178 / 178** (`checks=178`, zero script errors in either log);
the density leg's windows 528.8 / 537.6 / 642.4 ms against the 750 ms budget
(median 537.6, 42,434 nodes — two more than T-247's run; the face is one
node, the second was not traced); Gate 2 `ok=true` at **31 fps** against the
floor of 30 — off the floor the T-246 and T-247 runs sat on.
`GATE-BOX RESULT: PASS`.

## Acceptance criteria

- [x] From the east at 30 m the disc reads as a seal (a ring and an inner
      face distinguishable), not as a hole — my eyes on the after frames at
      36 m and 14 m; the owner's own read is the Gate 3 line. Luminance
      stays ≤ 0.45 (pinned: ring 0.283, face 0.4425)
- [x] The seal arms of `stadium_complex_dims` stay green, extended with the
      new parts; the one pin that moved (`hilton_parts` 17 → 18) is re-pinned
      in the same change-set, seen red first
- [x] Full Gate 1b green — 178 result lines for 178 scenarios, zero script
      errors
- [x] The T-215 entry-hardware floor on the pushed commit — Gate 1b 178 / 178
      at a 538 ms density median, Gate 2 at 31 fps (the Record)
- [ ] Gate 3 (owner): the east approach to Hilton Coliseum

## Verification

Gate 1b — the `stadium_complex_dims` row (VERIFICATION.md) and the ring
report's `hilton_parts`. Gate 3 — the line above. Pilot repro: the two
teleports under *What the player sees*.

## Related

T-237 (the stadium next door), T-239 (the other "reads as a hole" surface),
T-257 (the harness gap the leg's bug exposed).
