# T-230 — Menu panels draw over the screens beneath them and leak keyboard input

- **Status:** done · **Category:** ui-ux · **Ring:** QA pass 2026-12-04 ·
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

## Acceptance criteria

- [x] With Settings or Credits open on the title screen, no title-screen text
      shows through the panel or collides with it (the title layer is hidden;
      `menu_panels_are_modal` LAYER)
- [x] Arrows and the dpad never move focus out of an open panel; Enter / Space
      activate only the focused control inside it (FOCUS — every focusable
      control's neighbours on all four sides are inside the panel or nowhere)
- [x] With a panel open on the title screen, Space does NOT start a run; after
      the panel closes, focus is back on the button that opened it
- [x] Pause → Settings: the pause buttons are not visible through the panel;
      R / M / Q do nothing while it is open; one Esc press closes the pause
      menu and the settings panel together and unpauses the run (the existing
      `toggle()` → `_close_settings()` path, `scripts/pause_menu.gd:38-41`,
      `:74`), and pad B does the same
- [x] No label touches a panel border: both panels and the pause menu have at
      least 12 px of padding on every side (LOOK)
- [x] New Gate 1b scenario `menu_panels_are_modal`: drives the real `menu.gd`
      and `pause_menu.gd` with synthetic input (flap / pad Start / restart /
      to_menu / quit / Esc / pad B while a panel is open; focus stays inside;
      Esc from pause → Settings leaves the run unpaused with both panels
      hidden)
- [x] The six scenarios listed under Constraints stay green; VERIFICATION.md
      gets the new row and the Gate 3 line (Gate 1b 172 / 172)
- [ ] Gate 3 (owner): title → Settings → Credits → Back → Space starts a run;
      pause → Settings → arrows stay in the panel, R does nothing, one Esc
      press is back in the flight

## Verification

Gate 1b — the `menu_panels_are_modal` row (VERIFICATION.md). Gate 3 — the line
above (pending the owner). Pilot repro for an agent: boot to the menu
(`python tests/tools/pilot.py start --session <id>`, never `--sound`), send
`{"key":"Down","frames":2}` / `{"key":"Enter","frames":2}` to open Settings,
grab with `shot`. In a run, `{"key":"Escape","frames":2}` opens the pause
menu; key presses sent while the tree is paused are deferred, so open the
panel with the call verb instead:
`{"dev":"call","node":"/root/Main/PauseMenu","method":"_on_settings_pressed"}`,
and close with `"method":"toggle"`.

## Record (landed 2026-12-04)

- **What changed — three parts, as proposed:**
  1. **Input guards.** `scripts/menu.gd _unhandled_input()` returns while
     `_overlay_open()` (Settings or Credits visible): Space, pad Start and Q do
     nothing behind a title panel, and Esc stays inert (T-097).
     `scripts/pause_menu.gd _unhandled_input()` returns after its Esc / pad-B
     branches while `_settings_open()`: R / M / Q wait.
  2. **Focus handoff.** `SettingsPanel.open()` / `close()` own the visibility
     and the focus (`close()` IS the Back press). Each host hides its own
     under-layer while a panel is open — the title's `_title_layer` (title,
     tagline, high score, the three buttons) and the pause menu's `%Center`
     button column — and on close hands focus back to the opener
     (`%SettingsButton` / `%CreditsButton`). Hiding the under-layer is also
     what keeps arrows inside: the viewport skips invisible controls when it
     resolves focus neighbours, so no `focus_neighbor_*` wiring was needed.
  3. **The look.** One shared opaque `StyleBoxFlat` —
     `assets/ui/panel_style.tres`: navy `#172033`, a 1 px warm border, 6 px
     corners, content margins 16 / 14 — on SettingsPanel, CreditsPanel and
     PausePanel. The same margins are the "Ground:" overflow fix.
- **Esc.** The owner's ruling: one press closes the pause menu and its
  settings panel together (the existing `toggle()` → `_close_settings()`
  path); no layering was added.
- **Closed on the way.** `PauseMenu.close()` (the restart path) now also
  closes the settings panel and restores the button column, so a restart can
  never leave the panel standing for the next open.
- **Gate.** New `menu_panels_are_modal` (LAYER / FOCUS / INPUT / LOOK) — Gate
  1b 172 / 172. The focus leg is not vacuous: a probe counted the settings
  panel's six focusable controls with every arrow neighbour inside it. A
  red-before run against the old scripts was not made; each leg asserts a
  state the old code lacked (hidden layer, focus owner, zero signals), so a
  revert fails by name.
- **Gate 2 (the windowed autoplay).** `AUTOPLAY DONE ok=true … restart=true`,
  exit 0, on both runs — and both logs carried one `SCRIPT ERROR`
  (`CarSpawner._swap_fell_out`, `scripts/car_spawner.gd:305`, "Trying to
  assign invalid previously freed instance") at the restart instant. **Not
  this ticket's.** An A/B against the committed tree with a temporary
  instrumented `car_spawner.gd` (excerpt:
  `fell-out-autoplay-ab.txt` in the evidence folder) shows the same
  pre-existing cascade on both trees — from t ≈ 96 s the whole fleet falls
  out of the world, one to three cars per 0.5 s scan, each replacement
  falling out again — and the restart then wipes the fleet while a swap is
  still pending; whether that freed car is still in the retry list at the
  next scan is a timing coin flip (the committed tree's run reached
  `_populate` with `pending=0`, this tree's with `pending=1`). Two
  pre-existing defects, ticketed from the same evidence: T-251 (the freed
  instance in the retry loop) and T-252 (the fell-out cascade itself).
- **Evidence** (hidden pilot session, agent): `menu-title-settings-after.jpg`,
  `menu-title-credits-after.jpg`, `menu-title-space-with-credits-after.jpg`
  (the Space-with-Credits leak closed), `menu-pause-menu-after.jpg`,
  `menu-pause-settings-after.jpg` in `docs/references/qa-2026-12-04/`.
- **Not checked.** A phone-sized window: the pause menu's recap lines are one
  ~500 px line each and the panel is sized by its text, so the read there is
  a web-mobile layout question (T-223 onward), not this ticket's.
- The `tests/sim_test.gd` line numbers under Constraints were taken at
  `fc9887e`; the T-233 and T-230 insertions have moved them.

## Related

T-246 (the HUD's bare "F" cue), T-247 (the title never names Ames — the same
subtitle/footer strings), T-077.
