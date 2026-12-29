# T-286 — Shift is bound to a boost that does not exist

- **Status:** proposed (decided 2026-12-23: remove) · **Category:** flight-control · **Value (1-5):** 2 · **Risk (1-5):** 2
- **Depends on:** —
- **Refs:** adversarial review 2026-12-23 · `project.godot` action `boost` · `tests/sim_test.gd` `GAME_ACTIONS` · `docs/IDEAS.md` B-3

## Why

The action has been declared since the first milestone and no script reads it. Crossing an
8.5 km map at about 14 m/s is slow, so there is a real use for one, but the updrafts (T-262)
may already cover it.

## What

**Owner's decision, 2026-12-23: remove it for now.** Bring it back only if playtests ask for
speed; `docs/IDEAS.md` B-3 keeps the idea.

## Acceptance criteria

- [ ] No `boost` action in `project.godot`
- [ ] The sim checks that name it are updated (`GAME_ACTIONS` and the joypad mapping check)
- [ ] It is removed from "Decided, not built yet" in `docs/DESIGN.md`

## Verification

Gates 1 and 1b.
