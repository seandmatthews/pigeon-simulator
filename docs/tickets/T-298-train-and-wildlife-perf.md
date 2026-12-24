# T-298 — Train & wildlife CPU/draw-call trims (`AmesTrain`, `Swan`, `Butterfly`)

- **Status:** proposed · **Category:** code-optimization · **Value (1-5):** 3 · **Risk (1-5):** 1
- **Depends on:** T-185, T-194, T-204, T-263
- **Refs:** `scripts/ames_train.gd` (`_apply_state`, `_point_at`), `scripts/swan.gd`, `scripts/butterfly.gd`.

## Why

Three ambient world entities spend disproportionate CPU and draw calls even when the pigeon is kilometres away:

1. **`AmesTrain` ([ames_train.gd:153-186](../../scripts/ames_train.gd)):** during its ~2-minute traversal, `_apply_state()` calls `_point_at(arc)` 32 times per physics tick — linearly scanning `_seg_lens` from segment 0 every time and allocating 32 `Dictionary`s per tick (**1,920 Dictionary allocs/sec**) — and uploads 32 `MultiMesh` transforms at 60 Hz even when the player is 4 km away. Its `Consist` `MultiMeshInstance3D` also has `cast_shadow = ON`, no `visibility_range_end`, and a 5 km `custom_aabb`, keeping it in the shadow pass from anywhere on the map.
2. **`Swan` (2×) ([swan.gd](../../scripts/swan.gd)):** each swan constructs 11 separate `SphereMesh` `MeshInstance3D` nodes (**22 draw calls** for 2 tiny swans on Lake LaVerne) and runs 2 binary searches + 4 node transform updates at 60 Hz from anywhere in Ames.
3. **`Butterfly` (8×) ([butterfly.gd](../../scripts/butterfly.gd)):** each butterfly creates 6 separate `MeshInstance3D`s + 3 new `StandardMaterial3D`s (**48 draw calls + 24 unique materials** for 8 tiny 10 cm butterflies in Reiman Gardens) and runs 60 Hz `_process` trig/transforms at any distance with no `visibility_range_end`.

## What

1. **`AmesTrain`:**
   - Replace `_point_at(arc)`'s linear scan + `Dictionary` return with a monotonic segment cursor (all 32 cars are ordered along `arc`, so one forward/backward walk covers the whole consist with zero allocations) returning transforms directly.
   - Skip `MultiMesh` transform uploads when the camera/player is well beyond visibility range (still advancing the deterministic `_timer` / `_head_arc` state so train schedule/position stays exact when you fly in, and updating once when entering range or queried by tests).
   - Set `cast_shadow = SHADOW_CASTING_SETTING_OFF` on mobile (or add sensible `visibility_range_end` so it never casts shadows from 4 km away).
2. **`Swan` & `Butterfly`:**
   - Share static meshes/materials across instances (or merge static body parts into a single `ArrayMesh` per swan/butterfly so wings remain animated while cutting ~70 draw calls down to a handful).
   - Add `visibility_range_end` (~250 m for swans, ~80 m for butterflies) and pause/skip per-frame animation when the player is far beyond visibility range.

## Acceptance criteria

- [ ] `AmesTrain._apply_state()` allocates zero Dictionaries per tick and walks `_seg_lens` monotonically instead of 32 linear scans from index 0
- [ ] `AmesTrain` `Consist` has bounded shadow/visibility cost (does not cast shadow map draws from across the map)
- [ ] `Swan` and `Butterfly` share meshes/materials, reduce combined draw calls by **≥ 60%**, carry `visibility_range_end`, and skip animation updates when far from the player
- [ ] All rail/train, Lake LaVerne swan, and Reiman Gardens butterfly Gate 1b scenarios pass unchanged
- [ ] Gate 1 + Gate 1b + Gate 2 green on the basement box

## Verification

Run Gate 1 + Gate 1b (`tests/sim_test.tscn`) + Gate 2 (`tests/autoplay.tscn`) via `python tests/tools/box.py godot`.
