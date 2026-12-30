# T-351 — A slightly fatter pigeon

- **Status:** done (owner look in PLAYTEST.md) · **Category:** art · **Value (1-5):** 2 · **Risk (1-5):** 1
- **Depends on:** T-270 (the project's own bird)
- **Refs:** `tools/build_pigeon.py` (`body_field`, `FOLD`)

## Why

The owner, 2026-12-30: "can we make the pigeon slightly fatter?"

## What

Widen the body and chest by about 14 % and deepen the belly, in the generator. The folded wings
sit 1 cm further out so the body does not poke through them. Head, legs, wings and length stay.

## Acceptance criteria

- [x] The bird is visibly rounder standing and gliding, and only slightly (stills before and after)
- [x] The folded wings still lie on the body, with no body showing through
- [x] The collider is unchanged, so flight and landings are too: the body is 0.18 m wide inside the
      0.21 m sphere
- [x] `pigeon_model_visual` and the flight, landing, restart and game-over scenarios pass

## Record (2026-12-30)

| Pose | Measure | Before | After |
| ---- | ------- | ------ | ----- |
| Standing | width | 0.208 m | 0.228 m |
| Gliding | height | 0.212 m | 0.219 m |
| Gliding | wingspan | 0.668 m | 0.668 m |

Built with Blender 5.2.2: `blender -b --factory-startup -P tools/build_pigeon.py -- --out
assets/models/pigeon/pigeon.glb`. Seen in the game standing, gliding and turning.
