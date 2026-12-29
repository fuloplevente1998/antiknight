"""Rigged heavy guard for stage one, v2. Original design.

One skinned body mesh, one sword under WeaponPivot. Every bone points along +Y
with no roll, so pose rotations read in world axes: +X swings a limb forward
and leans the torso back. The bind pose is already the combat stance.
"""
import math

import bpy
import numpy as np
from mathutils import Euler, Matrix, Quaternion, Vector

from stage1_v2_atlas import GUARD
from stage1_v2_mesh import Builder, atlas_material, lin, mul

V = Vector
SHOULDER = {1: V((.312, 0, 1.285)), -1: V((-.312, .02, 1.285))}
ELBOW = {1: V((.420, -.085, 1.03)), -1: V((-.435, .0, 1.00))}
HAND = {1: V((.400, .175, 1.02)), -1: V((-.455, .235, .93))}
HIP = {1: V((.118, -.01, .85)), -1: V((-.118, .01, .85))}
KNEE = {1: V((.170, .055, .47)), -1: V((-.170, .165, .47))}
ANKLE = {1: V((.225, -.130, .105)), -1: V((-.215, .080, .105))}
SHIELD_AT, SHIELD_YAW = V((-.500, .310, .865)), math.radians(35)
SWORD_DIR = V((.10, .76, .64)).normalized()
SIDE = {1: "r", -1: "l"}
BODY = (.62, .70, .77)                                              # darker blue steel than the helmet
HELM = (.89, .93, .95)
EDGE, SEAM = 1.32, .42                                              # worn plate edge, shadow line under a plate


def aim(at, direction, side=(1, 0, 0)):
    """Frame whose z follows direction and whose x stays close to side."""
    z = V(direction).normalized()
    x = (V(side) - z * z.dot(V(side))).normalized()
    m = Matrix((x, z.cross(x), z)).transposed().to_4x4()
    m.translation = V(at)
    return m


def cloth_weights(b, start):
    """Skirts follow the thighs a little so that strides do not poke through."""
    for i in range(start, len(b.v)):
        p = b.v[i]
        w = min(1, max(0, (.88 - p.z) / .34)) * .62
        r = min(1, max(0, .5 + p.x / .16))
        b.b[i] = [("hips", 1 - w), ("thigh_r", w * r), ("thigh_l", w * (1 - r))]


