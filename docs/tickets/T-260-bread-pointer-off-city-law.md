# T-260 — The bread pointer reads "city" from nearly the whole town: its edge test is the retired city's ring

- **Status:** done (Gate 3 open — the owner's own flight) · **Category:**
  ui-ux (HUD wayfinding) · **Ring:** survival geography — T-222's unticketed
  prerequisite · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** nothing (T-244's engage rectangle is already the world's law;
  T-037/T-111 own the widget — this ticket only re-aims it)
- **Routing:** landed direct — a HUD read with no feel, physics or
  bread-supply change (the autoplay pilot never reads the pointer: it has its
  own crumb query)
- **Refs:** T-222 ("the bread pointer's Ames fix — unticketed as of writing …
  that is a small fix and it goes first") · the 2026-11-23 survival-geography
  probe (`tools/probe_survival.gd`) · owner pick 2026-12-15

## What the player sees

Everywhere in Ames except a 117 m circle around Lincoln Way × Welch — the
spawn point included — the HUD's bread slot never said "bread". At the spawn
point itself it read **"city 0 m"** (the distance to the spawn point, where the
pigeon is standing) while a crumb sat 21 m away; from the map's center it read
"city 2,004 m" while the nearest crumb was 566 m out. The globe's segment
aimed at the spawn point wherever the food actually was. The one instrument
that answers "where is food?" pointed home for the whole run. (Both readings
are the Gate 1b red runs', 2026-12-15.)

Since the fix: the slot says "bread <n> m" from the whole town, and "city"
only past the edge where the turn-back cue already says so.

## Why

`Main._update_bread_pointer` decided "off-city" for itself:
`off_centre.length() > city.city_span * 0.5`. `city_span` is the Windrow grid
formula (`blocks_per_side * (block_size + road_width) + road_width` = 234 m) —
`AmesWorld` never overrides it — and the Ames pack origin sits on the map's
WEST edge. So T-037's law ("past half the city span the ring is lost: aim
home") was a 117 m circle on the map's west edge, and it fired from nearly the
whole town. Found by the 2026-11-23 survival probe, written up as T-222's
prerequisite on 2026-11-24, picked by the owner on 2026-12-15.

A latent hole rode with it: `hud_bread_pointer_tracks_nearest_crumb`'s city
arm hovered at `city_span · 0.5 + 40` — 157 m from the origin, deep inside the
Ames map — and passed on Ames only through this bug.

## What

The edge test is now world-owned, the way `home_center()` and
`home_rect_half()` already are (T-173 / T-244):

- **`City.is_off_city(pos)`** — the base law, the old test unchanged: flat
  distance from the world origin past half the city span.
- **`AmesWorld.is_off_city(pos)`** — the T-244 engage rectangle
  (`home_center()` ± `home_rect_half()`), per axis. It is the same edge
  `Player.past_home_edge()` reads, so the turn-back cue and the pointer cannot
  disagree about where the town ends. An unwired rectangle (bounds not built
  yet) answers false, like the player's.
- **`Main._update_bread_pointer`** calls it. Nothing else in the widget
  moved: inside the town the slot aims the globe at the nearest crumb; past
  the edge it reads "city <n> m" toward the spawn, as it did on the old city.

The old scenario's city arm is re-pinned to hover 40 m past the +x engage
edge (built from `home_center` / `home_rect_half`), where it reads "city"
before AND after the fix.

## Acceptance criteria

- [x] From the spawn point the HUD reads "bread <n> m" aimed at the nearest
      living crumb — machine: the scenario's own 3D scan, ± 1 m, direction
      recomputed off the live player basis (dot ≥ 0.999); RED on the tree
      before the fix
- [x] The map center and a hover 10 m inside each engage edge read "bread" the
      same way — never "city"
- [x] 40 m past each engage edge the slot reads "city <n> m" ± 2 m of the
      horizontal distance to the spawn point, aimed at it, no flash
- [x] The law is a rectangle, recomputed from the bake bounds and cross-read
      through the player's own rectangle: false 1 m inside each edge and at a
      corner inset 10 m on both axes, true 1 m past each edge
- [x] The base world's law is unchanged (a build-held `City` stood in the
      tree: the 117 m circle, flat, about its own origin)
- [x] The old scenario's city arm re-pinned past the real edge, green
- [x] Full Gate 1b green (every scenario reports, zero `SCRIPT ERROR`); Gate 1
      clean
- [ ] Gate 3 (owner): from spawn the slot says "bread" and steering along the
      segment reaches a crumb; flying out past the turn-back cue it flips to
      "city"

## Verification

Gate 1b — `hud_bread_pointer_off_city_law` plus the re-pinned city arm of
`hud_bread_pointer_tracks_nearest_crumb`. Gate 2 is unchanged by construction
(the pilot has its own `_nearest_crumb`, `tests/autoplay.gd`) and was not run
on this desktop — it opens a window; it rides the next gate-box run. Gate 3 —
the open criterion.

## Risks

- **Low.** One HUD read; no physics, RNG or bread supply moves.
- Near the town's edges the nearest crumb can honestly be a kilometre out. The
  slot now says so instead of pointing at the spawn; T-222 is the fix for the
  distance itself.

## Record (2026-12-15, landed direct on `ames/campaign`)

**The fix** is three small edits: `City.is_off_city` (the old inline test,
moved onto the world unchanged), the `AmesWorld` override on the T-244
rectangle, and `Main._update_bread_pointer` calling it.

**Gate 1b.** Full suite = 191 result lines from 178 registered scenarios
(some report more than one check); every complete run below printed all 191.

- *Red, unfixed tree* — 190 pass / 1 fail / 0 `SCRIPT ERROR`, exit 1. The one
  failure is the new row, reading the real HUD text: spawn **`city 0 m`** (the
  scenario's own scan puts a crumb 20.6 m away), map center `city 2004 m`
  (nearest crumb 565.6 m), 10 m inside the +x / −x / +z / −z engage edges
  `city 3950 / 1945 / 2911 / 5914 m`. The FINAL scenario code was then proven
  red the same way in a one-minute leaf run (two pointer scenarios only, the
  fix set aside and restored): the same failure line, the old row passing,
  exit 1.
- *Green, fixed tree* — **191 pass / 0 fail / 0 `SCRIPT ERROR`, exit 0.**
  spawn `bread 21 m`, center `bread 566 m`, 10 m inside +x / −x / +z / −z
  `bread 1543 / 1029 / 1353 / 1487 m`; 40 m past +x / −x / +z / −z
  `city 3996 / 1974 / 2957 / 5962 m`, each aimed dead-on (dot 1.0000); the nine
  law probes as wanted; the base law true. The rectangle the scenario
  recomputes from the bake bounds is (−771.8, −6086.3)…(4013.4, 2349.4) — the
  engage lines VERIFICATION's Gate 2 text carries. The spawn sits 480.9 m from
  the pack origin; the old ring was 117.0 m.

**Gate 1.** `--import` exit 0 (one `33 resources still in use at exit` line —
the documented godot_mcp notice); the 120-frame boot exit 0 with no errors.
Step 3's `--check-only --script` mode prints `Identifier not found: Sfx` /
`Game` from `car.gd`, `elder.gd` and `poop.gd` — dependency scripts this
change does not touch; that mode cannot see the project's autoloads, and the
boot and the harness compile the same scripts for real.

**Eyes-on (agent; muted hidden pilot sessions, never `--sound`).** The label's
live text through the pilot `call` verb, and three frames in
[`docs/references/t-260-bread-pointer/`](../../references/t-260-bread-pointer/):

| Session | Tree | Pose | Label | Frame |
| -- | -- | -- | -- | -- |
| `t260-pointer-1215b` | unfixed | spawn | `city 0 m` | [`before-spawn-city-0m.jpg`](../../references/t-260-bread-pointer/before-spawn-city-0m.jpg) |
| `t260-pointer-1215c` | fixed | spawn | `bread 21 m` | [`after-spawn-bread-21m.jpg`](../../references/t-260-bread-pointer/after-spawn-bread-21m.jpg) |
| `t260-pointer-1215c` | fixed | (−832, 60, −294), 60 m past the west engage edge | `city 1209 m` (the frame reads 1210) | [`after-past-west-edge-city-1210m.jpg`](../../references/t-260-bread-pointer/after-past-west-edge-city-1210m.jpg) |
| `t260-pointer-1215a` | fixed | (−600, 60, −294), 172 m inside the west edge | `bread 46 m` | — |
| `t260-pointer-1215a` | fixed | (−832, 60, −294), then ~3 s later | `city 1207 m` → `bread 157 m` | — |

The past-edge frame shows the T-244 hint ("Nothing out there — turn back")
with the slot agreeing; three seconds on, the nudge had carried the bird back
inside the edge and the slot read "bread" again. Zero `SCRIPT ERROR` in each
session's log.

**What the landing taught about the gate itself**

- The first draft of the scenario had its rectangle 100 m out on every edge (I
  had the sign of `GROUND_MARGIN − EDGE_CUE_LEAD` backwards). The arm that
  cross-reads the player's own rectangle disagreed on all nine probes in the
  first red run — that arm is not decoration.
- "City frames never flash" needs the previous bread pose's target-change
  flash to run out first: city frames never start a flash, but they do not
  cancel a running one.
- A bare `City` outside the scene tree cannot answer `global_position` (the
  engine returns the identity transform and prints `!is_inside_tree()`), so
  the base-law arm stands its node in the tree with `hold_generate`.

**For the owner's Gate 3 flight**

- Inside the town, every change of nearest crumb fires the globe's gold
  "fresh crumb" flash (T-111's law). On Ames that is now occasional everywhere
  the bird flies, where before it only happened near the map's west edge —
  worth a glance for noise.
- Long honest distances near the edges ("bread 1487 m" 10 m inside the north
  edge) are the bread supply's geography, not the pointer's — T-222's job.
  **T-222 is unblocked.**

**Found on the way, not fixed here**

- Every harness run on the committed tree prints six
  `ERROR: Node not found: "Sitter…"` / `"SitHair"` lines from `CafeVisuals`.
  They are engine errors, not `SCRIPT ERROR`s, so the gate's triple passes
  them — identical in all three complete runs of this ticket.
- `.godot`'s class cache lagged the T-234 merge (`SplashRing` was unknown), so
  a harness run started straight from a fresh pull failed at the `Game`
  autoload. Gate 1's `--import` is step 1 for a reason.
