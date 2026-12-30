#!/usr/bin/env python3
"""Sets the painted props of the side view flat on the ground.

Many props were painted a little from above and from the corner, so their
foot is a V or a bow: only its lowest point touches the walkway and the rest
hangs in the air. Each column of the picture is slid down until the foot is
one level line; the slide fades out upwards, so the top keeps its place.
Run it once after build_side_worlds.py; a level foot is left alone.

  python3 tools/ground_side_props.py [--try folder] [stage ...]
"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets/backgrounds"
DATA = (ROOT / "scripts/side_world_data.gd").read_text()
# How far up (share of the height) the foot may bow; the rest is no foot.
REACH = .1
DEEP = {"kohotorony": .16, "rudak": .3, "ullo": .16, "csille": .2, "allvany": .12, "szeker": .2, "farakas": .25,
        "lada": .16, "oszlop": .16, "kut": .16, "ust": .12, "orhely": .12, "szarkofag": .25, "gyertyak_1": .2,
        "urnak": .16, "jegtabla": 0, "torott_trebuchet": .16, "csontpolc": .12, "tusko": .25, "szikla": .25,
        "szikla_1": .2, "jegkristaly_1": .2, "jegkristaly_2": .25, "hokupac": .25, "feszek": .45, "zsakok": .2,
        "szenabala": .12, "szaraz_fa_2": .4, "tuztal": .16, "pad": .2, "urna": .06, "hordo": .12, "crate": .16, "barrel": .12, "signpost": .2, "planter": .12,
        "checkpoint_off": .16, "checkpoint_on": .16, "finish": .1}
LEFT = {"lapat", "rudzaszlo", "madarijeszto", "buza", "pafrany", "napraforgo", "ciprus"}  # Plants and stakes.


def foot(solid, reach):
    """Lower hull of the silhouette: [column, lift above the lowest pixel]."""
    height, width = solid.shape
    lift = np.where(solid.any(0), np.argmax(solid[::-1], 0), 10 ** 6)
    points = [(x, int(lift[x])) for x in range(width) if lift[x] <= height * reach]
    hull = []
    for p in points:
        while len(hull) > 1 and (hull[-1][0] - hull[-2][0]) * (p[1] - hull[-2][1]) <= (hull[-1][1] - hull[-2][1]) * (p[0] - hull[-2][0]):
            hull.pop()
        hull.append(p)
    return hull


def grounded(image, reach):
    pixels = np.asarray(image).astype(np.float32)
    height, width = pixels.shape[:2]
    hull = foot(pixels[..., 3] > 128, reach)
    if len(hull) < 2 or max(p[1] for p in hull) < max(4, height * .03):
        return None
    lift = np.interp(np.arange(width), *zip(*hull))
    low = pixels.shape[0] - 1.0
    pixels[..., :3] *= pixels[..., 3:] / 255
    out = np.zeros_like(pixels)
    rows = np.arange(height, dtype=np.float32)
    # Below `fade` columns slide whole, above they stretch up to the top.
    for x in range(width):
        source = rows - lift[x] * np.clip(rows / (low * .75), 0, 1)
        up = np.floor(source).astype(int).clip(0, height - 1)
        down = (up + 1).clip(0, height - 1)
        part = (source - up)[:, None]
        out[:, x] = pixels[up, x] * (1 - part) + pixels[down, x] * part
    out[..., :3] = np.where(out[..., 3:] > 0, out[..., :3] * 255 / np.maximum(out[..., 3:], 1e-3), 0)
    return Image.fromarray(out.clip(0, 255).astype(np.uint8), "RGBA")


def main():
    args = sys.argv[1:]
    out = Path(args[args.index("--try") + 1]) if "--try" in args else None
    stages = [int(a) for a in args if a.isdigit()] or range(1, 11)
    for stage in stages:
        if stage == 1:
            props = '"planter": ["low"], "urn": ["low"], "statue": ["low"], "lamp": ["low"], "brazier": ["low"], ' \
                '"barrel": ["low"], "crate": ["low"], "balustrade": ["low"], "signpost": ["low"]'
        else:
            props = re.search(r'"%d": \{.*?"props": \{(.*?)\}' % stage, DATA, re.S).group(1)
        names = [name for name, kind in re.findall(r'"(\w+)": \[[^\]]*"(\w+)"\]', props) if kind != "hang"]
        done = []
        for name in names + ["checkpoint_off", "checkpoint_on", "finish"]:
            path = ART / f"side_stage{stage:02d}/{name}.webp"
            image = Image.open(path).convert("RGBA")
            flat = None if name in LEFT or name.startswith("fenyo") else grounded(image, DEEP.get(name, REACH))
            if flat is None:
                continue
            done.append(name)
            to = out / f"{stage:02d}_{name}.webp" if out else path
            to.parent.mkdir(parents=True, exist_ok=True)
            flat.save(to, quality=92, method=5)
        print(stage, *done)


if __name__ == "__main__":
    main()