def body():
    b = Builder(GUARD)
    px = 330
    steel = dict(region="steel", px=px)
    gold = dict(region="gold", px=px)
    # Cuirass with a slight belly ridge, gorget and gold neck line.
    ridge = lambda q: V((q.x, q.y + (.030 if q.y > 0 else -.020) * max(0, 1 - abs(q.x) / .085) * min(1, max(0, (1.36 - q.z) / .1)), q.z))
    b.loft([(.875, .205, .150, 0, 0, .72), (.955, .226, .167, 0, .002, EDGE), (.963, .216, .157, 0, .002, SEAM),
            (1.045, .250, .182, 0, .008, EDGE), (1.053, .238, .170, 0, .008, SEAM), (1.17, .268, .188, 0, .012),
            (1.28, .245, .165, 0, .006), (1.345, .165, .130), (1.37, .125, .115, 0, 0, .7)], 16, None, tint=BODY,
           power=2.35, bone="torso", cap=(False, False), warp=ridge, seed=1, **steel)
    b.loft([(1.325, .150, .138, 0, 0, .8), (1.345, .162, .148), (1.366, .150, .138)], 14, None, bone="torso",
           cap=(False, False), seed=2, **gold)
    b.loft([(1.355, .135, .128, 0, 0, .8), (1.435, .118, .118, 0, 0, .55)], 12, None, bone="torso", tint=BODY, cap=(False, False), seed=3, **steel)
    def keel(u, v):                                                     # crisp centre edge on the chest
        z = 1.315 - .255 * v
        y = np.interp(z, (1.053, 1.17, 1.28, 1.345), (.178, .200, .171, .130)) + .030 * min(1, (1.36 - z) / .1)
        return -(u - .5) * .040, y - .004 + .022 * (1 - abs(2 * u - 1)), z
    b.sheet(keel, 2, 4, "steel", bone="torso", tint=(.86, .92, .97))
    for s in (-1, 1):                                                   # gold edge of the arm holes
        for front in (1, -1):
            def rim(u, v, s=s, front=front):
                z = 1.325 - .215 * v
                rx, ry = np.interp(z, (1.17, 1.28, 1.345), (.268, .245, .165)), np.interp(z, (1.17, 1.28, 1.345), (.188, .165, .130))
                a = math.radians(48 - 14 * v) + (u - .5) * .10 * front * s
                ca, sa = math.cos(a), math.sin(a)
                k = (ca ** 2.35 + sa ** 2.35) ** (-1 / 2.35)
                return s * (rx * k * ca + .006), front * (ry * k * sa + .006) + .011, z
            b.sheet(rim, 1, 3, "gold", bone="torso", tint=(1, 1, 1), flip=s * front > 0)
    for s in (-1, 1):                                                   # shoulder straps
        b.beam((.045, .20, .014), (s * .165, .035, 1.338), Matrix.Rotation(s * .42, 3, "Y"), .005, "leather",
               (.9, .85, .8), 1, "D", px=px, bone="torso")
    # Mail skirt, belt and the four tabard panels.
    n = len(b.v)
    b.loft([(.615, .238, .205, 0, 0, .50), (.70, .232, .198, 0, 0, .72), (.80, .218, .180, 0, 0, .86), (.90, .205, .158, 0, 0, .80)], 14, None,
           region="mail", px=300, bone="hips", cap=(False, False), seed=4)
    for ang, span, drop in ((90, 78, .40), (270, 78, .40), (0, 62, .33), (180, 62, .33)):
        def panel(u, v, ang=ang, span=span, drop=drop):
            a = math.radians(ang + (u - .5) * span * (1 + .10 * v))
            fold = .009 * v * math.cos((u - .5) * 4 * math.pi)
            rx, ry = .219 + .048 * v + fold, .172 + .066 * v + fold
            low = .035 * (1 - abs(2 * u - 1)) * v
            return rx * math.cos(a), ry * math.sin(a), .905 - (drop + low) * v
        b.sheet(panel, 6, 3, "cloth", shade=lambda u, v: .74 + .26 * min(1, v * 3) + .10 * v * math.cos((u - .5) * 4 * math.pi))
    cloth_weights(b, n)
    b.loft([(.868, .222, .174, 0, 0, .8), (.876, .233, .185), (.918, .230, .181), (.926, .218, .170, 0, 0, .8)], 14, None,
           region="leather", px=px, bone="hips", cap=(False, False), seed=5)
    b.beam((.085, .022, .066), (0, .187, .897), None, .008, "gold", px=px, bone="hips", skip="B")
    b.beam((.044, .010, .030), (0, .199, .897), None, .004, "leather", (.45, .4, .4), px=px, bone="hips", skip="B")
    b.beam((.075, .065, .095), (.215, -.055, .845), None, .016, "leather", (.92, .85, .8), px=px, bone="hips")
    helmet(b, px)
    for s in (-1, 1):
        arm(b, s, px)
        leg(b, s, px)
    shield(b, px)
    return b


