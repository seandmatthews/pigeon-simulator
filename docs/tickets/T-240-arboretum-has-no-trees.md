# T-240 — The ISU Arboretum has no trees: OSM maps none, so the bake plants none

- **Status:** done · **Category:** worldbuilding · **Ring:** QA pass 2026-12-04 ·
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

## Record (landed 2026-12-06)

**Two parts landed together, because the groves needed the paths.** Recon
against the pack found the Arboretum carried no mapped trees — and no paths
either. OSM maps 17 footway ways / 1.88 km through the park (14 stitched runs
incl. two College Creek bridges), but the `trails` layer only took runs whose
park sat on T-205's three-park list. The "What the player sees" line ("an
empty mown lawn with paths across it") was wrong on the second half: the
before frames show lawn, the creek and one shed — nothing else.

| Change | Where | Result |
| -- | -- | -- |
| The ISU Arboretum joins `TRAIL_PARKS` | `tools/ames_distill.py` | trails 69 → **83 runs** / 9.36 → **11.24 km** (the Arboretum 14 runs / 1.881 km); +136 `trail_quads` over five west tiles; Ada Hayden's 5.31 km and the 7-of-8 ring crossings untouched |
| `TREES_GROVES` + `build_planted_trees()` — nine hand-placed discs `[x, z, radius, count]`, expanded by a fixed blake2b jitter (`"T-240:<grove>:<attempt>"`) under the keep-outs below | `tools/ames_distill.py` → the pack's `trees_planted {source, points}` | **436 points**, `CENSUS_PINNED["trees_planted"] = 436`; the pack's counts gain `trees_mapped` 6,753 / `trees_planted` 436 — `trees` 6,753 stays the mapped census claim |
| `AmesDataPack.trees_planted()`; the bake walks `trees() + trees_planted()` | `scripts/ames_data_pack.gd`, `scripts/ames_baker.gd` | the mapped keep their indices and hash rolls (the 5 mapped trees in the touched tiles are byte-identical); the planted take the next indices under the same law — the park-polygon rule hands them the oak archetype and the grove tint; the T-217 colliders ride the same chunk list |
| Re-bake | `data/ames/chunks/` | `e8e1ecf4…` — five tiles changed ((−2,0) (−2,1) (−3,0) (−3,1) (−3,2)); trees 6,753 → **7,189**, trail_quads 788 → **924**; 126 → 130 tree-bearing tiles, 172 → **176** tree MultiMeshes; the T-209 audit 2,067 → **2,072** MultiMeshes / 63,156 → **63,728** instances / 10,493,552 → **10,530,160** B, both poses unmoved at 838 / 80 |

**Keep-outs (metres):** 5.5 trunk-to-trunk across every grove; 2.0 past a
trail stripe's edge (the stripe half-widths are the bake's own
`TRAIL_WIDTH_BY_KIND` — 2 m footways, 3 m cycleways); 2.5 past College
Creek's 6 m ribbon; 4.0 outside the "Seating Area" (129 m²) and the
"Paintball Court" (1,854 m²); 4.0 around every building box near the park
(40 of them); 4.0 inside the park's own ring. The first pass asked for more
trees per grove than the spacing allows and never converged; the counts came
down to ≈55 m² of grove per tree and every grove now lands inside its budget
of 400 × count attempts.

**Deviations from the proposal (recorded):**

- **The layout is geometric, not ISU's own.** No map of the collection's named
  beds is published — looked (ISU's "The Campus and Its Buildings — Land"
  PDF, the City of Ames 1992 arboretum survey, the FPM tree-inventory
  archive). Nine groves stand on the lawns between the mapped paths; a
  real-bed layout is the owner's call if a source ever turns up.
- **The overlay is its own list** (`trees_planted {source, points}`), not
  `trees` entries flagged `"planted": true`: the mapped list keeps its 1:1
  census shape and its accessor; the baker concatenates, so it is one list
  at bake time with the provenance in the data.
- **No `archetype` field on a grove** (the proposal's
  `[x, z, radius, count, archetype]`): the bake's existing rule decides it,
  so a planted tree cannot drift from the mapped law.

**The trap this ticket paid for — Godot passes packed arrays BY REFERENCE.**
The first bake line was
`tree_points := AmesDataPack.trees(); tree_points.append_array(trees_planted())`.
That appends onto the pack's own cached array, and the harness's re-bake legs
run the baker twice in one process: the second bake planted every tree twice
(`ames_filler_variants`: re-bake `78a79fbd…` ≠ committed), and the canopy
recompute read the overlay three times (oak 5,895; 8,061 buckets). The bake's
list is built with `+` (a new array) now and `trees()`'s docstring says why.
The standalone bake tool never showed it — one bake per process.

