# T-348 — Deploy every merge to `main`

- **Status:** done · **Category:** platform · **Value (1-5):** 4 · **Risk (1-5):** 3
- **Depends on:** T-313 (the gate's record), T-316 (the deploy guard)
- **Refs:** `tools/auto-deploy.sh` · `tools/deploy-web.sh` · `.github/workflows/deploy-web.yml`

## Why

The owner asked for it on 2026-12-30: a merge to `main` should reach the public site by itself.

The GitHub workflow cannot do it. Its one run (2026-10-19) failed because the deploy script needs
a `.env.deploy` file, and behind that the web host has only a home-network address.

## What

1. A one-minute timer on the box asks GitHub what `main` holds.
2. For a new commit it runs the full gate, unless a pass is on record for the same content.
3. On a pass it builds and publishes with `tools/deploy-web.sh`, on the box, with no ssh or key.
4. A red gate publishes nothing. It gets a second try, because `density_cpu_budget` measures CPU
   time and goes red when the box is busy.

A self-hosted GitHub runner was turned down: the repo is public, so a pull request could run code
on the box.

## Acceptance criteria

- [x] A new `main` with a green gate is built and published
- [x] A red gate publishes nothing, and stops after two tries; a later pass by hand deploys
- [x] A run with no verdict (busy box, no network) is tried again
- [x] A failed build leaves the old site in place and says so in the log
- [x] The testing site and the trimmed web engine survive a deploy
- [x] The same `main` is deployed once
- [x] The first real merge reaches the public site

## Record (2026-12-30)

- Rehearsed on the box in a throwaway home folder: a local repo stood in for GitHub and a stub for
  the gate; the Godot export and the publish were real. Build and publish took 16 s. With the gate,
  a merge should be live in about 12 to 15 minutes, or in under two when its content already passed.
- `main` (`6543106b`) failed four gates on the night of 2026-12-29 and passed on an idle box:
  `density_cpu_budget` took 521 ms, against 1,143 ms in the last failed run (budget 750).
- The box's package was compared file by file with the live one (`index.pck`, deployed 2026-12-29).
  Nothing is missing. It is 375 KB smaller because the desktop's import cache dates from before
  T-267: the live site still ships the ~14,400-triangle people that ticket cut to 2,000-3,000.
  A changed import script does not make Godot import again. The first box deploy corrects this.
- The desktop's ssh route still works with the changed `deploy-web.sh`: an existing build went to a
  scratch folder on the box.
- **First real merge (`eccc9ae2`):** noticed in under a minute, gate PASS (241 checks, 58 fps, 41 in
  the slowest second), live 14.5 minutes after the push. The live page, script, engine and package
  match the build byte for byte. The build before it is in `~/deploy-backups/pigeon-production-20261230`.
- The same code was first run from the testing site in Chrome on the box, at laptop and phone size:
  it booted, flew and opened the map at 60 fps with no script errors.
- Nothing notifies the owner of a red gate or a failed deploy; `auto-deploy.sh status` tells.
