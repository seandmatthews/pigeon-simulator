# T-284 — Favor and score reward different things, and elders tax you for bread

- **Status:** proposed (win bonus decided 2026-12-23) · **Category:** gameplay · **Value (1-5):** 4 · **Risk (1-5):** 3
- **Depends on:** T-281, T-282, T-283
- **Refs:** adversarial review 2026-12-23 · `scripts/game.gd` favor table · `scripts/elder.gd` `_share` · T-114, T-115

## Why

- **Winning ends the score.** The run stops at 100 favor, so a player chasing a high score
  should avoid winning.
- **Winning is a car hunt.** Eight visitor pedestrians at +3 each, once per run, give 24.
  The other 76 need at least 13 visitor cars at +6. People, the skill target, hardly matter.
- **Elders charge without asking.** Landing beside one long enough spends 4 favor on two
  crumbs that are free elsewhere. The meter that wins the game drops, with no choice offered.

## What

Favor is the goal; score is how well you did it.
1. **Decided by the owner on 2026-12-23:** victory pays a visible score bonus. Suggested
   basis: time and food left, so winning beats stalling.
2. Suggested, not yet agreed: raise the pedestrian's favor, or let fresh visitors arrive (T-281), so a mixed run wins.
3. Suggested, not yet agreed: make elder bread a gift, or a clear choice worth its price.

## Acceptance criteria

- [ ] The chosen rules are written here and in `docs/DESIGN.md`
- [ ] A winning run scores more than the same run played on to starvation
- [ ] 100 favor is reachable with at least a third of it from pedestrians
- [ ] Favor never drops without the player having seen why
- [ ] Owner playtest line added for pace; the target is a 6–8 minute win

## Verification

Gate 1b for the arithmetic; one full pilot run to victory.
