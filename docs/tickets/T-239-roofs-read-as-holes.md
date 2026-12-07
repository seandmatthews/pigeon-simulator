# T-239 — Roofs that read as holes: the Memorial Union's near-black slate and two-thirds of the town's shingles

- **Status:** done · **Category:** visual-design · **Ring:** QA pass 2026-12-04 ·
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

*(Landing note, 2026-12-06: the analysis below found the dark albedo and
stopped one step short — the dominant cause was the MESH, lit inside-out.
Kept as written; the Record has the whole story.)*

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

## Record (landed 2026-12-06 — built, gated and captured 2026-12-05)

**The "black wedge" was a winding bug, not a colour.** The ticket's lift
(`#3F444C` → `#5A6068`) was applied first and measured: the shaded slope went
(20,24,27) → (32,37,41) on screen — still a black wedge at a glance. Lifting
the albedo hard enough to matter (`#99A3B1`, tried and rejected) made the
sunward faces glare at (175,176,170). The measurement that broke the case:
the flat 30 m top deck stayed (29,39,28) — the sky's dark-green GROUND
hemisphere colour — at every albedo, in every view.

Every quad of `_row_loft_mesh` (and the campanile cap's loop it was copied
from) was wound "outside-out" by the right-hand rule — which is a BACK face
to Godot (front faces wind clockwise seen from the shaded side). Culling is
off on these meshes, so the faces drew, but the renderer flips a back face's
normal: each roof was lit from the INSIDE. The sunward slopes rendered
shaded, the anti-sunward ones "lit", and the deck was lit as a face pointing
down. The audit named six of the seven hand-built hero surfaces: Morrill's
hip, the campanile cap, the Farm House gable (two surfaces), the MU's slate
hip, the depot's hip.

| Change | Where | Result |
| -- | -- | -- |
| Triangle order `[0,1,2,0,2,3]` → `[0,2,1,0,3,2]` in both quad builders | `scripts/ames_world.gd` (`_row_loft_mesh`, `_make_campanile_cap_mesh`) | roofs light from the outside; the MU deck (29,39,28) → (118,118,116), the sunward slope (32,37,41) → (97,96,89), the shaded slope (33,38,42) |
| `MU_SLATE` + `ROW_MORRILL_SLATE` `#3F444C` → **`#5A6068`** | `scripts/ames_world.gd` | the ticket's default reads right once the mesh is honest; Morrill shares it (checked in the same fly-by, as the ticket asked) |
| `ROOF_SHINGLES` mid `#43434A` → **`#4B4B52`**, dark `#3A3A3E` → **`#45454B`**; `BIG_ROOF_AREA := 300.0` — every roof past it wears the weathered head | `scripts/ames_baker.gd` | 3,035 of the 8,921 gables are "big" (the median gable is 222 m²); bake re-pinned `84afc348bdd47a14997d179da5cbbeb33ded6d8f9d35825a58c2ed8f10645002`, 329 tiles recolored, every count unchanged |

**Two new gate legs, each proven red first**

- `hero_mesh_winding` — no `Hero*` ArrayMesh surface carries a triangle whose
  winding faces its own shading normal (18 heroes, 7 surfaces, 98 triangles;
  vacuity guards on both counts). Red-before with both builders staged on the
  old order: 6 inside-out surfaces, each named. Green on the fix: 0.
- `ames_filler_variants`' ROOF PALETTE LAW — every baked prism wears a
  `ROOF_SHINGLES` entry exactly, and every roof past `BIG_ROOF_AREA` wears the
  head. Red-before on the old bake: 3,035 big roofs, 1,989 off the head.

**Survey deviations (recorded as the ticket allows):** §1.4's slate row
`#3F444C` → `#5A6068` (MU, Morrill); §1.10's shingle tail `#43434A` →
`#4B4B52` and `#3A3A3E` → `#45454B`. `CAMPANILE_SLATE` (`#3F444D`) is
untouched — the cap needed the winding only.

**Recorded, not changed**

- Shaded roof slopes stay dark: the boot's light gives a face away from the
  sun about an eighth of a sunlit face's radiance, whatever its albedo. The
  fabric's "burnt blocks" are that, and only the sun/ambient A/B (fix 3, the
  owner's one look decision) moves it.
- Morrill's roof was black for the same reason as the MU's — found in the
  fly-by the ticket asked for, fixed with the same line.
- The Farm House gable and the depot hip were inside-out too; they now light
  correctly (no separate evidence frames — the gate leg is their record).

**Evidence** (hidden, muted pilot sessions, paused frame-stepping, same
poses): `roofs-mu-before-after.jpg`,
`roofs-campanile-morrill-before-after.jpg`, `roofs-fabric-before-after.jpg`.

**Pending human pass:** Gate 3 — the MU from the south and from 220 m, the
campanile cap, the north fabric.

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

- [x] The MU roof reads as dark grey slate in a default-boot frame from the
      south and from 200 m up — no pixel block of pure black; the before/after
      pair is committed to the evidence folder (`roofs-mu-before-after.jpg`;
      pixels under luma 22 fell 605–1,623 per view → 0–360, and what remains
      is tree/shadow, not roof)
- [x] In a 160 m frame over the north fabric, roofs read as dark roofs, not
      holes (`roofs-fabric-before-after.jpg`; the darkest-slope pixels under
      luma 60 fell 32,566 → 1,822 in the same pose). The change there is
      SUBTLE by construction — a shaded gable slope is lit by ambient alone,
      whatever its albedo — so "distinguishable from shadow" is the owner's
      call on the Gate 3 line
- [x] The new hexes are pinned in the owning scenarios (`hero_mesh_winding`
      carries the MU + Morrill slate #5A6068 through the campus-heroes and
      MU/Parks tables; `ames_filler_variants` carries the shingle palette);
      deviations from the survey's §1.4 / §1.10 colours are recorded below
- [x] Part 2 landed: the bake identity re-pinned (`84afc348…`, 329 tiles
      recolored, every count unchanged), full Gate 1b green — 174/174
- [ ] Gate 3 (owner): the two teleports above

## Verification (proposed)

Gate 1b — the rows above. Gate 3 — the line above.

## Related

T-231 (the same roofs' shapes), T-248 (the distance-artifact batch — its roof
crosshatch turned out to be this same defect on the massing prism), T-237 (the
same light-path question on the stadium bowl).

## Later: the audit missed the massing prism (T-248, 2026-12-06)

This ticket's law was pinned on the `Hero*` meshes only. The unit gable behind
8,921 anonymous roofs — `_make_prism_mesh()`, T-206 — carried the same defect
on all 8 triangles, hidden by a double-sided material: every gable shaded
inverted, and The Cafe's rendered-lit slope shadow-acned. T-248 re-wound it and
put the prism under this audit (`hero_mesh_winding` now reports `; prism 6
tris`).

Not audited either, as of 2026-12-06: the normal-up flat ArrayMeshes — the
campus lawn (T-187) and the lot asphalt (T-249) — take the baker's
ear-clipping order as their winding behind a double-sided material, and the
unit triangle that draws the bake's own flats is mapped per instance. A
mirrored triangle among them would shade as facing down. Lawns read uniform
in every frame of the 2026-12-06 passes, which is what consistent winding
looks like; nobody has checked.
