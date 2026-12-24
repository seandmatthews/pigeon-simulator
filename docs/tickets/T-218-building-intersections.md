# T-218 — Buildings intersect when they shouldn't: 1,239 interpenetrating massing pairs, one duplicate entry

- **Status:** proposed · **Category:** worldbuilding (data + render,
  diagnosis-first — the fix scale is an owner pick) · **Value (1-5):** 4 ·
  **Risk (1-5):** 3
- **Depends on:** nothing (evidence landed 2026-11-22)
- **Refs:** T-172 (the bake's massing pass), T-175 (placeholders), T-206
  (dressing families), T-205 (venue fixups) · the probe:
  `python -I tests/tools/building_intersect_probe.py` (stdlib; reads the
  bake chunks + the pack; the truth pass re-derives REAL footprints from
  `docs/references/ames-survey/osm/ames_merged.json` with the pack's own
  projection, `ames_data_pack.gd` constants) · eyes-on repro: teleport
  (-88.85, 70, -60) for the Friley slab, (500, 24, -766) facing south for
  the Kildee×Meats wall crossing

## What

The bake renders every building as ONE axis-aligned box — the footprint's
AABB at its centroid (`ames_baker.gd` massing pass). A full-stock sweep
(10,773 visible masses, 106 placeholder parts, 7,223 dressing boxes, 9,163
gable prisms over all 553 chunks; spatial hash, 3D AABB pairs) plus a
truth pass against the survey's real OSM polygons says:

1. **1,239 pairs of DISTINCT buildings' boxes interpenetrate** (789 with a
   ≥1 m mutual bite in both ground axes). The residential fabric alone:
   965 procedural×procedural pairs (687 serious; bites to 17.5 m — the
   119×138 m apartment slab `way/964842191` swallows a 17×23 m house
   whole), and **1,170 of 9,184 residential buildings (12.7%) sit in at
   least one interpenetration**. Campus worst (authored×authored, m³ of
   mutual volume): Friley×Helser 114,750 — Helser's ENTIRE box sits inside
   Friley's 192×207 m envelope; Vet Med×Lloyd 59,799; Meats×Kildee 55,405;
   TASF×Spedding 47,615; State Gym×Eaton 40,787; Collegiate Presbyterian
   ×itself 39,396; UDCC×Friley 13,517; King×College of Design 12,937;
   Bergstrom×Stark 12,876; Therkildsen×Howe 12,724; LeBaron×HNS 12,164;
   LeBaron×MacKay 11,068. The L-shaped giants (Friley, Vet Med) render as
   solid slabs covering the courtyards reality keeps open.
