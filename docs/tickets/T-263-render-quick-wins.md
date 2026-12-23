# T-263 — Universal & mobile render quick wins: 2-tri flat quads, shadow PCF, tree backface culling, far clip, updraft & material trims

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 5 · **Risk (1-5):** 1
- **Depends on:** T-209, T-215, T-262
- **Refs:** 2026-12-23 performance re-review following `6e0ebbd` (mobile 30 fps tier) and T-262 (thermals).

## Why

After the initial mobile tier (`6e0ebbd`), six low-risk GPU/render inefficiencies remain across both PC and mobile WebGL2:
1. Flat ground strips (`Ribbons`, `CampusLawn/PathRibbons`, `Intersections/CrosswalkPaint` & `StopLines`, `StadiumLots/LotMarkings`, `Lake/PaleEdge`) instance a 12-triangle `BoxMesh` (`FLAT_THICKNESS = 0.02` m), drawing 5 unseen faces per quad (~350k–400k wasted tris/frame on PC, ~50k–80k on mobile).
2. Directional shadow filtering stays at Godot's default `SHADOW_QUALITY_SOFT_LOW` multi-tap PCF on mobile/web even after dropping shadow splits and atlas size.
3. `TREE_SWAY_SHADER_CODE` uses `render_mode cull_disabled`, shading back faces on all 7,189 closed-solid trees, and evaluates two `sin()` calls per vertex even on mobile.
4. Desktop `Camera3D.far` is still `4000 m` while opaque fog ends at `2400 m`, letting `Placeholders` and `Hero*` landmarks render behind 100% opaque fog.
5. T-262 `AmesUpdrafts` billboards use `cull_disabled`, shade fully transparent quad corners, render 16 large (up to 12 m × 12 m) alpha-blended quads per column on mobile, allocate 24 separate identical `CylinderShape3D`s, and write `life_strength` twice per update.
6. `SignText._build()` allocates a brand-new `StandardMaterial3D` per sign (~260+ duplicates, including 164 identical green street blades), and `AmesWorld._make_vertex_color_material()` allocates duplicate matte materials across meshes.

## What

1. **2-tri top quad mesh (`_flat_quad_mesh`)**: add a unit 1×1 top-face quad at local `y = +0.5` (normal `+Y`, single-sided upward) in `AmesWorld` and use it for `_flats_multimesh`, `CampusLawn/PathRibbons`, `Intersections/CrosswalkPaint` & `StopLines`, `StadiumLots/LotMarkings`, and `Lake/PaleEdge`. Exact y-stack, transforms, AABBs, and Gate 1b `xfs`/`instance_count` pins stay untouched.
2. **Directional shadow soft-filter quality**: set `RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)` in `Main._apply_mobile_diet()` and `SHADOW_QUALITY_SOFT_VERY_LOW` in `Main._apply_web_diet()` (desktop web).
3. **Tree winding & mobile shader**: fix crown/trunk triangle winding in `AmesWorld._make_tree_mesh()` to outward clockwise front-faces, remove `cull_disabled` from `TREE_SWAY_SHADER_CODE`, and use a static matte vertex-color material (zero trig) on mobile.
4. **Desktop far clip**: set `Camera3D.far = 2500.0` in `scenes/player.tscn` (100 m past the 2400 m opaque fog wall; mobile still overrides to `1150.0`).
5. **Updrafts trims (`scripts/ames_updrafts.gd`)**: drop `cull_disabled` on camera-facing billboards, add corner `discard` (`if (r > 0.98) discard;`), use `MOBILE_STREAM_INSTANCES = 8` on mobile (desktop stays 16), share 1 `CylinderShape3D` across all 24 pool areas, and remove duplicate `set_shader_parameter("life_strength", ...)` writes.
6. **Material deduplication**: cache `SignText` materials by `(color, lit, emission)` and share `AmesWorld`'s matte vertex-color `StandardMaterial3D`.

## Acceptance criteria

- [ ] Flat ground/paint families render via 2-tri top quad (`_flat_quad_mesh`) with identical visual stack and all Gate 1b pins green
- [ ] Mobile sets `SHADOW_QUALITY_HARD`; desktop web sets `SHADOW_QUALITY_SOFT_VERY_LOW`
- [ ] Tree meshes pass outward winding check without `cull_disabled`; mobile trees skip vertex sway trig
- [ ] Desktop `Camera3D.far = 2500.0`
- [ ] Updrafts drop `cull_disabled`, discard transparent quad corners, use 8 instances on mobile, share 1 `CylinderShape3D`, and avoid redundant uniform writes
- [ ] `SignText` and `AmesWorld` share cached materials
- [ ] Full Gate 1 + Gate 1b + Gate 2 green on the basement box

## Record (2026-12-23)

- Landed all six render quick wins (`_flat_quad_mesh` 2-tri top quad with `_ensure_positive_det` winding guard, `SHADOW_QUALITY_HARD` on mobile / `SHADOW_QUALITY_SOFT_VERY_LOW` on desktop web, outward CW crown winding + backface culling + static mobile tree material, `Camera3D.far = 2500.0`, updrafts `cull_disabled` removal + corner `discard` + `MOBILE_STREAM_INSTANCES = 8` + shared `CylinderShape3D` + deduped `life_strength` writes, `SignText._material_cache` + `AmesWorld._matte_vc_mat`).
- Verified on the basement box: Gate 1 clean, Gate 1b **204 PASS / 0 FAIL / 0 SCRIPT ERROR**, Gate 2 **ok=true, fps=58** on Intel HD 530 (up from 29–30 fps).
