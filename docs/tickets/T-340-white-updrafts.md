# T-340 — Updrafts are white again, not gold

- **Status:** done (the owner's look is open) · **Category:** visual-design · **Value (1-5):** 3 · **Risk (1-5):** 1
- **Depends on:** T-329
- **Refs:** owner request, 2026-12-28

## Why

T-329 made the updrafts gold so they could be seen from across town. The owner: "In gold they look kind of like the
trees in elden ring that serve as places to go." They should read as moving air, not as a destination.

## What

The streamers are white with a pale blue edge. Everything else T-329 did for visibility stays: the spiral, the minimum
width on screen, no haze, one draw per column.

## Acceptance criteria

- [x] No gold left in a column — the five `updraft` views
- [x] Still easy to find against the sky and the town — the same views, desktop and phone settings
- [x] Owner playtest line

## Verification

`landmark_shots.py updraft`, again with `--phone`; the gate; then the owner flies it.

Gate on `7481f28`: PASS, 232 checks, 58 fps average, 51 in the slowest second.

Tints: core `(1.0, 1.0, 1.0)`, rim `(0.80, 0.90, 1.0)`. White is a little subtler than gold in the pale haze at the
horizon; whether that matters in flight is for the owner to judge.
