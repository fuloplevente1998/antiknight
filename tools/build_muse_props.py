"""Cuts Muse's extra pictures of a stage to the scale of the course.

Source: art/references/muse-2d/<n>-palya/ (full size, not shipped in the APK).
Adds pictures to assets/backgrounds/side_stage<nn>/ and leaves the rest alone.
Usage: python tools/build_muse_props.py [stage ...]   (needs Pillow and numpy)
Run it after tools/build_side_worlds.py; it adds a "muse" list to the same data.
"""
import json
from multiprocessing import Pool
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageFilter

import build_side_worlds as worlds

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

# Stages 2-10: height in metres and kind; a third number keeps only that upper
# share, where icicles, rope or lava hang below the foot of the picture.
# big: a wide landmark that needs level ground.
MUSE = {
    2: {"pavilon": (4.4, "big"), "noszobor": (3.0, "low"), "pergola": (3.0, "big"), "rozsaiv_vizeses": (3.6, "big"),
        "labirintus": (1.8, "big"), "urnasor": (1.5, "big"), "viragagy": (0.9, "low"), "kohid": (1.7, "big")},
    3: {"daru": (3.8, "big"), "oromtorony": (4.4, "big"), "faallvany": (3.8, "tall"), "hidfo": (2.6, "low"),
        "sasszobor": (3.0, "low"), "vizeses_szikla": (4.2, "tall"), "sasfeszek": (2.4, "low"), "kotel_korlat": (1.0, "low")},
    4: {"jegkapu": (4.6, "big"), "kristalycsoport": (2.2, "low"), "kardos_zaszlo": (3.2, "low"), "jegdaru": (3.8, "big"),
        "fagyott_vizeses": (2.6, "big"), "jeglovag": (2.9, "low"), "havas_fal": (1.6, "big", 0.8), "kek_tuztal": (2.0, "low")},
    5: {"kalapacsos_szobor": (4.6, "tall"), "olvasztotegely": (3.2, "big"), "prestomb": (1.75, "hang"), "lavaomles": (3.4, "tall", 0.785),
        "fogaskerekek": (2.4, "big"), "ullo_zaszlo": (3.2, "low"), "kovacsmuhely": (1.9, "big"), "csosor": (1.8, "big")},
    6: {"szelmalom": (5.6, "big"), "favazas_haz": (4.4, "big"), "szekerrakomany": (1.7, "big"), "buzatabla": (1.4, "low"),
        "ostromgep": (2.4, "big"), "karokapu": (1.8, "big"), "tyukol": (1.5, "low"), "napraforgok": (1.9, "low")},
    7: {"csuklyas_fulke": (3.8, "tall"), "koponyafal": (2.6, "big"), "fuggo_ketrec": (1.8, "hang"), "koponyas_zaszlo": (3.2, "low"),
        "gyertyaoltar": (1.8, "big"), "nyitott_szarkofag": (1.4, "big"), "vaskapu": (3.6, "big"), "torott_oszlop": (3.4, "tall")},
    8: {"viadukt": (4.0, "big"), "hidrom": (1.8, "big", 0.835), "lancos_ketrec": (3.2, "low"), "tuzoszlop": (2.6, "low"),
        "tepett_zaszlo": (3.4, "low"), "orbodo": (3.0, "big"), "sziklatu": (4.6, "tall"), "kotel_gerenda": (2.7, "big")},
    9: {"kapuerod": (4.8, "big"), "ortorony": (5.0, "tall"), "szarvas_zaszlo": (3.4, "low"), "orszobor": (3.4, "low"),
        "paliszadfal": (1.8, "big"), "mohas_rom": (2.4, "big"), "fahid": (1.4, "big"), "oregfenyo": (5.2, "tall")},
    10: {"kiraly_orias": (5.0, "tall"), "uvegablak_kapu": (5.0, "big"), "trebuchet": (3.8, "big"), "koronas_zaszlo": (3.4, "low"),
         "arany_oroszlan": (2.5, "low"), "vizeses_terasz": (2.2, "big"), "barikad": (1.5, "big"), "tuzgolyo": (1.7, "low")}}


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


