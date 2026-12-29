# T-326 — Landmarks draw at any distance

- **Status:** done, with T-330 · **Category:** code-optimization · **Value (1-5):** 3 · **Risk (1-5):** 3
- **Depends on:** T-302
- **Refs:** performance review by Gemini Neon, 2026-12-26, of `73e297e`; held back from T-320…T-323 for the owner

## Why

All 187 landmark meshes have no draw distance. On phone settings in Campustown they are 42 of 191 draws and 55,215
of 199,133 triangles (measured), some of them kilometres away. A limit set too close would make a building pop into
the skyline, and recognizable landmarks are the point of T-302.

## What

Give each landmark a distance by its height and width: small ones on phones first, towers and the stadium last.

## Acceptance criteria

- [x] No landmark pops in: each stops drawing 200 m past the point where the haze is complete, by size of chunk, not by height
- [x] Draws on phone settings are in T-330; they went up a little, because more town is now drawn
- [x] Owner playtest line — the T-330 one

## Verification

`landmark_shots.py` before and after, then the owner flies it.
