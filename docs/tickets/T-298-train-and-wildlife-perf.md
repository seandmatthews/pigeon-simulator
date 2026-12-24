# T-298 — Train & wildlife CPU/draw-call trims (`AmesTrain`, `Swan`, `Butterfly`)

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 3 · **Risk (1-5):** 1
- **Depends on:** T-185, T-194, T-204, T-263
- **Refs:** `scripts/ames_train.gd` (`_apply_state`, `_seek`, `_out_of_range`), `scripts/swan.gd`, `scripts/butterfly.gd`, `scripts/butterfly_swarm.gd`, `scripts/mesh_kit.gd`, `scripts/ames_world.gd`.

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

- [x] `AmesTrain._apply_state()` allocates zero Dictionaries per tick and walks `_seg_lens` monotonically instead of 32 linear scans from index 0
- [x] `AmesTrain` `Consist` has bounded shadow/visibility cost (does not cast shadow map draws from across the map) — per-tick `custom_aabb` follows the consist (~222×12×111 m instead of the 5 km route), `_node` hides and skips uploads past camera range (1,300 m mobile / 2,600 m desktop), and shadows are off on mobile
- [x] `Swan` and `Butterfly` share meshes/materials, reduce combined draw calls by **≥ 60%**, carry `visibility_range_end`, and skip animation updates when far from the player — **70 → 9 draw calls (-87%)**: 6 for two swans (1 shared material, 3 shared meshes) + 3 `MultiMeshInstance3D`s for eight butterflies (`ButterflySwarm`, 1 shared material); camera distance gating skips poses past 2× draw horizon (never headless)
- [x] All rail/train, Lake LaVerne swan, and Reiman Gardens butterfly Gate 1b scenarios pass unchanged — `laverne_swans_present`, `rail_dressing_pins`, `reiman_gardens_dims`, and new `wildlife_train_trims` all pass
- [x] Gate 1 + Gate 1b + Gate 2 green on the basement box — `box.py gate ames/campaign` (`e36fe00`): GATE1 PASS, GATE1B PASS checks=211 (210 + `wildlife_train_trims`), GATE2 PASS ok=true fps=58 floor=30

## Verification

Run Gate 1 + Gate 1b (`tests/sim_test.tscn`) + Gate 2 (`tests/autoplay.tscn`) via `python tests/tools/box.py godot`.

## Record (2026-12-24)

**Shared primitive baker (`scripts/mesh_kit.gd`).** `MeshKit.bake(parts, roughness)` merges primitive meshes into one vertex-coloured `ArrayMesh` surface (converting authored sRGB colours to linear and transforming normals by the inverse-transpose basis) and shares one `StandardMaterial3D` per roughness value.

**`AmesTrain` (`scripts/ames_train.gd`).** Precomputes cumulative route lengths (`PackedFloat64Array`), segment unit directions (`PackedVector3Array`), and tail-to-nose part order (`_arc_order`). `_seek(s)` walks forward monotonically into `_pt`/`_dir` with zero `Dictionary` allocations. `_apply_state()` hides `_node` and skips MultiMesh uploads when the camera is past `UPLOAD_RANGE_MOBILE` (1,300 m) / `UPLOAD_RANGE_DESKTOP` (2,600 m), updates `_mm.custom_aabb` to tightly hug the active consist each anchored tick, and disables shadows on mobile.

**`Swan` (`scripts/swan.gd`).** Ten static body primitives (hull, tail, bill, knob, 5 neck beads, head) bake into one shared `_body_mesh`, and each wing shell bakes into one shared mesh on the existing live `wing_l`/`wing_r` pivots — **22 → 6 draw calls**, one shared material, `visibility_range_end` 220 m mobile / 350 m desktop, pose skipped past 2× range.

**`Butterfly` + `ButterflySwarm` (`scripts/butterfly.gd`, `scripts/butterfly_swarm.gd`, `scripts/ames_world.gd`).** Keeps the 8 `Butterfly` nodes under `ReimanButterflies` with zero physics bodies, writing transforms into 3 shared `MultiMeshInstance3D`s (`Bodies`, `WingsL`, `WingsR`) under `ReimanButterflyMeshes` — **48 → 3 draw calls**, 24 → 1 material, `visibility_range_end` 80 m mobile / 120 m desktop, pose skipped past 2× range.

**Gate 1b row (`wildlife_train_trims`):**
- 853 train route seeks across the traversal match the old linear walk with **0 misses**; mid-traverse cull box measures `[221.8, 12.0, 111.2] m` centred on the consist.
- Swans = 6 draws sharing 3 meshes and 1 material (baked body spans within 4 mm SphereMesh chord offset of the 10-primitive union); butterflies = 3 MultiMesh draws sharing 1 material; total **9 draws** (down from 70, **-87%**).

**Not measured:** per-frame GPU/CPU milliseconds in isolation on mobile hardware; Gate 3 visual spot-check of baked swans/butterflies.
