# T-238 — Venue signs the player cannot see: Hickory Park is boxed in, three more are hard to find

- **Status:** done · **Category:** worldbuilding · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-197 (SignText and the legibility budget), T-198 / T-199
  (the sign tables and their gate scenarios), T-204 (the Hickory Park re-pin)
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`hickory-sign-in-slot.jpg`](../references/qa-2026-12-04/hickory-sign-in-slot.jpg),
  [`hickory-north-row.jpg`](../references/qa-2026-12-04/hickory-north-row.jpg),
  [`hickory-block-aerial.jpg`](../references/qa-2026-12-04/hickory-block-aerial.jpg),
  [`cys-roost-crown.jpg`](../references/qa-2026-12-04/cys-roost-crown.jpg),
  [`cys-roost-sheet.jpg`](../references/qa-2026-12-04/cys-roost-sheet.jpg),
  [`the-cafe-north-face-from-air.jpg`](../references/qa-2026-12-04/the-cafe-north-face-from-air.jpg),
  [`the-cafe-sign-sheet.jpg`](../references/qa-2026-12-04/the-cafe-sign-sheet.jpg),
  [`depot-sign-sheet.jpg`](../references/qa-2026-12-04/depot-sign-sheet.jpg),
  [`depot-from-air.jpg`](../references/qa-2026-12-04/depot-from-air.jpg)

Every venue sign comes from the tables in `scripts/ames_venue_signs.gd`, and
the gate scenarios `venue_signs_tier1` (`tests/sim_test.gd:14170`) and
`venue_signs_tiers` (`:14557`) re-derive each mount from the committed chunks
and the pack. The four cases below are separate entries in those tables; fix
them in one pass and re-pin once.

## 1. Hickory Park (tier 1) — the pylon is hidden behind a row of buildings

**What the player sees.** Nothing. The restaurant's north side is a row of
shop-size boxes; the sign is only visible from inside a 6 m slot.

**Why (verified).** Table entry `hickory_park`
(`scripts/ames_venue_signs.gd:299`): `"form": "pole"`,
`"body": "massing:way/196541966"`, `"face": "N"`, `"wall_u": 3382.0`,
`"mount_y": 0.0`, `"letter": 0.40`. `_mount()` (`:1318`) roots the pole on the
ground 0.21 m off the north face plane (`sign_text.gd:100`); the cabinet rides
at `POLE_CABINET_Y` 4.4. In the bake (`data/ames/chunks/chunk_13_5.json`) the
restaurant box is x 3322.7…3394.5, z 1404.3…1430.4, 14 m tall, and six
buildings stand directly north of it, 8–11 m tall:

| Pack id | x range | z range | Height |
| ------- | ------- | ------- | ------ |
| `way/1151614212` | 3332.6…3349.3 | 1377.7…1396.3 | 11 |
| `way/1151614213` | 3363.7…3369.5 | 1380.5…1398.1 | 8 |
| `way/1151614214` | 3374.9…3388.3 | 1384.2…1397.9 | 8 |
| `way/1151614215` | 3396.6…3407.7 | 1384.1…1399.3 | 8 |
| `way/1151614216` | 3417.6…3428.7 | 1384.5…1399.3 | 8 |
| `way/1151614217` | 3428.7…3442.8 | 1384.2…1398.9 | 8 |

The tan box `way/1151614214` sits squarely in front of x = 3382; the slot
between it and the restaurant is 5–6.4 m wide. T-204 moved the pylon onto the
north face because "it would stand inside the building's own mass now". In
real Ames the pylon faces S Duff Avenue, the 20 m primary street that runs
along the building's **west** side (centre line x ≈ 3297).

**Fix (proposed).** A west-face wall mount: `"face": "W"`,
`"wall_u": 1417.34`, `"mount_y": 0.0` → the pole stands at about
(3322.49, 1417.34), text facing west. The nearest street point is
(3297.1, 1415.9), 25.4 m out — inside the default frontage band `[4, 30]` —
and the facing-cone dot is ≈ 0.998. Two gate edits come with it:

- the frontage map at `tests/sim_test.gd:14196`
  (`"hickory_park": "Meadow Lane Court"`, band `[20, 70]` at `:14400-14407`)
  becomes `"South Duff Avenue"` with the default band;
