# T-279 — A new player who only presses Space sinks or gets stuck on a wall

- **Status:** proposed (feel: owner playtest) · **Category:** flight-control · **Value (1-5):** 5 · **Risk (1-5):** 3
- **Depends on:** T-015, T-133, T-262
- **Refs:** adversarial review 2026-12-23 · `scripts/player.gd` (flap, trim) · `scripts/main.gd` `HINT_AIR`

## Why

Flight is the toy, and Space is the one key the title screen teaches. Pilot runs on
2026-12-23, pressing only Space at a steady pace:
- **From 60 m in the air:** sped up to 28.8 m/s, hit a building after about 8 s, then hopped
  about 1 m at a time in a corner for more than 40 s.
- **From 100 m:** sank to 78 m over 9 s before it began to recover.
- **From the ground:** rose almost vertically, at about 12.5 m/s, with little forward travel.

Climbing in flight needs W held for a moment and then flapping, which took the bird to
207 m. The hint line says "W/S pitch · Space flap" and never says you need both.

## What

Find out first why flapping in level flight loses height; the push direction and the
hands-off trim are the suspects. Then:
1. Steady flapping with no other key should hold height or climb gently.
2. A bird pressed against a wall should be able to leave with a turn or a flap.
3. The first run should teach climbing in one short line, shown until the player does it.

Keep diving and pitching worthwhile; this is a floor for beginners, not an autopilot.

## Acceptance criteria

- [ ] From 60 m at cruise, 20 s of paced flaps alone ends no lower than it started
- [ ] From the ground, 10 s of paced flaps gains both height and at least 60 m of distance
- [ ] A bird flapping into a wall or an inside corner is clear of it within 5 s, using turn and flap
- [ ] The existing flight scenarios stay green, or a changed limit is explained here
- [ ] Owner playtest line added: does flying still feel good, and does a first-time player stay up?

## Verification

Gate 1b scenarios for the first three. Overlapping building geometry near walls is T-218.
