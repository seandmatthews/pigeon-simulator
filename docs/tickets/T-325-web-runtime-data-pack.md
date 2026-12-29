# T-325 — The web build ships data only the baker reads

- **Status:** done · **Category:** platform · **Value (1-5):** 5 · **Risk (1-5):** 3
- **Depends on:** T-295
- **Refs:** performance review by Gemini Neon, 2026-12-26, of `73e297e`; held back from T-320…T-323 for the owner

## Why

`ames_core.bin` is 6.6 MB of the 11.5 MB `index.pck` and takes about 42 MB of memory once loaded (measured on the
box). The running game reads four of its 10,785 building records. Trees, trails and the landcover polygons are for
the baker and the tests. Neon estimates 4.7 MB off the raw pack, over 1 MB off the download and 30–40 MB of memory.

## What

1. The cache baker also writes a runtime pack with only what the game reads; the web export ships that one.
2. Tests, bakes and native runs keep the full pack.
3. Optionally let go of the pack once the world is built.

## Acceptance criteria

- [x] The sim suite's streamed-world check passes with the runtime pack in place of the full one (`runtime_data_pack` + `streamed_world_matches`: placement, `ground_height()`, `CommercialLots`, `Parking`, `DowntownFabric` all match 100%)
- [x] Reading a key the runtime pack lacks is a loud error, not an empty answer (`trails`, `trees`, `trees_planted`, `trees_street`, `landcover.polygons`, and omitted `building_by_id()` all emit `push_error(...)`, verified in `runtime_data_pack`)
- [x] Download size and memory measured before and after on the web build (recorded below)

## Verification

Suite, gate, then a flight round town on the testing site with no pack/script console errors.

## Record (2026-12-27)

- **Changes:**
  - [ames_data_pack.gd](../../scripts/ames_data_pack.gd): added `PACK_RUNTIME_PATH` (`res://data/ames/ames_runtime.bin`, magic `AMESPKR1`), `build_runtime_pack()` (omits `trails`, `trees`, `trees_planted`, `trees_street`, `landcover.polygons`/`infields`, and filters `buildings` from `10,785 → 4` runtime-queried buildings), loud `push_error()` guards on omitted keys, `force_runtime_pack` test seam, and `release_boot_layers()` (called post-boot in [main.gd](../../scripts/main.gd) when `is_runtime_pack` is true, keeping only `_pois` and `_core_rect` warm for `PigeonMap`).
  - [bake_pack_cache.gd](../../tools/bake_pack_cache.gd): generates both `data/ames/ames_core.bin` and `data/ames/ames_runtime.bin` deterministically from `ames_core.json`.
  - [export_presets.cfg](../../export_presets.cfg): ships `data/ames/ames_runtime.bin` (and excludes `ames_core.bin` / `ames_core.json`) in the Web export.
  - [sim_test.gd](../../tests/sim_test.gd): added `runtime_data_pack` Gate 1b scenario.
- **Measured before / after:**
  - **Pack binary:** `ames_core.bin` `6,935,960 B` → `ames_runtime.bin` **`1,961,388 B` (-4,974,572 B / -71.7%)**, buildings `10,785 → 4`.
  - **In-memory pack tree (Gate 1b):** `43,215,040 B` (`41.2 MB`) → **`11,110,100 B` (`10.6 MB`, -30.6 MB / -74.3% during boot)**, then released post-boot via `release_boot_layers()` leaving `< 0.1 MB` resident for `PigeonMap`.
  - **Web `index.pck` download:** raw `11,550,872 B` → **`6,579,628 B` (-4.97 MB / -43.0%)**; gzip wire `4,742,464 B` → **`3,892,625 B` (-850 KB / -17.9%)**.
  - **Live testing site boot (`city_ground`):** `61 ms → 28 ms` (-54%), zero `AmesDataPack` / script errors (the 1 pre-existing excluded-`carkit/Textures/colormap.png` engine message is unchanged).
- **Box gate (`1222fa6`):** `GATE1 PASS · GATE1B PASS checks=229 · GATE2 PASS AUTOPLAY DONE ok=true fps=58 floor=30 fps_low=51`.
