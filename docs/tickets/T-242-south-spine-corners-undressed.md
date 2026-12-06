# T-242 — The south spine's corners are undressed: no crosswalks, signals or street blades

- **Status:** done · **Category:** worldbuilding · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 3 · **Risk (1-5):** 2
- **Depends on:** T-180 (corner paint and signals), T-200 / T-204 (street
  blades), T-204 (the south extension)
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  before — [`south-spine-s16-street.jpg`](../references/qa-2026-12-04/south-spine-s16-street.jpg),
  [`south-spine-blades-sheet.jpg`](../references/qa-2026-12-04/south-spine-blades-sheet.jpg);
  after — [`south-spine-corners-before-after.jpg`](../references/qa-2026-12-04/south-spine-corners-before-after.jpg),
  [`south-spine-mccarthy-stays-bare.jpg`](../references/qa-2026-12-04/south-spine-mccarthy-stays-bare.jpg),
  [`south-spine-blades-after.jpg`](../references/qa-2026-12-04/south-spine-blades-after.jpg)
  · survey: `docs/references/ames-survey/census/BUILD-CENSUS.md` §4
- **Decisions (owner, 2026-12-04):** McCarthy Road × Beach Avenue **stays
  undressed** ("for now") — it does not join the pin list.

## What the player sees

Before: south of campus, on the streets that carry real traffic — University
Boulevard, Mortensen Parkway — the intersections were bare asphalt and grass:
no zebra bands, no stop bars, no signal heads, no green street-name blades.
Every Lincoln Way and Main Street corner is fully painted, so the contrast
read as "the town stops being dressed here".

Now: University Boulevard × South 16th and University Boulevard × Mortensen
Parkway read like a Lincoln Way corner — zebra bands, stop bars, a signal
mast, green name blades — and so do 27 more corners along University
Boulevard, both 16ths and Mortensen. McCarthy Road × Beach Avenue is still
bare.

Reproduce (pilot, never `--sound`): `{"dev":"teleport","x":1356,"y":36,"z":1190,"yaw_deg":180}`
(University × South 16th from the north) and
`{"dev":"teleport","x":890,"y":7,"z":1572,"yaw_deg":180}` (University ×
Mortensen). The ticket's first teleport (`1340,10,1215,180`) faces the
corner's far side.

## Why it happens (verified)

**All corner furniture is pin-gated, and no south-spine street was on a pin
list.**

- `_pin_anchor()` (`scripts/ames_traffic_graph.gd`) pins an intersection only
  inside the downtown / Campustown windows, or when one of its streets
  contains a key of `ART_NAME_KEYS` — which was `["Lincoln Way", "Duff",
  "Grand"]`.
- `_signal_anchor()` returns at once on `PIN_NONE`: "Furniture (and its
  control) lives only at pinned corners."
- The world's paint, stop assemblies and signals are built only for pinned
  anchors, and `AmesStreetBlades.build()` skips unpinned ones outright.
- The baker's centre-dash rule uses its own four-name list
  (`ARTERIAL_NAME_KEYS`), so these streets have no painted centre line either.

**A documentation error rode along.** The T-204 paragraph in `AGENTS.md`
credited T-204 with pinning "University Boulevard × Mortensen Parkway / South
16th Street / McCarthy Road / Beach Avenue". Those names belong to corners
that were *not* pinned: the ones pinned were South Duff's and South Grand's
crossings of 16th, and Lincoln Way × University Boulevard. Corrected here.

**A stale ledger reason.** The r4 ledger's reason for leaving Mortensen
Road blade-less ("the data spells it 'Mortensen Parkway'") was wrong for the
v4 pack: both spellings exist, and Mortensen Road was blade-less because it
touched no pinned corner inside the box. Corrected here.

**What real Ames has:** the survey's census §4 records 78 signalized
crossings in core and no signal or all-way stop at any of the three QA
corners. So *signals* are not owed here; the paint and the name blades are
what make the streets read as streets. The signals below are the class rule's
grammar, not a survey claim.

## What landed (2026-12-06)

1. **The pin law.** `ART_NAME_KEYS` grew from three names to eight:
   `"University Boulevard"`, `"South 16th Street"`, `"Southeast 16th Street"`,
   `"Mortensen Parkway"` and `"Mortensen Road"` joined `"Lincoln Way"`,
   `"Duff"`, `"Grand"`. One law, no new pin kind, no bake change — the paint,
   stop bars, signals (by the unchanged class rule) and blades follow.
2. **The spine set.** `"Mortensen Parkway"` joined `AmesStreetBlades.SPINE_NAMES`
   beside `"Mortensen Road"`: the exact-name law says a blade reads whatever
   the data spells, and the data spells the road both ways.
3. **The record.** AGENTS.md's T-204 sentence names the right corners; the
   two stale "unreached" ledger reasons in the harness are replaced.

## What the key list actually pins (the recon)

The ticket's framing was two corners. A key list is corridor-wide by
construction, so a probe over the real graph (`tools/probe_intersections.gd`'s
pattern) was run first: **29 more corners, 6 of them signalled.**

- **University Boulevard — 10 corners**, signals at six: 6th Street ×
  University × Cyride Drive (1372.5, −540.7); Jack Trice Way × South 4th ×
  University (1470.7, 726.8); Mortensen Parkway × University (890.0, 1604.0);
  Pammel Drive × Stange Road × University (452.9, −859.9); South 16th ×
  University (1355.6, 1257.6); University × Wallace Road (712.2, −858.9).
  All-way at Center Drive, Cyride Drive, Haber Road and Ironwood Court.
