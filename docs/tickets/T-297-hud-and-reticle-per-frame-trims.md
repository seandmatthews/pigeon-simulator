# T-297 — Per-frame HUD & aiming trims (`bread_pointer`, `living_tourists`, `PoopReticle`)

- **Status:** proposed · **Category:** code-optimization · **Value (1-5):** 3 · **Risk (1-5):** 1
- **Depends on:** T-055, T-060, T-105
- **Refs:** `scripts/main.gd` (`_aim_bread_pointer`, `_update_hint`, `_tourist_ahead_within`), `scripts/tourist_spawner.gd` (`living_tourists`), `scripts/poop_reticle.gd` (`_march`).

## Why

Three small per-frame churn sites slipped past T-055 / T-075 and add steady CPU/GC work on mobile WASM:

1. **`Main._aim_bread_pointer()` ([main.gd:819](../../scripts/main.gd)):** assigns `bread_pointer.text = "%s %d m" % [what, roundi(distance)]` on **every rendered frame (60 Hz)** with no changed-value guard. In Godot 4, assigning `Label.text` triggers TextServer/HarfBuzz re-shaping even when the rounded metre string is unchanged.
2. **`Main._tourist_ahead_within()` ([main.gd:897](../../scripts/main.gd)) + `TouristSpawner.living_tourists()` ([tourist_spawner.gd:41-43](../../scripts/tourist_spawner.gd)):** until `Game.tourist_hits > 0`, `_update_hint()` calls `living_tourists()` every rendered frame, which allocates a new array via `.filter(closure)` (calling a GDScript lambda per tourist) AND allocates a second array via `.duplicate()` (~120 array allocations/sec at run start).
3. **`PoopReticle._march()` ([poop_reticle.gd:178-199](../../scripts/poop_reticle.gd)):** marches up to `_max_lifetime = 12.0 s` in `0.1 s` steps — up to **120 sequential `intersect_ray()` calls inside a single physics tick** (15–30×/sec) when flying high or aiming past the city edge, even after the arc has dropped well below the `y = 0` ground plate.

## What

1. Cache the last `(what, rounded_m)` (or string) in `Main` and write `bread_pointer.text` only when it actually changes.
2. Add a zero-allocation check (e.g. `TouristSpawner.has_living_ahead(origin, flat_fwd, range_m)` or direct iteration over `_tourists` with `is_instance_valid()` without `.filter()` + `.duplicate()`, plus `length_squared() <= range_m * range_m`) for `_tourist_ahead_within()`, keeping `living_tourists()` intact for tests/autoplay.
3. In `PoopReticle._march()`:
   - Stop marching early once `p_from.y < -1.0 and p_next.y < -1.0` (ground plate sits at `y = 0`, no world surface exists below `-1 m`).
   - Optionally widen the live step slightly after `t > 3.0 s` (keeping frozen mode and close-range live precision exact).

## Acceptance criteria

- [ ] `bread_pointer.text` is only written when the formatted label string changes
- [ ] `_update_hint()` / `_tourist_ahead_within()` allocates zero arrays per frame
- [ ] `PoopReticle._march()` exits early once below the world floor (`y < -1.0`), capping worst-case raycasts per tick while preserving exact reticle aim & tell behavior
- [ ] Gate 1 + Gate 1b + Gate 2 green on the basement box (including all reticle, coach-hint, and bread-pointer scenarios)

## Verification

Run Gate 1 + Gate 1b (`tests/sim_test.tscn`) + Gate 2 (`tests/autoplay.tscn`) via `python tests/tools/box.py godot`.
