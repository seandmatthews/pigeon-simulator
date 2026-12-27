# T-326 — Landmarks draw at any distance

- **Status:** proposed · **Category:** code-optimization · **Value (1-5):** 3 · **Risk (1-5):** 3
- **Depends on:** T-302
- **Refs:** performance review by Gemini Neon, 2026-12-26, of `73e297e`; held back from T-320…T-323 for the owner

## Why

All 187 landmark meshes have no draw distance. On phone settings in Campustown they are 42 of 191 draws and 55,215
of 199,133 triangles (measured), some of them kilometres away. A limit set too close would make a building pop into
the skyline, and recognizable landmarks are the point of T-302.

## What

Give each landmark a distance by its height and width: small ones on phones first, towers and the stadium last.

## Acceptance criteria

- [ ] No landmark visibly pops in on a flight over campus, Campustown and downtown
- [ ] Draws at `campustown_strip` on phone settings measured before and after
- [ ] Owner playtest line for the skyline

## Verification

`landmark_shots.py` before and after, then the owner flies it.
