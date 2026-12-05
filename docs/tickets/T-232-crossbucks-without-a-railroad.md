# T-232 — Crossbucks without a railroad: the Jewell Subdivision has crossings but no rails

- **Status:** done · **Category:** worldbuilding · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-174 (the track bake), T-194 (the rail corridor dressing),
  T-205 (the north strip's crossings)
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`crossbuck-24th-st-no-rails.jpg`](../references/qa-2026-12-04/crossbuck-24th-st-no-rails.jpg),
  [`north-no-rail-corridor.jpg`](../references/qa-2026-12-04/north-no-rail-corridor.jpg)

## What the player sees

White X crossbucks stand on seven ordinary residential streets in north Ames with
no track, ballast or corridor anywhere near them. From the air there is no rail
line through the north half of town at all.

| Crossing | Position (x, z) | Road class |
| -------- | --------------- | ---------- |
| West 190th Street | (47, −6130) | residential |
| Bloomington Road | (644, −3721) | tertiary |
| 24th Street | (1277, −2527) | secondary |
| 20th Street | (1490, −2125) | tertiary |
| 16th Street | (1706, −1719) | residential |
| 13th Street | (1908, −1308) | secondary |
| 9th Street | (2091, −822) | residential |

All seven sit 446–4,774 m from the nearest drawn track (measured against the
pack's centerlines).

## Why it happens (verified)

Two deliberate rules collide:

- **The distiller keeps crossings from every rail way but centerlines from the
  main line only.** `build_rail()` (`tools/ames_distill.py:595-666`) collects
  road crossings over every `railway` in
  `rail / light_rail / tram / abandoned / disused` (`:604-614`), tagging each
  with the rail way's name (`:646`, `"rail": rt2.get("name") …`). Centerlines
  are kept only for `is_main` (`:607-610`): `railway == "rail"`,
  `usage == "main"`, no `service`, and "clinton" in the name. The Jewell
  Subdivision is `usage=branch`, so its crossings survive and its track does not.
  The returned dict hardcodes `"name": "UP Clinton Subdivision"`
  (`:665-667`).
- **The bake draws track only from `rail.centerlines`**
  (`scripts/ames_baker.gd:970-995`: `ballast_quads` + `tie_quads` per step).
- **The world stands crossbucks at every at-grade crossing** regardless of the
  `rail` field: `_build_crossbucks()` (`scripts/ames_world.gd:7416-7453`)
  iterates `AmesDataPack.rail()["crossings"]`, takes `grade == "at_grade"`, and
  builds two assemblies each. `crossbuck_pins` records `"rail": …` but nothing
  branches on it.

The pack today: 26 centerlines (all Clinton), 14 at-grade crossings — 5 on the
Clinton main, 7 on the Jewell branch, 2 on unnamed spurs (Grand Avenue, 6.6 m
off the drawn track; an unnamed service road, 29.2 m off — both read fine).

In the OSM extract (`docs/references/ames-survey/osm/ames_merged.json`) the
branch is there: one way tagged `railway=rail`, `name="Jewell Subdivision"`,
`usage=branch`, `gauge=1435`, fully inside the game box, plus 5 unnamed spur
ways and 2 abandoned ways. The survey knew too:
"Jewell Subdivision 1.25 km (the NW branch, leaves at 13th St)"
(`docs/references/ames-survey/census/BUILD-CENSUS.md:431`).

## Real Ames: the line is active, so the fix is to draw the rails, not remove the signs

The Jewell Subdivision is Union Pacific's 97-mile branch that leaves the
Clinton main at Ames and runs north-west toward Jewell. Freight is filmed
entering the main at Ames' 9th Street grade crossing. Sources:
[Jewell Junction History](http://jewelljunctionhistory.org/RailroadNews.htm),
[TrainOrders discussion](https://www.trainorders.com/discussion/read.php?1,3058483),
[Jewell Sub train at 9th St, Ames](https://www.youtube.com/watch?v=IqzpuSt9Kwk).

## Fix (proposed)

**B — a second pack key for branch track (recommended).** Distil the branch's
centerlines into `rail.branch_centerlines` (same run format as `centerlines`,
one run per continuous way chain, `segs_in_bbox` + `runs_from_segments` as the
main line does). The baker loops both lists for ballast and ties. The train
route and the fences keep reading `centerlines`, so the coal drag stays on the
Clinton main as T-194 pinned. The crossbuck set needs no change (14 is right
once the rails exist).

**A — add the branch to `centerlines`.** Smaller diff, but `_rail_chain_route()`
(`scripts/ames_world.gd:7311`) greedily chains every centerline at a 2.0 m
endpoint tolerance. The branch junctions with the main near 13th Street / west
of Grand Avenue, so the drag's route and the fence line could wander up the
branch and break the `rail_dressing_pins` route pins. Only take A together with
a per-run `main` flag that `_rail_chain_route()` filters on.

Either way: `python -I tools/ames_distill.py` (run twice, byte-identical), then
`tools/bake_ames_chunks.gd` headless (twice) → new `total_sha256`. Decide whether
the two unnamed spurs and the abandoned ways join `branch_centerlines` (default:
spurs yes, abandoned no).

**Crossbuck truth-telling while the ticket is open:** if B/A slips, a one-line
guard in `_build_crossbucks()` skips crossings whose `rail` name is not the
pack's main-line name — honest, but it deletes seven real signs; not
recommended beyond a stopgap.

## Blast radius — what a fix re-pins

- `rail_dressing_pins` (`tests/sim_test.gd:11829`): route length 4,272.6 m ±5,
  "route passes 6 at-grade crossings != the main line's 6 (the Jewell branch
  stays off)" (`:11935`), fence post count (~458), wigwag legs. With B these
  should not move; with A they will.
- By-name crossing list (`tests/sim_test.gd:488-502`) and `at_grade != 14`
  (`:2363`); r5 ring `"crossbuck_crossings": 14` (`:15988`).
- Bake identity: `BAKE_SHA256` + `MANIFEST_TOTALS` (`tests/sim_test.gd:16037-16042`),
  `ames_bake_determinism`, `r5_cutover_ledger` bake identity, ballast/tie quad
  counts, `ames_world_render_budget` (new flat instances in the water/skeleton
  families — inside the 2,100 ceiling, re-measure).
- `in_core_km 8.93` is distill stdout only (not pinned) — update it in the
  ticket record; the branch's own in-core km is recorded nowhere (roughly 5.5 km
  inside the v4 box by its crossing positions — pin it from the distill output).
- VERIFICATION.md doc drift to fix in the same change: the `rail_dressing_pins`
  row (`VERIFICATION.md:218`) and the `r3_cutover_swap_set` row (`:220`) still
  say 9 / 18 / 36 and "9 crossbuck pins" while the code pins 14 / 28 / 56;
  `VERIFICATION.md:179` calls the north strip's five new crossings "the UP line
  exits town at grade" — they are Jewell-branch crossings.

## Acceptance criteria (proposed)

- [x] The pack carries the Jewell Subdivision's centerlines (as
      `branch_centerlines` or flagged runs) covering all seven crossings above
      — `rail.branch_centerlines`, all seven crossings 0.0 m from it
- [x] After the re-bake, ballast and tie quads run through each of the seven
      crossing positions (within the ballast width), with the same road gaps the
      main line keeps at its own crossings — `ames_bake_census` leg 3b + its
      road-gap arm (zero ballast over crossing asphalt at all 14)
- [x] The crossbuck count stays 14 at-grade crossings / 28 assemblies; no
      crossbuck stands farther than one ballast width from drawn track (the two
      spur crossings included or their spurs drawn) — **13 of 14 sit on their
      drawn run; the fourteenth is a recorded remainder** (the unnamed service
      road lies on an ABANDONED way, 6.96 m from the end of its spur — see
      Record). Both spurs are drawn.
- [x] The coal drag's route, length and fence pins are unchanged
      (`rail_dressing_pins` green) unless the owner picks A and re-pins them
      on purpose — option B; the SIM DATA line is identical before and after
      (crossings=14 route=4502.7 m parts=28 posts=484 wires=944)
- [x] New Gate 1b leg in `rail_dressing_pins` (or a sibling
      `rail_branch_drawn`): every at-grade crossing lies on drawn track, read
      off the committed chunks' `ballast_quads` — leg 3b of `ames_bake_census`
      (the ticket's "or a sibling"): pack distance AND baked ballast both read
- [x] Bake identity rows re-pinned; full Gate 1b green — 172/172 on the landed
      tree (`ae7e69af…`)
- [ ] Gate 3 (owner): fly 9th → 13th → 20th → 24th → Bloomington Road → West
      190th; each crossbuck stands beside a track

## Record (landed 2026-12-04)

**Option B landed — a second pack key, and a crossing-gap rule the gate
caught being wrong.**

**The distiller** (`tools/ames_distill.py`, `build_rail()`): every way that is
still `railway=rail` but not the Clinton main (`is_main` false) distils into
`rail.branch_centerlines`, in `centerlines`' run format — the Jewell
Subdivision and the unnamed yard spurs. Abandoned and disused ways and trams
stay out. Each crossing now carries `rail_kind` (its own rail way's
`railway` tag), so the gate can tell a crossing on live track from one on a
lifted line. Only the pack's `rail` section changed.

| `branch_centerlines` run | points | length | from → to |
| ------------------------ | ------ | ------ | --------- |
| 0 — the Jewell Subdivision | 62 | 6,441 m | (47, −6130) → (2288, −250) |
| 1–6 — yard spurs | 41 | 1,003 m | around (2030–2691, −356…−142) |

7 runs / 103 points / 7.44 km inside the box (the main line's
`in_core_km` stays 8.93). Re-distilled twice, byte-identical.

**The baker** (`scripts/ames_baker.gd`) draws ballast and ties over BOTH
lists. The train route (`_rail_chain_route()`) and the fences keep reading
`centerlines` alone, so the coal drag stays on the Clinton main — the reason
B was recommended over A.

**The gate caught a real defect on the first bake.** `ames_bake_census`'s
road-gap arm failed: `ballast quads over crossing-road asphalt=3` at 24th
Street. The baker's gap rule only treated a street segment as "the crossing's
road" when its **midpoint** sat within 30 m of the crossing pos, and 24th
Street's two ~80 m segments through the crossing have their midpoints 36–40 m
out — so the new ballast painted straight over the road. The rule is now the
segment's **closest approach** (a strict superset of the old one). The same
weakness was latent on the main line — Bloomington Road and 9th Street carry
the same long segments — but no main-line quad had happened to land on the
asphalt. After the fix: 4 quads per family fewer, all on the branch/spurs;
the main line's per-crossing gap quads are identical before and after
(24 / 24 / 28 / 28 / 28 / 26 / 28).

**Re-bake** (`total_sha256` `83fc561e…` → `ae7e69afd9cbfe3e78c95bb143bffc08ffb5688f01ab9c661c1f500d420d823d`,
two consecutive tool runs + the in-scenario re-bake agreeing; 553 tiles, v6):

| | before | after |
| - | ------ | ----- |
| ballast quads / tie quads | 1,115 / 1,115 | 2,062 / 2,062 (the branch + spurs add 947 each) |
| tiles carrying ballast | 23 | 53 |
| chunk payload | 13,461,543 B | 13,788,368 B |
| audit mm_nodes / instances / buffer bytes | 2,018 / 60,186 / 10,303,472 | 2,023 / 62,080 / 10,424,688 |
| pose draws (cruise / hover) | 837 / 80 | 837 / 80 (the poses sit outside the north strip) |

**New Gate 1b leg** — `ames_bake_census` 3b: every at-grade crossing on a
live rail way (13) sits within one ballast width (5 m) of a drawn run in the
pack AND has baked ballast within 40 m in the chunks; a crossing on a lifted
way is counted and reported (`crossings on drawn track 13, on lifted lines 1`).
Re-pinned rows: `ames_bake_census`, `ames_bake_determinism`,
`ames_skeleton_palette` (doc only), `ames_world_render_budget` (doc only),
`r5_cutover_ledger`. `rail_dressing_pins` and `r3_cutover_swap_set` did not
move; their VERIFICATION.md rows still described the pre-T-205 world (9
crossings, route 4,272.6 m, posts 458) and were corrected to what the code
pins (14 / 4,502.7 m / 484), as was `ames_data_integrity`'s line calling the
north strip's five crossings "the UP line exits town at grade".

**Recorded remainder — the service-road crossbuck.** The unnamed service-road
crossing at (2053, −314) sits on an **abandoned** way (`989202687`), not on
its neighbouring spur: the nearest drawn track is the end of spur
`1337603989`, 6.96 m away — just past the one-ballast-width criterion. Its
crossbuck stays (the census pins the 14 by name) and now stands beside a
stub track that stops short of the road, which reads as a spur ending at a
crossing. If the owner would rather have rails under it, the abandoned lead
can join `branch_centerlines` as a rail-to-nowhere stub (one condition in the
distiller); if not, dropping that crossbuck is a one-line guard in
`_build_crossbucks()` plus a census re-pin 14 → 13.

**Evidence** (hidden, muted pilot session on the landed change):
`crossbuck-24th-st-with-rails.jpg` (the QA vantage, now with track),
`north-rail-corridor.jpg`, `jewell-branch-from-the-air.jpg`,
`jewell-crossings-near.jpg`, `jewell-crossings-far.jpg`.

**Pending human pass:** Gate 3 — the flight above.

**Gate 2 on this tree — the T-251 script error, not a T-232 defect.** Two
runs, both `exit 0` + `AUTOPLAY DONE ok=true … restart=true`, and both print
the known `CarSpawner._swap_fell_out` error at the restart instant. An A/B
the same hour (T-232 stashed by path, the committed T-231 tree): 0 errors in
2 runs. T-232 changes nothing the fleet reads — `ames_parking.gd` and
`_rail_chain_route()` read `centerlines` only, the traffic graph takes just
`grade` + `pos` from each crossing, the spawner's seed is the constant
`city.seed_value` — so the bake moves only the boot's cost and with it the
autoplay restart's timing against the fleet's fell-out cascade (T-252).
T-251's two-line fix clears the gate on every tree; until it lands, Gate 2's
"no SCRIPT ERROR" clause fails on this one. *(T-251 landed 2026-12-05: Gate 2
clean 3/3 on the tree with it.)*

## Verification (proposed)

Gate 1b — the rows above. Gate 3 — the flight above. Pilot repro: boot a
muted session, `{"dev":"teleport","x":1277,"y":6,"z":-2545,"yaw_deg":180}`
(24th Street; never pass `--sound`).

## Related, not defects

- **The lone red disc is the Duff Avenue wigwag, by design.** A reviewer
  reported "crossing flashers are a single red disc on a pole". There are no
  flasher props: the only disc is the museum wigwag `_build_wigwag()`
  (`scripts/ames_world.gd:7460-7514`, `WIGWAG_ROAD` `:7260`), one instance at
  Duff Avenue, a static 0.55 m disc at y 3.55 (`:7503`) — "the swing is a
  museum piece, not live hardware" (`:7458-7459`; T-194). Animating its swing
  is optional polish, not part of this ticket.
- Plain crossbuck crossings carry no lamps or gates today (crossbucks only).
