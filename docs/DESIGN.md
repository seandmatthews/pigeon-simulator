# Pigeon Simulator — Game Design

What the game is meant to be, and the rules as they stand. Open design problems are
tickets; loose ideas live in [`IDEAS.md`](IDEAS.md); how the Ames world was planned is in
[`AMES-MASTERPLAN.md`](AMES-MASTERPLAN.md).

## Pitch

You are a pigeon in Ames, Iowa. The town is yours: the locals feed you, and the visiting
fans get what's coming. Eat bread to survive, poop on visitors and their cars, and win the
town's favor.

It's a silly game about a bird pooping on people. **If an idea needs dialogue trees, NPC
schedules, quests or mission arrows, it has gone too far.**

## Pillars

1. **Flight is the toy.** Soaring must feel good with nothing else in the world.
2. **The town reacts.** People panic and flee, cars honk. A silent town is a failed town.
3. **Cheap points vs. good points.** Cars are big, easy and worth little; a moving person is
   skill and pays well; streaks without landing multiply.

## Core loop

FLY → SPOT bread or a target → DIVE to poop, or LAND to eat → SCORE and SURVIVE → repeat.

Hunger forces you down to the pavement; points and favor pull you into risky flying.

## Decisions

| Topic | Decision |
| ----- | -------- |
| Setting | Real Ames, Iowa at true scale, with US street conventions. Real place and venue names in plain type; no logos, mascots or trademarks |
| Tone | Comedic, family-friendly. Visitors are a goofy nuisance, not an enemy |
| Art | Low-poly, bright |
| Run | Ends in victory at full favor, or in starvation at zero hunger. Restart gives the same town |
| Platforms | Windows desktop and web, including phones. Keyboard, Xbox pad and touch |
| Sound | Exported builds play sound; runs from source are silent unless the owner opts in |

## Rules

Exact numbers live as exports in the named script. These are the values that shape play.

**Flight** (`player.gd`) — arcade, not simulation. A flap pushes up and forward when slow and
mostly up near cruise; paced flaps beat mashing. Speed makes lift. Diving trades height for
speed and pulling up trades it back. Too slow, and the bird stalls. Fly into an
updraft and it carries the bird up in a slow spiral for free; steering takes over at any time.

**Hunger** (`hunger.gd`) — drains at one steady rate in the air, in or out of an updraft:
over four times faster while flapping, slower on the ground. Updrafts save hunger by saving
flaps. Eating happens on the ground, which is what makes the land/fly rhythm.

**Poop** (`poop.gd`) — airborne only, with a short cooldown and no ammo limit. The drop
inherits the bird's velocity, so aiming means leading the target. A reticle shows where it lands.

**Score** (`game.gd`)

| Action | Points |
| ------ | ------ |
| Splat a person | 100 |
| Splat a car | 30 |
| Splat a superfan or their car | 0, and the combo neither grows nor restarts its clock |
| Consecutive hits without landing | ×1 → ×2 → ×3 … up to ×10, ending on landing or after 20 s without a hit |
| Hit from a fast, low dive | +50% |

**Favor** (`game.gd`) — 0 to 100; 100 wins. Each target counts once, and
each parking lot pays for two visitors' cars per run.

| Action | Favor |
| ------ | ----- |
| Splat a visitor / a visitor's car | +3 / +6 |
| Splat a local / a local's car | −1 / −2 |
| Splat a superfan or their car | −8 |
| Steal bread from a visitors' tailgate / a café table | +1 / −1 |
| Elders share bread with you | −2 per crumb |

**Swans** (`swan.gd`) — Lancelot and Elaine own Lake LaVerne; seven more pairs hold Ada Hayden Lake. Fly low over the
water near one and it hisses, then chases; a blow knocks the pigeon about and costs hunger, but never the last of it.
Climb, keep your speed or reach the bank to get away. Splat a swan and it goes back to the water and leaves you alone
for 60 seconds.

**Town** — people keep to the places they really gather: Welch Avenue, downtown Main,
Central Campus, Lake LaVerne and the Memorial Union. A few more are always out walking near
the bird, most of them on campus, downtown and at the stadium lots. Every parked car is a target. Cars drive the real streets and park at
curbs and in lots. The map ends 300 m past a turn-back cue, inside fog.

## Decided, not built yet

- A repeat hit on the same target pays nothing (T-283).
- Winning pays a score bonus (T-284).
- The pressure beyond hunger is home fans mixed into the crowds, who cost favor when hit (T-285).
- No boost for now; the unused Shift action goes (T-286).

## Open questions

- Can the bird eat mid-air?
- Music, or ambience only?
