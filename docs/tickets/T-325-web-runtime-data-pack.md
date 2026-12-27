# T-325 — The web build ships data only the baker reads

- **Status:** proposed · **Category:** platform · **Value (1-5):** 5 · **Risk (1-5):** 3
- **Depends on:** T-295
- **Refs:** performance review by Gemini Neon, 2026-12-26, of `73e297e`; held back from T-320…T-323 for the owner

## Why

`ames_core.bin` is 6.6 MB of the 11.5 MB `index.pck` and takes about 42 MB of memory once loaded (measured on the
box). The running game reads four of its 10,785 building records. Trees, trails and the landcover polygons are for
the baker and the tests. Neon estimates 4.7 MB off the raw pack, over 1 MB off the download and 30–40 MB of memory.

## What

1. The cache baker also writes a runtime pack with only what the game reads; the web export ships that one.
2. Tests, bakes and native runs keep the full pack.
3. Optionally let go of the pack once the world is built.

## Acceptance criteria

- [ ] The sim suite's streamed-world check passes with the runtime pack in place of the full one
- [ ] Reading a key the runtime pack lacks is a loud error, not an empty answer
- [ ] Download size and memory measured before and after on the web build

## Verification

Suite, gate, then a flight round town on the testing site with no console errors.
