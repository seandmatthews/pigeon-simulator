# T-290 — 81 finished tickets still have unticked criteria

- **Status:** proposed · **Category:** dev-tooling · **Value (1-5):** 3 · **Risk (1-5):** 1
- **Depends on:** —
- **Refs:** adversarial review 2026-12-23 · `AGENTS.md` Tickets · `docs/tickets/README.md` · local `.zcode/workflows/`

## Why

81 of 223 done tickets carry 141 empty boxes. For T-225, T-228 and T-263–T-269, none are
ticked, and all nine landed in one commit. Nobody can tell which criteria were met, skipped
or forgotten; T-271 is one that was not met.

The local ticket workflows also still tell agents to add every feature to `VERIFICATION.md`,
which is how it reached 472 KB.

## What

1. For each empty box: tick it with evidence, move it to `docs/PLAYTEST.md` if only the owner
   can judge it, strike it out with a reason, or open a ticket. Start with the nine above.
2. Add a small script, run by the gate runner, that fails when a `done` ticket has an empty
   box or its index row disagrees with its file.
3. Update the prompts in `.zcode/workflows/pigeon-sweep.dwf.ts` and
   `pigeon-ticket-pipeline.dwf.ts` to match the new docs: scenarios are documented in the
   harness, owner lines go in `docs/PLAYTEST.md`, and `VERIFICATION.md` is not extended.
4. Check T-149–T-161 against the current game and close the ones that no longer apply.

## Acceptance criteria

- [ ] The script reports no empty boxes in done tickets
- [ ] The script fails on a deliberately broken ticket
- [ ] Neither workflow tells an agent to add rows to `VERIFICATION.md`
- [ ] T-149–T-161 each have a current status

## Verification

Run the script on the tree and on the broken example.
