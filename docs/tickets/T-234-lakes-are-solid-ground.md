# T-234 — Lakes are solid ground: the pigeon lands on Lake LaVerne and Ada Hayden and walks across

- **Status:** proposed · **Category:** flight-control · **Ring:** QA pass 2026-12-04 ·
  **Value (1-5):** 3 · **Risk (1-5):** 2
- **Depends on:** nothing structurally (T-174 water flats, T-185 swans,
  T-205 Ada Hayden are the neighbours); rides naturally with T-235 (water
  colour) and T-236 (the Skunk River, which should get the same treatment)
- **Routing:** this changes how the bird feels on contact with a surface — it
  goes through the ticket pipeline, not the direct loop.
- **Refs:** the 2026-12-04 QA pass · evidence in
  [`docs/references/qa-2026-12-04/`](../references/qa-2026-12-04/research.md):
  [`lake-laverne-walking.jpg`](../references/qa-2026-12-04/lake-laverne-walking.jpg),
  [`lake-laverne-low.jpg`](../references/qa-2026-12-04/lake-laverne-low.jpg),
  [`ada-hayden-low.jpg`](../references/qa-2026-12-04/ada-hayden-low.jpg)
- **Decisions (owner, 2026-12-04):** water gets the **splash-and-bounce**
  response (option A) — not sink-and-respawn, not accepted as ground.

## What the player sees

The pigeon drops onto Lake LaVerne or Ada Hayden Lake, the HUD prints
"Grounded! W/S waddle · …", and it waddles across the open water like a lawn.
Dropping a poop there leaves the splat standing on the lake.

Reproduce: `{"dev":"teleport","x":176,"y":1,"z":-87,"yaw_deg":180}` (Lake
LaVerne's centre) or `{"dev":"teleport","x":1793,"y":1,"z":-4954,"yaw_deg":180}`
(Ada Hayden) — `python tests/tools/pilot.py state` reports `grounded: true`.

## Why it happens (verified)

- **One flat box is the whole ground.** `AmesWorld._build_ground_plate()`
  (`scripts/ames_world.gd:1825-1837`) adds a layer-1 `Ground` box collider whose
  top is y = 0 and whose size is the bake AABB plus `GROUND_MARGIN := 250.0`
  (`scripts/ames_world.gd:81`) on every side. Nothing carves the lakes out of
  it.
- **Water is a visual only.** The bake paints lake triangles at
  `WATER_Y := 0.02` (`scripts/ames_baker.gd:129`) — a flat family stacked
  between the shore band and the lawn. No collider, `Area3D` or material flag
  marks water anywhere; the pack's `water` polygons (`kind: "lake"` with
  `polygon`, `kind: "creek"` with `centerlines`) are consumed by the bake and
  the swans only.
- **Grounding is a plain floor test.** `scripts/player.gd` uses
  `move_and_slide()` / `is_on_floor()` (`:217-241`), collision mask 69 = world +
  npc + flora (`scenes/player.tscn:15`). The plate under both lakes is "floor".
- **The query seam agrees with the collider.** `ground_height()`
  (`scripts/ames_world.gd:422`) answers 0.0 over water (it only records massing
  tops), so anything that asks "what is the ground here" also treats the lake
  as ground.

## Fix (decided by the owner 2026-12-04: A — splash and bounce)

**A. Water is not a landing surface.** One `Area3D` per pack water body (a
`CollisionPolygon3D` extruded from the lake polygon at y 0…1 m;
capsule/box segments along creek runs), on its own layer with only the player
on its mask. When the bird is grounded inside a water area: a small splash
(SFX + a one-off ring decal), the landing is cancelled, and the bird is pushed
back into the air with damped horizontal speed, as if it had skimmed the
surface. Waddling into water from the shore produces the same splash-and-hop.
Zero new draw cost; a handful of areas.

The areas are data-driven from the pack's `water` list so the Skunk River
(T-236) joins for free.

Defaults inside A that the owner has not ruled on (bracketed — change freely
at pickup):

- **[Backstop for a hold, not a graze:]** if the bird somehow stays in water
  for more than ~2 s, fire the existing off-world beat (`off_world_reset`,
  `scripts/player.gd:53`, the `y < off_world_y` guard at `:203-206` →
  `reset_flight(respawn_point)`) from the nearest shore point.
- **[Creeks (6 m ribbons) get the same response.]**

Not picked: **B. Sink and respawn on every contact** (punitive for a graze);
**C. Accept water as ground** (a pigeon walking on water is a lore break in a
game whose bird otherwise obeys trees and walls).

Things to settle inside the implementation:

- `ground_height()` should answer a "water" sentinel or the nearest shore so
  bread crumbs, poop splats and breadcrumb drops do not settle on a lake
  (`scripts/bread_spawner.gd` spot placement — check whether its spot list can
  currently land on water).
- The Lake LaVerne swans (T-185) and their circuit are unaffected — they read
  `water()[0]`, not collision.
- The pond-sized unnamed waters are not in the pack (the distiller keeps named
  lakes ≥ 1 ha) — out of scope.

## Blast radius — what a fix re-pins

- `off_world_fall_respawns` (VERIFICATION.md:92) and the T-023 off-world arms.
- `ames_world_api_seam` (the `ground_height()` contract).
- `ames_roof` / `ames_placeholder_landable` (the landing law) must stay green.
- `swan_circuit` and the LaVerne dress arms (`tests/sim_test.gd:7633-7765`).
- The 30 fps entry-hardware floor (T-215, `tools/gate-box.sh`): areas are
  cheap, but the bounce impulse must not add per-frame work.
- If the response plays a sound, it follows the sound rule: verified by
  `Sfx.played_counts`, never by listening (`AGENTS.md`).

## Acceptance criteria (proposed)

- [ ] Teleporting onto Lake LaVerne's centre and Ada Hayden's centre never
      leaves the bird `is_on_floor()` on water: the splash response fires and
      the bird is airborne again within ~0.5 s
- [ ] Waddling from the shore into either lake or into College Creek triggers
      the same response; the bird cannot cross open water by walking
- [ ] The response is data-driven: every pack `water` entry gets an area; no
      lake is hand-listed in code
- [ ] `ground_height()` no longer reports 0.0 as walkable ground over water
      (or the consumers that place things on the ground skip water)
- [ ] Roofs, placeholders, trees and the ground plate still land exactly as
      before (the landing-law scenarios green)
- [ ] New Gate 1b scenario `water_is_not_ground` driving the real player over
      both lakes (airborne after N ticks, splash counter incremented, no
      `off_world_reset` from a single touch)
- [ ] Full Gate 1b green; VERIFICATION.md gets the new row
- [ ] Gate 3 (owner): skim Lake LaVerne, try to land on it, waddle in from the
      shore — the read is "water", not "lawn"

## Verification (proposed)

Gate 1b — the new scenario plus the re-pins above. Gate 3 — the line above.
Pilot repro: the two teleports at the top, then `state` (`grounded`) and
`events` (look for the splash event the implementation adds).

## Related

T-235 (lakes do not read as water), T-236 (the Skunk River), T-217 (the last
"the world is solid to the bird" ticket — its layer pattern is the model).
