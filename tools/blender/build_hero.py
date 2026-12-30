"""The horned anti-hero of the courtyard mock-up: body, sword and kite shield.

Run: python build_hero.py <out dir> [preview dir]
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import knight_kit as kit
from mathutils import Matrix, Vector as V

PAINTS = {
    "steel": (kit.srgb("#3d4760"), 0.45, 0.42),
    "iron": (kit.srgb("#2b3142"), 0.40, 0.50),
    "gold": (kit.srgb("#d9992f"), 0.55, 0.36),
    "horn": (kit.srgb("#c99a55"), 0.05, 0.55),
    "red": (kit.srgb("#a81e2b"), 0.0, 0.85),
    "wine": (kit.srgb("#7d1521"), 0.0, 0.88),
    "leather": (kit.srgb("#4a2f22"), 0.0, 0.75),
    "glove": (kit.srgb("#262a36"), 0.15, 0.62),
    "dark": (kit.srgb("#0b0c12"), 0.0, 0.8),
    "eye": (kit.srgb("#ffb43c"), 0.0, 0.4),
    "blade": (kit.srgb("#aab3c2"), 0.65, 0.26),
    "groove": (kit.srgb("#6d7686"), 0.6, 0.35),
    "blue": (kit.srgb("#20488f"), 0.10, 0.48),
}

SHOULDER, ELBOW, WRIST = V((0.39, 0, 1.43)), V((0.57, -0.02, 1.13)), V((0.70, 0.03, 0.80))
HIP, KNEE, ANKLE = V((0.17, 0, 0.80)), V((0.20, 0.03, 0.45)), V((0.22, -0.02, 0.10))


def flip(p, s):
    return V((p[0] * s, p[1], p[2]))


def bones():
    out = {
        "root": (None, (0, 0, 0), (0, 0, 0.3), (0, 1, 0)),
        "pelvis": ("root", (0, 0, 0.80), (0, 0, 1.0), (0, 1, 0)),
        "chest": ("pelvis", (0, 0, 1.0), (0, 0, 1.52), (0, 1, 0)),
        "head": ("chest", (0, 0, 1.54), (0, 0, 2.05), (0, 1, 0)),
    }
    for s, side in ((1, "R"), (-1, "L")):
        out["upper_arm." + side] = ("chest", flip(SHOULDER, s), flip(ELBOW, s), (0, 1, 0))
        out["forearm." + side] = ("upper_arm." + side, flip(ELBOW, s), flip(WRIST, s), (0, 1, 0))
        # The hand's head is the middle of the fist; Y runs down the grip.
        out["hand." + side] = ("forearm." + side, flip(WRIST, s), flip(WRIST, s) - V((0, 0, 0.12)), (0, 1, 0) if s > 0 else (-1, 0, 0))
        out["thigh." + side] = ("pelvis", flip(HIP, s), flip(KNEE, s), (0, 1, 0))
        out["shin." + side] = ("thigh." + side, flip(KNEE, s), flip(ANKLE, s), (0, 1, 0))
    out["cape_upper"] = ("chest", (0, -0.24, 1.50), (0, -0.31, 1.10), (0, -1, 0))
    out["cape_middle"] = ("cape_upper", (0, -0.31, 1.10), (0, -0.38, 0.72), (0, -1, 0))
    out["cape_lower"] = ("cape_middle", (0, -0.38, 0.72), (0, -0.44, 0.34), (0, -1, 0))
    return out


def cape_bind(p):
    z = p.z
    def mix(a, b, t):
        t = max(0.0, min(1.0, t))
        return {a: 1 - t, b: t}
    if z > 1.30:
        return mix("cape_upper", "chest", (z - 1.36) / 0.12)
    if z > 0.90:
        return mix("cape_middle", "cape_upper", (z - 0.98) / 0.24)
    return mix("cape_lower", "cape_middle", (z - 0.60) / 0.24)


def head(b):
    at = "head"
    b.hull([(1.545, .150, .165), (1.60, .205, .225), (1.70, .238, .262), (1.80, .240, .264),
            (1.895, .205, .226), (1.965, .135, .150), (1.995, .055, .062)], "steel", at, 14, power=2.15)
    # Brow band, crest rib, nose guard and cheek plates; the eyes glow in a dark slit.
    b.hoop((0, 0, 1.795), Matrix.Identity(3), .238, .262, .050, .014, "gold", at, 14, 2.15)
    rib = [(0, .262, 1.79), (0, .236, 1.892), (0, .155, 1.972), (0, 0, 2.008), (0, -.155, 1.972), (0, -.236, 1.892), (0, -.268, 1.79)]
    b.sweep(rib, [(.022, .018)] * 7, "gold", at, 4, (1, 0, 0))
    b.block((0, .236, 1.722), (.36, .085, .066), "dark", at)
    for s in (1, -1):
        b.block((s * .083, .272, 1.722), (.088, .030, .026), "eye", at, Matrix.Rotation(-s * .22, 3, "Z") @ Matrix.Rotation(s * .20, 3, "Y"))
        cheek = [(s * .020, .312, 1.688), (s * .125, .272, 1.698), (s * .222, .158, 1.720), (s * .200, .130, 1.590), (s * .110, .232, 1.548), (s * .015, .288, 1.560)]
        inner = [V(p) * 1.0 - V((s * .012, .045, 0)) for p in cheek]
        n = len(cheek)
        b.add(cheek + inner, [tuple(range(n)), tuple(range(n, 2 * n))[::-1]] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)], "iron", at)
        for k in range(3):
            b.block((s * (.075 + k * .036), .288 - k * .022, 1.632), (.012, .024, .058), "dark", at, Matrix.Rotation(-s * .5, 3, "Z"))
        b.hull([(0, .062, .062), (.018, .070, .070), (.045, .058, .058)], "gold", at, 8, (s * .222, 0, 1.800), kit.frame((s, 0, .10)))
        horn = [(s * .225, 0, 1.800), (s * .315, -.005, 1.808), (s * .392, -.012, 1.862), (s * .425, -.016, 1.950), (s * .412, -.010, 2.040), (s * .368, .004, 2.115), (s * .335, .012, 2.150)]
        b.sweep(horn, [.074, .076, .070, .058, .043, .024, .004], "horn", at, 6, (0, 1, 0))
        b.hoop((s * .300, -.004, 1.806), kit.frame((s, 0, .25), (0, 1, 0)), .076, .076, .022, .008, "gold", at, 6, 2.0)
    b.block((0, .300, 1.690), (.040, .036, .215), "gold", at, taper=0.7)
    b.hoop((0, 0, 1.560), Matrix.Identity(3), .180, .198, .034, .016, "iron", at, 14, 2.15)


def torso(b):
    b.hull([(.86, .235, .190), (.96, .240, .190), (1.06, .262, .200)], "iron", "pelvis", 12)
    b.hull([(1.00, .255, .195), (1.12, .315, .235), (1.28, .368, .252), (1.40, .366, .240), (1.50, .270, .212), (1.56, .165, .160)],
           "steel", "chest", 12, power=2.5)
    # Breastplate with a keel, gold neck line; the back stays plain under the cape.
    def breast(u, v):
        a = u * 1.12
        r = .385 + .035 * math.sin(math.pi * min(1, v * 1.25)) - .10 * max(0, v - .72) - .055 * (1 - v)
        keel = .045 * max(0, 1 - abs(u) * 2.2) * (1 - .4 * v)
        return (math.sin(a) * r, math.cos(a) * r * .74 + keel, 1.08 + .40 * v)
    b.trimmed(breast, [1, .55, .22, 0, -.22, -.55, -1], [0, .3, .62, .84, 1], .022, "steel", "gold", "chest", .026, "nsew", .010)
    b.block((0, .345, 1.335), (.085, .030, .085), "gold", "chest", Matrix.Rotation(math.pi / 4, 3, "Y"))
    for k in range(3):
        z = 1.075 - k * .062
        def lame(u, v, z=z, k=k):
            a = u * math.pi * .98
            r = .285 - .006 * k + .012 * (1 - v)
            return (math.sin(a) * r, math.cos(a) * r * .78, z - .070 + .072 * v)
        b.shell(lame, [1 - i / 7 for i in range(15)], [0, 1], .016, "steel" if k % 2 else "iron", "chest" if k == 0 else {"pelvis": .5, "chest": .5} if k == 1 else "pelvis")
    b.hoop((0, 0, .925), Matrix.Identity(3), .272, .214, .062, .026, "leather", "pelvis", 14, 2.3)
    b.block((0, .250, .925), (.112, .034, .090), "gold", "pelvis")
    b.block((0, .264, .925), (.056, .026, .040), "iron", "pelvis")
    # Skirt of broad plates: two storeys, the side ones follow the thigh.
    for k in range(8):
        middle = (k + .5) / 8 * math.tau
        s = 1 if math.sin(middle) > 0 else -1
        share = .55 if abs(math.sin(middle)) > .5 else .32
        bind = {"pelvis": 1 - share, "thigh." + ("R" if s > 0 else "L"): share}
        for storey, (top, tall, r0, r1, width) in enumerate(((.905, .165, .285, .335, .44), (.775, .150, .312, .372, .43))):
            def tasset(u, v, top=top, tall=tall, r0=r0, r1=r1, width=width):
                a = middle + u * width * .88
                r = r1 + (r0 - r1) * v
                return (math.sin(a) * r, math.cos(a) * r * .84, top - tall * (1 - v) - (.022 * (1 - abs(u)) * (1 - v)))
            us = [1, .5, 0, -.5, -1]
            if storey:
                b.trimmed(tasset, us, [0, .5, 1], .018, "steel", "gold", bind, .020, "s", .008)
            else:
                b.shell(tasset, us, [0, 1], .018, "steel", bind)


def scarf(b):
    # Three slack folds that sag at the back, and the round clasp on the right shoulder.
    folds = ((1.610, .188, .200, .058, .0, "red"), (1.560, .232, .236, .070, .5, "red"), (1.500, .275, .262, .066, 1.1, "wine"))
    for z, rx, ry, fat, turn, paint in folds:
        path_n, n = 18, 6
        points, faces = [], []
        for i in range(path_n):
            a = i / path_n * math.tau
            sag = -.042 * math.cos(a - math.pi) - .018 * math.sin(3 * a + turn * 4)
            r = 1 + .05 * math.sin(4 * a + turn * 3)
            centre = V((math.sin(a) * rx * r, math.cos(a) * ry * r - .012, z - sag * .9))
            out = V((math.sin(a), math.cos(a), 0))
            size = fat * (1 + .20 * math.sin(5 * a + turn * 7))
            for k in range(n):
                t = k / n * math.tau
                points.append(centre + out * math.cos(t) * size + V((0, 0, 1)) * math.sin(t) * size * .72)
        for i in range(path_n):
            j = (i + 1) % path_n
            for k in range(n):
                m = (k + 1) % n
                faces.append((i * n + k, j * n + k, j * n + m, i * n + m))
        b.add(points, faces, paint, "chest")
    turn = kit.frame((.42, -.80, .42))
    for at in ((.245, -.250, 1.520),):
        b.hull([(0, .060, .060), (.026, .060, .060), (.036, .046, .046)], "gold", "chest", 10, at, turn)
        b.hull([(.030, .034, .034), (.046, .030, .030), (.052, .012, .012)], "iron", "chest", 8, at, turn)


def cape(b):
    nu, nv = 13, 12
    ragged = [.02, .10, .03, .00, .13, .05, .16, .04, .10, .0, .07, .15, .05]

    def cloth(u, v):
        i = round((u + 1) / 2 * (nu - 1))
        fall = v * (1 - (ragged[i] if v > .93 else 0))
        width = .275 + .225 * fall ** .8
        fold = math.sin(u * 7.2 + .8) * .034 * (.35 + fall) + math.sin(u * 3.1 - 1.2 + fall * 2) * .022
        drop = 1.505 - 1.165 * fall
        curl = .115 * (u * u) * (1 - .55 * fall)
        return (u * width - .015 * fall, -.262 - .150 * fall - .042 * math.sin(min(1, fall * 2.6) * math.pi * .62) - fold + curl, drop)
    us = [-1 + 2 * i / (nu - 1) for i in range(nu)]
    vs = [i / (nv - 1) for i in range(nv)]
    b.shell(cloth, us, vs, .014, "red", cape_bind, edge="wine")


PLATES = ((-.155, .125, .150, .240, .040, "nsew"), (.020, .205, .196, .214, .012, "new"), (.110, .285, .160, .182, .000, "new"))


def arm(b, s, turn=None, plates=PLATES):
    side = "R" if s > 0 else "L"
    upper, fore, hand = "upper_arm." + side, "forearm." + side, "hand." + side
    S, E, W = flip(SHOULDER, s), flip(ELBOW, s), flip(WRIST, s)
    b.limb(S, E, [(-.12, .085, .090), (.12, .112, .118), (.62, .104, .108), (1.02, .080, .084)], "iron", upper, 8, (0, 1, 0))
    b.hoop(S.lerp(E, .74), kit.frame(E - S, (0, 1, 0)), .103, .106, .034, .014, "gold", upper, 8)
    b.hull([(-.075, .055, .055), (-.045, .092, .092), (.030, .096, .096), (.070, .060, .060)], "steel", fore, 8, E, kit.frame(W - E, (0, 1, 0)))
    b.hull([(0, .048, .048), (.030, .040, .040), (.050, .010, .010)], "gold", fore, 6, E + V((s * .070, -.045, .01)), kit.frame((s, -.6, .1)))
    b.limb(E, W, [(.16, .092, .092), (.30, .118, .118), (.60, .108, .106), (.80, .092, .090)], "steel", fore, 8, (0, 1, 0))
    b.hoop(E.lerp(W, .30), kit.frame(W - E, (0, 1, 0)), .114, .114, .032, .014, "gold", fore, 8)
    b.hoop(E.lerp(W, .76), kit.frame(W - E, (0, 1, 0)), .092, .090, .034, .016, "gold", fore, 8)
    # The fist closes round the grip axis; its knuckles look where the edge leads.
    turn = turn or (Matrix.Identity(3) if s > 0 else Matrix.Rotation(math.pi / 2, 3, "Z"))
    b.block(W, (.120, .128, .150), "glove", hand, turn, .5)
    for k in range(4):
        b.block(W + turn @ V((.050, .012, .054 - k * .036)), (.060, .112, .033), "iron", hand, turn, .5)
    b.block(W + turn @ V((.020, -.062 if s > 0 else .062, .030)), (.085, .036, .042), "iron", hand, turn, .5)
    b.hull([(-.10, .070, .070), (-.03, .078, .078)], "glove", hand, 8, W, kit.frame(W - E))

    # Pauldron: three bent plates over the shoulder, each edged with gold.
    out, up, fwd = V((s * .80, 0, -.60)), V((s * .60, 0, .80)), V((0, 1, 0))
    for k, (d0, d1, r0, r1, rise, sides) in enumerate(plates):
        def plate(u, v, d0=d0, d1=d1, r0=r0, r1=r1, rise=rise):
            a = u * 1.75 * s
            r = r0 + (r1 - r0) * min(1, v * 1.5)
            r = r if v < .67 else r1 + .012 * (v - .67) * 3
            return S + V((0, 0, .015)) + out * (d0 + (d1 - d0) * v) + up * (math.cos(a) * r * .92 + rise) + fwd * (math.sin(a) * r * 1.02)
        us = [-1, -.62, -.25, .25, .62, 1]
        b.trimmed(plate, us, [0, .33, .67, 1] if k == 0 else [0, 1], .020, "steel", "gold", {"chest": .25, upper: .75} if k == 0 else upper, .030 if k == 0 else .024, sides, .012)


def leg(b, s):
    side = "R" if s > 0 else "L"
    thigh, shin = "thigh." + side, "shin." + side
    H, K, A = flip(HIP, s), flip(KNEE, s), flip(ANKLE, s)
    b.limb(H, K, [(-.10, .100, .115), (.15, .135, .145), (.65, .122, .130), (1.0, .095, .100)], "iron", thigh, 8, (1, 0, 0))
    b.limb(K, A, [(-.02, .090, .095), (.18, .122, .130), (.50, .128, .134), (.82, .108, .112), (1.0, .100, .104)], "steel", shin, 8, (1, 0, 0))
    b.hoop(K.lerp(A, .16), kit.frame(A - K, (1, 0, 0)), .118, .126, .034, .014, "gold", shin, 8)
    b.hoop(K.lerp(A, .86), kit.frame(A - K, (1, 0, 0)), .108, .112, .032, .014, "iron", shin, 8)
    # Knee cop with a gold wing, a ridged greave and the heavy boot.
    b.hull([(-.030, .098, .110), (.020, .096, .106), (.062, .060, .070), (.080, .018, .020)], "steel", shin, 6, K + V((0, .060, .012)), kit.frame((0, 1, .12), (1, 0, 0)))
    b.block(K + V((0, .148, .012)), (.052, .026, .112), "gold", shin, chamfer=.4)
    b.block(K + V((s * .118, .030, .005)), (.028, .078, .078), "gold", shin, Matrix.Rotation(math.pi / 4, 3, "X"), .3)
    b.block(K.lerp(A, .52) + V((0, .125, 0)), (.050, .040, .210), "steel", shin, chamfer=.45, taper=.75)
    foot = V((A.x, 0, 0))
    b.hull([(0, .118, .190, 0, .055), (.040, .124, .198, 0, .055), (.095, .112, .165, 0, .030), (.165, .100, .112, 0, -.015)], "iron", shin, 10, foot, power=3.0)
    b.hull([(.035, .108, .090, 0, .172), (.078, .104, .088, 0, .165), (.112, .070, .060, 0, .140)], "steel", shin, 8, foot, power=2.6)
    b.hoop(foot + V((0, .054, .024)), Matrix.Identity(3), .120, .194, .030, .010, "dark", shin, 10, 3.0)


def sword_shape(b):
    # Grip centre at .15, tip at 1.36: a broad blade with a groove and bevelled edges.
    b.sweep([(0, 0, .055), (0, 0, .15), (0, 0, .255)], [(.024, .020), (.029, .024), (.025, .021)], "red", {}, 8)
    for z in (.085, .125, .165, .205):
        b.hoop((0, 0, z), Matrix.Identity(3), .026, .022, .010, .005, "wine", {}, 8, 2.0)
    b.hull([(-.028, .020, .018), (-.010, .042, .034), (.030, .044, .036), (.055, .026, .022)], "gold", {}, 6)
    b.block((0, 0, .282), (.105, .064, .070), "gold", {}, chamfer=.3)
    for s in (1, -1):
        b.sweep([(s * .03, 0, .280), (s * .12, 0, .284), (s * .185, 0, .302), (s * .215, 0, .322)], [(.026, .026), (.024, .024), (.032, .026), (.016, .014)], "gold", {}, 6, (0, 1, 0))
    b.block((0, 0, .284), (.042, .080, .042), "red", {}, Matrix.Rotation(math.pi / 4, 3, "Y"))
    levels = [(.30, .078, .022), (.42, .082, .022), (.90, .088, .020), (1.14, .080, .017), (1.27, .050, .012), (1.36, .004, .003)]
    rings = []
    for z, w, t in levels:
        rings.append([V((w, 0, z)), V((w * .62, t, z)), V((w * .26, t, z)), V((0, t * .45, z)), V((-w * .26, t, z)), V((-w * .62, t, z)),
                      V((-w, 0, z)), V((-w * .62, -t, z)), V((-w * .26, -t, z)), V((0, -t * .45, z)), V((w * .26, -t, z)), V((w * .62, -t, z))])
    n = 12
    faces, marks = [], []
    for k in range(len(rings) - 1):
        for i in range(n):
            j = (i + 1) % n
            faces.append((k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i))
            marks.append("groove" if i in (2, 3, 8, 9) else "blade")
    faces += [tuple(range(n))[::-1], tuple((len(rings) - 1) * n + i for i in range(n))]
    marks += ["blade", "blade"]
    b.add([p for r in rings for p in r], faces, marks, {})


def sword():
    b = kit.Parts(PAINTS)
    sword_shape(b)
    return b.build("SwordRuntime")


def flat(b, outline, depth, paint, bone=None, high=.014):
    """A raised flat badge on a face: outline in (x, z), depth(x, z) the face's y."""
    m = len(outline)
    points = [(x, depth(x, z) + .004, z) for x, z in outline] + [(x, depth(x, z) - high, z) for x, z in outline]
    b.add(points, [tuple(range(m)), tuple(range(m, 2 * m))[::-1]] + [(i, (i + 1) % m, m + (i + 1) % m, m + i) for i in range(m)], paint, bone or {})


