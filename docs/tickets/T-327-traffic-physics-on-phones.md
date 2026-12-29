# T-327 — Traffic is the biggest cost of a physics tick

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 4 · **Risk (1-5):** 3
- **Depends on:** T-264
- **Refs:** performance review by Gemini Neon, 2026-12-26, of `73e297e`; held back from T-320…T-323 for the owner

## Why

A physics tick takes 12.0 ms near traffic and 4.1 ms with the cars off (measured on the box). A phone is slower, so
traffic alone could miss 30 fps there. Settled parked cars still cost about 2.4 ms of it.

## What

1. Let a settled parked car stop its physics tick. Splats, horns and the panic drive must still work.
2. Owner's choice: fewer than 26 moving cars on phones.

## Acceptance criteria

- [x] Physics time near traffic measured before and after, median of 3
- [x] The parked car and traffic scenarios pass unchanged
- [x] The owner has decided the phone's car count

## Verification

`tests/tools/storm_probe.tscn` on the box; the suite.

## Evidence (2026-12-28, `5ee676c`)

- **Owner decision:** keep all **26 moving cars on phones** (parked-car sleep only; `CarSpawner.target_moving = 26` unchanged on mobile).
- **Implementation (`scripts/car.gd`, `scenes/car.tscn`):**
  - `FrontZone` (`Area3D`) has `monitorable = false` in `scenes/car.tscn` (layer is already `0`, nothing monitors it).
  - `Car.mode` setter + `_sync_mode_physics()` disables `FrontZone.monitoring` immediately on `Mode.PARKED` and keeps `_physics_process` active for `PARKED_SETTLE_TICKS = 2` frames so the T-183 `OFF_WORLD_Y` depenetration net still runs after every spawn/re-park, then sets `collision_mask = 0` (preserving `collision_layer = 8` for player, poop, and moving-car collisions/FrontZones) and `set_physics_process(false)`.
  - `on_splatted()` / `honk()` (sync signal + `Sfx.play_at` + `SceneTree` tween) continue to run while sleeping; `park_at()` re-arms the 2-tick settle check and `start_route()` / `mode = Mode.TRAFFIC` restores `FrontZone.monitoring = true`, `collision_mask = 9`, and `set_physics_process(true)`. (Note: `Car` does not have a panic drive — only `Tourist` flees; cars honk and hold/continue.)
- **Box `storm_probe.tscn` (3 runs headless, `STORM_SETTLE=2`, `bf47462` → `5ee676c`):**
  - `control_out` (spawn corridor, 26 moving + 12 parked): `11.4 / 14.7 / 14.2 ms` (median **14.2 ms**) → `13.2 / 12.8 / 13.0 ms` (median **13.0 ms**, **-1.2 ms / -8.5%**).
  - `zone_base` (tailgate zone): `18.2 / 26.7 / 20.5 ms` (median **20.5 ms**) → `19.5 / 16.4 / 19.9 ms` (median **19.5 ms**, **-1.0 ms / -4.9%**).
  - `zone_restored` (settled steady state): `10.0 / 8.4 / 9.0 ms` (median **9.0 ms**, `pairs=152`) → `8.7 / 8.0 / 8.2 ms` (median **8.2 ms**, **-0.8 ms / -8.9%**, `pairs=148`).
- **Tests (`tests/sim_test.gd`):** added `_scenario_parked_cars_sleep` pinning mobile `target_moving == 26`, settled sleep (`is_physics_processing() == false`, `FrontZone.monitoring == false`, `FrontZone.monitorable == false`, `collision_mask == 0`, `collision_layer == 8`), sleeping splat + honk relay + flash, re-park settle/sleep, `OFF_WORLD_Y` `fell_out` firing, and `TRAFFIC` wake-up.
- **Full box gate (`5ee676c`):** `GATE1 PASS · GATE1B PASS checks=230 · GATE2 PASS AUTOPLAY DONE ok=true fps=58 floor=30 fps_low=50`.

