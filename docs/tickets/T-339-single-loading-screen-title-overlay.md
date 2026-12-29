# T-339 — Single loading screen: mount the title overlay over the live town

- **Status:** done · **Category:** ui-ux · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-129, T-131, T-230, T-324
- **Refs:** Owner request (2026-12-28): eliminate the second identical web loading screen between pressing Fly and entering Ames.

## Why

On the web build a visitor sits through **two separate loading screens** using the exact same `#status` overlay and 0→100% progress bar:

1. Page open → downloading `index.wasm` + `index.pck` and starting Godot into `res://scenes/menu.tscn` (`window.pigeonReady()` fades `#status` out).
2. Clicking **Fly** → `menu.gd` calls `window.pigeonLoading()` to bring `#status` back at 0% while `main.tscn` loads `ames_runtime.bin`, streams the spawn campus chunks, builds visuals/spawners, and prewarms shaders (`window.pigeonReady()` fades `#status` out a second time).

Returning to **Main Menu** from Pause or Game Over also tears down `main.tscn` and reloads `menu.tscn`, forcing another full Ames boot on the next **Fly**.

## What

1. Boot straight into `res://scenes/main.tscn` (`project.godot` `run/main_scene`) and mount `res://scenes/menu.tscn` inside `Main` as a `CanvasLayer` overlay (`TitleLayer`, `layer = 15`, `PROCESS_MODE_ALWAYS`, `overlay_mode = true`) over the already-built 3D Ames town.
2. On the web shell ([tools/web-shell/index.html](../../tools/web-shell/index.html)), map download (`0–45%`, `"downloading the city…"`) and stepped world boot (`45–100%`, `"warming up the city…"`) onto **one continuous 0→100% progress bar** that fades out once via `window.pigeonReady()` over the live town + title overlay.
3. While the title overlay is open:
   - Gameplay HUD and `TouchControls` stay hidden.
   - The tree is paused (`get_tree().paused = true`) so the bird does not fall/starve, spawners/traffic do not burn CPU/battery, and the mobile FPS governor does not sample before flight starts.
   - `PauseMenu` stays locked (`Esc` stays inert on the title screen, T-097; pad `Start` starts flight, T-127).
   - `Sfx.start_ambience()` waits until **Fly** is pressed so players can toggle **Settings → Muted** before any sound starts and WebAudio unlocks inside a user gesture.
4. Pressing **Fly** (click, tap, `Space`, or pad `Start`) dismisses the title overlay, reveals HUD/touch controls, unlocks pause, starts ambience, and unpauses straight into flight with **zero scene reload and zero second loading screen**.
5. Clicking **Menu (M)** from Pause or Game Over stops ambience, resets the run in place (reusing the standing Ames world via T-033), refreshes the title high score, and re-opens the title overlay with **zero scene reload**.
6. Keep `res://scenes/menu.tscn` intact as the reusable title Control so all existing title/credits/settings/quit/modal unit tests stay valid, and keep instanced-`Main` test rigs (`_boot_is_stepped() == false`) bypassing the title overlay straight into flight.
7. Update [tests/capture_recorder.gd](../../tests/capture_recorder.gd) and [tests/tools/pilot.py](../../tests/tools/pilot.py) so `pilot.py start` boots `res://scenes/main.tscn`, waits for `"Menu"`, accepts `{"key":"Space"}` while paused on the title overlay, and transitions `"scene"` from `"Menu"` → `"Main"`.

## Acceptance criteria

- [x] `run/main_scene` is `res://scenes/main.tscn` and stepped game boot opens the title overlay over the live 3D Ames town with `get_tree().paused == true`, HUD/touch hidden, `PauseMenu` locked, and ambience not yet started.
- [x] Pressing **Fly** dismisses the title overlay into active flight without changing scenes or invoking a second web loader; returning to **Menu** resets the run in place and re-opens the title overlay with updated high score and stopped ambience.
- [x] Web shell shows one continuous 0→100% progress bar (`0–45%` download, `45–100%` world boot) and calls `pigeonReady()` once without `pigeonLoading()` on Fly.
- [x] Instanced-`Main` test rigs bypass the title overlay; pilot harness (`pilot.py` + `CaptureRecorder`) boots to `"Menu"`, handles `Space` to enter `"Main"`, and passes the full basement box gate (`Gate 1`, `Gate 1b`, `Gate 2`).

## Verification

- Gate 1b scenario `_scenario_single_loading_screen_title_overlay` + updated stepped-boot pins in `tests/sim_test.gd`.
- Full basement box gate (`python tests/tools/box.py gate ames/campaign`).
- Pilot harness smoke (`pilot.py start` → `send Space` → `wait --scene Main` → `stop`).
- Owner playtest check in `docs/PLAYTEST.md` for the single-loader web feel and title scrim legibility over Ames.

## Evidence (2026-12-29, `1294067`, `0e89c91`)

- **Entry & title overlay (`project.godot`, `scenes/main.tscn`, `scripts/main.gd`, `scripts/menu.gd`, `scripts/pause_menu.gd`, `scripts/touch_controls.gd`):**
  - `run/main_scene="res://scenes/main.tscn"`. `TitleLayer` (`CanvasLayer`, `layer = 15`, `PROCESS_MODE_ALWAYS`) hosts `scenes/menu.tscn` with `overlay_mode = true` and translucent navy scrim `Color(0.16, 0.22, 0.33, 0.62)`.
  - Stepped boot keeps gameplay HUD/touch hidden, paints the completed 3D Ames town + title overlay on the final warm frame, resets hunger to 100%, pauses the tree (`get_tree().paused = true`), locks `PauseMenu`, and defers `Sfx.start_ambience()` until `start_from_title()` (triggered by **Fly** / `Space` / pad `Start`), then calls `window.pigeonReady()` once.
  - `_to_menu()` stops ambience, calls `restart_run()` (reusing the standing Ames world via T-033), refreshes the title high score, and re-opens the paused title overlay with zero scene reload.
  - Instanced-`Main` test rigs (`_boot_is_stepped() == false`) bypass the title overlay; standalone `scenes/menu.tscn` keeps opaque navy for unit tests.
- **Web shell (`tools/web-shell/index.html`):** maps WASM/PCK download to `0–45%` (`"downloading the city…"`) and stepped world boot to `45–100%` (`"warming up the city…"`), fading `#status` out once over the live town + title overlay.
- **Pilot harness (`tests/capture_recorder.gd`, `tests/tools/pilot.py`):** defaults `--scene res://scenes/main.tscn`, reports `"Boot"` → `"Menu"` → `"Main"`, waits past `"Boot"` in `pilot.py start`, and dispatches `key` commands while paused on the title overlay. Live box smoke verified `"scene":"Menu"` (`"hunger":100.0`) → `Space` → `"scene":"Main"`.
- **Full box gate (`0e89c91`):** `GATE1 PASS · GATE1B PASS checks=232 · GATE2 PASS AUTOPLAY DONE ok=true fps=58 floor=30 fps_low=50`.
- **Unproven / owner check:** live browser visual feel of the single loader bar and title scrim legibility over Ames is logged in `docs/PLAYTEST.md` (and awaits a web deploy when requested).
