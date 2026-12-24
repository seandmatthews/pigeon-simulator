# T-270 — The paid pigeon model is downloadable from the public repo

- **Status:** doing (separate thread, branch `feature/t-270`) · **Category:** platform · **Value (1-5):** 5 · **Risk (1-5):** 3
- **Depends on:** T-229; the new pigeon model (in progress separately)
- **Refs:** adversarial review 2026-12-23 · `assets/models/muteassets_pigeon/LICENSE.txt` · T-224, T-229

## Why

The GitHub repo is public. On 2026-12-23, `pigeon.glb` (414 KB) and its texture could be
downloaded without logging in. The license allows shipping the model inside the game but
forbids putting it in "public repositories". It has been in the history since 2026-11-29,
so deleting the file alone does not fix it.

## What

1. **Exposure until then:** the owner chose on 2026-12-23 to leave the repo public for the
   short time until step 3 is done.
2. **Replace:** land the new pigeon through `scenes/pigeon_visual.tscn` and
   `scripts/pigeon_visual.gd`, then delete `assets/models/muteassets_pigeon/` and its
   `assets/CREDITS.md` entry. Move the sim scenarios that name the old model to the new one.
3. **History (owner decided 2026-12-23: rewrite):** remove the folder from all history and
   force-push. The rewrite changes every commit ID after 2026-11-29,
   so every clone, worktree and box checkout must be re-cloned. GitHub can keep old commits
   reachable by ID until its support team purges them.

## Acceptance criteria

- [ ] The old raw file URL returns 404 to a logged-out visitor, by branch and by old commit ID
- [ ] No tracked file references `muteassets` except closed tickets and references
- [ ] The new model's source and license are recorded in `assets/CREDITS.md`
- [ ] Gates 1, 1b and 2 pass with the new model

## Verification

Fetch the old URLs logged out, by branch and by old commit ID.
