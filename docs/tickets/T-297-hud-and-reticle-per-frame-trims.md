# T-297 — Per-frame HUD & aiming trims (`bread_pointer`, `living_tourists`, `PoopReticle`)

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 3 · **Risk (1-5):** 1
- **Depends on:** T-055, T-060, T-105
- **Refs:** `scripts/main.gd` (`_aim_bread_pointer`, `_tourist_ahead_within`), `scripts/tourist_spawner.gd` (`any_living_ahead`), `scripts/poop_reticle.gd` (`_march`, `FLOOR_Y`).

## Why

Three small per-frame churn sites slipped past T-055 / T-075 and add steady CPU/GC work on mobile WASM:

1. **`Main._aim_bread_pointer()`:** assigns `bread_pointer.text = "%s %d m" % [what, roundi(distance)]` on **every rendered frame (60 Hz)** with no changed-value guard. In Godot 4, assigning `Label.text` triggers TextServer/HarfBuzz re-shaping even when the rounded metre string is unchanged.
2. **`Main._tourist_ahead_within()` + `TouristSpawner.living_tourists()`:** until `Game.tourist_hits > 0`, `_update_hint()` calls `living_tourists()` every rendered frame, which allocates a new array via `.filter(closure)` (calling a GDScript lambda per tourist) AND allocates a second array via `.duplicate()` (~120 array allocations/sec at run start).
3. **`PoopReticle._march()`:** marches up to `_max_lifetime = 12.0 s` in `0.1 s` steps — up to **120 sequential `intersect_ray()` calls inside a single physics tick** (15–30×/sec) when flying high or aiming past the city edge, even after the arc has dropped well below the `y = 0` ground plate.

## What

1. Cache the last `(what, rounded_m)` (or string) in `Main` and write `bread_pointer.text` only when it actually changes.
2. Add a zero-allocation check for `_tourist_ahead_within()`, keeping `living_tourists()` intact for tests/autoplay.
3. In `PoopReticle._march()`: stop marching early once `p.y < -1.0` (ground plate sits at `y = 0`, no world surface exists below `-1 m`); optionally widen the live step after `t > 3.0 s`.

## Acceptance criteria

- [x] `bread_pointer.text` is only written when the formatted label string changes
- [x] `_update_hint()` / `_tourist_ahead_within()` allocates zero arrays per frame — one pass over the spawner's own list; `living_tourists()` is intact for tests and autoplay
- [x] `PoopReticle._march()` exits early once below the world floor, capping worst-case rays per tick while preserving exact reticle aim & tell behavior — the pin is the same point a never-stopping march seats; off the world the march casts 55 rays where the old one cast 121
- [x] Gate 1 + Gate 1b + Gate 2 green on the basement box (including all reticle, coach-hint, and bread-pointer scenarios) — `box.py gate 4d85afb`: GATE1 PASS, GATE1B PASS checks=210 (209 + this ticket's row), GATE2 PASS ok=true fps=58 floor=30

## Verification

Run Gate 1 + Gate 1b (`tests/sim_test.tscn`) + Gate 2 (`tests/autoplay.tscn`) via `python tests/tools/box.py godot`.

## Record (2026-12-24)

**The label.** `_aim_bread_pointer` keeps the word and the rounded metres it last showed and writes the label only when either would change. The write cache is tested against the label itself: what it keeps must read back as the label's own text. (The gain is one format-and-compare a frame; whether an identical `Label.text` write re-shapes the line, as the ticket assumed, was not measured.)

**The coach scan.** `TouristSpawner.any_living_ahead(origin, flat_fwd, range_m)` is the old test — range, then the flat dot — in one pass over the spawner's own list: no `filter`, no lambda a tourist, no `duplicate`. `living_tourists()` is untouched for tests and the autoplay. (A splatted tourist is recycled, never freed, so the list holds no dead entries in play.)

**The reticle.** The march stops at the first step that ends below `FLOOR_Y`, and `FLOOR_Y` is **−4, not the ticket's −1**: the ground plate is 4 m thick and its side walls run down to its underside, so an arc that crosses the world seam just under the top could still hit one. Below the underside no world-layer surface exists, and the arc only falls. The optional step-widening was not done — it would move the pin.

**The new Gate 1b row, `hud_reticle_trims`:**
- The label: two aims 3 cm apart read the same text, a move past the next metre and a change of word each rewrite it, and the cache equals the label.
- The scan: at 32 origins and headings round the spawn, `any_living_ahead` answers what the old scan answers verbatim over `living_tourists()` (2 of the 32 read a tourist ahead). And the lesson end to end, through the real slot — which no row had held before: airborne and facing the tourist nearest the spawn, the hint reads `COACH_POOP`; turned round, the plain air hint.
- The march, against a twin of the old one that never stops early: over the bare rig's ground both cast **54 rays and seat the same pin**; off the world the march casts **55** and unpins where the twin casts **121**. The frozen-march, lifecycle and cadence rows pass unchanged.

**Not measured:** milliseconds per frame, here or under WASM.
