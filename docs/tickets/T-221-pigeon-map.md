# T-221 — The pigeon's map: points of interest and the elder parks

- **Status:** done (Gate 3 open: a new player can name the three elder parks and
  point at the nearest one from the map — the owner's own pass is pending) ·
  **Category:** ui-ux · **Ring:** R6 (owner pick) ·
  **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** nothing in code — it reads the committed pack (`AmesDataPack`) and
  the built world. One coupling to get right: the elder-park list must be ONE table
  that both the map and the elder system read.
- **Refs:** owner pick 2026-11-24 — "In the long term, we'll implement a map feature
  that displays, if not the exact location of elders, at least the park locations that
  they will migrate between" (near-term, same pick: one bread-sharing elder on a bench
  in plain sight at spawn) · the 2026-11-23 difficulty research — the spawn view is an
  empty lawn, the nearest sharing elder sits under ~94 % tree canopy 33 m away, and
  nothing in the HUD names a single place in a 4.9 × 8.5 km town

## What

A toggleable map in the HUD: a pigeon's-eye schematic of the whole town, drawn by one
Control (`_draw()` — the `BreadGlobe` pattern; no textures, nothing allocated per
frame).

- **Points of interest** — the pack's named places (`AmesDataPack.pois()`), tiered the
  way the in-world signs already tier them (T-198, T-199): tier-1 names always drawn
  with a label, the lower tiers as dots.
- **The elder parks** — the places elders live in and will migrate between, shaded and
  named so the player reads "there are elders over there". Today that is the three
  favor zones (`ElderSpawner.FAVOR_ZONE_IDS`: Central Campus, downtown Main Street, the
  Lake LaVerne shore). **Not live elder positions** — a park is marked, an elder is not
  tracked.
- **You are here** — the pigeon's position and heading.
- **Nothing else.** No objectives, no arrows to targets, no timers: DESIGN.md's M2
  guardrail stands ("you're a pigeon, not an errand runner").

The elder-park list is one table both the map and the elder system read. Today that is
`FAVOR_ZONE_IDS`; when elders get a park-to-park migration (T-137's shuffle has no
effect on Ames — the migration pool refuses a zone elder), it re-homes them onto the
same list and the map follows with no second edit.

## Why

A new player has no picture of the town. The bread globe answers "where is the next
crumb"; nothing answers "where are the people", "where do I go", or "how far is the
stadium". In the original city that didn't matter — everything was within one screen.
On Ames the gathering places are 0.3–2.5 km apart and the starter elder is invisible,
so the first minutes are flying blind over lawns.

## Open decisions (the owner picks at pickup — defaults in brackets)

- **How it opens.** A new input action means the controls tables in `README.md` and
  `VERIFICATION.md` move with it, and the InputMap pin
  (`touch_layer_desktop_inert`: exactly the shipped eleven actions) is re-pinned to
  twelve. Touch needs a button beside Pause. *[Default: toggle, Tab.]* No `map` action
  ships without both tables updated (AGENTS.md — Input).
- **Whole town, or a window on the pigeon.** The town is 4.9 × 8.5 km, so a whole-town
  map is tall: about 380 × 660 px at 720p, one pixel ≈ 13 m — room for tier-1 labels
  only. *[Default: whole town, height-fit, centred.]*
- **What else appears.** *[Default: nothing — points of interest, elder parks, you.]*
  Bread and cars would turn it into a radar; that is a different feature.

## Acceptance criteria (proposed)

- [x] Opening and closing the map is one input on desktop and one button on touch;
      closed, it costs nothing per frame (no draw, no polling)
- [x] Every tier-1 point of interest is on the map with its name and the lower tiers
      are dots; the set equals the pack's (count and ids pinned against
      `AmesDataPack.pois()`)
- [x] The elder parks are shaded and named, and the set equals the elder system's own
      list — pinned against `ElderSpawner.FAVOR_ZONE_IDS`, so a zone added there
      appears on the map with no map edit
- [x] No elder position is drawn: with elders staged at known positions, the map draws
      nothing at them
- [x] The pigeon's marker is where the pigeon is — world → map → world round-trips
      within one pixel at spawn, at the map's corners, and at the far north edge
      (Ada Hayden)
