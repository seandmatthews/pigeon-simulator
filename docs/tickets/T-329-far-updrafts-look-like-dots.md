# T-329 — Updrafts seen from afar look like pale dots

- **Status:** proposed · **Category:** visual-design · **Value (1-5):** 2 · **Risk (1-5):** 2
- **Depends on:** T-318
- **Refs:** performance review by Gemini Neon, 2026-12-26, of `73e297e`; held back from T-320…T-323 for the owner

## Why

Both reviewers in T-302's third naming test took a distant updraft for a rendering fault: from far off its streams
shrink to a string of pale discs in the sky.

## What

Make a distant updraft read as rising air, or fade it out sooner.

## Acceptance criteria

- [ ] In the shots of `welch_street` and `central_campus_air` the column no longer reads as loose dots
- [ ] It is still easy to find when flying towards it
- [ ] Owner playtest line

## Verification

`landmark_shots.py welch_street central_campus_air`; then the owner flies it.
