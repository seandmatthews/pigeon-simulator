# T-334 — Skip discarded record builds on streamed chunk mounts & bulk-write `_build_trees()`

- **Status:** proposed · **Category:** code-optimization · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-228, T-321, T-328
- **Refs:** `scripts/ames_world.gd` (`_build_chunk_from_text`, `_mount_chunk`, `_build_trees`).

## Why

Two avoidable CPU spikes still fire on every chunk mount — both during desktop boot and during live Web flight streaming (and T-328 re-mounts):

1. **Discarded record construction on every Web streamed chunk mount ([ames_world.gd:3805-3915](../../scripts/ames_world.gd)):** when `_records_baked` is true (all Web streamed builds), `_build_chunk_from_text()` saves `_chunks`, `_ground_polys`, `_roof_spots`, `_hero_roof_tops`, and `_fabric_row_slots`, swaps in empty collections, calls `_mount_chunk()`, and then **throws all of those temporary collections away**. Inside `_mount_chunk()`, `_build_ground_record(chunk)`, `_collect_roof_spots(chunk)`, and `_collect_fabric_row_slots(chunk)` still execute in full — allocating temporary Dictionaries/Arrays and computing rotated ground footprints for every building in the chunk — only to be immediately discarded!
2. **Per-tree GDScript→C++ FFI loop in `_build_trees()` ([ames_world.gd:4208-4218](../../scripts/ames_world.gd)):** unlike `_massing_multimesh()` and `AmesLandcover._build_clumps()`, which write a single `PackedFloat32Array` to `mm.buffer`, `_build_trees()` still calls `mm.set_instance_transform(k, ...)` and `mm.set_instance_color(k, ...)` twice per tree (~30,000 extra engine calls across the town's ~15,000 trees at boot, plus hundreds per streamed chunk mount).

## What

1. In `_mount_chunk()`: skip `_build_ground_record(chunk)`, `_collect_roof_spots(chunk)`, and `_collect_fabric_row_slots(chunk)` outright whenever `_records_baked` is true (and skip landmark `kit.tops` / `_hero_roof_tops` filing when `_records_baked` is true), removing the save/restore throwaway churn for those fields.
2. In `_build_trees()`: build one 16-float-per-instance `PackedFloat32Array` buffer (`_xf_row` + RGBA) and assign `mm.buffer = buf` in one call per archetype MultiMesh, matching `_massing_multimesh()`.

## Acceptance criteria

- [ ] When `_records_baked` is true, streamed chunk mounts do not run `_build_ground_record`, `_collect_roof_spots`, or `_collect_fabric_row_slots`, and `streamed_world_matches` + T-328 unload/re-mount scenarios pass unchanged
- [ ] `_build_trees()` populates each tree archetype `MultiMesh` via a single `mm.buffer` write with byte-equivalent transforms and colors (verified by a Gate 1b parity check)
- [ ] Before/after chunk-mount time (streamed mount + boot `city_blocks` total) measured and recorded here
- [ ] Gate 1 + Gate 1b + Gate 2 green on the basement box

## Verification

Measure streamed chunk mount latency and `city_blocks` total before/after on the basement box; run Gate 1 + Gate 1b + Gate 2.