def shield_shape(b, field="blue", badge=None):
    """Upright along Z, its face towards -Y (glTF +Z); origin at the hand grip."""
    top, tall = .40, .98

    def half(v):
        return .285 if v < .36 else .285 * (1 - ((v - .36) / .64) ** 1.45)

    def face(u, v, inset=0.0):
        w = max(.004, half(v) - inset)
        ridge = .100 * (1 - abs(u * w) / .285) - .10 * max(0, v - .3) ** 2
        return (u * w, -ridge, top - tall * v + .055 * (1 - abs(u)) * (1 - v) ** 6)
    us = [-1, -.66, -.33, 0, .33, .66, 1]
    vs = [0, .12, .26, .40, .54, .68, .80, .90, .97, 1]
    b.shell(face, us, vs, .026, field, {}, edge="gold")
    # The rim keeps its width down to the point.
    ring = [face(u, 0) for u in us] + [face(1, v) for v in vs[1:]] + [face(-1, v) for v in vs[-2:0:-1]]
    n = len(ring)
    ring = [V(p) for p in ring]
    inner = []
    for i, p in enumerate(ring):
        before, after = ring[i - 1], ring[(i + 1) % n]
        way = (after - before)
        way.y = 0
        way.normalize()
        inward = V((way.z, 0, -way.x))
        if inward.dot(V((0, 0, -.05)) - p) < 0:
            inward = -inward
        q = p + inward * .048
        if q.x * p.x < 0:
            q.x = 0
        q.y = p.y - .016
        inner.append(q)
    points, faces = [], []
    for p, q in zip(ring, inner):
        points += [p + V((0, .012, 0)), p + V((0, -.044, 0)), q + V((0, -.034, 0)), q + V((0, .012, 0))]
    for i in range(n):
        j = (i + 1) % n
        for k in range(4):
            m = (k + 1) % 4
            faces.append((i * 4 + k, j * 4 + k, j * 4 + m, i * 4 + m))
    b.add(points, faces, "gold", {})

    def depth(x, z):
        v = (top - z) / tall
        return -.100 * (1 - abs(x) / .285) + .10 * max(0, v - .3) ** 2 - .026
    # Arrow pointing up: shaft and two barbs, split along the ridge.
    for s in (1, -1):
        if badge:
            badge(b, depth, s)
        else:
            tip, barb, notch, neck, foot, end = [(x * s, z) for x, z in ((0, .235), (.128, .045), (.128, -.030), (.040, .070), (.040, -.330), (0, -.380))]
            flat(b, [tip, barb, notch, neck], depth, "gold")
            flat(b, [tip, neck, foot, end], depth, "gold")
        for z in (.27, -.10):
            x = s * .205
            b.hull([(0, .020, .020), (.016, .016, .016)], "horn", {}, 6, (x, depth(x, z) + .002, z), kit.frame((0, -1, 0)))
    b.block((0, .010, 0), (.050, .070, .26), "leather", {})


