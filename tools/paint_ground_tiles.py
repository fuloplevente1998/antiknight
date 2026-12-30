#!/usr/bin/env python3
"""Paints the ground of the 3D view (original, procedural): seamless tiles, the
mask of its bare patches and the tufts that stand on it.

Usage: python3 tools/paint_ground_tiles.py [output directory]
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024


def wrapped(draw, points, colour):
    xs, ys = [x for x, _ in points], [y for _, y in points]
    for dx in (-SIZE, 0, SIZE):
        for dy in (-SIZE, 0, SIZE):
            if max(xs) + dx >= 0 and min(xs) + dx < SIZE and max(ys) + dy >= 0 and min(ys) + dy < SIZE:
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


def clouds(seed, size, slope, lowest=1):
    """Seamless noise from 0 to 1; a steeper slope gives softer, wider shapes."""
    noise = np.random.default_rng(seed)
    fx, fy = np.meshgrid(np.fft.fftfreq(size) * size, np.fft.fftfreq(size) * size)
    far = np.hypot(fx, fy)
    power = np.where(far >= lowest, np.maximum(far, 1) ** -slope, 0)
    field = np.fft.ifft2(np.fft.fft2(noise.normal(size=(size, size))) * power).real
    return np.argsort(np.argsort(field, axis=None)).reshape(size, size) / (size * size - 1)


def ramp(field, colours):
    stops = np.linspace(0, 1, len(colours))
    return np.stack([np.interp(field, stops, [c[k] for c in colours]) for k in range(3)], axis=-1)


def lit(colour, height, depth):
    """Light from the upper left on a height field."""
    slope = (np.roll(height, 1, 0) - np.roll(height, -1, 0)) + (np.roll(height, 1, 1) - np.roll(height, -1, 1))
    return Image.fromarray(np.clip(colour * (1 - np.clip(slope * depth, -0.35, 0.35))[..., None], 0, 255).astype(np.uint8))


def grass(rng):
    tone = clouds(1, SIZE, 1.7, 2)
    image = lit(ramp(tone, [(46, 66, 24), (62, 84, 30), (76, 98, 36)]), clouds(2, SIZE, 1.0), 1.5)
    draw = ImageDraw.Draw(image)
    greens = [(70, 98, 34), (84, 114, 40), (98, 128, 46), (112, 142, 54), (130, 156, 66), (146, 154, 78)]
    blades = 26000
    for i in range(blades):
        x, y = rng.uniform(0, SIZE), rng.uniform(0, SIZE)
        rich = tone[int(y), int(x)]
        # Later blades lie on top and catch more light.
        k = min(5, max(0, int(rich * 2.4 + i / blades * 2.6 + rng.uniform(-0.6, 0.9))))
        tall, lean = rng.uniform(9, 25) * (0.75 + rich * 0.5), rng.gauss(0, 9)
        half = rng.uniform(0.7, 1.5)
        wrapped(draw, [(x - half, y), (x + half, y), (x + lean * 0.45 + half * 0.7, y - tall * 0.6), (x + lean, y - tall), (x + lean * 0.35 - half * 0.6, y - tall * 0.6)],
                tuple(int(c * rng.uniform(0.93, 1.07)) for c in greens[k]))
    for _ in range(150):  # Clover and fallen leaves.
        x, y = rng.uniform(0, SIZE), rng.uniform(0, SIZE)
        if rng.random() < 0.7:
            for a in range(3):
                wrapped(draw, blot(rng, x + 4 * math.cos(a * 2.1), y + 3 * math.sin(a * 2.1), 3.6, 2.8, 0.1, 8), rng.choice([(92, 134, 58), (76, 116, 48)]))
        else:
            wrapped(draw, blot(rng, x, y, rng.uniform(3, 6), 2.4, 0.2, 7), rng.choice([(146, 112, 56), (128, 90, 46)]))
    return image


def earth(rng):
    tone = clouds(3, SIZE, 1.5, 2)
    grain = clouds(4, SIZE, 0.55)
    height = clouds(5, SIZE, 1.35, 4)
    image = lit(ramp(tone * 0.7 + grain * 0.3, [(74, 58, 43), (100, 80, 60), (122, 100, 77), (142, 120, 95)]), height * 0.75 + grain * 0.08, 5.0)
    draw = ImageDraw.Draw(image)
    for _ in range(1500):
        x, y = rng.uniform(0, SIZE), rng.uniform(0, SIZE)
        size = min(24, 2.2 * rng.paretovariate(1.5))
        shape = blot(rng, x, y, size, size * 0.72, 0.16, 9)
        stone = rng.choice([(138, 124, 108), (118, 104, 90), (150, 136, 118), (128, 108, 86)])
        wrapped(draw, [(px + size * 0.12, py + size * 0.3) for px, py in shape], (62, 48, 37))
        wrapped(draw, shape, stone)
        if size > 5:
            wrapped(draw, [(x + (px - x) * 0.62 - 1, y + (py - y) * 0.5 - size * 0.16) for px, py in shape], tuple(c + 16 for c in stone))
    for _ in range(260):  # Twigs and dry stalks.
        x, y, a = rng.uniform(0, SIZE), rng.uniform(0, SIZE), rng.uniform(0, math.pi)
        dx, dy = math.cos(a) * rng.uniform(6, 18), math.sin(a) * rng.uniform(4, 11)
        wrapped(draw, [(x, y), (x + dx, y + dy), (x + dx + 0.8, y + dy + 1.6), (x + 0.8, y + 1.8)], rng.choice([(86, 66, 44), (152, 130, 92)]))
    return image


def snow(rng):
    drift = clouds(6, SIZE, 3.0, 2)
    # Wind ripples bend around the drifts.
    y = np.arange(SIZE)[:, None] / SIZE
    ripple = 0.5 + 0.5 * np.sin(math.tau * (y * 14 + drift * 5 + clouds(8, SIZE, 2.8) * 1.4))
    grain = clouds(7, SIZE, 0.4)
    height = drift * 3.2 + ripple * 0.16 * clouds(9, SIZE, 2.8) + grain * 0.012
    # The hollows and the shaded slopes turn blue instead of grey.
    slope = np.clip((np.roll(height, 2, 0) - np.roll(height, -2, 0)) * 9, -0.5, 0.5)
    image = Image.fromarray(ramp(np.clip(drift * 0.4 + 0.36 - slope * 0.6 + grain * 0.12, 0, 1), [(172, 194, 228), (204, 219, 241), (228, 237, 249), (246, 249, 253)]).astype(np.uint8))
    draw = ImageDraw.Draw(image)
    for _ in range(420):  # Glints.
        x, y = rng.uniform(0, SIZE), rng.uniform(0, SIZE)
        wrapped(draw, [(x - 1.3, y), (x, y - 1.3), (x + 1.3, y), (x, y + 1.3)], (255, 255, 255))
    return image


def cover():
    """Red: where the ground lies bare. Green: light and shade. Blue: dry patches."""
    bare = clouds(11, 256, 1.75, 3)
    layers = [bare * 0.85 + clouds(12, 256, 0.9) * 0.15, clouds(13, 256, 1.6, 2), clouds(14, 256, 1.9, 2)]
    return Image.fromarray((np.stack(layers, axis=-1) * 255).astype(np.uint8))


CELL = (512, 320)  # One tuft, painted at double size; four stand side by side.


def tufts(rng, tones, blossoms, frost):
    strip = Image.new("RGBA", (CELL[0] * 4, CELL[1]), tones[2] + (0,))
    for kind in range(4):
        image = Image.new("RGBA", CELL, tones[2] + (0,))
        draw = ImageDraw.Draw(image)
        heads = []
        count = [150, 110, 130, 90][kind]
        for i in range(count):
            front = i / count
            foot = CELL[0] / 2 + rng.gauss(0, 1) * [88, 70, 95, 60][kind]
            foot = min(CELL[0] - 60, max(60, foot))
            middle = 1 - abs(foot - CELL[0] / 2) / (CELL[0] / 2)
            tall = CELL[1] * rng.uniform(0.35, [0.72, 0.95, 0.6, 0.9][kind]) * (0.45 + 0.55 * middle) * (1.05 - 0.4 * front)
            lean = (foot - CELL[0] / 2) * 0.45 + rng.gauss(0, 26)
            lean = min(CELL[0] - 8 - foot, max(8 - foot, lean))
            half = rng.uniform(3.0, 5.4)
            left, right = [], []
            for step in range(7):
                t = step / 6
                x, y = foot + lean * t ** 1.8, CELL[1] + 2 - tall * (t - 0.12 * t ** 3)
                wide = half * (1 - t) ** 0.7 + 0.3
                left.append((x - wide, y))
                right.append((x + wide, y))
            tone = tones[min(len(tones) - 1, max(0, int(front * len(tones) + rng.uniform(-0.8, 0.8))))]
            draw.polygon(left + right[::-1], fill=tone + (255,))
            # The lit half of the blade.
            draw.polygon(left + [((a[0] + b[0]) / 2, a[1]) for a, b in zip(left, right)][::-1], fill=tuple(min(255, int(c * 1.14)) for c in tone) + (255,))
            if frost:
                draw.line(left[3:], fill=(236, 244, 252, 255), width=5)
            if kind in (1, 3) and rng.random() < 0.08:
                heads.append(left[-1])
        for x, y in heads:
            colour, size = rng.choice(blossoms), rng.uniform(6, 10)
            x, y = min(CELL[0] - 14, max(14, x)), max(14, y)
            for a in range(6):
                draw.ellipse([x + size * math.cos(a) * 0.8 - size * 0.55, y + size * math.sin(a) * 0.7 - size * 0.5, x + size * math.cos(a) * 0.8 + size * 0.55, y + size * math.sin(a) * 0.7 + size * 0.5], fill=colour + (255,))
            draw.ellipse([x - size * 0.4, y - size * 0.4, x + size * 0.4, y + size * 0.4], fill=(232, 186, 72, 255))
        # Darker towards the foot, as if rooted in the shade.
        pixels = np.asarray(image).astype(float)
        pixels[..., :3] *= np.interp(np.arange(CELL[1]) / CELL[1], [0, 0.55, 1], [1.06, 0.96, 0.6])[:, None, None]
        if frost:  # A little snow has settled around the foot.
            mound = CELL[1] - 46 * np.sqrt(np.clip(1 - ((np.arange(CELL[0]) - CELL[0] / 2) / 215) ** 2, 0, 1))
            below = np.arange(CELL[1])[:, None] > mound[None, :]
            shade = np.interp(np.arange(CELL[1]), [CELL[1] - 46, CELL[1]], [1.0, 0.88])[:, None, None]
            pixels = np.where(below[..., None], np.concatenate([np.array([240.0, 246.0, 253.0]) * shade * np.ones((1, CELL[0], 1)), np.full((*CELL[::-1], 1), 255.0)], axis=-1), pixels)
        strip.paste(Image.fromarray(np.clip(pixels, 0, 255).astype(np.uint8)), (kind * CELL[0], 0))
    return strip.resize((CELL[0] * 2, CELL[1] // 2), Image.Resampling.LANCZOS)


TUFTS = {
    "grass": ([(50, 72, 26), (68, 96, 34), (88, 120, 42), (108, 140, 52), (130, 160, 66), (152, 174, 84)], [(246, 244, 236), (240, 214, 92), (214, 72, 66)], False),
    "earth": ([(62, 52, 34), (86, 72, 46), (108, 92, 58), (132, 114, 72), (156, 136, 88)], [(150, 104, 160), (186, 150, 190)], False),
    "snow": ([(66, 88, 104), (84, 108, 124), (106, 130, 146), (132, 156, 172)], [(226, 238, 250)], True),
}


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/backgrounds/side_common")
    for name, paint in (("grass", grass), ("earth", earth), ("snow", snow)):
        blur(paint(random.Random(name)), 0.5).save(out / f"ground_{name}.webp", quality=84, method=6)
        tufts(random.Random(name), *TUFTS[name]).save(out / f"tufts_{name}.webp", quality=88, method=6)
    cover().save(out / "ground_cover.webp", quality=92, method=6)


if __name__ == "__main__":
    main()
