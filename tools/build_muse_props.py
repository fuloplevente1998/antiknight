"""Cuts Muse's extra pictures of a stage to the scale of the course.

Source: art/references/muse-2d/<n>-palya/ (full size, not shipped in the APK).
Adds pictures to assets/backgrounds/side_stage<nn>/ and leaves the rest alone.
Usage: python tools/build_muse_props.py   (needs Pillow and numpy)
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
PX = 160  # finished pixels per metre
# Standing pictures of stage one: name, source, height in metres.
PROPS = [("lion", "oroszlan", 2.4), ("fountain", "szokokut", 2.6), ("great_banner", "nagy_zaszlo", 3.3),
         ("flower_urn", "viragurna", 2.0), ("fire_bowl", "tuztal", 1.55), ("cargo", "ladak_hordok", 1.55),
         ("palisade", "karosor", 1.3), ("arch", "ives_fal", 3.1)]
# The fire bowl's rim in the source: middle column, top row, and its bend. The
# painted fire above it goes, because the game burns its own moving flame there.
RIM = (510, 513, 0.0007)
GATE_WIDTH = 1500  # finished pixels, the two closing cypresses included
STRIP = (1280, 250)  # finished foreground: one repeat, only its sharp upper part


def load(folder, name):
    return Image.open(folder / f"{name}.webp").convert("RGBA")


def cut(image):
    """Crops to the visible paint; faint specks outside it do not count."""
    return image.crop(image.getchannel("A").point(lambda a: 255 if a > 40 else 0).getbbox())


def resize(image, size):
    """Scales with weighted alpha, so no key colour creeps into the edges."""
    data = np.asarray(image).astype(np.float32)
    data[..., :3] *= data[..., 3:] / 255
    planes = [np.asarray(Image.fromarray(data[..., c]).resize(size, Image.LANCZOS)) for c in range(4)]
    alpha = np.clip(planes[3], 0, 255)
    colour = [np.clip(p * 255 / np.maximum(alpha, 1), 0, 255) for p in planes[:3]]
    return Image.fromarray(np.stack(colour + [alpha], -1).round().astype("uint8"), "RGBA")


def put_out(image):
    """Takes the painted fire off the bowl, along the curve of its rim."""
    data = np.asarray(image).copy()
    rows, columns = np.mgrid[:image.height, :image.width]
    data[rows < RIM[1] + RIM[2] * (columns - RIM[0]) ** 2] = 0
    return Image.fromarray(data, "RGBA")


def gate(image, tree):
    """The castle gate; a cypress stands before each cut end of its wall."""
    image = cut(image)
    tree = cut(tree)
    height = round(image.height * 0.66)
    tree = resize(tree, (round(height * tree.width / tree.height * 1.15), height))
    half = tree.width // 2
    sheet = Image.new("RGBA", (image.width + 2 * half, image.height))
    sheet.paste(image, (half, 0))
    sheet.alpha_composite(tree, (0, image.height - height))
    sheet.alpha_composite(tree.transpose(Image.FLIP_LEFT_RIGHT), (sheet.width - tree.width, image.height - height))
    return resize(sheet, (GATE_WIDTH, round(GATE_WIDTH * sheet.height / sheet.width)))


def strip(image):
    """The flower border: its two ends melt into each other for the repeat."""
    image = cut(image)
    data = np.asarray(image).astype(np.float32)
    data[..., :3] *= data[..., 3:] / 255
    fade = 120
    mix = np.linspace(0, 1, fade)[None, :, None]
    joint = data[:, -fade:] * (1 - mix) + data[:, :fade] * mix
    data = np.concatenate([joint, data[:, fade:-fade]], 1)
    data[..., :3] *= 255 / np.maximum(data[..., 3:], 1)
    whole = Image.fromarray(np.clip(data, 0, 255).round().astype("uint8"), "RGBA")
    return resize(whole, (STRIP[0], round(STRIP[0] * whole.height / whole.width))).crop((0, 0) + STRIP)


def stage_one():
    source = ROOT / "art/references/muse-2d/1-palya"
    out = ROOT / "assets/backgrounds/side_stage01"
    for name, picture, height in PROPS:
        image = load(source, f"p01_{picture}")
        if name == "fire_bowl":
            image = put_out(image)
        image = cut(image)
        size = (round(height * PX * image.width / image.height), round(height * PX))
        resize(image, size).save(out / f"{name}.webp", quality=92, method=6)
        print(name, round(size[0] / PX, 2), "x", height, "m")
    tree = Image.open(out / "cypress_a.webp").convert("RGBA")
    gate(load(source, "p01_kulissza"), tree).save(out / "mid_c.webp", quality=90, method=6)
    strip(load(source, "p01_eloter")).save(out / "border.webp", quality=90, method=6)


if __name__ == "__main__":
    stage_one()
