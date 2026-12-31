#!/usr/bin/env python3
"""Cuts the turn sheets of the captains (front, side, back on one transparent
sheet) into the three pictures scripts/captain.gd shows.

    python3 -I tools/import_muse_captains.py <number> <sheet.png> <folder>

Prints the widths for the WIDTHS table in scripts/captain.gd."""
import sys
from PIL import Image, ImageChops, ImageFilter

HIGH = 512
STEP = 2
FLOOR = 24  # Weaker pixels are the soft rim of the sheet.
VIEWS = ("front", "side", "back")


def figures(alpha):
    """Masks of the three largest connected figures, from left to right."""
    small = alpha.resize((alpha.width // STEP, alpha.height // STEP), Image.BOX)
    wide, high = small.size
    solid = [a > FLOOR for a in small.tobytes()]
    label = [0] * len(solid)
    groups = []
    for first, on in enumerate(solid):
        if not on or label[first]:
            continue
        number = len(groups) + 1
        label[first] = number
        todo, cells = [first], []
        while todo:
            at = todo.pop()
            cells.append(at)
            x, y = at % wide, at // wide
            for near, inside in ((at - 1, x > 0), (at + 1, x < wide - 1), (at - wide, y > 0), (at + wide, y < high - 1)):
                if inside and solid[near] and not label[near]:
                    label[near] = number
                    todo.append(near)
        groups.append(cells)
    groups = sorted(groups, key=len)[-3:]
    if len(groups) != 3 or len(groups[0]) * 4 < len(groups[2]):
        raise SystemExit("The three figures touch each other: %s" % [len(g) for g in groups])
    masks = []
    for cells in sorted(groups, key=lambda g: sum(at % wide for at in g) / len(g)):
        mask = bytearray(len(solid))
        for at in cells:
            mask[at] = 255
        mask = Image.frombytes("L", small.size, bytes(mask)).filter(ImageFilter.MaxFilter(3))
        masks.append(mask.resize(alpha.size, Image.NEAREST))
    return masks


def main():
    number, sheet, folder = int(sys.argv[1]), Image.open(sys.argv[2]).convert("RGBA"), sys.argv[3]
    alpha = sheet.getchannel("A")
    widths = []
    for view, mask in zip(VIEWS, figures(alpha)):
        part = sheet.copy()
        part.putalpha(ImageChops.multiply(alpha, mask))
        box = part.getchannel("A").point(lambda a: 255 if a > FLOOR else 0).getbbox()
        part = part.crop(box)
        wide = max(4, round(part.width * HIGH / part.height / 4) * 4)
        part = part.convert("RGBa").resize((wide, HIGH), Image.LANCZOS).convert("RGBA")
        part.save("%s/%02d_%s.webp" % (folder, number, view), quality=90, method=6)
        widths.append(wide)
    print("%d:%s" % (number, widths))


main()
