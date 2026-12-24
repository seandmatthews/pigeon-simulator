# T-300 — Custom trimmed Godot 4.7 Web WASM template & `.wav`→`.ogg` SFX diet

- **Status:** done (Gate 3 browser/audio check pending) · **Category:** platform · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-269, T-274
- **Refs:** `tools/web-template/custom.py`, `tools/web-template/build_template.sh`, `tools/deploy-web.sh`, `tools/gen_sfx.py`, `scripts/sfx.gd`, `assets/generated/*.ogg`, `assets/CREDITS.md`, `T-223`, `T-274`.

## Why

1. **Stock 39.5 MB `index.wasm` (10.04 MB zstd):** `export_presets.cfg` uses Godot's full stock Web release template (`custom_template/release=""`), which compiles in 2D physics, Navigation2D/3D, XR/OpenXR, WebRTC, advanced ICU/HarfBuzz text-shaping tables, and other modules Pigeon Simulator does not use. Even though Caddy `zstd` compression brought first load under T-274's 15 MiB wire budget (~13.5 MB), the browser still decompresses, compiles, and holds the full **39.5 MB WASM module** in RAM — a major contributor to slow mobile startup and iOS Safari OOM tab reloads.
2. **Uncompressed `.wav` SFX ([sfx.gd:58-115](../../scripts/sfx.gd)):** 7 generated sound effects (`coo_idle`, `coo_waddle`, `coo_smug`, `splat_2`, `splat_3`, `stinger_win`, `stinger_lose`) are stored as `.wav` rather than `.ogg` (unlike the other 9 sounds) and preloaded at boot via `const SOUNDS`.

## What

1. **Custom Web release template (built on the basement box with Emscripten):**
   - Check in a reproducible `custom.py` build-options file (`tools/web-template/custom.py`) and Docker build script (`tools/web-template/build_template.sh`) disabling unused modules (`modules_enabled_by_default=no`, keeping only `gdscript`, `regex`, `mbedtls`, `godot_physics_3d`, `freetype`, `msdfgen`, `text_server_fb`, `ogg`, `vorbis`, `webp`, `svg`, `jpg`; `disable_physics_2d=yes`, `disable_navigation_2d=yes`, `disable_navigation_3d=yes`, `disable_xr=yes`, `vulkan=no`, `d3d12=no`, `metal=no`, `opengl3=yes`, `threads=no`, `dlink_enabled=no`, `javascript_eval=yes`, `optimize=size`, `lto=full`, `production=yes`).
   - Build the Godot 4.7.2 Web release template on the basement box and wire optional `WEB_CUSTOM_TEMPLATE` / `build/web-template/web_nothreads_release.zip` support in `tools/deploy-web.sh` without committing compiled binaries to git or breaking stock exports.
2. **SFX `.wav` → `.ogg` conversion:**
   - Convert the 7 generated `.wav` files in `assets/generated/` to Ogg Vorbis (`.ogg`), update `scripts/sfx.gd`, `tools/gen_sfx.py`, and `assets/CREDITS.md`, remove the old `.wav` and `.wav.import` files, and commit the generated `.ogg.import` files.
   - Verify `Sfx.played_counts`, bus routing, and stream validity via Gate 1b (per the sound rule, never making the game audible).

## Acceptance criteria

- [x] Reproducible Godot 4.7.2 Web custom-template config checked in under `tools/` (`tools/web-template/custom.py` + `tools/web-template/build_template.sh`) and built cleanly on the basement box (`~/godot-build/out/web_nothreads_release.zip`, 9m04s on 8 cores in `emscripten/emsdk:4.0.10`)
- [x] `index.wasm` raw and `zstd` sizes reduced by **≥ 25%** with `SharedArrayBuffer` count = `0`:
  - Raw: **39,514,754 → 28,503,872 B (-27.9%, -11.01 MB)**
  - `zstd`: **9,432,300 → 6,579,006 B (-30.3%, -2.85 MB)**
  - `gzip -9`: **10,084,297 → 7,079,064 B (-29.8%, -3.01 MB)**
  - `index.js`: **279,815 → 244,495 B (-12.6%)**
  - `SharedArrayBuffer` matches: **0**
- [x] The 7 generated `.wav` SFX converted to `.ogg` (`oggenc -q 5`), `scripts/sfx.gd`, `tools/gen_sfx.py`, and `assets/CREDITS.md` updated, old `.wav`/`.wav.import` files removed, and new `.ogg.import` files committed:
  - Source SFX assets: **240,210 → 44,503 B (-81.5%, -195.7 KB)** (`coo_idle` 33,118→4,968, `coo_waddle` 17,684→4,323, `coo_smug` 41,938→5,488, `splat_2` 14,156→5,820, `splat_3` 9,746→5,340, `stinger_win` 57,374→9,956, `stinger_lose` 66,194→8,608)
  - Exported Web `index.pck`: **8,056,760 B raw / 3,222,287 B gzip / 3,277,124 B zstd** (note: the old `.wav.import` files already used Godot QOA compression mode 2, so the `.pck` delta over T-295's `8,041,756 B` is mostly offset by T-298/T-299 new scripts while repo/audio RAM drops cleanly)
- [x] Gate 1 + Gate 1b + Gate 2 green on the basement box — `box.py gate ames/campaign` (`400b8be`): GATE1 PASS, GATE1B PASS checks=212, GATE2 PASS ok=true fps=58 floor=30
- [ ] Live browser smoke test on `/pigeon-simulator/testing/` + ears check on the 7 `.ogg` SFX — pending Gate 3 playtest after deploy (logged in `docs/PLAYTEST.md`)

## Verification

Export Web build with the custom template on the basement box, measure `index.wasm` and `index.pck` raw + `zstd` sizes, run Gate 1 + Gate 1b + Gate 2, and verify the testing deploy loads cleanly in mobile/desktop browsers.

## Record (2026-12-24)

- **Custom template build (`tools/web-template/custom.py`, `tools/web-template/build_template.sh`):** built Godot `4.7.2-stable` inside Docker (`emscripten/emsdk:4.0.10`, `-j8`, 9m04s) and wrote `~/godot-build/out/web_nothreads_release.zip` (7,170,869 B vs stock 9.8 MB). Note: Emscripten 4.0.10 skipped Closure Compiler (needs ≥ 4.0.11) and Godot's `production=yes` selected thin LTO; `build_template.sh` was bumped to `emscripten/emsdk:4.0.11` for future rebuilds.
- **Web export verification on the box (`--export-release "Web"` with custom template):** exited 0; `index.wasm` = `28,503,872 B` raw (`6,579,006 B` zstd, `7,079,064 B` gzip, `SharedArrayBuffer = 0`); `index.pck` = `8,056,760 B` raw (`3,277,124 B` zstd); `index.js` = `244,495 B` raw (`65,957 B` zstd). Total initial boot transfer (wasm + pck + js + html + spawn chunks) drops from ~13.5 MB zstd to **~9.9 MB zstd**.
- **Deploy integration (`tools/deploy-web.sh`):** added optional `WEB_CUSTOM_TEMPLATE` env var (or auto-detect of gitignored `build/web-template/web_nothreads_release.zip`) that temporarily points `export_presets.cfg` at the custom zip for the export and restores `export_presets.cfg` immediately afterward, keeping stock exports working out of the box on machines without a local template build.
- **Unproven:** live browser playtest with the trimmed WASM template + ears check on the 7 `.ogg` SFX (logged in `docs/PLAYTEST.md`).