def shield():
    b = kit.Parts(PAINTS)
    shield_shape(b)
    return b.build("ShieldRuntime")


# --- Motion -----------------------------------------------------------------

def cape_wave(p, t, back, amp, sway=0.0, turns=1):
    wave = math.sin(t * turns * math.tau)
    late = math.sin(t * turns * math.tau - .9)
    later = math.sin(t * turns * math.tau - 1.8)
    p.turn("cape_upper", x=-back * .55 - amp * .5 * wave, z=sway + amp * .20 * late)
    p.turn("cape_middle", x=-back * .30 - amp * .8 * late, z=sway * .6)
    p.turn("cape_lower", x=-back * .05 - amp * later, z=sway * .4 + amp * .3 * later)


def feet(p, right, left):
    for side, spot in (("R", right), ("L", left)):
        s = 1 if side == "R" else -1
        p.reach("thigh." + side, "shin." + side, (ANKLE - KNEE).length, V(spot), (s * .25, 1, 0))


def arms(p, right, blade, edge, left, face, top=(0, 0, 1), pole_r=(.7, -.8, -.4), pole_l=(-.8, -.7, -.4)):
    p.reach("upper_arm.R", "forearm.R", "hand.R", right, pole_r)
    p.aim("hand.R", -V(blade), edge, "x")
    p.reach("upper_arm.L", "forearm.L", "hand.L", left, pole_l)
    p.aim("hand.L", -V(top), face, "z")


