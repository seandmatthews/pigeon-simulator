# T-324 — Five seconds of the web boot are in no phase

- **Status:** proposed · **Category:** platform · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-320
- **Refs:** performance review by Gemini Neon, 2026-12-26, of `73e297e`; held back from T-320…T-323 for the owner

## Why

The testing site boots in 11,986 ms on the box's Chrome, but its `BOOT phase` lines add up to about 7 s. The
rest falls between the phases, where `_boot_paint()` waits for the browser to draw a frame. **Unproven:** the
likely cause is the first draw of what the last phase built (uploads and shader compiles, over a town that is
drawn again after every phase). T-320 took 0.2 s off every step it touched and the total hardly moved.

## What

1. Print the time between phases too, so the trace adds up to the total.
2. If drawing the half-built town is the cost, keep the world hidden behind the loader and draw it once at the end,
   without bringing back a freeze or a first-look hitch.

## Acceptance criteria

- [ ] The printed phases and gaps add up to `phase=total` within 5 %
- [ ] The live web boot is measurably shorter, median of 3 runs before and after
- [ ] The loading bar still moves, and the first second of flight has no new hitch

## Verification

The muted browser check against the testing site, 3 runs each, reading the console.
