# T-246 — The poop-ready cue renders as a bare "F"

- **Status:** done · **Category:** ui-ux · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 2 · **Risk (1-5):** 1
- **Depends on:** T-077 (the cue's behaviour — unchanged by this ticket)
- **Refs:** the 2026-12-04 QA pass (every airborne frame carries it — e.g.
  [`south-spine-s16-street.jpg`](../references/qa-2026-12-04/south-spine-s16-street.jpg),
  the bare "F" right of the hint line) · before / after —
  [`poop-ready-badge-before-after.jpg`](../references/qa-2026-12-04/poop-ready-badge-before-after.jpg)
  · [`T-077`](T-077-poop-ready-cue.md)

## What the player sees

Before: in every airborne frame a lone letter "F" floated to the right of
the top-left hint line, with no label, backing or keycap. It brightened and
dimmed with the poop cooldown, but nothing told the player what it was; it
read as a stray glyph or a rendering fault.

Now: the same letter sits in a small dark rounded keycap at the hint box's
right edge — a key the player can press. Ready is a bright F on the cap;
cooling is the whole cap at a quarter alpha. In the frames the cap reads
as a dark rounded key with a thin warm edge — a bright F when the drop is
ready, a ghost of the whole cap while it cools.

Reproduce (pilot, never `--sound`): `{"dev":"hunger_lock"}`, then
`{"dev":"teleport","x":340,"y":30,"z":-240,"yaw_deg":180}` — 30 m up, several
seconds of air — and read the top-left: the cap is bright.
`{"action":"poop","frames":2}`: it dims for the one-second cooldown, then
relights.

## What it is (verified)

- The node is `%PoopReady`, a `Label` under `HUD` (`scenes/main.tscn`):
  `text = "F"`, font 16, a 4-px black outline, `visible = false` at rest.
- `_update_poop_ready()` (`scripts/main.gd`), called from the HUD's game-time
  tick: shown only while airborne; `modulate.a` is 1.0 while
  `player.poop_ready`, else `POOP_READY_DIM_ALPHA` (0.25) during cooldown.
- It is the T-077 readiness cue, and the bare letter was the design ("three
  silent failure modes, one glyph"). Why it read badly: the hint label's box
  runs x 16…500 and its text ends around x 430 (`HINT_AIR`), which leaves a
  ~70 px gap and then an unanchored character with no backing.
- **The T-077 human check failed.** The ticket's screenshot box was still
  open while VERIFICATION.md's Gate 3 line was ticked `[x]` and its
  known-issues note called the pass pending. The 2026-12-04 QA review was
  that pass; all three lines say so now.

## What landed (2026-12-06)

Option A, the ticket's default — keycap badge, same letter.

1. **The badge** (`scenes/main.tscn`): a `StyleBoxFlat_poop_key` on
   `%PoopReady`'s `normal` override — the HUD's own panel navy
   (`0.09, 0.125, 0.2`) at 0.85 alpha, a 1 px border in the panel style's
   warm tone (`1, 0.92, 0.6`) at 0.55, 4 px corners, 6 px side margins. The
   label's rect is 506–532 × 66–90 (26 × 24 px), its text centred both ways.
2. **Nothing else moved.** `_update_poop_ready()` is untouched: text "F",
   font 16, the T-019 outline, the two alphas, the airborne-only visibility.
3. **The gate.** The T-077 leg gains three arms — `badge_ok` (the panel,
   centred text), `cap_row_ok` (on the hint line's row, starting at or past
   the hint box's right edge) and `cap_clear_ok` (no other HUD control's
   rect under it).

## Deviations from the proposal

- **Fixed at the hint box's right edge**, not 8 px after the hint text's
  end: the hint text changes with air, ground and edge state, and the cap
  must not jump when it does.
- The ticket's repro (`{"action":"flap","frames":7}` then `shot`) works; the
  Record's frames use a teleport for a pose that holds.

## Record

**Gate runs (2026-12-06):**

- **Red-before**, the new arms on the pre-badge scene: **1 failure / 177
  passes** — `poop_ready_indicator_tracks_cooldown` reads `badge=false` with
  every T-077 arm green (lit, style, dim, frozen, resumed, relit, hidden,
  air, cooling and restart relight all true).
- **Green**: **178 / 178**, exit 0.
- **Gate 1**: import exit 0 (one accepted "resources still in use at exit"
  line), boot exit 0, zero script errors.
- **Gate 2**: `AUTOPLAY DONE ok=true` at 140 fps, zero script errors.

**One leg bug on the way.** The first red run also read `clear=false`: the
arm counted `ReturnFade` — the HUD's full-screen colour wash — as a
neighbour under the cap. It now ignores any control covering half the view
or more; the red above is on the corrected leg.

**Evidence:** two hidden pilot sessions with the same script — the pre-badge
scene, then the badge — each holding the tree at three moments: ready
(bright), a third of a second after a real poop tap (cooling), and after the
cooldown (relit). The sheet crops the HUD's hint row at 2×.

**The entry-hardware floor (the gate box, 2026-12-06, on `982d255`):** Gate 1
PASS; Gate 1b **178 / 178**; the density leg's windows 530.8 / 536.7 / 539.0 ms
against the 750 ms budget (median 536.7, 42,432 nodes — unchanged from T-245);
Gate 2 `ok=true` at **30 fps — the floor itself** (`fps=30 floor=30`, a PASS).
The badge is one stylebox on one label, and the three box runs before it read
31, 31 and 32, so this is the run-to-run band at its edge rather than a cost —
but the next run deserves a look. `GATE-BOX RESULT: PASS`.

## Acceptance criteria

- [x] In an airborne frame the cue reads as a key badge beside the hint
      line, not as a stray glyph; its lit and cooling states are told apart
      at a glance (a bright cap against a quarter-alpha cap)
- [x] The T-077 behaviour pins stay green (text, font size, outline, alphas,
      grounded-hidden, pause-freeze, restart relight)
- [x] VERIFICATION.md's T-077 Gate 3 line and known-issues note agree with
      each other and with the outcome
- [x] Full Gate 1b green (178 / 178)
- [x] The T-215 entry-hardware floor on the pushed commit — Gate 1b 178 / 178
      at a 537 ms density median, Gate 2 at 30 fps, the floor itself (the Record)
- [ ] Gate 3 (owner): fly, poop, watch the badge through one cooldown

## Verification

Gate 1b — the `poop_ready_indicator_tracks_cooldown` row (VERIFICATION.md).
Gate 3 — the line above. Pilot repro: the teleport and the tap at the top.

## Related

T-230 (the other HUD-layer ticket), T-221 (the compass beside it).
