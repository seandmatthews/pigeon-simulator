# T-304 — The old neighborhoods get their street trees

- **Status:** done · **Category:** visual-design · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-207, T-240
- **Refs:** owner 2026-12-24 ("the look and feel matches Ames"); `tools/ames_distill.py` `build_street_trees`

## Why

Old Town and the blocks south of Campustown sit under a mature canopy. OSM maps trees one by one
on campus and downtown but almost none on residential blocks, so the leafiest streets in Ames drew
as the barest.

## What

A generated overlay, `trees_street`, beside the mapped `trees` and T-240's `trees_planted`: rows at
the parking strip along residential streets that houses front. Positions are a plausible stand-in,
**not** a survey of real trees; the pack's `source` note says so.

The world has a draw budget of 2,100 and each tile holding a tree costs one draw however many trees
it holds. Rows everywhere cost 2,260. So only the 20 leafiest tiles keep theirs, planted densely;
by count those are Old Town and the blocks south of Campustown.

## Acceptance criteria

- [x] Trees stand off every road, clear of every building box and 8 m apart (Gate 1b `street_trees`)
- [x] Every one is baked, drawn and solid to the bird (`ames_tree_canopy`, `ames_tree_collision`)
- [x] The whole-world draw count stays within its unchanged budget (`ames_world_render_budget`)
- [x] Gates 1, 1b and 2 green on the box

## Record

2026-12-24: 1,702 trees on 20 tiles. The bake went from 7,189 trees to 8,891, the draw count from
2,072 to 2,092 of 2,100, and the render buffers grew 109 KB. Gate 2 ran at 58 fps, as before.
Pins that count trees, tree nodes, draws and buffer bytes moved with them; no budget was raised.

A first cut of rows on every residential street (3,188 trees, 2,260 draws) failed the budget.
