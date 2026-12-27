# T-327 — Traffic is the biggest cost of a physics tick

- **Status:** proposed · **Category:** code-optimization · **Value (1-5):** 4 · **Risk (1-5):** 3
- **Depends on:** T-264
- **Refs:** performance review by Gemini Neon, 2026-12-26, of `73e297e`; held back from T-320…T-323 for the owner

## Why

A physics tick takes 12.0 ms near traffic and 4.1 ms with the cars off (measured on the box). A phone is slower, so
traffic alone could miss 30 fps there. Settled parked cars still cost about 2.4 ms of it.

## What

1. Let a settled parked car stop its physics tick. Splats, horns and the panic drive must still work.
2. Owner's choice: fewer than 26 moving cars on phones.

## Acceptance criteria

- [ ] Physics time near traffic measured before and after, median of 3
- [ ] The parked car and traffic scenarios pass unchanged
- [ ] The owner has decided the phone's car count

## Verification

`tests/tools/storm_probe.tscn` on the box; the suite.