def rim(image):
    """Takes the magenta key colour out of the edges, never out of real roses."""
    data = np.asarray(image).copy()
    clean = np.asarray(worlds.unspill(image, True))
    solid = Image.fromarray(((data[..., 3] > 225) * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(9))
    edge = np.asarray(solid) == 0
    data[edge] = clean[edge]
    # What is left of the tint: red and blue come down to a neutral grey.
    colour = data[..., :3].astype(np.float32)
    spill = np.minimum(colour[..., 0], colour[..., 2]) - colour[..., 1]
    over = np.where(edge, np.clip(spill - 12, 0, None), 0) * 0.8
    colour[..., 0] -= over
    colour[..., 2] -= over
    data[..., :3] = colour.clip(0, 255).astype(np.uint8)
    return Image.fromarray(data, "RGBA")


def warm(image):
    """Pink glow and pink grass tips were yellow before the key colour came."""
    data = np.asarray(image).astype(np.float32)
    pink = np.clip((data[..., 2] - data[..., 1] * 0.8) / 40, 0, 1) * (data[..., 0] > data[..., 1])
    data[..., 1] += pink * 0.72 * np.clip(data[..., 0] - data[..., 1], 0, None)
    data[..., 2] *= 1 - 0.5 * pink
    return Image.fromarray(data.clip(0, 255).astype(np.uint8), "RGBA")


def matched(image):
    """Cuts the blurred ends of a border off where its outline matches best."""
    solid = np.asarray(image)[..., 3] > 128
    fade, step, best = 120, 12, None
    for left in range(round(image.width * 0.07), round(image.width * 0.3), step):
        for right in range(round(image.width * 0.7), round(image.width * 0.93), step):
            miss = (solid[:, left:left + fade] != solid[:, right - fade:right]).mean()
            if best is None or miss < best[0]:
                best = (miss, left, right)
    return image.crop((best[1], 0, best[2], image.height))


def mist(image):
    """Dissolve the straight upper cut of a panorama into the haze behind it."""
    pixels = np.asarray(image.convert("RGBA")).astype(float)
    height, width = pixels.shape[:2]
    x = np.arange(width) / width
    depth = 0.42 + 0.06 * np.sin(x * 19 + 1) + 0.04 * np.sin(x * 47)
    part = np.clip(np.arange(height)[:, None] / height / depth[None, :], 0, 1)
    pixels[:, :, 3] *= part * part * (3 - 2 * part)
    return Image.fromarray(pixels.round().astype("uint8"), "RGBA")


def world(stage):
    source = ROOT / f"art/references/muse-2d/{stage}-palya"
    out = ROOT / f"assets/backgrounds/side_stage{stage:02d}"
    sizes = {}
    for name, (height, kind, *keep) in MUSE[stage].items():
        image = cut(rim(load(source, f"p{stage:02d}_{name}")))
        if name == "gyertyaoltar":
            image = warm(image)
        if keep:
            image = image.crop((0, 0, image.width, round(image.height * keep[0])))
        size = (round(height * worlds.PX * image.width / image.height), round(height * worlds.PX))
        worlds.save(resize(image, size), out, name, True)
        sizes[name] = [height, round(size[0] / worlds.PX, 3), kind]
    scene = worlds.crown(worlds.shoulders(cut(rim(load(source, f"p{stage:02d}_kulissza")))))
    if stage == 9:
        scene = mist(scene)
    worlds.save(resize(scene, (1280, round(1280 * scene.height / scene.width))), out, "scene", True)
    front = cut(rim(load(source, f"p{stage:02d}_eloter")))
    if stage == 3:
        front = warm(front)
    worlds.save(strip(matched(front)), out, "border", True)
    return sizes


def other_stages(stages):
    known = json.loads(worlds.DATA.read_text().split("const WORLDS := ", 1)[1])
    with Pool(4) as pool:
        for stage, sizes in zip(stages, pool.map(world, stages)):
            known[str(stage)]["muse"] = sizes
    worlds.write(known)


if __name__ == "__main__":
    wanted = [int(a) for a in sys.argv[1:]] or list(range(1, 11))
    if 1 in wanted:
        stage_one()
    other_stages([n for n in wanted if n > 1])
