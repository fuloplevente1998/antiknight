#!/usr/bin/env python3
"""Paints the seamless ground tiles of the 3D view (original, procedural).

Usage: python3 tools/paint_ground_tiles.py [output directory]
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024  # Painted at double size, saved at half.


def wrapped(draw, points, colour):
    for dx in (-SIZE, 0, SIZE):
        for dy in (-SIZE, 0, SIZE):
            draw.polygon([(x + dx, y + dy) for x, y in points], fill=colour)


def blur(image, radius):
    wide = Image.new("RGB", (SIZE * 3, SIZE * 3))
    for i in range(3):
        for j in range(3):
            wide.paste(image, (i * SIZE, j * SIZE))
    return wide.filter(ImageFilter.GaussianBlur(radius)).crop((SIZE, SIZE, SIZE * 2, SIZE * 2))


def blot(rng, x, y, wide, high, rough=0.2, steps=18):
    return [
        (x + math.cos(a) * wide * rng.uniform(1 - rough, 1 + rough),
         y + math.sin(a) * high * rng.uniform(1 - rough, 1 + rough))
        for a in (math.tau * i / steps for i in range(steps))
    ]


def patches(rng, base, tones, count, reach, soft):
    image = Image.new("RGB", (SIZE, SIZE), base)
    draw = ImageDraw.Draw(image)
    for _ in range(count):
        size = rng.uniform(*reach)
        wrapped(draw, blot(rng, rng.uniform(0, SIZE), rng.uniform(0, SIZE), size, size * 0.7), rng.choice(tones))
    return blur(image, soft)


def grass(rng):
    image = patches(rng, (92, 138, 50), [(78, 122, 44), (108, 154, 58), (86, 130, 46), (122, 164, 64)], 90, (50, 130), 22)
    draw = ImageDraw.Draw(image)
    tones = [(66, 108, 38), (82, 128, 44), (120, 166, 62), (142, 184, 76), (104, 150, 54)]
    for _ in range(520):
        x, y = rng.uniform(0, SIZE), rng.uniform(0, SIZE)
        dark = rng.random() < 0.45
        wrapped(draw, blot(rng, x, y + 3, 17, 7), (68, 110, 40))
        for blade in range(rng.randint(5, 8)):
            lean = rng.uniform(-15, 15)
            tall = rng.uniform(16, 34)
            foot = x + rng.uniform(-13, 13)
            tone = rng.choice(tones[:3] if dark else tones[1:])
            wrapped(draw, [(foot - 3.4, y + 4), (foot + 3.4, y + 4), (foot + lean * 0.5 + 2, y - tall * 0.6), (foot + lean, y - tall)], tone)
    return image


def earth(rng):
    image = patches(rng, (124, 104, 84), [(108, 90, 72), (138, 118, 96), (116, 98, 78), (148, 128, 104)], 110, (40, 120), 14)
    draw = ImageDraw.Draw(image)
    for _ in range(150):
        x, y = rng.uniform(0, SIZE), rng.uniform(0, SIZE)
        size = rng.choice((9, 12, 16, 22, 34))
        shape = blot(rng, x, y, size, size * 0.7, 0.14, 9)
        tone = rng.choice([(146, 130, 112), (130, 114, 98), (158, 142, 122)])
        wrapped(draw, [(px + 3, py + size * 0.28) for px, py in shape], (78, 64, 52))
        wrapped(draw, shape, tone)
        wrapped(draw, [(x + (px - x) * 0.62 - 2, y + (py - y) * 0.5 - size * 0.16) for px, py in shape], tuple(c + 20 for c in tone))
    return image


def snow(rng):
    image = patches(rng, (222, 232, 246), [(204, 218, 240), (234, 241, 250), (212, 225, 243), (242, 247, 253)], 80, (60, 170), 20)
    draw = ImageDraw.Draw(image)
    for _ in range(46):
        x, y = rng.uniform(0, SIZE), rng.uniform(0, SIZE)
        wide = rng.uniform(40, 110)
        for k, tone in enumerate([(190, 207, 235), (246, 250, 254)]):
            arc = [(x + wide * t / 8, y + 9 * math.sin(math.pi * (t + 8) / 16) * -1 - k * 6) for t in range(-8, 9)]
            wrapped(draw, arc + [(px, py + 9 * (1 - ((px - x) / wide) ** 2)) for px, py in reversed(arc)], tone)
    return blur(image, 2.2)


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/backgrounds/side_common")
    for name, paint in (("grass", grass), ("earth", earth), ("snow", snow)):
        image = blur(paint(random.Random(name)), 0.8)
        image.resize((SIZE // 2, SIZE // 2), Image.Resampling.BOX).save(out / f"ground_{name}.webp", quality=88, method=6)


if __name__ == "__main__":
    main()
