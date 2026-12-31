#!/usr/bin/env python3
"""Packs the painted foes into one small atlas each, for scripts/painted_foe.gd.

    python3 -I tools/import_muse_foes.py <folder with the sheets> <assets/foes> <scripts/foe_art.gd>

A soldier has two sheets: the turn (front, side, back) and "_tamad" (ready, strike).
An animal has one sheet of four frames in equal columns. The shots and the bursts
are two sheets of 3 x 2 and go into one atlas. All poses of a foe keep one scale."""
import glob
import os
import sys
from PIL import Image, ImageChops, ImageFilter

STEP = 2
FLOOR = 24  # Weaker pixels are the soft rim of the sheet.
GAP = 8
SOLDIERS = {
    "halberdier": "ellenfel01_alabardos", "trapper": "ellenfel02_csapdas", "thrower": "ellenfel03_kohajito",
    "froster": "ellenfel04_jegor", "smith": "ellenfel05_kovacs", "reaper": "ellenfel06_kaszas",
    "bones": "ellenfel07_csontvaz", "shade": "ellenfel08_arnyekor", "wolfman": "ellenfel09_farkasos",
    "tower": "ellenfel10_tornyos", "raider": "ellenfel11_csaklyas", "duelist": "ellenfel12_porforgo",
    "miner": "ellenfel13_banyasz", "blowgun": "ellenfel14_mergesnyilu", "winged": "ellenfel15_szarnyas",
}
ANIMALS = {"crow": "repulo_varju", "bat": "repulo_denever", "wisp": "repulo_szikralelek", "boar": "foldi_vadkan"}
SHOTS = ("trap", "trap_open", "stone", "shard", "ember", "dagger", "dust", "ice", "smoke", "pile", "spark", "arc")


def solid_box(part):
    return part.getchannel("A").point(lambda a: 255 if a > FLOOR else 0).getbbox()


def figures(sheet, count):
    """The figures from left to right; loose sparks go to the nearest one."""
    alpha = sheet.getchannel("A")
    small = alpha.resize((alpha.width // STEP, alpha.height // STEP), Image.BOX)
    wide, high = small.size
    solid = [a > FLOOR for a in small.tobytes()]
    seen = [False] * len(solid)
    groups = []
    for first, on in enumerate(solid):
        if not on or seen[first]:
            continue
        seen[first] = True
        todo, cells = [first], []
        while todo:
            at = todo.pop()
            cells.append(at)
            x, y = at % wide, at // wide
            for near, inside in ((at - 1, x > 0), (at + 1, x < wide - 1), (at - wide, y > 0), (at + wide, y < high - 1)):
                if inside and solid[near] and not seen[near]:
                    seen[near] = True
                    todo.append(near)
        groups.append(cells)
    groups.sort(key=len, reverse=True)
    main, loose = groups[:count], groups[count:]
    if len(main) != count or len(main[-1]) * 5 < len(main[0]):
        raise SystemExit("The figures touch each other: %s" % [len(g) for g in main])
    main.sort(key=lambda g: sum(at % wide for at in g) / len(g))
    spans = [(min(at % wide for at in g), max(at % wide for at in g)) for g in main]
    for cells in loose:
        if len(cells) < 12:
            continue
        middle = sum(at % wide for at in cells) / len(cells)
        nearest = min(range(count), key=lambda i: max(spans[i][0] - middle, middle - spans[i][1], 0))
        main[nearest] = main[nearest] + cells
    parts = []
    for cells in main:
        mask = bytearray(len(solid))
        for at in cells:
            mask[at] = 255
        mask = Image.frombytes("L", small.size, bytes(mask)).filter(ImageFilter.MaxFilter(3))
        part = sheet.copy()
        part.putalpha(ImageChops.multiply(alpha, mask.resize(alpha.size, Image.NEAREST)))
        parts.append(part.crop(solid_box(part)))
    return parts


def cells(sheet, columns, rows):
    parts = []
    for row in range(rows):
        for column in range(columns):
            part = sheet.crop((sheet.width * column // columns, sheet.height * row // rows,
                               sheet.width * (column + 1) // columns, sheet.height * (row + 1) // rows))
            parts.append(part.crop(solid_box(part)))
    return parts


def middle(part):
    """Where the weight of the picture stands, from the left and from the top (0..1)."""
    alpha = part.getchannel("A")
    across = list(alpha.resize((64, 1), Image.BOX).tobytes())
    down = list(alpha.resize((1, 64), Image.BOX).tobytes())
    return [sum((i + 0.5) * v for i, v in enumerate(line)) / 64 / max(1, sum(line)) for line in (across, down)]


def pack(parts, tall, limit, path):
    """One scale for all; rows no wider than the limit."""
    scale = tall / max(p.height for p in parts)
    x = y = row = 0
    placed, table = [], []
    for part in parts:
        spot = middle(part)
        part = part.convert("RGBa").resize((max(4, round(part.width * scale)), max(4, round(part.height * scale))), Image.LANCZOS).convert("RGBA")
        if x and x + part.width > limit:
            x, y, row = 0, y + row + GAP, 0
        placed.append((part, x, y))
        table.append([x, y, part.width, part.height, round(spot[0], 3), round(spot[1], 3)])
        x += part.width + GAP
        row = max(row, part.height)
    wide = max(px + p.width for p, px, _ in placed)
    size = ((wide + 3) // 4 * 4, (y + row + 3) // 4 * 4)
    atlas = Image.new("RGBA", size)
    for part, px, py in placed:
        atlas.paste(part, (px, py))
    atlas.save(path, quality=90, method=6)
    return size, table


def main():
    source, folder, script = sys.argv[1:4]
    found = {os.path.basename(p)[:-4]: p for p in glob.glob(source + "/**/*.png", recursive=True)}
    sheet = lambda name: Image.open(found[name]).convert("RGBA")
    lines = []
    for kind, name in SOLDIERS.items():
        parts = figures(sheet(name), 3) + figures(sheet(name + "_tamad"), 2)
        lines.append((kind, pack(parts, 400, 1500, "%s/%s.webp" % (folder, kind))))
    for kind, name in ANIMALS.items():
        lines.append((kind, pack(cells(sheet(name), 4, 1), 256, 1500, "%s/%s.webp" % (folder, kind))))
    parts = cells(sheet("lovedekek"), 3, 2) + cells(sheet("utes_hatasok"), 3, 2)
    lines.append(("shots", pack([p if p.height <= 330 else p.resize((max(1, p.width * 330 // p.height), 330), Image.LANCZOS) for p in parts], 220, 1200, "%s/shots.webp" % folder)))
    with open(script, "w") as out:
        out.write('## Written by tools/import_muse_foes.py: where each pose stands in its atlas.\n'
                  '## Every pose: x, y, width, height in pixels, then the middle of its weight (0..1).\nextends RefCounted\n\n\n')
        out.write("const SHOTS := [%s]\n" % ", ".join('"%s"' % s for s in SHOTS))
        out.write("const ART := {\n")
        for kind, (size, table) in lines:
            out.write('    "%s": {"size": Vector2(%d, %d), "poses": %s},\n' % (kind, size[0], size[1], table))
        out.write("}\n")


main()