- the hemisphere leg (`tests/sim_test.gd:14386-14390`,
  `mount_n.dot(poi_n) > 0`) fails against the pack POI's `facing_deg: 37.0`
  (`facing_src: "nearest_street:Meadow Lane Court"`): west is (−1, 0), the POI
  normal is (0.602, −0.799), dot = −0.602. Re-pin the POI facing in the pack
  to ≈ 269° (`facing_src` → South Duff Avenue). Only this sign reads that POI
  (`AmesDataPack.venues()` is used by `_add_cafe_tables` alone,
  `scripts/ames_world.gd:1665-1666`). Positions and facings are data — change
  them in `tools/ames_distill.py`, not in the sign code.

A free-standing apron pylon out by the street would need the POI *position*
moved too (the gate pins a face-`poi` mount to the POI ± 0.02 m,
`tests/sim_test.gd:14328-14331`, and the POI today is inside the building).
Default: the west-face mount.

## 2. Cy's Roost (tier 1) — the blade's top is inside a street tree's crown

**What the player sees.** From Welch Avenue the blade is a small dark bar
mostly lost in the boulevard tree in front of it; hunting for it at street
level the QA pass never got a clean read.

**Why (verified in the bake).** Entry `cys_roost`
(`scripts/ames_venue_signs.gd:154`): `"form": "blade"`,
`"body": "massing:way/241365820"`, `"face": "E"`, `"wall_u": 92.24`,
`"mount_y": 6.4`, `"letter": 0.15` (ten stacked lines; readable to 24 m by the
blade budget). The body's east face is x = −9.69; the blade hangs at
x = −8.91. A boulevard tree stands at (−7.2, 88.6): its crown spans y 7.6…14.0
and covers x −11.6…−2.8, z 84.2…93.0 (`TREE_ARCHETYPES`,
`scripts/ames_baker.gd:388-404`). The board spans y 5.1…7.7 plus its cap, so
the blade's top sits inside the crown's floor and its dark face reads as part
of the tree.

**Fix (proposed).** `mount_y` 6.4 → ≈ 3.4 (board y 2.1…4.7, under the crown's
7.6 m floor). The east face only allows u 86.1…98.4, so lowering — not sliding
along the wall — is the legal lever. No per-venue y pin exists in the gate.

## 3. The Cafe (tier 1) — the plaque sits behind the frontage tree row

**What the player sees.** From Northridge Parkway the building's north face is
a wall of tree trunks and crowns; the plaque at 5.4 m is glimpsed between
trunks and covered from any raised viewpoint.

**Why (verified).** Entry `the_cafe` (`scripts/ames_venue_signs.gd:330`):
`"form": "plaque"`, `"body": "massing:way/114039922"`, `"face": "N"`,
`"wall_u": 536.49`, `"mount_y": 5.4`, `"letter": 0.16` (readable to 22 m by
the plaque budget). The body is x 521.0…553.7, z −2890.6…−2872.1, 11 m tall
(`chunk_2_-12.json`). Four boulevard trees stand 4 m north of the wall at
x = 523.5, 531.3, 539.1, 545.5 (z ≈ −2895) plus the street row at
z ≈ −2911; crowns start at y 7.6, above the plaque, so the blockage is the
trunk line at street level and the crowns from the air
(`the-cafe-north-face-from-air.jpg`).

**Fix (proposed).** `letter` 0.16 → 0.24 ("The Cafe" is then 0.93 m wide
inside the 2.0 m face; readable to ~34 m) so the plaque reads between trunks.
`wall_u` 536.49 already sits in the widest trunk gap (531.3 … 539.1); keep it.
The gate pins this mount's x/y to ± 0.05 (`tests/sim_test.gd:14479-14483`) and
re-derives the letter from the record.

## 4. Cornbred Barbecue on the depot (tier 2) — the band sign is a smudge beyond 10 m

**What the player sees.** A white fleck on the depot's long north wall; the
tree row between Main Street and the wall hides it from the street.

