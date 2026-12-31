"""Brings Muse's pictures of stages 11-15 into the reference folder.

Reads the full-size PNG files (<folder>/<n>/p<n>_<name>.png) and writes them as
WebP to art/references/chucky-2d/<n>-palya/, where build_side_worlds.py looks.
The two violet crystals of stage 13 came with holes where their colour was
keyed out, so they are put together again from the whole blue one.
Usage: python tools/import_muse_worlds.py <folder> [stage ...]
"""
from multiprocessing import Pool
from pathlib import Path
import sys

import numpy as np
from PIL import Image

ART = Path(__file__).resolve().parent.parent / "art/references/chucky-2d"
SKIP = ("mockup",)


def violet(image):
    """The blue crystal in the magenta of its broken neighbours."""
    alpha = image.getchannel("A")
    hue, power, light = image.convert("RGB").convert("HSV").split()
    turned = (np.asarray(hue).astype(int) + 72) % 256
    whole = Image.merge("HSV", (Image.fromarray(turned.astype(np.uint8)), power, light)).convert("RGB")
    whole.putalpha(alpha)
    return whole


def crystals(folder, broken, tufts):
    """Keeps the painted rock and sets whole crystals behind it."""
    rock = Image.open(folder / f"p13_{broken}.png").convert("RGBA")
    gem = Image.open(folder / "p13_kristaly_nagy.png").convert("RGBA")
    gem = violet(gem.crop(gem.getchannel("A").getbbox()))
    left, top, right, bottom = rock.getchannel("A").getbbox()
    done = Image.new("RGBA", rock.size)
    for across, tall, lean in tufts:
        high = round((bottom - top) * tall)
        one = gem.resize((round(gem.width * high / gem.height), high), Image.LANCZOS).rotate(lean, Image.BICUBIC, True)
        spot = (round(left + (right - left) * across - one.width / 2), bottom - round((bottom - top) * .06) - one.height)
        done.alpha_composite(one, (max(0, spot[0]), max(0, spot[1])))
    pixels = np.asarray(rock).copy()
    line = top + (bottom - top) * .74  # Only stone lies below it.
    rows = np.arange(rock.height)[:, None]
    pixels[..., 3] = (pixels[..., 3] * np.clip((rows - line) / 26, 0, 1)).astype(np.uint8)
    done.alpha_composite(Image.fromarray(pixels, "RGBA"))
    return done


def bring(job):
    folder, path = job
    stage, name = folder.name, path.stem.split("_", 1)[1]
    if name == "kristaly_kicsi":
        image = crystals(folder, name, [(.3, .8, 14), (.72, .72, -14), (.5, 1.0, 0)])
    elif name == "kristalytuske":
        image = crystals(folder, name, [(.2, .62, 24), (.82, .6, -24), (.36, .85, 10), (.66, .82, -9), (.51, 1.0, 0)])
    else:
        image = Image.open(path)
    out = ART / f"{stage}-palya"
    out.mkdir(parents=True, exist_ok=True)
    image.convert("RGBA" if "A" in image.getbands() else "RGB").save(out / f"{name}.webp", quality=88, method=5)


def main():
    root = Path(sys.argv[1])
    jobs = [(root / n, path) for n in sys.argv[2:] or ["11", "12", "13", "14", "15"]
            for path in sorted((root / n).glob(f"p{n}_*.png")) if path.stem.split("_", 1)[1] not in SKIP]
    with Pool(3) as pool:
        pool.map(bring, jobs)
    print(len(jobs), "pictures")


if __name__ == "__main__":
    main()
