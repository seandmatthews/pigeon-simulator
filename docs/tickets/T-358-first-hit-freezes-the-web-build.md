# T-358 — The first hit of a run freezes the web build

- **Status:** done (laptop look in PLAYTEST.md) · **Category:** performance · **Value (1-5):** 5 · **Risk (1-5):** 2
- **Depends on:** T-299, T-335, T-341
- **Refs:** `scripts/shader_prewarm.gd`, `ScorePopup.alphabet()`, `Sfx.warm_samples()`

## Why

The owner still feels a stall on the first visitor car in the browser. One frame of about 450 ms
follows the first hit on anything; the second hit costs about 30 ms.

## Cause

The boot draws one of every effect so that the browser compiles its shaders behind the loader. That
rig hangs under the pigeon, which is disabled until the boot ends, and a particle node that cannot
process never steps. The particles' own shaders (the splat burst and the hit ring, two programs each,
about 100 ms apiece) were therefore compiled on the first hit.

## What

- The rig processes even while the pigeon is frozen, and its particles step on every drawn frame.
- The boot draws every character a popup can show. It drew only capitals.
- The boot decodes the sound effects for the browser without playing them.

## Acceptance criteria

- [x] The first hit compiles no shader and costs about what the second does (measured below)
- [x] The particle probes step under a disabled parent, and the boot draws every popup character
      (`shader_prewarm`)
- [x] The boot takes no longer: 15.0 s after, 15.7 s before, in the same browser

## Evidence

Web export in Chromium at 1366×768 on the box, normal frame about 14 ms. Longest frame of the hit:

| First hit on | Before | After | Second hit, after |
| ------------ | ------ | ----- | ----------------- |
| a parked visitor car | 448–480 ms | 29 ms | 28–30 ms |
| a car in a lot | 465 ms | 35–39 ms | 30 ms |
| a visitor on foot | not measured | 34 ms | 25 ms |

Unproven: the owner's laptop and a phone.
