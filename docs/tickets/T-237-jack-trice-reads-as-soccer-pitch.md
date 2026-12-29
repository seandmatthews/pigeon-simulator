# T-237 — Jack Trice does not read as a football stadium: soccer-pitch markings, washed-out bowl, no light towers

- **Status:** done · **Category:** visual-design · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-191 (the stadium hero), T-196 (the R3 fidelity walk)
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`jack-trice-orbit.jpg`](../references/qa-2026-12-04/jack-trice-orbit.jpg),
  [`jack-trice-field-lines.jpg`](../references/qa-2026-12-04/jack-trice-field-lines.jpg)
  · palette source: `docs/references/ames-survey/MODELING-SPECS.md` §1.3

## What the player sees

- **The field is a soccer pitch.** A white touchline rectangle and one halfway
  line — no yard lines, no end zones, no goalposts.
- **The bowl is salmon-pink and pale yellow**, far lighter than ISU's cardinal
  and gold; at a distance it reads as a generic concrete bowl.
- **No light towers.** The real stadium's four corner masts are a large part of
  its silhouette; here there is nothing above the rim.

Reproduce: `{"dev":"teleport","x":1192,"y":160,"z":1247,"yaw_deg":180}` (the
bowl), `{"dev":"teleport","x":1192,"y":22,"z":900,"yaw_deg":180}` (the field).

## Why it happens (verified)

The hero is a box schedule, `_stadium_boxes()` (`scripts/ames_world.gd:4699`),
mounted through `_mount_complex_hero_boxes()` (`:4567`).

- **Field markings are exactly five boxes** (`scripts/ames_world.gd:4758-4770`):
  two touchlines (`x ± 26.2`, size `(0.3, 0.05, 112)`), two end lines
  (`z ± 55.7`) and one halfway line (`(52.4, 0.05, 0.3)`) at y 0.63, colour
  `STADIUM_FIELD_MARK := Color(0.91, 0.91, 0.886) ## #E8E8E2` (`:4439`). The
  comment calls it "the white markings hint … the touchline rectangle + the
  mid line". T-191's landing record says the same
  (`docs/tickets/T-191-stadium-complex.md:78-80`). Nothing else exists. The
  R3 fidelity walk (`docs/tickets/T-196-ames-r3-cutover.md:172-331`) never
  covers markings: F-04 (field N–S) and F-18 (the cardinal-gold grammar) pass
  without mentioning them — neither accepted nor deferred, a gap.
- **The palette is the survey's estimate.** `STADIUM_SEAT_CARDINAL :=
  Color(0.651, 0.098, 0.18) ## #A6192E` and `STADIUM_SEAT_GOLD :=
  Color(0.788, 0.663, 0.306) ## #C9A94E` (`scripts/ames_world.gd:4433-4434`)
  are verbatim the MODELING-SPECS §1.3 table
  (`docs/references/ames-survey/MODELING-SPECS.md:178-190`) — photo estimates
  already lighter than ISU's brand `#C8102E` / `#F1BE48`. The render then lifts
  them further: hero colours are MultiMesh instance colours passed as raw sRGB
  (`scripts/ames_world.gd:4584-4588`; the calibration note at `:2487-2495`),
  under ACES tonemapping, full sky ambient and a warm 1.1-energy sun
  (`scenes/main.tscn:27-32`, `:61-64`). Which factor dominates is UNVERIFIED —
  it needs one Gate 3 fly-by with a changed constant.
- **Light towers were never in the schedule.** `_stadium_boxes()` ends at the
  statue (`scripts/ames_world.gd:4822`); nothing in §T-191 mentions a
  floodlight or mast, and the survey lists none (its dusk photo is simply
  "night-floodlit", which T-191 declined to reproduce,
  `docs/tickets/T-191-stadium-complex.md:144-146`).

**Perf is not a blocker:** the whole hero is one MultiMesh (`_new_multimesh()`,
`scripts/ames_world.gd:7724`) and hero boxes do not enter the 2,001 / 60,186
audit ledger (only `_add_chunk_mm()`, `:7736`, counts). New boxes add
instances, not draw calls.