REST_R, REST_BLADE, REST_EDGE = V((.60, .22, .98)), V((.34, .52, .78)), V((.1, .8, -.55))
REST_L, REST_FACE = V((-.56, .17, 1.02)), V((-.80, .60, .05))


def idle(p, t):
    w = math.sin(t * math.tau)
    p.turn("pelvis", z=.10, move=(0, 0, -.035 + .006 * w))
    p.turn("chest", x=-.05 + .020 * w, z=-.05)
    p.turn("head", x=.03 - .02 * w, z=-.06 + .03 * math.sin(t * math.tau + 1))
    feet(p, (.27, -.10, .10), (-.23, .13, .10))
    arms(p, REST_R + V((0, 0, .012 * w)), REST_BLADE + V((0, 0, .03 * w)), REST_EDGE, REST_L + V((0, 0, .012 * w)), REST_FACE)
    cape_wave(p, t, .03, .035)


def run(p, t):
    a = t * math.tau
    w, c = math.sin(a), math.cos(a)
    p.turn("pelvis", x=-.10, z=.10 * w, move=(0, 0, -.045 + .030 * abs(c)))
    p.turn("chest", x=-.14, z=-.20 * w)
    p.turn("head", x=.16, z=.10 * w)
    for side, q in (("R", 1), ("L", -1)):
        ahead = math.cos(a) * q
        lift = max(0, -math.sin(a) * q)
        s = 1 if side == "R" else -1
        p.reach("thigh." + side, "shin." + side, (ANKLE - KNEE).length, (s * .19, ahead * .33, .10 + lift * .28), (s * .2, 1, 0))
    # Sword low and wide on the right, shield tight on the left, as in the mock-up.
    arms(p, (.72, .02 - .13 * c, .96 + .03 * abs(w)), (.52, .74, -.34 + .10 * c), (.30, -.10, -.95),
         (-.58, .10 + .10 * c, 1.06 + .03 * abs(w)), (-.93, .30, .16), (.10, .22, 1))
    cape_wave(p, t, .62, .16, .24)