def helmet(b, px):
    kw = dict(region="steel", tint=HELM, px=px, bone="head", cap=(False, False))
    b.loft([(1.402, .114, .130, 0, .004, .55), (1.412, .127, .147, 0, .004, .9), (1.48, .130, .152, 0, .004), (1.60, .134, .154, 0, .002), (1.675, .127, .146),
            (1.728, .103, .118), (1.762, .066, .075), (1.778, .002, .002)], 16, None, seed=11, **kw)
    # Face plate with a soft keel; the eye slit is the gap above it.
    keel = lambda q: V((q.x, q.y + .040 * max(0, 1 - abs(q.x) / .10), q.z))
    front = (math.radians(12), math.radians(168))
    b.loft([(1.408, .130, .150, 0, .006, .75), (1.418, .139, .162, 0, .006), (1.545, .143, .165, 0, .006, 1.0), (1.553, .134, .156, 0, .006, .8)], 12, None,
           arc=front, warp=keel, seed=12, **kw)
    b.loft([(1.548, .1385, .1605, 0, .004), (1.592, .1385, .1605, 0, .004)], 12, None, region="leather", tint=(.05, .045, .05), px=px, bone="head",
           arc=front, cap=(False, False), warp=lambda q: V((q.x, q.y + .024 * max(0, 1 - abs(q.x) / .10), q.z)), seed=13)
    b.loft([(1.586, .136, .157, 0, .004, .8), (1.592, .146, .168, 0, .004), (1.622, .145, .166, 0, .004), (1.629, .134, .154, 0, .002, .8)], 16, None,
           region="gold", px=px, bone="head", cap=(False, False), seed=14, warp=keel)
    b.beam((.022, .016, .150), (0, .210, 1.480), None, .006, "gold", px=px, bone="head", grain=2, skip="B")
    for s in (-1, 1):                                                   # breathing slots
        for k in range(3):
            a = math.radians(90 - s * (22 + 15 * k))
            at = V((.1425 * math.cos(a), .006 + .1645 * math.sin(a) + .040 * max(0, 1 - abs(.1425 * math.cos(a)) / .10), 1.480))
            yaw = Matrix.Rotation(a - math.pi / 2, 3, "Z")
            q = [b.vert(at + yaw @ V((x, .0022, z)), yaw @ V((0, 1, 0)), b.tex("leather", 60, 60), lin((.05, .045, .05)), "head")
                 for x, z in ((-.0055, -.045), (.0055, -.045), (.0055, .045), (-.0055, .045))]
            b.face(q)
    # Low steel comb from brow to nape.
    rows = []
    for k in range(9):
        a = math.radians(32 + 116 * k / 8)
        inner = V((0, .130 * math.cos(a), 1.632 + .138 * math.sin(a)))
        outer = V((0, .160 * math.cos(a), 1.632 + .168 * math.sin(a)))
        uv = lambda d: b.tex("steel", 40 + 14 * k, 200 + d)
        c = lin((.95, .95, 1))
        rows.append([b.vert(p + V((x, 0, 0)), nn, uv(d), c, "head") for p, x, nn, d in (
            (inner, -.011, (-1, 0, .1), 0), (outer, -.007, (-1, 0, .6), 9), (outer, .007, (1, 0, .6), 12), (inner, .011, (1, 0, .1), 21))])
    for p, q in zip(rows, rows[1:]):
        for j in range(3):
            b.face([p[j], p[j + 1], q[j + 1], q[j]])


