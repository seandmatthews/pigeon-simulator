# T-250 — Hilton Coliseum's medallion reads as a black hole on the east wall

- **Status:** proposed · **Category:** visual-design · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 2 · **Risk (1-5):** 1
- **Depends on:** T-190 / T-191 (the medallion law and the Hilton hero)
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`hilton-black-disc.jpg`](../references/qa-2026-12-04/hilton-black-disc.jpg)

## What the player sees

A featureless black disc about 3 m across on Hilton Coliseum's east wall,
above the entry canopy. It reads as a hole or a missing texture, not as a
seal.

Reproduce: `{"dev":"teleport","x":1378,"y":14,"z":198,"yaw_deg":90}` (the
Hilton's east face is at x ≈ 1341; the disc sits at x ≈ 1341, y 13).

## What it is (verified — by design)

It is the ISU-seal medallion: `SealDisc`, a `MeshInstance3D` built in
`_build_hilton_hero()` (`scripts/ames_world.gd:4831`; the seal at
`:4866-4873`) from `_row_taper_mesh(HILTON_SEAL_R, …)`,
`HILTON_SEAL_R := 1.6` (`:4522`), turned to face east and set at
`HILTON_SEAL_POS := Vector3(69.1, 13.0, 0.0)` (`:4521`) — just proud of the
69 m drum, above the portico canopy. It is dark on purpose:

```gdscript
const HILTON_SEAL := Color(0.38, 0.36, 0.33) ## Medallion law: luminance ≤ 0.45.
```

(`scripts/ames_world.gd:4452`) — the T-190 medallion law (no bright sign-like
discs on the water tanks or the drum). It carries no relief, no emission and no
seal detail; the cast letters were deferred to the R4 legal pass
(`scripts/ames_world.gd`, around `:4418-4420`). So this is not a bug: it is a
deliberate silhouette that fails its read. The owner may close it as
by-design.

## Fix options (the owner picks at pickup — default in brackets)

- **[A. Relief inside the law.]** Two concentric tapers — an outer ring and an
  inner disc a step proud, as the Marston water tower's `MedallionRing` /
  `MedallionDisc` do (`scripts/ames_world.gd:4362-4375`) — so the disc reads
  as a seal in raking light. Luminance stays ≤ 0.45.
- **B. Lift the albedo** toward the wall's own value (still ≤ 0.45): less
  contrast with the wall, no new geometry.
- **C. Accept** and record.

Default: A (two instances on the existing hero MultiMesh).

## Blast radius

- `stadium_complex_dims`: the seal arms (`tests/sim_test.gd:10033-10070` — the
  luminance ≤ 0.45 law and the due-east orientation) and the band table
  (`:10046`); the Hilton part count in the r5 slot table.
- The T-190 medallion law as stated in `docs/tickets/T-190-*.md` — unchanged
  in letter, extended by a relief clause if A lands.
- VERIFICATION.md's `stadium_complex_dims` row (`:210`).

## Acceptance criteria (proposed)

- [ ] From the east at 30 m the disc reads as a seal (a ring and an inner
      face distinguishable), not as a hole; luminance stays ≤ 0.45
- [ ] The seal arms of `stadium_complex_dims` stay green or are re-pinned with
      the new parts
- [ ] Full Gate 1b green
- [ ] Gate 3 (owner): the east approach to Hilton Coliseum

## Verification (proposed)

Gate 1b — the rows above. Gate 3 — the line above.

## Related

T-237 (the stadium next door), T-239 (the other "reads as a hole" surface).
