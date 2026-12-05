# T-247 — The game never names Ames: the title screen, credits and game-over screen are anonymous

- **Status:** proposed · **Category:** ui-ux · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 2 · **Risk (1-5):** 1
- **Depends on:** T-010 (the title screen), T-197 (the credits screen and the
  attribution law), T-126 (the web Q-hint strip)
- **Refs:** the 2026-12-04 QA pass · verified by search: no player-facing
  string in `scenes/menu.tscn`, `scenes/main.tscn`, `scripts/menu.gd`,
  `scripts/hud.gd` or `scripts/main.gd` contains "Ames" or "Iowa"; the town
  is named only by its in-world street blades and venue signs.

## What the player sees

"PIGEON SIMULATOR", "press Space to fly", a footer of rules, a credits screen
of attributions. Nowhere does the game say it is Ames, Iowa. A player who
knows the town has to recognise it from the campanile.

## Where the strings live (verified)

| Surface | Node | Current text |
| ------- | ---- | ------------ |
| Title tagline | `Subtitle`, `scenes/menu.tscn:30` (text at `:38`) | `press Space to fly — or A / Start on a controller` |
| Title footer | `Footer`, `scenes/menu.tscn:165` (text at `:175`) | `eat bread to survive · splat tourists (100) and cars (30) · max the elders' favor to take the town · don't starve · Q quit` |
| Title controls line | `ControlsLabel`, `scenes/menu.tscn:178` (text at `:189`) | `W/S pitch · A/D turn · Space flap · F poop · Esc pause · pad: stick steer · A flap · RT poop · Start pause` |
| Credits | `_credits_text()`, `scripts/menu.gd:102-113` | `MAP DATA\n` + `AmesDataPack.ATTRIBUTION` (`scripts/ames_data_pack.gd:30`, "Map data © OpenStreetMap contributors") + `(ODbL)\nThe street grid, building footprints, places and landmarks derive from OpenStreetMap.\n\nPHOTOGRAPHS\n…` |
| Game-over hint | `Hint`, `scenes/main.tscn:416` | `same city every run — race your best` |

## Fix (proposed — copy only, defaults in brackets)

- **Tagline:** `a pigeon over Ames, Iowa — press Space to fly — or A / Start
  on a controller` (watch the width at 1280×720 and on a phone-sized window;
  drop the em-dash clause if it wraps).
- **Credits:** open with the town — `THE TOWN\nAmes, Iowa. The street grid,
  building footprints, places and landmarks derive from OpenStreetMap.` — and
  leave the attribution block below it byte-exact.
- **Game-over hint:** `Ames, every run — race your best`.
- **Footer / controls line:** append only if wanted (`… · Ames, Iowa`); their
  wording is pinned (below). Default: leave them.

Rules that bind:

- `AmesDataPack.ATTRIBUTION` is retyped nowhere (`docs/references/ames-survey/ODBL-NOTE.md`).
- Tone guardrail (`docs/tickets`, owner 2026-10): name the town, not the
  university — "Ames, Iowa" is plenty; no school marks.
- The web build strips ` · Q quit` from the footer at boot
  (`scripts/menu.gd:51-52`, T-126) — keep that replace working.

## Blast radius — what pins these strings

- `_scenario_title_screen_teaches_controls` (`tests/sim_test.gd:22803`):
  `ControlsLabel` and `Footer` parentage, keycaps and substrings (the controls
  line contains `W/S pitch · A/D turn · Space flap · F poop · Esc pause`; the
  footer contains `Q quit`); the game-over hint text.
- `_scenario_credits_screen_content` (`tests/sim_test.gd:14110`): the panel
  opens and closes, Back receives focus, `ATTRIBUTION` appears verbatim, and
  a no-gameplay-text guard (the credits must not contain the controls line or
  `Q quit`).
- `_scenario_boot_splash_pinned` (the title navy) and `_scenario_web_quit_gated`.
- VERIFICATION.md rows for those scenarios (`:137`, `:222`, `:153`, `:154`).

## Acceptance criteria (proposed)

- [ ] The title screen names Ames, Iowa without a click; the credits say the
      town is Ames
- [ ] Every pinned substring above still passes; `ATTRIBUTION` is unchanged
- [ ] The web build's footer strip still works
- [ ] Any changed pinned text is re-pinned in the same change-set; full
      Gate 1b green
- [ ] Gate 3 (owner): read the title, the credits and a game-over screen at
      1280×720 and at a phone size

## Verification (proposed)

Gate 1b — the re-pins above. Gate 3 — the line above. Pilot repro: the title
needs no input; `{"key":"Down","frames":2}` / `{"key":"Enter","frames":2}`
opens panels (never `--sound`).

## Related

T-230 (the panels on the same screens), T-198 (the in-world names).
