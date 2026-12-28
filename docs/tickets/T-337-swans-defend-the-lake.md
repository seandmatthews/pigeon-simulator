# T-337 — The swans defend Lake LaVerne

- **Status:** done (the owner's feel and ears check is open) · **Category:** gameplay · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-185 (the swans), T-234 (water)
- **Refs:** `scripts/swan.gd`, `Player.take_strike`, `Hunger.lose_to_strike`

## Why

The owner, 2026-12-27: "Could we put in swans on the lake that attack the pigeon?" This replaces the
ambient-only decision of 2026-11-09 (T-185), which left more character to a ticket the owner picks.

## What

Lancelot and Elaine still swim their round. A pigeon flying low over the water near one of them gets a warning (the
swan turns to it, arches its wings and hisses), then a chase. A blow knocks the pigeon up and away, costs hunger and
sheds feathers; then the swan flies home and rests.

Ways out: climb, keep up speed, or get over the bank. The swans still have no body and take no droppings.

## Acceptance criteria

- [x] A warning always comes before the chase — `swans_defend_the_lake` C
- [x] High up, on the ground or over the bank, the pigeon is left alone — B
- [x] A swan never leaves its lake or its ceiling, and always goes back to its round — A, C, D
- [x] One blow at a time; it costs hunger but cannot starve the pigeon — C, E
- [x] A pigeon at cruise is faster than a swan; restart calms them — E
- [x] It reads on screen: warning, chase, blow — flown on the box: arched wings and the hint line, the chase from behind, hunger 97 → 89 on the blow; a climb past 7 m ended an earlier chase
- [x] Gates 1, 1b and 2 green on the box — `b04292b`: 231 checks, Gate 2 58 fps, slowest second 51
- [x] Owner playtest line (feel and ears)

## Record

- Tuned values: notice 26 m, ceiling 7 m, warning 0.8 s, chase 11 m/s for at most 5 s, rest 8 s; a blow costs 8 hunger, floor 5.
- The territory is measured against Lake LaVerne alone. College Creek runs into it, and counting any water let the swans over the bank.
- Unproven: how the hiss and honk sound, and whether the chase is fun. Both are in `docs/PLAYTEST.md`.
