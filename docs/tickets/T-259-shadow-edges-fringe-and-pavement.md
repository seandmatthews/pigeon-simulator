# T-259 — Shadow edges: a sawtooth fringe on one wall reference, and pavement edges that are not serrated

- **Status:** proposed · **Category:** visual-design (lighting) · **Ring:**
  split out of T-248 (QA pass 2026-12-04) · **Value (1-5):** 2 ·
  **Risk (1-5):** 3
- **Depends on:** T-209 / T-215 (the render and fps budgets — any softening
  costs fill on the gate box)
- **Refs:** the 2026-12-04 QA pass ·
  [`artifact-shadow-edge-fringe.png`](../references/qa-2026-12-04/artifact-shadow-edge-fringe.png),
  [`artifact-shadow-serrations.jpg`](../references/qa-2026-12-04/artifact-shadow-serrations.jpg);
  measured 2026-12-06:
  [`shadow-edge-toggles-welch.jpg`](../references/qa-2026-12-04/shadow-edge-toggles-welch.jpg)

This is part A of T-248, filed as its own ticket when T-248 landed only its
parts C and D (2026-12-06). Nothing here has been changed yet, and the
measurement below did not confirm the filing: it split A in two.

## The two references are two different things

Read at zoom on 2026-12-06:

- **The pavement reference** (`artifact-shadow-serrations.jpg`, Welch Avenue):
  building shadows on the pavement with STRAIGHT edges — at 4× a one-pixel
  roughness along the boundary, no sawtooth. "Serrated" is not supported by
  its own reference.
- **The fringe reference** (`artifact-shadow-edge-fringe.png`, "north Ames,
  any wall at low sun"): a sunlit/shadow boundary across a WALL carrying a
  fine, dense sawtooth fringe — at 4× an irregular tooth every few pixels
  along the whole boundary. This one is real. Its pose was not recorded, and
  it was NOT reproduced on 2026-12-06.

## What was measured (2026-12-06, hidden pilot sessions, never `--sound`)

**The live defaults on 4.7.2.** The filing's premise — "pin PSSM 4 splits and
a 250–300 m distance instead of the default" — was wrong. The default light
already runs PSSM with 4 splits: `directional_shadow_mode` 2, max distance
100 m, splits 0.1 / 0.2 / 0.5, `shadow_bias` 0.1, `shadow_normal_bias` 2.0,
`shadow_blur` 1.0, pancake 20, fade start 0.8. The soft filter is not a light
property at all: it is the project setting
`rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality`,
default 2 (Soft Low). (The split-blend property the filing took for granted
is not on the 4.7.2 light by that name — `get` returns null. Read the
Inspector again before tuning anything.)

**At street height the default edges are straight.** Welch, `-20,20,180,-45`
(the bird settles about 17 m up): a building's shadow across the road is a
straight edge at 2×. The filter quality was stepped Hard (0) → Soft Very Low
(1) → the default (2) → Soft Medium (3) → Soft High (4): the edge changes
only in softness — Hard is crisp, Very Low and the default are alike, Medium
and High a shade softer. Nothing serrates at this pose.

**MSAA is what smooths the shadow's edge.** The Welch lawn, `-20,12,180,0`:
smooth at the default; with MSAA off the same edge stair-steps (4× crops in
the sheet). A 512 atlas smears it into blocks; a 40 m max distance sharpens
it.

**Not reproduced:** the wall fringe. The reference names no coordinates. One
try at ground level on Welch (`-20,7,185,180`) landed the camera facing a
wall.

**Six more tries from height (2026-12-06, 20:20), also not reproduced:**
`-256,40,-150,180`, `410,60,-40,-45`, `-20,60,230,20`, `-100,45,-60,120`,
`536,45,-2909,90` and `1340,50,150,-60`. None shows the fringe. The one
closest to the reference's situation — a tall building's shadow lying as a
single straight edge across a flat roof, in the `410,60,-40,-45` frame —
is straight and clean at 3×; so are the tree shadows on the pavement in
the `-256,40,-150,180` frame. (These six ran on the day's build, which
carries the T-239 and T-248 winding fixes; the 2026-12-04 reference
predates both.)
The reference's own view (a grey flat surface filling the frame below a
pale band, a cream slab and a salmon column at the left, small houses far
below) reads as a rooftop vantage beside a hero building; no record I hold
carries that pose. Seven poses tried for it — one at ground level, six
from height — besides the two measured above, and none shows it.
**The cheapest next step is the owner's own flight:** it was found by eye
once, and one screenshot with coordinates settles it.

## What follows

1. **The pavement half can close as not-a-defect** — the owner's call.
2. **The wall fringe is the only open defect**, and its lever is unproven.
   Candidates, cheapest to judge first:
   - *Filter quality up* (Soft Medium = 3, the first candidate): widens the
     soft kernel, so the fringe blurs — and so does every other shadow edge.
     Costs fragment time. The gate box reads Gate 2 at 30–31 fps against the
     floor of 30 (T-246 and T-247 read exactly 30 with no concurrent load),
     so this setting needs a box run of its own BEFORE it lands.
   - *Normal bias*: the fringe is a shadow-map lookup artefact on a surface;
     2.0 is the default and the Cafe's acne yielded to bias (T-248's toggle
     sheet), so this is a tuning trial, not a design.
   - *A shorter max distance* buys texels per metre but hard edges, not soft
     ones — it would sharpen the teeth.
   - *A larger atlas* costs memory, and the web build halves it to 2048.
   - *Temporal AA*: the fringe's look — a tooth every few pixels along a
     straight boundary — is what Godot's dithered soft-shadow sampling leaves
     when nothing averages it over time. This project runs MSAA only. A
     hypothesis, not a measurement: it would be a bigger change than a
     filter step (ghosting in fast flight, cost on the box), so test it last
     and only if the filter and the bias do nothing.
3. **First step at pickup: reproduce the fringe with recorded coordinates**
   (a sunlit wall with a shadow boundary across it, near flight height), then
   step the filter quality and the two biases THERE and photograph each. The
   fix follows from which toggle removes it — the same plan T-248's part D
   used.

## Blast radius

- `project.godot` (the filter setting) or `scripts/main.gd` (the Sun's
  properties): a GLOBAL look change — every shadow in the game softens.
- A new lighting row in `VERIFICATION.md` (none exists today) pinning
  whatever is chosen, read off the live light and the project settings.
- The T-215 entry-hardware floor, both targets (the web build's atlas is
  halved and its MSAA off — check the hosted build too).

## Acceptance criteria (proposed)

- [ ] The wall fringe reproduced at a recorded pose and removed there, with
      the toggle that removed it named; OR the item closed as by-design with
      the owner's ruling
- [ ] No new acne on roofs or grass; the Cafe's slope still clean
- [ ] The T-215 floor passes on the box WITH the change live — measured, not
      assumed
- [ ] A lighting row in `VERIFICATION.md` pins the chosen values; full Gate
      1b green — the pass count compared by number
- [ ] Gate 3 (owner): the fringe pose, one street at low sun

## Verification (proposed)

Gate 1b — the lighting row. Gate 2 and the box — the floor. Pilot repros
(never `--sound`) to be recorded at pickup; tonight's two poses above are
starting points.

## Related

T-248 (the batch this was filed in; its toggle method), T-215 (the box
floor), T-209 (the render audit).

## Also seen (review, 2026-12-23)

Tree crowns show a stippled shadow pattern close up in the Compatibility renderer. Judge it
together with the wall fringe.
