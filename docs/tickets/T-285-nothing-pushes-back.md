# T-285 — Nothing in the town pushes back

- **Status:** proposed (the loss is shown and unpaid; the crowd mix is not started) · **Category:** gameplay · **Value (1-5):** 5 · **Risk (1-5):** 4
- **Depends on:** T-281, T-284
- **Refs:** adversarial review 2026-12-23 · `docs/DESIGN.md` · `docs/IDEAS.md`

## Why

Hunger is the only pressure, and it is the same in minute one and minute ten. Nothing chases
the bird, competes with it or changes as favor rises. After the first few hits, a run has no
surprises, and there is no reason to fly well rather than safely.

## What

**Owner's decision, 2026-12-23: splatting a fan costs you favor.** No retaliation, hawk or
game-day arc.

The rule half exists: a home superfan, or their car, already costs 8 favor
(`favor_superfan_splat`). It is hardly felt, because only about 6% of 24 pedestrians and 5%
of cars are superfans. Visiting fans still *earn* favor, which is how a run is won.

So the work is to make the cost matter:
1. Put more home fans in the crowds, mixed in with visitors, so a careless drop is a real risk.
2. Make home and visiting fans easy to tell apart from the height you aim at.
3. Make the loss obvious when it happens.
4. Suggested, not yet agreed: raise the share of home fans as favor climbs, so the end of a
   run needs better aim than the start.

## Acceptance criteria

- [ ] A crowd usually holds at least one home fan close enough to a visitor to be hit by mistake
- [ ] Home and visiting fans can be told apart from normal aiming height, not by colour alone
- [x] Splatting a home fan lowers favor once, and the HUD shows how much and why
- [x] Splatting a home fan, or their car, earns no score (owner, 2026-12-30)
- [ ] A careful run can still reach 100 favor (T-284)
- [ ] The mix is set by exported values
- [ ] Owner playtest line added: does aiming around home fans feel tense or annoying?

## Record

**2026-12-30, items 3 and the owner's new rule.** "Hitting superfans should not award any
additional score."
- A superfan's hit is worth 0 points. It does not lengthen the combo or restart its 20 s clock,
  because either would be worth score on the next hit. It does not end the combo either.
- Every hit that costs favor opens with the cost, in red: "-8 favor · Superfan",
  "-1 favor · Civilian +100". The floating text shows only the cost, because the full line ran off
  the screen on a close hit; the points are on the HUD. A dive bonus no longer turns it gold. A second hit on the same
  superfan reads "Superfan · no score".
- The end screen still counts superfans among the people and cars splatted.
- Checked by `bad_hits_cost`, which fails with the rule switched off.

Still to do: items 1, 2 and 4.

## Verification

Gate 1b for the mix and the cost; a pilot run over a crowd, plus the owner playtest line.