## Fix (proposed — defaults in brackets)

1. **Football markings**, as more `field_mark` boxes in the same schedule at
   y 0.63: two cardinal end-zone bands inside each end line (`52.4 × ~9 m`,
   a new `end_zone` band), a 10-yard line every ~8.2 m between them (`0.45 ×
   52.4 m` each — wide enough not to shimmer at distance; skip hash marks),
   and two goalposts per end line (a 0.15 m post to 3 m, a crossbar, two
   uprights to ~9 m; `collide: false`). Roughly 120–160 extra instances.
2. **Palette:** move the two seat bands to `#C8102E` / `#F1BE48` and record the
   survey deviation beside the constants and in the T-191 record. Pair the
   change with one A/B at Gate 3 (drop `light_energy` 1.1 → ~0.9 or the sky
   contribution) before touching the lighting globally.
3. **Four corner light towers**: a `[1.2 × 32 × 1.2]` concrete mast and an
   `[8 × 1.5 × 3]` dark head slab at the fenced-site corners (about ±95 m /
   ±115 m from the hero centre), `collide: false` by default. No `Light3D`
   nodes — night floodlighting stays out of scope; the head rides the
   videoboard's luminance law (≤ 0.25).

## Blast radius — what a fix re-pins

- `stadium_complex_dims` (`tests/sim_test.gd:9736`): the band hex table
  (`:10001-10017`, incl. `field_mark e8e8e2`), `bands_seen` (`:10049-10053`),
  `deck_gold >= 4` striping, the dims/orientation legs (`:9853-9897`). New
  bands need hex entries and dimension legs.
- The r5 slot table: `"stadium_parts": 78` (`tests/sim_test.gd:15995`) and
  the r3 swap-set stadium row (`docs/tickets/T-196-ames-r3-cutover.md:319-321`,
  tolerance 12 m).
- The T-201 plaque mount re-derives off `stadium_hero_parts`
  (`tests/sim_test.gd:15365`).
- VERIFICATION.md rows: `stadium_complex_dims` (`:210`),
  `r3_cutover_swap_set` (`:220`), `r5_cutover_ledger` (`:229`),
  `ames_world_render_budget` (`:189`).
- Docs: the T-191 landing record; a deviation note in this ticket (the survey
  file itself is a reference — do not edit it).

## Acceptance criteria (proposed)

- [x] From the air and from the rim the field reads as American football: two
      end zones, yard lines, goalposts; no soccer halfway line without the
      yard set — the line set is pinned exactly (13 cross-field + 2
      sidelines); the 50-yard line is one of the nine
- [x] The seat bands are within the ISU brand family (cardinal `#C8102E`-ish,
      gold `#F1BE48`-ish) in a default-boot frame — measured (195, 0, 35):
      hue 349° / saturation 1.00 against the brand's 350° / 0.92; the
      before/after pair is in `docs/references/qa-2026-12-04/`
- [x] Four light towers stand at the bowl's corners and are part of the
      stadium's silhouette from 500 m — 36 m masts, 38.4 m tops, the
      complex's tallest parts
- [x] `stadium_complex_dims` re-pinned: new bands in the hex table, part count
      updated (78 → 106), the plaque mount still re-derives
- [x] Whole-world and pose draw counts unchanged in draw terms (one hero
      MultiMesh, instance count == the record) — re-measured: 2067 / 63,156 /
      10,493,552 B, poses 838 / 80
- [x] Full Gate 1b green — 173/173
- [ ] Gate 3 (owner): the orbit and field teleports above

## Verification (proposed)

Gate 1b — the rows above. Gate 3 — the line above.

## Record (landed 2026-12-05)

**Three changes, one schedule** — all in `_stadium_boxes()`, the hero's box
schedule (`scripts/ames_world.gd`); part count 78 → 106.

