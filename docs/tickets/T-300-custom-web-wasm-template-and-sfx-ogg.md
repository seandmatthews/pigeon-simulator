# T-300 — Custom trimmed Godot 4.7 Web WASM template & `.wav`→`.ogg` SFX diet

- **Status:** proposed · **Category:** platform · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-269, T-274
- **Refs:** `export_presets.cfg`, `scripts/sfx.gd` (`SOUNDS`), `assets/generated/*.wav`, `tools/deploy-web.sh`, `T-223`, `T-274`.

## Why

1. **Stock 39.5 MB `index.wasm` (10.04 MB zstd):** `export_presets.cfg` uses Godot's full stock Web release template (`custom_template/release=""`), which compiles in 2D physics, Navigation2D/3D, XR/OpenXR, WebRTC, advanced ICU/HarfBuzz text-shaping tables, and other modules Pigeon Simulator does not use. Even though Caddy `zstd` compression brought first load under T-274's 15 MiB wire budget (~13.5 MB), the browser still decompresses, compiles, and holds the full **39.5 MB WASM module** in RAM — a major contributor to slow mobile startup and iOS Safari OOM tab reloads.
2. **Uncompressed `.wav` SFX ([sfx.gd:58-115](../../scripts/sfx.gd)):** 7 generated sound effects (`coo_idle`, `coo_waddle`, `coo_smug`, `splat_2`, `splat_3`, `stinger_win`, `stinger_lose`) are stored as `.wav` rather than `.ogg` (unlike the other 9 sounds) and preloaded at boot via `const SOUNDS`.

## What

1. **Custom Web release template (built on the basement box with Emscripten):**
   - Check in a reproducible `custom.py` build-options file (e.g. `tools/web-template/custom.py`) disabling unused modules (`physics_2d=no`, `navigation_2d=no`, `navigation_3d=no`, `xr=no`, `openxr=no`, `module_text_server_adv_enabled=no`, `module_text_server_fb_enabled=yes`, `lto=full`, `optimize=size`, etc. — verify every disabled flag against actual project usage).
   - Build the Godot 4.7.2 Web release template on the basement box and wire `custom_template/release` (or CI/deploy build step) without committing multi-megabyte compiled binaries to git.
2. **SFX `.wav` → `.ogg` conversion:**
   - Convert the 7 generated `.wav` files in `assets/generated/` to Ogg Vorbis (`.ogg`), update `scripts/sfx.gd` `SOUNDS` preloads and `assets/CREDITS.md` if filenames are listed, and re-import on the box.
   - Verify `Sfx.played_counts`, bus routing, and stream validity via Gate 1b (per the sound rule, never making the game audible).

## Acceptance criteria

- [ ] Reproducible Godot 4.7.2 Web custom-template config checked in under `tools/` and built cleanly on the basement box
- [ ] `index.wasm` raw and `zstd` sizes reduced by **≥ 25%** (before/after bytes recorded here) with `SharedArrayBuffer` count = `0`
- [ ] The 7 generated `.wav` SFX converted to `.ogg`, `scripts/sfx.gd` updated, old `.wav`/`.import` files removed, and `index.pck` delta recorded
- [ ] Gate 1 + Gate 1b + Gate 2 green on the basement box, plus live browser smoke test on `/pigeon-simulator/testing/`

## Verification

Export Web build with the custom template on the basement box, measure `index.wasm` and `index.pck` raw + `zstd` sizes, run Gate 1 + Gate 1b + Gate 2, and verify the testing deploy loads cleanly in mobile/desktop browsers.
