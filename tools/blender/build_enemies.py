"""The five castle defenders, forged from the hero's own armour kit.

Run: python build_enemies.py <guard|scout|brute|archer|captain> <out dir> [preview dir] [quick]
Each GLB holds the skinned meshes Chest, WeaponPivot, LegLeft and LegRight on
the hero's skeleton; the origin is between the feet, the front looks to -Z.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import knight_kit as kit
import build_hero as hero
from mathutils import Matrix, Vector as V

GRIP = Matrix.Rotation(-math.pi / 2, 3, "X")  # The weapon points ahead in the rest pose.


def paints(**changes):
    out = dict(hero.PAINTS)
    for name, (colour, metal, rough) in changes.items():
        out[name] = (kit.srgb(colour), metal, rough)
    return out


LOOKS = {
    "guard": paints(steel=("#8b9bb4", .55, .36), iron=("#46546f", .45, .45), red=("#2a5fc0", 0, .85), wine=("#1d4693", 0, .85),
                    glove=("#5b4334", 0, .75), eye=("#cfe8ff", 0, .4), blue=("#2458b4", .05, .5), cloth=("#2a5fc0", 0, .85)),
    "scout": paints(steel=("#3d8757", 0, .85), iron=("#5a4431", 0, .75), gold=("#c4904a", .35, .45), red=("#63b06c", 0, .85),
                    wine=("#2f6b45", 0, .85), glove=("#4b3626", 0, .75), skin=("#e2aa82", 0, .6), eye=("#1b1410", 0, .4), cloth=("#2f7a4c", 0, .88)),
    "brute": paints(steel=("#9a7046", .45, .42), iron=("#4a3b32", .35, .52), gold=("#e0a63c", .55, .34), red=("#7a4a2c", 0, .95),
                    wine=("#5e3722", 0, .95), glove=("#3a2a20", 0, .75), eye=("#ff8a2c", 0, .4), cloth=("#8f3a22", 0, .88), bone=("#e8dcc0", 0, .6)),
    "archer": paints(steel=("#5a4fa8", 0, .85), iron=("#4a3527", 0, .75), gold=("#cfa14a", .45, .4), red=("#8b7bdc", 0, .85),
                     wine=("#41387f", 0, .85), glove=("#4b3626", 0, .75), skin=("#d99f78", 0, .6), eye=("#1b1410", 0, .4),
                     cloth=("#4c4196", 0, .88), wood=("#8a5a30", 0, .6), feather=("#f2efe4", 0, .8)),
    "captain": paints(steel=("#d8dbe0", .55, .28), iron=("#7d8494", .5, .38), gold=("#f0b63a", .6, .30), red=("#2352b0", 0, .85),
                      wine=("#17397f", 0, .85), glove=("#6a4a34", 0, .7), eye=("#fff0b0", 0, .4), blue=("#b3202c", .05, .5),
                      cloth=("#b3202c", 0, .85), plume=("#d42a34", 0, .9)),
}
# Body shape: (height, width, depth, height of that level) at levels of the hero.
SHAPES = {
    "guard": ((0, 1.0, 1.0, 0), (.8, 1.0, 1.0, .77), (1.43, .98, 1.0, 1.38), (1.54, 1.04, 1.04, 1.49), (2.1, 1.04, 1.04, 2.07)),
    "scout": ((0, .84, .90, 0), (.8, .82, .84, .80), (1.43, .76, .82, 1.40), (1.54, 1.12, 1.12, 1.50), (2.1, 1.12, 1.12, 2.12)),
    "brute": ((0, 1.24, 1.20, 0), (.8, 1.24, 1.30, .66), (1.10, 1.30, 1.40, 1.00), (1.43, 1.24, 1.26, 1.40), (1.54, .92, .94, 1.46), (2.1, .92, .94, 1.98)),
    "archer": ((0, .86, .92, 0), (.8, .84, .86, .84), (1.43, .80, .84, 1.46), (1.54, 1.04, 1.04, 1.55), (2.1, 1.04, 1.04, 2.12)),
    "captain": ((0, 1.02, 1.02, 0), (.8, 1.02, 1.04, .82), (1.43, 1.06, 1.06, 1.47), (1.54, .94, .94, 1.57), (2.1, .94, .94, 2.10)),
}


def shape(kind):
    levels = SHAPES[kind]

    def place(p):
        z = p[2]
        for low, high in zip(levels, levels[1:]):
            if z <= high[0] or high is levels[-1]:
                t = (z - low[0]) / (high[0] - low[0])
                w, d, h = (low[i] + (high[i] - low[i]) * t for i in (1, 2, 3))
                return V((p[0] * w, p[1] * d, h))
    return place


# --- Heads ------------------------------------------------------------------

def eyes(b, y, z, wide=.075, size=(.062, .024, .022)):
    for s in (1, -1):
        b.block((s * wide, y, z), size, "eye", "head", Matrix.Rotation(-s * .2, 3, "Z"))


def plume(b, paint, tall=.17, front=.25, back=-.36, width=.040):
    """A horsehair crest that runs over the crown and spills down the nape."""
    path, sizes = [], []
    for k in range(9):
        a = -.15 + k / 8 * (math.pi + .45)
        r = .270 + tall * .5 * (.55 + .45 * math.sin(min(math.pi, a + .4)))
        path.append((0, math.cos(a) * r * (1 if math.cos(a) > 0 else 1.10), 1.775 + math.sin(a) * r * .95))
        sizes.append((width * (1.15 if k % 2 else .85), tall * (.5 if k in (0, 8) else 1) * (.55 if k % 2 else .48)))
    b.sweep(path, sizes, paint, "head", 6, (1, 0, 0))


def barbute(b, slit=True):
    at = "head"
    b.hull([(1.535, .160, .175), (1.60, .212, .230), (1.70, .238, .260), (1.80, .238, .262), (1.90, .200, .222), (1.97, .125, .140), (1.995, .040, .046)], "steel", at, 14, power=2.15)
    b.hoop((0, 0, 1.812), Matrix.Identity(3), .236, .260, .046, .016, "gold", at, 14, 2.15)
    b.hoop((0, 0, 1.553), Matrix.Identity(3), .188, .204, .036, .016, "gold", at, 14, 2.15)
    b.block((0, .238, 1.722), (.330, .076, .060), "dark", at)
    b.block((0, .246, 1.640), (.066, .072, .160), "dark", at)
    eyes(b, .278, 1.722)
    b.block((0, .285, 1.745), (.036, .030, .125), "gold", at, taper=1.2)


def bucket(b):
    at = "head"
    b.hull([(1.535, .190, .200), (1.56, .232, .246), (1.76, .250, .266), (1.95, .222, .236), (1.985, .180, .190)], "steel", at, 10, power=2.8)
    for z, rx in ((1.575, .234), (1.955, .220)):
        b.hoop((0, 0, z), Matrix.Identity(3), rx, rx * 1.06, .044, .018, "gold", at, 10, 2.8)
    b.block((0, .262, 1.752), (.330, .050, .050), "dark", at)
    eyes(b, .280, 1.752, .085)
    b.block((0, .270, 1.765), (.050, .040, .350), "gold", at)
    for s in (1, -1):
        for k in range(3):
            b.block((s * (.070 + k * .050), .268 - k * .010, 1.645), (.020, .036, .070), "dark", at)
        # Short bull horns bent forward.
        b.sweep([(s * .215, 0, 1.855), (s * .330, .010, 1.870), (s * .405, .060, 1.930), (s * .400, .125, 2.005)], [.062, .056, .036, .004], "bone", at, 6, (0, 1, 0))
        b.hoop((s * .262, .002, 1.862), kit.frame((s, 0, .1), (0, 1, 0)), .060, .060, .030, .012, "gold", at, 6, 2.0)


def hood(b, peak):
    """An open hood over a bare face; the lower face hides behind a neckerchief."""
    at = "head"
    b.hull([(1.56, .120, .130), (1.66, .160, .180, 0, .020), (1.78, .172, .190, 0, .020), (1.88, .140, .160, 0, .010)], "skin", at, 10)
    eyes(b, .212, 1.752, .066, (.036, .020, .040))
    for s in (1, -1):
        b.block((s * .066, .212, 1.795), (.074, .022, .018), "iron", at, Matrix.Rotation(-s * .15, 3, "Y"))
    b.block((0, .222, 1.712), (.040, .050, .060), "skin", at, taper=.6)
    b.hull([(1.560, .150, .165), (1.62, .172, .206, 0, .014), (1.682, .168, .206, 0, .016)], "red", at, 10)

    def cowl(u, v):
        a = u * (2.45 - .15 * v)
        r = (.200, .250, .255, .215, .110, .010)[round(v * 5)]
        z = (1.535, 1.63, 1.77, 1.90, 1.99, 2.015)[round(v * 5)]
        behind = max(0, math.cos(a))
        return (-math.sin(a) * r, -math.cos(a) * r * 1.10 - peak * behind * v * v + .012, z + peak * .25 * v * v * v)
    us = [-1 + i / 6 for i in range(13)]
    b.shell(cowl, us, [i / 5 for i in range(6)], .022, "cloth", at, edge="gold")


# How far the cloth hangs off the plate at each height, front and back.
DRAPE = {1: ((.56, .365), (.68, .345), (.84, .300), (.95, .305), (1.05, .338), (1.20, .362), (1.30, .376), (1.42, .372)),
         -1: ((.56, .365), (.68, .345), (.84, .285), (1.00, .268), (1.26, .272), (1.42, .262))}


def tabard(b, low, badge_at=1.27, width=.20):
    """Cloth over the plate, front and back, with a gold hem and the lily."""
    def off(s, x, z):
        return kit.keyed(z, DRAPE[s]) - .05 * (x / width) ** 2
    for s in (1, -1):
        def panel(u, v, s=s):
            z = low + (1.42 - low) * v
            return (u * width * s * (1.15 - .15 * v), s * off(s, u * width, z), z)
        bind = lambda p: ({"chest": 1.0} if p.z > 1.0 else {"pelvis": .7, "thigh.R": .15, "thigh.L": .15})
        b.trimmed(panel, [-1, -.5, 0, .5, 1], [0, .16, .32, .46, .58, .74, .88, 1], .012, "cloth", "gold", bind, .024, "sew", .006)

    def face(x, z):
        return -(off(1, x, z + badge_at) + .012)
    keep = b.place
    b.place = lambda p: keep(V((-p.x, -p.y, p.z + badge_at)))
    for s in (1, -1):
        lily(b, face, s, .52, "chest")
    b.place = keep


def lily(b, depth, s, size=1.0, bone=None):
    """One half of a heraldic flower: a tall middle leaf, a curled one, a band."""
    def cut(points):
        hero.flat(b, [(x * size * s, z * size) for x, z in points], depth, "gold", bone)
    cut([(0, .250), (.050, .130), (.034, .010), (0, .010)])
    cut([(.040, .015), (.070, .100), (.140, .150), (.120, .040), (.085, .000)])
    cut([(.140, .150), (.185, .100), (.175, .040), (.120, .040)])
    cut([(0, .000), (.085, .000), (.085, -.038), (0, -.038)])
    cut([(0, -.048), (.040, -.048), (.075, -.150), (0, -.240)])


# --- Weapons: along +Z with the grip centre at .15, like the hero's sword ----

def hammer(b):
    b.sweep([(0, 0, -.22), (0, 0, .15), (0, 0, .98)], [.030, .034, .032], "leather", {}, 8)
    for z in (-.20, .02, .30, .72):
        b.hoop((0, 0, z), Matrix.Identity(3), .030, .030, .034, .012, "gold", {}, 8, 2.0)
    side = kit.frame((1, 0, 0), (0, 1, 0))
    b.hull([(-.25, .115, .115), (-.215, .140, .140), (-.13, .140, .140), (-.09, .105, .105), (.09, .105, .105), (.13, .140, .140), (.215, .140, .140), (.25, .115, .115)],
           "iron", {}, 8, (0, 0, .90), side)
    for x in (-.172, .172):
        b.hoop((x, 0, .90), side, .136, .136, .040, .016, "gold", {}, 8, 2.0)
    b.hull([(0, .060, .060), (.13, .006, .006)], "gold", {}, 6, (0, 0, 1.00))


def dagger(b):
    b.sweep([(0, 0, .07), (0, 0, .23)], [.024, .026], "leather", {}, 6)
    b.hull([(.045, .020, .020), (.070, .034, .034), (.085, .020, .020)], "gold", {}, 6)
    b.block((0, 0, .245), (.150, .050, .034), "gold", {})
    curve = [(0, .26, .040), (.010, .42, .050), (.034, .58, .046), (.075, .72, .028), (.120, .82, .003)]
    rings = [[V((x + w, 0, z)), V((x - w * .3, .012 * w / .05, z)), V((x - w, 0, z)), V((x - w * .3, -.012 * w / .05, z))] for x, z, w in curve]
    b.loft(rings, "blade", {})


def crossbow(b):
    # The stock runs ahead, the bow lies across it.
    b.sweep([(0, 0, -.20), (0, .010, .02), (0, .055, .16), (0, .055, .62)], [(.030, .060), (.026, .040), (.030, .034), (.034, .036)], "wood", {}, 6, (1, 0, 0))
    b.block((0, .010, .05), (.036, .060, .10), "leather", {})
    b.block((0, .060, .585), (.092, .100, .070), "gold", {})
    for s in (1, -1):
        b.sweep([(s * .03, .075, .60), (s * .19, .075, .60), (s * .33, .075, .52), (s * .405, .075, .405)], [(.022, .034), (.020, .030), (.016, .024), (.010, .014)], "iron", {}, 6, (0, 1, 0))
        b.sweep([(s * .400, .078, .410), (0, .092, .245)], [.006, .006], "feather", {}, 4)
    b.sweep([(0, .100, .24), (0, .100, .66)], [.010, .010], "wood", {}, 5)
    b.hull([(0, .024, .024), (.085, .003, .003)], "blade", {}, 4, (0, .100, .655))
    for x, y in ((.022, 0), (-.022, 0), (0, .022)):
        b.block((x, .100 + y, .275), (.034 if x else .006, .006 if x else .034, .070), "feather", {})


def quiver(b):
    a, z = V((.10, -.235, 1.02)), V((-.17, -.300, 1.52))
    b.limb(a, z, [(0, .062, .055), (.06, .076, .068), (1, .086, .078)], "iron", "chest", 8, (1, 0, 0))
    for t in (.08, .55, .98):
        b.hoop(a.lerp(z, t), kit.frame(z - a, (1, 0, 0)), .080, .072, .030, .010, "gold", "chest", 8)
    way = (z - a).normalized()
    for k, (x, y) in enumerate(((-.036, .0), (.030, .026), (.022, -.030), (-.012, -.036), (-.010, .036))):
        foot = z + V((x, y, 0)) - way * .05
        tip = foot + way * (.20 + .02 * (k % 3))
        b.sweep([foot, tip], [.007, .007], "wood", "chest", 4)
        b.block(tip - way * .045, (.044, .008, .080), "feather" if k % 2 else "red", "chest", kit.frame(way, (1, .3, 0)))
        b.block(tip - way * .045, (.008, .044, .080), "feather" if k % 2 else "red", "chest", kit.frame(way, (1, .3, 0)))


# --- The five ---------------------------------------------------------------

LIGHT = ()
HUGE = ((-.185, .150, .180, .300, .050, "nsew"), (.030, .235, .238, .258, .014, "new"), (.140, .325, .190, .214, .000, "new"))


def put(b, bone, spot):
    b.hold, b.place = bone, spot


def body(kind):
    look = LOOKS[kind]
    place = shape(kind)
    chest, weapon, legs = kit.Parts(look), kit.Parts(look), {1: kit.Parts(look), -1: kit.Parts(look)}
    chest.place = place
    hero.torso(chest)
    plates = {"scout": LIGHT, "archer": LIGHT, "brute": HUGE, "captain": hero.PLATES}.get(kind, hero.PLATES[:2])
    for s in (1, -1):
        hero.arm(chest, s, GRIP if s > 0 else None, plates)
        legs[s].place = place
        hero.leg(legs[s], s)
    hero.scarf(chest)
    if kind == "guard":
        barbute(chest)
        plume(chest, "red")
        tabard(chest, .60)
    elif kind == "captain":
        barbute(chest)
        plume(chest, "plume", .27, width=.052)
        for s in (1, -1):  # Gold wings on the helmet.
            for k in range(3):
                chest.sweep([(s * .238, .03, 1.80 + k * .030), (s * (.290 + k * .008), -.08, 1.875 + k * .050), (s * (.300 + k * .012), -.20 - k * .02, 1.985 + k * .060)],
                            [(.016, .036), (.014, .040), (.004, .006)], "gold", "head", 5, (s, 0, 0))
        tabard(chest, .56, width=.18)
        hero.cape(chest)
    elif kind == "brute":
        bucket(chest)
        for k in range(13):  # Fur collar.
            a = k / 13 * math.tau
            chest.hull([(0, .070, .060), (.075, .050, .040), (.150, .004, .004)], "red" if k % 2 else "wine", "chest", 5,
                       (math.sin(a) * .235, math.cos(a) * .215, 1.515), kit.frame((math.sin(a), math.cos(a), -.35)))
    elif kind == "scout":
        hood(chest, .10)
        hero.cape(chest)
    else:
        hood(chest, .22)
        quiver(chest)
        chest.sweep([(.200, -.02, 1.86), (.255, -.12, 1.99), (.262, -.25, 2.09), (.235, -.38, 2.12)], [(.006, .012), (.010, .040), (.010, .044), (.003, .006)], "feather", "head", 6, (1, 0, 0))

    wrist = place(hero.WRIST)
    size = {"guard": .86, "captain": 1.12, "scout": 1.0, "brute": 1.08, "archer": 1.0}[kind]
    grip = V((0, 0, .04 if kind == "archer" else .15))
    put(weapon, "hand.R", lambda p: wrist + GRIP @ (p - grip) * size)
    {"guard": hero.sword_shape, "captain": hero.sword_shape, "scout": dagger, "brute": hammer, "archer": crossbow}[kind](weapon)
    left = place(hero.flip(hero.WRIST, -1))
    if kind in ("guard", "captain"):
        big = 1.0 if kind == "guard" else 1.10
        put(chest, "hand.L", lambda p: left + V((p.y - .09, -p.x, p.z)) * big)
        hero.shield_shape(chest, "blue", lily)
    elif kind == "scout":  # A second blade, held edge up along the forearm.
        put(chest, "hand.L", lambda p: left + V((p.y, p.x, p.z - .15)))
        dagger(chest)

    armature = kit.rig("EnemyRig", rest(place))
    things = [chest.build("Chest", armature), weapon.build("WeaponPivot", armature),
              legs[-1].build("LegLeft", armature), legs[1].build("LegRight", armature)]
    return armature, things


def rest(place):
    out = {}
    for name, (parent, head, tail, roll) in hero.bones().items():
        head = place(V(head))
        out[name] = (parent, head, place(V(tail)), roll)
        if name == "hand.R":  # Y runs against the blade, X where the edge looks.
            out[name] = (parent, head, head - V((0, .12, 0)), (0, 0, -1))
        elif name == "hand.L":
            out[name] = (parent, head, head - V((0, 0, .12)), (-1, 0, 0))
    return out


# --- Motion: written for the hero's body, carried over by the shape ----------

def moves(kind):
    place = shape(kind)
    shin = (place(hero.ANKLE) - place(hero.KNEE)).length
    REST = {
        "guard": ((.58, .20, .98), (.20, .55, .80), (0, .8, -.6), (-.52, .22, 1.04), (-.72, .70, .05)),
        "scout": ((.56, .30, 1.00), (-.10, .90, .42), (.2, .4, -.9), (-.52, .26, 1.08), (-.5, .8, .1)),
        "brute": ((.60, .24, .92), (-.30, .42, .86), (.9, .3, 0), (-.62, .20, .88), (-.6, .8, 0)),
        "archer": ((.28, .24, 1.12), (.06, 1, .10), (1, 0, 0), (-.10, .52, 1.10), (-.8, .4, .4)),
        "captain": ((.62, .20, .96), (.30, .48, .82), (.1, .8, -.6), (-.58, .20, 1.04), (-.80, .60, .05)),
    }[kind]
    right, blade, edge, left, face = map(V, REST)
    aims = kind == "archer"

    def stand(p, one, two):
        for side, spot, s in (("R", one, 1), ("L", two, -1)):
            p.reach("thigh." + side, "shin." + side, shin, place(V(spot)), (s * .25, 1, 0))

    def hands(p, r=right, b=blade, e=edge, l=left, f=face, top=(0, 0, 1)):
        p.reach("upper_arm.R", "forearm.R", "hand.R", place(V(r)), (.7, -.8, -.4))
        p.aim("hand.R", -V(b), e, "x")
        p.reach("upper_arm.L", "forearm.L", "hand.L", place(V(l)), (-.8, -.5 if aims else -.7, -.5))
        p.aim("hand.L", -V(top), f, "z")

    def idle(p, t):
        w = math.sin(t * math.tau)
        p.turn("pelvis", z=.12, move=(0, 0, -.03 + .008 * w))
        p.turn("chest", x=-.05 + .025 * w, z=-.06)
        p.turn("head", x=.02 - .02 * w, z=-.06 + .10 * math.sin(t * math.tau + 1))
        stand(p, (.25, -.11, .10), (-.22, .14, .10))
        hands(p, right + V((0, 0, .015 * w)), blade + V((0, 0, .04 * w)), l=left + V((0, 0, .015 * w)))
        hero.cape_wave(p, t, .03, .04)

    def walk(p, t):
        a = t * math.tau
        w, c = math.sin(a), math.cos(a)
        heavy = 1.6 if kind == "brute" else 1.0
        p.turn("pelvis", x=-.05, z=.08 * w, y=.03 * heavy * w, move=(0, 0, -.035 + .025 * abs(c)))
        p.turn("chest", x=-.10, z=-.14 * heavy * w, y=-.03 * heavy * w)
        p.turn("head", x=.10, z=.08 * w)
        for side, q in (("R", 1), ("L", -1)):
            ahead, lift = c * q, max(0, -w * q)
            p.reach("thigh." + side, "shin." + side, shin, place(V((q * .19, ahead * .28, .10 + lift * .20))), (q * .2, 1, 0))
        swing = .03 if aims else .10
        hands(p, right + V((0, -swing * c, .02 * abs(w))), l=left + V((0, swing * c, .02 * abs(w))))
        hero.cape_wave(p, t, .35, .12, .08)

    def attack(p, t):
        if aims:  # The shot kicks the stock back and lifts the nose.
            kick = kit.keyed(t, [(0, 0.0), (.15, 1.0), (.55, .25), (1, 0.0)])
            p.turn("pelvis", z=.12, move=(0, -.03 * kick, -.03))
            p.turn("chest", x=.16 * kick - .05, z=-.06)
            p.turn("head", x=-.10 * kick)
            stand(p, (.25, -.16, .10), (-.22, .18, .10))
            hands(p, right + V((0, -.10, .03)) * kick, blade + V((0, 0, .32)) * kick, l=left + V((0, -.08, .05)) * kick)
            return
        twist = kit.keyed(t, [(0, 0.0), (.22, -.45), (.55, .50), (1, 0.0)])
        down = kit.keyed(t, [(0, 0.0), (.22, -.18), (.55, .30), (1, 0.0)])
        over = kind == "brute"
        p.turn("pelvis", z=.10 + twist * (.1 if over else .3), move=(0, .05 * max(0, down) * 3, -.05 - .10 * max(0, down)))
        p.turn("chest", x=-down * (1.5 if over else .6), z=twist * (.35 if over else 1))
        p.turn("head", x=down * .5, z=-twist * .6)
        stand(p, (.25, -.20, .10), (-.22, .24, .10))
        if over:
            spot = kit.keyed(t, [(0, right), (.24, V((.42, -.02, 1.72))), (.55, V((.20, .58, .98))), (1, right)])
            way = kit.keyed(t, [(0, blade), (.24, V((.05, -.75, .65))), (.38, V((0, .40, .92))), (.55, V((-.05, .92, -.40))), (1, blade)])
            hands(p, spot, way, V((1, 0, 0)), left + V((.10, .10, .10)) * max(0, down) * 3)
        else:
            spot = kit.keyed(t, [(0, right), (.22, V((.64, -.10, 1.46))), (.55, V((.08, .56, 1.02))), (1, right)])
            way = kit.keyed(t, [(0, blade), (.22, V((.45, -.30, .85))), (.40, V((.62, .75, .25))), (.60, V((-.55, .80, -.15))), (1, blade)])
            hands(p, spot, way, kit.keyed(t, [(0, edge), (.22, V((-.2, .9, .3))), (.55, V((-.8, -.5, -.2))), (1, edge)]))
        hero.cape_wave(p, t, .20, .14)

    def hit(p, t):
        jolt = kit.keyed(t, [(0, 0.0), (.30, 1.0), (1, 0.0)])
        p.turn("pelvis", z=.12, move=(0, -.10 * jolt, -.03 - .04 * jolt))
        p.turn("chest", x=.34 * jolt - .05, z=-.06 + .25 * jolt)
        p.turn("head", x=.28 * jolt, z=.20 * jolt)
        stand(p, (.25, -.16, .10), (-.22, .12, .10))
        hands(p, right + V((.12, -.10, .12)) * jolt, blade + V((.3, -.2, 0)) * jolt, l=left + V((-.10, -.14, .10)) * jolt)
        hero.cape_wave(p, t, .10, .10)

    def death(p, t):
        fall = kit.keyed(t, [(0, 0.0), (.62, 1.0), (.76, .94), (.88, 1.0), (1, 1.0)])
        sink = kit.ease(t / .62)
        hips = place(V((0, 0, .8))).z
        p.turn("pelvis", x=1.48 * fall, z=.15 * sink, move=(0, -.35 * sink, -(hips - .24) * fall))
        p.turn("chest", x=1.48 * fall + .22 * math.sin(sink * math.pi) - 1.48 * fall)
        p.turn("head", x=.25 * math.sin(sink * math.pi))
        for side, q in (("R", 1), ("L", -1)):
            p.turn("thigh." + side, x=.55 * math.sin(sink * math.pi) - .10 * sink, y=-q * .16 * sink)
            p.turn("shin." + side, x=-.45 * math.sin(sink * math.pi) - .12 * sink)
            p.turn("upper_arm." + side, y=-q * .75 * sink, x=-.5 * math.sin(sink * math.pi))
            p.turn("forearm." + side, y=-q * .20 * sink)
        hero.cape_wave(p, t, .0, .05)

    return ("idle", 61, idle), ("walk", 31, walk), ("attack", 13, attack), ("hit", 10, hit), ("death", 28, death)


if __name__ == "__main__":
    kind, out = sys.argv[1], Path(sys.argv[2])
    quick = "quick" in sys.argv
    look = Path(sys.argv[3]) if len(sys.argv) > 3 and sys.argv[3] != "quick" else None
    kit.wipe()
    armature, things = body(kind)
    for name, frames, pose in moves(kind):
        kit.clip(armature, name, frames, pose)
    print("TRIANGLES", kind, [len(t.data.polygons) for t in things])
    kit.bake(things, 512 if quick else 1024, "foe_" + kind, 0, 2.0, samples=6 if quick else 20, surf_size=256 if quick else 512, grime=.25)
    if not quick:
        kit.export(str(out / f"foe_{kind}.glb"), [armature] + things, True)
    if look:
        views = {"front": ("idle", 0, (1.5, 3.4, 1.5), (0, 0, 1.0)), "back": ("walk", .0, (1.6, -3.4, 1.7), (0, 0, 1.0)), "side": ("attack", .42, (3.4, 1.6, 1.4), (0, .1, 1.0))}
        for name, (action, share, eye, spot) in views.items():
            kit.show(armature, action, share)
            kit.picture(str(look / f"foe_{kind}_{name}.jpg"), eye, spot, 46, (420, 480), 8)
