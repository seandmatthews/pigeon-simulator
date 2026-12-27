# T-328 — The web build never unloads the town behind you

- **Status:** proposed · **Category:** platform · **Value (1-5):** 3 · **Risk (1-5):** 4
- **Depends on:** T-228
- **Refs:** performance review by Gemini Neon, 2026-12-26, of `73e297e`; held back from T-320…T-323 for the owner

## Why

Streamed chunks stay for the whole session. The full town takes about 330 MB (measured natively). On an iPhone a
long flight may run Safari out of memory. **Unproven:** nobody has seen it happen.

## What

First fly across town on a real iPhone for ten minutes. If Safari reloads the page, unload chunks far behind the bird
and mount them again on the way back.

## Acceptance criteria

- [ ] A ten-minute flight on a real iPhone, with the result written here
- [ ] If unloading is built: memory levels off, nothing leaks, and turning round shows no hole in the town

## Verification

The owner's phone; then a scenario that mounts, unloads and mounts again.
