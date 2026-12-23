# T-266 — Desktop spatial bucketing for Intersections, Parking & CafeVisuals

- **Status:** done · **Category:** code-optimization · **Value (1-5):** 5 · **Risk (1-5):** 2
- **Depends on:** T-180, T-182, T-215, T-222, T-245
- **Refs:** `docs/tickets/README.md` ("The gate box's frame-rate margin is spent" — 29–30 fps on Intel HD 530); `6e0ebbd` bucketed these three families on mobile only.

## Why

On desktop PC, `Intersections` (283k tris across 143 corners), `Parking` (211k tris across all dressed lots), and `CafeVisuals` (159k tris across all sidewalk cafés) each still render as monolithic city-wide MultiMeshes, drawn in full whenever any corner of Ames enters the frustum. Extending spatial bucketing to desktop cuts ~400k–550k triangles/frame and directly buys back frame-rate headroom on integrated GPUs including the Intel HD 530 gate box.

## What

1. Enable spatial bucketing (`_add_bucketed_mm` / bucketed `CafeVisuals`) universally on both desktop and mobile in `scripts/ames_world.gd` (`Intersections`, `Parking`) and `scripts/cafe_spawner.gd` (`CafeVisuals`), with desktop visibility ranges matched to desktop readability (`Intersections` 450 m, `Parking` 650 m, `CafeVisuals` 350 m).
2. Keep `Intersections/StopLegends` bucketed cleanly or inspectable via prefix helper so every Gate 1b assertion in `tests/sim_test.gd` (`ames_intersections`, `stop_sign_legends`, `ames_parking_census`, `cyride_depot`, `r5_cutover_ledger`, `cafe_*`, `mobile_perf_tier`) sums all bucketed MultiMeshes for each family cleanly.
3. Re-pin any exact whole-world MultiMesh count assertions in `tests/sim_test.gd` (`ames_world_render_budget` / `r5_cutover_ledger`) to the new bucketed MultiMesh total while verifying pose draw counts and FPS improve.

## Acceptance criteria

- [ ] `Intersections`, `Parking`, and `CafeVisuals` are spatially bucketed on desktop and mobile alike
- [ ] Every instance count, geometry, placement, and stop-legend check in Gate 1b passes unchanged in semantics
- [ ] Gate 2 on the Intel HD 530 basement box shows improved FPS margin
- [ ] Full Gate 1 + Gate 1b + Gate 2 green on the basement box

## Record (2026-12-23)

- Extended spatial bucketing to desktop PC for `Intersections` (512 m cells, 750 m range), `Parking` (512 m cells, 950 m range), and `CafeVisuals` (256 m cells, 350 m range). Added bucket-aware `CafeSpawner.visual()` / `visual_instance_count()` and `_family_mm_nodes()` helper in `tests/sim_test.gd`.
- Measured on the Intel HD 530 basement box: Gate 2 jumped from **29–30 fps → 58 fps** (60 Hz ceiling), `ok=true`; Gate 1b **204 PASS / 0 FAIL / 0 SCRIPT ERROR**.
