# T-230 — Menu panels draw over the screens beneath them and leak keyboard input

- **Status:** proposed · **Category:** ui-ux · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** nothing (the hosts are T-010/T-099 pause menu, T-122 settings
  panel, T-197 credits screen)
- **Refs:** the 2026-12-04 QA pass of the Ames world · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`menu-title-settings-overlap.jpg`](../references/qa-2026-12-04/menu-title-settings-overlap.jpg),
  [`menu-title-credits-overlap.jpg`](../references/qa-2026-12-04/menu-title-credits-overlap.jpg),
  [`menu-pause-settings-overlap.jpg`](../references/qa-2026-12-04/menu-pause-settings-overlap.jpg),
  [`hud-pause-ground-hint.jpg`](../references/qa-2026-12-04/hud-pause-ground-hint.jpg)
- **Decisions (owner, 2026-12-04):** while the pause menu's settings panel is
  open, Esc closes the pause menu in one press (the panel goes with it and the
  run unpauses) — today's behaviour stays. The owner's words were "Probably
  closes the menu?": a leaning, not a firm ruling — confirm at pickup. Reading
  it as "the whole pause menu" is the QA agent's interpretation.

## What the player sees

- **Title screen → Settings or Credits:** a translucent panel is drawn straight
  over the title screen. "PIGEON SIMULATOR", the tagline and the three buttons stay
  visible through and around it, and the panel's labels collide with them. The
  focus ring of the title's Settings button shows through the panel.
- **In a run → Esc → Settings:** the settings panel is drawn over the
  still-visible pause menu; the two sets of labels collide.
- **Keyboard input is not blocked by a panel:**
  - With Credits open on the title screen, the arrow keys moved focus among the
    title buttons and Enter activated "Credits" again; a Space press then started
    a run (menu.tscn → main.tscn) with the panel open.
  - In the pause menu, R / M / Q still fire while the settings panel is up. Esc
    closes the whole pause menu (and unpauses) — that single-press close is
    the behaviour the owner decided to keep (see Decisions above), not a defect.
- **Pause-menu padding:** the "Ground:" hint line is as wide as the panel and
  touches both borders (`hud-pause-ground-hint.jpg`).

## Why it happens (verified in the code)

- Both hosts only flip visibility. `scripts/menu.gd:81-83`
  `_on_settings_pressed()` does `%SettingsPanel.visible = true`;
  `scripts/pause_menu.gd:78-81` does the same. `_open_credits()`
  (`scripts/menu.gd:89-92`) shows the credits and grabs Back focus but hides
  nothing underneath.
- Neither input handler knows a panel is open. `scripts/menu.gd:69-77`
  `_unhandled_input()` starts a run on the `flap` action (Space) with no
  visibility check. `scripts/pause_menu.gd:37-55` handles `restart` / `to_menu` /
  `quit` after only an `is_open` test.
- Two leak paths exist on the title screen:
  1. A focused Control consumes keys before `_unhandled_input` — Space is in the
     default `ui_accept`, so whichever title button holds focus is activated.
     Focus neighbours are scene-wide automatic, so arrows walk out of the panel
     onto the title buttons.
  2. `_close_credits()` (`scripts/menu.gd:95-96`) hides the panel while its Back
     button still holds focus; the engine drops focus to null, and the next Space
     falls through to `_unhandled_input()` → `_start_run()`.
- There is no modal anywhere. `scenes/menu.tscn` is a flat list (Background,
  Title, Subtitle, HighScoreLabel, FlyButton, SettingsButton, CreditsButton,
  CreditsPanel :98, SettingsPanel :149, Footer, ControlsLabel, WarmupNote) with no
  overlay or dim node.
- In `scenes/main.tscn:255-330`, `PauseMenu` (CanvasLayer, layer 10) holds `Dim`
  (a black 0.55 ColorRect — it stops the mouse only, never keys), `Center` →
  `PausePanel` → `Box` (the buttons + `AirControls` + `GroundControls`), and the
  `SettingsPanel` instance (:326), which is drawn after `Center` and therefore on
  top of it.
- `Box` (`scenes/main.tscn:277`, `custom_minimum_size = Vector2(280, 0)`) has no
  MarginContainer and no panel StyleBox margins. `GroundControls` at font 14
  ("Ground: W/S waddle · A/D turn · Space flap off · walk into crumbs to eat")
  is wider than 280 px, so the PanelContainer grows to the label and the label
  runs edge to edge.

## Fix (proposed — three parts)

1. **Input guard.** `scripts/menu.gd _unhandled_input()` returns early while
   `%SettingsPanel.visible or %CreditsPanel.visible` (the title's Esc stays inert,
   T-097). `scripts/pause_menu.gd _unhandled_input()` returns early after the
   `pause` toggle while the settings panel is visible, so R / M / Q do nothing.
