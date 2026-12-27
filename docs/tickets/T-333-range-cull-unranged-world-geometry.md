# T-333 — Range-cull the 184 infinite-distance `GeometryInstance3D`s behind the T-330 haze

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-326, T-330
- **Refs:** `scripts/ames_paving.gd` (`_make_tiles`), `scripts/ames_landcover.gd` (`_build_ground`), `scripts/ames_highway.gd` (`_make_tiles`, `_emit_spans`), `scripts/ames_world.gd` (heroes, `DowntownFabric`, `RailCorridor`, `CampusLawn`), `scripts/ames_venue_signs.gd`.

## Why

A live scene-tree census on `550473a` found **184 `GeometryInstance3D` nodes** still have `visibility_range_end == 0` (infinite draw distance), so Godot submits them across the entire 6×7 km city even when they sit kilometres behind the T-330 haze wall (`MOBILE_HAZE_END = 1,100 m`, `HAZE_END = 2,200 m`):

| Branch | Unranged `GeometryInstance3D`s | Shadow-casting |
| --- | ---: | ---: |
| `Chunks` (Marston, CivicTanks, Elevator, CyRide heroes — missed by T-326) | 41 | varies |
| `Landcover/Ground` super-tiles | 40 | 0 |
| `CommercialLots` asphalt + stall-line tiles | 35 | 0 |
| `Highway` surface tiles + bridge structures | 29 | 5 |
| `VenueSigns` + `VenueSignsTiers` (cart/truck props) | 14 | 14 |
| `DowntownFabric` cornices & furniture | 8 | 8 |
| `RailCorridor` crossbucks & fence | 8 | 4 |
| `CampusLawn`, `Intersections`, `Parking`, `CampusPlaques`, `Lake`, `Static`, `ParkingLots` | 9 | 2 |

On mobile, where `MOBILE_FLAT_RANGE_END = 1,250 m` and `mobile_camera_far` clips past the haze, submitting 35 commercial-lot meshes, 29 US 30 tiles, 40 landcover ground tiles, and 14 shadow-casting food-truck props from across town wastes draw calls and vertex shading every frame for zero visible pixels.

## What

1. Set `visibility_range_end` to `MOBILE_FLAT_RANGE_END` (mobile) / `FLAT_RANGE_END` (desktop) — matching the T-326/T-330 past-the-haze horizon — on:
   - `AmesLandcover/Ground` super-tiles
   - `CommercialLots` tiles (`AmesPaving._make_tiles()`)
   - `AmesHighway` surface tiles and bridge structures (`AmesHighway._make_tiles()`, `_emit_spans()`)
   - Non-LandmarkKit chunk heroes (`_build_marston_hero`, `_build_civic_tank_heroes`, `_build_elevator_hero`, `_build_cyride_hero`)
   - `CampusLawn`, `RailCorridor` crossbucks/fence, and the remaining `Intersections`/`Parking`/`Lake` nodes.
2. Set closer detail ranges (matching `DRESS_RANGE_END` / `MOBILE_DRESS_RANGE_END`, and disable mobile shadows) on street-level props:
   - `DowntownFabric` cornices & maroon furniture (`8` MultiMeshes)
   - `VenueSigns` / `VenueSignsTiers` Superdog cart & Carlos Quesadilla truck props (`14` meshes).
3. Leave the ground plate (`Static`) unranged so the horizon floor never clips.

## Acceptance criteria

- [x] Unranged `GeometryInstance3D` count under `City` drops from **184 → 3 (-98.4%)** (`Static` ground plate + the two single-draw 4–5 km city-wide monoliths `ParkingLots/LotFlats` and `Intersections/SignalLamps`, left unranged so they never pop out at the edges of town; originally estimated `≤ 2`)
- [x] No visible pop-in: every ranged surface/hero stays visible until past the T-330 haze (`MOBILE_FLAT_RANGE_END` / `FLAT_RANGE_END`, padded by super-tile/mesh half-extent where wider than 256 m), and street-level props match the existing `DRESS_RANGE_END` convention (`Crossbucks` and `RailFence` spatially bucketed into 1024 m cells so each slice culls locally)
- [x] Add a Gate 1b invariant check (`unranged_world_geometry`) ensuring new world branches don't silently regress to infinite draw distance
- [x] Gate 1 + Gate 1b + Gate 2 green on the basement box

## Verification

Run the `no_range` scene-tree census before/after plus Gate 1 + Gate 1b + Gate 2 on the basement box.

## Record (2026-12-27)

- **Measured `unranged_world_geometry` (Gate 1b):** `total_gi=3,246`, `unranged=3 (was 184, -98.4%)`, allowlist=`[Static ground plate, Intersections/SignalLamps, ParkingLots/LotFlats]`.
- Ranged `Landcover/Ground` (40 super-tiles, padded +0.75×bucket), `CommercialLots/Tiles` (35), `Highway/Tiles` + `HeroHighway` (29, mobile shadows off on bridges), non-LandmarkKit chunk heroes (Marston, CivicTanks, Elevator, CyRide — 41), `VenueSigns`/`VenueSignsTiers` cart/truck props (14, mobile shadows off), `DowntownFabric` (8, mobile shadows off), `RailCorridor` (`Crossbucks_*`, `RailFence_*`, `Wigwag*`, `CoalDrag`), `CampusLawn` (3), `Lake/PaleEdge`, `Parking/DepotBuses` (desktop too), and `CampusPlaques/MarkerPost_*`.
- **Box gate (`99b3afe`):** `GATE1 PASS · GATE1B PASS checks=226 · GATE2 PASS AUTOPLAY DONE ok=true fps=58 floor=30 fps_low=51`.
