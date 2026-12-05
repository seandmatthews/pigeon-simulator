# T-242 — The south spine's corners are undressed: no crosswalks, signals or street blades

- **Status:** proposed · **Category:** worldbuilding · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 3 · **Risk (1-5):** 2
- **Depends on:** T-180 (corner paint and signals), T-200 / T-204 (street
  blades), T-204 (the south extension)
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`south-spine-s16-street.jpg`](../references/qa-2026-12-04/south-spine-s16-street.jpg),
  [`south-spine-blades-sheet.jpg`](../references/qa-2026-12-04/south-spine-blades-sheet.jpg)
  · survey: `docs/references/ames-survey/census/BUILD-CENSUS.md` §4
- **Decisions (owner, 2026-12-04):** McCarthy Road × Beach Avenue **stays
  undressed** ("for now") — it does not join the pin list.

## What the player sees

South of campus, on the streets that carry real traffic — University
Boulevard, Mortensen Parkway — the intersections are bare asphalt and grass:
no zebra bands, no stop bars, no signal heads, no green street-name blades.
Every Lincoln Way and Main Street corner is fully painted, so the contrast
reads as "the town stops being dressed here".

Reproduce: `{"dev":"teleport","x":1340,"y":10,"z":1215,"yaw_deg":180}` (the
South 16th corner), `{"dev":"teleport","x":890,"y":12,"z":1560,"yaw_deg":180}`
(Mortensen).

## Why it happens (verified)

**All corner furniture is pin-gated, and no south-spine street is on a pin
list.**

- `_pin_anchor()` (`scripts/ames_traffic_graph.gd:587-623`) pins an
  intersection only inside the downtown / Campustown windows, or when one of
  its streets contains a key of `ART_NAME_KEYS := ["Lincoln Way", "Duff",
  "Grand"]` (`:161`; the substring test is `_name_hits()`, `:577-581`).
- `_signal_anchor()` (`:625-641`) returns at once on `PIN_NONE`: "Furniture
  (and its control) lives only at pinned corners."
- The world's paint, stop assemblies and signals are built only for pinned
  anchors (`scripts/ames_world.gd:649`, `:664-670`, `:870`), and the blades
  skip unpinned ones outright: `AmesStreetBlades.build()`
  (`scripts/ames_street_blades.gd:130`): `if graph.intersection_pin(a) ==
  AmesTrafficGraph.PIN_NONE: continue` (`:133`).
- The baker's centre-dash rule uses its own four-name list,
  `ARTERIAL_NAME_KEYS := ["Lincoln Way", "Main Street", "Duff", "Grand"]`
  (`scripts/ames_baker.gd:185`), so these streets have no painted centre line
  either.

**The three corners the QA pass checked** (classes from the pack):

| Corner | Position (x, z) | Classes | Pin today |
| ------ | --------------- | ------- | --------- |
| University Blvd × South 16th Street | (1352, 1252) | secondary × secondary | none |
| University Blvd × Mortensen Parkway | (890, 1600) | secondary × tertiary | none |
| McCarthy Road × Beach Avenue | (889, 1012) | residential × residential | none |

The first two already satisfy the signal rule (arterial-grade × collector, or
two arterials, `scripts/ames_traffic_graph.gd:625-641`) — the only missing bit
is the pin.

**A documentation error rides along.** The T-204 paragraph in `AGENTS.md` and
the T-204 ticket text credit T-204 with pinning "University Boulevard ×
Mortensen Parkway / South 16th Street / McCarthy Road / Beach Avenue". Those
names belong to the corners that *were* pinned: the South Duff / South Grand
crossings of 16th — South Duff × South 16th (3305, 1600), South Duff ×
Southeast 16th (3320, 1600), South Grand × South 16th (2490, 1598) — and
Lincoln Way × University Boulevard (1384, 1). South Duff never meets
University / Mortensen / McCarthy / Beach inside the box.

**A data quirk:** both spellings exist in the pack — "Mortensen Road" (10 runs,
2.21 km, x −735…227 along z ≈ 1207–1238) and "Mortensen Parkway" (4 runs). The
r4 ledger's reason for leaving Mortensen blade-less ("the data spells it
'Mortensen Parkway'", `tests/sim_test.gd:15722-15729`) is stale for the v4
pack: Mortensen Road is blade-less because it touches no pinned street inside
the box.

