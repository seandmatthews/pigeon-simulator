# T-272 — The web build loses downtown's cornices and most rooftop bread

- **Status:** proposed · **Category:** platform · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-228
- **Refs:** adversarial review 2026-12-23 · T-176 (roof bread), T-192 (downtown fabric), T-228 · `scripts/ames_world.gd` `_collect_roof_spots`, `_append_roof_spots`, `_collect_fabric_row_slots`, `_build_downtown_fabric`

## Why

Chunks hand over their rooftops and shopfronts as they load, but the features built from
those lists are built **once**, at boot. When chunks stream in later, their entries arrive
after the build and are ignored. Measured headless on 2026-12-23, with downtown loaded in
both cases:

| | All chunks at boot (desktop) | Streamed (web) |
| - | - | - |
| Main Street cornices | 48 | 0 |
| Rooftop bread spots | 8,855 | 227 |

Web players get a plainer downtown and far less food.

## What

Build these per chunk when the chunk mounts, instead of once at boot. Then check every other
list that `_build_chunk_from_text` fills for the same mistake.

## Acceptance criteria

- [ ] With every chunk mounted by streaming, cornice and roof-bread counts equal the desktop build's
- [ ] Mounting a chunk adds its features once only
- [ ] A sim scenario compares a fully streamed world with a resident one and fails on today's code
- [ ] The ticket lists every deferred list that was checked, and the result for each

## Verification

Gate 1b scenario above; Gates 1 and 2 stay green.