def attack(p, t):
    twist = kit.keyed(t, [(0, 0.0), (.22, -.50), (.55, .55), (1, 0.0)])
    p.turn("pelvis", z=.10 + twist * .3, move=(0, .03, -.05))
    p.turn("chest", x=-.10, z=twist)
    p.turn("head", z=-twist * .7)
    feet(p, (.27, -.16, .10), (-.23, .20, .10))
    spot = kit.keyed(t, [(0, REST_R), (.22, V((.66, -.10, 1.48))), (.55, V((.10, .56, 1.05))), (1, REST_R)])
    blade = kit.keyed(t, [(0, REST_BLADE), (.22, V((.45, -.30, .85))), (.40, V((.62, .75, .25))), (.60, V((-.55, .80, -.15))), (1, REST_BLADE)])
    edge = kit.keyed(t, [(0, REST_EDGE), (.22, V((-.2, .9, .3))), (.55, V((-.8, -.5, -.2))), (1, REST_EDGE)])
    arms(p, spot, blade, edge, REST_L + V((-.02, -.08, 0)), (-.9, .35, .05))
    cape_wave(p, t, .20, .14)


def block(p, t):
    s = kit.ease(t * 2)
    p.turn("pelvis", z=.10 - .35 * s, move=(0, 0, -.035 - .06 * s))
    p.turn("chest", x=-.10 * s, z=-.25 * s)
    p.turn("head", x=-.06 * s, z=.42 * s)
    feet(p, (.28, -.18, .10), (-.22, .20, .10))
    arms(p, REST_R.lerp(V((.62, -.02, 1.02)), s), REST_BLADE, REST_EDGE, REST_L.lerp(V((-.20, .48, 1.16)), s), REST_FACE.lerp(V((-.12, 1, .08)), s))
    cape_wave(p, t, .08, .04)


