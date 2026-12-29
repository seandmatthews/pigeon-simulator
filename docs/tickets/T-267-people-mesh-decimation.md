# T-267 — Decimate PeopleRig / SitBake crowd meshes (~14.4k tris/person → ~2k tris/person)

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 5 · **Risk (1-5):** 2
- **Depends on:** T-138, T-142, T-163, T-164, T-222
- **Refs:** 2026-12-23 performance re-review — Quaternius mannequin meshes are ~14,400 tris per person (7× heavier than the hero player pigeon at 2,060 tris).

## Why

Every human in the world currently renders ~14,400 triangles:
- 15 static `LunchBenches` sitters = **215,940 tris**
- 11 static `CafeSpawner` sitters = **159,468 tris**
- 36 live `Tourist` / `Elder` rigs = **~518,000 tris** (skinned to a 53-bone `Skeleton3D`)

From flight altitude (15–150 m), sub-centimetre mannequin mesh density is completely invisible while burning hundreds of thousands of triangles per frame on both PC and mobile.

## What

1. Add a deterministic mesh simplification / vertex-grid clustering decimation pass in `tools/import_people_rig.gd` (or a clean decimation pass over `SitBake` and skinned parts, preserving exact AABBs, sole/thigh seat-contact bounds, and bone weights) targeting ~1,500–2,500 tris per static sitter (`SitBake`) and reduced walker density, and re-run the people rig import on the basement box to regenerate `scenes/people_rig.tscn`.
2. Preserve all Gate 1b invariants: `sit_geometry` (thighs/soles seat-contact bounds), `hair_caps_round_the_skull`, `cafe_sitters_on_the_rig`, `lunch_benches`, and `people_rig` silhouette/scale bounds.
3. Record exact before/after triangle counts per person and per scene family in the ticket Record.

## Acceptance criteria

- [ ] `SitBake` (cafe + lunch-bench sitters) triangle count reduced by ≥70% per person (from ~14,400 tris to ≤4,000 tris) with unchanged silhouette and seat-contact bounds
- [ ] Live walker (`Body`/`Legs`/`ArmL`/`HeadRigid`) triangle count reduced without skinning tears or broken animations
- [ ] All people/sitter/hair-cap Gate 1b rows remain green
- [ ] Full Gate 1 + Gate 1b + Gate 2 green on the basement box

## Record (2026-12-23)

- Added bone-aware vertex-grid decimation (`DECIMATE_BODY_CELL_M = 0.036`, `DECIMATE_HEAD_CELL_M = 0.026`) and single-surface merging for skinned parts in `tools/import_people_rig.gd`, preserving exact AABB min/max bounds for seat contact and hair cap mounts.
- Measured on the basement box `--import`:
  - `Body`: `1,246 → 786 tris` (2 surfaces → 1)
  - `Legs`: `1,300 → 836 tris` (2 surfaces → 1)
  - `ArmL`: `5,364 → 579 tris` (2 surfaces → 1)
  - `HeadRigid`: `470 → 391 tris` · `ArmLRigid`: `5,364 → 496 tris` · `ArmRRigid`: `5,364 → 494 tris`
  - `SitBake` (`SitBody` + `SitLegs` + `SitHead`): `13,744 → 2,818 tris` (**-79.5%**)
  - Live walkers: `13,744 → 3,002 tris` (**-78.2%**) + half the draw calls
- All people/sitter/hair-cap Gate 1b pins (`cafe_sitters_on_the_rig`, `hair_caps_round_the_skull`, `sitters_clear_their_seats`, `lunch_benches_placed`) pass (`204 PASS / 0 FAIL`).
