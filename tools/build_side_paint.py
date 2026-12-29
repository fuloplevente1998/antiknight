"""Builds the painted 2D course art of stage one from our own backdrop.

The walkway, trees and greenery are cut from the painted parallax layers, so
the playable course and the background come from the same hand.
Usage: python tools/build_side_paint.py   (needs Pillow and numpy)
"""
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets/backgrounds/parallax/stage01"
OUT = ROOT / "assets/backgrounds/side_stage01"
SCALE = 128  # pixels per metre of the finished walkway
CAP = 92     # height of the rounded cap stones
ROW = 100    # height of one brick row
ROWS = 6
# Cap stones ending on every joint the course needs: [width in metres, stone].
CAPS = [(2, "a"), (2, "e"), (2, "a*"), (2, "b"), (1, "f"), (1, "f*"), (2, "e*"),
        (1, "f"), (1, "f*"), (2, "b*")]
CAP_BOXES = {"a": (493, 519, 628, 577), "e": (343, 519, 493, 577),
             "b": (493, 519, 628, 577), "f": (262, 519, 343, 577)}
BRICKS = [(277, 624, 376, 688), (377, 624, 461, 688), (506, 624, 602, 688),
          (602, 624, 665, 688), (810, 624, 862, 688)]

near = Image.open(SOURCE / "04_near.webp").convert("RGBA")
middle = Image.open(SOURCE / "03_middle.webp").convert("RGBA")


def crop(image, box, size):
    piece = image.crop(box).resize(size, Image.LANCZOS)
    return piece.filter(ImageFilter.UnsharpMask(1.6, 70, 2))


def tone(piece, gain):
    data = np.asarray(piece).astype(float)
    data[..., :3] = np.clip(data[..., :3] * gain, 0, 255)
    return Image.fromarray(data.astype("uint8"), "RGBA")


def leaves(data):
    """Olive to green paint; the sunlit stone stays below that hue."""
    red, green, blue = data[..., 0], data[..., 1], data[..., 2]
    fresh = (green > red * 0.86) & (green > blue * 1.7) & (red < 225)
    return fresh | ((green > red * 0.77) & (green > blue * 2.3))


def grow(mask, size):
    return np.asarray(Image.fromarray((mask * 255).astype("uint8")).filter(ImageFilter.MaxFilter(size))) > 0


def box_mean(values, radius):
    size = radius * 2 + 1
    total = np.pad(np.pad(values, radius), ((1, 0), (1, 0))).cumsum(0).cumsum(1)
    return (total[size:, size:] - total[:-size, size:] - total[size:, :-size] + total[:-size, :-size]) / size ** 2


def bare(image, box):
    """The stone of a box with painted leaves filled in from around them."""
    data = np.asarray(image.crop(box)).astype(float)
    hole = grow(leaves(data) | (data[..., 3] < 250), 5)
    known = np.where(hole, 0.0, 1.0)
    colour = data[..., :3] * known[..., None]
    fill = np.zeros_like(colour)
    done = np.zeros_like(known)
    for radius in (2, 4, 8, 16, 32):
        soft = lambda a, r=radius: box_mean(a, r)
        weight = soft(known)
        new = (weight > 0.12) & (done == 0)
        for c in range(3):
            fill[..., c][new] = (soft(colour[..., c]) / np.maximum(weight, 1e-3))[new]
        done[new] = 1
    grain = np.random.default_rng(5).normal(0, 3, known.shape)[..., None]
    data[..., :3] = np.where(hole[..., None], np.clip(fill + grain, 0, 255), data[..., :3])
    data[..., 3] = 255
    return Image.fromarray(data.astype("uint8"), "RGBA")


def walkway():
    rng = random.Random(4)
    wall = Image.new("RGBA", (16 * SCALE, ROW * ROWS))
    stones = [bare(near, box) for box in BRICKS]
    for row in range(ROWS):
        # Every row closes on itself, so the wall repeats along the course.
        widths = []
        last = None
        while sum(w for _, w in widths) < wall.width - 110:
            index = rng.choice([i for i in range(len(BRICKS)) if i != last])
            last = index
            box = BRICKS[index]
            widths.append((index, (box[2] - box[0]) * ROW / (box[3] - box[1]) * rng.uniform(1.0, 1.25)))
        stretch = wall.width / sum(w for _, w in widths)
        shift = rng.randint(0, 300)
        x = 0.0
        for index, width in widths:
            left, right = round(x * stretch), round((x + width) * stretch)
            brick = stones[index].resize((right - left, ROW), Image.LANCZOS).filter(ImageFilter.UnsharpMask(1.6, 70, 2))
            if rng.random() < 0.5:
                brick = brick.transpose(Image.FLIP_LEFT_RIGHT)
            brick = tone(brick, rng.uniform(0.84, 1.0))
            for at in (left + shift, left + shift - wall.width):
                wall.paste(brick, (at, row * ROW))
            x += width
    wall.convert("RGB").save(OUT / "wall.webp", quality=90)

    caps = Image.new("RGBA", (16 * SCALE, CAP), (0, 0, 0, 0))
    outline = near.crop(CAP_BOXES["a"]).getchannel("A")
    x = 0
    for metres, name in CAPS:
        size = (metres * SCALE, CAP)
        box = CAP_BOXES[name[0]]
        cap = bare(near, box)
        if name[0] == "e": # Keeps its blossom sprig, but not the pot above.
            sprig = Image.new("L", cap.size, 0)
            sprig.paste(255, (0, 14, *cap.size))
            cap.paste(near.crop(box), (0, 0), sprig.filter(ImageFilter.GaussianBlur(3)))
        cap = cap.resize(size, Image.LANCZOS).filter(ImageFilter.UnsharpMask(1.6, 70, 2))
        # One clean outline for all: no pot or crate feet from the source.
        edge = np.asarray(outline.resize(size, Image.LANCZOS)).astype(float)
        px = np.minimum(np.arange(size[0]), np.arange(size[0])[::-1])[None, :]
        py = np.minimum(np.arange(CAP), np.arange(CAP)[::-1])[:, None]
        corner = np.hypot(np.clip(16 - px, 0, None), np.clip(16 - py, 0, None))
        edge *= np.clip(16.5 - corner, 0, 1)
        cap.putalpha(Image.fromarray(edge.astype("uint8")))
        if name[0] == "b":
            cap = tone(cap, 0.93)
        if name.endswith("*"):
            cap = cap.transpose(Image.FLIP_LEFT_RIGHT)
        caps.alpha_composite(cap, (x, 0))
        x += metres * SCALE
    assert x == caps.width
    caps.save(OUT / "caps.webp", quality=92)