1. **The football grammar** replaces the touchline rectangle + halfway
   line: the NCAA layout in metres — sidelines at x ±24.384 (160 ft), end
   lines at z ±54.864, goal lines at ±45.72 (100 yd), nine yard lines on
   the 9.144 m (10 yd) pitch, two cardinal end-zone slabs, and a goalpost
   at each end line (base post to 3.55 m, crossbar at 3.65, uprights
   topping at 9.45, #E8C33C). White lines 5 → 15 boxes. Lines every 10
   yards, not 5, and no hash marks: the finer set shimmers at the orbit's
   range. All `collide: false`.
2. **The brand pair, carried LINEAR.** The diagnosis above left the
   wash-out's cause "UNVERIFIED". It resolved on reading, then measured:
   hero boxes are MultiMesh **instance** colours, which this renderer
   takes as linear — the mesh-vertex path converts (`_srgb_to_linear`),
   the instance path never has. The survey's §1.3 photo estimates
   (#A6192E / #C9A94E) fed raw ARE salmon-and-cream (≈ sRGB (211, 89,
   118) / (228, 212, 153)) before any lighting touches them. The seat
   bands now carry `srgb_to_linear(#C8102E)` / `srgb_to_linear(#F1BE48)`
   — ISU's published pair — and nothing else converts (the instance path
   at large is T-248's question). Measured on screen, the median of the
   seat pixels in the rim frame: **before (208, 76, 93) — hue 352°,
   saturation 0.63; after (195, 0, 35) — hue 349°, saturation 1.00**
   (brand 350° / 0.92); gold **(226, 182, 70) — hue 43°, saturation
   0.69** (brand 42° / 0.70). No lighting was touched, so the ticket's
   light-energy A/B is moot for this pair. Intended side effect: the
   T-208 tailgate tents and flags share these two constants and took the
   brand pair too.
3. **Four corner light towers**: masts 2 × 36 × 2 at ±95 / ±115 m from the
   bowl centre, dark lamp heads 10 × 2.4 × 4 topping at 38.4 m — the
   complex's tallest parts (the press tower and videoboard top at 29).
   The ticket's default (1.2 × 32 mast, 8 × 1.5 × 3 head) was built
   first; at 500 m a pale slender mast vanished against the pale ground,
   so the towers grew and the steel took a mid-grey (#6B6B69). No
   `Light3D`; `collide: false` as the ticket defaulted — a one-line flip
   if the owner wants them solid.

**Gates.** `stadium_complex_dims`: the hex table re-pinned (the two seat
bands re-derived through the world's own `_srgb_to_linear`; `end_zone`,
`goalpost`, `light_mast` added; `light_head` rides the videoboard's dark
law) and a new leg F re-derives the line set (exactly 13 cross-field + 2
sidelines, nothing stray), the end zones, the goalposts and the towers
(one per quadrant, outside the bowl envelope, clear of the Hilton drum),
plus the one-MultiMesh law (the live node's instance count equals the
record). r5 ledger `stadium_parts` 78 → 106. The audit did not move — hero
boxes never enter the bake-derived ledger: 2067 / 63,156 / 10,493,552 B,
poses 838 / 80. Gate 1b 173/173.

**Survey deviation, recorded** (MODELING-SPECS §1.3 stays as written — it
is a photo-estimate reference): the seat rows → the brand pair, linear.
T-191's landing record carries the matching supersede note.

**Evidence** (hidden, muted pilot sessions on the landed change):
`jack-trice-after-orbit.jpg`, `jack-trice-before-after-field.jpg`,
`jack-trice-after-bowl.jpg`, `jack-trice-towers.jpg`.

**Not in this ticket:** hash marks, yard numbers and end-zone letters
(T-197's `SignText` could carry them — the fidelity walk never covered
markings, and that gap now narrows to the lettering); the washed look of
everything that is NOT these two bands (T-248); night floodlighting.

**Pending human pass:** Gate 3 — the orbit and field teleports.

## Related

T-233 (the truck on the same field), T-250 (the Hilton medallion next door),
T-248 (the washed colours are partly a render-path question).
