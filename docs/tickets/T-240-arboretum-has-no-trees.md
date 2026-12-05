# T-240 — The ISU Arboretum has no trees: OSM maps none, so the bake plants none

- **Status:** proposed · **Category:** worldbuilding · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 3 · **Risk (1-5):** 2
- **Depends on:** T-207 (the canopy), T-217 (tree collision)
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`arboretum-from-air.jpg`](../references/qa-2026-12-04/arboretum-from-air.jpg),
  [`arboretum-low.jpg`](../references/qa-2026-12-04/arboretum-low.jpg)

## What the player sees

The ISU Arboretum — a tree collection in real life — is an empty mown lawn
with paths across it. The most wooded place in real Ames is the barest in the
game.

Reproduce: `{"dev":"teleport","x":-540,"y":150,"z":280,"yaw_deg":180}` and
`{"dev":"teleport","x":-540,"y":9,"z":330,"yaw_deg":180}`.

## Why it happens (verified)

- **T-207 plants only mapped trees.** The pack's `trees` list is the 6,753
  `natural=tree` nodes of the OSM extract (`build_trees()`,
  `tools/ames_distill.py:883`; `CENSUS_PINNED["trees"] = 6753`, `:1341`), and
  the bake writes one instance per point (`scripts/ames_baker.gd:892-934`).
  Nothing synthesises a tree.
- **OSM has no tree nodes in the Arboretum.** The pack park `ISU Arboretum`
  covers 116,194 m² (28.7 acres), centre (−539.98, 405.25), bbox x −738…−342,
  z 210…600. Measured against the pack: 0 tree points inside it, 0 within
  200 m of its centre; the nearest mapped tree is 318.8 m away.
- **Everything downstream reads the same list.** The archetype rule
  (`TREE_ARCHETYPES`, `scripts/ames_baker.gd:388-404`; shore within
  `TREE_SHORE_DIST` of Lake LaVerne → oak inside any park polygon → oak on
  campus → boulevard) and the T-217 colliders
  (`_build_tree_colliders()`, `scripts/ames_world.gd:2103-2133`: trunk + crown
  cylinders on layer 7 `flora`) both work off the chunk `trees` list, so
  trees added to the data get archetypes and collision for free.

## Fix (proposed — defaults in brackets)

**Add a provenance-tagged overlay of planted trees to the pack.** A new
distiller table, e.g. `TREES_PLANTED`, holding hand-placed groves — discs of
`[x, z, radius, count, archetype]` — expanded deterministically (a fixed
hash-jitter inside the disc, no RNG) into points that are appended to the
pack's `trees` with `"planted": true` and a source note. The Arboretum's
groves are laid out from ISU's own arboretum map (the collection's named
beds — source it in the ticket before placing). Default: `[400–600 oaks in
6–10 groves, leaving the paths, the "Seating Area" and the "Paintball Court"
clear]`.

Why an overlay rather than a baker rule keyed on the park's name: the ring's
law is that the mapped data decides where things stand; a name-keyed rule
hides data in code and would not travel with the pack.

Keep the census pin honest: `CENSUS_PINNED["trees"] = 6753` is the claim
"every mapped node, 1:1". The overlay gets its own pinned count beside it
(`trees_mapped` / `trees_planted`), not a bigger census number.

## Blast radius — what a fix re-pins

- `ames_data_integrity` (trees 6753, `tests/sim_test.gd:476-477`) and
  `CENSUS_PINNED` (`tools/ames_distill.py:1341`).
- `ames_tree_canopy`: `PACK_TREES := 6753` and
  `ARCHETYPE_TOTALS := {"oak": 4587, "boulevard": 2050, "shore": 116}`
  (`tests/sim_test.gd:1342-1344`); the tile counts
  (`TREE_MM_NODES 172`, around `:16051-16053`).
- `ames_tree_collision` (`tests/sim_test.gd:1690`): 6,753 trees / 13,506
  shapes — two shapes per tree, so the overlay adds twice its count.
- The r5 audit: `AUDIT_MM_NODES 2001` / `AUDIT_INSTANCES 60186` / buffer bytes
  (`tests/sim_test.gd:16058-16060`), `DRAW_BUDGET 2100` (`:2754`),
  `r5_cutover_ledger`; re-measure on the default boot (T-209's method).
- Bake identity (the trees live in the chunks): `BAKE_SHA256` +
  `MANIFEST_TOTALS`, `ames_bake_determinism`.
- VERIFICATION.md rows for each; the T-207 / T-210 ticket tables; the AGENTS.md
  R5 paragraph that quotes "all 6,753 mapped natural=tree nodes".

## Acceptance criteria (proposed)

- [ ] The pack carries a planted-tree overlay with a provenance field and its
      own pinned count; the mapped count stays 6,753 and its 1:1 claim is
      untouched
- [ ] Inside the ISU Arboretum polygon the bake holds at least the pinned
      number of trees, none on a path ribbon or inside the two named
      non-arboretum features in the park
- [ ] Every planted tree has an archetype and a T-217 collider exactly as a
      mapped tree does (one list, one law)
- [ ] The distill and bake stay deterministic (two runs, identical bytes)
- [ ] All count/ledger rows above re-pinned; the entry-hardware 30 fps floor
      (T-215, `tools/gate-box.sh`) still passes
- [ ] Full Gate 1b green
- [ ] Gate 3 (owner): the two teleports above — a wooded arboretum with its
      paths readable

## Verification (proposed)

Gate 1b — the rows above. Gate 3 — the line above.

## Related

T-243 (props and collision), T-205/T-220 (the north parks' trails and the
chunk-bounds invariant: new trees must sit inside their chunks' recorded
bounds).
