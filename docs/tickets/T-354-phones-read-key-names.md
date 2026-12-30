# T-354 — Phones tell the player to press keys

- **Status:** done (phone look in PLAYTEST.md) · **Category:** ui-ux · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-119 (touch controls)
- **Refs:** `Game.speaks_touch()`, `Game.drop_key_names()`, `MainGame._use_touch_words()`

## Why

A phone shows a stick and FLAP and POOP buttons, while the title, the hint line, the pause menu and
the score screen name Space, W/S, A/D, F and Esc.

## What

On phones and tablets every one of those lines names the stick and the buttons, and button labels
lose their key. A laptop with a touchscreen keeps its keys.

## Acceptance criteria

- [x] On a phone no text on the title, HUD, pause menu, settings or score screen names a key
      (`phone_names_touch_controls`)
- [x] A desktop reads exactly what it read before
- [x] Seen on the testing site at phone size, landscape and portrait