**Gate leg:** `arboretum_planted` — the provenance note and the pinned count;
the mapped list still 6,753; every keep-out re-derived from the pack's own
geometry with the harness's own ring math; the spacing law; every planted
point followed into the committed bake at its xz with an archetype in
`TREE_ARCHETYPES` (`{oak: 436}`). Proven red first at the pre-T-240 pack
(`the pack carries no trees_planted overlay`); the mapped-count check went
red again on the by-reference state (`the MAPPED tree count moved: 8061 want
6753`). Re-pinned with it: `ames_tree_canopy` (7,189 / oak 5,023),
`ames_tree_collision` (14,378 shapes), `ames_extension_north` (83 runs /
11.24 km / four trail parks), the bake identity, `MANIFEST_TOTALS`,
`TREE_MM_NODES`, and the `r5_cutover_ledger` audit.

**Evidence** (hidden, muted pilot sessions, paused frame-stepping, same
poses): `arboretum-before-after.jpg` (the ticket's two teleports),
`arboretum-plan-view-before-after.jpg` (a 300 m plan view and the west edge
at 12 m), `arboretum-grove-plan.jpg` (the layout: ring, paths, creek,
keep-outs, groves).

**Entry-hardware runs (the Linux gate box, 2026-12-06, against `396db73`):**
run 1 — GATE1 PASS, GATE1B **FAIL** on `density_cpu_budget` alone (775.2
ms per 100 frames vs 750; windows 543.6 / 775.2 / 808.6), GATE2 PASS
`ok=true fps=32`; run 2, box idle — GATE1 PASS, GATE1B PASS 175/175 (windows
522.6 / 531.6 / 552.5). A baseline at the commit before this ticket
(`ff5094b`) read 543.2 ms flat, so the 872 new tree colliders cost this leg
nothing measurable. For scale: every stored box run through 2026-11-22 read
~465–475 ms with 12,940 nodes; the town has stood at 40–42k nodes since,
at 531–543 ms. Two things the owner should know: the leg is sensitive to
whatever else the box is doing (the first run's step after window 1 is a
disturbance pattern, and no gate ran on the box in the two weeks before
today), and the documented one-liner fails on the box — its main checkout
is on `main`, which predates the script; the runs read the script off the
pushed branch (the VERIFICATION.md recipe now says so).

**Pending human pass:** Gate 3 — the two teleports, and the layout question.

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

- [x] The pack carries a planted-tree overlay with a provenance field and its
      own pinned count; the mapped count stays 6,753 and its 1:1 claim is
      untouched
- [x] Inside the ISU Arboretum polygon the bake holds at least the pinned
      number of trees, none on a path ribbon or inside the two named
      non-arboretum features in the park
- [x] Every planted tree has an archetype and a T-217 collider exactly as a
      mapped tree does (one list, one law)
- [x] The distill and bake stay deterministic (two runs, identical bytes)
- [x] All count/ledger rows in Blast radius re-pinned (full Gate 1b green —
      175/175)
- [x] The entry-hardware 30 fps floor (T-215, `tools/gate-box.sh`) on the
      pushed commit — two runs on the box against `396db73` (2026-12-06):
      Gate 1 passed both times, Gate 2 passed at **32 fps** (floor 30), and
      Gate 1b passed **175/175** on the idle box (density 531.6 ms per 100
      frames against a 750 budget). The FIRST run failed that one timing
      leg at 775 ms — window 1 read the baseline's 543 ms, windows 2–3
      jumped — and the same code read flat half an hour later, so it was a
      transient on the box, not these trees (the Record has both runs)
- [ ] Gate 3 (owner): the two teleports above — a wooded arboretum with its
      paths readable; and whether a real-bed layout is wanted (pending human
      playtest; the machine arms live in the `arboretum_planted`,
      `ames_tree_canopy`, `ames_tree_collision`, `ames_extension_north` and
      `r5_cutover_ledger` Gate 1b rows; the after-shots are indexed in
      `docs/references/qa-2026-12-04/research.md`)

## Verification (proposed)

Gate 1b — the rows above. Gate 3 — the line above.

## Related

T-243 (props and collision), T-205/T-220 (the north parks' trails and the
chunk-bounds invariant: new trees must sit inside their chunks' recorded
bounds).
