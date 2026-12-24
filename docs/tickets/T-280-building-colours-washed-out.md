# T-280 — Building and ground colours are washed out: sRGB values used as linear

- **Status:** proposed · **Category:** visual-design · **Value (1-5):** 4 · **Risk (1-5):** 3
- **Depends on:** T-237 (same bug, fixed for one landmark)
- **Refs:** adversarial review 2026-12-23 · [before and after](../references/review-2026-12-23/colours-before-after.jpg) · `scripts/ames_world.gd` `_srgb_to_linear`, `_make_box_mesh`, `_make_flat_quad_mesh`, `_make_prism_mesh`, `_make_tri_mesh`

## Why

Colours are authored as normal hex values (sRGB), but instance colours are read as linear
light. Most buildings, roofs, roads and lawns skip the conversion, so they render far paler
than designed. T-237 found and fixed this for the stadium only. A trial conversion on
2026-12-23 brought back brick, slate and grass; the picture above shows both.

## What

1. Convert in **one** place, either as instance colours are written or in one shared shader.
   Then remove the one-off conversions so nothing is converted twice.
2. Check trees and the campus lawn separately: they were already correct, and a blanket
   change turned the trees black.
3. Re-tune the sun and sky light. The corrected town reads somewhat dark under today's values.

`vertex_color_is_srgb` alone had no effect in the Compatibility renderer; don't rely on it.

## Acceptance criteria

- [ ] A screenshot of a sunlit test surface matches its authored colour within a small, stated tolerance, for each mesh family
- [ ] A code search shows one conversion point
- [ ] Before and after shots of campus, downtown, a neighborhood and the stadium are saved with this ticket
- [ ] Gate 2 stays at or above its frame-rate floor
- [ ] Owner playtest line added for the overall look

## Verification

Rendered on the box; headless runs cannot see colour. Compare the web build as well.
