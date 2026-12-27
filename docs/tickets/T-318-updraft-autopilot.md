# T-318 — Updrafts carry the pigeon up in a gentle spiral

- **Status:** done · **Category:** flight-control · **Value (1-5):** 5 · **Risk (1-5):** 2
- **Depends on:** T-262 (the columns) · T-301 (steady hunger)
- **Refs:** `scripts/updraft_rider.gd` · `scripts/ames_updrafts.gd` · `scripts/player.gd`

## Why

Owner playtest, 2026-12-26: "The updrafts are insufficiently strong/helpful. Can we have like an
autopilot take over when you intersect with one that loops you upward in a gentle spiral so
they're easier to use?" This replaces two T-262 choices: the 6 m/s thermal, and leaving the
circling to the player with no words on screen.

## What

1. Flying into a column's core starts a ride. The pigeon circles towards the side the axis is on,
   climbs, and is let go near the top on the heading it came in on.
2. Any fresh steering press ends the ride at once. The same column does not take the bird again
   until it has left the lift. A key already held on the way in does not count until 1.8 s.
3. Flapping and pooping stay with the player. Low flight (under 6 m) is never taken over.
4. The hint line says "Riding the updraft — steer to take over".
5. Columns are stronger and wider, and one being ridden does not die until the ride ends.

## Tuned values

| Value | Was | Now |
| ----- | --- | --- |
| Rising air at full strength | 6 m/s | 8 m/s |
| Full-strength core / outer edge radius | 15 / 30 m | 20 / 35 m |
| Unassisted circling climb | 4.9 m/s | 7.0 m/s |
| Spiral radius, airspeed, steepest bank | — | 16 m, 13 m/s, 28° |

10 m/s was tried and dropped: a bird released at rest rose 0.9 m, and unassisted circling ran
faster than its band (`updraft_lift` legs a and f).

## Acceptance criteria

- [x] A hands-off bird is carried to the top, from the left, the right, dead centre, fast and slow
      (`updraft_ride`: 15–23 s, 2–3 turns, let go at 161–187 m, within 15° of the entry heading)
- [x] The ride is gentle: bank at most 28°, no jolt in climb speed over 0.06 m/s in a tick
- [x] A steering press takes over within 3 ticks, and the column does not take the bird back
- [x] The T-262 rules still hold: `updraft_lift`, `updraft_lifecycle`, `updraft_crossing`,
      `updraft_perf_budget`. The checks that read "35 m off the axis" now read 5 m past the edge
- [x] Flown in the real game with the pilot: 58 m to 175 m over campus, hint shown, level exit
- [ ] Feel is the owner's call: the T-318 line in `docs/PLAYTEST.md`
