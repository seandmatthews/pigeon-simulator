# T-236 — The South Skunk River is missing: Sleepy Hollow's canoe access has no river

- **Status:** proposed · **Category:** worldbuilding · **Ring:** QA pass 2026-12-04 ·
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

Reproduce: `{"dev":"teleport","x":2376,"y":40,"z":-4880,"yaw_deg":180}`.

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

- [ ] The pack carries a `kind: "river"` entry for the South Skunk River with
      ≥ 4.5 in-core km and a recorded width + provenance
- [ ] After the re-bake, a continuous water ribbon (plus bank band) runs the
      river's in-core course; it passes within 100 m of (2376, −4940)
- [ ] The ribbon is walk-through/water-contact consistent with whatever T-234
      lands (same water area treatment)
- [ ] `water()[0]` is still Lake LaVerne; the river's index is pinned
- [ ] New Gate 1b scenario `skunk_river_present` (pack entry + baked ribbon
      read off the committed chunks + the Sleepy Hollow proximity)
- [ ] Full Gate 1b green after the identity re-pins
- [ ] Gate 3 (owner): fly the river from the north box edge to where it leaves
      the box; the canoe access sits on a bank

## Verification (proposed)

Gate 1b — the new scenario plus the re-pins. Gate 3 — the flight above.
Pilot repro: the teleport at the top (never pass `--sound`).

## Related

T-234, T-235 (water contact and colour — land together if convenient),
T-205 (the north strip), T-220 (the chunk-bounds invariant for flat families).
