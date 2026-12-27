# T-336 — Citizen `PeopleRig` mesh/material sharing & signal-driven `Area3D` checks (`Tourist`, `Elder`)

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 3 · **Risk (1-5):** 1
- **Depends on:** T-267, T-296
- **Refs:** `scripts/people_rig.gd` (`hair_cap_mesh`, `HAIR_CAP_RADIAL_SEGMENTS`, `HAIR_CAP_RINGS`), `scripts/tourist.gd` (`_ready`, `_check_buzz`), `scripts/elder.gd` (`_ready`, `_pigeon_present`), `T-281`.

## Why

Three small per-citizen inefficiencies scale linearly with crowd size (and will multiply if T-281 increases nearby citizen density):

1. **Per-citizen 576-tri generated hair/cap mesh ([people_rig.gd:104-105](../../scripts/people_rig.gd), [tourist.gd:147](../../scripts/tourist.gd), [elder.gd:199](../../scripts/elder.gd)):** every `Tourist` and `Elder` generates a brand-new `ArrayMesh` via `PeopleRig.hair_cap_mesh()` at `24 × 12` (**576 triangles** for a tiny 20 cm skull cap — nearly 20% of the entire decimated character rig!) instead of caching one shared mesh per material at `12 × 6` (**144 triangles**, 4× fewer vertices).
2. **60 Hz `Area3D.get_overlapping_bodies()` polling on nearby citizens ([tourist.gd:344](../../scripts/tourist.gd), [elder.gd:272](../../scripts/elder.gd)):** every `Tourist` within 90–140 m calls `_buzz_zone.get_overlapping_bodies()` every physics tick (`_check_buzz()`), and every `Elder` within 90–140 m calls `_zone.get_overlapping_bodies()` every physics tick (`_pigeon_present()`), allocating an `Array[Node3D]` per citizen per tick — the exact polling pattern T-296 replaced with `body_entered`/`body_exited` signals on `BreadCrumb`.
3. **Unshared per-tourist materials ([tourist.gd:154-179](../../scripts/tourist.gd)):** `Tourist._ready()` duplicates 1–2 `StandardMaterial3D` instances per tourist even though civilian shirts draw from a fixed 8-color `SHIRT_PALETTE`, visitors/superfans share 3 fixed colors, and panic is a binary swap to one shared `PANIC_TINT` material.

## What

1. Cache `PeopleRig.hair_cap_mesh()` statically by `(aabb, base_drop, material)` and reduce dome tessellation to `12 × 6` (keeping the exact T-164 dome-cap fit & height invariants).
2. Replace `get_overlapping_bodies()` polling in `Tourist._check_buzz()` and `Elder._pigeon_present()` with `body_entered`/`body_exited` signal tracking (`_buzz_player: Player` / `_present_player: Player`), doing zero physics overlap array allocations while the pigeon is outside the zone.
3. Share static `StandardMaterial3D` instances by color in `Tourist` (and `Elder`) — swapping `_body_mesh.material_override` between the shared calm material and one shared `PANIC_TINT` material on panic instead of duplicating materials per citizen.

## Acceptance criteria

- [x] `PeopleRig.hair_cap_mesh()` caches shared `ArrayMesh`es and reduces cap triangle count by **≥ 70%** (`624 → 168 tris`, **-73.1%**) while passing `hair_caps_round_the_skull` unchanged
- [x] `Tourist` and `Elder` no longer call `get_overlapping_bodies()` every physics tick (`body_entered`/`body_exited` signals track `_buzz_player` / `_present_player`); buzz flinching and elder trust/share triggers pass all existing Gate 1b scenarios unchanged
- [x] `Tourist` and `Elder` share class/palette materials instead of duplicating `StandardMaterial3D` per instance, with panic flush still working identically (isolated material swap verified in `citizen_rig_sharing_and_signals`)
- [x] Gate 1 + Gate 1b + Gate 2 green on the basement box

## Verification

Run Gate 1 + Gate 1b (including `hair_caps_round_the_skull`, tourist buzz/panic, and elder trust/share scenarios) + Gate 2 on the basement box.

## Record (2026-12-27)

- **`PeopleRig.hair_cap_mesh()`:** `HAIR_CAP_RADIAL_SEGMENTS` `24 → 12`, `HAIR_CAP_RINGS` `12 → 6`, reducing cap mesh triangles from **624 → 168 (-73.1%)** and caching shared `ArrayMesh`es by `(radius, base_drop, material)`.
- **`Tourist` & `Elder`:** replaced 60 Hz `get_overlapping_bodies()` polling in `_check_buzz()` and `_pigeon_present()` with `body_entered`/`body_exited` signal tracking, and cached `StandardMaterial3D` instances by `(base, color)` (swapping `_body_mesh.material_override` to the shared `PANIC_TINT` material on panic without mutating shared calm materials).
- **Gate 1b (`citizen_rig_sharing_and_signals`):** `cap_tris=168 (was 624, -73.1%) shared_cap=true shared_mat=true signals=true`.
- **Box gate (`113ddf3`):** `GATE1 PASS · GATE1B PASS checks=228 · GATE2 PASS AUTOPLAY DONE ok=true fps=58 floor=30 fps_low=51`.
