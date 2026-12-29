# T-272 — The web build loses downtown's cornices and most rooftop bread

- **Status:** done · **Category:** platform · **Value (1-5):** 4 · **Risk (1-5):** 2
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

*(Done differently: see Result.)* Build these per chunk when the chunk mounts, instead of once at boot. Then check every other
list that `_build_chunk_from_text` fills for the same mistake.

## Acceptance criteria

- [x] With every chunk mounted by streaming, cornice and roof-bread counts equal the desktop build's
- [x] Mounting a chunk adds its features once only
- [x] A sim scenario compares a fully streamed world with a resident one and fails on today's code
- [x] The ticket lists every deferred list that was checked, and the result for each

## Verification

Gate 1b scenario above; Gates 1 and 2 stay green.

## Result

The cause was wider than cornices and roof bread. All placement runs once at boot and asks
the chunks where buildings are, so for most of the town the answer was "nothing here".

Building features per chunk would have fixed two of the symptoms. Instead the whole town's
records are baked into `data/ames/chunk_records.bin` (410 KB, about 200 KB compressed) by
`tools/bake_chunk_records.tscn`, and a streamed world loads them before placing anything.
Desktop still files its own.

What chunks file, and what the web build got wrong without it:

| Record | Read by | On the web before |
| ------ | ------- | ----------------- |
| building tops (`_chunks`, `_ground_polys`) | bread, café tables, benches, parking, updrafts | cafés in other places, 9,052 parked cars instead of 8,739, 605 rooftop-updraft values instead of 3,485, bread inside buildings |
| `_roof_spots`, `_hero_roof_tops` | roof bread | mostly missing |
| `_fabric_row_slots` | Main Street cornices | missing |
| `_stadium_pitch_center` | tailgates | no tents, RVs, tables or flags |
| sign walls (read from chunk files, which the web build doesn't ship) | venue signs, plaques | nearly all missing |
| `_campanile_cap` | the campanile's crumb | fine: in the spawn area |
| `_tree_crowns` | lunch benches | fine: they all stand in the spawn area. Left out (230 KB) |
| hero part lists | reports and tests only | fine: filled as chunks mount |

- Sim row `streamed_world_matches` compares a streamed world with a resident one at boot and
  fully streamed, and fails if the baked file is stale. It fails with the records turned off.
- **The sign fault froze the web build.** An exported build of `ames/campaign` at `e36fe00`
  never got past the loader in a real browser: the tab hung in the step that builds venue
  signs, on every try. With this fix the same browser is flying about 8 to 14 s after the
  Fly press. Only an exported build shows it, so T-273 should keep that check.
- Start-up cost of placing the whole town: the seven boot steps before the signs took 1.8 s
  before, and 1.9 s and 2.2 s in two runs after.
- Gates 1, 1b (215 checks) and 2 (58 fps) pass on the box at `06d5b690`.
