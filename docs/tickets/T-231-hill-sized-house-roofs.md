# T-231 — Hill-sized house roofs: big buildings get a bungalow gable scaled to their footprint

- **Status:** done · **Category:** worldbuilding · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 5 · **Risk (1-5):** 2
- **Depends on:** T-172 (the bake), T-206 (the roof variants); related: T-218
  (the same buildings' fat AABBs), T-248 (the prism-bottom z-fight), T-239
  (roof colours)
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`roofs-ames-high-orbit.jpg`](../references/qa-2026-12-04/roofs-ames-high-orbit.jpg),
  [`roofs-ames-high-fabric.jpg`](../references/qa-2026-12-04/roofs-ames-high-fabric.jpg),
  [`roofs-vet-med-cluster.jpg`](../references/qa-2026-12-04/roofs-vet-med-cluster.jpg),
  [`roofs-cyride.jpg`](../references/qa-2026-12-04/roofs-cyride.jpg)

## What the player sees

Schools, hospitals, a bus depot and dining halls wear the same pitched roof as a
house, scaled to the footprint: Ames High School is a white slab under a 38 m
dark tent visible from 3 km; the Vet Med complex is a 56 m ridge over a
265 × 247 m base. From the air they are the most prominent shapes in town.

| Building (pack id) | Centre (x, z) | Base (m) | Eave y | Ridge rise |
| ------------------ | ------------- | -------- | ------ | ---------- |
| Veterinary Medicine `way/183761415` | (1477, 1774) | 265 × 247 | 10 | 55.6 |
| Lloyd Veterinary Medical Center `way/183761416` | (1543, 1932) | 155 × 154 | 10 | 53.9 |
| CyRide `way/183344075` | (1236, −571) | 121 × 111 | 7 | 38.8 |
| Ames High School `way/1089111012` | (1429, −1944) | 309 × 170 | 8 | 38.2 |
| `way/854983956` | (2963, 1491) | 134 × 93 | 4 | 32.5 |
| Livestock Infectious Disease Isolation `way/183761663` | (1219, 1886) | 82 × 68 | 10 | 23.8 |
| Knapp-Storms Dining Complex `way/183332704` | (−29, 836) | 55 × 54 | 6 | 19.0 |
| `way/98658313` | (2639, 212) | 60 × 52 | 4 | 18.2 |
| Ames Lab - Warehouse `way/183205329` | (63, −1165) | 57 × 51 | 10 | 17.9 |
| Veterinary Field Services `way/183760079` | (1740, 1714) | 87 × 48 | 10 | 16.9 |
| `way/98658325` | (2648, 124) | 117 × 71 | 4 | 16.0 |

Over all 9,163 baked gable prisms: 141 rise over 9 m, 25 over 12 m, 6 over
20 m. 35 gables sit on footprints over 1,500 m² and 32 of those rise over 9 m.

Reproduce: `{"dev":"teleport","x":1429,"y":60,"z":-2030,"yaw_deg":180}` (Ames
High), `{"dev":"teleport","x":1500,"y":120,"z":1700,"yaw_deg":180}` (Vet Med).

## Why it happens (verified — three facts compose)

1. **Every one of these buildings is baked as "residential".**
   `_district_of()` (`scripts/ames_baker.gd:1210-1224`) calls a building
   "campus" only within 300 m of the nine `CAMPUS_ANCHOR_IDS` POIs (`:471-475`)
   or 140 m of six campus streets (`:476-479`). Vet Med, Lloyd, Ames High,
   CyRide, Knapp-Storms and the rest all land in the residential district and
   take its house rules.
