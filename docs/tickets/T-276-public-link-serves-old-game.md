# T-276 — The public play link still serves the game from before Ames

- **Status:** proposed (owner agreed 2026-12-23: after T-270, T-271 and T-272) · **Category:** platform · **Value (1-5):** 5 · **Risk (1-5):** 2
- **Depends on:** T-270, T-271, T-272
- **Refs:** adversarial review 2026-12-23 · T-212 (testing site) · `README.md`

## Why

The public link serves a build from 13 November: the retired procedural city. `main` has no
Ames world, and `ames/campaign` is 410 commits ahead of it. The current game is only on
`/testing/`, so nobody outside the project has seen it.

## What

1. Finish the blockers above and play `/testing/` once on a desktop and once on a phone.
2. Merge `ames/campaign` into `main` and deploy production.
3. Work from `main` with short-lived branches from then on, so the public build stops drifting.

## Acceptance criteria

- [ ] The public link boots into Ames
- [ ] The title screen or credits show the build's date or commit, so a stale build is obvious
- [ ] `README.md` and `AGENTS.md` describe the new branch flow
- [ ] The previous build is kept and can be restored with one documented command

## Verification

Web export section of `VERIFICATION.md`, on the public URL. The timing is
agreed; **confirm with the owner right before merging to `main` and deploying.**
