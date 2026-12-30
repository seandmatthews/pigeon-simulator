# T-346 — The end screens misreport the run

- **Status:** done
- **Category:** ui-ux
- **Priority:** Value 3 / Risk 1
- **Depends on:** T-115, T-151, T-344 · **Supersedes:** T-159

## Problem

Owner pick (2026-12-29) from a playthrough's list of improvements. Both end screens put one
class split behind the car count, so splatted people read as cars. The starved screen left out
favor, the goal of the run (T-159). The victory note praised splatted visitors whether or not
there were any, and the frozen HUD stayed on screen and contradicted the panel.

## What

Three lines on both screens, `People splatted: N (…)`, `Cars splatted: N (…)`,
`Favor: n / max`, each split from its own tally. The victory note counts the visitors really
hit. The HUD hides behind either screen and returns on restart or "Keep playing".

## Acceptance criteria

- [x] People and cars are counted and split on lines of their own, in both endings
- [x] Both endings show favor over the ceiling (T-159's criterion)
- [x] The victory note never claims a visitor who was not hit
- [x] The HUD is hidden behind both screens and back after restart and after "Keep playing"

T-159 asked for the victory line to stay byte-identical. That requirement is replaced: the
exact-text pins in `favor_max_ends_run_victory`, `game_over_screen` and the autoplay moved to
the new form.

## Evidence

- Gate 1b scenario `end_screens_tell_the_truth`; it fails with the HUD change taken out.
- Pilot look at the victory screen after one local's car: "Cars splatted: 1 (civilian 1)",
  "Not one visitor splatted, and the park elders love their pigeon anyway."
- The starved screen was checked by its text only, not by eye.
