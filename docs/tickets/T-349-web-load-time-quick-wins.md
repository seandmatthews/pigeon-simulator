# T-349 — Web load-time quick wins (PCK diet, ambience OGGs, HTML preloads, precompressed sidecars)

- **Status:** done
- **Category:** platform
- **Priority:** Value 5 / Risk 1
- **Depends on:** T-269, T-300, T-325, T-348

## Problem

Live production audit of `https://games.matthews.mx/pigeon-simulator/` (2026-12-30) identified four low-risk, high-impact load-time leaks:

1. **Editor-only addon shipped in `index.pck`:** `addons/godot_mcp/*` (**222.5 KB**) is packed into the public Web `index.pck`. Only `addons/godot_mcp/mcp_runtime_probe.gd` is declared as a `project.godot` autoload (with zero imports of other addon files); the rest (`handlers/*`, `command_router.gd`, `mcp_bridge.gd`, `mcp_debugger.gd`, `mcp_dock.gd`, `icon.png`, etc.) is dead weight on Web.
2. **Oversized ambient audio loops:** `traffic_murmur_loop.ogg` (482 KB, 59.6 s @ 44.1 kHz) and `distant_chatter_loop.ogg` (339 KB, 27.4 s stereo @ 44.1 kHz) add **821 KB of uncompressible OGG** (~20% of the entire compressed 4.17 MB `index.pck`).
3. **Serialized HTML → JS → WASM/PCK waterfall:** `tools/web-shell/index.html` waits until `index.js` downloads and executes before starting the `index.wasm` and `index.pck` fetches.
4. **On-the-fly Caddy compression with missing `Content-Length`:** Caddy already configures `file_server { precompressed zstd br gzip }` on `games.matthews.mx`, but `tools/deploy-web.sh` does not publish `.zst`/`.gz`/`.br` sidecar files. As a result, Caddy compresses the 29.1 MB `index.wasm` on-the-fly at fast default level on every cold load (`7.09 MB` zstd, `Content-Length: None`), adding server CPU latency and forcing Godot's `onProgress(current, total)` into an indeterminate bar (`total == 0`).

## Plan

1. **`export_presets.cfg`:** Exclude `build/*` (prevents stale `build/web/chunks/*.json` from a prior export being recursively packed into `index.pck`, +16.3 MB!) plus the editor-only `addons/godot_mcp/` handlers, router, bridge, debugger, dock, readers, and icon while keeping `addons/godot_mcp/mcp_runtime_probe.gd` so the `MCPRuntimeProbe` autoload stays clean.
2. **`assets/third-party/opengameart/traffic_murmur_loop.ogg` & `distant_chatter_loop.ogg`:** Re-encode both background ambient loops as seamless 20 s equal-power crossfaded (2 s overlap) mono 22.05 kHz OGG Vorbis (`compression_level=0.7`), keeping `loop=true` in `.ogg.import`. Target `<= 140 KB` each (~619 KB saved directly off compressed wire transfer).
3. **`tools/web-shell/index.html`:** Add `<link rel="preload">` tags for `$GODOT_URL` (`as="script"`), `index.wasm` (`as="fetch" crossorigin="anonymous"`), and `index.pck` (`as="fetch" crossorigin="anonymous"`) in `<head>` matching Godot's `fetch(..., {credentials: "same-origin"})`.
4. **`tools/deploy-web.sh`:** In `publish()`, generate `.zst` (`zstd -19 -T0` for core bundles, `-15` for `chunks/*.json`), `.gz` (`gzip -9`), and `.br` (`brotli -q 11`, when installed) sidecars in the staging directory before `rsync` so Caddy serves them precompressed with zero CPU cost and an exact `Content-Length`.
5. **`tests/sim_test.gd`:** Add `_scenario_web_load_quick_wins` pinning the export exclusions, ambience OGG size/loop invariants, HTML preload hints, and deploy precompression step.
6. **`docs/PLAYTEST.md`:** Add one owner ears/browser line to verify the slimmed ambient loops sound smooth and the download progress bar is determinate on a cold load.

## Acceptance criteria

- [x] `export_presets.cfg` excludes `build/*` and editor-only `addons/godot_mcp/` files while keeping `mcp_runtime_probe.gd`
- [x] `traffic_murmur_loop.ogg` and `distant_chatter_loop.ogg` are each `<= 140 KB`, seamlessly looped (`loop == true`), and pass `ambience_bed` + `audio_mix`
- [x] `tools/web-shell/index.html` preloads `$GODOT_URL`, `index.wasm`, and `index.pck`
- [x] `tools/deploy-web.sh` precompresses staged web assets (`.zst` / `.gz` / optional `.br`) before `rsync`
- [x] Web export on the basement box verifies reduced `index.pck` size, zero `addons/godot_mcp/handlers` entries in `index.pck`, and measured `.zst` / `.gz` wire sizes
- [x] Gate 1b (`web_load_quick_wins`, `ambience_bed`, `audio_mix`) and full basement box gate green
- [x] Owner ears/browser check added to `docs/PLAYTEST.md`

## Evidence

- **Implementation (`7a3fe0f2`):**
  - `export_presets.cfg`: excluded `build/*` (also prevents +16.3 MB recursive stale chunk packing on repeat exports) and editor-only `addons/godot_mcp/*` files while keeping `addons/godot_mcp/mcp_runtime_probe.gd`.
  - `assets/third-party/opengameart/traffic_murmur_loop.ogg`: `482.0 KB → 97.7 KB` (-79.7%, 20.00 s seamless equal-power crossfade, mono 22.05 kHz Vorbis `cl=0.7`).
  - `assets/third-party/opengameart/distant_chatter_loop.ogg`: `338.9 KB → 104.6 KB` (-69.1%, 20.00 s seamless equal-power crossfade, mono 22.05 kHz Vorbis `cl=0.7`).
  - `tools/web-shell/index.html`: added `<link rel="preload">` tags for `$GODOT_URL`, `index.wasm`, and `index.pck`.
  - `tools/deploy-web.sh`: precompresses staged `index.{html,js,wasm,pck}` (`zstd -19 -T0`, `gzip -9`, optional `brotli -q 11`) and `chunks/*.json` (`zstd -15`, `gzip -9`) before `rsync` for Caddy's `file_server { precompressed zstd br gzip }`.
- **Measured Godot 4.7.2 trimmed Web export on basement box (before → after):**
  - `index.pck`: `6.69 MB` raw (`525` files) → **`5.5 MB` raw (`439` files)**; `zstd`: `4.17 MB → 2.8 MB` (**-33%**); `gzip`: `4.22 MB → 3.0 MB` (**-29%**). Only `mcp_runtime_probe.gd.remap` + `mcp_runtime_probe.gdc` remain from `addons/godot_mcp/`.
  - `index.wasm`: `29.13 MB` raw; `zstd`: `7.09 MB → 5.3 MB` (**-25%**); `gzip`: `7.55 MB → 7.2 MB`.
  - **Total core bundle wire size (`zstd`):** `11.31 MB → 8.14 MB` (**-3.17 MB / -28%**), with static `Content-Length` restored and zero on-the-fly server compression latency.
- **Full basement box gate (`7a3fe0f2`):** `GATE1 PASS · GATE1B PASS checks=241 · GATE2 PASS AUTOPLAY DONE ok=true fps=57 floor=30 fps_low=48 · GATE-BOX RESULT: PASS`.
- **Unproven / owner check:** live ears check on the slimmed 20 s ambient loops and cold-load browser progress bar check logged in `docs/PLAYTEST.md`.
