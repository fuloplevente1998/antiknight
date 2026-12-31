"""Builds the painted 2D course art of stage one from Chucky's pictures.

Source: art/references/chucky-2d/1-palya/ (full size, not shipped in the APK).
Every sheet leaves at PX pixels per metre, so the scale of the paint is even.
Usage: python tools/build_side_paint.py   (needs Pillow and numpy)
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "art/references/chucky-2d/1-palya"
OUT = ROOT / "assets/backgrounds/side_stage01"
PX = 160       # finished pixels per metre
STONE = 217    # source pixels per metre of the walkway picture
CAP = 136      # finished height of the cap stones
# Cap stones of the source: first and last pixel (the last one wraps around).
STONES = {"a": (80, 512), "b": (513, 953), "c": (954, 1257), "d": (1258, 1615)}
# Stones between the joints the course needs: [width in metres, stone].
CAPS = [(2, "a"), (2, "b"), (2, "d"), (2, "a"), (1, "c"), (1, "d"), (2, "b"),
        (1, "c"), (1, "d"), (2, "b")]
ROWS = [(638, 880), (408, 636)]  # brick rows of the source, joint to joint
# Standing pictures: name, source, height in metres.
PROPS = [("planter", "viragcserep_1", 1.3), ("urn", "viragcserep_2", 1.7), ("statue", "szobor", 2.6),
         ("lamp", "lampas", 2.7), ("brazier", "kandelaber", 1.9), ("barrel", "hordo", 1.1),
         ("crate", "lada", 1.0), ("balustrade", "korlat", 0.95), ("roses", "rozsabokor", 1.15),
         ("signpost", "utjelzo", 1.55), ("cypress_a", "ciprus_1", 3.6), ("cypress_b", "ciprus_2", 3.2),
         ("banner", "rudzaszlo", 1.75), ("ivy_a", "borostyan_1", 1.9), ("finish", "celzaszlo", 4.4)]


def load(name):
    return Image.open(SOURCE / f"{name}.webp").convert("RGBA")


def solid(image):
    """Box of the visible paint; faint specks outside it do not count."""
    return image.getchannel("A").point(lambda a: 255 if a > 40 else 0).getbbox()


def resize(image, size):
    """Scales with weighted alpha, so no dark or light fringe creeps in."""
    data = np.asarray(image).astype(np.float32)
    data[..., :3] *= data[..., 3:] / 255
    planes = [np.asarray(Image.fromarray(data[..., c]).resize(size, Image.LANCZOS)) for c in range(4)]
    alpha = np.clip(planes[3], 0, 255)
    colour = [np.clip(p * 255 / np.maximum(alpha, 1), 0, 255) for p in planes[:3]]
    return Image.fromarray(np.stack(colour + [alpha], -1).round().astype("uint8"), "RGBA")


def tone(image, gain):
    data = np.asarray(image).astype(float)
    data[..., :3] = np.clip(data[..., :3] * np.array(gain), 0, 255)
    return Image.fromarray(data.astype("uint8"), "RGBA")


def mean(image):
    data = np.asarray(image).astype(float)
    return data[data[..., 3] > 200][:, :3].mean(0)


def save(image, name, quality=92):
    image.save(OUT / f"{name}.webp", quality=quality, method=6)


def walkway():
    source = np.asarray(load("jarda")).copy()
    source = np.concatenate([source, source[:, :200]], 1)
    strip = source[207:404].copy()
    # A faint smear floats above one stone; everything below the rim is solid.
    strip[..., 3] = np.where(strip[..., 3] < 190, 0, strip[..., 3])
    strip[34:, :, 3] = 255
    caps = np.zeros((strip.shape[0], 16 * STONE, 4), np.float32)
    x = 0
    for metres, name in CAPS:
        first, last = STONES[name]
        stone = strip[:, first:last]
        width = metres * STONE
        if metres == 1: # Joins both ends of a longer stone instead of squeezing it.
            fade = 60
            half = (width + fade) // 2
            left, right = stone[:, :half].astype(float), stone[:, -(width + fade - half):].astype(float)
            mix = np.linspace(0, 1, fade)[None, :, None]
            joint = left[:, -fade:] * (1 - mix) + right[:, :fade] * mix
            stone = np.concatenate([left[:, :-fade], joint, right[:, fade:]], 1).astype("uint8")
        caps[:, x:x + width] = np.asarray(Image.fromarray(stone, "RGBA").resize((width, strip.shape[0]), Image.LANCZOS))
        x += width
    assert x == caps.shape[1]
    save(resize(Image.fromarray(caps.astype("uint8"), "RGBA"), (16 * PX, CAP)), "caps")

    # Two real brick rows, laid twice with different joints: 7.08 x 4.42 m.
    rows = []
    for top, bottom in ROWS:
        row = np.asarray(load("jarda").convert("RGB"))[top:bottom].astype(np.float32)
        if top < 600: # Lifts the painted shadow of the cap stones off this row.
            for c in range(3):
                light = np.concatenate([row[..., c]] * 3, 1).astype("uint8")
                light = np.asarray(Image.fromarray(light).filter(ImageFilter.GaussianBlur(38))).astype(float)
                light = light[:, row.shape[1]:row.shape[1] * 2]
                row[..., c] *= np.clip(row[..., c].mean() * 1.04 / light, 0.85, 1.7)
        rows.append(np.asarray(Image.fromarray(np.clip(row, 0, 255).astype("uint8")).resize((1536, 240), Image.LANCZOS)))
    wall = [rows[0], rows[1], np.roll(rows[0], 690, 1), np.roll(rows[1], 610, 1)]
    Image.fromarray(np.concatenate(wall)).resize((1152, 720), Image.LANCZOS).save(OUT / "wall.webp", quality=90)
    stone = mean(load("jarda"))

    # Corner stones of an open end: the rounded top one, then its lower fellow.
    end = load("jarda_veg").crop((155, 611, 903, 1337))
    corner, block = end.crop((0, 0, 237, 362)), end.crop((0, 362, 237, 610))
    column = Image.new("RGBA", (237, 362 + 248 * 4))
    column.paste(corner, (0, 0))
    for i in range(4):
        column.paste(tone(block, 1.0 - 0.03 * (i % 2)), (0, 362 + 248 * i))
    column = tone(column, stone.mean() / mean(column).mean())
    save(resize(column, (round(0.8 * PX), round(0.8 * PX * column.height / 237))), "corner")

    slab = load("ugrotomb")
    slab = slab.crop(solid(slab))
    slab = tone(slab, 1 + (stone / mean(slab) - 1) * 0.75)
    save(resize(slab, (round(2.06 * PX), round(0.64 * PX))), "slab")


def props():
    for name, source, height in PROPS:
        image = load(source)
        image = image.crop(solid(image))
        size = (round(height * PX * image.width / image.height), round(height * PX))
        save(resize(image, size), name)


def long_ivy():
    """The wide ivy ran off both picture edges: leaves thin out there instead."""
    image = load("borostyan_2")
    image = image.crop(solid(image))
    data = np.asarray(image).copy()
    height, width = data.shape[:2]
    rows = np.arange(height)
    rng = np.random.default_rng(8)
    ragged = np.interp(rows, np.arange(0, height + 30, 15), rng.uniform(-26, 26, height // 15 + 2 + (height % 15 > 0)))[:height]
    inset = 20 + rows * 0.16 + ragged
    x = np.arange(width)[None, :]
    keep = np.clip(np.minimum(x - inset[:, None], width - inset[::-1][:, None] - rows[:, None] * 0.05 - x) / 3, 0, 1)
    data[..., 3] = (data[..., 3] * keep).astype("uint8")
    save(resize(Image.fromarray(data, "RGBA"), (round(1.75 * PX * width / height), round(1.75 * PX))), "ivy_b")


def pairs():
    """Two states of one object share one box, so nothing jumps on a change."""
    on, off = load("ellenorzo_ki"), load("ellenorzo_be")
    box = (330, 258, 696, 1277)
    size = (round(2.9 * PX * 366 / 1019), round(2.9 * PX))
    save(resize(on.crop(box), size), "checkpoint_on")
    moved = Image.new("RGBA", off.size)
    moved.paste(off, (1, -1))
    save(resize(moved.crop(box), size), "checkpoint_off")
    # Spike blades slide up behind the iron pad.
    size = (round(1.55 * PX), round(1.55 * PX * 606 / 1114))
    save(resize(load("tuske_ki").crop((212, 215, 1326, 821)), size), "spikes")
    pad = load("tuske_be").crop((212, 574, 1326, 820))
    save(resize(pad, (size[0], round(1.55 * PX * 246 / 1114))), "spike_pad")


def flame():
    """Four frames in equal cells, each standing on the same foot."""
    image = load("lang")
    alpha = np.asarray(image.getchannel("A"))
    used = (alpha > 60).sum(0) > 6
    edges = np.flatnonzero(np.diff(np.concatenate([[0], used.astype(int), [0]])))
    runs = [(a, b) for a, b in zip(edges[::2], edges[1::2]) if b - a > 100]
    assert len(runs) == 4, runs
    cell = Image.new("RGBA", (4 * 400, 560))
    for i, (a, b) in enumerate(runs):
        a, b = max(0, a - 6), b + 6
        frame = image.crop((a, 0, b, image.height))
        hot = np.asarray(frame).astype(float)
        weight = ((hot[..., 1] > 190) & (hot[..., 3] > 200)).sum(0)
        foot = int((weight * np.arange(len(weight))).sum() / max(weight.sum(), 1))
        cell.alpha_composite(frame.crop((max(0, foot - 200), 225, foot + 200, 785)), (i * 400 + max(0, 200 - foot), 0))
    save(resize(cell, (4 * 128, 179)), "flame")


def water():
    image = load("viz").crop((0, 242, 1536, 1024))
    save(resize(image, (6 * PX, round(6 * PX * 782 / 1536))), "water", 88)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    walkway()
    props()
    long_ivy()
    pairs()
    flame()
    water()


# Other tools borrow the helpers above: importing must not rebuild stage one.
if __name__ == "__main__":
    main()
