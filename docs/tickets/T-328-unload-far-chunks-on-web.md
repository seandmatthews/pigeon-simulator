# T-328 — The web build never unloads the town behind you

- **Status:** done (a long flight on a real iPhone is open) · **Category:** platform · **Value (1-5):** 3 · **Risk (1-5):** 4
- **Depends on:** T-228
- **Refs:** performance review by Gemini Neon, 2026-12-26, of `73e297e`; held back from T-320…T-323 for the owner

## Why

Streamed chunks stay for the whole session. The full town takes about 330 MB (measured natively). On an iPhone a
long flight may run Safari out of memory. **Unproven:** nobody has seen it happen. The owner asked for it anyway,
2026-12-27: "We should probably unload stuff from memory that we're now far away from, if that's possible."

## What

A chunk is dropped once it is 450 m past the end of the haze from both the bird and the point it is flying to, one at
a time, never in a frame that also mounts one. It mounts again on the way back. The baked records stay, so ground,
bread and signs keep answering everywhere.

## Acceptance criteria

- [ ] A ten-minute flight on a real iPhone, with the result written here
- [x] Memory levels off, nothing leaks, and turning round shows no hole in the town — `streamed_chunks_unload` flies one round trip twice

## Evidence (box, 2026-12-27, phone settings, native build in streamed mode)

After a lap of the whole town: 329 MB kept everything (286 main + 43 video, 457 chunks), 300 MB with unloading
(263 + 37, 107 chunks). So it saves about 30 MB, not 330: T-323 had already made chunks light, and most of what is
left is the engine, the data pack (T-325) and the parts of town that are always there. What matters more is that it no
longer grows with the length of the flight. At most 130 of 555 chunks were loaded at once on the test's route.

## Verification

The owner's phone; `streamed_chunks_unload`.
