# T-296 — BreadSpawner 5-second top-up stall & BreadCrumb overlap/animation trims

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-005, T-176
- **Refs:** `scripts/bread_spawner.gd` (`_top_up`, `_fill_class`, `_index_spots`, `_free_class_indices`), `scripts/bread_crumb.gd`, T-274 (first web load).

## Why

Two unnecessary hot loops run continuously during every flight:

1. **`BreadSpawner._top_up()`:** every 5 seconds (`respawn_interval`), `_top_up()` loops over all 3 `FILL_ORDER` classes and calls `_free_class_indices(kind)`, which scans all **31,582** `city.bread_spots` **three times (~95,000 iterations)** and allocates 3 temporary `Array[int]`s (up to ~22,500 ints) — **even when `_fleet_deficit() == 0` and no crumb was eaten**. That creates a periodic 5-second CPU/GC hiccup on mobile WASM.
2. **`BreadCrumb._physics_process()`:** all ~40 live crumbs call `get_overlapping_bodies()` at **60 Hz** (~2,400 physics overlap queries and `Array[Node3D]` allocations per second) even while the pigeon is airborne or 500 m away, and write `_mesh.rotation.y` + `_mesh.position.y` at 60 Hz regardless of distance.

## What

1. In `BreadSpawner`:
    - Early-return at the top of `_top_up()` when `_fleet_deficit() <= 0`.
    - Pre-partition `city.bread_spots` indices by `BreadKind` once in `_populate()` (or only scan the specific class that actually has a deficit) so a refill never scans unrelated classes.
2. In `BreadCrumb`:
    - Replace per-tick `get_overlapping_bodies()` polling with `body_entered` / `body_exited` signal tracking (`_overlapping_player: Player`), checking `is_grounded` only while the player is actually inside the crumb's eat radius.
    - Skip (or throttle / move to a shader) the cosmetic spin/bob when the crumb is far from the camera/player, or disable `_physics_process` when no player is overlapping and drive spin/bob cleanly without 40× 60 Hz physics ticks.

## Acceptance criteria

- [x] `BreadSpawner._top_up()` does zero spot-array scans when `_fleet_deficit() == 0`, and only inspects the deficit class's pre-partitioned indices when refilling
- [x] `BreadCrumb` no longer calls `get_overlapping_bodies()` every physics tick while idle/airborne; land-and-peck eating still triggers immediately on grounded contact (and never while airborne or skidding)
- [x] Add a Gate 1b regression test (or extend existing bread tests) verifying grounded eat, airborne non-eat, and top-up refill after eating — `bread_service_trim`
- [x] Gate 1 + Gate 1b + Gate 2 green on the basement box — `box.py gate bd6df64`: GATE1 PASS, GATE1B PASS checks=209 (208 + this ticket's row), GATE2 PASS ok=true fps=58 floor=30

## Verification

Run Gate 1 + Gate 1b (`tests/sim_test.tscn`) + Gate 2 (`tests/autoplay.tscn`) via `python tests/tools/box.py godot`.

## Record (2026-12-24)

**The spawner.** The ticket's count held: with every crumb alive, each five-second tick built three free lists by scanning the whole spot list three times — on today's bake 31,415 spots, 94,245 iterations and three arrays — and spawned nothing. `_top_up()` now returns before it builds anything when the fleet has no deficit (with none, every class's fill is capped to zero, so that pass could never have spawned a crumb). Past that, `_fill_class` asks for its free list only once it knows it has something to fill, and the list is that class's own indices: the spots are partitioned by kind the first time they are read and again if the list's length moves. The populate is untouched in shape — every class's list is still built and shuffled there, because the seeded stream is the spread.

**The crumb.** The area's `body_entered` / `body_exited` signals keep the list of bodies inside the eat radius, and the physics tick runs only while it holds one. The spin and bob moved to render frames (nothing reads them; they should not cost a tick) and stop past the mesh's own 180 m visibility range, where the crumb is not drawn.

**Unchanged, by the rows:** the boot spread `40 = bench 20 + spot 20`, the nearest boot crumb at 20.6 m, `ames_bread_spawner`'s `ate 3 → 37; 3 top-ups → 40`, the bench refill at 25.02 s, `crumb_eaten_grounded_only`.

**The new Gate 1b row, `bread_service_trim`,** counts the work where it is spent (two counters on the spawner: free lists built, indices visited). Five top-ups on a full fleet: **0 lists over 0 indices.** After one ground crumb is eaten, the top-up brings the fleet back to 40 building **one list over 14 indices** — the table class's, the one with a free spot; ground and roof, with no fill, are never read (the supply is 22,546 ground / 14 table / 8,855 roof spots). Then the eat legs on the real city: no crumb ticks with the pigeon kilometres away; a pigeon hovering inside a crumb's radius does not eat it and the crumb's tick is on; the moment it grounds there the crumb is gone, within two ticks. **Red-proof, the lane made old again** (the committed crumb, the new spawner with its two trims removed): `five top-ups on a full fleet built 15 free lists over 157075 indices; the refill built 3 free lists … visited 31415 indices — the whole spot list again; 40 crumbs run a physics tick with the pigeon kilometres away` → FAIL. (The original whole-list scans were costlier still per top-up: three passes over all 31,415 spots, 94,245 iterations.)

**Not measured:** milliseconds. The row counts iterations and ticks, which is what the ticket asked to remove; the "periodic hiccup" as frame time was not profiled here or under WASM.