2. **Focus handoff.** Give `scripts/settings_panel.gd` an `open()` / `close()`
   pair that shows/hides itself and grabs `%SettingsBackButton`
   (`%` resolves inside the panel's own scene; hosts must not reach across).
   Hosts call these instead of writing `visible`. `_close_credits()` re-grabs
   focus on `%CreditsButton`. Keep arrows inside an open panel (explicit
   `focus_neighbor_*` / a wrapping `focus_next` chain on the panel's controls).
3. **Make the panels read as panels.** Either hide the layer beneath while a
   panel is open (title: Title / Subtitle / HighScoreLabel / the three buttons;
   pause: `PauseMenu/Center`), or give both panels an opaque StyleBoxFlat with
   content margins of at least 12 px. The same StyleBox margins on
   `PausePanel/Box` fix the "Ground:" overflow without touching the text.

**What Esc does while the pause menu's settings panel is open (owner,
2026-12-04):** one press closes the pause menu — the settings panel goes with
it and the run unpauses, which is exactly today's behaviour
(`scripts/pause_menu.gd:38-41`, `:72`). No Esc layering is added. The only
Esc-related work is making sure the input guard in part 1 lets that one press
through while it blocks R / M / Q. The owner answered "Probably closes the
menu?" — a leaning rather than a firm ruling — so confirm it at pickup before
building anything on the layered alternative (panel first, menu on the second
press).

**Not asked, left as a default:** at the title screen Esc stays inert even
with Settings or Credits open (T-097; `_scenario_title_escape_does_not_quit`);
those panels close by their Back button or pad B.

## Constraints (do not break)

- `_scenario_pause_menu_shows_controls` (`tests/sim_test.gd:22083`) pins the
  `PausePanel/Box` child order — the two control labels must stay the last two
  children. Hide `Center`; do not reorder it.
- `_scenario_title_screen_teaches_controls` (`tests/sim_test.gd:22803`) pins the
  parentage, keycaps and text of `ControlsLabel` and `Footer` — leave them in
  place and visible; do not reparent them.
- `_scenario_credits_screen_content` (`tests/sim_test.gd:14110`) opens and closes
  the credits through `_open_credits` / `_close_credits` and checks Back focus —
  the new focus return must keep that green.
- `_scenario_gamepad_actions_bound` (`tests/sim_test.gd:22610`): pad B
  (`ui_cancel`) closes the pause menu and the settings panel (`b_backs`), and
  the dpad traverses focus while paused.
- `_scenario_title_escape_does_not_quit` (`tests/sim_test.gd:21147`) and
  `_scenario_pause_freezes` (`:21113`) stay as they are.

## Acceptance criteria (proposed)

- [ ] With Settings or Credits open on the title screen, no title-screen text
      shows through the panel or collides with it
- [ ] Arrows and the dpad never move focus out of an open panel; Enter / Space
      activate only the focused control inside it
- [ ] With a panel open on the title screen, Space does NOT start a run; after
      the panel closes, focus is back on the button that opened it
- [ ] Pause → Settings: the pause buttons are not visible through the panel;
      R / M / Q do nothing while it is open; one Esc press closes the pause
      menu and the settings panel together and unpauses the run (today's
      `toggle()` → `_close_settings()` path, `scripts/pause_menu.gd:38-41`,
      `:72`), and pad B does the same
- [ ] No label touches a panel border: both panels and the pause menu have at
      least 12 px of padding on every side
- [ ] New Gate 1b scenario `menu_panels_are_modal`: drives the real `menu.gd`
      and `pause_menu.gd` with synthetic input (flap / restart / to_menu / quit
      while a panel is open; focus stays inside; Esc from pause → Settings
      leaves the run unpaused with both panels hidden)
- [ ] The six scenarios listed under Constraints stay green; VERIFICATION.md
      gets the new row and the re-pinned prose
- [ ] Gate 3 (owner): title → Settings → Credits → Back → Space starts a run;
      pause → Settings → arrows stay in the panel, R does nothing, one Esc
      press is back in the flight

## Verification (proposed)

Gate 1b — the new scenario plus the re-pins above. Gate 3 — the two lines above,
eyes on, at 1280×720 and on a phone-sized window (the panels are centred with
fixed offsets).

Pilot repro for an agent: boot to the menu (`python tests/tools/pilot.py start
--session <id>`, never `--sound`), send `{"key":"Down","frames":2}` /
`{"key":"Enter","frames":2}` to open Settings, grab with `shot`. In a run,
`{"key":"Escape","frames":2}` opens the pause menu; key presses sent while the
tree is paused are deferred, so close the menu with the call verb instead:
`{"dev":"call","node":"/root/Main/PauseMenu","method":"toggle"}`.

## Related

T-246 (the HUD's bare "F" cue), T-247 (the title never names Ames — the same
subtitle/footer strings), T-077.
