#!/usr/bin/env python3
"""Cuts the low growth beside the 3D route out of each world's own pictures.

Every world gets one strip of four clumps (bush, flowers, rubble, snow ...):
a piece of its painted scenery inside a ragged dome, standing on a flat foot.

  python3 tools/cut_undergrowth.py [stage ...]  ->  side_stageNN/undergrowth.webp
"""
from math import pi, sin
from pathlib import Path
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ART = Path(__file__).resolve().parents[1] / "assets/backgrounds"
CELL = (320, 200)
# picture, left, top, right, bottom (shares), light, leafy edge
PIECES = {
    1: [("../parallax/stage01/04_near", .8, .75, .99, .98, 1.0, 1), ("roses", .0, .0, .55, .98, 1.0, 1), ("../parallax/stage01/03_middle", .54, .86, .68, .99, 1.1, 1), ("roses", .45, .0, 1.0, .98, 1.0, 1)],
    2: [("near_a", .0, .38, .3, .98, 1.0, 1), ("near_a", .68, .38, .98, .98, 1.0, 1), ("near_b", .08, .56, .42, .98, 1.15, 1), ("near_b", .5, .56, .84, .98, 1.15, 1)],
    3: [("near_c", .13, .03, .37, .28, 1.05, 1), ("near_c", .7, .03, .97, .28, 1.05, 1), ("near_b", .56, .76, .98, .99, 1.15, 0), ("near_a", .28, .28, .56, .56, 1.5, 0)],
    4: [("near_a", .3, .38, .56, .66, 1.35, 0), ("near_a", .52, .3, .84, .6, 1.4, 0), ("near_b", .1, .05, .42, .4, 1.1, 0), ("near_b", .56, .03, .9, .4, 1.1, 0)],
    5: [("near_c", .1, .72, .36, .95, 1.5, 0), ("near_c", .68, .72, .94, .95, 1.5, 0), ("near_b", .1, .12, .36, .5, 1.5, 0), ("near_b", .3, .55, .6, .95, 1.4, 0)],
    6: [("near_b", .5, .34, .76, .98, 1.0, 1), ("near_b", .06, .4, .32, .98, 1.0, 1), ("near_c", .56, .5, .88, .72, 1.1, 1), ("near_c", .2, .4, .42, .6, 1.1, 1)],
    7: [("near_b", .14, .55, .46, .95, 2.2, 0), ("near_b", .5, .55, .84, .95, 2.2, 0), ("near_c", .15, .5, .5, .95, 2.2, 0), ("near_a", .3, .55, .6, .98, 1.4, 0)],
    8: [("near_d", .1, .28, .42, .56, 1.6, 1), ("near_d", .55, .28, .9, .56, 1.6, 1), ("near_b", .1, .1, .32, .5, 1.3, 1), ("near_a", .4, .42, .8, .62, 1.9, 1)],
    9: [("near_a", .14, .5, .44, .68, 1.5, 1), ("near_a", .56, .5, .88, .7, 1.5, 1), ("near_c", .1, .03, .38, .38, 1.15, 1), ("near_d", .3, .5, .66, .8, 1.5, 1)],
    10: [("near_b", .04, .68, .3, .94, 1.05, 1), ("near_b", .56, .68, .8, .94, 1.05, 1), ("near_b", .24, .7, .44, .94, 1.05, 1), ("near_a", .3, .2, .58, .62, 1.05, 0)],
    11: [("near_a", .2, .52, .46, .82, 1.5, 0), ("near_a", .1, .3, .36, .84, 1.5, 0), ("near_a", .68, .4, .94, .84, 1.5, 0), ("near_d", .4, .58, .72, .95, 1.7, 0)],
    12: [("near_a", .5, .5, .78, .97, 1.2, 1), ("near_c", .14, .04, .46, .5, 1.1, 1), ("near_c", .5, .02, .82, .46, 1.1, 1), ("near_a", .04, .62, .32, .97, 1.2, 1)],
    13: [("near_b", .1, .1, .42, .95, 1.3, 0), ("near_b", .5, .05, .82, .9, 1.2, 0), ("near_d", .6, .25, .96, .62, 1.3, 0), ("near_c", .02, .06, .3, .34, 1.2, 0)],
    14: [("near_c", .2, .1, .52, .85, 1.6, 1), ("near_c", .5, .15, .84, .9, 1.6, 1), ("near_d", .04, .28, .36, .72, 1.5, 1), ("near_d", .55, .5, .92, .92, 1.6, 1)],
    15: [("near_a", .04, .04, .34, .4, 1.05, 1), ("near_a", .62, .04, .94, .4, 1.05, 1), ("near_c", .08, .42, .42, .72, 1.05, 1), ("near_d", .0, .35, .26, .92, 1.05, 1)],
}


