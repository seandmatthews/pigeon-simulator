# T-316 — Production can be deployed from any branch, tested or not

- **Status:** done · **Category:** platform · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-313 (the gate's record)
- **Refs:** `tools/deploy-web.sh` · `tools/gate-box.sh` · T-306, T-307

## Why

The guide says production deploys from `main` only, but nothing checked it. An untested branch, or
uncommitted edits, would have gone live without a word.

## What

1. The gate runner records each full run in `~/gate-runs/results.log` on the box.
2. A production deploy stops before it builds or contacts the site unless the checkout is clean,
   on `main`, equal to `origin/main`, and its content has a gate pass on record.
3. `DEPLOY_UNCHECKED=1` overrides, with a warning. A testing deploy takes anything.

## Acceptance criteria

- [x] Refused: never gated, gate failed, uncommitted changes, another branch, not pushed
- [x] Accepted: pushed `main` with a pass; any branch to the testing site; the override
- [x] A refused deploy builds and publishes nothing
- [x] A full gate run writes its record

## Record (2026-12-26)

- Run in a scratch checkout with `ssh`, `scp`, `curl` and DNS replaced by stand-ins that log calls.
- The gate run on `50b8b01`: PASS, 219 checks, 57 fps on average and 46 in the slowest second,
  and one line in `results.log`.
- The next production deploy needs `python tests/tools/box.py gate main` first: no pass is on
  record for the current `main`.
- `SKIP_BUILD=1` publishes a build made earlier, and the script cannot tell which commit it came
  from. It says so in its output.
- **Unproven:** a real deploy with this version, and one from the GitHub Actions workflow.
