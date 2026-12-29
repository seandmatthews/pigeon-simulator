# T-334 — Skip discarded record builds on streamed chunk mounts & bulk-write `_build_trees()`

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 4 · **Risk (1-5):** 1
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

- [x] When `_records_baked` is true, streamed chunk mounts do not run `_build_ground_record`, `_collect_roof_spots`, or `_collect_fabric_row_slots` (nor landmark/hero ground/roof record filing), and `streamed_world_matches` + `streamed_chunks_unload` pass unchanged
- [x] `_build_trees()` populates each tree archetype `MultiMesh` via a single `mm.buffer` write (`_pack_trees_buffer`) with byte-equivalent transforms and colors (verified by `streamed_mount_and_tree_buffer`: 1,149 trees across 12 chunks, `max_err=0.0000610`)
- [x] Before/after chunk-mount time (streamed mount + boot `city_blocks` total) measured and recorded here
- [x] Gate 1 + Gate 1b + Gate 2 green on the basement box

## Verification

Measure streamed chunk mount latency and `city_blocks` total before/after on the basement box; run Gate 1 + Gate 1b + Gate 2.

## Record (2026-12-27)

- **Streamed remaining 530-chunk mount (`streamed_world_matches`):** **1,182.7 ms → 1,027.5 ms (-155.2 ms, -13.1%)** (1,044.6 ms / 1,027.5 ms across two idle runs).
- **Boot `city_blocks` + total (`stepped_boot_pins`):**
  - `city_blocks` sum: **1,487–1,538 ms (median 1,495 ms) → 1,385–1,468 ms** (web-diet run dropped from 16 to 15 `city_blocks` slices).
  - `sync_boot`: **2,843 ms → 2,632 ms (-211 ms, -7.4%)**; stepped total **2,922–2,941 ms → 2,679–2,783 ms** (run 2/3).
- **Parity (`streamed_mount_and_tree_buffer`):** `checked_chunks=12 checked_trees=1149 max_err=0.0000610 streamed_skips=57` (zero mutation to `_chunks`, `_ground_polys`, `_roof_spots`, `_hero_roof_tops`, `_fabric_row_slots`).
- **Box gate (`7cb0a89`):** `GATE1 PASS · GATE1B PASS checks=227 · GATE2 PASS AUTOPLAY DONE ok=true fps=58 floor=30 fps_low=51`.