def arm(b, s, px):
    up, low = "arm_" + SIDE[s], "fore_" + SIDE[s]
    S, E, H = SHOULDER[s], ELBOW[s], HAND[s]
    L = (E - S).length
    b.loft([(0, .070, .074, 0, 0, .7), (L * .6, .064, .068, 0, 0, .85), (L, .056, .060, 0, 0, .7)], 9, aim(S, E - S), "mail", px=300, bone=up,
           cap=(False, False), seed=20 + s)
    # Pauldron of three stepped plates on its own bone, gold on the lowest rim.
    pad = "pad_" + SIDE[s]
    f = aim(S + V((s * .004, 0, -.012)), V((s * .62, 0, .78)), (0, 1, 0))
    b.loft([(-.050, .166, .150, 0, 0, SEAM), (-.044, .180, .164, 0, 0, EDGE), (.022, .163, .150), (.078, .104, .096), (.104, .002, .002)], 12, f, "steel", BODY, px=px,
           bone=pad, cap=(False, False), seed=30 + s)
    # The lower plates hang out and down from the shoulder, tucked 3 cm under the one above.
    g = aim(S + V((s * .040, -.006, -.082)), V((s * .50, 0, .87)), (0, 1, 0))
    b.loft([(-.060, .164, .148, 0, 0, SEAM), (-.054, .176, .160, 0, 0, EDGE), (.012, .168, .152, 0, 0, SEAM), (.068, .140, .126, 0, 0, SEAM)], 12, g, "steel", BODY, px=px,
           bone=pad, cap=(False, False), seed=34 + s)
    g = aim(S + V((s * .062, -.012, -.142)), V((s * .42, 0, .91)), (0, 1, 0))
    b.loft([(-.066, .144, .132, 0, 0, .7), (-.060, .160, .146), (-.040, .162, .148, 0, 0, .95)], 12, g, "gold", px=px, bone=pad, cap=(False, False), seed=32 + s)
    b.loft([(-.040, .160, .146), (.008, .156, .142, 0, 0, SEAM), (.062, .134, .122, 0, 0, SEAM)], 12, g, "steel", BODY, px=px, bone=pad, cap=(False, False), seed=38 + s)
    # Elbow cop, vambrace, gauntlet.
    c = aim(E, (E - S).normalized() - (H - E).normalized(), (1, 0, 0))
    b.loft([(-.045, .066, .066, 0, 0, .7), (.0, .072, .072), (.045, .045, .045), (.062, .002, .002)], 8, c, "steel", BODY, px=px, bone=low, cap=(False, False), seed=36 + s)
    L = (H - E).length
    v = aim(E, H - E)
    b.loft([(.02, .058, .056, 0, 0, .75), (.09, .070, .066), (L - .055, .054, .052), (L - .05, .068, .064), (L - .025, .071, .067), (L - .02, .046, .044, 0, 0, .6)],
           9, v, "steel", BODY, px=px, bone=low, cap=(False, False), seed=38 + s)
    hand = "hand_r" if s > 0 else low
    grip = aim(H, SWORD_DIR, (0, -.6, .8)) if s > 0 else v
    m, r = grip.translation, grip.to_3x3()
    glove = (.82, .76, .74)
    b.beam((.092, .078, .098), m, r, .018, "leather", glove, px=px, bone=hand)                # block fist, plate and thumb
    b.beam((.070, .020, .080), m + r @ V((0, .044 * s, 0)), r, .007, "steel", BODY, px=px, bone=hand, skip="F" if s < 0 else "B")
    b.beam((.040, .044, .074), m + r @ V((-.062 * s, .016 * s, .014)), r @ Matrix.Rotation(s * .3, 3, "Y"), .012, "leather", (.70, .62, .58), 2, "R" if s > 0 else "L", px=px, bone=hand)


def leg(b, s, px):
    up, low, foot = ("%s_%s" % (k, SIDE[s]) for k in ("thigh", "shin", "foot"))
    A, K, F = HIP[s], KNEE[s], ANKLE[s]
    L = (K - A).length
    b.loft([(.02, .096, .100, 0, 0, .5), (L * .45, .100, .104, 0, 0, .8), (L * .8, .092, .096), (L, .078, .080, 0, 0, .7)], 9, aim(A, K - A), "steel", BODY, px=px, bone=up,
           cap=(False, False), seed=50 + s)
    # Flat knee plate with a centre edge over a darker steel strap.
    out = ((K - A).normalized() - (F - K).normalized() + V((0, .9, 0))).normalized()
    fold = lambda q: V((q.x, q.y, q.z + .030 * max(0, 1 - abs(q.x) / .085) * (q.z > .02)))
    b.loft([(.030, .092, .112, 0, 0, SEAM), (.040, .100, .122, 0, 0, EDGE), (.066, .074, .094), (.078, .002, .002)], 8, aim(K, out), "steel", (.72, .80, .88), px=px, bone=low,
           cap=(False, False), warp=fold, seed=52 + s)
    b.loft([(-.036, .092, .094, 0, 0, .8), (-.030, .102, .106), (.024, .104, .116), (.034, .090, .108, 0, 0, .7)], 8, aim(K, out), "steel", mul(BODY, .72), px=px, bone=low,
           cap=(False, False), seed=54 + s)
    L = (F - K).length
    b.loft([(.01, .080, .084, 0, 0, .75), (.10, .097, .102, 0, .006), (.19, .092, .098, 0, .004), (L - .05, .072, .076), (L - .035, .083, .087), (L + .005, .088, .094, 0, 0, .8)],
           9, aim(K, F - K), "steel", BODY, px=px, bone=low, cap=(False, False), seed=56 + s)
    # Pointed sabaton, sole flat on the ground.
    toe = V((s * .16, 1, 0)).normalized()
    f = aim((F.x, F.y - .085 * 1, 0), toe, V((0, 0, 1)).cross(toe))
    flat = lambda q: V((q.x, max(0, q.y), q.z))
    b.loft([(-.015, .054, .070, 0, .045, .8), (.015, .070, .088, 0, .045), (.10, .076, .080, 0, .045), (.18, .079, .056, 0, .032), (.245, .070, .044, 0, .026), (.275, .042, .026, 0, .024, .9)],
           9, f, "steel", BODY, px, 2.4, bone=foot, cap=(True, True), warp=flat, seed=58 + s)


