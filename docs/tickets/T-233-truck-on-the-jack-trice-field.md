# T-233 — The Carlos Quesadilla food truck stands on the Jack Trice playing field

- **Status:** done · **Category:** worldbuilding · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-199 (the tier-3 venue signs, the `truck` form), T-191 (the
  stadium hero), T-208 (the game-day dressing and its lot tiers)
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`jack-trice-truck-on-field.jpg`](../references/qa-2026-12-04/jack-trice-truck-on-field.jpg),
  [`jack-trice-truck-close.jpg`](../references/qa-2026-12-04/jack-trice-truck-close.jpg)

## What the player sees

A small orange open-top truck prop stands on the green pitch inside Jack Trice
Stadium, beside the halfway line — a food truck parked mid-field.

Reproduce: `{"dev":"teleport","x":1190,"y":7,"z":955,"yaw_deg":180}`.

## Why it happens (verified)

- **The prop is the venue's sign.** `carlos_quesadilla` is a tier-3 venue whose
  table entry uses `"form": "truck"`
  (`scripts/ames_venue_signs.gd:881`); `_build_truck()`
  (`scripts/ames_venue_signs.gd:1534-1571`) builds body, cab, four wheels and
  the topper plaque at the pack POI position. The code comment says as much:
  the pack POI sits inside the Jack Trice footprint.
- **The pack POI is the stadium's centre point.** `data/ames/ames_core.json`
  POI `carlos_quesadilla`: `"position": [1190.07, 974.12]`,
  `"facing_deg": 359.4`, `"facing_src": "nearest_street:Jack Trice Way"`,
  `"src": "VENUES §3.12: truck — gameday spot inside Jack Trice Stadium
  (SUMMARY §9 stadium center)"`, `"note": "truck prop; gameday position"`.
  That coordinate is byte-identical to the "Jack Trice Stadium" landmark
  centre row in `docs/references/ames-survey/osm/SUMMARY.md` §9: OSM has no
  truck node, so the distill fell back to the stadium centre. The pitch slot
  in the bake spans x 1165.8…1218.8, z 940.7…1053.7 (centre (1192.29, 997.23),
  size 53 × 113), so (1190.07, 974.12) is 23 m south of the pitch centre — on
  the field.
- **The survey meant "at the stadium", not "in the bowl".**
  `docs/references/ames-survey/venues/VENUES.md:534-539`: "sells INSIDE Jack
  Trice Stadium on football gamedays … Pigeon cue: a truck prop with a
  game-day position at the stadium".
- **The gate pins the position to the POI.** `venue_signs_tiers`
  (`tests/sim_test.gd:14557`) re-derives a face-`poi` mount from the pack
  position ± 0.02 m (`:14789-14792`), requires `truck_roots == 1` (`:14703`)
  and `truck_parts >= 6` (`:14923`), and lists
  `"carlos_quesadilla": "interior"` in the frontage map (`:14622`), which
  skips the street legs. Moving the POI in the pack needs no gate edit for the
  position; the frontage kind can stay `interior` or be re-pinned to a
  street band (Jack Trice Way) if the new spot is on a street.

## Fix (proposed — defaults in brackets)

Move the pack POI into a tailgate lot outside the bowl and let the gate
re-derive. The T-208 dressing already ranks the lots around the pitch anchor
(`_stadium_pitch_center`, `scripts/ames_world.gd:4673`; `TG_NEAR_DIST := 320.0`
/ `TG_MID_DIST := 620.0`, `:5187-5188`); the nearest real lots are
`way/180650158` (≈210 m), `way/33725947` (≈211 m) and `way/180650200`
(≈212 m) from the pitch centre. Default: the edge of `way/180650158` nearest
Jack Trice Way, on the asphalt, clear of the T-208 tent/RV tiers' footprints so
the truck is not buried under a tent.