2. **The residential gable gate tests wall height only.** `_variant_of()`
   (`scripts/ames_baker.gd:1241-1247`) gives a gable to any residential box with
   `h <= GABLE_MAX_HEIGHT` — `const GABLE_MAX_HEIGHT := 11.5` (`:296`), the
   wall-height cap. One level is 4 m on `LEVEL_LADDER` (`:203`), so a 1-level
   10 m warehouse or a 2-level school qualifies at any footprint. The comment
   above the constant (`:279-283`: "no school/apartment slab ever sprouts a
   house roof") is wrong for this stock. "Authored" is not protection: only the
   ten `HERO_BUILDING_IDS` (`:513-542`) skip the variant pass (`:648-649`).
   All 9,163 gables are residential-district boxes at h ≤ 11.5 — the count is
   exactly that set.
3. **The ridge rise has no cap.** `scripts/ames_baker.gd:1293-1298`:
   `span = cross-axis bbox + GABLE_OVERHANG * 2` (`GABLE_OVERHANG := 0.4`,
   `:302`) and `ridge_h = pitch * span * 0.5` with `GABLE_PITCH_LO := 0.45` /
   `GABLE_PITCH_HI := 0.7` (`:299-300`). Rise is 22–35 % of the width, so a
   247 m width gives 55.6 m.

Roof prisms are visual only ("no collider, no ground record", baker header
`:36-37`) — nothing else depends on their shape.

## Fix (proposed — defaults in brackets)

1. **Gate the gable by footprint, not only by wall height.** In `_variant_of()`
   a residential box gets a gable only at house scale: `[min(w, d) <= 14 m and
   w * d <= 300 m²]` (the first `FOOTPRINT_LV_BANDS` band, `:206`; the
   `PORCH_HOUSE_MAX_DIM := 16.0` house gate, `:307`, is the neighbouring
   precedent). Everything larger takes the variants the > 11.5 m law already
   uses: `VARIANT_PARAPET`, with `VARIANT_FLAT` / `VARIANT_SCREEN` for
   block-scale boxes.
2. **Belt and braces:** cap the rise where it is computed —
   `ridge_h = minf(ridge_h, 4.0)` (`scripts/ames_baker.gd:1295-1298`) — so no
   future gate miss can regrow a hill.
3. **[Optional] Class-aware height.** Authored 1-level `height_m: 10` tags
   force h = 10 for schools and depots. A class-aware floor (institutional
   footprints never gable regardless of the level tag) is the more honest
   rule; the footprint gate already covers today's stock.
4. **Do not** rely on fixing `_district_of()` alone — the hash still gables
   large boxes elsewhere.

Then re-bake (procedure below). Expect about 140 prisms to change variant:
`roofs` 9,163 → about 9,020; the porch/chimney dressing rows stay (their gate
already excludes footprints over 16 m); 6–8 chunk AABBs shrink because they
include roof tops (`scripts/ames_baker.gd:1990`).

## Blast radius — what the re-bake re-pins

- `data/ames/chunks/*.json` + `data/ames/chunks/manifest.json` (schema
  `ames_chunks/v6`, 553 chunks) — the baker wipes and rewrites all of them
  (`scripts/ames_baker.gd:600-603`). Nothing else sits beside them to commit
  (no `.import` / `.uid` files under `data/`).
- `tests/sim_test.gd`: `ames_filler_variants` (`:1091` — `VARIANT_TOTALS`
  `:1100-1108`, `const ROOF_TOTAL := 9163` `:1109`, `DRESS_TOTALS`
  `:1110-1113`, the transcribed `GABLE_MAX_HEIGHT := 11.5` `:1114`, the
  per-entry law `:1176-1210`, roofs == gable variants `:1295-1298`);
  `ames_bake_determinism` (`:1031`); `ames_bake_census` (`:642`);
  `r5_cutover_ledger` (`:15967` — `BAKE_SHA256` `:16031-16032`,
  `BAKE_TILES := 553`, `MANIFEST_TOTALS` `:16034-16038` incl. `roofs 9163`,
  and the audit numbers 2,001 MultiMeshes / 60,186 instances / 10,303,472 B
  buffers / 841 cruise + 81 hover pose draws);
  `ames_world_render_budget` (`DRAW_BUDGET := 2100` `:2754` and `:16067`,
  `POSE_DRAW_BUDGET := 1800`); `ames_chunk_bounds_cover_flats` (`:177`, the
  T-220 invariant — no literals, but re-verify after AABBs shrink).
- VERIFICATION.md rows for each of those scenarios (the determinism row's
  hash-history paragraph included); the T-206 variant-count table and the
  T-209 / T-210 ledgers; the AGENTS.md R5 paragraph that quotes "9,163 gable
  prisms".

### Re-bake procedure

```bash
~/bin/Godot_v4.7.2-stable_win64_console.exe --headless --path . --script tools/bake_ames_chunks.gd
```

(`tools/bake_ames_chunks.gd:10-12`; budgets 60 s / 40 MB, measured 4.1 s for
T-206.) Run it twice and confirm the manifest hash is identical, then update
the pins above from the new manifest.

## Acceptance criteria

- [x] No baked gable prism rises more than 9 m (the QA pass's own hill
      threshold, `GABLE_MAX_RISE`); none sits on a footprint with
      `min(w, d) > 25 m`, area > 1,500 m² or wall > 11.5 m — **landed bounds,
      changed from the proposed 4 m / 14 m / 300 m²: the proposal was wrong
      for this data (see Record)**
- [x] Ames High, the Vet Med complex, Lloyd, CyRide and Knapp-Storms carry
      flat/parapet roofs in a re-take of the evidence teleports (the first
      three re-shot; Lloyd and Knapp-Storms follow from the gate's law —
      their shortest sides are 154 m and 54 m)
- [x] The comment block at `scripts/ames_baker.gd:279-287` tells the truth
      about what gates the gable
- [x] A new Gate 1b leg in `ames_filler_variants` (the hill law): maximum
      baked ridge rise and the footprint gate, read off the committed chunks
- [x] All bake-identity rows re-pinned to the new manifest; full Gate 1b green
- [ ] Gate 3 (owner): the Ames High and Vet Med flights above, plus one pass
      over the north-Ames fabric (houses keep their gables)

## Verification

Gate 1b — the `ames_filler_variants` hill law + the re-pinned rows
(`ames_bake_determinism`, `ames_bake_census`, `r5_cutover_ledger`,
`ames_world_render_budget`). Gate 3 — the line above.

## Record (landed 2026-12-04)

> **(T-241, 2026-12-06)** The CyRide depot no longer wears this ticket's parapet: its
> bbox box stood on the building's own bus yard (the mapped outline is an L), so a
> runtime hero replaced box and parapet with the true outline. The parapet dress entry
> stays in the bake, retired at render by `DRESS_SUPERSEDED_IDS` — the first dress entry
> a hero supersedes.

**The ticket's proposed numbers were not shipped.** The first re-bake used
the proposal exactly — `min(w, d) <= 14 m`, `w * d <= 300 m²`, rise capped at
4.0 m — and removed **3,972** of the 9,163 gables (the ticket expected about
140). A same-vantage re-take of the QA's own fabric shot
(`roofs-dark-fabric.jpg` → `roofs-gate-14m-300sqm-flattens-fabric.jpg`) shows
why: every roof in a subdivision went flat. The bake's "houses" are bigger
than the survey portrait that suggested 300 m²:

| Set | p50 | p75 | p90 | p98 |
| -- | --- | --- | --- | --- |
| all 9,163 gabled boxes: shortest side / area | 12.7 m / 227 m² | 16.9 / 368 | 20.4 / 514 | 26.0 / 806 |
| the QA-shot neighbourhood (161 boxes) | 17.0 m / 360 m² | 18.9 / 430 | 21.6 / 504 | 24.1 / 740 |

A 4 m cap on top of that would then have flattened every steep-class roof
wider than 10.6 m. Neither number separates a house from a hill in this data.

**What landed** (`scripts/ames_baker.gd`): the gate sits where the hill set
actually is — every prism that rose past 9 m stood on a box with a side past
25 m, and those are 242 of the 9,163:

- `GABLE_MAX_AREA := 1500.0`, `GABLE_MAX_MIN_DIM := 25.0` beside the existing
  `GABLE_MAX_HEIGHT := 11.5`; `_variant_of()` takes the shortest side and
  gables only when all three hold. Everything else takes `VARIANT_PARAPET`.
- `GABLE_MAX_RISE := 9.0` as a backstop the gate keeps unreachable (a legal
  roof tops out at exactly 9.0 m — the steep class on a 25 m span).

| Candidate gate (shortest side / area) | gables removed | steep roofs a 4 m cap would flatten |
| --- | --- | --- |
| 14 m / 300 m² (the proposal) | 3,972 | 962 |
| 18 m / 600 m² | 1,804 | 2,309 |
| 20 m / 800 m² | 1,043 | 3,050 |
| **25 m / 1,500 m² (landed)** | **242** | 3,845 (not applied) |

**For the owner:** a tighter "house scale" is two constants, one re-bake and
the same re-pins; the table above is the measured cost of each bound.

**The re-bake** (two runs, identical hash):

- `total_sha256` `663cdea2…` → `83fc561ef48b66c86588dd52fefcefd04b426cfc05df52f0d7e163506044a459`;
  553 chunks, schema `ames_chunks/v6` unchanged.
- Manifest: roofs 9,163 → **8,921**; dress 7,223 → **7,465**; massing,
  placeholders and trees unmoved.
- Variants: residential gable_hi 4,603 → 4,475, gable_lo 4,560 → 4,446,
  parapet 316 → **558**; every other district byte-identical. Dress: parapet
  729 → **971**; porches (2,100 pairs) and chimneys (1,688) unmoved.
- The T-209 audit, re-measured on the default boot: mm_nodes 2,001 → **2,018**
  (parapet dress reaching 17 tiles that carried none), instances **60,186**
  and buffer bytes **10,303,472** unchanged (one prism out, one parapet box
  in), pose draws 841 / 81 → **837 / 80**.
- `ames_filler_variants` gained the hill law (fifth leg) and a SIM DATA line:
  `roofs 8921, tallest ridge 9.00 m, residential parapets 558`.

**Gates.** Gate 1b 172 / 172 on the re-pinned rows (two runs); Gate 2
`ok=true` with a clean log.

**Evidence:** `roofs-ames-high-after.jpg`, `roofs-vet-med-after.jpg`,
`roofs-cyride-after.jpg`, `roofs-dark-fabric-after.jpg` (the houses keep their
gables) beside the rejected cut's frame, all in
`docs/references/qa-2026-12-04/`.

## Related

The fat envelopes under these roofs are T-218's subject (Vet Med × Lloyd,
Friley): fixing the roof does not slim the box. The ring moiré where one
prism's bottom meets a neighbour's box top is T-248. Roof colours that read as
holes are T-239.