def shield(b, px):
    """Curved heater shield with a raised gold rim and the lily on the face."""
    W, HH = .62, .95
    n = V((-math.sin(SHIELD_YAW), math.cos(SHIELD_YAW), 0))
    tilt = Matrix.Rotation(math.radians(5), 3, n.cross(V((0, 0, 1))))
    n, up = tilt @ n, tilt @ V((0, 0, 1))
    right = up.cross(n)
    half = lambda v: 1.0 if v < .40 else max(0, 1 - ((v - .40) / .60) ** 2.0) ** .80
    bow = lambda x: -.075 * (2 * x / W) ** 2
    crown = lambda x: .020 * (1 - (2 * x / W) ** 2)
    place = lambda x, y, d: SHIELD_AT + right * x + up * (y + crown(x) * (y > 0) * y / (HH / 2)) + n * (bow(x) + d)

    def face(u, v, d):
        return place((u - .5) * W * half(v), HH * (.5 - v), d)
    turned = Matrix((right, n, up)).transposed()
    for x in (-.135, .075):                                            # arm straps on the back
        b.beam((.045, .014, .30), place(x, .06, -.052), turned, .005, "leather", (.62, .52, .48), 2, "F", px=px, bone="shield")
    for d, flip, region in ((.004, False, "shield"), (-.012, True, "leather")):
        k = len(b.v)
        b.sheet(lambda u, v: face(u, min(v, .995), d), 8, 9, region, flip=flip, bone="shield", tint=(1, 1, 1) if not flip else (.8, .74, .7))
        for i in range(k, len(b.v)):                  # planar mapping keeps the lily in shape
            q = b.v[i] - SHIELD_AT
            r = b.regions[region]
            b.uv[i] = b.tex(region, (.5 + q.dot(right) / W) * (r[2] - r[0]), (.5 - q.dot(up) / HH) * (r[3] - r[1]))
    vs = [0, .2, .40, .52, .64, .75, .85, .93, .985]
    line = [(-W / 2 * half(v), HH * (.5 - v)) for v in vs] + [(0, -HH / 2 - .004)] + \
           [(W / 2 * half(v), HH * (.5 - v)) for v in reversed(vs)] + [(W * t, HH / 2) for t in (.25, 0, -.25)]
    m, rows = len(line), []
    for i, (x, y) in enumerate(line):
        a, c = V((*line[i - 1], 0)), V((*line[(i + 1) % m], 0))
        t0, t1 = (V((x, y, 0)) - a).normalized(), (c - V((x, y, 0))).normalized()
        nrm = V((-(t0 + t1).y, (t0 + t1).x, 0)).normalized()                  # towards the middle
        cosine = max(.55, nrm.dot(V((-t0.y, t0.x, 0))))
        wide = .040 / cosine
        o3 = -(right * nrm.x + up * nrm.y)
        row = []
        for inset, d, nn, sh in ((wide, .004, n - o3 * .8, .72), (wide * .78, .016, n - o3 * .3, 1), (wide * .15, .016, n + o3 * .5, 1),
                                 (0, .004, o3, .95), (wide * .1, -.014, o3 - n, .7)):
            qx, qy = x + nrm.x * inset, y + nrm.y * inset
            row.append(b.vert(place(qx, qy, d), nn, b.tex("gold", 20 + (x + .4) * 200, 20 + inset * 900 + 40 * abs(y)), lin(mul((1, 1, 1), sh)), "shield"))
        rows.append(row)
    for i in range(m):
        p, q = rows[i], rows[(i + 1) % m]
        for j in range(4):
            b.face([p[j], p[j + 1], q[j + 1], q[j]])


