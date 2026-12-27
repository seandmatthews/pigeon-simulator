# T-335 — Updraft spiral mobile geometry/overdraw trims & `AmesMaterials` in `ShaderPrewarm`

- **Status:** done · **Category:** platform · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-299, T-329
- **Refs:** `scripts/ames_updrafts.gd` (`STRIP_SEGMENTS`, `STREAM_SHADER`, `_build_pools`), `scripts/shader_prewarm.gd`, `scripts/ames_materials.gd`, `T-324`.

## Why

Two regressions landed after T-299 (`ShaderPrewarm`) and T-263 (mobile updraft trims):

1. **`AmesUpdrafts` (T-329) mobile vertex & alpha-overdraw cost ([ames_updrafts.gd:120-185](../../scripts/ames_updrafts.gd)):** T-329 upgraded updrafts from 2-triangle billboard quads (`16 tris/column` mobile) to **24-segment (`48-tri`) helix ribbons** (`384 tris/column` mobile, `768` desktop) with `cull_disabled` and `blend_mix`. `STRIP_SEGMENTS := 24` is not lowered on mobile (50 vertices × 8 instances = 400 vertex-shader invocations per column running `sin`/`cos`/`normalize`/`cross`/`smoothstep` every frame), and each column draws a **200 m × 52 m** alpha-blended shaft plus 7–15 overlapping **80 m × 13 m** streamers across full screen height — creating heavy alpha overdraw on mobile fill-rate budgets when several columns align in view.
2. **`ShaderPrewarm` ([shader_prewarm.gd](../../scripts/shader_prewarm.gd)) does not prewarm `AmesMaterials`:** `AmesMaterials` (`facade`, `ground`, `plate`, `water`, `foliage`, `landmark`, `matte`, `matte_two_sided`) landed after T-299, so none of those 8 custom spatial shaders are covered by `ShaderPrewarm`. On WebGL2, each compiles lazily on whichever boot slice or flight frame first displays it (feeding both T-324's unlisted boot paint gaps and potential first-sight hitches when flying into a chunk/landmark/landcover shader for the first time).

## What

1. In `AmesUpdrafts`:
   - Add `MOBILE_STRIP_SEGMENTS := 12` (halving ribbon triangle/vertex count on mobile while preserving the smooth spiral silhouette on phone screens).
   - Remove `cull_disabled` from `STREAM_SHADER` (the vertex shader already billboards every segment `across = normalize(cross(along, to_cam))` facing the camera — check winding so front faces always point at the camera!).
   - Trim far/near invisible fragment overdraw (e.g. skip or early-reject degenerate zero-alpha vertices in vertex shader by collapsing them when `v_alpha < 0.004`, so invisible faded columns/streamers rasterize zero pixels!).
2. In `ShaderPrewarm`:
   - Add tiny proxy probes for the shared `AmesMaterials` materials (`facade()` with `MultiMesh` + `use_custom_data = true`, `ground()`, `plate()`, `water()`, `foliage(not Game.is_mobile())`, `landmark()`, `matte()`, `matte_two_sided()`), sharing the exact cached `ShaderMaterial`s so WebGL2 compiles them once during the loader screen.
   - Update `shader_prewarm` Gate 1b scenario to assert coverage of `AmesMaterials` probes and zero leaks.

## Acceptance criteria

- [x] Mobile updraft ribbons use `MOBILE_STRIP_SEGMENTS := 12` (50% fewer vertices/tris: 24 tris/ribbon vs 48 desktop) and collapse zero-alpha/faded strips (`strip_fade < 0.004` on per-strip constant fade terms) so invisible columns and close-in shafts rasterize zero fragments
- [x] `STREAM_SHADER` drops `cull_disabled` (strip triangles re-wound clockwise toward the camera in `_make_strip()`; verified mathematically in `updraft_perf_budget` and visually on the box via `pigeon-pilot` session `t335` with intact 360° helix loops and central shaft)
- [x] `ShaderPrewarm` prewarms every `AmesMaterials` shader variant (`facade`, `ground`, `plate`, `water`, `foliage`, `landmark`, `matte`, `matte_two_sided`) with zero leaked nodes (`probes=18`, `leaked_juice=0`, `leaked_poops=0`)
- [x] Gate 1 + Gate 1b + Gate 2 green on the basement box

## Verification

Run Gate 1 + Gate 1b (`shader_prewarm` + `updraft_lifecycle`) + Gate 2 on the basement box; visually verify updraft spirals from multiple camera angles via pilot shots.

## Record (2026-12-27)

- **`AmesUpdrafts`:** `MOBILE_STRIP_SEGMENTS := 12` (halves mobile ribbon geometry from 48 → 24 tris/strip, 384 → 192 tris/column); `_make_strip()` flipped to CW front-face winding (`[k-2, k, k-1, k-1, k, k+1]`); `STREAM_SHADER` dropped `cull_disabled` and collapses strips with `strip_fade < 0.004` to origin in `vertex()` (zero fragment overdraw for faded columns and close-in shafts).
- **`ShaderPrewarm`:** expanded from 10 → 18 probes adding all 8 `AmesMaterials` variants (`AmesFacade` via custom-data `MultiMesh`, `AmesGround`, `AmesPlate`, `AmesWater`, `AmesFoliage`, `AmesLandmark`, `AmesMatte`, `AmesMatteTwoSided`), sharing cached `ShaderMaterial`s with zero leaks (`shader_prewarm` PASS).
- **Visual check (`pigeon-pilot` session `t335`):** staged updraft at `(380, -450)` viewed from `(380, 60, -250)` rendered clean, unbroken golden spiral streamers and soft central shaft with `cull_disabled` removed.
- **Box gate (`a75bf44`):** `GATE1 PASS · GATE1B PASS checks=227 · GATE2 PASS AUTOPLAY DONE ok=true fps=58 floor=30 fps_low=51`.
