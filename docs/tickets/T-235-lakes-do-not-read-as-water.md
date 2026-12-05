# T-235 — Lakes do not read as water: one khaki colour for both lakes, no shine

- **Status:** proposed · **Category:** visual-design · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-174 (the flat families), T-205 (Ada Hayden and the quarry
  bank); pairs with T-234 (water is solid ground)
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`lake-laverne-from-air.jpg`](../references/qa-2026-12-04/lake-laverne-from-air.jpg),
  [`lake-laverne-low.jpg`](../references/qa-2026-12-04/lake-laverne-low.jpg),
  [`lake-laverne-nw.jpg`](../references/qa-2026-12-04/lake-laverne-nw.jpg),
  [`ada-hayden-from-air.jpg`](../references/qa-2026-12-04/ada-hayden-from-air.jpg),
  [`ada-hayden-low.jpg`](../references/qa-2026-12-04/ada-hayden-low.jpg)

## What the player sees

- **Lake LaVerne** (pack polygon 11,040 m², centre (176, −87)) is an opaque
  khaki-grey disc — the value of wet pavement — at bird height and from the
  air. The creeks beside it are clearly blue-green.
- **Ada Hayden Lake** (52.1 ha, centre (1793, −4954)) is the same khaki under a
  pale gravel shore band, inside a pale park lawn: from ~450 m the three tones
  merge and the quarry lake reads as bare ground. At water level it is a flat
  pale plain.

Reproduce: `{"dev":"teleport","x":176,"y":120,"z":-87,"yaw_deg":180}` and
`{"dev":"teleport","x":1793,"y":450,"z":-4700,"yaw_deg":180}`.

## Why it happens (verified)

- **One constant, chosen to differ from the creeks.**
  `const COLOR_WATER := Color(0.275, 0.329, 0.247) ## #46543F olive-brown.`
  (`scripts/ames_baker.gd:439`). The comment above the flat-family colours
  records the intent (`:161-164`): "The lake keeps the §1.2 olive-brown
  (#46543F, unchanged); the creeks become GREEN-BLUE ribbons (they must not
  read as more lake)". The creeks are
  `COLOR_CREEK := Color(0.275, 0.4, 0.388) ## #466663` (`:169`). Every baked
  chunk carries it as `colors.water_tris`; both lakes share it (113 lake
  triangles for LaVerne, 262 for Ada Hayden of 375 in the manifest).
- **The surface is matte.** Lake and lawn triangles are folded into the same
  per-chunk "Patches" MultiMesh (`_tris_multimesh()`,
  `scripts/ames_world.gd:2164`) on one shared material (`_tri_mesh()`, around
  `:7893`): `StandardMaterial3D`, `vertex_color_use_as_albedo`, roughness 1.0,
  fully opaque, normals straight up — flat Lambert shading, no specular, no
  transparency.
- **Ada Hayden's bank adds to the wash.** The pack's `bank: "quarry"`
  (`tools/ames_distill.py:550`) paints the shore band
  `COLOR_QUARRY_BANK := Color(0.659, 0.631, 0.580) ## #A8A194 pale gravel
  (estimate)` (`scripts/ames_baker.gd:174`) above the lawn; pale band, pale
  lawn and khaki water have near-identical values from the air.
- The survey's §1.2 pick is the origin (`docs/references/ames-survey/MODELING-SPECS.md`);
  deviating from a survey colour is allowed when the deviation is recorded.

## Fix (proposed — defaults in brackets)

1. **Recolour the lakes into the water family.** Lake LaVerne
   `#3E6A66` (0.244, 0.416, 0.400), Ada Hayden `#4E7278` (0.306, 0.447, 0.471)
   — a deeper blue-green than the creeks, so the creeks still do not "read as
   more lake". Keep `COLOR_CREEK` as it is. Record the §1.2 deviation in the
   ticket and next to the constant.
2. **Give water its own material.** Split `water_tris` out of the shared
   "Patches" MultiMesh into a per-chunk water MultiMesh with roughness ~0.25
   (a sun highlight on the flat) and optionally a slightly raised y so the
   shore band still wins. Cost: at most one extra draw per water-bearing chunk
   (only the two lakes carry `water_tris`) — inside the 2,100 whole-world draw
   ceiling; re-measure rather than assume.
3. **Optional:** drop Ada Hayden's quarry bank one step darker (e.g.
   `#9A9386`) so the lake is framed rather than blended.

## Blast radius — what a fix re-pins

- **`ames_skeleton_palette`** (`tests/sim_test.gd`, around `:3199-3215` for the
  colour table and `:3250-3262` for the water height) pins the chunk `colors`
  and `water` y = 0.02.
- **The creek/lake gap rule:** `creek_lake_gap <= 0.05` fails with "creek color
  too close to the lake olive" (`tests/sim_test.gd:3498-3501`). It compares
  the two colours so lakes stay distinct from creeks; with teal lakes the new
  gap is ~0.07 for the proposed pair — re-derive and re-pin, and update the
  failure text (the lake is no longer olive).
- **Bake identity:** every chunk document carries `colors.water_tris`, so a
  colour change re-bakes all 553 chunks → `BAKE_SHA256` + `MANIFEST_TOTALS`
  (`tests/sim_test.gd:16037-16042`), `ames_bake_determinism`,
  `r5_cutover_ledger` bake identity.
- `ames_bake_census` (LaVerne water area ± 1 %, `tests/sim_test.gd:858-884`),
  `ames_extension_north` (Ada Hayden 521,167 m² ± 500 and the bank,
  `:2440-2456`), the swan circuit and LaVerne dress arms — geometry unchanged,
  must stay green.
- `ames_world_render_budget` (`DRAW_BUDGET` 2100, `tests/sim_test.gd:2754`) and
  the r5 ledger's `AUDIT_MM_NODES 2001 / AUDIT_INSTANCES 60186`
  (`:16058-16060`) if the water split adds MultiMesh nodes.
- VERIFICATION.md rows for each scenario above.

## Acceptance criteria (proposed)

- [ ] Both lakes bake in a blue-green that reads as water at bird height and
      from 450 m; the creeks remain visibly a different, lighter shade
- [ ] The water surface shows a sun highlight (its own material, roughness
      ≤ 0.3) without becoming mirror-like or transparent
- [ ] Ada Hayden's lake is distinguishable from its park lawn and gravel band
      in a 450 m frame
- [ ] The new colours are pinned in `ames_skeleton_palette`; the gap rule is
      re-derived with an updated rationale
- [ ] Whole-world draw count stays under the pinned ceiling (or the ceiling row
      is re-pinned with the measurement)
- [ ] Full Gate 1b green after the re-bake and identity re-pins
- [ ] Gate 3 (owner): the two teleports above, plus one low pass along
      College Creek for the creek/lake contrast

## Verification (proposed)

Gate 1b — the re-pins above. Gate 3 — the line above; compare against the
evidence frames in this folder.

## Related

T-234 (water is solid ground), T-236 (the Skunk River — it should take the new
water colour too), T-185 (LaVerne's waterline fringe and reeds,
`scripts/ames_world.gd:1248-1276` — they will read better against teal).
