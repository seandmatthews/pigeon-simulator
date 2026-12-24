# T-296 — BreadSpawner 5-second top-up stall & BreadCrumb overlap/animation trims

- **Status:** proposed · **Category:** code-optimization · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-005, T-176
- **Refs:** `scripts/bread_spawner.gd` (`_top_up`, `_free_class_indices`, `_populate`), `scripts/bread_crumb.gd` (`_physics_process`).

## Why

Two unnecessary hot loops run continuously during every flight:

1. **`BreadSpawner._top_up()` ([bread_spawner.gd:234-340](../../scripts/bread_spawner.gd)):** every 5 seconds (`respawn_interval`), `_top_up()` loops over all 3 `FILL_ORDER` classes and calls `_free_class_indices(kind)`, which scans all **31,582** `city.bread_spots` **three times (~95,000 iterations)** and allocates 3 temporary `Array[int]`s (up to ~22,500 ints) — **even when `_fleet_deficit() == 0` and no crumb was eaten**. That creates a periodic 5-second CPU/GC hiccup on mobile WASM.
2. **`BreadCrumb._physics_process()` ([bread_crumb.gd:32-42](../../scripts/bread_crumb.gd)):** all ~40 live crumbs call `get_overlapping_bodies()` at **60 Hz** (~2,400 physics overlap queries and `Array[Node3D]` allocations per second) even while the pigeon is airborne or 500 m away, and write `_mesh.rotation.y` + `_mesh.position.y` at 60 Hz regardless of distance.

## What

1. In `BreadSpawner`:
   - Early-return at the top of `_top_up()` when `_fleet_deficit() <= 0`.
   - Pre-partition `city.bread_spots` indices by `BreadKind` once in `_populate()` (or only scan the specific class that actually has a deficit) so a refill never scans unrelated classes.
2. In `BreadCrumb`:
   - Replace per-tick `get_overlapping_bodies()` polling with `body_entered` / `body_exited` signal tracking (`_overlapping_player: Player`), checking `is_grounded` only while the player is actually inside the crumb's eat radius.
   - Skip (or throttle / move to a shader) the cosmetic spin/bob when the crumb is far from the camera/player, or disable `_physics_process` when no player is overlapping and drive spin/bob cleanly without 40× 60 Hz physics ticks.

## Acceptance criteria

- [ ] `BreadSpawner._top_up()` does zero spot-array scans when `_fleet_deficit() == 0`, and only inspects the deficit class's pre-partitioned indices when refilling
- [ ] `BreadCrumb` no longer calls `get_overlapping_bodies()` every physics tick while idle/airborne; land-and-peck eating still triggers immediately on grounded contact (and never while airborne or skidding)
- [ ] Add a Gate 1b regression test (or extend existing bread tests) verifying grounded eat, airborne non-eat, and top-up refill after eating
- [ ] Gate 1 + Gate 1b + Gate 2 green on the basement box

## Verification

Run Gate 1 + Gate 1b (`tests/sim_test.tscn`) + Gate 2 (`tests/autoplay.tscn`) via `python tests/tools/box.py godot`.
