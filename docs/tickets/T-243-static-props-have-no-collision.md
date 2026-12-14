# T-243 — Static props have no collision: the pigeon walks through parked cars, RVs, the food truck and the Superdog cart

- **Status:** doing (the flip to done waits on the reviewer's sign-off) · **Category:** gameplay · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 3 · **Risk (1-5):** 2
- **Depends on:** T-182 (the parking stock), T-208 (the tailgate dressing),
  T-198 / T-199 (the cart and truck sign props), T-217 (the collision pattern
  to copy)
- **Routing:** this changes what the bird can walk through — it goes through
  the ticket pipeline, not the direct loop.
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`walk-test-rv.jpg`](../references/qa-2026-12-04/walk-test-rv.jpg),
  [`walk-test-truck.jpg`](../references/qa-2026-12-04/walk-test-truck.jpg),
  [`walk-test-superdog-cart.jpg`](../references/qa-2026-12-04/walk-test-superdog-cart.jpg)
- **Decisions (owner, 2026-12-04):** thin sign posts and pole masts **stay
  pass-through** ("Yes is fine for now") — only the props listed under "in"
  below get colliders.

## What the player sees

Land in a parking lot or a tailgate lot and waddle: the pigeon passes straight
through parked cars, RVs, tents and tables, through the food truck and the
Superdog cart. The same bird is stopped dead by a traffic car (the QA pass's
own walk test: it stopped ~0.5 m before a fleet car's bumper), by a bench, a
tree or a wall. Three reviewers hit this independently.

Walk-into test for an agent (frame-stepped, so the result is exact):

```python
# lands, freezes, then waddles forward 30 ticks at a time and logs positions
t.stop(dict(name="a", x=X, y=1.0, z=Z, yaw=YAW, wait=1.4, pause=True, keep=True))
for _ in range(6):
    t.cmd({"action": "pitch_up", "frames": 30}, {"step": 36})
    # positions stop ~0.5–1 m short of a solid object; passing through the
    # object's own position = no collision
```

Try the tailgate RVs around Jack Trice, a lot on South Duff, and the truck at
(1190, 974).

## Why it happens (verified — by law, not by omission)

- **Lot cars are two MultiMesh families.** `_build_parking()`
  (`scripts/ames_world.gd:1181`) renders `Parking/LotBodies` and `LotCabins`
  as MultiMeshes under the comment "Visual-only dressing (the T-180
  corner-dress pattern): zero colliders" (`:1176`); 8,798 stalls are pinned
  (`parking_dressed`, `tests/sim_test.gd:15986`).
- **Tailgate props are eight MultiMesh families** under one root, "zero
  colliders" (`scripts/ames_world.gd:5180-5182`, `:5244-5258`): 191 tents,
  47 RVs, 107 table clusters, 29 flags.
- **The cart and the truck are `MeshInstance3D` props** built by
  `_build_cart()` (`scripts/ames_venue_signs.gd:1447`) and `_build_truck()`
  (`:1534`), and SignText's scope guard forbids collision outright: "NO
  collision body of any kind" (`scripts/sign_text.gd:19`), asserted by both
  sign gates' `_has_collision` arms (`tests/sim_test.gd:14294`, `:14761`).
- **What does collide:** benches (`PedZones/BenchProps`, one StaticBody3D box
  per bench on layer 1, `scripts/ames_world.gd:6272-6276`); traffic cars
  (`scenes/car.tscn`, `collision_layer = 8`, mask 9); trees since T-217.

## Fix (proposed — defaults in brackets)

**Copy T-217's shape.** `_build_tree_colliders()`
(`scripts/ames_world.gd:2103-2133`) builds ONE `StaticBody3D` per chunk with
many `CollisionShape3D`s on `FLORA_LAYER := 64` (layer 7 `flora`,
`scripts/ames_world.gd:93`; `project.godot` names it) and `collision_mask = 0`;
only the player masks layer 7 (`scenes/player.tscn:15`, mask 69 = world + npc
+ flora). Applied here:

- one merged StaticBody per world region (per parking lot / per tailgate lot /
  per prop), `collision_layer = FLORA_LAYER`, `collision_mask = 0`, with a box
  per instance read from the same transform table the render uses;
