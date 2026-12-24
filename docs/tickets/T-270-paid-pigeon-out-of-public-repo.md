# T-270 — The paid pigeon model is downloadable from the public repo

- **Status:** blocked (only GitHub support can purge the old commits) · **Category:** platform · **Value (1-5):** 5 · **Risk (1-5):** 3
- **Depends on:** T-229; the new pigeon model (landed here)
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

- [x] The old raw file URL returns 404 to a logged-out visitor, by branch
- [ ] The same URL returns 404 by old commit ID. **Still 200 on 2026-12-23:** GitHub keeps
  unreachable commits until its support team purges them. The owner has to ask.
- [x] No tracked file references `muteassets` except closed tickets and references
- [x] The new model's source and license are recorded in `assets/CREDITS.md`
- [x] Gates 1, 1b and 2 pass with the new model

## Verification

Fetch the old URLs logged out, by branch and by old commit ID.

## What landed (2026-12-23)

- **Model:** `tools/build_pigeon.py` builds the mesh, plumage, rig and six clips in Blender.
  Stills: `docs/references/t-270-own-pigeon/`.
- **Collider:** the sphere went from 0.13 m to 0.105 m to fit the slimmer bird. That size
  sank into the ground on fast landings, so the floor snap is now 0.03 m and the flight
  sub-step 0.15 m. The speed kept on a hard contact (`IMPACT_SPEED_KEPT` 0.4 above 15 m/s)
  is tuned to the old skid: 113 m against 123 m, summed over 80 dives.
- **Known leftover:** 1 of 160 top-speed dives still dips under the lawn for 5 ticks
  (0.38 m) before settling. The old collider did it 3 times, down to 0.69 m.
- **History:** the folder is gone from `ames/campaign`, `feature/t-221`, `feature/t-222` and
  `feature/t-262`; 189 commits changed ID, starting at `c8bac28` (now `625d088`). `main` never
  held the asset and did not change. Commit IDs quoted in older tickets from that date on are
  the old ones.
- **Gates:** box gate PASS on `2546593`: import and boot, 204 sim checks, autoplay at 58 fps.
