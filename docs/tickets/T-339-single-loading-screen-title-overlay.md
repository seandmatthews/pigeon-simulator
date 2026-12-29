# T-339 — Single loading screen: mount the title overlay over the live town

- **Status:** doing · **Category:** ui-ux · **Value (1-5):** 4 · **Risk (1-5):** 2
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

- [ ] `run/main_scene` is `res://scenes/main.tscn` and stepped game boot opens the title overlay over the live 3D Ames town with `get_tree().paused == true`, HUD/touch hidden, `PauseMenu` locked, and ambience not yet started.
- [ ] Pressing **Fly** dismisses the title overlay into active flight without changing scenes or invoking a second web loader; returning to **Menu** resets the run in place and re-opens the title overlay with updated high score and stopped ambience.
- [ ] Web shell shows one continuous 0→100% progress bar (`0–45%` download, `45–100%` world boot) and calls `pigeonReady()` once without `pigeonLoading()` on Fly.
- [ ] Instanced-`Main` test rigs bypass the title overlay; pilot harness (`pilot.py` + `CaptureRecorder`) boots to `"Menu"`, handles `Space` to enter `"Main"`, and passes the full basement box gate (`Gate 1`, `Gate 1b`, `Gate 2`).

## Verification

- Gate 1b scenario `_scenario_single_loading_screen_title_overlay` + updated stepped-boot pins in `tests/sim_test.gd`.
- Full basement box gate (`python tests/tools/box.py gate ames/campaign`).
- Pilot harness smoke (`pilot.py start` → `send Space` → `wait --scene Main` → `stop`).
- Owner playtest check in `docs/PLAYTEST.md` for the single-loader web feel and title scrim legibility over Ames.
