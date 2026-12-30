"""Cuts Muse's pictures of the upper route and of what lies on it.

Source: a folder holding the unpacked PNG files, anywhere below it (they are
far larger than the finished ones and stay out of the repository).
Writes assets/backgrounds/side_stage<nn>/up_{walk,tower,step}.webp,
assets/pickups/{lily,page}.webp and the badges in assets/ui/hud/.
Usage: python tools/build_upper_art.py <folder>   (needs Pillow and numpy)
The sizes in metres stand in scripts/upper_way.gd (LOOKS).
"""
from multiprocessing import Pool
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
PX = 160  # finished pixels per metre
# Third picture of each stage's set, and the width in metres of all three.
TOWERS = {1: "torony", 2: "soveny", 3: "feszek", 4: "torony", 5: "cso", 6: "teto", 7: "ketrec", 8: "parkany", 9: "lomb", 10: "kar"}
WIDTHS = {"walk": 3.0, "tower": 3.0, "step": 0.9}
SPECIAL = {(7, "tower"): 1.5, (8, "step"): 1.8, (10, "step"): 1.8, (3, "step"): 0.7, (7, "step"): 0.7}
HANGS = [(7, "tower"), (8, "step"), (10, "step")]  # Their chains fade out upwards.
BADGES = {"ikon_liliom": "icon_lily", "ikon_naplo": "icon_page", "ikon_ora": "icon_clock", "ikon_sertetlen": "icon_unhurt",
          "ikon_titok": "icon_secret"}


def clean(image, purple):
    """Drops the pink rest of the key colour along the edges, then crops."""
    data = np.asarray(image.convert("RGBA")).astype(np.int16)
    red, green, blue, alpha = (data[..., c] for c in range(4))
    pink = np.minimum(red, blue) - green
    # Pink streaks reach far into the paint, except where the picture itself is purple.
    solid = Image.fromarray((alpha > 200).astype("uint8") * 255)
    edge = np.asarray(solid.resize((image.width // 4, image.height // 4)).filter(ImageFilter.MinFilter(3 if purple else 15)).resize(image.size)) < 128
    alpha = np.where(edge, alpha * np.clip(1 - (pink - 40) / 40, 0, 1), alpha)
    alpha = np.where((pink > 14) & (alpha < 250), alpha * np.clip(1 - (pink - 14) / 30, 0, 1), alpha)
    spill = edge & (pink > 0)
    red = np.where(spill, np.minimum(red, green + 4), red)
    blue = np.where(spill, np.minimum(blue, green + 4), blue)
    out = Image.fromarray(np.stack([red, green, blue, alpha], -1).clip(0, 255).astype("uint8"), "RGBA")
    # A walking line with stray pixels above it would float: most of a row counts.
    alpha = np.asarray(out)[..., 3] > 60
    left, top, right, bottom = out.getchannel("A").point(lambda a: 255 if a > 60 else 0).getbbox()
    rows = alpha[:, left:right].mean(1)
    if rows.max() > 0.9 and rows[top:top + 40].max() > 0.7:
        top += int(np.argmax(rows[top:top + 40] > 0.7))
    return out.crop((left, top, right, bottom))


def resize(image, size):
    """Scales with weighted alpha, so no key colour creeps into the edges."""
    data = np.asarray(image).astype(np.float32)
    data[..., :3] *= data[..., 3:] / 255
    planes = [np.asarray(Image.fromarray(data[..., c]).resize(size, Image.LANCZOS)) for c in range(4)]
    alpha = np.clip(planes[3], 0, 255)
    colour = [np.clip(p * 255 / np.maximum(alpha, 1), 0, 255) for p in planes[:3]]
    return Image.fromarray(np.stack(colour + [alpha], -1).round().astype("uint8"), "RGBA")


def fade(image, share):
    data = np.asarray(image).copy()
    rows = np.clip(np.arange(data.shape[0]) / (data.shape[0] * share), 0, 1)
    data[..., 3] = (data[..., 3] * rows[:, None]).astype("uint8")
    return Image.fromarray(data, "RGBA")


def square(image, size, room):
    """Centres a badge or a pickup on a square picture."""
    scale = (size - 2 * room) / max(image.size)
    small = resize(image, (round(image.width * scale), round(image.height * scale)))
    out = Image.new("RGBA", (size, size))
    out.paste(small, ((size - small.width) // 2, (size - small.height) // 2))
    return out


def job(task):
    source, target, kind, value = task
    image = clean(Image.open(source), "p08" in source.stem)
    if kind == "square":
        image = square(image, value, 4)
    else:
        image = resize(image, (round(value * PX), round(value * PX * image.height / image.width)))
        if kind == "hang":
            image = fade(image, 0.2)
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.suffix == ".png":
        image.save(target, optimize=True)
    else:
        image.save(target, quality=88, method=6, exact=False)
    return "%s %dx%d %.0f KB" % (target.relative_to(ROOT), *image.size, target.stat().st_size / 1024)


def main(folder):
    files = {path.stem: path for path in Path(folder).rglob("*.png")}
    tasks = []
    for stage, tower in TOWERS.items():
        for kind, name in (("walk", "jaro"), ("tower", tower), ("step", "letra")):
            width = SPECIAL.get((stage, kind), WIDTHS[kind])
            tasks.append((files["p%02d_fel_%s" % (stage, name)], ROOT / ("assets/backgrounds/side_stage%02d/up_%s.webp" % (stage, kind)),
                          "hang" if (stage, kind) in HANGS else "plain", width))
    for name, target in BADGES.items():
        tasks.append((files[name], ROOT / f"assets/ui/hud/{target}.png", "square", 128))
    for name, target in (("ikon_liliom", "lily"), ("ikon_naplo", "page")):
        tasks.append((files[name], ROOT / f"assets/pickups/{target}.webp", "square", 192))
    with Pool(4) as pool:
        for line in pool.imap(job, tasks):
            print(line)


if __name__ == "__main__":
    main(sys.argv[1])
