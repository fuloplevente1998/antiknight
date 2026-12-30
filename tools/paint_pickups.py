#!/usr/bin/env python3
"""Paints the four pickups of the course (original shapes, no source art).

  python3 tools/paint_pickups.py   ->  assets/pickups/*.webp
"""
from math import cos, pi, sin
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[1] / "assets/pickups"
N = 1024  # Painted large, saved at a quarter.
INK = (38, 18, 20)


def shape(draw):
    mask = Image.new("L", (N, N))
    draw(ImageDraw.Draw(mask))
    return mask


def poly(points):
    return shape(lambda d: d.polygon([(x * N, y * N) for x, y in points], fill=255))


def oval(x0, y0, x1, y1):
    return shape(lambda d: d.ellipse([x0 * N, y0 * N, x1 * N, y1 * N], fill=255))


def box(x0, y0, x1, y1, r):
    return shape(lambda d: d.rounded_rectangle([x0 * N, y0 * N, x1 * N, y1 * N], r * N, fill=255))


def curve(*segments, steps=40):
    """Closed outline from cubic pieces: each [p0, c0, c1, p1]."""
    out = []
    for a, b, c, d in segments:
        for i in range(steps):
            t = i / steps
            w = ((1 - t) ** 3, 3 * t * (1 - t) ** 2, 3 * t * t * (1 - t), t ** 3)
            out.append(tuple(sum(k * p[j] for k, p in zip(w, (a, b, c, d))) for j in (0, 1)))
    return out


def grow(mask, r):
    return mask.filter(ImageFilter.GaussianBlur(r)).point(lambda v: 255 if v > 18 else 0).filter(ImageFilter.GaussianBlur(2))


def paint(canvas, mask, light, dark, bevel=34, ink=11, gloss=.5):
    """Flat shape -> lit from the upper left, with rim, shade and ink line."""
    if ink:
        canvas.alpha_composite(tint(grow(mask, ink), INK))
    m = np.asarray(mask.filter(ImageFilter.GaussianBlur(2))).astype(np.float32) / 255
    soft = np.asarray(mask.filter(ImageFilter.GaussianBlur(bevel))).astype(np.float32) / 255
    gy, gx = np.gradient(soft)
    lit = (gx + gy * 1.5) * bevel  # Slope facing the light.
    ys = np.where(m.max(1) > .5)[0]
    t = np.clip((np.arange(N) - ys[0]) / max(1, ys[-1] - ys[0]), 0, 1)[:, None]
    mix = np.clip(.72 - .6 * t + lit * .8, 0, 1)[..., None]
    color = np.array(dark) * (1 - mix) + np.array(light) * mix
    shine = np.clip(lit - .25, 0, 1)[..., None] * gloss
    color = color * (1 - shine) + 255 * shine
    canvas.alpha_composite(Image.fromarray(np.dstack([color, m * 255]).clip(0, 255).astype(np.uint8), "RGBA"))


def tint(mask, color, share=1.0):
    layer = Image.new("RGBA", (N, N), color + (0,))
    layer.putalpha(mask.point(lambda v: int(v * share)))
    return layer


def glint(canvas, mask, share=.55, blur=7):
    canvas.alpha_composite(tint(mask.filter(ImageFilter.GaussianBlur(blur)), (255, 255, 255), share))


def heart(x, y, s):
    return poly(curve([(x, y + s), (x - s * .55, y + s * .55), (x - s * 1.15, y), (x - s * .95, y - s * .5)],
                      [(x - s * .95, y - s * .5), (x - s * .75, y - s * .98), (x - s * .15, y - s * .85), (x, y - s * .35)],
                      [(x, y - s * .35), (x + s * .15, y - s * .85), (x + s * .75, y - s * .98), (x + s * .95, y - s * .5)],
                      [(x + s * .95, y - s * .5), (x + s * 1.15, y), (x + s * .55, y + s * .55), (x, y + s)]))


GOLD, BRASS = (255, 222, 122), (158, 88, 24)


def heal():
    c = Image.new("RGBA", (N, N))
    paint(c, box(.4, .13, .6, .44, .03), (214, 240, 255), (96, 140, 176))
    paint(c, oval(.17, .3, .83, .94), (206, 236, 255), (84, 118, 160))
    fluid = ImageChops.multiply(oval(.215, .345, .785, .9), shape(lambda d: d.rectangle([0, .47 * N, N, N], fill=255)))
    paint(c, fluid, (255, 92, 84), (150, 8, 34), bevel=60, ink=0)
    c.alpha_composite(tint(oval(.235, .435, .765, .505).filter(ImageFilter.GaussianBlur(3)), (255, 150, 136)))
    paint(c, heart(.5, .69, .15), (255, 244, 232), (255, 170, 160), ink=6)
    paint(c, box(.415, .045, .585, .16, .03), (206, 150, 92), (108, 62, 32))
    paint(c, box(.37, .2, .63, .265, .03), GOLD, BRASS)
    glint(c, oval(.27, .42, .35, .64), .6)
    return c