def sword():
    b = Builder(GUARD)
    px = 330
    b.loft([(.055, .036, .0105, 0, 0, .8), (.10, .036, .0105), (.62, .031, .0090), (.79, .024, .0070), (.865, .001, .001)], 8, None, "steel", (1, 1, 1), px, 1.35, seed=70,
           cap=(False, False))
    b.beam((.23, .030, .032), (0, 0, .045), None, .010, "gold", px=px)
    for s in (-1, 1):
        b.beam((.034, .036, .046), (s * .112, 0, .049), None, .012, "gold", px=px)
    b.loft([(-.115, .017, .014), (-.04, .0185, .016), (.035, .017, .014)], 8, None, "leather", (.62, .55, .55), px, seed=71, cap=(False, False))
    b.loft([(-.165, .004, .004), (-.158, .022, .018), (-.138, .030, .024), (-.118, .020, .017), (-.112, .012, .010)], 8, None, "gold", px=px, seed=72)
    return b


BONES = [("root", None, V((0, 0, 0))), ("hips", "root", V((0, 0, .90))), ("torso", "hips", V((0, 0, .93))), ("head", "torso", V((0, 0, 1.39)))]
for _s in (1, -1):
    _k = SIDE[_s]
    BONES += [("pad_" + _k, "torso", SHOULDER[_s]), ("arm_" + _k, "torso", SHOULDER[_s]), ("fore_" + _k, "arm_" + _k, ELBOW[_s]), ("thigh_" + _k, "hips", HIP[_s]),
              ("shin_" + _k, "thigh_" + _k, KNEE[_s]), ("foot_" + _k, "shin_" + _k, ANKLE[_s])]
BONES += [("hand_r", "fore_r", HAND[1]), ("shield", "fore_l", HAND[-1])]


def rig():
    data = bpy.data.armatures.new("GuardRig")
    arm_obj = bpy.data.objects.new("GuardRig", data)
    bpy.context.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")
    for name, parent, at in BONES:
        e = data.edit_bones.new(name)
        e.head, e.tail, e.roll = at, at + V((0, .1, 0)), 0
        if parent:
            e.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for p in arm_obj.pose.bones:
        p.rotation_mode = "XYZ"
    return arm_obj


def clip(arm_obj, name, keys):
    """keys: frame -> {bone: (rx, ry, rz) degrees or ("loc", x, y, z)}; missing = rest."""
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    arm_obj.animation_data_create().action = act
    follow = lambda r: tuple(math.degrees(x) for x in Quaternion().slerp(turn(r).to_quaternion(), .42).to_euler("XYZ"))
    keys = {f: {**p, **{"pad_" + k: follow(p.get("arm_" + k, (0, 0, 0))) for k in "rl"}} for f, p in keys.items()}
    used = {(k.rstrip("+"), k.endswith("+")) for pose in keys.values() for k in pose}
    for frame, pose in keys.items():
        for bone, is_loc in used:
            p = arm_obj.pose.bones[bone]
            value = pose.get(bone + ("+" if is_loc else ""), (0, 0, 0))
            if is_loc:
                p.location = value
                p.keyframe_insert("location", frame=frame)
            else:
                p.rotation_euler = [math.radians(a) for a in value]
                p.keyframe_insert("rotation_euler", frame=frame)
    for p in arm_obj.pose.bones:
        p.location, p.rotation_euler = (0, 0, 0), (0, 0, 0)
    arm_obj.animation_data.action = None


STANCE = {"torso": (-7, 0, 0), "head": (6, 0, 0)}


def turn(r):
    return Euler([math.radians(a) for a in r], "XYZ").to_matrix().to_4x4()


def place(pose, bone):
    """World matrix of a bone in a pose; rest matrices are pure translations."""
    name, parent, at = next(b for b in BONES if b[0] == bone)
    base = place(pose, parent) @ Matrix.Translation(at - next(b[2] for b in BONES if b[0] == parent)) if parent else Matrix.Translation(at)
    return base @ Matrix.Translation(V(pose.get(bone + "+", (0, 0, 0)))) @ turn(pose.get(bone, (0, 0, 0)))


