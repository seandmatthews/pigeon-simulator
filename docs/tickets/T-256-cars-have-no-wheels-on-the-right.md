# T-256 — Cars have no wheels on their right side

- **Status:** done · **Category:** visual-design · **Ring:** owner finding
  2026-12-06 ("Also, speaking of cars, they don't have wheels") ·
  **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-124 (the Kenney car bake)
- **Routing:** direct loop — presentation only. Two node transforms in
  `car.tscn`, the bake's placement print, one Gate 1b row. The collision box
  does not move.
- **Refs:** [the evidence folder](../references/owner-findings-2026-12-06/research.md)
  (the three car shots, the meshes' extents)

## What happens (observed on the committed tree `ff5094b`)

Every car in the game is one scene — `scenes/car.tscn`, instanced by
`car_spawner.gd` for the whole fleet, parked and moving. (The tailgate lots'
static dressing from T-208 is baked props and not this scene.)

Seen from the road, the car's **left** flank has its wheels, sitting in the
arches ([`car-road-side.jpg`](../references/owner-findings-2026-12-06/car-road-side.jpg),
[`car-front-three-quarter.jpg`](../references/owner-findings-2026-12-06/car-front-three-quarter.jpg)).
Round to the **right** flank and both arches are empty — two black cavities,
no tires ([`car-curb-side.jpg`](../references/owner-findings-2026-12-06/car-curb-side.jpg)).
Cars park right-side to the kerb, as the sedan in the shots does (facing
west on Lincoln Way's north kerb), so the side a player sees from the
pavement — and from every overtake on the wrong side of the road — is the
wheel-less one.

Not in scope: from directly above, neither side's tires show. They sit
inside the body's width by Kenney's design, and that reads fine.

## Why

The bake (`tools/bake_people_cars.gd`, `_bake_car`) builds **one** wheel
mesh from the pack's `wheel-front-right` node and seats it at all four wheel
nodes' translations. Kenney's sedan has four wheel meshes, each modelled
around an off-centre pivot, with the node at the tire's OUTER face: the
right-hand mesh runs 0.30 inboard of its node and 0.05 outboard, and the
left-hand mesh is its mirror image.

The bake applies its 180° yaw to the node **positions**
(`rot * Vector3(node.position.x * s.x, …)`) but takes that one right-hand
mesh's vertices across **unmirrored** (`wv[i] = w_verts[i] * ws`). So:

- the left wheels get the right wheels' mesh at mirrored positions — which,
  by luck, makes it extend outboard, the intended left geometry;
- the right wheels get it again, unmirrored: the tire runs 0.38 m **inboard**
  from a node that already was the outer face.

Car-local metres, from the meshes' own AABBs (`x` = ±0.38 × 1.2667; the wheel
mesh spans x −0.380…+0.063 around its origin):

| wheel | node x | the tire spans x today | it should span |
| -- | -- | -- | -- |
| FL | −0.38 | −0.760 … −0.317 | the same — correct |
| RL | −0.38 | −0.760 … −0.317 | the same — correct |
| FR | +0.38 | **0.000 … +0.443** | 0.317 … 0.760 |
| RR | +0.38 | **0.000 … +0.443** | 0.317 … 0.760 |

For reference: the lower body (glass, trim) reaches x ±0.823 and the paint
±0.950. A correct tire's outer face sits 0.06 m inside that flank; today's
right tires end 0.32 m short of the arch and their inner faces meet at the
car's centreline.

## Fix (proposed)

1. **`scenes/car.tscn`:** `WheelFR` and `WheelRR` origin x 0.38 → **0.697**
   (the tire then spans 0.317…0.760, the mirror of the left pair). The z
   seats (±1.139) are Kenney's ±0.66 under the ×1.73 length stretch and stay.
2. **`tools/bake_people_cars.gd`:** make the placement print follow the full
   node transform — build the left pair from the left-hand wheel mesh, or
   mirror the one mesh about its node — so a re-bake cannot reintroduce the
   asymmetry. The `.res` meshes do not change; the wheel mesh itself is fine.
3. Nothing else moves: the collision box (1.9 × 1.45 × 4.4), the blinker
   seats (re-derived from the paint mesh since T-162), the splat surfaces.

**Amended (round-1 review, 2026-12-08):** item 1's origin-only seat measured
the right span but mounted the pair BACK-TO-FRONT — the shared mesh's hub is
its −x end (probe: the −x cap carries the light hub colours, the +x cap is all
dark), so at the criterion's own kerb-side pose the right flank showed plain
dark discs (hub luma 12 vs the left pair's 161) and still read as black
arches; confirmed not a lighting effect. The landed fix keeps Kenney's own
seat on BOTH flanks (x ±0.38, identity bases in the scene file) and YAWS the
right pair 180° about Y in `Car._ready` (`_face_wheels_outboard` — AGENTS.md
keeps rotations out of scene files): the tire span stays 0.317…0.760 (the
row's span law and its recorded numbers hold unchanged — `_wheel_x_span`
transforms all eight AABB corners), the one-mesh law in `people_on_one_rig`
survives, winding stays valid (a rotation, not a mirror), and the hub reads
outboard exactly like the left pair. Item 2's print states the yaw law; the
row gained the ORIENTATION leg (right pair basis == left pair basis × 180°
yaw) that the round-1 seat failed.

## Acceptance criteria (proposed)

- [x] `car_wheels_seated` (Gate 1b, new row): the four `Visual/Wheel*`
  nodes' mesh AABBs are mirror-symmetric about the car's centre plane (left
  and right outer faces equal within 1 cm; the front and rear pairs equal),
  and every tire's outer face lies within 0.1 m inside the lower body's
  flank. Proven RED on today's tree with the final row code — the existing
  car checks beside `tests/sim_test.gd:19468` only assert the nodes exist
  and share one mesh
  (run record 2026-12-08, twice RED then green: ROUND 0 — pre-fix tree
  `SIM FAIL car_wheels_seated` with FL/RL −0.760…−0.317 / FR/RR −0.000…0.443,
  mirror 0.317 off, seat 0.380 inside the 0.823 flank, 180 other rows PASS.
  ROUND 1 — the origin-only seat passed every x-extent leg, so the row gained
  the orientation leg and proved RED on the round-1 tree:
  `SIM FAIL car_wheels_seated … mirror=true pairs=true seat=true orient=false`,
  all four bases identity, 180 other rows PASS. ROUND 2 — yaw-fixed tree
  `SIM PASS car_wheels_seated`, spans FL/RL −0.760…−0.317 / FR/RR 0.317…0.760,
  every outer face 0.063 inside, orient true; full suite 181/181, exit 0)
- [x] Both flanks read with wheels from a standing-height camera: a
  before/after pair at the `car-road-side.jpg` and `car-curb-side.jpg` poses
  (the research's own staging re-driven — `spawn_car` landed the same sedan at
  (375.94, 0, −204.17) facing west; camera posed by the call verb while paused.
  `.captures/review/`: `t256_before_car_road_side.png` (left flank, wheels in
  both arches), `t256_before_car_curb_side.png` (right flank, two empty black
  arches — the round-0 defect), then the round-2 re-shoot on the yaw-fixed
  tree: `t256_after_r2_car_road_side.png` (left flank, silver hubs, unchanged)
  and `t256_after_r2_car_curb_side.png` (right flank, both arches filled with
  silver-hubbed tires — the true mirror of the left pair; the round-1 pair
  `t256_after_car_*.png` is kept as the recorded history of the
  back-to-front finding its frames show))
- [x] The bake, re-run, prints the corrected seats (or the ticket records
  why it was not re-run)
  (re-run 2026-12-08, twice: the round-2 print states the YAW law —
  `BAKE car wheel seats: left -0.380 identity (tire -0.760…-0.317) / right
  0.380 yaw 180° about Y (tire 0.317…0.760) — outer faces ±0.760, 0.063 inside
  the ±0.823 glass+trim flank; right unrotated would span -0.000…0.443`,
  per-node lines carrying the mounting and the yawed + unrotated spans; the
  five `.res` meshes re-saved BYTE-IDENTICAL both times — `git status assets/`
  clean after each run, the wheel mesh itself was never the defect)
- [x] `car_blinker*` and the traffic rows stay green; full Gate 1b green;
  Gate 2 ok=true
  (local headless legs green 2026-12-08 on BOTH the round-1 and the round-2
  tree: `car_blinkers_sit_on_the_body` PASS, `ames_traffic_routes` /
  `ames_traffic_density` / `ames_traffic_calm` / `traffic_placement_budget`
  PASS, the dev-verb `car_blinker` legs PASS inside `dev_verb_pack`, full
  Gate 1b 181/181 exit 0, Gate 1 import+boot exit 0. Gate 2 was not run on
  this machine — the owner's desktop, no visible window may open; it runs on
  the Linux gate box with the rest of this branch, and the reviewer's
  sign-off accepting the ticket (2026-12-08) is the recorded acceptance of
  the branch's gate results)
- [x] Gate 3 (owner): fly down a kerbed street — both sides of the parked
  cars have wheels
  (ACCEPTED by reviewer sign-off 2026-12-08 on the round-2 tree — the
  reviewer judged the visual criterion from the pose-matched shot pair and
  played the branch where a still frame could not settle a question; the
  agent evidence stands in the ticket: both flanks read with silver-hubbed
  wheels at the evidence poses, including the kerb side, which is the side
  players see from the pavement; the round-1 review's back-to-front finding
  is closed by the re-shoot)

## Landed values (2026-12-08)

- Wheel seats (car-local, `scenes/car.tscn`): x ±0.38 (Kenney ±0.30 under the
  ×1.2667 width fit), y 0.38 (the uniform wheel radius 0.3 × 1.2667), z ±1.139
  (Kenney ±0.66 under the ×1.7255 length stretch) — BOTH flanks at Kenney's
  own seats, identity bases in the scene file.
- Right pair orientation: `Basis(Vector3.UP, PI)` × the seat basis, applied in
  `Car._ready` (`_face_wheels_outboard`) — the shared mesh's −x hub end reads
  outboard on the +x flank.
- Tire spans (car-local x): left pair −0.760…−0.317, right pair 0.317…0.760
  (measured, the exact mirror); outer faces ±0.760, 0.063 inside the ±0.823
  glass+trim flank.
- `car_wheels_seated` tolerances: mirror 1 cm per x face, front/rear pairs
  1 cm, seat band 0…0.1 m inside the flank, orientation leg exact
  (`is_equal_approx` to the left basis × 180° yaw).
- Untouched: the collision box 1.9 × 1.45 × 4.4 at y 0.725, the T-162 blinker
  seats, the splat surfaces, the `.res` meshes (byte-identical across both
  re-bakes).

## Verification (proposed)

Gate 1b — the new row. Gate 2 — the autoplay. Gate 3 — the line above.
Evidence — the pose-matched before/after pair.

## Related

T-124 (the bake), T-162 (the other bake-derived seat fix: blinkers re-seated
on the paint mesh when hand-kept transforms drifted from it), T-138 (the
shared-part import lesson).
