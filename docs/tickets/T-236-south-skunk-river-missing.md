# T-236 — The South Skunk River is missing: Sleepy Hollow's canoe access has no river

- **Status:** done · **Category:** worldbuilding · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 3 · **Risk (1-5):** 2
- **Depends on:** T-174 (creek ribbons), T-205 (the north parks and Sleepy
  Hollow); rides with T-234 (water contact) and T-235 (water colour)
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`sleepy-hollow-no-river.jpg`](../references/qa-2026-12-04/sleepy-hollow-no-river.jpg),
  [`ada-hayden-from-air.jpg`](../references/qa-2026-12-04/ada-hayden-from-air.jpg)
  · real world: [Sleepy Hollow Access (Story County)](https://www.mycountyparks.com/county/story/Park/Sleepy-Hollow),
  [South Skunk River Water Trail](https://www.storycountyiowa.gov/1496/South-Skunk-River-Water-Trail)

## What the player sees

The park entry "Sleepy Hollow" — a canoe access on the South Skunk River in
real Ames — sits on plain lawn with no river anywhere. The Skunk is the largest
watercourse in the box and the town's big natural feature; it is absent.

Reproduce: `{"dev":"teleport","x":2376,"y":40,"z":-4880,"yaw_deg":180}` (`yaw_deg`
0 looks north up the reach — the QA frame's heading).

## Why it happens (verified)

- **The distiller has no rule for linear water except two hard-coded creeks.**
  `build_water()` (`tools/ames_distill.py:491-592`) admits: Lake LaVerne by
  relation (`:494-516`); every *named* closed `natural=water` way of ≥ 1 ha
  with its bbox centre in core (`:529-556`); then
  `for creek in ("College Creek", "Ioway Creek")` (`:566-591`) — `width_m: 6.0`,
  `width_source: "default"`. A `waterway=river` line is never looked at.
- **The river is in the OSM extract.** Way `189317099`, tags
  `waterway=river`, `name="South Skunk River"`, 845 nodes, all present in
  `docs/references/ames-survey/osm/ames_merged.json`. Inside the game box it
  runs 4.91 km over x 2288…3561, z −5396…−2789 (175 in-core points). Its
  closest approach to the Sleepy Hollow access point (2376, −4940) is 58 m; to
  Ada Hayden Lake's centre, 496 m.
- **No waterway way in the extract carries a `width` tag**, so any width is a
  recorded estimate.
- Other named streams that the same gap leaves out (in-core length over
  ways): Worrell Creek 3.55 km over 10 ways, Clear Creek 1.65 km over 6 ways
  (Onion Creek is entirely outside the box). 202 unnamed `waterway=stream`
  ways also exist.
- **The bake side is ready.** Creeks are extruded with the ordinary
  `_extrude_quad(..., width, CREEK_Y)` path (`CREEK_Y := 0.05`,
  `scripts/ames_baker.gd:130`; box tops at 0.06, over the lawn at 0.04, with a
  lake-interior skip for the run through Lake LaVerne). A wider ribbon needs
  only a new `kind` on the same path.

## Fix (proposed — defaults in brackets)

1. **Distil the river.** Add a river rule to `build_water()`: named
   `waterway=river` ways with segments in core → an entry
   `{"kind": "river", "name": …, "centerlines": runs, "width_m": W,
   "width_source": "estimate (no OSM width tag)", "in_core_km": …}`, using the
   creek code's `segs_in_bbox` / `runs_from_segments`. `[W = 34 m]` — the
   South Skunk at Ames is roughly 25–40 m wide (estimate; pin it from imagery
   at the Sleepy Hollow bridge before committing and say so in the ticket).
2. **Bake it as a river.** A wider ribbon on the creek path, plus a bank band
   (reuse the Lake LaVerne shore-band code, `scripts/ames_baker.gd:781-813`)
   so the river has a visible edge through the parks. Keep it above the lawn
   (`CREEK_Y` stack), so no park `holes` cut is needed.
3. **[Owner pick] Generalise or stay narrow.** Either keep the creek list
   hard-coded and add only the Skunk, or replace the list with "every named
   `waterway` in `river / stream` inside core" (adds Worrell and Clear Creek;
   the 202 unnamed streams stay out). Default: named-only rule, creeks
   included.
4. **Keep the list order law:** `water()[0]` must stay Lake LaVerne
   (`tests/sim_test.gd:2440-2441`: the swans read the first lake). Append the
   river after the creeks and pin its index.

## Blast radius — what a fix re-pins

- `ames_bake_census`: `creek_quads == pack non-degenerate segments`
  (`tests/sim_test.gd:726-729`) — the river needs its own family or an
  amended count rule.
- `ames_data_integrity` (water count: 4 entries today), the manifest totals
  and `BAKE_SHA256` (`tests/sim_test.gd:16037-16042`),
  `ames_bake_determinism`, `r5_cutover_ledger` bake identity,
  `ames_world_render_budget` (a few hundred flat instances),
  `ames_chunk_bounds_cover_flats` (the T-220 invariant — the river must sit
  inside its chunks' recorded bounds).
- `ames_skeleton_palette` (a colour for the river family — it should take the
  T-235 water colour and bank band).
- `ames_extension_north` (Ada Hayden park area/lawn cut — unchanged unless the
  band overlaps the park polygon).
- T-205's ticket table (water entries 4, crossings 9 → 14, trails 69) and the
  AGENTS.md R4 paragraph that quotes "4 water entries" if it does; the
  VERIFICATION.md rows above.

## Acceptance criteria (proposed)

- [x] The pack carries a `kind: "river"` entry for the South Skunk River with
      ≥ 4.5 in-core km and a recorded width + provenance — 4.91 km; the width is
      the mapped banks' (29.4 m median), see Record
- [x] After the re-bake, a continuous water ribbon (plus bank band) runs the
      river's in-core course; it passes within 100 m of (2376, −4940) — 37 m;
      538 triangles + 538 band quads, pinned
- [x] The ribbon is walk-through/water-contact consistent with whatever T-234
      lands (same water area treatment) — a visual flat like the lakes today
      (no collider); T-234 now has the river's polygon to read
- [x] `water()[0]` is still Lake LaVerne; the river's index is pinned — last,
  index 4
- [x] New Gate 1b scenario `skunk_river_present` (pack entry + baked ribbon
      read off the committed chunks + the Sleepy Hollow proximity)
- [x] Full Gate 1b green after the identity re-pins — 173/173 (172 + the new
  row)
- [ ] Gate 3 (owner): fly the reach from the north cap on the core's east edge
      (≈ `3560,80,-5430`) to the south cap (≈ `3560,80,-2780`); the canoe access
      sits 37 m off a bank

## Verification (proposed)

Gate 1b — the new scenario plus the re-pins. Gate 3 — the flight above.
Pilot repro: the teleport at the top (never pass `--sound`).

## Record (landed 2026-12-05)

**The river is a mapped bank polygon, not a ribbon.** The fix above was
planned as a 34 m ribbon along the waterway line, "pin the width from
imagery". A second look at the extract before writing any code found the
banks already mapped: relation `1782893` (`natural=water` + `water=river`,
"South Skunk River") is a multipolygon whose outer ring is the river's two
banks. The distiller's closed-way lake rule cannot see relations (LaVerne's
is matched by name), so nobody had looked at it. The extract carries 7 of
the relation's 22 outer ways — both banks, complete, across the whole
in-core reach. Consequences:

- **The width is data.** 29.4 m median bank-to-bank over 287 bank vertices
  (13.4–68.2) — the 34 m estimate and the imagery step are moot.
- **The meanders are real** (a 540-point ring), not a buffered line.
- **The reach runs edge to edge.** The Skunk enters the core's EAST edge
  near z −5450 and leaves it near z −2770 on a 4.9 km westward loop. The
  QA note's "x 2288…3561, z −5396…−2789" was the chord of that loop read
  as a mid-box start; both ends close along the box edge exactly where
  every street ends.

**The owner pick, taken narrow — because the default measured as gameplay.**
The ticket's default ("every named waterway in river / stream") would add
Worrell Creek (3.55 km / 255 segments) and Clear Creek (1.65 km / 129) —
and, since `_add_ground_rings()` puts the T-176 crumb ring along EVERY
water entry's centerlines, up to 768 new bread spots (2.4% of the 31,572).
That is a bread-economy change, which routes through the pipeline, not a
worldbuilding ticket. So the creek list stays hard-coded, the river gets no
crumb ring (a polygon entry carries no `centerlines`; the ring loop is now
pinned to `kind == "creek"`), and the spot count never moved. Proposed as a
follow-up for the owner: Worrell + Clear Creeks WITH their rings.

**What landed**

- `tools/ames_distill.py`: `build_rivers()` — named `water=river` water
  relations → one `kind: "river"` entry, appended after the creeks (index
  4; `water()[0..3]` byte-identical). `_stitch_chains()` joins the outer
  ways by shared endpoints; `_clip_chain_to_core()` clips each bank to the
  core box; the two pieces close into one ring with one cap on the box edge
  at each end. The distiller stops (not silently re-bakes) if the banks do
  not chain into exactly two, if the caps are more than 250 m apart, if the
  area leaves 10–22 ha (14.68 at landing), or if the named centerline's
  in-core length disagrees with the banks' mean by 25%. The pack carries
  `width_m` 29.4, `width_range_m`, `width_source` "mapped banks", and a
  meta note; `CENSUS_PINNED["rivers"] = 1`. No version bump — an array grew.
- `scripts/ames_baker.gd`: a river takes the lake path with its own stack —
  `RIVER_Y` 0.065 for the surface (the lakes' water triangles are 0.02,
  UNDER the lawn; the reach runs through park polygons, so the river rides
  over it and no `holes` are cut), `RIVER_BANK_Y` 0.045 for the band,
  `RIVER_BANK_WIDTH` 6 m, `COLOR_RIVER_BANK` #6F6954. Both ride the
  existing families: `water_tris` (on the T-235 water material — the
  family blue, the sun highlight) and `shore_quads` (per-entry `c`).
  `_cap_edge()` recognises the two clip caps so no band extrudes past the
  box.
- `scripts/ames_world.gd`: no renderer change (the `Water` MultiMesh takes
  the river's triangles as they are); the crumb-ring law above.
- New Gate 1b row `skunk_river_present` (VERIFICATION.md).

**Caught in my own first shots, fixed before sign-off.** (1) The band's
per-edge quads left a lawn wedge on the outside of every bend — invisible
on a lake's 3–11 m ring edges, a sawtooth on the river's ~18 m ones. The
river's band quads now run up to 3 m past both ends (never past a cap).
(2) The first band colour (#857E68, 8 m wide) rendered near-white at bird
height; now #6F6954 at 6 m (still a pale sand under this scene's light).

**One gate fix beyond re-pins.** `ames_placeholder_dims` found Lake
LaVerne's water by latitude ("z north of −3000 is Ada Hayden"); the river
straddles that line on the east side and the lake read 3,510 × 3,076 m.
It now names LaVerne by its own pack ring.

**Re-bake** (`total_sha256` `3a27c012…` →
`e69e9d969527bdb2c265f17400bdd1f27918acf829741195c0c9d1af3abe37a2`, two
tool runs and the in-scenario re-bake agreeing): 553 → **555** tiles (two
east-side tiles that carried nothing before), `water_tris` 375 → 913,
`shore_quads` 381 → 919, every other count unchanged; 14.03 MB. Audit
re-pin: 2,037 → **2,067** MultiMeshes, 62,080 → **63,156** instances,
10,424,688 → **10,493,552** B; cruise 838 / hover 80 unchanged (the reach
sits east of both pose probes). 36 `Water` nodes (16 + 20).

**Evidence** (hidden, muted pilot sessions on the landed change):
`skunk-river-before-after.jpg`, `skunk-river-from-the-air.jpg`,
`skunk-river-ada-hayden.jpg`, `skunk-river-caps.jpg`,
`skunk-river-bird-height.jpg`.

**Not in this ticket:** T-234 (water contact — the river is walk-through
like the lakes until it lands); Worrell + Clear Creeks (above); the river
corridor is bare lawn in-game (only mapped `natural=tree` nodes get
trees); road crossings ride over as causeways, with no bridge structure.

**Pending human pass:** Gate 3 — the flight above.

## Related

T-234, T-235 (water contact and colour — land together if convenient),
T-205 (the north strip), T-220 (the chunk-bounds invariant for flat families).
