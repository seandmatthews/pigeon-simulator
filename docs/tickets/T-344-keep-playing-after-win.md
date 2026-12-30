# T-344 — Keep playing after winning ("Keep playing" on victory screen)

- **Status:** done
- **Category:** gameplay
- **Priority:** Value 4 / Risk 1
- **Depends on:** T-115

## Problem

Owner request (2026-12-29): *"also after you win I want to be able to keep playing"*

When favor reaches `Game.favor_max` (100), `GameOverScreen.open_victory()` freezes the run and only offers **Fly again (Space)** (full restart) or **Menu (M)**. There is no way to dismiss the victory screen and keep flying around Ames with your score, combo, favor, and position intact.

## Plan

1. **`scenes/main.tscn`:** Add `ContinueButton` (`unique_name_in_owner = true`, text `"Keep playing (Esc)"`, initially hidden) above `AgainButton` in `GameOverScreen/Center/ScorePanel/Box`, wired to `GameOverScreen._on_continue_pressed`.
2. **`scripts/game_over_screen.gd`:**
   - Add `signal continue_requested` and `@onready var continue_button: Button = %ContinueButton`, plus `_is_victory: bool = false`.
   - Show `continue_button` only when `victory == true`; include it in `_set_buttons_enabled()` during the `input_lockout` window so accidental mashing/tapping cannot immediately dismiss the celebration.
   - In `_unhandled_input()`: when `_is_victory` is true (after lockout), `pause` (`Esc`) or `ui_cancel` (gamepad `B`) consumes the event (`set_input_as_handled()`) and emits `continue_requested`. Keep `Space`/`R` mapped to `restart_requested` and `again_button` focus intact so existing keyboard/pad restart flows stay unchanged.
3. **`scripts/main.gd`:**
   - Connect `game_over_screen.continue_requested.connect(continue_after_victory)` in `_ready()`.
   - Implement `continue_after_victory()`: guard on `game_over_screen.is_open and Game.favor_maxed_emitted`, close `game_over_screen`, unpause (`get_tree().paused = false`), unlock `pause_menu.locked = false`, and clear `_run_ended = false`.
   - Leave `Game.favor_maxed_emitted == true` latched so winning never re-triggers in the same run (even if favor drops and climbs back to `favor_max`), while normal scoring, high score tracking, hunger, pause menu, and eventual starvation (`STARVED!`) all continue naturally.
4. **`tests/sim_test.gd`:** Add `_scenario_continue_after_victory` verifying victory shows `ContinueButton`, continuing unpauses and preserves score/favor/hits/hunger, re-reaching `favor_max` does not re-open victory, starving afterwards opens `STARVED!` with `ContinueButton` hidden, and `restart_run()` re-arms everything.
5. **`docs/PLAYTEST.md`:** Add one owner check line for clicking/pressing Esc on the victory screen to keep flying.

## Acceptance criteria

- [x] Victory screen shows `"Keep playing (Esc)"`; starvation screen hides it
- [x] Clicking `"Keep playing (Esc)"` or pressing `Esc` / pad `B` after lockout resumes the exact run (score, favor, hits, hunger, bird position preserved; tree unpaused; `PauseMenu` unlocked)
- [x] Continuing never re-triggers the victory screen even if favor drops and returns to `favor_max`
- [x] Starving after continuing opens the `STARVED!` screen cleanly (without `"Keep playing"`) and flushes any new high score
- [x] Existing `favor_max_ends_run_victory` and `score_screen_survives_flap_mash` scenarios stay green
- [x] New Gate 1b scenario `continue_after_victory` and full basement box gate green
- [x] Owner check line added to `docs/PLAYTEST.md`

## Evidence

- **Implementation (`24098eb`):** `scenes/main.tscn` (`ContinueButton` above `AgainButton`), `scripts/game_over_screen.gd` (`continue_requested` signal, victory-only button visibility & lockout gating, `pause`/`ui_cancel` handler consuming the event before `PauseMenu`), `scripts/main.gd` (`continue_after_victory()`).
- **Basement box gate (`cd31bb9`):** `GATE1 PASS`, `GATE1B PASS checks=236` (`continue_after_victory`, `favor_max_ends_run_victory`, `score_screen_survives_flap_mash` all pass), `GATE2 PASS AUTOPLAY DONE ok=true fps=58 floor=30 fps_low=50`.
- **Unproven / owner check:** live playtest feel of continuing after 100 favor logged in `docs/PLAYTEST.md`.