def reach(pose, hand, direction):
    """Solve the sword arm: grip at hand (metres), blade along direction."""
    want = V(direction).normalized()

    def full(p):
        return {**pose, "arm_r": p[:3], "fore_r": (p[3], 0, 0), "hand_r": (p[4], 0, p[5])}

    def error(p):
        m = place(full(p), "hand_r")
        return np.array([*(8 * (m.translation - V(hand))), *(3 * (m.to_3x3() @ SWORD_DIR - want)), *(p * .0015)])
    p = np.array([60.0, 0, 0, 10, 0, 0])
    for _ in range(60):
        e = error(p)
        jac = np.array([(error(p + .5 * d) - e) / .5 for d in np.eye(6)]).T
        p = p + np.clip(np.linalg.lstsq(jac, -e, rcond=None)[0], -12, 12)
    return {k: tuple(float(x) for x in v) if isinstance(v, np.ndarray) else v for k, v in full(p).items()}


def plant(pose, r=(0, 0, 0), l=(0, 0, 0)):
    """Two-bone leg solve: foot offset from the stance (forward, up) and pitch."""
    _, hy, hz = pose.get("hips+", (0, 0, 0))
    out = dict(pose)
    for s, (dy, dz, pitch) in ((1, r), (-1, l)):
        A, K, F = (V((p.y, p.z)) for p in (HIP[s], KNEE[s], ANKLE[s]))
        goal = F + V((dy - hy, dz - hz)) - A
        a, c = (K - A).length, (F - K).length
        d = min(goal.length, (a + c) * .998)
        ang = lambda q: math.atan2(q.x, -q.y)                        # 0 = straight down, + = forward
        lead = math.acos((a * a + d * d - c * c) / (2 * a * d))
        thigh = ang(goal) + lead
        knee = V((math.sin(thigh), -math.cos(thigh))) * a
        shin = ang(goal.normalized() * d - knee)
        t, k = math.degrees(thigh - ang(K - A)), math.degrees(shin - ang(F - K))
        out["thigh_" + SIDE[s]], out["shin_" + SIDE[s]], out["foot_" + SIDE[s]] = (t, 0, 0), (k - t, 0, 0), (pitch - k, 0, 0)
    return out


