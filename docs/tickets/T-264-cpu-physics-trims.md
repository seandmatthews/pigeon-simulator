# T-264 — CPU & physics trims: far-car physics LOD, crosswalk scan gate, blinker dirty-check & player ray cache

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 5 · **Risk (1-5):** 2
- **Depends on:** T-178, T-179, T-215, T-254
- **Refs:** 2026-12-23 performance re-review — after `6e0ebbd` cut tourist/elder/animation CPU, `Car` physics is 65% of remaining CPU (`1.84 ms/f` of `2.82 ms/f` desktop).

## Why

1. The 14 moving cars run 60 Hz `CharacterBody3D.move_and_slide()` at all distances, accounting for `1.84 ms/f` on desktop (~6–8 ms/f on mobile WASM).
2. `Car._drive()` calls `_crosswalk_blocked()` at 10 Hz even when the car is mid-block far from its next stop line, sweeping all ~31 `traffic.watched` bodies × 4 oriented bands even though `_protocol_speed()` only reads `_cached_crosswalk_blocked` when `entry.registered` or `entry.committed`.
3. `Car._apply_blinker_meshes()` writes `.visible` on 4 `MeshInstance3D` nodes every physics tick (56 writes/tick) even when lamp state has not changed.
4. `Car._seat_blinkers()` brute-force scans every triangle of `car_paint.res` × 4 corners inside every car's `_ready()` (26× at boot plus every churn recycle).
5. `Player._move_substepped()` allocates a new `PhysicsRayQueryParameters3D` and `[get_rid()]` array 60 times per second while airborne.

## What

1. **Far-car physics LOD (`scripts/car.gd`)**: when a moving car has a `player` reference, is beyond `110 m` (desktop) / `75 m` (mobile) horizontally, is not passing, and is clear of nearby blockers (`_cached_blocker_dist == INF`), throttle `move_and_slide()` to every 3rd tick (20 Hz) and advance position kinematically on skipped ticks (keeping off-world guard, stop protocol, and exact route speed intact). Near cars and bare-rig tests (`player == null`) stay 100% 60 Hz `move_and_slide()`.
2. **Crosswalk scan gate**: only run `_crosswalk_blocked(entry)` on scan ticks when `not entry.is_empty() and (entry.registered or entry.committed)` (otherwise cache `false`).
3. **Blinker dirty-check**: track `_last_blink_left` / `_last_blink_right` booleans and only write `.visible` when a side changes.
4. **Static blinker seat cache**: cache the 4 derived `Vector3` seat positions in a `static var _blinker_seats_cache: Dictionary` keyed by `mesh.get_rid()`.
5. **Player ray cache (`scripts/player.gd`)**: pre-allocate `_substep_ray := PhysicsRayQueryParameters3D.new()` once in `_ready()` and update `.from`/`.to`/`.collision_mask` in place.

## Acceptance criteria

- [ ] `Car` CPU time drops measurably in `density_cpu_budget` while all traffic calm, intersection, blinker, fell-out, and parking Gate 1b rows remain green
- [ ] `_seat_blinkers()` computes mesh triangle distances once per unique mesh RID
- [ ] `Player._move_substepped()` performs zero per-tick `PhysicsRayQueryParameters3D` allocations
- [ ] Full Gate 1 + Gate 1b + Gate 2 green on the basement box

## Record (2026-12-23)

- Landed far-car physics LOD (`FAR_LOD_DIST = 110 m` desktop / `75 m` mobile, 20 Hz `move_and_slide` + kinematic integration when unobstructed), crosswalk scan gating (`registered`/`committed`/within `25 m` + immediate refresh at registration), blinker dirty-check, static `_blinker_seats_cache`, and `Player._substep_ray` pre-allocation.
- Measured on the basement box: `density_cpu_budget` median dropped to **473.2 ms** per 100 physics frames (vs. 750 ms budget); Gate 1b **204 PASS / 0 FAIL / 0 SCRIPT ERROR**; Gate 2 **ok=true, fps=58**, `fell_outs=0`.