- [x] The map fits the window at 1280 × 720 and respects the touch safe area (the
      `HUD` layer's inset law in `scripts/hud.gd`)
- [x] While open it redraws only when something moved (the pigeon, the toggle); no
      per-frame allocation; the draw budget is unchanged while closed
- [x] The controls tables in `README.md` and `VERIFICATION.md` list the new action and
      the InputMap pin is re-pinned
- [x] Full Gate 1b green
- [ ] [screenshot] Gate 3: a new player can name the three elder parks and point at
      the nearest one from the map *(owner)*
      - agent-accepted 2026-12-16: the reviewer signed off on the map's elder-park
        read (all three parks shaded and named, the nearest one pointable from the
        marker at spawn — docs/references/t-221-pigeon-map/map-open-at-spawn.jpg);
        the owner's own pass is pending.

## Verification (proposed)

Gate 1b — one scenario per criterion: the closed map is inert; the open map's
point-of-interest and elder-park sets equal their sources; the no-elder-dots arm; the
marker round-trip at four anchors; the fit and safe-area reads. Gate 2 unchanged. Gate
3 the screenshot line above.

## Verification (landed)

Five Gate 1b scenarios (registered after `hud_bread_pointer_off_city_law`, rows in
VERIFICATION.md): `pigeon_map_closed_inert` (boot closed and frozen; Tab through the
real input pipeline opens and closes; the touch `map_requested` relay toggles through
main.tscn's own wiring; a parked pigeon redraws nothing across 60 open frames),
`pigeon_map_sets_equal_sources` (53 POIs drawn = the pack's in-core entries with
positions — tier-1 15 named, 38 dots, the 10 out-of-core/unplaced drops named in the
DATA line; park ids == `FAVOR_ZONE_IDS` in order, each geometry byte-equal to its
built ped zone's paths), `pigeon_map_draws_no_elders` (12 staged elders shoved +150 m
twice: no redraw, both ink tables unchanged), `pigeon_map_marker_round_trip` (spawn +
four corners + Ada Hayden north, all 0.00 m at ~12.4 m/px), and
`pigeon_map_fit_and_safe_area` (plate 346.9 × 672 at 1280 × 720, aspect err 0.0000,
height-fit err 0.00 px, inside `canvas_safe_rect` with the 24 px margin). Full suite
green on the landed head: exit 0, 196 pass / 0 fail, zero SCRIPT ERROR / ERROR lines,
`density_cpu_budget` median 663 ms vs the 750 budget (its documented same-commit noise
band is 531→775; the two over-budget reads this session were a ~70–77 % loaded machine
— the clean tree read 734.6 under the same load). `touch_layer_desktop_inert` and
`gamepad_actions_bound` re-pinned to twelve actions via the shared `GAME_ACTIONS`.
Machine gates on the FINAL head, run by the gate box before the reviewer's sign-off:
import+boot:pass sim:pass autoplay:pass (Gate 2 included; not an agent run).

## Implementation notes (T-221, tuned values)

- **Open decisions resolved to the bracketed defaults:** toggle on Tab (new `map`
  action, the twelfth; both controls tables moved with it), whole town height-fit and
  centred in the display safe area, nothing else drawn — no bread, no cars, no
  objectives (DESIGN.md's M2 guardrail).
- **The one table:** the park set is `ElderSpawner.FAVOR_ZONE_IDS` read live; the
  shading is each zone's own ped-zone path geometry; the names live in the elder
  system's `FAVOR_ZONE_NAMES` (`favor_zone_display_name()` title-cases an unknown id,
  so a nameless new zone still draws). The map holds no per-zone data.
- **POI set:** `AmesDataPack.pois()` filtered to `in_core` + real position (53 of 63 —
  the drops are the 8 unplaced entries and the 2 whose real places sit outside the
  bake: the airport south of the core, the SE elevator cluster). Tier-1 = venues
  tier 1 (the T-198 fourteen) + landmarks tier 1 (Jack Trice Stadium — the "how far is
  the stadium" answer). Labels clamp into the plate and stack; a crowd too tight for
  any slot draws overlapping rather than off the map.
- **Shading is strokes, not fills:** the zones' outset rings self-intersect (LaVerne
  is a crescent) and a `draw_colored_polygon` fill fails triangulation — one engine
  error per redraw (found live; the landed code draws a 110 m translucent band along
  every path).
- **Marker:** cyan arrow + dot, the only ink that moves on its own; redraw guard
  0.5 px / ~2° (the BreadGlobe changed-value pattern).
- **Round-1 review fix (2026-12-16):** the guard compared `dir.angle_to()` SIGNED,
  so right turns never crossed the quantum — the drawn arrow stayed stale (86–164°
  after right-turn holds; in flight the heading lagged up to 29°). Now compared by
  MAGNITUDE (`absf`, the BreadGlobe tip-guard form), and `pigeon_map_closed_inert`
  carries the regression: position held, a ~30° `turn_right` hold must grow
  `draw_count` and leave `_marker_dir` on the flat forward (dot ≥ 0.998), mirrored
  `turn_left` — red-before `SIM FAIL ... right turn redrew nothing (2 → 2)` on the
  reverted guard, full suite green on the fixed head (196 / 0 / 0 errors). The
  row's wording now names exactly what is asserted.
- **Pending human playtest (Gate 3):** the label legibility at ~12.4 m/px and the
  elder-park read are the owner's eyes-on call. Evidence frames of the landed
  (round-1-fixed) commit, in the repository:
  [docs/references/t-221-pigeon-map/map-open-at-spawn.jpg](../../references/t-221-pigeon-map/map-open-at-spawn.jpg)
  (all three parks named + shaded, tier-1 names, marker at spawn),
  [docs/references/t-221-pigeon-map/map-open-ada-hayden.jpg](../../references/t-221-pigeon-map/map-open-ada-hayden.jpg)
  (the marker at the far north edge over Ada Hayden, arrow south),
  [docs/references/t-221-pigeon-map/map-marker-heading-before-turn.jpg](../../references/t-221-pigeon-map/map-marker-heading-before-turn.jpg)
  +
  [docs/references/t-221-pigeon-map/map-marker-heading-after-right-turn.jpg](../../references/t-221-pigeon-map/map-marker-heading-after-right-turn.jpg)
  (same spot, the arrow turning right — the round-1 defect's visual counter-proof),
  and
  [docs/references/t-221-pigeon-map/touch-preview-map-closed.jpg](../../references/t-221-pigeon-map/touch-preview-map-closed.jpg)
  /
  [docs/references/t-221-pigeon-map/touch-preview-map-open.jpg](../../references/t-221-pigeon-map/touch-preview-map-open.jpg)
  (PIGEON_TOUCH=1: the Map button on the Pause row).

## Risks

- **Label legibility at 13 m per pixel** — tier-1 only, and the owner judges it on
  screen; a zoomed window on the pigeon is the fallback.
- **Scope creep into a minimap or quest markers** — the What section's "nothing else"
  is the line to hold.
- **Touch layout** — the HUD column is already anchored for the safe area; the MAP
  button joins the Pause button's row.