def dome(rng, leafy):
    """A low heap: rounded lobes over a flat foot, leaf tips or stones outside."""
    w, h = CELL[0] * 2, CELL[1] * 2
    mask = Image.new("L", (w, h))
    draw = ImageDraw.Draw(mask)
    lobes = 7 if leafy else 5
    for i in range(lobes):
        t = (i + .5) / lobes
        x = w * (.12 + .76 * t) + rng.uniform(-12, 12)
        top = h * (.94 - .8 * sin(pi * (.12 + .76 * t)) ** .8 * rng.uniform(.76, 1))
        r = w / lobes * rng.uniform(.78, 1.0)
        draw.rounded_rectangle([max(4, x - r), top, min(w - 4, x + r), h + r], r * .95, fill=255)
    if leafy:
        edge = np.asarray(mask.filter(ImageFilter.FIND_EDGES))
        ys, xs = np.where(edge[4:-10, 4:-4] > 128)
        for i in rng.sample(range(len(xs)), min(260, len(xs))):
            x, y = xs[i] + 4, ys[i] + 4
            a, long, wide = rng.uniform(-1.1, 1.1) + (x - w / 2) / w * 1.6, rng.uniform(12, 26), rng.uniform(4, 8)
            dx, dy = np.sin(a), -np.cos(a)
            draw.polygon([(x - dy * wide - dx * 6, y + dx * wide - dy * 6), (x + dx * long, y + dy * long), (x + dy * wide - dx * 6, y - dx * wide - dy * 6)], fill=255)
    return mask.resize(CELL, Image.LANCZOS)


def piece(number, item, rng):
    name, x0, y0, x1, y1, light, leafy = item
    art = Image.open(ART / f"side_stage{number:02d}/{name}.webp").convert("RGBA")
    cut = art.crop((int(x0 * art.width), int(y0 * art.height), int(x1 * art.width), int(y1 * art.height)))
    # Fill the picture's shape to the cell without bending it much.
    scale = max(CELL[0] / cut.width, CELL[1] / cut.height)
    cut = cut.resize((max(CELL[0], round(cut.width * scale)), max(CELL[1], round(cut.height * scale))), Image.LANCZOS)
    left, top = (cut.width - CELL[0]) // 2, (cut.height - CELL[1]) // 2
    cut = cut.crop((left, top, left + CELL[0], top + CELL[1]))
    data = np.asarray(cut).astype(np.float32)
    mask = np.asarray(dome(rng, leafy)).astype(np.float32) / 255
    soft = np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(15))).astype(np.float32) / 255
    gy, gx = np.gradient(soft)
    round_ = 1 + np.clip((gx + gy * 1.6) * 15, -.35, .4)  # Lit from the upper left like the paintings.
    foot = 1 - .45 * np.clip((np.arange(CELL[1]) / CELL[1] - .55) / .45, 0, 1)[:, None] ** 1.5
    data[..., :3] *= (light * round_ * foot)[..., None]
    data[..., 3] *= mask
    return Image.fromarray(data.clip(0, 255).astype(np.uint8), "RGBA")


def main():
    for number in [int(value) for value in sys.argv[1:]] or PIECES:
        items = PIECES[number]
        rng = random.Random(number * 7)
        strip = Image.new("RGBA", (CELL[0] * 4, CELL[1]))
        for i, item in enumerate(items):
            strip.paste(piece(number, item, rng), (i * CELL[0], 0))
        strip.save(ART / f"side_stage{number:02d}/undergrowth.webp", quality=90, method=6)


if __name__ == "__main__":
    main()
