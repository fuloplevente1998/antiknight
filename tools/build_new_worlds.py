#!/usr/bin/env python3
"""Pictures of the worlds 11-15 for the 3D way, the far view and the upper route.

Source: art/references/chucky-2d/<n>-palya. Writes into side_stage<n>: paving,
paving_form (normal, height, soft height), latkep, scene, border, up_walk,
up_tower, up_step. Prints the loose stones for OWN_PAVING in side_world_scene3d.gd.
Usage: python3 tools/build_new_worlds.py [11 12 ...]
"""
from multiprocessing import Pool
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "art/references/chucky-2d"
ART = ROOT / "assets/backgrounds"
N = 1024
RING = np.minimum(np.arange(N), N - np.arange(N)).astype(float)
AIR = {11: (.525, .49, .468), 12: (.922, .684, .448), 13: (.401, .446, .86), 14: (.523, .642, .593), 15: (.832, .825, .891)}
# How dark a joint is against the stones around it.
JOINT = {11: .74, 12: .86, 13: .82, 14: .7, 15: .72}
# Painted ladders of older worlds in the colours of the new ones: stage, tint, colour kept.
STEPS = {11: (1, (.9, .95, 1.05), .8), 12: (1, (1.25, 1.1, .9), .9), 13: (7, (.8, .92, 1.35), .5), 14: (9, (.85, 1.0, .8), .9), 15: (2, (1.0, 1.0, 1.02), .95)}
# The front growth: picture, left, top, right, bottom (shares), light.
BORDERS = {11: ("near_a", .06, .2, .94, .86, 1.0), 12: ("near_c", .08, .0, .92, .72, 1.0), 13: ("near_c", .04, .0, .96, .5, 1.0),
           14: ("near_a", .02, .1, .98, .9, 1.0), 15: ("near_a", .04, .0, .96, .5, 1.0)}


def gauss(s):
    v = np.exp(-.5 * (RING / s) ** 2)
    return np.fft.rfft(v / v.sum())


def soft(a, s):
    """A blur that runs on over the borders of the tile."""
    for axis in (0, 1):
        shape = [1] * a.ndim
        shape[axis] = -1
        a = np.fft.irfft(np.fft.rfft(a, axis=axis) * gauss(s).reshape(shape), n=N, axis=axis)
    return a


def close(a):
    """Shares the jump between the left and the right border."""
    jump = a[:, :3].mean(1) - a[:, -3:].mean(1)
    jump = np.stack([np.convolve(np.pad(jump[:, c], 20, "wrap"), np.ones(41) / 41, "valid") for c in range(3)], 1)
    x = np.arange(N)
    left, right = np.exp(-x / 60) * .5, np.exp(-(N - 1 - x) / 60) * .5
    return a - jump[:, None] * left[None, :, None] + jump[:, None] * right[None, :, None]