def animate(a):
    """A key named "bone+" moves the bone in metres; "bone" turns it in degrees."""
    rest = plant(STANCE)
    idle = {}
    for i in range(0, 61, 10):
        t, c = math.sin(2 * math.pi * i / 60), math.cos(2 * math.pi * i / 60)
        idle[i] = plant({"torso": (-7 + 1.6 * t, 0, 0), "head": (6 - 1.3 * t, 0, 3 * c), "arm_r": (2.5 * t, 0, 0), "fore_r": (2 * c, 0, 0),
                         "arm_l": (1.8 * t, 0, 0), "hips+": (0, 0, -.006 - .006 * t)})
    clip(a, "idle", idle)
    walk = {}
    middle = (ANKLE[1].y + ANKLE[-1].y) / 2
    for i in range(0, 25, 2):
        f = i / 24
        w = 2 * math.pi * f

        def step(phase, s):
            u = (f + phase) % 1
            home = middle - ANKLE[s].y
            if u < .5:                                                # on the ground, moving back evenly
                return home + .25 - .50 * u * 2, 0, 0
            q = (u - .5) * 2
            return home - .25 + .50 * (.5 - .5 * math.cos(math.pi * q)), .115 * math.sin(math.pi * q), -26 * math.sin(math.pi * q) * (1 - q) + 12 * q * math.sin(math.pi * q)
        sway = math.cos(w)
        walk[i] = plant({"hips+": (.012 * math.sin(w), 0, -.030 - .016 * math.cos(2 * w)), "torso": (-9, 2.5 * math.sin(w), 11 * sway),
                         "head": (8, -2 * math.sin(w), -9 * sway), "arm_r": (-15 * sway, 0, 0), "fore_r": (7 * sway, 0, 0), "arm_l": (7 * sway, 0, 0)},
                        step(0, 1), step(.5, -1))
    clip(a, "walk", walk)
    up = {"torso": (4, 0, -24), "head": (-2, 0, 20), "arm_l": (12, 0, -6), "hips+": (0, -.05, -.02)}
    cut = {"torso": (-20, 0, 24), "head": (14, 0, -20), "arm_l": (-6, 0, 14), "hips+": (0, .15, -.075)}
    far = {**cut, "torso": (-22, 0, 28)}
    lunge = dict(l=(.24, 0, 0), r=(0, .043, -14))
    clip(a, "attack", {
        0: rest,
        5: plant(reach(up, (.50, -.26, 1.63), (.12, -.62, .78))),
        7: plant(reach({**up, "torso": (0, 0, -14), "hips+": (0, .02, -.03)}, (.49, -.06, 1.74), (.10, -.35, .93)), l=(.12, .05, 6)),
        10: plant(reach(cut, (.20, .66, 1.16), (-.05, .97, -.10)), **lunge),
        12: plant(reach(far, (.12, .66, 1.00), (-.12, .92, -.34)), **lunge),
        18: rest})
    clip(a, "hit", {
        0: rest,
        3: plant({"torso": (20, 0, 16), "head": (16, 0, -10), "arm_r": (-24, 14, 0), "arm_l": (8, 0, 46), "fore_l": (0, 0, 22), "hips+": (0, -.10, -.045)}, r=(-.18, 0, 0)),
        6: plant({"torso": (11, 0, 9), "head": (6, 0, -6), "arm_r": (-10, 6, 0), "arm_l": (5, 0, 26), "fore_l": (0, 0, 12), "hips+": (0, -.08, -.035)}, r=(-.18, 0, 0)),
        9: plant({"torso": (0, 0, 3), "head": (3, 0, -2), "arm_l": (2, 0, 8), "hips+": (0, -.03, -.015)}, r=(-.08, .035, 0)),
        12: rest})
    clip(a, "death", {
        0: rest,
        5: plant({"torso": (14, 0, 10), "head": (14, 0, 0), "arm_r": (24, 0, 0), "arm_l": (8, 0, 24), "hips+": (0, -.08, -.07)}, r=(-.12, 0, 0)),
        12: {"root+": (0, -.05, .072), "root": (40, 0, 0), "torso": (6, 0, 6), "head": (-10, 0, 0), "arm_r": (40, 0, 0), "hand_r": (10, 0, 0), "arm_l": (10, 0, 20),
             "hips+": (0, -.03, -.06), "thigh_r": (26, 0, 0), "shin_r": (-34, 0, 0), "thigh_l": (14, 0, 0), "shin_l": (-14, 0, 0)},
        20: {"root+": (0, -.10, .235), "root": (90, 0, 0), "torso": (-2, 0, 0), "head": (-12, 0, 0), "arm_r": (30, 0, 0), "hand_r": (24, 0, 0), "arm_l": (4, 0, 10),
             "thigh_r": (18, 0, 0), "shin_r": (-26, 0, 0), "thigh_l": (4, 0, 0), "shin_l": (0, 0, 0)},
        23: {"root+": (0, -.10, .255), "root": (87, 0, 0), "head": (-5, 0, 0), "arm_r": (22, 0, 0), "hand_r": (24, 0, 0), "arm_l": (2, 0, 8), "thigh_r": (16, 0, 0), "shin_r": (-24, 0, 0)},
        30: {"root+": (0, -.10, .235), "root": (90, 0, 0), "head": (0, 0, 14), "arm_r": (14, 0, 0), "hand_r": (26, 0, 0), "arm_l": (0, 0, 8), "thigh_r": (14, 0, 0), "shin_r": (-22, 0, 0)}})


def build_guard(paths):
    bpy.context.scene.render.fps = 30
    mat = atlas_material("Guard", paths)
    a = rig()
    chest = body().build("Chest", [mat], a)
    chest.modifiers.new("Armature", "ARMATURE").object = a

    def hang(name, bone, matrix):
        o = bpy.data.objects.new(name, None)
        bpy.context.collection.objects.link(o)
        o.parent, o.parent_type, o.parent_bone = a, "BONE", bone
        bpy.context.view_layer.update()
        o.matrix_world = matrix
        return o
    hang("LegLeft", "thigh_l", Matrix.Translation(HIP[-1]))
    hang("LegRight", "thigh_r", Matrix.Translation(HIP[1]))
    pivot = hang("WeaponPivot", "hand_r", aim(HAND[1], SWORD_DIR, (0, -.6, .8)))
    blade = sword().build("Sword", [mat], pivot)
    animate(a)
    return [chest, blade]
