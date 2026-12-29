# T-329 — Updrafts seen from afar look like pale dots

- **Status:** done (the owner's look is open) · **Category:** visual-design · **Value (1-5):** 2 · **Risk (1-5):** 2
- **Depends on:** T-318
- **Refs:** performance review by Gemini Neon, 2026-12-26, of `73e297e`; held back from T-320…T-323 for the owner

## Why

Both reviewers in T-302's third naming test took a distant updraft for a rendering fault: from far off its streams
shrink to a string of pale discs in the sky. The owner, 2026-12-27, on a phone: "The updrafts need to be more
visually significant."

## What

A column is now warm gold streamers winding up around a soft shaft of light, along the path the ride flies. A streamer
keeps a minimum width on screen, and columns take no haze, so they stand out as beacons. Still one draw per column.

## Acceptance criteria

- [x] The column no longer reads as loose dots — `updraft_near`, `_mid`, `_far`, `_above`, `_inside`, new views that stand a column in a fixed place
- [x] It is easy to find — a spiral at 850 m on phone settings, and in the web build in an emulated phone
- [x] Owner playtest line

## Verification

`landmark_shots.py --phone updraft`; then the owner flies it.
