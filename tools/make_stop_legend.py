"""Bakes the T-245 STOP legend — the texture on every stop sign's face.

One "STOP" in the town's own letterform (the bundled Oswald — the SignText
font), rasterized once here instead of per sign at boot: a Label3D cannot be
instanced, and 400+ of them would each cost a node and a draw. The world
places ONE quad mesh in a MultiMesh (scripts/ames_world.gd, the `StopLegends`
family under `Intersections/`) and maps this image onto every sign.

Run from the repo root. Pillow is a maintainer's tool here, not a game
dependency (the same standing as tools/gen_sfx.py):

    python tools/make_stop_legend.py

Writes assets/generated/stop_legend.png — white caps on transparent, 1024 x
512 for the 0.75 m x 0.375 m quad (the octagon's own flat-to-flat width —
AmesWorld.STOP_LEGEND_SIZE). The proportions follow the real sign: MUTCD's
R1-1 is a 30 x 30 in face carrying a 10 in legend (Section 2B.04), so the
cap height is one third of the face, 0.25 m — the plaque legibility budget's
140 m per metre of cap height reads it to ~35 m. The weight (600 on Oswald's
200-700 axis) stands in for the FHWA Series B alphabet's stroke.

tests/sim_test.gd (stop_sign_legend) re-measures the written image against
these numbers — change a constant here AND there.
"""

import os

from PIL import Image, ImageDraw, ImageFont

FONT = os.path.join("assets", "fonts", "oswald_variable.ttf")
OUT = os.path.join("assets", "generated", "stop_legend.png")

TEX_W, TEX_H = 1024, 512
QUAD_W, QUAD_H = 0.75, 0.375 ## Metres the quad spans (STOP_LEGEND_SIZE).
CAP_M = 0.25                 ## Cap height in metres — one third of the face.
WEIGHT = 600


def _cap_pixels():
    """The cap height in texture pixels: CAP_M on the quad, mapped 1:1."""
    return CAP_M * TEX_H / QUAD_H


def _font_for_cap(cap_px):
    """The Oswald instance whose T (flat cap, flat base) is `cap_px` tall."""
    lo, hi = 8, 2048
    while hi - lo > 1:
        size = (lo + hi) // 2
        font = ImageFont.truetype(FONT, size)
        font.set_variation_by_axes([WEIGHT])
        if font.getbbox("T")[3] - font.getbbox("T")[1] < cap_px:
            lo = size
        else:
            hi = size
    return ImageFont.truetype(FONT, hi)


def make():
    font = _font_for_cap(round(_cap_pixels()))
    ## The coverage mask: antialiased grayscale, no colour to fringe later.
    ## Drawn once at the origin and re-placed on its MEASURED ink box —
    ## Pillow's layout bbox and its rasterizer disagree by a few pixels, and
    ## the ink must sit centred to the pixel so the quad's transform IS the
    ## sign's face.
    scratch = Image.new("L", (TEX_W, TEX_H), 0)
    ImageDraw.Draw(scratch).text((0, 0), "STOP", font=font, fill=255)
    left, top, right, bottom = scratch.getbbox()
    mask = Image.new("L", (TEX_W, TEX_H), 0)
    mask.paste(scratch.crop((left, top, right, bottom)), (
        round((TEX_W - (right - left)) / 2.0),
        round((TEX_H - (bottom - top)) / 2.0)))

    image = Image.new("RGBA", (TEX_W, TEX_H), (255, 255, 255, 255))
    image.putalpha(mask)
    image.save(OUT, optimize=True)

    ink = mask.getbbox()
    print("%s: %d x %d, %.1f KB" % (OUT, TEX_W, TEX_H, os.path.getsize(OUT) / 1024))
    print("  font size %d px, weight %d, cap %.1f px = %.3f m" % (
        font.size, WEIGHT, _cap_pixels(), CAP_M))
    print("  ink box %s = %.3f m wide, centred on (%.1f, %.1f)" % (
        ink, (ink[2] - ink[0]) * QUAD_W / TEX_W,
        (ink[0] + ink[2]) / 2.0, (ink[1] + ink[3]) / 2.0))


if __name__ == "__main__":
    make()
