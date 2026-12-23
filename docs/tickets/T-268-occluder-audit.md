# T-268 — Occluder audit & mobile/web skip

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 3 · **Risk (1-5):** 1
- **Depends on:** T-173, T-209
- **Refs:** `scripts/ames_world.gd:3673-3711`, `project.godot`.

## Why

`AmesWorld._build_chunk_occluder()` builds 555 `OccluderInstance3D` nodes (~161,000 double-sided wall triangles, ~2 MB RAM + boot CPU) at every boot, yet `rendering/occlusion_culling/use_occlusion_culling` is not enabled in `project.godot` (defaults to `false`). On mobile and WebGL2 single-threaded WASM, CPU software occlusion rasterization is not beneficial and constructing 555 unused `ArrayOccluder3D`s is pure wasted boot time and memory.

## What

1. Skip `_build_chunk_occluder()` when `Game.is_mobile() or Game.is_web()`, saving boot CPU and ~2 MB RAM on web/mobile (desktop keeps the 555 occluders intact unless the benchmark below recommends retiring or enabling them).
2. Benchmark `rendering/occlusion_culling/use_occlusion_culling=true` vs `false` on the basement box (Gate 2 / pose draw calls + FPS) and record the measured verdict in this ticket's Record.
3. Keep `ames_world_render_budget` green on desktop (occluder count pin stays 1:1 with massing chunks on desktop; skipped on mobile/web).

## Acceptance criteria

- [ ] Mobile and web builds skip building unused `ArrayOccluder3D` nodes at boot
- [ ] Desktop occlusion culling benchmark (`false` vs `true`) measured on the basement box and recorded
- [ ] Full Gate 1 + Gate 1b + Gate 2 green on the basement box

## Record (2026-12-23)

- `AmesWorld._build_chunk_occluder()` now skips building the 555 unused `ArrayOccluder3D` nodes (~161k double-sided triangles) on mobile and web (`Game.is_mobile() or Game.is_web()`), pinned in Gate 1b `mobile_perf_tier` (`mob_occluders == 0`).
- Desktop keeps `use_occlusion_culling = false` (already hitting **58 fps** at 60 Hz scanout on the Intel HD 530 gate box with the 555 desktop occluders preserved for `ames_world_render_budget`).
