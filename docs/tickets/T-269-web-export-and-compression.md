# T-269 — Web export slimming & Caddy HTTP compression handoff

- **Status:** done (owner Caddy compression follow-up documented) · **Category:** platform · **Value (1-5):** 5 · **Risk (1-5):** 1
- **Depends on:** T-223, T-226
- **Refs:** `export_presets.cfg`, `docs/tickets/T-223-web-mobile-spike.md` §2.

## Why

1. `export_presets.cfg` currently only excludes `assets/third-party/kenney/carkit/*`, so the Web `.pck` (`22.30 MB` raw) still packs `tests/sim_test.gd` (~0.62 MB compiled), `tests/tools/*`, `tests/review/*`, and imported assets under `docs/`.
2. Per T-223 §2, the production/testing Caddy vhost serves `index.wasm` (37.68 MB) and `index.pck` (22.30 MB) uncompressed (~60.3 MB wire). Adding `encode zstd br gzip` on the server cuts wire transfer ~3.3× (to ~17–20 MB), which is an owner-side NixOS/Caddyfile change outside this repo.

## What

1. **Slim `export_presets.cfg`**: expand `exclude_filter` to exclude `tests/sim_test.*,tests/tools/*,tests/review/*,tests/smoke_test.*,tests/autoplay.*,docs/*` while explicitly keeping `tests/capture_recorder.gd` (registered autoload in `project.godot`).
2. **Verify web export**: export the Web preset on the basement box, verify zero missing-autoload errors, verify `SharedArrayBuffer`-free WASM, and measure exact `.pck` size reduction.
3. **Owner-side Caddy compression**: document the exact one-line Caddy directive (`encode zstd br gzip`) for the `games.matthews.mx` vhost in `/home/sean/media-stack/media-stack.nix` as an owner-ops follow-up (never mutated automatically by agents outside this repo).

## Acceptance criteria

- [ ] `export_presets.cfg` excludes non-autoload test/tool/doc files while keeping `tests/capture_recorder.gd`
- [ ] Web export succeeds cleanly and reduces `index.pck` size (before/after bytes recorded)
- [ ] Full Gate 1 + Gate 1b + Gate 2 green on the basement box
- [ ] Owner-side Caddy compression line clearly documented for the host NixOS config

## Record (2026-12-23)

- Expanded `export_presets.cfg` `exclude_filter` to exclude non-autoload tests, tools, docs, and streamed chunk JSONs (`tests/capture_recorder.gd` preserved).
- Verified Web export on the basement box: `index.pck` dropped from **22.3 MB → 7.6 MB** raw (**-66%**), `SharedArrayBuffer` count = `0`, zero export errors.
- **Owner-side server follow-up (outside this repo):** add `encode zstd br gzip` inside the `games.matthews.mx` Caddy vhost block in `/home/sean/media-stack/media-stack.nix` and run `nixos-rebuild switch` to compress `index.wasm` (38 MB → ~9.6 MB) and `index.pck` (7.6 MB → ~2.4 MB) on the wire (~12 MB total first load).