- **in:** lot cars (8,798 boxes 1.9 × 1.45 × 4.4), tailgate RVs, tents and
  tables (≈ 1,400 instances), the Carlos Quesadilla truck, the Superdog cart;
- **out:** thin sign posts and pole masts — they stay visual-only (owner,
  2026-12-04: "Yes is fine for now"; it is also the pinned gate law).

Why the flora layer and not layer 1: the fleet (mask 9) and the citizens must
not start colliding with dressing. T-182's design also lets real fleet cars
stage into lot gap slots (`LOT_GAP_EVERY` 7, pitch 2.6 m) next to dressing
bodies that are 4.4 m long — on layer 1 those neighbours would fuse.

**Not ruled on — a default:** should a walked-into RV or tent stop the bird at
full height, or only up to a cap (crown-style) so a hop clears it? Default:
full height for cars, RVs and the truck; the cart and tables full height too
(they are waist- to head-high to a pigeon).

## Blast radius — what a fix re-pins

- The visual-only arms: `tailgate_dressing_pins`
  (`tests/sim_test.gd:10273`), `ames_parking_census` (`:6358`), the sign
  gates' `_has_collision` arms (`:14294`, `:14761`) — the cart and truck leave
  those arms, the sign boards stay visual-only; adjust the assertions to
  "board has no collision, cart body does".
- `r5_cutover_ledger` (`tests/sim_test.gd:15967`): instance/buffer rows if the
  collider bodies are counted.
- A new Gate 1b scenario modelled on `ames_tree_collision`
  (`tests/sim_test.gd:1690`): shapes counted, layer/mask law (only the player
  masks 7), and a real walk-in that stops short.
- Perf: T-217 added ~13.5 k shapes with no budget miss; the T-209 / T-215
  ledgers are draw-side and unaffected, but the static-body broadphase grows —
  re-run the T-209 audit rows and the T-215 entry-hardware gate
  (`tools/gate-box.sh`).
- Docs: the T-182, T-197 and T-208 tickets' "visual-only" statements;
  VERIFICATION.md rows.

## Acceptance criteria (proposed)

- [x] Waddling into a lot car, an RV, a tent, a table cluster, the food truck
      or the Superdog cart stops the pigeon ~0.5 m short — none is passable
