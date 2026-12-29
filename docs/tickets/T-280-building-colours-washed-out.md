# T-280 — Building and ground colours are washed out: sRGB values used as linear

- **Status:** done · **Category:** visual-design · **Value (1-5):** 4 · **Risk (1-5):** 3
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

- [x] A screenshot of a sunlit test surface matches its authored colour within a small, stated tolerance, for each mesh family — `tests/tools/colour_check.tscn`, tolerance 0.09 per channel, worst seen 0.047
- [x] A code search shows one conversion point — `authored()` in `scripts/ames_materials.gd`
- [x] Before and after shots of campus, downtown, a neighborhood and the stadium are saved with this ticket — [colours-before-after.jpg](../references/t-280-colours/colours-before-after.jpg)
- [x] Gate 2 stays at or above its frame-rate floor — 58 fps (floor 30)
- [x] Owner playtest line added for the overall look

## Record (2026-12-24)

**The diagnosis above is right for one renderer only.** Flat patches of known value, photographed
in both:

| Raw instance colour in | Forward+ (desktop) shows | Compatibility (web, Gate 2) shows |
| ---------------------- | ------------------------ | --------------------------------- |
| 0.212 | 0.498 | 0.212 |
| 0.498 | 0.733 | 0.498 |

Desktop needs the sRGB conversion. The web does not, and a conversion written in GDScript turns
it nearly black there. So the conversion lives in the shaders, behind `OUTPUT_IS_SRGB`.

The web was washed out by **light**, not by a missing conversion: ACES tonemapping, plus a sun
that Compatibility draws as a second additive pass whenever it casts shadows. Without shadows
the web matches desktop on the same energies. `MainGame._match_light_to_renderer` holds the
shadowed pair, and the phone governor calls it when it sheds shadows, which used to change the
town's brightness.

Also changed here:

- Tonemap ACES → linear; sky blue above, pale blue at the horizon (was cream, a T-244 pick).
- Greens lifted for a summer town: lawns `#7FAB55`, quad `#719E4A`, crowns `#6B994A`/`#5D8F4E`,
  willows `#A0BC59`. Downtown ground `#A07052` → concrete `#BDB4A2`: it is sidewalk, not brick.
- Flat layers sit centimetres apart, so lakes and lawns flickered out from a few hundred metres
  up. The ground shader biases depth by height in the stack.
- Building massing gets `facade()`: windows, storeys, trim, storefronts, siding and doors drawn
  in the shader from each box's real size. 16 B more per building (+172 KB in all), no new node
  or draw.

**Changed requirement, changed assertions** in `sim_test.gd`: palette pins, seat colours
(now as authored), material-law checks (now the shared materials), the horizon colour, the bake
hash and the render buffer figure. No tolerance was widened.

## Flicker measured (2026-12-26)

The owner saw terrain flicker and water vanish on the testing site, which predates the depth bias
above. `tests/tools/flicker_probe.tscn` moves the camera 4 mm at a time and counts pixels that
change and change back (box, Compatibility renderer; not the web build):

| View | Testing site's version | Now |
| ---- | ---------------------- | --- |
| Whole town from high up | 8,949 | 238 |
| Lake LaVerne, low / high | 250 / 224 | 13 / 84 |
| Ada Hayden | 207 | 0 |
| Campus from high up | 281 | 47 |
| Downtown from high up | 113 | 125 |
| Skunk River | 1 | 2 |

Both lakes were missing from the air in the old version and are solid now. What is left is specks
on building edges.
