# T-359 — Benches are invisible when you stand beside them

- **Status:** done (phone frame rate in PLAYTEST.md) · **Category:** visual-design · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-181, T-222, T-332
- **Refs:** `AmesWorld._spawn_benches()`, `AmesStreetBlades._spawn_hardware_buckets()`,
  `AmesLandcover._build_clumps()`

## Why

The owner noticed invisible benches. Six of the ten walking-area benches were never drawn near the
bird on a laptop (both on Welch, both at Lake LaVerne, the Memorial Union's and one downtown), and
none of the ten on a phone. They were still solid, and elders sat on nothing.

## Cause

One node drew every bench in town. The engine measures a node's draw distance from the middle of its
bounds, which lay 1.1 to 1.5 km from the benches; the code assumed the node's origin.

The same mistake hid other things. On every device: street-name plates and posts far from the middle of
their 1 km cell. On a laptop: a few crosswalks and stop signs once the bird came within about 45 m. On
a phone: woods at the corner of a 768 m cell, which stayed solid, and some stadium lot lines.

## What

- Benches are drawn per 256 m of town, seat and legs together, on the street dressing's draw distance.
- Street-sign hardware keeps its cells, and its draw distance now reaches out to the cell's corner.
- Crosswalks draw from 800 m (was 750). A phone's woods use 512 m cells (was 768). The stadium lot
  lines draw out to their farthest corner.
- Everything drawn as a batch with a draw distance now states its bounds.

## Acceptance criteria

- [x] Every bench is drawn for a viewer beside it (`nothing_vanishes_up_close`, `ames_ped_zones`,
      `lunch_benches_placed`)
- [x] Nothing else in the town with a draw distance is past it for a viewer 50 m from any of its
      pieces, on a laptop's settings and a phone's (`nothing_vanishes_up_close`; it fails on the old code)
- [x] Seen: Welch, downtown, Central Campus and Lake LaVerne, before and after

## Evidence

- `python tests/tools/landmark_shots.py bench`: before, the Welch bench was missing and an elder sat on
  air by the lake; now both benches are there.
- Not covered by the check: the Reiman butterflies, whose bounds move with them.
- Unproven: the frame rate on a real phone.