Because the position is data: edit it in `tools/ames_distill.py` where the POI
is resolved (keep "positions/facings stay data" — do not special-case it in the
sign code), re-run the distill twice for byte-identity, and update the pack
file. The survey is a reference document: record the deviation in this ticket,
do not edit VENUES.md.

If the truck's topper sign has to stay readable, face it toward Jack Trice Way
(the POI `facing_deg` follows the nearest street).

## Blast radius

- `data/ames/ames_core.json` (one POI's `position` / `facing_deg` / `src`).
- `venue_signs_tiers`: auto-follows the POI; re-pin only the frontage map
  entry (`tests/sim_test.gd:14622`) if the kind changes.
- `r4_cutover_text_ledger` (`tests/sim_test.gd:15688`, `TOTAL_PLACED 194`)
  re-reads the records — the count is unchanged.
- Any scenario that pins the POI list verbatim (`ames_data_integrity` — check
  whether POI positions are hashed).

## Acceptance criteria

- [x] The Jack Trice pitch (x 1165.8…1218.8, z 940.7…1053.7) contains no truck
      prop; a Gate 1b leg asserts the truck root lies outside the bowl's pack
      bbox (stronger than the pitch slot) and inside a pack parking polygon
- [x] The truck stands on a tailgate lot, on asphalt, clear of T-208 props,
      with its topper sign legible from the lot (agent screenshot pass; the
      owner's read is the Gate 3 line below)
- [x] `venue_signs_tiers` green with the re-derived mount; `truck_roots == 1`
- [x] The pack's `src` note for the POI says where the position comes from
- [x] Full Gate 1b green (171 / 171)
- [ ] Gate 3 (owner): one circuit of the stadium — the field is clean, the
      truck reads as a gameday stand in the lots

## Verification

Gate 1b — the `venue_signs_tiers` STAND legs (VERIFICATION.md row). Gate 3 —
the line above. Pilot repro: the teleport at the top for the before; for the
after, `{"dev":"teleport","x":1436,"y":3,"z":1048,"yaw_deg":90}`.

## Record (landed 2026-12-04)

- **The move is one literal in the distiller.** `tools/ames_distill.py`, the
  `carlos_quesadilla` anchor `("lit", (-93.632945, 42.013345))` → game
  (1422.87, 1047.98), `facing_deg` 97.2 toward University Boulevard (49 m
  east; Jack Trice Way is 330 m north of this lot, so the facing follows the
  boulevard). The distill ran twice: byte-identical across the runs, and the
  pack diff is exactly the POI's seven lines. No re-bake — the baker skips
  "prop" venues (`scripts/ames_baker.gd:698`), so the truck never had a baked
  footprint.
- **Why that spot.** A 0.5 m grid search over the lot's interior (≥ 3.6 m off
  the polygon edge) found exactly ONE point with ≥ 1 m to every tailgate prop
  and every kept stall / fleet gap — the lot carries 144 stalls + 24 gaps +
  its T-208 sites. The gate measures the landed clearance at **1.88 m**
  (nearest: the fleet gap at (1415.92, 1049.82); then a stall 1.90, the
  cooler 2.25, the table cluster 2.50, the tent 3.01).
- **Gate.** `venue_signs_tiers` grew the truck's STAND legs: outside the
  bowl's pack bbox, inside a pack parking polygon, and the box + cab
  footprint ≥ 0.75 m (`CQ_TRUCK_CLEAR_M`) from every stall / gap / prop by
  the planar polygon gap. The leg's first run failed at −1.00 through its own
  bug — the T-208 transforms carry the full size in their basis, and halving
  that before applying the scale made every tent a 9 m square; it now takes
  world-space half-extent vectors.
- **Evidence.** `jack-trice-truck-lot-after.jpg` (the stand, topper facing
  the boulevard, a car's width clear of its neighbours) and
  `jack-trice-pitch-clean-after.jpg` (the ticket's own repro teleport, no
  truck) in `docs/references/qa-2026-12-04/`.

## Related

T-243 (the truck has no collision either).
