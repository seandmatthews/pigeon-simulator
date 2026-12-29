# T-338 — Swans on every lake, and a splat buys a truce

- **Status:** done (the owner's feel check is open) · **Category:** gameplay · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-337 (the swans' quarrel)
- **Refs:** `AmesWorld.SWAN_HOMES`, `Swan.on_splatted`, `Poop._physics_process`

## Why

The owner, 2026-12-28, on T-337: "Get rid of the hint line, put swans in all lakes, make it so that if you poop on them
they go back to the water and don't bother you for like 60 seconds or something".

## What

- The swan line in the hint slot is gone. The hiss and the arched wings are the warning.
- The game has two lakes. LaVerne keeps its pair; Ada Hayden, fifty times the size, gets seven pairs spread over both lobes.
- A dropping that hits a swan makes it honk, break off and fly home. That swan leaves the pigeon alone for 60 s from the
  hit; its mate, if not hit, does not. No points and no favor. Spread wings make a wider target.

## Acceptance criteria

- [x] No hint line for swans
- [x] Every lake in the pack has swans, whose rounds and territories stay in that lake, and they defend it — `swans_defend_the_lake` G
- [x] A real dropping sends a chasing swan back to the water, and it ignores a pigeon beside it during the 60 s, then minds again; a near miss changes nothing — F
- [x] The unhit mate still minds — F
- [x] It works for a player — flown on the box: a warning at Ada Hayden with the usual controls line showing, a drop aimed with the reticle hit a swan, and a low pass over it drew nothing
- [x] Gates 1, 1b and 2 green on the box — `1f06bbd`: 231 checks, Gate 2 58 fps, slowest second 51
- [x] Owner playtest line

## Record

- Swans still have no bodies: a falling dropping asks the world whether it passes within 0.9 m of a swan (1.4 m with wings spread).
- The Ada Hayden rounds are at points with at least 62 m of open water all round, over 300 m apart, so few are drawn at once.
- Checks changed because the requirement did: LaVerne's scenario no longer forbids a splat hook, the swan count is 16, and
  the T-298 draw count is taken per pair.
- Not flown by hand: hitting a swan that is chasing. The scenario covers it; how hard it is, is an owner playtest item.
