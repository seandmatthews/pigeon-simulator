# T-288 — Split sim_test.gd and stop pinning incidental numbers

- **Status:** proposed · **Category:** dev-tooling · **Value (1-5):** 4 · **Risk (1-5):** 3
- **Depends on:** —
- **Refs:** adversarial review 2026-12-23 · `tests/sim_test.gd`

## Why

The harness is one 31,412-line file with 191 scenarios, about as long as the game itself. It
always runs whole; there is no way to run just the scenario you are working on. Many checks
pin exact counts of trees, tiles or instances, so harmless changes to the world break them
and each ticket spends time re-pinning. That teaches people to update numbers instead of
reading failures.

## What

1. Add `--only=<name>` (and a prefix form) to run part of the suite.
2. Split scenarios by area into `tests/sim/*.gd`, sharing one runner and one set of helpers.
3. Go through the exact-count checks. Keep those that are real requirements; turn the rest
   into rules such as "every tree is on land" or "no fewer than N", or delete them.

## Acceptance criteria

- [ ] One scenario can be run alone in under a minute
- [ ] The full run reports the same scenario names as before, minus deletions listed here with reasons
- [ ] No test file is over 3,000 lines
- [ ] Adding one tree to the data breaks at most the determinism check
- [ ] The rule that a crashed scenario fails the run still holds

## Verification

Compare the scenario lists before and after. Break five behaviors on purpose and confirm each is caught.
