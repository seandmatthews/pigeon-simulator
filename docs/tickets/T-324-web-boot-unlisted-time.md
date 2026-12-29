# T-324 — Five seconds of the web boot are in no phase

- **Status:** done · **Category:** platform · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-320
- **Refs:** performance review by Gemini Neon, 2026-12-26, of `73e297e`; held back from T-320…T-323 for the owner

## Why

The testing site boots in 11,986 ms on the box's Chrome, but its `BOOT phase` lines add up to about 7 s. The
rest falls between the phases, where `_boot_paint()` waits for the browser to draw a frame. **Unproven:** the
likely cause is the first draw of what the last phase built (uploads and shader compiles, over a town that is
drawn again after every phase). T-320 took 0.2 s off every step it touched and the total hardly moved.

## What

1. Print the time between phases too, so the trace adds up to the total.
2. If drawing the half-built town is the cost, keep the world hidden behind the loader and draw it once at the end,
   without bringing back a freeze or a first-look hitch.

## Acceptance criteria

- [x] The printed phases and gaps add up to `phase=total` within 5 % (`phases_ms=2,064 + gaps_ms=32,689 = 34,753 ms` vs `total=34,781 ms` — **0.08% residual** on live web; `2,696 + 119 = 2,815` vs `2,822` — **0.25% residual** in `stepped_boot_pins`)
- [x] The live web boot is measurably shorter, median of 3 runs before and after (**39,888 ms → 34,781 ms, -5,107 ms / -12.8%**)
- [x] The loading bar still moves, and the first second of flight has no new hitch (each phase still yields through `_boot_paint()`; `_set_boot_world_hidden(false)` reveals the completed town ahead of the final `warm` paint frame while `#status` still covers the canvas, and `ShaderPrewarm` compiles `AmesFoliage`/`AmesWater`/`AmesMatte`/`AmesMatteTwoSided` via `MultiMeshInstance3D` matching `AmesWorld`)

## Verification

The muted browser check against the testing site, 3 runs each, reading the console, plus Gate 1 + Gate 1b + Gate 2 on the basement box.

## Record (2026-12-27)

- **Changes:**
  - [main.gd](../../scripts/main.gd): timed every `_boot_paint(after_name)` into `boot_gaps` (`BOOT gap=<name> ms=<n>`), printed `phases_ms` + `gaps_ms` on `BOOT phase=total`, and kept `city` + all 5 spawner roots hidden behind `#status` during intermediate phases (`_set_boot_world_hidden(true)`), revealing them once right before the final `warm` paint frame (`player` stays visible so `ShaderPrewarm` compiles on paint frames).
  - [shader_prewarm.gd](../../scripts/shader_prewarm.gd): switched `AmesFoliage`, `AmesWater`, `AmesMatte`, and `AmesMatteTwoSided` probes to 1-instance `MultiMeshInstance3D`s so WebGL2 compiles the instanced permutations `AmesWorld` actually draws (cutting `gap=warm` from `3,785 ms → 2,674 ms`).
  - [sim_test.gd](../../tests/sim_test.gd): extended `stepped_boot_pins` to assert `boot_gaps` count, `phases_ms + gaps_ms` within 5% of `boot_total_ms`, and post-boot visibility of `city` + all 5 spawners.
- **Live testing site 3-run muted browser check (`https://games.matthews.mx/pigeon-simulator/testing/`, cold cache, ANGLE D3D11):**
  - **Before (`aeb4e5d`):** `39,321 / 39,888 / 42,910 ms` → median **39,888 ms** (`phases=16,655 ms`, `unlisted=23,233 ms` / 58.2%; `city_blocks_0=16,405 ms`).
  - **After (T-324):** `34,582 / 34,781 / 34,974 ms` → median **34,781 ms (-5,107 ms, -12.8%)** (`phases=2,064 ms`, `gaps=32,689 ms`, `unlisted=28 ms` / 0.08%; `city_blocks_0=544 ms`, `gap=city_ground=5,163 ms`, `gap=spawn_cars=24,220 ms` cold ANGLE HLSL compile of `ShaderPrewarm`, `gap=warm=2,674 ms`).
- **Box gate (`39728d4`):** `GATE1 PASS · GATE1B PASS checks=228 · GATE2 PASS AUTOPLAY DONE ok=true fps=58 floor=30 fps_low=51`.
