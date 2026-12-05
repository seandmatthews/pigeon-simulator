# T-239 — Roofs that read as holes: the Memorial Union's near-black slate and two-thirds of the town's shingles

- **Status:** proposed · **Category:** visual-design · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 3 · **Risk (1-5):** 1
- **Depends on:** T-189 (the Memorial Union hero), T-206 (the roof variants
  and the shingle palette); rides with T-231 if both re-bake
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`mu-roof-black.jpg`](../references/qa-2026-12-04/mu-roof-black.jpg),
  [`mu-roof-black-west.jpg`](../references/qa-2026-12-04/mu-roof-black-west.jpg),
  [`roofs-dark-fabric.jpg`](../references/qa-2026-12-04/roofs-dark-fabric.jpg)
  · real building: [Memorial Union, Iowa State (Wikipedia)](https://en.wikipedia.org/wiki/Memorial_Union_(Iowa_State_University))

## What the player sees

- **The Memorial Union's roof is a solid black wedge** with dark boxes on it,
  on a cream limestone-coloured building. From the south (the campanile side)
  and from the air it reads as a hole in the campus, not as a roof.
- **Across north Ames and the residential fabric most roofs are near-black
  charcoal**; slopes out of the sun go fully black, so from the air whole
  blocks look burnt.

Reproduce: `{"dev":"teleport","x":363,"y":40,"z":-170,"yaw_deg":180}` (the
MU), `{"dev":"teleport","x":1400,"y":160,"z":-2400,"yaw_deg":180}` (north
fabric).

## Why it happens (verified)

**The Memorial Union is not on the shingle palette — it is a deliberate dark
slate.** The MU is a T-189 hero: its massing is hidden and the runtime hero
draws a `SlateHip` mesh (`scripts/ames_world.gd:3885-3893`) in

```gdscript
const MU_SLATE := Color(0.247, 0.267, 0.298) ## #3F444C the §1.4 slate row (shared with Morrill).
```

(`scripts/ames_world.gd:3230`), eaves at 20 m rising to `MU_HIP_RIDGE := 24.0`
(`:3260`) over a 110 × 110 m plan — a very large plane of a very dark albedo.
The rooftop boxes are the hero's own (the ridge chimneys ride the
`limestone_shade` band, around `:3854-3856`); against the slate they read as
black blocks.

**The town's shingles are dark by palette.** `ROOF_SHINGLES`
(`scripts/ames_baker.gd:337-341`) is three colours — `#4E4E52` weathered
shingle, `#43434A` mid, `#3A3A3E` dark — chosen per building by id hash,
`ROOF_SHINGLES[(roll / 4) % 3]` (`scripts/ames_baker.gd:1299`). Two thirds of
the stock therefore lands on the two darkest entries. Roof prisms render as
plain shaded `StandardMaterial3D` with `vertex_color_use_as_albedo` and
`roughness = 1.0` (`_make_vertex_color_material()`,
`scripts/ames_world.gd:7963-7967`). Nothing darkens them on purpose: the sun
is warm at 1.1 energy with sky-only ambient (`scenes/main.tscn:24-27`,
`:61-64`), so any slope facing away from it drops below its albedo to black.

The real Memorial Union is a limestone building; its roof is darker trim, not
a void. The survey's §1.4 "slate row" picked the hex; deviating is allowed
when the deviation is recorded.

## Fix (proposed — defaults in brackets)

1. **Lift the MU slate's value, keep its hue:** `MU_SLATE` `#3F444C` → about
   `#5A6068` (0.353, 0.376, 0.408), so a shaded slope still reads as slate
   grey. Record the §1.4 deviation beside the constant. Morrill Hall shares
   the constant (see its comment) — check it in the same fly-by.
2. **Lift the two dark shingles and bias the hash toward the light one for big
   roofs:** e.g. `#43434A` → `#4B4B52`, `#3A3A3E` → `#45454B`; for footprints
   over ~300 m² always use the weathered head `#4E4E52` (the same house-scale
   test T-231 introduces).
3. **Do not** change the sun or ambient for this — that is a whole-world look
   decision (and T-237's bowl wash is the same question); one Gate 3 A/B there
   is enough.

Part 1 is a script constant (no re-bake: the hero is built at runtime). Part 2
changes every chunk's roof `c` fields → a full re-bake and the bake-identity
re-pins, so land it in the same re-bake as T-231 if both are picked.

## Blast radius — what a fix re-pins

- `MU_SLATE` is pinned by the campus-heroes scenario that reads the MU's
  bands (find the `SlateHip` hex in `tests/sim_test.gd`'s campus-row table —
  the T-189 arms) and by the T-201 plaque mount if it derives off the hero
  parts; VERIFICATION.md's T-189 row.
- Part 2 only: `ames_filler_variants` (`tests/sim_test.gd:1091`, the
  per-entry law `:1176-1210`), `ames_skeleton_palette` (chunk `colors.roofs`),
  `BAKE_SHA256` / `MANIFEST_TOTALS` (`tests/sim_test.gd:16031-16038`),
  `ames_bake_determinism`, `r5_cutover_ledger`.
- Docs: T-189 and T-206 landing records; the deviation notes in this ticket.

## Acceptance criteria (proposed)

- [ ] The MU roof reads as dark grey slate in a default-boot frame from the
      south and from 200 m up — no pixel block of pure black; the before/after
      pair is committed to the evidence folder
- [ ] In a 160 m frame over the north fabric, roofs read as dark roofs, not
      holes; the darkest shingle's shaded slope is still distinguishable from
      shadow
- [ ] The new hexes are pinned in the owning scenarios; deviations from the
      survey's §1.4 / §1.10 colours are recorded
- [ ] If part 2 lands: bake-identity rows re-pinned, full Gate 1b green
- [ ] Gate 3 (owner): the two teleports above

## Verification (proposed)

Gate 1b — the rows above. Gate 3 — the line above.

## Related

T-231 (the same roofs' shapes), T-248 (shadow-edge quality — a darker roof
makes the serrations more visible), T-237 (the same light-path question on the
stadium bowl).
