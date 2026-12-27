# T-321 — Streaming hitches on the web (ground-poly grid, double SHA-256, flight mount budget)

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-228, T-272
- **Refs:** `scripts/ames_world.gd` (`STREAM_MOUNT_BUDGET_MS`, `_mount_fetched`, `stream_update_for_pos`, `_process`, `_build_chunk_from_text`), `scripts/ames_chunk_fetcher.gd` (`_on_answer`).

## Why

In web streamed mode (`_records_baked == true`), flying into new chunks hit three avoidable frame stalls:

1. `_build_chunk_from_text()` saved and restored `_ground_polys`, then unconditionally set `_ground_poly_count = -1` — throwing away the 3,131-polygon spatial grid and forcing `_index_ground_polys()` (~5.0 ms native, ~15–20 ms mobile) to rebuild on the very next `ground_height()` call after every streamed chunk mount.
2. `_mount_fetched()` passed `AmesChunkFetcher`-verified text into `_build_chunk_from_text()`, which re-encoded UTF-8 and ran SHA-256 a second time (~1–1.5 ms per large chunk, ~122 ms across all 555 chunks).
3. Flight ticks always mounted up to `STREAM_MOUNTS_PER_FRAME := 2` chunks regardless of cost, allowing two heavy landmark chunks (30 ms+ native each) to stack into a single frame hitch.

## What

1. Saved and restored `_ground_poly_grid` and `_ground_poly_count` alongside `_ground_polys` in `_build_chunk_from_text()`, resetting them to `{}` / `-1` only for the throwaway `_mount_chunk()` call so any `ground_height()` call during mount cannot pollute the saved town grid.
2. Added `already_verified: bool = false` to `_build_chunk_from_text()` and passed `true` ONLY from `_mount_fetched()` (whose items already passed `AmesChunkFetcher._on_answer()` SHA-256 verification). `mount_chunk_from_text_checked()` and local `_build_chunk()` reads continue to verify SHA-256 and reject corrupt chunks.
3. Added `budget_ms: float = -1.0` to `_mount_fetched()` and `stream_update_for_pos()` and passed `STREAM_MOUNT_BUDGET_MS := 6.0` from `_process()` flight ticks: always mounts at least one ready chunk, and mounts a second only if elapsed time stays under 6 ms. Boot (`stream_boot_spawn_chunks`) and explicit `max_mounts` callers (`ames_window_budget`) keep default `budget_ms = -1.0`.

## Acceptance criteria

- [x] Ground-poly spatial grid preserved intact across streamed mounts with baked records (`grid_kept = true`), cutting post-mount `ground_height()` from ~5.0 ms/chunk to ~0.01 ms/chunk.
- [x] Redundant SHA-256 skipped only for `AmesChunkFetcher`-verified payloads; `mount_chunk_from_text_checked()` and local disk reads still reject corrupt chunks (`ames_window_budget` PASS).
- [x] Flight tick mount budget stops at 1 chunk on heavy chunks and still mounts 2 on fast chunks; boot and explicit `max_mounts` callers unchanged (`ames_window_budget` + `streamed_world_matches` PASS).
- [x] Full sim suite (`tests/tools/sim_shards.py`) and rendered `tests/autoplay.tscn` green on the basement box.

## Record (2026-12-26)

**Before vs After (median of 3 headless runs on the basement box, 8-chunk streamed sample including heavy landmark/tree chunks + `ground_height()` after each mount):**

| Metric | Before (`73e297e`) | After (T-321) | Delta |
| --- | ---: | ---: | ---: |
| 8-chunk `mount_total` (verified web path) | 88.14 ms | 80.27 ms | **-7.87 ms (-8.9%)** |
| 8-chunk post-mount `ground_height` total | 40.17 ms | 0.09 ms | **-40.08 ms (-99.8%)** |
| **8-chunk stream + ground total** | **128.31 ms** | **80.36 ms** | **-47.95 ms (-37.4%)** |
| `chunk_8_-5` (largest JSON, 139 KB) mount + gh | 9.32 + 5.23 ms | 7.83 + 0.01 ms | **-6.71 ms (-46.1%)** |
| `chunk_9_-5` (102 KB) mount + gh | 6.30 + 4.96 ms | 4.80 + 0.02 ms | **-6.44 ms (-57.2%)** |
| `chunk_-2_4` (light chunk) mount + gh | 0.52 + 5.07 ms | 0.12 + 0.00 ms | **-5.47 ms (-97.9%)** |
| Flight time budget check | always 2 | 1 heavy / 2 light | halves stacked landmark hitches |