- [x] Sign boards and posts remain visual-only (the gates' arms still hold)
- [x] Colliders sit on layer 7 with mask 0; no traffic car or citizen mask
      carries layer 7 (asserted)
- [x] The landing law is unchanged: roofs, placeholders, trees and the ground
      plate land exactly as before
- [ ] New Gate 1b scenario (`static_prop_collision`) with count + layer + a
      driven walk-in; full Gate 1b green; the T-215 floor still passes
      *(the Gate 1b half is proven — the scenario plus the whole suite ran
      green three times on this tree; the `traffic_placement_budget` row
      (the T-215 budget, its Gate 1b half) is green in the same runs. The
      T-215 **gate-box floor** is Gate 2's leg on the Linux gate box and
      was NOT run from this desktop — the workflow's gate-box pass decides
      it.)*
- [ ] Gate 3 (owner): land in a tailgate lot and waddle into an RV and a car;
      try the truck *(the agent-side walk evidence is captured — see the
      record; the owner's own hands-on pass stays open)*

## Verification (proposed)

Gate 1b — the new scenario plus the re-pins. Gate 3 — the line above. The
walk-in recipe at the top for before/after frames.

## Related

T-217 (the model), T-233 (the truck's position), T-234 (water — the other
"what is solid" question).

## Record (2026-12-13, the landing)

**What landed.** The T-217 class law spread over the dressing: one
flora-layer StaticBody3D per world region, one box per instance read from the
same transform tables the render queues ride —

- `Parking/LotCars_<lot>` per stall-bearing lot (99 bodies, 8,739 boxes =
  `dressed_car_count()`), each box `AmesParking.DRESS_BODY_SIZE` at the stall
  transform lifted to the body box's own center (the cabin rides inside);
- `StadiumLots/PropSolids_<lot>` per dressed tailgate lot (11 bodies, 345
  boxes = the site record's RVs + tables + tents; **flags and their poles
  stay pass-through** per the owner's 2026-12-04 decision, and the depot
  buses were never in the "in" list — both stay visual-only);
- one `PropBody` under the Superdog cart (ground → counter top) and the
  Carlos Quesadilla truck (ground → box roof plus the cab's z-extent).

Every body rides `FLORA_LAYER` 64 with `collision_mask = 0`; the scene-mask
law is unchanged (player 69 = the only flora-masked body; tourist/elder 1,
car 9, poop 13). The height default (the ticket's "not ruled on") applied in
full: every solid reaches the ground — **the first cut rode the RV render box
verbatim (bottom at the coach's 0.15 m ride height) and the live walk probe
walked the bird straight through that under-gap into the box volume** (caught
on a pilot frame, z 1053.19 inside 1052.42..1055.02); the RV solid now spans
ground → roof like everything else (6180b27).

**Re-pins.** `tailgate_dressing_pins` arm G (the eight families stay
MultiMesh-only; the prop solids are the only bodies under StadiumLots),
`cyride_depot_yard`'s scenery arm (the lot-car solids are the allowed bodies
under `Parking/`), `venue_signs_tier1`/`venue_signs_tiers` (board has no
collision, cart/truck body does — one flora `PropBody` per prop root), the
`r4_cutover_text_ledger` scope walk (the props' `PropBody` exempted by name +
layer under the two venue roots), `sign_text.gd`'s scope-guard comment (the
component stays collision-free; the props add their own, exactly as the
guard's carve-out anticipated). Ticket docs: T-182 and T-208 amendment
blocks; VERIFICATION.md rows for `static_prop_collision`, `tailgate_dressing_pins`,
`cyride_depot_yard`, `venue_signs_tier1/tiers`, `r4_cutover_text_ledger`.

**Machine verification (all run here, headless).** Gate 1 green (`--import`,
`--quit-after 120`, exit 0, no ERROR lines beyond the documented addon
teardown notice). Gate 1b green on three full-suite runs (the third on the
final tree): `SIM SUMMARY: 0 failure(s)`, exit 0, zero `SCRIPT ERROR` lines,
187 scenario results. The new `static_prop_collision` row: lot bodies 99 /
boxes 8,739, tailgate bodies 11 / boxes 345, ray truth at every kind's face,
bird-class walk-ins held at all six kinds
(`held=["lot_car","rv","tent","table","cart","truck"]`), a REAL player
waddle stopped by a lot car (travel 2.95 m, face clearance 0.13 m = the
collider radius exactly), and the citizen class walking through. The T-215
`traffic_placement_budget` row (Gate 1b half) green in the same runs; the
gate-box floor is Gate 2's Linux leg and was not run from this desktop.

**Live walk evidence** (pilot session `t243clean`, hidden window, muted,
traffic frozen, hunger locked; each stop read back through the call verb on
the running player): RV north flank stop at z 989.101 (face 989.00 + r 0.13
= 989.13), RV south face at 986.239 (= 986.37 − 0.13), the bird standing ON
the RV roof at y 3.3508 (= the solid's top 3.35), lot car at z 1033.751
(= 1033.62 + 0.13), tent at 989.302 (= 989.17 + 0.13), the truck at
1046.739, the Superdog cart at 169.379. Frames in
`.captures/review/`: `rv_stop_south_face.png`, `rv_roof_stand.png`,
`lotcar_stop.png`, `tent_stop.png`, `truck_stop.png`, `cart_stop.png`.
(The QA walk recipe's "~0.5 m short" is the waddling bird's own read of
bumper distance; the machine truth is face + collider radius ≈ 0.13 m.)

**The one investigation note worth keeping.** An early live session showed a
walk-through at the truck lot and apparent freezes elsewhere; the freezes
were real fleet cars staged on the lot (the state's car list: one at
1340.92, 1061.38 — the bird stopped at its bumper, the QA pass's own
observation) plus stale reads fired seconds early; the pass-through was the
floating RV bottom, fixed above. A clean session on a fresh lot reproduces
every stop to within 3 cm of face + radius.