def jump(p, t):
    s = kit.ease(t * 2.2)
    p.turn("pelvis", x=-.12 * s)
    p.turn("chest", x=-.06 * s)
    p.turn("head", x=.10 * s)
    for side, spot in (("R", V((.24, .16, .34))), ("L", V((-.22, -.22, .22)))):
        q = 1 if side == "R" else -1
        p.reach("thigh." + side, "shin." + side, (ANKLE - KNEE).length, V((q * .22, 0, .12)).lerp(spot, s), (q * .2, 1, 0))
    arms(p, REST_R.lerp(V((.80, .05, 1.20)), s), REST_BLADE.lerp(V((.62, .55, .50)), s), REST_EDGE, REST_L.lerp(V((-.68, .12, 1.22)), s), REST_FACE)
    cape_wave(p, t, .45, .20)


CLIPS = (("idle", 61, idle), ("run", 25, run), ("attack", 12, attack), ("block", 16, block), ("jump", 22, jump))


def hero():
    armature = kit.rig("KnightRig", bones())
    b = kit.Parts(PAINTS)
    head(b), torso(b), scarf(b), cape(b)
    for s in (1, -1):
        arm(b, s), leg(b, s)
    body = b.build("KnightRuntime", armature)
    for name, frames, pose in CLIPS:
        kit.clip(armature, name, frames, pose)
    return armature, body


