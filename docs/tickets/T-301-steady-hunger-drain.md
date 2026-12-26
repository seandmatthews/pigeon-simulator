# T-301 — Hunger drains at one steady rate; flapping costs slightly more

- **Status:** done (owner: feel) · **Category:** gameplay · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-005, T-262
- **Refs:** owner 2026-12-24; `scripts/hunger.gd`

## Why

The owner's call: the hunger meter should deplete at the same rate in or out of an updraft,
at the rate an updraft used to give, with flapping very slightly dearer so updrafts matter a
bit more. This replaces the 2026-12-21 "restful soaring" pick in T-262.

## What

| Drain per second | Before | After |
| ---------------- | ------ | ----- |
| Gliding, still air | 0.45 | **0.225** |
| Gliding, full updraft | 0.225 | 0.225 |
| Flapping, still air | 0.90 | **0.99** |
| Flapping, full updraft | 0.45 | **0.99** |
| On the ground | 0.27 | **0.135** |

- `drain_per_second` 0.45 → 0.225, `flap_drain_multiplier` 2.0 → 4.4, `updraft_rest_fraction` removed.
- `grounded_drain_multiplier` stays 0.6, so resting is still the cheapest state. Its absolute
  rate halves along with the glide rate.

## Acceptance criteria

- [x] Six seconds of gliding costs the same inside a full column and outside it (Gate 1b `updraft_lift`, leg b)
- [x] Flapping inside a column costs the full flapping rate (same leg)
- [x] The flapping rate is slightly above the old 0.90/s: 0.99/s, +10% (`ames_hunger_pins`)
- [x] Updrafts matter more: the crossing's hunger lead over a flight without them grows (`updraft_crossing`)
- [x] Gates 1, 1b and 2 green on the box: `6aa707c`, GATE1B checks=216, GATE2 fps=58 (floor 30)

## Record (2026-12-24)

- **Changed requirement, changed assertions:** `updraft_lift` leg b wanted 2.70 outside the
  column and 1.62 on the ground; it now wants 1.35 and 0.81. `ames_hunger_pins` has the new
  drain and flap values. The crossing's bars are unchanged.
- **Red on the old clock:** with the old `hunger.gd`, `updraft_lift` and `ames_hunger_pins`
  both fail (edge glide 2.700, flapping in the core 0.225 against 0.495, grounded 1.620).
- **Spawn to downtown, 16 placements** (`SIM_UPDRAFT_SWEEP=1`; old values from T-262):

  | Hunger left on arrival | Before | After |
  | ---------------------- | ------ | ----- |
  | Without updrafts (about 90 flaps) | 10.6 | 28.5 |
  | With updrafts, worst placement | 29.4 | 60.1 |
  | Worst lead from using updrafts | 18.8 | 31.6 |

- **The sweep still reports `SIM FAIL`** for its column-density floor: 2 reads across the 16
  legs (T-262 recorded 3). Hunger does not touch column placement, and the seeded leg the gate
  runs has none.
- **Side effect:** the whole game is more forgiving, since only flapping got dearer. Whether
  that is still tense enough is the owner's playtest line.
