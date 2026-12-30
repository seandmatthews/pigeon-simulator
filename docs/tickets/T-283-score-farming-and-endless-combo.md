# T-283 — One parked car can be farmed forever, and combos never stop growing

- **Status:** proposed (rule decided 2026-12-23) · **Category:** gameplay · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-147, T-160
- **Refs:** adversarial review 2026-12-23 · `scripts/game.gd` `_register_hit`, `combo_max` · `docs/IDEAS.md` B-6

## Why

Since T-147 a target pays *favor* once, but it pays *points* every time: the same parked car
paid 30 points on 6 of 6 hits. The combo has no cap (`combo_max = 0`), so by arithmetic 50
chained car hits are worth 38,250 points. The best way to score is to hover over one parked
car, which is the dullest thing the game offers and makes the high score meaningless.

## What

The rule, agreed by the owner on 2026-12-23:
1. A repeat hit on the same target pays nothing and doesn't extend the combo. It still
   splats and honks. T-160's "spent" readout then explains it.
2. Cap the multiplier at ×10.

## Acceptance criteria

- [ ] `docs/DESIGN.md` lists the rule under Score, not under "Decided, not built yet"
- [ ] Ten hits on one parked car score the same as one hit, and count once toward the combo
- [ ] Chaining different targets is still the best way to score
- [x] The multiplier stops at the cap, and the HUD shows that it is maxed (landed with T-282)

## Verification

Gate 1b scenarios for repeats and for the cap.
