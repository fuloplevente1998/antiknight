#!/usr/bin/env python3
"""Cuts the scenery beside the 3D route of stage 1 out of its own 2D pictures.

  python3 tools/cut_stage1_scene.py
    ->  side_stage01/{near_a,near_b,near_c,mid_a,mid_b,kerb}.webp
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ART = Path(__file__).resolve().parents[1] / "assets/backgrounds"
OUT = ART / "side_stage01"
MIDDLE = "03_middle"
# layer, outline in its pixels (None: the layer's own outline), box, scale
PIECES = {
    # The ivy wall with its banners and four cypresses.
    "near_a": (MIDDLE, [(236, 716), (240, 610), (256, 560), (270, 480), (284, 458), (294, 498), (380, 498), (388, 474), (440, 472), (446, 430), (458, 360), (472, 324),
                        (486, 356), (498, 420), (514, 480), (520, 506), (596, 506), (606, 484), (628, 458), (634, 380), (640, 270), (650, 240), (664, 262), (682, 330), (692, 430), (704, 462), (714, 400),
                        (728, 330), (752, 296), (780, 330), (804, 380), (812, 420), (818, 340), (842, 264), (862, 320), (880, 410), (886, 476), (924, 476), (930, 520), (978, 548), (982, 640), (984, 716)], (232, 236, 988, 716), 1.5),
    # Terraces with a rose arbour, cypresses and urns.
    "near_b": (MIDDLE, [(890, 716), (890, 500), (908, 470), (920, 380), (946, 300), (964, 370), (970, 466), (1000, 458), (1036, 452), (1096, 456), (1104, 420), (1118, 384), (1136, 430), (1150, 500),
                        (1160, 472), (1194, 472), (1196, 530), (1222, 552), (1226, 600), (1262, 604), (1276, 640), (1278, 716)], (886, 296, 1280, 716), 1.8),
    # The low garden wall with its planters.
    "near_c": ("04_near", None, (0, 396, 1280, 716), 1.0),
    "mid_a": (MIDDLE, None, (0, 144, 800, 690), 1.25),
    "mid_b": (MIDDLE, None, (470, 144, 1280, 690), 1.25),
}


def cut(name, outline, box, scale):
    art = Image.open(ART / f"parallax/stage01/{name}.webp").convert("RGBA")
    if outline:
        mask = Image.new("L", (art.width * 2, art.height * 2))
        ImageDraw.Draw(mask).polygon([(x * 2, y * 2) for x, y in outline], fill=255)
        mask = mask.filter(ImageFilter.GaussianBlur(3)).resize(art.size, Image.LANCZOS)
        alpha = Image.composite(art.getchannel("A"), Image.new("L", art.size), mask)
        art.putalpha(alpha)
    art = art.crop(box)
    if scale != 1.0:
        art = art.resize((round(art.width * scale), round(art.height * scale)), Image.LANCZOS)
        art = art.filter(ImageFilter.UnsharpMask(1.6, 70, 2))
    return art


def kerb():
    """Cap stones over the wall below them, as one repeating picture (16 m)."""
    caps = Image.open(OUT / "caps.webp").convert("RGBA")
    wall = Image.open(OUT / "wall.webp").convert("RGB")
    wall = wall.resize((caps.width // 2, round(wall.height * caps.width / 2 / wall.width)), Image.LANCZOS)
    out = Image.new("RGBA", (caps.width, caps.height + 128))
    for x in (0, wall.width):
        out.paste(wall.crop((0, 0, wall.width, out.height - 40)), (x, 40))
    out.alpha_composite(caps)
    # Nothing of the wall may show above or between the stones' upper edges.
    top = caps.getchannel("A").crop((0, 0, caps.width, 70))
    alpha = out.getchannel("A")
    alpha.paste(top, (0, 0))
    out.putalpha(alpha)
    return out


def main():
    for name, piece in PIECES.items():
        cut(*piece).save(OUT / f"{name}.webp", quality=90, method=6)
    kerb().save(OUT / "kerb.webp", quality=90, method=6)


if __name__ == "__main__":
    main()