def shield():
    c = Image.new("RGBA", (N, N))

    def plate(s):
        p = lambda x, y: (.5 + (x - .5) * s, .49 + (y - .49) * s)
        return poly(curve([p(.5, .05), p(.62, .14), p(.76, .17), p(.9, .15)], [p(.9, .15), p(.93, .52), p(.8, .8), p(.5, .96)],
                          [p(.5, .96), p(.2, .8), p(.07, .52), p(.1, .15)], [p(.1, .15), p(.24, .17), p(.38, .14), p(.5, .05)]))
    paint(c, plate(1), GOLD, BRASS)
    inner = plate(.8)
    paint(c, inner, (92, 168, 255), (18, 48, 138), bevel=50, ink=7)
    half = ImageChops.multiply(inner, shape(lambda d: d.rectangle([N // 2, 0, N, N], fill=255)))
    c.alpha_composite(tint(half, (8, 22, 84), .34))
    star = [(.5 + cos(-pi / 2 + i * pi / 4) * r, .47 + sin(-pi / 2 + i * pi / 4) * r) for i in range(8) for r in [.25 if i % 2 == 0 else .095]]
    paint(c, poly(star), (255, 236, 160), (206, 130, 32), bevel=20, ink=7)
    glint(c, poly([(.2, .23), (.3, .235), (.27, .5), (.215, .5)]), .4, 10)
    return c


def power():
    c = Image.new("RGBA", (N, N))
    flame = poly(curve([(.5, .97), (.2, .97), (.06, .74), (.16, .52)], [(.16, .52), (.2, .6), (.25, .6), (.27, .58)],
                       [(.27, .58), (.2, .36), (.36, .24), (.36, .06)], [(.36, .06), (.5, .12), (.55, .2), (.57, .3)],
                       [(.57, .3), (.62, .25), (.64, .19), (.64, .14)], [(.64, .14), (.8, .3), (.76, .42), (.77, .54)],
                       [(.77, .54), (.81, .52), (.84, .48), (.85, .44)], [(.85, .44), (.98, .72), (.8, .97), (.5, .97)]))
    paint(c, flame, (255, 150, 40), (196, 26, 14), bevel=50)
    small = flame.resize((int(N * .66), int(N * .66)))
    core = Image.new("L", (N, N))
    core.paste(small, (int(N * .17), int(N * .32)))
    paint(c, core.filter(ImageFilter.GaussianBlur(6)), (255, 244, 160), (255, 158, 30), bevel=60, ink=0, gloss=.2)
    blade = Image.new("RGBA", (N, N))
    paint(blade, poly([(.5, .05), (.565, .15), (.555, .66), (.445, .66), (.435, .15)]), (244, 250, 255), (120, 140, 172), bevel=16)
    blade.alpha_composite(tint(poly([(.5, .1), (.55, .16), (.545, .65), (.5, .65)]), (60, 76, 116), .4))
    paint(blade, box(.455, .7, .545, .87, .02), (150, 74, 50), (70, 28, 26))
    paint(blade, box(.31, .645, .69, .715, .034), GOLD, BRASS)
    paint(blade, oval(.445, .845, .555, .955), GOLD, BRASS)
    c.alpha_composite(blade.rotate(-32, Image.BICUBIC))
    return c


def haste():
    c = Image.new("RGBA", (N, N))
    for i, (length, lift) in enumerate(((.5, .0), (.44, .12), (.34, .23))):  # Feathers, back to front.
        x, y = .42, .3 + lift
        paint(c, poly(curve([(x, y + .15), (x - length * .5, y + .17), (x - length * .8, y + .05), (x - length * .82, y - .17 + lift * .3)],
                            [(x - length * .82, y - .17 + lift * .3), (x - length * .5, y - .04), (x - length * .2, y - .06), (x, y - .02)])),
              (255, 255, 255), (150, 190, 226), bevel=18, ink=8)
    boot = poly(curve([(.36, .1), (.46, .13), (.56, .13), (.68, .1)], [(.68, .1), (.66, .3), (.67, .42), (.7, .5)],
                      [(.7, .5), (.78, .58), (.97, .58), (.96, .8)], [(.96, .8), (.8, .82), (.5, .82), (.34, .8)],
                      [(.34, .8), (.31, .6), (.4, .4), (.36, .1)]))
    paint(c, boot, (92, 226, 146), (12, 104, 84), bevel=46)
    paint(c, box(.325, .77, .97, .865, .035), (190, 116, 62), (92, 46, 26))
    paint(c, box(.325, .07, .715, .185, .05), GOLD, BRASS)
    paint(c, box(.36, .47, .71, .54, .03), GOLD, BRASS, bevel=16, ink=7)
    paint(c, oval(.5, .455, .6, .555), (255, 120, 96), (166, 20, 34), bevel=16, ink=7)
    glint(c, poly([(.43, .22), (.48, .22), (.5, .42), (.46, .42)]), .4, 9)
    return c


def glow():
    y, x = np.mgrid[0:256, 0:256] / 127.5 - 1
    r = np.hypot(x, y)
    core = np.clip(1 - r, 0, 1) ** 1.7
    ring = np.exp(-((r - .72) / .05) ** 2) * .55
    return Image.fromarray(np.dstack([np.full((256, 256, 3), 255), np.clip(core + ring, 0, 1) * 255]).astype(np.uint8), "RGBA")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for make in (heal, shield, power, haste):
        art = make()
        art = art.crop(art.getbbox())
        side = int(max(art.size) * 1.04)
        square = Image.new("RGBA", (side, side))
        square.paste(art, ((side - art.width) // 2, (side - art.height) // 2))
        square.resize((256, 256), Image.LANCZOS).save(OUT / f"{make.__name__}.webp", quality=92, method=6)
    glow().save(OUT / "glow.webp", quality=90, method=6)


if __name__ == "__main__":
    main()
