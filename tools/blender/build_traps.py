"""Trap parts of the 3D view: one saw blade and one square metre of spikes.

python build_traps.py <output folder> [<folder for pictures>]
Blender +Z is up in the game; the blade turns around Blender Y (glTF Z).
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import knight_kit as kit
from mathutils import Matrix, Vector as V

PAINTS = {
    "steel": (kit.srgb("#a4adb5"), .45, .45),
    "edge": (kit.srgb("#c3cad0"), .55, .34),
    "iron": (kit.srgb("#4a4e55"), .50, .55),
    "brass": (kit.srgb("#c08a35"), .60, .40),
    "rust": (kit.srgb("#5b4437"), .20, .80),
}
TEETH = 22


def saw():
    b = kit.Parts(PAINTS)
    step = math.tau / TEETH
    # Hooked teeth: a long back up to the point, then a short undercut face.
    outline = [(0, .600), (.34, .640), (.66, .700), (.94, .750), (1.02, .690), (1.00, .620)]

    def ring(radius, depth):
        points = []
        for k in range(TEETH):
            for share, reach in outline:
                # Only the rim hooks; the rings of the plate stay even.
                a = (k + (outline.index((share, reach)) / len(outline) if radius else share)) * step
                r = radius if radius else reach
                points.append((math.cos(a) * r, depth, -math.sin(a) * r))
        return points

    b.loft([ring(.10, -.030), ring(.40, -.030), ring(.575, -.024)], "steel", {})
    b.loft([ring(.575, -.024), ring(0, -.006), ring(0, .006), ring(.575, .024)], "edge", {})
    b.loft([ring(.575, .024), ring(.40, .030), ring(.10, .030)], "steel", {})
    for s in (1, -1):
        turn = kit.frame((0, s, 0), (1, 0, 0))
        b.hoop((0, s * .030, 0), turn, .430, .430, .012, .010, "iron", {}, 24, 2.0)
        b.hull([(.020, .215, .215), (.048, .205, .205), (.058, .180, .180)], "iron", {}, 16, turn=turn)
        b.hull([(.050, .125, .125), (.085, .115, .115), (.105, .080, .080), (.112, .030, .030)], "brass", {}, 12, turn=turn)
        for k in range(6):
            a = k * math.tau / 6
            b.hull([(.052, .020, .020), (.070, .016, .016)], "brass", {}, 6, (math.cos(a) * .162, 0, math.sin(a) * .162), turn)
    return b.build("SawBlade")


def spikes():
    b = kit.Parts(PAINTS)
    # Uneven like in an old pit: place, height, foot, lean.
    for x, y, tall, foot, lean in ((-.32, -.27, .66, .105, (.05, -.03)), (.07, -.33, .52, .090, (-.04, .02)), (.36, -.13, .70, .110, (.02, .05)),
                                   (-.12, .06, .70, .115, (-.03, .02)), (.22, .31, .58, .095, (.05, -.02)), (-.36, .34, .60, .100, (-.02, -.05))):
        turn = kit.frame((lean[0], lean[1], 1), (1, 0, 0))
        at = V((x, y, 0))
        b.hull([(-.06, foot * 1.16, foot * 1.16), (.020, foot * 1.13, foot * 1.13), (.035, foot * .98, foot * .98)], "rust", {}, 8, at, turn)
        b.hull([(.02, foot * .92, foot * .92), (tall * .30, foot * .74, foot * .74), (tall * .65, foot * .40, foot * .40), (tall * .92, foot * .11, foot * .11), (tall, .004, .004)], "steel", {}, 8, at, turn)
    return b.build("Spikes")


if __name__ == "__main__":
    out = Path(sys.argv[1])
    look = Path(sys.argv[2]) if len(sys.argv) > 2 else None
    for name, make, low, high, eye, spot in (("saw", saw, -.75, .75, (1.0, -2.4, .7), (0, 0, 0)), ("spikes", spikes, 0, .7, (1.0, -2.0, 1.3), (0, 0, .3))):
        kit.wipe()
        thing = make()
        print("TRIANGLES", name, sum(len(p.vertices) - 2 for p in thing.data.polygons))
        kit.bake([thing], 512, "snare_" + name, low, high, samples=16, surf_size=256, grime=.35)
        kit.export(str(out / f"snare_{name}.glb"), [thing], False)
        if look:
            kit.picture(str(look / f"snare_{name}.jpg"), eye, spot, 50, (560, 480), 12)