def hold(armature, blade, plate):
    """Hangs the sword and shield on the hands the way player.gd does (glTF axes)."""
    swap = Matrix.Rotation(-math.pi / 2, 4, "X")  # Blender Z-up to glTF Y-up
    for thing, bone, spot in ((blade, "hand.R", (0, .15, 0)), (plate, "hand.L", (0, 0, .09))):
        local = Matrix.Translation(V(spot)) @ Matrix.Rotation(math.pi, 4, "Z") @ swap
        thing.matrix_world = armature.pose.bones[bone].matrix @ local


if __name__ == "__main__":
    out = Path(sys.argv[1])
    look = Path(sys.argv[2]) if len(sys.argv) > 2 else None
    quick = "quick" in sys.argv
    kit.wipe()
    armature, body = hero()
    blade, plate = sword(), shield()
    print("TRIANGLES", [len(t.data.polygons) for t in (body, blade, plate)])
    size = 512 if quick else 1024
    kit.bake([body], size, "hero", 0, 2.0, samples=6 if quick else 24)
    kit.bake([blade], size // 2, "hero_sword", -.4, 1.3, samples=6 if quick else 24, grime=.15)
    kit.bake([plate], size // 2, "hero_shield", -.6, .5, samples=6 if quick else 24, grime=.25)
    if not quick:
        kit.export(str(out / "hero_knight.glb"), [armature, body], True)
        kit.export(str(out / "hero_sword.glb"), [blade], False)
        kit.export(str(out / "hero_shield.glb"), [plate], False)
    if look:
        views = {"back": ("run", .30, (.95, -3.6, 1.75), (.12, 0, 1.0), 50), "front": ("idle", 0, (1.5, 3.2, 1.5), (0, 0, 1.05), 50),
                 "side": ("run", .05, (4.2, .3, 1.2), (0, .1, 1.05), 50), "rear": ("idle", 0, (-.9, -3.5, 1.8), (0, 0, 1.05), 50)}
        for name, (action, share, eye, spot, lens) in views.items():
            kit.show(armature, action, share)
            hold(armature, blade, plate)
            kit.picture(str(look / f"hero_{name}.jpg"), eye, spot, lens, (560, 620), 12)