**What real Ames has:** the survey's census §4
(`docs/references/ames-survey/census/BUILD-CENSUS.md:359-362`) records 78
signalized crossings in core — "only 6 in the downtown window and 8 in the
Campustown window … the rest are campus / Duff / Grand corridors" — and no
signal or all-way stop at any of the three corners above. So *signals* are not
owed here; the paint and the name blades are what make the streets read as
streets.

## Fix (proposed — defaults in brackets)

1. **Add the south spine to the pin law.** Either extend `ART_NAME_KEYS`
   (`scripts/ames_traffic_graph.gd:161`) with a south-spine key set —
   `"University Boulevard"`, `"South 16th Street"`, `"Southeast 16th Street"`,
   `"Mortensen Parkway"` **and** `"Mortensen Road"` — or give `_pin_anchor()`
   a third window keyed on the south strip. Default: the key list (one law, no
   new pin kind). Paint, stop bars and blades then follow automatically;
   signals arrive only where the class rule already says so (the two
   University Boulevard corners).
2. **McCarthy × Beach stays undressed** (owner, 2026-12-04 — "for now"):
   residential × residential and no control in the survey. Do not add either
   name to the key list. If it is ever dressed later, a zebra pair alone is
   the smallest step.
3. **Centre dashes:** add `"University Boulevard"` to the baker's
   `ARTERIAL_NAME_KEYS` (`scripts/ames_baker.gd:185`) if the real road's
   centre line is wanted — a re-bake.
4. **Correct the record:** fix the T-204 sentence in `AGENTS.md` and the
   stale Mortensen reason at `tests/sim_test.gd:15722-15729` in the same
   change.

## Blast radius — what a fix re-pins

Every count is corner-driven, so all of these move:

- `ames_intersections_present`: `counts_ok` = downtown 20 / campustown 11 /
  arterial 83 / signals 34 / all-way 80 (`tests/sim_test.gd:5885-5886`) and
  the derived paint/stop counts; the new-family sync loop (`:5953-5963`).
- The traffic graph's stop set: `stops == 1003` (`tests/sim_test.gd:4584`).
- `street_blades_pins`: the corner table (`tests/sim_test.gd:14952` onward).
- `r4_cutover_text_ledger` (`tests/sim_test.gd:15688`):
  `TOTAL_PLACED := 194` (`:15695`), blades `placed: 130` (`:15710`),
  `UNREACHED_SPINE` (`:15730` — Mortensen Road leaves the ledger; Stange Road
  stays).
- `r5_cutover_ledger` (`tests/sim_test.gd:15967`): corners 114 / signals 34
  and the names ring.
- `traffic_placement_budget` (T-215) if more signalised corners change the
  placement queries.
- Docs: the T-180 / T-200 / T-204 / T-205 ring tables, the AGENTS.md R4 and R5
  paragraphs, the VERIFICATION.md rows for the scenarios above.

## Acceptance criteria (proposed)

- [ ] University Blvd × South 16th and University Blvd × Mortensen carry the
      full pinned-corner furniture: zebra bands, stop bars, signal heads (by
      the class rule) and green street-name blades on all approaches
- [ ] Mortensen Road reads as a named street inside the box (its corners with
      a pinned street carry blades), or its ledger reason is corrected to the
      true one
- [ ] McCarthy × Beach stays bare — neither name is on the pin list (owner,
      2026-12-04: "for now")
- [ ] AGENTS.md's T-204 sentence names the right corners
- [ ] All the count rows above re-pinned to the measured values; full Gate 1b
      green; the T-215 entry-hardware floor still passes
- [ ] Gate 3 (owner): fly University Boulevard from Lincoln Way to Mortensen
      and back on South 16th — the streets read as the town, not as the edge

## Verification (proposed)

Gate 1b — the rows above. Gate 3 — the line above.

## Related

T-244 (the world edge — the same "the town stops" feel, one step further
south), T-245 (the stop signs those corners will carry), T-249 (lot asphalt in
the same district).