- **South 16th Street — 9 more**, all all-way: Apple Avenue, Buckeye Avenue,
  Christensen Drive, Creekside Drive, Fountain View Drive, Golden Aspen Drive,
  Mulberry Boulevard, South Kellogg Avenue, South Riverside Drive.
- **Southeast 16th Street — 2**, all-way: Cardinal Road; South High Avenue ×
  Wren Avenue.
- **Mortensen — 8 more**, all all-way: the Parkway spelling at Ash Avenue,
  Beach Avenue, Big Bluestem Court × Little Bluestem Court and Cornflower Court
  (twice); the Road spelling at Gateway Hills Park Drive × Welch Avenue,
  Hayward Avenue and State Avenue.

Three of the 32 corners the keys touch were already pinned (Lincoln Way ×
University, South Grand × South 16th, South Duff × Southeast 16th).

## Blast radius (what moved — measured)

- `ames_intersections_present`: arterial 83 → **112**, signals 34 → **40**,
  all-way 80 → **103**; the furniture to 18,570 paint bars / 410 stop lines /
  410 posts / 80 masts / 80 heads / 240 lamps.
- `street_blades_pins`: **164 blades** — 59 mast stacks / 105 posts — over
  **139 corners** (was 130: 50 / 80); the spine set 20 names; the unreached
  ledger **empty** (was [Mortensen Road, Stange Road]).
- `r4_cutover_text_ledger`: blades 130 → **164**, the joined ledger 194 →
  **228** texts; unreached ledger empty.
- `r5_cutover_ledger`: corners 114 → **143** pinned, signals 34 → **40**,
  blades 130 → **164**.
- Not moved: the bake (hash, tiles, every manifest total), the traffic stop
  set (1,003), `traffic_placement_budget` (6.8 ms against a 60 ms budget).

## Record

**Gate runs (2026-12-06):**

- **Red-before**, the five names off the key list: **5 failures / 172
  passes** — `south_spine_corners` fails on every arm (the key list, 29 law
  breaks, 83 / 34, both QA corners unpinned, unsignalled, nameless,
  unfurnished) beside `ames_intersections_present`, `street_blades_pins`,
  `r4_cutover_text_ledger` and `r5_cutover_ledger` — and the fix-off world
  reproduces every pre-T-242 value exactly.
- **Green**, the names on: **177 / 177** (the 176 existing legs + the new
  `south_spine_corners` leg), exit 0.
- **Gate 1**: import exit 0 (one accepted "resources still in use at exit"
  line), boot exit 0, zero script errors.
- **Gate 2**: `AUTOPLAY DONE ok=true`, zero script errors.

The leg's data line: `arterial=112 signals=40 law_breaks=0 blades=164
mccarthy_beach_pin=295` (anchor 295 unpinned). The blades leg: every spine
name found an approach — no blade skipped.

**The blades the new corners carry (34):** the rule replayed corner by
corner — one blade per spine name among a pinned anchor's streets — lands on
the measured 164 exactly. Nine ride masts at the six new signal corners; 25
are posts. Welch Avenue and Hayward Avenue gain their blades at their Mortensen
Road junctions, and Stange Road signs for the first time (Pammel × Stange ×
University) — which is why the unreached ledger closed empty rather than
shrinking to Stange Road alone.

**Evidence:** three sessions of hidden pilot frames on the fixed build and one
on a base worktree at `438ef0a`. "Mortensen Road" reads on its own post seen
from Hayward Avenue; the mast stacks carry both names at both QA corners;
McCarthy × Beach is unchanged.

**Not done — centre dashes.** Adding University Boulevard to the baker's
`ARTERIAL_NAME_KEYS` is a re-bake (the bake hash, every bake-identity row).
It was the ticket's optional item and is not in its acceptance criteria; the
corners carry the read on their own.

**The entry-hardware floor (the gate box, 2026-12-06, on `58ffb0d`):** Gate 1
PASS; Gate 1b **177 / 177**; the density leg's three windows 529.0 / 535.0 /
540.3 ms against the 750 ms budget (median 535.0, 42,430 nodes) — 29 corners'
furniture and six signals moved the node count by +322 over T-241's 42,108
and the median not at all (543.4); Gate 2 `ok=true` at **31 fps** (floor 30;
32 at T-241 — inside the run-to-run band). `GATE-BOX RESULT: PASS`.

**Pending human pass:** Gate 3 — fly University Boulevard from Lincoln Way to
Mortensen and back on South 16th.

## Acceptance criteria

- [x] University Blvd × South 16th and University Blvd × Mortensen carry the
      full pinned-corner furniture: zebra bands, stop bars, signal heads (by
      the class rule) and green street-name blades for both streets, on the
      mast
- [x] Mortensen reads as a named street inside the box — under BOTH spellings:
      "Mortensen Road" and "Mortensen Parkway" each sign at a corner that
      spells them
- [x] McCarthy × Beach stays bare — neither name is on the pin list; the leg
      finds no blade and no furniture within 25 m (owner, 2026-12-04: "for
      now")
- [x] AGENTS.md's T-204 sentence names the right corners
- [x] All the count rows re-pinned to the measured values; full Gate 1b green
      (177/177)
- [x] The T-215 entry-hardware floor on the pushed commit — Gate 1b 177 / 177
      at a 535 ms density median, Gate 2 at 31 fps (the Record)
- [ ] Gate 3 (owner): fly University Boulevard from Lincoln Way to Mortensen
      and back on South 16th — the streets read as the town, not as the edge

## Verification

Gate 1b — the `south_spine_corners` row (VERIFICATION.md) and the four
re-pinned rows. Gate 3 — the line above. Pilot repro: the two teleports at
the top.

## Related

T-244 (the world edge — the same "the town stops" feel, one step further
south), T-245 (the stop signs those corners carry), T-249 (lot asphalt in the
same district).
