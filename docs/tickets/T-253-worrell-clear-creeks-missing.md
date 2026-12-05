# T-253 — Worrell and Clear Creeks are missing: the named-stream rule is a bread-economy change

- **Status:** proposed · **Category:** worldbuilding · **Ring:** found while
  landing T-236 (2026-12-05) · **Value (1-5):** 2 · **Risk (1-5):** 3
- **Depends on:** T-174 (the creek ribbons), T-176 (the crumb ring along
  water centerlines), T-236 (the river, which took the narrow rule)
- **Routing:** pipeline — it moves the bread supply (the T-176 spot count and
  the reach bars), not just the map.

## What the player sees

Two named streams that run through the box are absent: **Worrell Creek**
(south Ames, 3.55 km in core over 10 ways) and **Clear Creek** (1.65 km over
6 ways). College Creek and Ioway Creek are drawn; the Skunk River is drawn
since T-236. The other two are not, and the ground shows lawn where they run.

## Why it happens (verified 2026-12-05, while landing T-236)

`build_water()` (`tools/ames_distill.py`) admits linear water from a
hard-coded list: `for creek in ("College Creek", "Ioway Creek")`. T-236's
ticket carried an owner pick — "generalise to every named `waterway` in
river / stream inside core" — with that generalisation as the default. The
default was NOT taken, because it measured as gameplay:

`_add_ground_rings()` (`scripts/ames_world.gd`) puts the T-176 crumb ring
along EVERY water entry's `centerlines` — one spot per ~100 m per side at
±3 m (a 6 m ribbon's bank). Two new creek entries therefore add bread spots:

| creek | in-core km | segments | crumb spots (upper bound, 2 per segment) |
| -- | -- | -- | -- |
| Worrell Creek | 3.55 | 255 | ≤ 510 |
| Clear Creek | 1.65 | 129 | ≤ 258 |
| **both** | 5.20 | 384 | **≤ 768** (2.4% of the pinned 31,572) |

(The ground guard in `_add_ground_spot` rejects some; the true number is
lower but not zero.) Every crumb-spot count and reach bar pinned by
`ames_bread_reach` / `ames_economy_pins` / `r5_cutover_ledger` moves with
them.

T-236's river avoided this by being a polygon with no `centerlines` — and the
ring loop is now pinned to `kind == "creek"`, so nothing else slips in.

## Fix (proposed — defaults in brackets)

1. **Distil the two creeks** with the creek code as it stands: replace the
   hard-coded tuple with "every named `waterway in (stream,)` way with
   segments in core" `[default: named-only; the 202 unnamed stream ways stay
   out]`, OR append the two names to the list `[if the owner wants no
   surprise third stream]`.
2. **Decide the crumb ring deliberately, in the pipeline:** `[default: the
   ring rides them like College/Ioway — more food in south Ames, where the
   survival geography is thinnest]`; re-derive the spot count and the reach
   bars and record them in the ticket. The alternative — ribbons without a
   ring — needs a law for WHICH creeks feed, which the game does not have.
3. **Blast radius:** `ames_bake_census` (the creek recount, automatic),
   `BAKE_SHA256` + `MANIFEST_TOTALS` (`creek_quads`), the r5 ledger's
   crumb-spot pin and audit, `ames_bread_reach`, `ames_economy_pins`,
   `ames_world_render_budget`.

## Acceptance criteria (proposed)

- [ ] Both creeks bake as continuous 6 m ribbons on their mapped centerlines
- [ ] The crumb-ring decision is recorded, and every moved pin is re-derived
      (not bumped to the measured value) and listed in the ticket
- [ ] Full Gate 1b green; Gate 3 (owner): one low pass along each creek

## Related

T-174, T-176, T-236 (the river's Record has the measurement), T-252's
neighbourhood note (south/east Ames is where the fleet fell out).
