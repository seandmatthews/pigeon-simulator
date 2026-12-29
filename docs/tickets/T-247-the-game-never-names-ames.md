# T-247 — The game never names Ames: the title screen, credits and game-over screen are anonymous

- **Status:** done · **Category:** ui-ux · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 2 · **Risk (1-5):** 1
- **Depends on:** T-010 (the title screen), T-197 (the credits screen and the
  attribution law), T-126 (the web Q-hint strip)
- **Refs:** the 2026-12-04 QA pass · before / after —
  [`title-names-ames-before-after.jpg`](../references/qa-2026-12-04/title-names-ames-before-after.jpg)
  · verified by search at pickup: no player-facing string in `scenes/menu.tscn`,
  `scenes/main.tscn`, `scripts/menu.gd`, `scripts/hud.gd` or `scripts/main.gd`
  contained "Ames" or "Iowa"; the town was named only by its in-world street
  blades and venue signs.

## What the player sees

Before: "PIGEON SIMULATOR", "press Space to fly", a footer of rules, a
credits screen of attributions. Nowhere did the game say it is Ames, Iowa. A
player who knows the town had to recognise it from the campanile.

Now: the title's tagline reads "a pigeon over Ames, Iowa — press Space to fly
— or A / Start on a controller"; the credits open with "THE TOWN — Ames,
Iowa. The street grid, building footprints, places and landmarks derive from
OpenStreetMap."; the game-over screen says "Ames, every run — race your
best".

Reproduce (pilot, never `--sound`): the title needs no input. The credits
open from the Credits button (the evidence used the debug call verb in a
pilot session: `{"dev":"call","node":"/root/Menu","method":"_open_credits","args":[]}`).
A phone-sized window: `python tests/tools/pilot.py start --session <id> --size 390x844`.

## Where the strings live (verified)

| Surface | Node | Before → after |
| ------- | ---- | -------------- |
| Title tagline | `Subtitle`, `scenes/menu.tscn` | `press Space to fly — or A / Start on a controller` → `a pigeon over Ames, Iowa — press Space to fly — or A / Start on a controller` |
| Title footer | `Footer`, `scenes/menu.tscn` | untouched (its wording is pinned) |
| Title controls line | `ControlsLabel`, `scenes/menu.tscn` | untouched |
| Credits | `_credits_text()`, `scripts/menu.gd` | `MAP DATA` first → `THE TOWN` first, `MAP DATA` below it |
| Game-over hint | `Hint`, `scenes/main.tscn` | `same city every run — race your best` → `Ames, every run — race your best` |

## What landed (2026-12-06)

Copy only, the ticket's defaults.

1. **The tagline** (`scenes/menu.tscn`): one line at 1280×720, about 945 px
   wide. It also fits unwrapped at a phone-sized window (390 × 844), where
   the whole title scales down exactly as it did before.
2. **The credits** (`scripts/menu.gd`, `_credits_text()`): the panel opens
   with `THE TOWN`. The derive-from sentence moved up into that block
   unchanged, so nothing is said twice; `MAP DATA` keeps the attribution line
   byte-exact — `AmesDataPack.ATTRIBUTION + " (ODbL)"`, composed from the
   constant, never retyped (`docs/references/ames-survey/ODBL-NOTE.md`).
3. **The game-over hint** (`scenes/main.tscn`): "Ames, every run — race
   your best".
4. **Footer and controls line:** untouched, as the ticket defaulted.
5. **The gate.** `credits_screen_content` gains the town arms — the tagline
   contains "Ames, Iowa", the credits text begins with `THE TOWN\nAmes,
   Iowa. `, the attribution line is byte-exact; `title_screen_teaches_controls`
   re-pins the hint.

Rules kept: the town is named, never the university; `ATTRIBUTION` is
retyped nowhere; the web build's footer strip sees the same footer string.

## Record

**Gate runs (2026-12-06):**

- **Red-before**, the new arms on the anonymous copy: **2 failures / 176
  passes** — `credits_screen_content` ("the title tagline does not name Ames,
  Iowa; the credits do not open with the town") and
  `title_screen_teaches_controls` (`hint=false` on the old wording). Every
  attribution arm is green on both sides.
- **Green**: **178 / 178**, exit 0.
- **Gate 1**: import exit 0 (one accepted "resources still in use at exit"
  line), boot exit 0, zero script errors.
- **Gate 2**: `AUTOPLAY DONE ok=true` at 140 fps, zero script errors.

**Evidence:** three hidden pilot sessions on the Menu scene, no run — the
title and the credits before and after at 1280×720, and the title after at a
phone-sized window.

**The entry-hardware floor (the gate box, 2026-12-06, on `fcb66c3`):** Gate 1
PASS; Gate 1b **178 / 178**; the density leg's windows 530.5 / 540.8 / 541.5 ms
against the 750 ms budget (median 540.8, 42,432 nodes — unchanged from T-246);
Gate 2 `ok=true` at **30 fps — the floor itself** (`fps=30 floor=30`, a PASS).
That is the second run in a row at the floor (T-246 read 30, T-245 31), and the
copy here is three strings. The box was checked straight after: no other gate or
Godot process was alive and the load average was 0.10, so nothing competed with
the run. Treat the band as sitting on its edge rather than 31 being typical; if
the next run reads 30 again, the floor deserves a diagnosis of its own rather
than another PASS line. `GATE-BOX RESULT: PASS`.

**Noticed, not this ticket's:** at a phone-sized window the whole title is
tiny — the canvas fits its 1280-wide screen into a 390 px column. That is
how it looked before the tagline grew, and it belongs to the web-mobile
phase (T-120, T-126).

## Acceptance criteria

- [x] The title screen names Ames, Iowa without a click; the credits say the
      town is Ames
- [x] Every pinned substring still passes; `ATTRIBUTION` is unchanged
- [x] The web build's footer strip is untouched — neither the footer string
      nor the strip code changed
- [x] The one changed pinned text (the game-over hint) is re-pinned in the
      same change-set; full Gate 1b green (178 / 178)
- [x] The T-215 entry-hardware floor on the pushed commit — Gate 1b 178 / 178
      at a 541 ms density median, Gate 2 at 30 fps, the floor itself (the Record)
- [ ] Gate 3 (owner): read the title, the credits and a game-over screen at
      1280×720 and at a phone size

## Verification

Gate 1b — the `credits_screen_content` and `title_screen_teaches_controls`
rows (VERIFICATION.md). Gate 3 — the line above. Pilot repro: the title
needs no input.

## Related

T-230 (the panels on the same screens), T-198 (the in-world names).