**Why (verified).** Entry `cornbred_barbecue`
(`scripts/ames_venue_signs.gd:531`): face N, `wall_u` 2635.76, `mount_y` 2.6,
`letter` 0.26 on the 4 m depot band (`massing:way/260524827`, x 2606.6…2699.4,
z −194.9…−175.0), set back 51–56 m from Main (gate kind `"setback"`, band
30…70, `tests/sim_test.gd:14621`, `:14876-14879`). The BOX legibility budget
is 200 m per metre of cap height (`scripts/sign_text.gd:168-170`): 0.26 m
gives a nominal 52 m, but the QA read was ~10 m — the wall is in shade and
about twelve boulevard trees stand between Main and it
(`chunk_10_-1.json`: (2649.2, −236.0), (2650.7, −244.5), (2662.5, −224.7),
(2647.7, −210.8), (2634.2, −216.9) …, crowns to y 14).

**Fix (proposed).** `letter` 0.26 → 0.32, the largest that fits the face
(width 2.75 ≤ 2.8 = face 3.0 − 0.2 margin, `scripts/sign_text.gd:314`),
readable to 64 m in the clear. The tree row stays (it is the survey's real
streetscape); record that this sign is an oblique/air read by design.

## Checked and fine — Mother's Pub & Coffee

The QA pass first reported "no sign on the north face"; a re-shoot shows the
sign there: `mothers_pub_coffee`
(`scripts/ames_venue_signs.gd:436`, face N, `wall_u` −588.03, `mount_y` 3.4,
`letter` 0.26) renders on the building's north wall across West Street
([`mothers-pub-sign-on-north-face.jpg`](../references/qa-2026-12-04/mothers-pub-sign-on-north-face.jpg),
[`mothers-pub-sign-sheet.jpg`](../references/qa-2026-12-04/mothers-pub-sign-sheet.jpg)).
The earlier screenshot was of a neighbouring brown box. No fix.

## Record (landed 2026-12-05)

Four table edits in `scripts/ames_venue_signs.gd`, one pack field, two new
gate legs.

| Sign | Change | Result |
| -- | -- | -- |
| Hickory Park | `face` N → **W**, `wall_u` 3382 → **1417.34**; pack POI `facing_deg` 37 → **257** | the pylon on the west face over S Duff Avenue; frontage 24.4 m, facing-cone dot 0.974 |
| Cy's Roost | `mount_y` 6.4 → **3.4** | the board spans y 2.1…4.7, under the 7.6 m crown floor |
| The Cafe | `wall_u` 536.49 → **542.35**, `letter` 0.16 → **0.24** | readable to 34 m; both tree rows leave the line open |
| Cornbred Barbecue | `letter` 0.26 → **0.32** | 2.75 m of the 3 m band; readable to 64 m in the clear |

**Two findings beyond the ticket's analysis**

- **"Keep `wall_u` 536.49" would have left The Cafe hidden.** The ticket
  checked the four frontage trees (z ≈ −2895) but not the Northridge
  STREET row (z ≈ −2911): a tree at x 537.3 stood 0.8 m off the plaque's
  centre line, and the first sidewalk frame at (536, −2907) was a trunk.
  The bake's tree nodes show one station both rows leave open — the street
  gap 537.3…547.5 and the frontage gap 539.1…545.5 share the centre
  x ≈ 542.35 — so the plaque moved there, 5.9 m east of the POI's x (the
  nearest trunk is now 3.15 m off its centre line). A new gate leg reads
  the committed bake's trees: every tree north of the wall within 30 m
  stands ≥ 2 m off the plaque's centre line.
- **The POI facing is data, and the distiller had no override.** "Re-pin
  the POI facing to ≈ 269°" became a small mechanism:
  `POI_FRONTAGE = {"hickory_park": "South Duff Avenue"}` — a POI's facing
  aims at the nearest point of its NAMED survey frontage street instead of
  the nearest street of any name (Meadow Lane Court, behind the building).
  The derived value is **257°**, not the ticket's ≈ 269° estimate: the
  avenue's nearest centerline point to the POI sits a little south-west.
  The distiller stops if the named street is missing. Pack diff: one POI's
  `facing_deg` / `facing_src` plus a meta note. The bake is byte-identical
  (`e69e9d96` — a POI facing is not baked).

