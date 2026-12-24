# T-273 — The web streaming path has no automated test

- **Status:** proposed · **Category:** dev-tooling · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-228
- **Refs:** adversarial review 2026-12-23 · T-228 · `tests/sim_test.gd` `_scenario_ames_window_budget`

## Why

Streaming decides whether web players have a town at all, yet no gate fetches a chunk over
HTTP. The existing scenario takes the local-file branch, because the HTTP branch only runs
when `OS.has_feature("web")` is true. T-271's and T-272's bugs passed every gate.

## What

1. Let a test choose the HTTP path and its base URL on any platform.
2. Serve `data/ames/chunks/` from a small local HTTP server on the box that can also return
   404s, corrupted bodies and slow responses.
3. Add an exported-build smoke test: headless browser, muted, loads the page, starts a run
   and flies until new chunks mount.

Since T-271 and T-272: items 1 and 2 exist (`AmesChunkFetcher.base_url_override`,
`tests/chunk_http_server.gd`, row `chunk_download_failures`). For item 3, Chrome for Testing's
`chrome-headless-shell` runs on the box with `--use-angle=gl-egl --ignore-gpu-blocklist
--mute-audio`; it needs `libasound2t64`. A one-off run of it found a freeze every gate missed.

Since T-300: run item 3 on the trimmed template too, and tap the touch buttons
(`Emulation.setTouchEmulationEnabled`, `Input.dispatchTouchEvent`). The first trimmed template
passed every gate and could not start a run.

## Acceptance criteria

- [ ] A Gate 1b scenario boots the spawn area over HTTP and mounts more chunks in flight
- [ ] Success, 404, corrupted body and timeout are each covered
- [ ] One command on the box runs the exported build in a browser and reports pass or fail
- [ ] `VERIFICATION.md` names that command under Web export

## Verification

Each case must fail when the behavior it covers is broken on purpose.