def tree(name, points):
    """Cuts a cypress along a hand-set outline with a leafy, ragged edge."""
    left = min(p[1] for p in points) - 6
    right = max(p[2] for p in points) + 6
    top, bottom = points[0][0], points[-1][0]
    image = middle.crop((left, top, right, bottom))
    data = np.asarray(image).astype(float)
    rows = np.arange(top, bottom)
    a = np.interp(rows, [p[0] for p in points], [p[1] for p in points])
    b = np.interp(rows, [p[0] for p in points], [p[2] for p in points])
    rng = np.random.default_rng(3)
    a += np.convolve(rng.normal(0, 3.2, len(rows)), np.ones(3) / 3, "same")
    b += np.convolve(rng.normal(0, 3.2, len(rows)), np.ones(3) / 3, "same")
    columns = np.arange(left, right)[None, :]
    mask = np.clip(np.minimum(columns - a[:, None] - 1.5, b[:, None] - 1.5 - columns), 0, 1)
    data[..., 3] *= mask
    image = Image.fromarray(data.astype("uint8"), "RGBA")
    crop(image, (0, 0, *image.size), (image.width * 2, image.height * 2)).save(OUT / name, quality=92)


def greenery(name, box, source=near):
    """Leaves and white blossom only; the painted stone behind drops out."""
    image = Image.new("RGBA", (box[2] - box[0], box[3] - box[1]))
    for shift in (0, source.width): # The layer repeats, so a clump may cross its edge.
        image.paste(source, (shift - box[0], -box[1]))
    data = np.asarray(image).astype(float)
    red, green, blue = data[..., 0], data[..., 1], data[..., 2]
    leaf = leaves(data)
    around = np.asarray(Image.fromarray((leaf * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(4))) > 110
    blossom = (blue > red * 0.68) & (red > 185) & grow(leaf, 9)
    dark = (red + green + blue < 230) & around
    full = (leaf | grow(blossom, 3) | dark) & (data[..., 3] > 128)
    # Only clumps survive: grow from the dense parts, drop loose specks.
    clump = full & (box_mean(leaf.astype(float), 5) > 0.45)
    for _ in range(14):
        clump = grow(clump, 3) & full
    # Leaves shrink away towards the side edges instead of a straight cut.
    height, width = clump.shape
    wave = 9 + 7 * np.sin(np.arange(height) * 0.23) + 4 * np.sin(np.arange(height) * 0.71)
    columns = np.arange(width)[None, :]
    clump &= (columns > wave[:, None]) & (columns < width - wave[::-1][:, None])
    mask = Image.fromarray((clump * 255).astype("uint8"))
    mask = mask.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3))
    mask = np.asarray(mask.filter(ImageFilter.GaussianBlur(0.6))).astype(float) / 255
    height, width = mask.shape
    edge = np.minimum(np.arange(width), np.arange(width)[::-1])[None, :]
    mask *= np.clip(edge / 5.0, 0, 1)
    data[..., 3] *= mask
    image = Image.fromarray(data.astype("uint8"), "RGBA")
    crop(image, (0, 0, *image.size), (width * 2, height * 2)).save(OUT / name, quality=92)


OUT.mkdir(parents=True, exist_ok=True)
walkway()
tree("cypress_a.webp", [(259, 843, 846), (285, 836, 851), (310, 826, 859), (350, 815, 871),
                        (400, 809, 879), (450, 806, 884), (480, 814, 881), (497, 832, 868)])
tree("cypress_b.webp", [(295, 752, 757), (315, 744, 767), (345, 734, 780), (390, 718, 802),
                        (430, 711, 809), (460, 715, 807), (485, 728, 798), (497, 742, 784)])
# Pot and crate stand against open sky in the source, so they cut out clean.
crop(near, (262, 401, 428, 521), (332, 240)).save(OUT / "pot.webp", quality=92)
crop(near, (108, 468, 258, 521), (300, 106)).save(OUT / "crate.webp", quality=92)
greenery("ivy_a.webp", (690, 512, 830, 692))
greenery("ivy_b.webp", (158, 520, 282, 700))
greenery("ivy_c.webp", (900, 508, 1386, 720))