**A new gate leg — THE TREE CLEARANCE.** The acceptance asked for Cy's
Roost to be checked "against the bake's `trees`, not estimated". The leg
is broader: every tier-1 sign's own visual box (read off the live node)
is probed against the flora layer's own trunk/crown cylinders as the
world builds them (T-217's colliders) — 0 hits over 14 signs; with the
blade's old mount staged back, 1 hit, on Cy's Roost alone.

**The leg's own red-before nearly shipped false.** The first cut shaved
a flat 20 cm skin off every probe box, and a blade is 16 cm thick: a
negative `BoxShape3D` is a query that never runs (`BoxShape3D size
cannot be negative` in the log), so the "red" run at the old mount came
back green — 0 hits over 14 signs, every one vacuous. The skin is
per-axis now (never more than half the sign's own extent) and the leg
carries a control: before "0 hits" means anything, the same query must
see every cylinder of the canopy's first six chunk bodies (control 660 of 660 cylinders seen on the landed state).

**Recorded, not changed:** the depot's Main Street view stays
tree-occluded (the survey's streetscape) — that sign is an oblique/air
read by design. Hickory's pylon is still a wall-face cabinet, not a
free-standing apron pylon (that would move the POI position too).

**Evidence** (hidden, muted pilot sessions on the landed change):
`signs-hickory-after.jpg`, `signs-cys-roost-after.jpg`,
`signs-the-cafe-after.jpg`, `signs-cornbred-after.jpg` — the QA before
frames are this ticket's own refs.

**Pending human pass:** Gate 3 — the four sites from the street.

## Blast radius — what a fix re-pins

- `venue_signs_tier1` (`tests/sim_test.gd:14170-14507`): the frontage map
  (`:14196`) and Hickory's band (`:14400-14407`); the hemisphere leg
  (`:14386-14390`) against the re-pinned POI facing; The Cafe's x/y literals
  (`:14479-14483`); the band-fits-face legs (`:14374-14380`) re-derive from
  the new letters; the staged set must stay 0 (`:14216-14218`).
- `venue_signs_tiers` (`:14557`): the depot letter re-derives.
- `r4_cutover_text_ledger` (`tests/sim_test.gd:15688`, `TOTAL_PLACED 194`)
  re-reads the records — the count does not move.
- `data/ames/ames_core.json`: one POI `facing_deg` / `facing_src` (via
  `tools/ames_distill.py`).
- VERIFICATION.md rows for the three scenarios.

## Acceptance criteria (proposed)

- [x] Hickory Park's pylon is legible from S Duff Avenue's east sidewalk at
      (3309, 1417) looking east, and seen along the avenue from 60 m north and
      south (0.40 m letters sit at the edge of legibility at that range on a
      720p frame; the pole budget rates the cabinet readable to 104 m)
- [x] Cy's Roost's blade is clear of every tree crown in the committed bake
      (the gate probes the flora layer's own cylinders — and so does every
      other tier-1 sign) and reads from Welch Avenue at (−16, 92)
- [x] The Cafe's plaque reads from the Northridge Parkway sidewalk between
      trunks, with no trunk within 1 m of its centre line (nearest 3.15 m) —
      at (542, −2908): a street tree 0.8 m off the OLD centre line moved the
      plaque 5.9 m east, see Record
- [x] The depot band sign reads at 40 m from an unobstructed angle (the
      frame over Main Street's tree row), and the ticket records that the
      Main Street view is tree-occluded by design
- [x] All three gate scenarios green with the re-pins above; the Hickory Park
      POI facing change is recorded in the pack note (`poi_facing_note`)
- [x] Full Gate 1b green — 173/173
- [ ] Gate 3 (owner): fly the four sites from the street; each sign is found
      without hunting

## Verification (proposed)

Gate 1b — the rows above. Gate 3 — the line above. Pilot teleports (never
`--sound`): Hickory `{"dev":"teleport","x":3309,"y":5,"z":1417,"yaw_deg":-90}`;
Cy's Roost `{"dev":"teleport","x":-19,"y":5,"z":92.2,"yaw_deg":90}`; The Cafe
`{"dev":"teleport","x":536,"y":5,"z":-2907,"yaw_deg":180}`; depot
`{"dev":"teleport","x":2645,"y":6,"z":-203.6,"yaw_deg":-160}`.
