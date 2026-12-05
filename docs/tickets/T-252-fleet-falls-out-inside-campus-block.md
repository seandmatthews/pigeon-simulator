# T-252 — The fleet falls out of the world when the pigeon loiters deep inside a campus block

- **Status:** proposed · **Category:** gameplay · **Ring:** found by T-230's
  Gate 2 (2026-12-04) · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-178 (the traffic graph fleet), T-147 (the far recycle),
  T-183 round 1 (the ground guard on churn stage points)
- **Routing:** pipeline — it changes where cars appear (a placement-bar
  re-derivation: `traffic_placement_budget`, `traffic_spawns_offscreen`).
- **Refs:** the A/B log excerpt
  [`fell-out-autoplay-ab.txt`](../references/qa-2026-12-04/fell-out-autoplay-ab.txt)

## What happens (observed on the committed tree AND with T-230)

In Gate 2's last four seconds the whole fleet falls out of the world. From
t ≈ 96 s (game time; `Time.get_ticks_msec` ≈ 96 200–100 400) every car drops
below `Car.OFF_WORLD_Y` (`-1.5`, `scripts/car.gd:275`, the latch at `:441`)
and emits `fell_out`: one to three cars per 0.5 s scan, and each like-for-like
replacement falls out again about half a second later — about 26 fell-outs in
four seconds. The instant is the same in both A/B runs (≈ 96.1–96.2 s), and
the autoplay's DONE line does not count fell-outs, so nothing flagged it.

Where the pigeon is then: descending onto Curtiss Hall's roof —
`way/122268115`, authored, 30 m tall, 52.5 × 72.4 m — landing at
(421, 12, −371) at t = 97 and staying within (421, 0–14, −348…−387) through
the restart. The nearest street is ~150 m away (Wallace Road).

## Hypothesis (NOT verified — check this first)

The far-recycle arms teleport out-of-range cars to curb spots near the pigeon
("every never-splatted far car takes the teleport arms below byte-identical",
`scripts/car_spawner.gd:316-330`). Those arms predate T-183 round 1's
`_stage_ok` ground guard (`:281-286`), which covers only churn replacements.
Deep inside a campus block the nearest curb spots sit inside building
footprints; a car staged inside Curtiss Hall's box depenetrates DOWNWARD
through the 1.0 m ground plate (the T-183 round-1 mechanism) and falls out.
The like-for-like replacement stages near the same anchor and repeats — the
cascade.

## How to confirm (agent)

- Instrument `_on_car_fell_out` (`scripts/car_spawner.gd:292`) to print the
  car's position and its last spawn spot; run Gate 2 twice (the scratch
  recipe heads the excerpt file).
- With the pilot harness, roost the pigeon where the autoplay does:
  `{"dev":"teleport","x":421,"y":12,"z":-371,"yaw_deg":180}` then
  `{"dev":"hunger_lock"}`, and read `events` / watch `Car.fell_out` for the
  next 20 s.
- Read the teleport arms in `_recycle_far()` / `_recycle_far_graph()`
  (`scripts/car_spawner.gd:326`, `:1467`) against `_stage_ok()`.

## Fix (proposed)

1. Every placement path runs the ground guard — the far-recycle teleports,
   parked spawns and like-for-like replacements alike (one guard chain, no
   arm left out).
2. Fell-outs become visible: the autoplay DONE line gains `fell_outs=N`
   (informational first), then a ceiling once the cascade is closed.

## Acceptance criteria (proposed)

- [ ] Gate 2's DONE line reports `fell_outs`; the Curtiss Hall roost reads 0
- [ ] A Gate 1b leg parks the real pigeon at (421, 12, −371), drives each
      placement path, and asserts no car lands inside a massing footprint
- [ ] `traffic_placement_budget` and `traffic_spawns_offscreen` stay green
      (re-pinned if the guard changes the query counts); full gates green
- [ ] Gate 3 (owner): roost on Curtiss Hall for a minute — the streets keep
      their cars

## Verification (proposed)

Gate 1b — the new leg plus the placement rows. Gate 2 — the `fell_outs`
count. Gate 3 — the line above.

## Related

T-251 (the freed-instance crash this cascade provokes at the restart), T-218
(the building overlaps that make "inside a footprint" common).
