# T-302 — Every Ames landmark is recognizable

- **Status:** doing · **Category:** visual-design · **Value (1-5):** 5 · **Risk (1-5):** 3
- **Depends on:** T-280, T-303, T-304
- **Refs:** owner 2026-12-24: "absolutely all landmarks should be easily recognizable", "a brighter and slightly more whimsical match"

## Why

Someone who knows Ames should name each landmark at a glance. An audit against real photographs
found many that are a plain box, turned the wrong way, or the wrong colour.

## What

- `tests/tools/landmark_shots.tscn`: 89 fixed cameras, so before and after are the same view.
- `scripts/landmarks/`: one short file per landmark, drawn with `LandmarkKit` (walls with windows,
  roofs, drums, domes, vaults, beams, plazas). The kit adds the colliders, the places to stand and
  the crumb, and costs two draws a landmark. `hansen_ag.gd` is the worked example.
- Landmarks the audit called wrong or weak are rebuilt from sourced plans and photographs. Those
  that already read keep their builder.

## Acceptance criteria

- [ ] Every landmark in the audit has a verdict from its after picture, and none is worse than "recognizable"
- [ ] Every kit landmark keeps the shared laws (Gate 1b `landmarks`)
- [ ] Heights, plans and colours name their source in the landmark's own file; estimates say so
- [ ] Before and after pictures are saved with this ticket
- [ ] Gates 1, 1b and 2 green on the box
- [ ] Owner playtest line added

## Record
