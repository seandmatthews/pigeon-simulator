# T-340 — Updrafts are white again, not gold

- **Status:** doing · **Category:** visual-design · **Value (1-5):** 3 · **Risk (1-5):** 1
- **Depends on:** T-329
- **Refs:** owner request, 2026-12-28

## Why

T-329 made the updrafts gold so they could be seen from across town. The owner: "In gold they look kind of like the
trees in elden ring that serve as places to go." They should read as moving air, not as a destination.

## What

The streamers are white with a pale blue edge. Everything else T-329 did for visibility stays: the spiral, the minimum
width on screen, no haze, one draw per column.

## Acceptance criteria

- [ ] No gold left in a column — the five `updraft` views
- [ ] Still easy to find against the sky and the town — the same views, desktop and phone settings
- [ ] Owner playtest line

## Verification

`landmark_shots.py updraft`, again with `--phone`; the gate; then the owner flies it.