2. **The truth pass acquits the data**: 1,237 of the 1,239 pairs have
   CLEAN real footprints — the intersections are the AABB render
   approximation (rotated and L-shaped footprints → fat envelopes), not
   bad geometry. The two real overlaps:
   - **Collegiate Presbyterian Church is double-entered** —
     `relation/3377215` and `way/251728632` share the IDENTICAL ring,
     centroid AND bbox (the relation's sole outer member IS that way). The
     same real building renders TWICE as exactly coplanar boxes: a
     whole-footprint z-fighting surface (~1,950 m²), double collision,
     double occluder, and two different id-hashed colors flickering. The
     pack's only duplicate group (exact centroid+bbox scan, n=1).
   - **Ames Lock & Security × Melissa Stenstrom Fine Jewelry** — two
     downtown storefront footprints genuinely overlap ~46 m² (row-fabric
     surveying noise).
3. **Downstream dressing pokes ride the same envelopes**: 551
   dress×foreign-massing hits (237 ≥1 m bites) — cornice/parapet OUTSET
   bands and rooftop screens extending already-overlapping boxes into
   neighbors; almost all at §1 pair sites. The one independent class:
   **~113 pairs of porch decks/canopies poking into neighbors where the
   PARENT boxes are clean** (the porch extends past the footprint into a
   close neighbor's lot).
4. **Placeholder overlaps split by intent**: all 51 massing×hero-part hits
   are Jack Trice's own support buildings (Sukup Endzone, Press Box,
   concessions, Jacobson) punching the bowl/berm silhouettes — REAL-WORLD
   NESTING (the endzone building stands in the bowl), intended-with-a-note,
   NOT defects. The defects: **Café Beaudelaire × Mr. Burrito** — two
   adjacent Campustown storefronts both get the constant `VENUE_FIXUP_SIZE`
   box and the boxes overlap 5.2×9.9 m (both collide); and 16 fixups
   (Stomping Grounds, The Cafe, Blue Owl, Welch Ave Station …) poked by
   their host buildings' porch/cornice dressing.

The survey docs acknowledge none of this (QA/census/SUMMARY never mention
building overlap) — it is undocumented bake behavior, not a recorded
acceptance.

## Why

The R5 cutover's product is the town's shape honesty — "the whole town at
every boot" — and today 12.7% of the homes and the campus's biggest
residences visibly lie about their geometry: slabs where reality has open
courts (Friley's envelope covers ~4 ha), swallowed neighbors, walls
crossing walls with different id-hashed colors, and one whole church
flickering in a z-fight with itself. The data leg is a straight bug; the
render leg deserves an owner decision on the box house style.

## Fix options (the owner picks the scale)

- **A. Data leg** (cheap, unambiguous): dedupe the church (keep one entry,
  the named authored slot); decide the 46 m² storefront pair (nudge or
  accept as row-fabric noise).
- **B. Render leg** — three costs:
  1. *Min-area rotated rectangle per footprint*: massing gains a yaw;
     MultiMesh transforms, dressing, occluders, collision and the ground
     record all compose the same basis. Kills the rotated-row bulk but NOT
     the L-shaped giants (Friley stays fat).
  2. *Footprint-fit prisms*: bake the actual polygons (ear-clip offline,
     the lawn/water-tri house style), render per-chunk merged meshes — the
     honest shape, the biggest change (draw budget re-derivation;
     collision/occluder/ground re-plumb).
  3. *Accept + document* the box style (QA note) and hand-fit only the
     top campus offenders.
- **C. Dressing leg**: clamp porch reach to neighbor distance; the
  cornice/parapet outsets fold into whatever B lands.
- **D. Fixup leg**: shrink/nudge venue fixups when two sit closer than the
  box (Beaudelaire/Mr. Burrito) or when a host's porch band crosses.

## Acceptance criteria

- [ ] Data leg: no duplicate-entry buildings in the pack (an
      `ames_data_integrity`-style row: no two entries share a ring /
      centroid+bbox); the church renders once.
- [ ] Gate 1b `ames_massing_intersections` row — the probe as a scenario
      pinning the residual budget of whatever fix lands (footprint-fit →
      0 non-design pairs; min-area rect → its pinned small count; accept →
      pinned at today's 1,239 with the by-design stadium nesting and
      same-hero parts excluded).
- [ ] The chosen render leg re-pins `ames_world_render_budget` (draw
      ceiling 2100) and the ground record's consumers, or explicitly
      leaves them untouched with the check re-run green.
- [ ] *(Gate 3, eyes-on)* fly the Richardson court complex (Friley/Helser)
      and the Campustown Lincoln Way strip: no swallowed-neighbor
      silhouettes, no z-fighting church, storefronts read as separate.

## Verification (proposed)

Gate 1b (the new intersection row + the re-pins) · the box gate rides the
next T-213 run if B.2 changes the draw story · Gate 3 as the flight above.

## QA addendum (2026-12-04) — four more symptoms on the default boot

The eyes-on QA pass of the Ames world (tickets T-230…T-250; evidence in
[`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md))
hit this ticket's class again. These ride whichever fix leg the owner picks.

1. **A road runs under the Lloyd roof.** South Riverside Drive clips the east
   edge of the Lloyd Veterinary Medical Center envelope — the pack has a
   street point at (1609, 1969) inside the AABB x 1466…1620, z 1856…2009 —
   and with the 54 m gable on top (T-231) cars on the road queue under the
   eave: [`roofs-lloyd-road-under-roof.jpg`](../references/qa-2026-12-04/roofs-lloyd-road-under-roof.jpg).
2. **A prism bottom z-fights a neighbour's box top.** Vet Med's gable bottom
   and Lloyd's box top both sit at exactly y = 10 and overlap in a ~145 × 42 m
   strip (x 1465.5…1609.9, z 1855.7…1897.6) — the ring moiré on the pale roof
   at the left of the same frame. The probe has an `F roof x foreign massing`
   class but no coplanarity arm; T-248 proposes one and the fix.
3. **The probe cannot see hero × neighbour pairs.**
   `tests/tools/building_intersect_probe.py:241` drops every hero massing
   from the spatial hash (`m_ids = [i for i in massings if i not in heroes]`),
   so the Reiman Gardens conservatory — hero `way/180765068`,
   `_build_reiman_hero()` at `scripts/ames_world.gd:7075` — being
   interpenetrated by two authored neighbours is invisible to it. The run on
   the committed bake returns no pair for any of the three ids:
   - Mahlstede Center `way/180765069` (x 966.3…1003.7, z 1250.1…1276.2) bites
     the glass envelope 18.1 × 26.1 m;
   - Christina Reiman Butterfly Wing `way/479976960` (x 976.5…1000.3,
     z 1213.0…1233.6) bites it 7.9 × 20.6 m; all three tops coplanar at
     y = 10.
   In the game they are generic grey gabled boxes inside the blue-glass hero:
   [`reiman-conservatory-gabled-boxes.jpg`](../references/qa-2026-12-04/reiman-conservatory-gabled-boxes.jpg).
   A candidate independent of the render-leg decision: fold both ids into
   `HERO_BUILDING_IDS` (`scripts/ames_baker.gd:513`) with runtime annex
   boxes in `_build_reiman_hero()` — the Hughes-glasshouse pattern — which
   moves the manifest's hero count 10 → 12 and re-pins the bake identity.
4. **A café table sits in the Beaudelaire × Mr. Burrito slot.** A reviewer
   reported a "bench with two seated NPCs" in the ~1.5 m slot near
   (−20, 18). No bench is pinned there — the Welch strip's two benches land
   near z 90 and z 218 (`scripts/ames_ped_zones.gd:183`), and Welch is not a
   favor zone. It is almost certainly Café Beaudelaire's own table and its
   two sitters (`_add_cafe_tables()`, `scripts/ames_world.gd:1665-1698`)
   standing inside this ticket's §4 fixup overlap. UNVERIFIED by screenshot;
   the fixup leg (D) covers it.

**Also measured on the committed bake** (read-only Python over the chunks'
`massing` and `ribbons` lists): 18 massing footprints of ≥ 400 m² each contain
≥ 60 m² of street ribbon by quad centre. Largest first: East Parking Deck
`way/183319697` 930 m² (Wallace Road), Printing and Publications
`way/183205859` 813 m², `way/825085676` and `way/825085675` 725 m² each,
`way/964842207` 721 m² (Northcrest Circle), `relation/11700175` 623 m²
(12th Street), `way/964842191` 622 m² (Northcrest Circle), `way/1150976129`
396 m², Food Sciences `relation/2507887` 383 m² (Wallace Road), CyRide
`way/183344075` 378 m² (Cyride Drive), four `Talon Drive` boxes, Laura's
Cabinet Gallery `way/236410786` 212 m² (Gilchrist Street), Memorial Union
`way/183224150` 100 m² (Morrill Road), `way/1106479635` 91 m² (Buckingham
Street), `way/964842192` 69 m² (Northcrest Drive). Several are legitimately
nested (a deck's own aisles, CyRide's drive-through bays); each needs the
truth pass before it is called a defect.

## Seen again (review, 2026-12-23)

A bird flapping from spawn flew into an inside corner between campus buildings and hopped in
place for more than 40 s. T-279 covers the flight side; check that corner when fixing this.
