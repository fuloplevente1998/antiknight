"""Builds the painted 2D course art of stages 2-15 from Chucky's pictures.

Source: art/references/chucky-2d/<n>-palya/ and kozos-csapdak/ (not shipped).
Output: assets/backgrounds/side_stage<nn>/, side_common/ and the measured
sizes in scripts/side_world_data.gd.
Every brick row leaves exactly STEP metres tall, so terrain that rises in
multiples of STEP always meets the wall on a joint.
Usage: python tools/build_side_worlds.py [--walk] [stage ...]   (needs Pillow, numpy)
"""
import json
from multiprocessing import Pool
import sys

import numpy as np
from PIL import Image, ImageFilter

import build_side_paint as paint

PX = 128        # finished pixels per metre
STEP = 0.8      # height of one brick row in metres
RISE = 0.3      # moss, grass or snow kept above the walking surface
ART = paint.ROOT / "art/references/chucky-2d"
ASSETS = paint.ROOT / "assets/backgrounds"
DATA = paint.ROOT / "scripts/side_world_data.gd"
LOSSY = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=1
compress/lossy_quality=0.84
mipmaps/generate=true
process/fix_alpha_border=true
detect_3d/compress_to=0
"""
# Walkway picture: walking surface, then the joints below cap stone and rows.
WALKS = {
    2: (193, 228, 288, 351, 411, 471), 3: (168, 212, 282, 355, 428),
    4: (655, 721, 785, 850, 917, 963), 5: (680, 737, 794, 850, 908, 962),
    6: (1186, 1218, 1259, 1300, 1342), 7: (1141, 1203, 1267, 1331, 1394, 1454),
    8: (1604, 1668, 1737, 1809, 1878, 1945), 9: (1652, 1692, 1759, 1823, 1885, 1945),
    10: (2145, 2203, 2263, 2325, 2386, 2436)}
CELLS = {n: (n - 2) // 2 * 500 for n in range(2, 11)}  # rows of the measuring sheet
# Standing and hanging pictures: source, height in metres, kind.
PROPS = {
    2: [("ciprus", 3.8, "tall"), ("rozsaiv", 2.9, "tall"), ("szobor", 2.6, "low"), ("szokokut", 2.1, "low"),
        ("lampas", 2.6, "low"), ("gomb_bokor", 1.0, "low"), ("pad", 0.95, "low"), ("soveny", 1.0, "low"),
        ("urna", 1.25, "low"), ("fuggo_rozsa_1", 1.7, "hang"), ("fuggo_rozsa_2", 1.5, "hang")],
    3: [("fenyo_1", 4.2, "tall"), ("fenyo_2", 3.6, "tall"), ("allvany", 2.6, "low"), ("rudzaszlo", 2.9, "low"),
        ("feszek", 1.3, "low"), ("hordo", 1.1, "low"), ("lada", 1.0, "low"), ("szikla_1", 1.5, "low"),
        ("szikla_2", 1.1, "low"), ("tuztal", 1.5, "low"), ("fuggo_borostyan", 1.6, "hang")],
    4: [("fenyo_1", 4.0, "tall"), ("fenyo_2", 3.4, "tall"), ("szobor", 2.6, "low"), ("jegkristaly_1", 1.7, "low"),
        ("jegkristaly_2", 1.3, "low"), ("jegtabla", 1.5, "low"), ("hokupac", 0.8, "low"), ("hordo", 1.1, "low"),
        ("lada", 1.0, "low"), ("tuztal", 1.5, "low"), ("jegcsapok", 1.2, "hang"), ("kek_zaszlo", 1.9, "hang")],
    5: [("kohotorony", 4.2, "tall"), ("csille", 1.4, "low"), ("fogaskerek", 1.8, "low"), ("hordo", 1.1, "low"),
        ("lada", 1.0, "low"), ("rudak", 1.2, "low"), ("tuzkosar", 1.7, "low"), ("ullo", 1.0, "low"),
        ("ust", 1.6, "low"), ("lancok", 1.9, "hang"), ("rudzaszlo", 1.9, "hang")],
    6: [("almafa", 3.8, "tall"), ("lapat", 2.7, "low"), ("kut", 2.3, "low"), ("madarijeszto", 2.3, "low"),
        ("buza", 1.2, "low"), ("hordo", 1.1, "low"), ("kerites", 1.0, "low"), ("napraforgo", 1.9, "low"),
        ("szeker", 1.6, "low"), ("szenabala", 1.2, "low"), ("zsakok", 1.0, "low"), ("fuggo_szolo", 1.5, "hang")],
    7: [("boltiv", 3.6, "tall"), ("oszlop", 3.4, "tall"), ("szobor", 2.6, "low"), ("csontpolc", 1.9, "low"),
        ("gyertyak_1", 1.0, "low"), ("gyertyak_2", 1.3, "low"), ("ketrec", 2.0, "low"), ("sirko", 1.4, "low"),
        ("szarkofag", 1.3, "low"), ("urnak", 1.0, "low"), ("fuggo_pokhalo", 1.5, "hang"), ("rudzaszlo", 1.9, "hang")],
    8: [("fenyo", 4.0, "tall"), ("szaraz_fa_1", 3.8, "tall"), ("oszlop", 3.2, "tall"), ("ketrec", 2.0, "low"),
        ("lampas", 2.5, "low"), ("hordo", 1.1, "low"), ("lada", 1.0, "low"), ("szaraz_fa_2", 1.1, "low"),
        ("szikla", 1.4, "low"), ("tuztal", 1.5, "low"), ("fuggo_lancok", 1.8, "hang"), ("rongyos_zaszlo", 1.9, "hang")],
    9: [("fenyo_1", 4.2, "tall"), ("fenyo_2", 3.6, "tall"), ("orhely", 3.8, "tall"), ("romiv", 3.4, "tall"),
        ("szobor", 2.6, "low"), ("farakas", 1.2, "low"), ("pafrany", 1.0, "low"), ("paliszad", 1.9, "low"),
        ("tusko", 0.9, "low"), ("tuztal", 1.5, "low"), ("fuggo_moha", 1.5, "hang"), ("rudzaszlo", 1.9, "hang")],
    10: [("ciprus", 3.8, "tall"), ("uvegablak", 3.4, "tall"), ("kiralyszobor", 3.0, "low"), ("torott_trebuchet", 2.4, "low"),
         ("kandelaber", 2.1, "low"), ("korlat", 0.95, "low"), ("oroszlan", 2.0, "low"), ("pajzsok", 1.6, "low"),
         ("urna", 1.25, "low"), ("fuggo_viragok", 1.5, "hang"), ("zaszlo_hosszu", 2.2, "hang")]}


# Stages 11-15 came later, as clean pictures: their joints stand in pixels of
# the source (walking line, foot of the cap stones, foot of every brick row).
JOINTS = {
    11: (143, 309, 493, 679, 863),
    12: (256, 425, 589, 734, 880, 1023),
    13: (183, 359, 526, 692, 858, 1023),
    14: (148, 354, 524, 687, 860, 1023),
    15: (215, 325, 521, 695, 872),
}
PROPS.update({
    11: [("daru", 4.4, "tall"), ("vitorla", 3.8, "tall"), ("halaszhalo", 2.2, "low"), ("haltarto", 1.5, "low"), ("hordok", 1.4, "low"),
         ("horgony", 1.8, "low"), ("kikotobak", 1.1, "low"), ("ladak", 1.5, "low"), ("lampaoszlop", 2.6, "low"), ("hajoorr", 1.5, "low"),
         ("kotelhalo", 2.2, "hang")],
    12: [("palma", 4.2, "tall"), ("satorbolt", 2.6, "low"), ("kaktusz", 2.2, "low"), ("korsok", 1.2, "low"), ("kut", 2.6, "low"),
         ("lampasor", 2.6, "low"), ("oszloprom", 2.4, "low"), ("szeker", 2.2, "low"), ("szobor", 1.9, "low"), ("szonyegek", 2.0, "low")],
    13: [("kobalvany", 3.6, "tall"), ("cseppko", 2.8, "tall"), ("allvany", 2.8, "low"), ("csille", 1.7, "low"), ("csorlo", 1.9, "low"),
         ("gomba", 1.9, "low"), ("kristaly_nagy", 2.4, "low"), ("kristaly_kicsi", 1.2, "low"), ("lampas", 2.6, "low"), ("szerszam", 1.3, "low")],
    14: [("fuzfa", 4.4, "tall"), ("kunyho", 4.0, "tall"), ("totem", 2.8, "low"), ("csonak", 1.0, "low"), ("gombak", 1.9, "low"),
         ("gyokerek", 1.3, "low"), ("husevo", 2.3, "low"), ("nadas", 1.8, "low"), ("tuskos", 1.5, "low"), ("ust", 1.2, "low"),
         ("lidercfeny", 1.8, "hang")],
    15: [("ciprus", 3.6, "tall"), ("oszlop", 3.4, "tall"), ("rozsafal", 3.4, "tall"), ("fenysugar", 2.6, "low"), ("gomb", 2.2, "low"),
         ("harang", 2.4, "low"), ("lampa", 3.0, "low"), ("pad", 1.1, "low"), ("szarnyas", 2.8, "low"), ("szokokut", 2.4, "low"),
         ("vazak", 1.7, "low")],
})
LIQUIDS = ("viz", "lava", "homok", "to", "mocsar", "felhotenger")


def load(stage, name):
    folder = "kozos-csapdak" if stage == 0 else f"{stage}-palya"
    return Image.open(ART / folder / f"{name}.webp").convert("RGBA")


def cut(image):
    return image.crop(paint.solid(image))


def unspill(image, stage, purple=False):
    """Takes the left-over magenta key colour out of glows, mist and edges."""
    if stage in JOINTS:
        return image
    pixels = np.asarray(image.convert("RGBA")).astype(np.float32)
    spill = np.minimum(pixels[..., 0], pixels[..., 2]) - pixels[..., 1]
    limit = 34.0 if purple else 14.0
    share = np.where(spill > limit, 1 - np.clip(spill, 0, 250) / 255, 1.0)
    key = np.array([255.0, 0.0, 255.0])
    clean = np.clip((pixels[..., :3] - (1 - share[..., None]) * key) / share[..., None], 0, 255)
    pixels[..., :3] = np.where(share[..., None] < 1, clean, pixels[..., :3])
    inner = np.asarray(Image.fromarray((pixels[..., 3] > 200).astype(np.uint8) * 255).filter(ImageFilter.MinFilter(25))) > 0
    cover = np.where(share < .42, 0, np.where(inner, 1.0, share))
    pixels[..., 3] *= cover
    pixels[..., 3] = np.where(pixels[..., 3] < 24, 0, pixels[..., 3])
    return Image.fromarray(pixels.astype(np.uint8), "RGBA")


def ease(line):
    line = np.clip(line, 0, 1)
    return line * line * (3 - 2 * line)


def shoulders(image):
    """An island cut straight by the picture edge melts into the mist there."""
    pixels = np.asarray(image).copy()
    height, width = pixels.shape[:2]
    reach = int(width * .2)
    rows = np.arange(height)[:, None]
    for flip in (False, True):
        side = pixels[:, ::-1] if flip else pixels
        solid = side[:, :6, 3].min(1) > 128
        if solid.mean() < .12:
            continue
        top = max(0, int(np.argmax(solid)) - int(height * .3))
        d = np.arange(reach)[None] / reach
        line = top + (height - top) * (1 - d) ** 1.7
        keep = ease((rows - line) / (height * .3) + .35 + .65 * ease(d * 1.4 - .4)) * ease(d * 2.2)
        keep = 1 - (1 - keep) * (1 - ease(d * 2 - 1))  # Whole again where the slope ends.
        side[:, :reach, 3] = (side[:, :reach, 3] * keep).astype(np.uint8)
    return Image.fromarray(pixels, "RGBA")


def crown(image):
    """Towers, trees or chains cut flat by the upper edge fade out instead."""
    pixels = np.asarray(image).copy()
    height = pixels.shape[0]
    if (pixels[:6, :, 3].min(0) > 128).mean() > .02:
        fade = ease(np.arange(height) / (height * .16))[:, None]
        pixels[..., 3] = (pixels[..., 3] * fade).astype(np.uint8)
    return Image.fromarray(pixels, "RGBA")


def flat(image):
    """The same for towers cut along one straight line lower in the picture."""
    pixels = np.asarray(image).copy()
    height = pixels.shape[0]
    tops = np.argmax(pixels[..., 3] > 128, 0)
    line = int(np.bincount(tops).argmax())
    hit = Image.fromarray(((abs(tops - line) < 3) * 255).astype(np.uint8)[None].repeat(3, 0))
    hit = np.asarray(hit.filter(ImageFilter.BoxBlur(40)))[1] / 255
    fade = ease((np.arange(height)[:, None] - line) / (height * .2))
    pixels[..., 3] = (pixels[..., 3] * (1 - ease(hit * 2)[None] * (1 - fade))).astype(np.uint8)
    return Image.fromarray(pixels, "RGBA")


def mist(image, stage):
    """A skyline of cloud and smoke: soft upper rim without its dark outline."""
    pixels = np.asarray(image).astype(np.float32)
    if stage == 5:  # The key colour left the smoke pink.
        pink = np.clip((pixels[..., 2] - pixels[..., 1] * .6) / 45, 0, 1)
        pixels[..., 1] += .3 * (pixels[..., 0] - pixels[..., 1]) * pink
        pixels[..., 2] *= 1 - .4 * pink
    soft = ImageFilter.GaussianBlur(12)
    core = Image.fromarray(((pixels[..., 3] > 235) * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(31))
    solid = np.asarray(core).astype(np.float32) / 255
    share = np.asarray(core.filter(soft)).astype(np.float32) / 255
    inside = np.dstack([np.asarray(Image.fromarray((pixels[..., i] * solid).astype(np.uint8)).filter(soft)) for i in range(3)])
    fill = inside / np.maximum(share, .02)[..., None]
    pixels[..., :3] = np.where((solid > 0)[..., None], pixels[..., :3], np.clip(fill, 0, 255))
    # Fade from above only: the lower and side edges stay whole.
    rows = np.arange(pixels.shape[0])[:, None]
    lower = rows > pixels.shape[0] * .55
    pixels[..., 3] = np.where(lower, pixels[..., 3], 255 * ease(share * 1.1))
    return Image.fromarray(pixels.astype(np.uint8), "RGBA")


def luma(pixels):
    return pixels[..., :3].astype(np.float32).mean(-1)


def blur(line, size):
    pad = np.pad(line, size, mode="wrap")
    return np.convolve(pad, np.ones(size) / size, "same")[size:-size]


def bricks(row, scale, widest=2.4):
    """Whole bricks of one row, joint to joint: [left, right] in pixels."""
    height = row.shape[0]
    line = blur(np.percentile(luma(row[int(height * .2):int(height * .8)]), 60, axis=0), 3)
    dip = blur(line, int(scale * .35)) - line
    joints = []
    for x in np.argsort(-dip):
        if dip[x] < max(5.0, dip.max() * .3) or len(joints) > 12:
            break
        if all(abs(int(x) - j) > scale * .45 for j in joints):
            joints.append(int(x))
    joints.sort()
    return [(a, b) for a, b in zip(joints, joints[1:]) if scale * .55 < b - a < scale * widest]


def walkway(stage, out):
    source = np.asarray(load(stage, "jarda")).copy()
    marks = JOINTS.get(stage) or [(y * 1.0185 - CELLS[stage]) / 0.47 for y in WALKS[stage]]
    bright = luma(source).mean(1)
    joints = [round(marks[0])]
    for mark in marks[1:]:  # The darkest line close to the measured joint.
        low, high = max(0, round(mark) - 9), min(len(bright), round(mark) + 10)
        joints.append(low + int(np.argmin(bright[low:high])) if high - low > 4 else len(bright) - 1)
    scale = np.mean(np.diff(joints[1:])) / STEP
    width = round(source.shape[1] / scale * PX)
    cap = round((joints[1] - joints[0]) / scale, 3)
    rows = [source[a:b] for a, b in zip(joints[1:], joints[2:])]
    high = round(STEP * PX)

    # Cap stones with the first brick row; a faint smear above them is dropped.
    top = max(0, joints[0] - round(RISE * scale))
    strip = source[top:joints[2]].copy()
    pink = np.minimum(strip[..., 0], strip[..., 2]).astype(int) - strip[..., 1]
    limit = np.full(strip.shape[:2], 255.0)  # Left-over key colour above the rim.
    edge = joints[0] - top + round(.05 * scale)
    if stage not in JOINTS:
        limit[:edge] = np.clip(255 - (pink[:edge] - 6) * 14, 0, 255)
    if stage in (3, 6, 9):  # Green and yellow growth only: never blue enough to be smear.
        tall = edge - round(.17 * scale if stage == 9 else 0)
        part = strip[:tall].astype(int)
        limit[:tall] = np.minimum(limit[:tall], np.clip((part[..., 1] - part[..., 2] - 8) * 12, 0, 255))
        limit[:tall][part[..., 0] > part[..., 1] * (1.55 if stage == 6 else 1.12) + 10] = 0
        # A smeared column repeats one colour downwards; real leaves never do.
        same = np.abs(np.diff(strip[:edge + 6, :, :3].astype(int), axis=0)).sum(2) < 5
        flat = np.stack([same[k:k + tall] for k in range(6)]).all(0)
        limit[:edge][:flat.shape[0]][flat] = 0
    alpha = np.minimum(np.where(strip[..., 3] < 200, 0, strip[..., 3]), limit)
    strip[..., 3] = np.where(alpha < 90, 0, alpha)
    strip[joints[0] - top + round(.12 * scale):, :, 3] = 255
    cap_rows = joints[1] - top
    rise = round((joints[0] - top) / scale, 3)
    upper = paint.resize(Image.fromarray(strip[:cap_rows], "RGBA"), (width, round((rise + cap) * PX)))
    lower = paint.resize(Image.fromarray(strip[cap_rows:], "RGBA"), (width, high))
    caps = Image.new("RGBA", (width, upper.height + high))
    caps.paste(upper, (0, 0))
    caps.paste(lower, (0, upper.height))
    save(caps, out, "caps")

    # Four rows of plain wall: the painted ones, then their shifted copies.
    plain = [np.asarray(paint.resize(Image.fromarray(r, "RGBA"), (width, high)))[..., :3] for r in rows[1:4]]
    target = np.mean([p.mean() for p in plain])
    plain = [np.clip(p * (target / p.mean()), 0, 255).astype("uint8") for p in plain]
    while len(plain) < 4:
        plain.append(np.roll(plain[len(plain) - 2], width * 41 // 100, 1))
    save(Image.fromarray(np.concatenate(plain)), out, "wall")

    # Whole end stones for an open side: a cap stone over long and short bricks.
    widest = 2.8 if stage in JOINTS else 2.4
    stones = [bricks(r, scale, widest) for r in [source[joints[0]:joints[1]]] + rows]
    if not stones[0]:  # One long cornice without a joint: any piece of it will do.
        stones[0] = [(0, round(1.5 * scale))]
    span = round(2.0 * PX)
    corner = Image.new("RGBA", (span, upper.height + high * 5))
    def lay(pixels, box, wanted, y, height):
        a, b = min(box, key=lambda s: abs((s[1] - s[0]) / scale - wanted))
        size = (min(span, round((b - a) / scale * PX)), height)
        corner.paste(paint.resize(Image.fromarray(pixels[:, a:b], "RGBA"), size), (0, y))
        return round(float(b - a) / scale, 2)
    sizes = [lay(strip[:cap_rows], stones[0], 1.5, 0, upper.height)]
    for i in range(5):
        pick = [r for r in range(1, len(rows)) if stones[r + 1]]
        r = pick[i % len(pick)] if i or not stones[1] else 0
        sizes.append(lay(rows[r], stones[r + 1], 1.4 if i % 2 == 0 else .9, upper.height + high * i, high))
    save(corner, out, "corner")
    print(stage, "px/m", round(scale), "span", round(width / PX, 2), "cap", cap, "rise", rise, "corner", sizes)
    return {"span": round(width / PX, 4), "cap": round(upper.height / PX - rise, 4), "rise": rise}


def save(image, out, name, lossy=False):
    out.mkdir(parents=True, exist_ok=True)
    image.save(out / f"{name}.webp", quality=90, method=5)
    if lossy and not (out / f"{name}.webp.import").exists():
        (out / f"{name}.webp.import").write_text(LOSSY)


def picture(stage, out, source, name, height, lossy=False):
    image = load(stage, source)
    if lossy:
        image = unspill(image, stage, stage in (7, 8, 10))
    image = cut(image)
    size = (round(height * PX * image.width / image.height), round(height * PX))
    save(paint.resize(image, size), out, name, lossy)
    return round(size[0] / PX, 3)


def build(stage):
    if "--walk" in sys.argv:  # Walkway only, while tuning the joints.
        return walkway(stage, ASSETS / f"side_stage{stage:02d}")
    out = ASSETS / f"side_stage{stage:02d}"
    if "--back" in sys.argv:  # Backdrop only.
        data = {}
        layers(stage, out, data)
        return data
    data = walkway(stage, out)
    picture(stage, out, "ugrotomb", "slab", 2.06 * ratio(stage, "ugrotomb"))
    data["slab"] = round(2.06 * ratio(stage, "ugrotomb"), 3)
    data["bridge"] = round(2.5 * ratio(stage, "mozgo_hid"), 3)
    picture(stage, out, "mozgo_hid", "bridge", data["bridge"])
    picture(stage, out, "celzaszlo", "finish", 4.4, True)
    # Both states of the checkpoint share one box, so the banner never jumps.
    states = [load(stage, "ellenorzo_" + s) for s in ("ki", "be")]
    boxes = [paint.solid(s) for s in states]
    box = (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))
    for name, state in zip(("checkpoint_off", "checkpoint_on"), states):
        state = state.crop(box)
        save(paint.resize(state, (round(3 * PX * state.width / state.height), 3 * PX)), out, name)
    data["props"] = {}
    for name, height, kind in PROPS[stage]:
        data["props"][name] = [height, picture(stage, out, name, name, height, True), kind]
    for liquid in LIQUIDS:
        if (ART / f"{stage}-palya/{liquid}.webp").exists():
            image = load(stage, liquid)
            image = image.crop((0, paint.solid(image)[1], image.width, image.height))
            save(paint.resize(image, (768, round(768 * image.height / image.width))), out, "water")
            data["water"] = liquid
    layers(stage, out, data)
    return data


def ratio(stage, name):
    image = cut(load(stage, name))
    return image.height / image.width


def layers(stage, out, data):
    sky = load(stage, "01_eg").convert("RGB").resize((1536, 1024), Image.LANCZOS)
    save(sky, out, "sky", True)
    far = unspill(load(stage, "02_tavol"), stage, stage in (7, 8))
    far = crown(far.crop((0, paint.solid(far)[1], far.width, far.height)))
    if stage in (3, 5, 7, 9, 13, 14, 15):
        far = mist(far, stage)
    if stage == 10:
        far = flat(far)
    save(far, out, "far", True)
    air = np.asarray(far.convert("RGB"))[far.height // 3:far.height * 2 // 3].reshape(-1, 3).mean(0)
    data["air"] = [round(float(c) / 255, 3) for c in air]
    for layer, name in (("03_kozep", "mid"), ("04_kozel", "near")):
        for letter in "abcd":
            if (ART / f"{stage}-palya/{layer}_{letter}.webp").exists():
                piece = unspill(load(stage, f"{layer}_{letter}"), stage, stage in (7, 8))
                save(crown(shoulders(cut(piece))), out, f"{name}_{letter}", True)
                data["places"] = "abcd".index(letter) + 1


def common():
    out = ASSETS / "side_common"
    picture(0, out, "kozos_furesz", "saw", 1.5)
    picture(0, out, "kozos_furesz_sin", "rail", 4.4 * ratio(0, "kozos_furesz_sin"))
    picture(0, out, "kozos_tuzracs", "grate", 2.0 * ratio(0, "kozos_tuzracs"))
    frames = [load(0, f"kozos_tuz_{i}") for i in range(1, 5)]
    boxes = [paint.solid(f) for f in frames]
    box = (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))
    size = (round(256 * (box[2] - box[0]) / (box[3] - box[1])), 256)
    sheet = Image.new("RGBA", (size[0] * 4, 256))
    for i, frame in enumerate(frames):
        sheet.paste(paint.resize(frame.crop(box), size), (size[0] * i, 0))
    save(sheet, out, "fire")
    print("fire frame", size)


def write(known):
    lines = ",\n".join(f'"{n}": {json.dumps(known[n])}' for n in sorted(known, key=int))
    DATA.write_text("extends RefCounted\n# Generated by tools/build_side_worlds.py: measured sizes in metres.\n"
                    "# props: name -> [height, width, kind]; places: painted backdrop sites.\n"
                    "# muse: the same from tools/build_muse_props.py; border: foreground band; scene: panorama.\n"
                    "const WORLDS := {\n" + lines + "\n}\n")


def main():
    stages = [int(a) for a in sys.argv[1:] if not a.startswith("--")] or list(range(2, 11))
    known = {}
    if DATA.exists():
        known = json.loads(DATA.read_text().split("const WORLDS := ", 1)[1])
    if "--back" not in sys.argv:
        common()
    with Pool(4) as pool:
        for stage, data in zip(stages, pool.map(build, stages)):
            known.setdefault(str(stage), {}).update(data)
    write(known)


if __name__ == "__main__":
    main()
