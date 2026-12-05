# T-243 — Static props have no collision: the pigeon walks through parked cars, RVs, the food truck and the Superdog cart

- **Status:** proposed · **Category:** gameplay · **Ring:** QA pass 2026-12-04 ·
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

- [ ] Waddling into a lot car, an RV, a tent, a table cluster, the food truck
      or the Superdog cart stops the pigeon ~0.5 m short — none is passable
- [ ] Sign boards and posts remain visual-only (the gates' arms still hold)
- [ ] Colliders sit on layer 7 with mask 0; no traffic car or citizen mask
      carries layer 7 (asserted)
- [ ] The landing law is unchanged: roofs, placeholders, trees and the ground
      plate land exactly as before
- [ ] New Gate 1b scenario (`static_prop_collision`) with count + layer + a
      driven walk-in; full Gate 1b green; the T-215 floor still passes
- [ ] Gate 3 (owner): land in a tailgate lot and waddle into an RV and a car;
      try the truck

## Verification (proposed)

Gate 1b — the new scenario plus the re-pins. Gate 3 — the line above. The
walk-in recipe at the top for before/after frames.

## Related

T-217 (the model), T-233 (the truck's position), T-234 (water — the other
"what is solid" question).
