# T-246 — The poop-ready cue renders as a bare "F"

- **Status:** proposed · **Category:** ui-ux · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 2 · **Risk (1-5):** 1
- **Depends on:** T-077 (the cue's behaviour — unchanged by this ticket)
- **Refs:** the 2026-12-04 QA pass (every airborne frame carries it — e.g.
  [`south-spine-s16-street.jpg`](../references/qa-2026-12-04/south-spine-s16-street.jpg),
  the bare "F" right of the hint line) · `docs/tickets/T-077-poop-ready-cue.md`

## What the player sees

In every airborne frame a lone letter "F" floats to the right of the top-left
hint line, with no label, backing or keycap. It brightens and dims with the
poop cooldown, but nothing tells the player what it is; it reads as a stray
glyph or a rendering fault.

## What it is (verified)

- The node is `%PoopReady`, a `Label` under `HUD`
  (`scenes/main.tscn:149-159`): `text = "F"`, font 16, a 4-px black outline,
  offsets x 504…528, y 68…88, `visible = false` at rest.
- It is driven by `_update_poop_ready()` (`scripts/main.gd:583-589`, called
  from `:456`): shown only while airborne; `modulate.a` is 1.0 while
  `player.poop_ready`, else `POOP_READY_DIM_ALPHA` (0.25) during cooldown.
- It is the T-077 readiness cue, and **the bare letter is the design** ("three
  silent failure modes, one glyph"). Why it reads badly: the hint label's box
  runs x 16…500 and its text ends around x 430 (`HINT_AIR`,
  `scripts/main.gd:12-13`), which leaves a ~70 px gap and then an unanchored
  character with no backing.
- **The human check for T-077 is still open.** The ticket's screenshot box is
  unchecked (`docs/tickets/T-077-poop-ready-cue.md:69-70`) and
  VERIFICATION.md's known-issues list says "A human pass over its Gate 3 line
  … is still pending" (`VERIFICATION.md:1050-1056`) — while the Gate 3 line
  itself is already ticked `[x]` (`VERIFICATION.md:720`). This QA finding is
  that pass failing; whichever way this ticket goes, reconcile the two lines.

## Fix options (the owner picks at pickup — default in brackets)

- **[A. Keycap badge, same letter.]** Keep `text == "F"`; give the label a
  `normal` theme StyleBox (a dark rounded panel with padding) and anchor it a
  fixed 8 px after the hint text's end (or at the hint box's right edge) so
  it reads as a key the player can press. Lit = bright "F" on the cap; cooling
  = the cap at 0.25 alpha. Keeps every T-077 pin intact —
  `_scenario_poop_ready_indicator_tracks_cooldown`
  (`tests/sim_test.gd:17898`) asserts the text, the outline, the font size and
  the alphas only.
- **B. Say it in words:** `"F ready"` / `"F cooling"`. Clearer, but it breaks
  the style pin and widens the box.
- **C. Fold it into the hint line** as a trailing token. Rejected: the hint
  text changes with air / ground / edge state (`scripts/main.gd:609-610`) and
  the cue must stay visible when the hint does not mention poop.

Recommendation: A.

## Blast radius

- `_scenario_poop_ready_indicator_tracks_cooldown` (`tests/sim_test.gd:17898`)
  and its VERIFICATION.md row (`:107`) — green untouched under A.
- `hud` layout scenarios (`hud_bread_pointer_tracks_nearest_crumb`,
  `hud_hunger_warning_tiers`) if the hint box's width changes.
- VERIFICATION.md `:720` and `:1050-1056` (the contradictory T-077 lines).

## Acceptance criteria (proposed)

- [ ] In an airborne frame the cue reads as a key badge beside the hint line,
      not as a stray glyph; its lit and cooling states are told apart at a
      glance over pavement and over sky
- [ ] The T-077 behaviour pins stay green (text, font size, outline, alphas,
      grounded-hidden, pause-freeze, restart relight)
- [ ] VERIFICATION.md's T-077 Gate 3 line and known-issues note agree with
      each other and with the outcome
- [ ] Full Gate 1b green
- [ ] Gate 3 (owner): fly, poop, watch the badge through one cooldown

## Verification (proposed)

Gate 1b — unchanged pins plus a style assertion for the badge if one is added.
Gate 3 — the line above. Pilot repro: `{"dev":"hunger_lock"}` then
`{"action":"flap","frames":7}` and `shot` (never `--sound`).

## Related

T-230 (the other HUD-layer ticket), T-221 (the compass beside it).