def stones(depth):
    """Whole stones of the picture that may lie loose: four of a middling size."""
    small = depth[::4, ::4] > 11
    seen = np.zeros_like(small)
    found = []
    size = small.shape[0]
    for y in range(size):
        for x in range(size):
            if not small[y, x] or seen[y, x]:
                continue
            stack, spots = [(y, x)], []
            seen[y, x] = True
            while stack:
                b, a = stack.pop()
                spots.append((b, a))
                for q, p in ((b + 1, a), (b - 1, a), (b, a + 1), (b, a - 1)):
                    if 0 <= q < size and 0 <= p < size and small[q, p] and not seen[q, p]:
                        seen[q, p] = True
                        stack.append((q, p))
            ys, xs = zip(*spots)
            y0, y1, x0, x1 = min(ys), max(ys) + 1, min(xs), max(xs) + 1
            if min(y0, x0) > 2 and max(y1, x1) < size - 2 and len(spots) > .82 * (y1 - y0) * (x1 - x0) and min(y1 - y0, x1 - x0) > 16:
                found.append((x0, y0, x1 - x0, y1 - y0))
    found.sort(key=lambda b: b[2] * b[3])
    pick = found[len(found) // 4:][:4]
    return ", ".join("Rect2(%.4f,%.4f,%.4f,%.4f)" % tuple(v / size for v in b) for b in pick)


def paving(n):
    a = np.asarray(Image.open(SOURCE / f"{n}-palya/3d_jarda.webp").convert("RGB").resize((N, N), Image.LANCZOS)).astype(float)
    a = close(a)
    a = close(a.transpose(1, 0, 2)).transpose(1, 0, 2)
    low = soft(a.mean(2), 70)
    a *= (low.mean() / low)[..., None] ** .6
    lum = a.mean(2)
    joint = soft(lum, 1.6) < soft(lum, 34) * JOINT[n]
    if n == 13:  # Glowing veins run in the joints too.
        joint |= soft(a[..., 2] - a[..., 0], 1.6) > 70
    pad = Image.fromarray(np.pad(joint, 16, "wrap").astype("uint8") * 255).filter(ImageFilter.MedianFilter(9))
    joint = np.asarray(pad)[16:-16, 16:-16] > 128
    # Distance to the next joint, a chamfer that wraps round.
    depth = np.where(joint, 0., 40.)
    for _ in range(30):
        for axis in (0, 1):
            for way in (1, -1):
                depth = np.minimum(depth, np.roll(depth, way, axis) + 1)
        for y in (1, -1):
            for x in (1, -1):
                depth = np.minimum(depth, np.roll(depth, (y, x), (0, 1)) + 1.41)
    t = np.clip((depth - 1) / 20, 0, 1)
    high = 1 - (1 - t) ** 2.4
    grain = (lum - soft(lum, 14)) / lum.mean()
    high = np.clip((high + np.clip(grain, -.2, .2) * .35 * np.clip((depth - 4) / 6, 0, 1)) * .92 + .05, 0, 1)
    a, high, depth = (np.rot90(v, -1) for v in (a, high, depth))  # The courses lie across the way.
    hs = soft(high, 2.6)
    slope = .07 / (4.4 / N) / 2
    gx, gy = (np.roll(hs, -1, 1) - np.roll(hs, 1, 1)) * slope, (np.roll(hs, -1, 0) - np.roll(hs, 1, 0)) * slope
    form = np.stack([.5 - gx / 3, .5 - gy / 3, hs, soft(high, 7)], 2)
    out = ART / f"side_stage{n}"
    Image.fromarray(np.clip(a, 0, 255).astype("uint8")).save(out / "paving.webp", quality=88, method=6)
    Image.fromarray((np.clip(form, 0, 1) * 255 + .5).astype("uint8"), "RGBA").save(out / "paving_form.webp", lossless=True, method=6, exact=True)
    return f"    {n}: [{stones(depth)}],"


def blur(a, r):
    return np.asarray(Image.fromarray(np.clip(a * 255, 0, 255).astype("uint8")).filter(ImageFilter.GaussianBlur(r))).astype(float) / 255


def shrink(image, width):
    """Scales with weighted alpha, so nothing from outside creeps into the edges."""
    size = (width, round(width * image.height / image.width))
    data = np.asarray(image).astype(np.float32)
    data[..., :3] *= data[..., 3:] / 255
    planes = [np.asarray(Image.fromarray(data[..., c]).resize(size, Image.LANCZOS)) for c in range(4)]
    alpha = np.clip(planes[3], 0, 255)
    colour = [np.clip(p * 255 / np.maximum(alpha, 1), 0, 255) for p in planes[:3]]
    return Image.fromarray(np.stack(colour + [alpha], -1).round().astype("uint8"), "RGBA")


def view(n):
    """The landmark: foot and cut sides faded, a haze over its lower half."""
    a = np.asarray(Image.open(SOURCE / f"{n}-palya/3d_latkep.webp").convert("RGBA")).astype(float) / 255
    rgb, al = a[..., :3].copy(), a[..., 3]
    al = np.clip((al - (.55 if n == 15 else .35)) / (.4 if n == 15 else .5), 0, 1)
    al = np.minimum(al, np.asarray(Image.fromarray((al * 255).astype("uint8")).filter(ImageFilter.MinFilter(5))).astype(float) / 255)
    high, wide = al.shape
    xs, ys = np.flatnonzero((al > .5).sum(0) > 4), np.flatnonzero((al > .5).sum(1) > 8)
    x0, x1, y0, y1 = xs[0], xs[-1], ys[0], ys[-1]
    if n != 15:
        y1 = int(y1 - .115 * (y1 - y0))
    x, y = np.arange(wide)[None, :], np.arange(high)[:, None]
    foot = np.clip((y1 - y) / (.2 * (y1 - y0)), 0, 1)
    side = np.clip(np.minimum(x - x0, x1 - x) / (.1 * (x1 - x0)), 0, 1)
    down = np.clip((y - (y0 + .55 * (y1 - y0))) / (.2 * (y1 - y0)), 0, 1)
    solid = (al > .6).astype(float)
    al = al * foot ** 2 * (3 - 2 * foot) * (1 - down * (1 - side ** 2 * (3 - 2 * side)))
    # Clear parts take the colour of their neighbours, so no rim is drawn.
    fill, done = np.tile(rgb.mean((0, 1)), (high, wide, 1)), np.zeros((high, wide), bool)
    for r in (2, 6, 18):
        m = blur(solid, r)
        c = np.stack([blur(rgb[..., k] * solid, r) for k in range(3)], 2) / np.maximum(m, .02)[..., None]
        new = ~done & (m > .05)
        fill[new] = c[new]
        done |= new
    rgb = rgb * solid[..., None] + fill * (1 - solid[..., None])
    haze = (.10 + .35 * np.clip((y - (y0 + .5 * (y1 - y0))) / (.5 * (y1 - y0)), 0, 1) ** 1.5)[..., None]
    rgb = rgb * (1 - haze) + np.array(AIR[n]) * haze
    out = Image.fromarray((np.clip(np.dstack([rgb, al]), 0, 1) * 255 + .5).astype("uint8"), "RGBA")
    out = out.crop((max(x0 - 6, 0), max(y0 - 6, 0), min(x1 + 7, wide), min(y1 + 1, high)))
    out.save(ART / f"side_stage{n}/latkep.webp", quality=90, method=6, exact=True)
    shrink(out, 1280).save(ART / f"side_stage{n}/scene.webp", quality=84, method=6, exact=True)
    return out.size


def crop(image):
    """The picture without its clear margin, from the line that carries feet."""
    alpha = np.asarray(image)[..., 3] > 60
    left, top, right, bottom = image.getchannel("A").point(lambda a: 255 if a > 60 else 0).getbbox()
    rows = alpha[:, left:right].mean(1)
    if rows.max() > .9 and rows[top:top + 40].max() > .7:
        top += int(np.argmax(rows[top:top + 40] > .7))
    return image.crop((left, top, right, bottom))


def upper(n):
    out = ART / f"side_stage{n}"
    for name, target in (("fel_jaro", "up_walk"), ("fel_parkany", "up_tower")):
        shrink(crop(Image.open(SOURCE / f"{n}-palya/{name}.webp").convert("RGBA")), 480).save(out / f"{target}.webp", quality=88, method=6)
    stage, tint, keep = STEPS[n]
    data = np.asarray(Image.open(ART / f"side_stage{stage:02d}/up_step.webp").convert("RGBA")).astype(float)
    grey = data[..., :3].mean(2, keepdims=True)
    data[..., :3] = (grey + (data[..., :3] - grey) * keep) * np.array(tint)
    Image.fromarray(data.clip(0, 255).astype("uint8"), "RGBA").save(out / "up_step.webp", quality=88, method=6)


def border(n):
    name, left, top, right, bottom, light = BORDERS[n]
    image = Image.open(ART / f"side_stage{n}/{name}.webp").convert("RGBA")
    w, h = image.size
    data = np.asarray(image.crop((round(left * w), round(top * h), round(right * w), round(bottom * h)))).astype(np.float32).copy()
    data[..., :3] *= data[..., 3:] / 255 * light
    if n == 11:  # A ragged upper line where the picture is cut.
        x = np.linspace(0, 2 * np.pi, data.shape[1])
        line = data.shape[0] * (.1 + .05 * np.sin(3 * x) + .03 * np.sin(7 * x + 1))
        data *= np.clip((np.arange(data.shape[0])[:, None] - line) / 14, 0, 1)[..., None]
    fade = 120
    mix = np.linspace(0, 1, fade)[None, :, None]
    data = np.concatenate([data[:, -fade:] * (1 - mix) + data[:, :fade] * mix, data[:, fade:-fade]], 1)
    data[..., :3] *= 255 / np.maximum(data[..., 3:], 1)
    whole = shrink(Image.fromarray(np.clip(data, 0, 255).round().astype("uint8"), "RGBA"), 1280)
    sheet = Image.new("RGBA", (1280, 250))
    sheet.paste(whole, (0, max(0, 250 - whole.height)))
    sheet.save(ART / f"side_stage{n}/border.webp", quality=90, method=6)


def world(n):
    upper(n)
    border(n)
    return n, view(n), paving(n)


if __name__ == "__main__":
    with Pool(3) as pool:
        for n, size, text in pool.imap(world, [int(v) for v in sys.argv[1:]] or sorted(AIR)):
            print(f"# {n}: far view {size}\n{text}")
