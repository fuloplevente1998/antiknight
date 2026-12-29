"""Stage-one v2 sample kit: terraces, ramp, jump block, banner, crate, guard.

Usage (Blender, or the bpy Python module):
    blender -b --python tools/blender/generate_stage1_v2.py -- \
        --output assets/models --source build/blender [--only stage1_crate_v2,...]

Original artwork, painted and modelled entirely by this script. Every asset
faces glTF -Z and stands on y = 0; terrain runs along local X, forward = -X.
The seven kit pieces share one atlas, so their GLBs carry no images: Godot
binds assets/materials/stage1_v2_*.tres through the .import files.
"""
import argparse
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from stage1_v2_atlas import GUARD, KIT, lily_parts, paint_guard, paint_kit  # noqa: E402
from stage1_v2_mesh import JOINT, PX, Builder, atlas_material, lin, mul     # noqa: E402

H, DEPTH, RISE = 3.12, 5.2, .733
COPE = .42                                      # height of the cap stones
OVER = .09                                      # cap stones stand proud of the wall
# Courses below the cap stones, top down: z0, z1, kind. B stones cross module seams.
ROWS = [(2.28, 2.70, "B"), (1.66, 2.28, "A"), (1.24, 1.66, "B"), (.62, 1.24, "A"), (0, .62, "B")]
LIMITS = {"stage1_terrace_straight": 2500, "stage1_terrace_fill": 900, "stage1_terrace_end": 1200,
          "stage1_terrace_ramp": 2500, "stage1_jump_block": 1000, "stage1_banner_v2": 2000,
          "stage1_crate_v2": 1200, "enemy_guard_v2": 4000}
SIZES = {"stage1_terrace_straight": (4, 3.12, 5.2), "stage1_terrace_fill": (1, 3.12, 5.2),
         "stage1_terrace_end": (1, 3.12, 5.2), "stage1_terrace_ramp": (4, 3.85, 5.2),
         "stage1_jump_block": (2, 1.2, 4.8), "stage1_banner_v2": (1.2, 4.2, .32),
         "stage1_crate_v2": (1.1, 1.0, 1.2), "enemy_guard_v2": (None, 1.8, None)}


UNDER = (.46, .36, .30)                         # shaded underside of the cap stones
_mirror = {}


def tint(rng, base=.93, spread=.075):
    """One stone's own shade: brightness first, then a slight warm or grey drift.
    Every second stone mirrors the one before, so all modules average the same."""
    last = _mirror.pop(id(rng), None)
    e, w = last or (rng.uniform(-1, 1), rng.uniform(-1, 1))
    if last is None:
        _mirror[id(rng)] = (-e, -w)
    k = base + spread * e
    return min(1, k * (1 + .010 * w)), min(1, k * (1 - .006 * w)), min(1, k * (1 - .028 * w))


class Masonry(Builder):
    """Walls of rounded ashlar. A face maps (s, z, d) to space, s running to
    the viewer's right and d outwards."""

    def __init__(self, half_len, half_dep, seed, shade_h=H):
        super().__init__(KIT)
        self.rng = np.random.default_rng(seed)
        self.shade_h = shade_h
        E, W = half_len, half_dep
        self.faces = {
            "front": (lambda s, z, d: (-s, W + d, z), (0, 1, 0), (-1, 0, 0)),
            "back": (lambda s, z, d: (s, -W - d, z), (0, -1, 0), (1, 0, 0)),
            "neg": (lambda s, z, d: (-E - d, -s, z), (-1, 0, 0), (0, -1, 0)),
            "pos": (lambda s, z, d: (E + d, s, z), (1, 0, 0), (0, 1, 0)),
        }
        self.corners = {}

    def depth_shade(self, z, top, deep=.80):
        """Darker foot, plus the contact shadow right under the cap stones."""
        k = deep + (1 - deep) * min(1, max(0, z / self.shade_h)) ** .8
        return k * (1 - .30 * max(0, 1 - max(0, top - z) / .22))

    def stone(self, face, poly, kinds, seam=None, fine=True, top=None, deep=.8, key=None,
              proud=0):
        """Rounded stone over a convex polygon (s, z), counter-clockwise from the
        bottom left; proud lifts it out of the wall. Edge kinds: j = mortar joint, o = module seam, w = corner."""
        rng = self.rng
        put, normal, right = self.faces[face]
        n = len(poly)
        P = [np.array(p, float) for p in poly]
        D = [P[(i + 1) % n] - P[i] for i in range(n)]
        D = [d / np.linalg.norm(d) for d in D]
        N = [np.array((d[1], -d[0])) for d in D]
        fixed = "o" in kinds or "w" in kinds
        fine = fine and "o" not in kinds           # both halves of a seam stone match
        push = proud if proud else 0 if fixed else -rng.uniform(0, .024)
        c = tint(np.random.default_rng(900 + int(poly[0][1] * 100)), spread=.03) if seam is not None else tint(rng)
        lo, hi = np.min(P, 0), np.max(P, 0)
        if seam is not None:                       # texture runs on into the neighbour
            r = np.random.default_rng(500 + int(poly[0][1] * 100))
            ou, ov = r.uniform(1.4, 2.4) - seam, r.uniform(0, 4 - .7) - lo[1]
        else:
            ou = rng.uniform(0, max(.01, 3.98 - (hi - lo)[0])) - lo[0]
            ov = rng.uniform(0, max(.01, 3.98 - (hi - lo)[1])) - lo[1]
        jit = rng.uniform(-.006, .006, (n, 2))
        chip = [rng.uniform(.004, .016) for _ in range(n)]
        if rng.random() < .36:                     # one knocked-off corner
            chip[rng.integers(n)] = rng.uniform(.06, .09)
        spec = [(.008, -.042, .006), (.020, -.013, .018), (.060, 0, .026)]
        if not fine:
            spec = [(.008, -.042, 0), (.044, 0, 0)]
        rings, mid = [], (lo + hi) / 2
        for ri, (inset, d, cut) in enumerate(spec):
            ins = [inset if k == "j" else (0 if k == "o" else .050) for k in kinds]
            pts = []
            for i in range(n):
                a, b = (i - 1) % n, i
                m = np.array([N[a], N[b]])
                q = np.linalg.solve(m, [N[a] @ P[i] - ins[a], N[b] @ P[i] - ins[b]])
                plain = kinds[a] == "j" and kinds[b] == "j"
                if plain and ri:
                    q = q + jit[i]
                cc = (cut + (chip[i] if ri else chip[i] * .5)) if plain and fine else 0
                for e, sg, other in (((a, -1, b), (b, 1, a)) if fine else ((b, 1, a),)):
                    src = e if kinds[e] == "j" else other
                    pts.append((q + sg * cc * D[e], N[src] * (kinds[src] == "j")))
            row = []
            for q, side in pts:
                last = ri == len(spec) - 1
                w = 0 if last else (.9 if ri == 0 else .42)
                nn = np.array(normal) * (1 - w * .55) + (np.array(right) * side[0] + np.array((0, 0, 1)) * side[1]) * w
                k = self.depth_shade(q[1], top if top is not None else self.shade_h, deep)
                col = mul(JOINT, k) if ri == 0 else mul(c, k * (1.09 if not last and fine else .97))
                uv = self.tex("stone", (q[0] + ou) * PX, (hi[1] - q[1] + .02 + (ov + lo[1])) * PX)
                row.append(self.vert(put(q[0], q[1], d + (push if ri or proud else 0)), nn, uv, lin(col)))
            rings.append(row)
        m = len(rings[0])
        for a, b in zip(rings, rings[1:]):
            for i in range(m):
                e = (i // 2 if i % 2 else None) if fine else i
                if e is not None and kinds[e] != "j":
                    continue
                self.face([a[i], a[(i + 1) % m], b[(i + 1) % m], b[i]])
        self.face(rings[-1])
        if key and "w" in kinds:
            e = kinds.index("w")
            step = 2 if fine else 1
            i0, i1 = ((e * 2 + 1) % m, (e * 2 + 2) % m) if fine else (e, (e + 1) % m)
            line = [r[i0] for r in rings] + [r[i1] for r in reversed(rings)]
            if self.v[line[0]].z > self.v[line[-1]].z:
                line.reverse()
            if key in self.corners:
                other = self.corners.pop(key)
                mine = [self.vert(self.v[i], self.n[i], self.uv[o], self.c[o]) for i, o in zip(line, other)]
                for k in range(len(line) - 1):
                    self.face([mine[k], mine[k + 1], other[k + 1], other[k]])
            else:
                self.corners[key] = line

    def course(self, face, z0, z1, cuts, ends="jj", corner=(None, None), quoin=None, **kw):
        """A row of stones between the given s positions; ends: j, o or w.
        quoin: index of a corner stone that stands 3 cm proud."""
        for i, (a, b) in enumerate(zip(cuts, cuts[1:])):
            left = ends[0] if i == 0 else "j"
            right = ends[1] if i == len(cuts) - 2 else "j"
            seam = a if left == "o" else b if right == "o" else None
            key = (corner[0] if left == "w" else corner[1] if right == "w" else None, z0)
            self.stone(face, [(a, z0), (b, z0), (b, z1), (a, z1)], ["j", right, "j", left],
                       seam=seam, key=key, proud=.03 if quoin is not None and i == quoin % (len(cuts) - 1) else 0, **kw)

    def core(self, x0, x1, half_dep, top, lift=None):
        """Mortar body behind the stones, well below any knocked-off corner."""
        z = top - .13
        ids = {}
        for x in (x0, x1):
            t = z + (lift(x) if lift else 0)
            for y in (-half_dep + .042, half_dep - .042):
                for zz in (0, t):
                    for ax, n in enumerate(((x - (x0 + x1) / 2, 0, 0), (0, y, 0), (0, 0, zz - .1))):
                        uv = self.tex("stone", 200 + 20 * x, 200 + 20 * y)
                        ids[x, y > 0, zz > 0, ax] = self.vert((x, y, zz), n, uv, lin(mul(JOINT, .9)))
        q = lambda ax, *k: self.face([ids[(*p, ax)] for p in k])
        for x in (x0, x1):
            q(0, (x, 0, 0), (x, 1, 0), (x, 1, 1), (x, 0, 1))
        for y in (0, 1):
            q(1, (x0, y, 0), (x1, y, 0), (x1, y, 1), (x0, y, 1))
        q(2, (x0, 0, 1), (x1, 0, 1), (x1, 1, 1), (x0, 1, 1))

    def cap(self, x0, x1, y0, y1, top, h=COPE, grain=0, out="", dark="", warp=None, hide=""):
        """One cap stone; out = sides that face the open air."""
        rng = self.rng
        g = .007
        dx0, dx1 = (0 if "l" in out else g), (0 if "r" in out else g)
        joint = "".join(k for k in ("LR" if grain == 0 else "BF") if k not in dark.upper())
        self.beam((x1 - x0 - dx0 - dx1, y1 - y0, h - .001), ((x0 + dx0 + x1 - dx1) / 2, (y0 + y1) / 2, top - h / 2),
                  bevel=.038, region="stone", tint=tint(rng, .95, .05), grain=grain, skip=hide, dark=dark,
                  rng=rng, jitter=.005, chip=.055, warp=warp, edge=1.0, low=.86, under=UNDER)

    def paving(self, x0, x1, y0, y1, top, nx, ny, warp=None):
        """Worn walking slabs; every second course is shifted by half a slab."""
        rng = self.rng
        xs, cell = np.linspace(x0, x1, nx + 1), (y1 - y0) / ny
        if nx > 1:
            xs[1:-1] += rng.uniform(-.10, .10, nx - 1)
        for i in range(nx):
            inner = np.arange(1, ny) * cell if i % 2 == 0 else (np.arange(ny) + .5) * cell
            ys = [y0, *(y0 + inner + rng.uniform(-.10, .10, len(inner))), y1]
            for a, b in zip(ys, ys[1:]):
                size = (xs[i + 1] - xs[i] - .014, b - a - .014, .07)
                self.beam(size, ((xs[i] + xs[i + 1]) / 2, (a + b) / 2, top - .035 - rng.uniform(0, .010)), bevel=.022,
                          region="paving", tint=tint(rng, .94, .055), skip="D", dark="LRBF", rng=rng, warp=warp)


def facade(m, face, half, a_cuts, b_cuts, ends="oo", corner=(None, None), rows=ROWS, fine=True):
    """Courses of one long side; B stones run over the module seams."""
    for k, (z0, z1, kind) in enumerate(rows):
        e = list(ends)
        if kind == "A":
            e = ["j" if x == "o" else x for x in e]
        cuts = [-half, *[c + m.rng.uniform(-.05, .05) for c in (a_cuts if kind == "A" else b_cuts)], half]
        m.course(face, z0, z1, cuts, "".join(e), corner, top=H - COPE, fine=fine)


def cap_row(m, half, cuts, side, warp=None, wide=(.46, .62)):
    """Cap stones along the front (+1) or back (-1) edge."""
    xs = [-half, *cuts, half]
    for a, b in zip(xs, xs[1:]):
        lo, hi = DEPTH / 2 - .54, DEPTH / 2
        y = (lo, hi) if side > 0 else (-hi, -lo)
        m.cap(a, b, *y, H, dark="LR" + ("B" if side > 0 else "F"), warp=warp)


def terrace_straight():
    m = Masonry(2, DEPTH / 2 - OVER, 11)
    m.core(-2, 2, DEPTH / 2 - OVER, H)
    for face in ("front", "back"):
        facade(m, face, 2, (-.70, .45), (-1.35, -.10, 1.25))
    cap_row(m, 2, (-.75, .42), 1)
    cap_row(m, 2, (-.42, .85), -1)
    m.paving(-2, 2, -DEPTH / 2 + .545, DEPTH / 2 - .545, H, 4, 4)
    return m


def terrace_fill():
    m = Masonry(.5, DEPTH / 2 - OVER, 23)
    m.core(-.5, .5, DEPTH / 2 - OVER, H)
    for face in ("front", "back"):
        facade(m, face, .5, (), (-.05,))
        cap_row(m, .5, (), 1 if face == "front" else -1)
    m.paving(-.5, .5, -DEPTH / 2 + .545, DEPTH / 2 - .545, H, 1, 4)
    return m


def terrace_end():
    """Closed towards local -X, which is forward along the track."""
    half, dep = .5, DEPTH / 2 - OVER
    m = Masonry(half - OVER, dep, 37)
    m.core(-half + OVER + .042, half, dep, H)
    e = half - OVER
    for k, (z0, z1, kind) in enumerate(ROWS):
        A = kind == "A"
        kw = dict(top=H - COPE, fine=False)
        inner = [] if A else [.10]
        m.course("front", z0, z1, [-half, *inner, e], "jw" if A else "ow", (None, "fn"), **kw)
        m.course("back", z0, z1, [-e, *[-c for c in inner], half], "wj" if A else "wo", ("bn", None), **kw)
        r = m.rng.uniform(-.08, .08, 3)
        cuts = [-dep, -1.85 + r[0], -.62 + r[1], .68 + r[2], 1.9, dep] if A else \
               [-dep, -1.45 + r[0], .05 + r[1], 1.45 + r[2], dep]
        m.course("neg", z0, z1, cuts, "ww", ("fn", "bn"), deep=.62, **kw)
    w = DEPTH / 2
    m.cap(-half, half, w - .54, w, H, dark="RB")
    m.cap(-half, half, -w, -w + .54, H, dark="RF")
    ys = [-w + .545, -.75, .62, w - .545]
    for a, b in zip(ys, ys[1:]):
        m.cap(-half, -half + .48, a + .006, b - .006, H, grain=1, dark="RBF")
    m.paving(-half + .485, half, -w + .545, w - .545, H, 1, 4)
    return m


def terrace_ramp():
    """Climbs RISE over 4 m towards local -X, forward along the track."""
    lift = lambda x: RISE * (2 - x) / 4
    m = Masonry(2, DEPTH / 2 - OVER, 41, H + RISE)
    m.core(-2, 2, DEPTH / 2 - OVER, H, lift)
    warp = lambda q: Vector((q.x, q.y, q.z + lift(q.x)))
    under = H - COPE
    for face in ("front", "back"):
        sg = 1 if face == "front" else -1           # s along the climb on the front
        kw = dict(top=9, fine=sg > 0)               # the side camera only sees the front
        up = lambda s: under + RISE * (sg * s + 2) / 4
        flip = lambda cuts: cuts if sg > 0 else [-c for c in reversed(cuts)]
        for z0, z1, kind in ROWS[1:]:
            cuts = flip([-2, -.70, .45, 1.55, 2] if kind == "A" else [-2, -1.35, -.10, 1.30, 2])
            ends = "jj" if kind == "A" else ("oj" if sg > 0 else "jo")
            m.course(face, z0, z1, cuts, ends, quoin=-1 if sg > 0 else 0, **kw)   # alternating quoins hide the step
        # The top course follows the slope; once tall enough it splits in two.
        z0, zs = 2.28, 2.78
        top = lambda a, b, lo: [(a, lo), (b, lo), (b, up(b)), (a, up(a))]
        for a, b in ((-2, -1.35), (-1.35, -.35), (-.35, .55)):
            s = (a, b) if sg > 0 else (-b, -a)
            k = "o" if a == -2 else "j"
            m.stone(face, top(*s, z0), ["j", "j", "j", k] if sg > 0 else ["j", k, "j", "j"],
                    seam=(-2 * sg if a == -2 else None), **kw)
        for a, b in ((.55, 1.30), (1.30, 2)):
            s = (a, b) if sg > 0 else (-b, -a)
            m.stone(face, [(s[0], z0), (s[1], z0), (s[1], zs), (s[0], zs)], list("jjjj"), proud=.03 * (b == 2), **kw)
        for a, b in ((.55, 1.55), (1.55, 2)):
            s = (a, b) if sg > 0 else (-b, -a)
            m.stone(face, top(*s, zs), list("jjjj"), proud=.03 * (b == 2), **kw)
        cap_row(m, 2, (-.75, .42) if sg > 0 else (-.42, .85), sg, warp)
    m.paving(-2, 2, -DEPTH / 2 + .545, DEPTH / 2 - .545, H, 4, 4, warp)
    # Below the raised neighbour the high end shows, so it gets a stone foot.
    m.course("neg", 0, .74, [-DEPTH / 2 + OVER, -1.1, .3, 1.5, DEPTH / 2 - OVER], fine=False, deep=.62, top=9)
    return m


def jump_block():
    L, W, T, o, cap = 1.0, 2.4, 1.2, .07, .32
    m = Masonry(L - o, W - o, 53, T)
    m.core(-L + o + .042, L - o - .042, W - o, T)
    e, w = L - o, W - o
    for z0, z1, cut in ((.44, .88, -.40), (0, .44, .22)):
        kw = dict(top=T - cap, fine=False)
        m.course("front", z0, z1, [-e, cut, e], "ww", ("pf", "nf"), **kw)
        m.course("back", z0, z1, [-e, cut, e], "ww", ("nb", "pb"), **kw)
        q = [-.75, .72] if z0 else [-1.15, .1, 1.2]
        m.course("neg", z0, z1, [-w, *q, w], "ww", ("nf", "nb"), **kw)
        m.course("pos", z0, z1, [-w, *q, w], "ww", ("pb", "pf"), **kw)
    for s, cut in ((1, -.12), (-1, .14)):
        y = (W - .5, W) if s > 0 else (-W, -W + .5)
        inner = "B" if s > 0 else "F"
        m.cap(-L, cut, *y, T, cap, dark="R" + inner, out="l")
        m.cap(cut, L, *y, T, cap, dark="L" + inner, out="r")
    for s in (-1, 1):
        x = (L - .44, L) if s > 0 else (-L, -L + .44)
        ys = [-W + .505, -.62 - .1 * s, .7 - .1 * s, W - .505]
        for a, b in zip(ys, ys[1:]):
            m.cap(*x, a + .006, b - .006, T, cap, grain=1, dark="BF" + ("L" if s > 0 else "R"))
    m.paving(-L + .445, L - .445, -W + .505, W - .505, T, 1, 3)
    return m


def rot_to(direction, up=(0, 0, 1)):
    """Rotation whose local z follows direction."""
    z = Vector(direction).normalized()
    x = Vector(up).cross(z)
    x = x.normalized() if x.length > 1e-4 else Vector((1, 0, 0))
    return Matrix((x, z.cross(x), z)).transposed()


def pose(at, direction=(0, 0, 1), up=(0, 1, 0)):
    m = rot_to(direction, up).to_4x4()
    m.translation = Vector(at)
    return m


def banner():
    """Velvet cloth between two poles; the cloth carries the lily on both sides."""
    b = Builder(KIT)
    rng = np.random.default_rng(61)
    wood, brass = (.86, .74, .66), (1, .95, .85)
    for s in (-1, 1):
        x = s * .515
        b.beam((.17, .32, .12), (x, 0, .06), bevel=.022, tint=wood, grain=1, rng=rng, skip="D", mat=1)
        b.beam((.178, .045, .125), (x, .105, .0625), bevel=.008, region="iron", rng=rng, skip="D", mat=1)
        b.beam((.178, .045, .125), (x, -.105, .0625), bevel=.008, region="iron", rng=rng, skip="D", mat=1)
        b.loft([(.11, .036, .036), (1.4, .034, .034), (2.8, .033, .033), (4.12, .031, .031)], 8, pose((x, 0, 0)),
               "oak", wood, 86, mat=1, cap=(False, False), seed=int(5 + s))
        for z, r, h in ((.13, .056, .06), (1.25, .046, .05), (3.93, .046, .05), (4.095, .043, .03)):
            b.loft([(z, r * .8, r * .8), (z + h * .2, r, r), (z + h * .8, r, r), (z + h, r * .8, r * .8)], 9,
                   pose((x, 0, 0)), "gold", brass, mat=1, cap=(False, False), seed=int(z * 10))
        b.loft([(4.115, .018, .018), (4.13, .036, .036), (4.155, .045, .045), (4.182, .032, .032), (4.2, .006, .006)],
               9, pose((x, 0, 0)), "gold", brass, mat=1)
        b.loft([(.535, .026, .026), (.548, .04, .04), (.572, .043, .043), (.592, .028, .028), (.6, .004, .004)],
               8, pose((0, 0, 3.98), (s, 0, 0), (0, 0, 1)), "gold", brass, mat=1)
    b.loft([(-.55, .027, .027), (.55, .027, .027)], 9, pose((0, 0, 3.98), (1, 0, 0), (0, 0, 1)), "oak", wood, mat=1,
           cap=(False, False))

    def cloth(u, v, d):
        x = (u - .5) * .8 * (1 - .03 * math.sin(math.pi * v))
        low = max(0, (v - .55) / .45)
        z = 3.93 - 1.95 * v + .50 * abs(2 * u - 1) * low ** 1.15
        amp = .010 + .026 * v
        y = amp * math.sin(u * 2 * math.pi * 1.75 + .6 + .8 * v) + .010 * math.sin(v * 5 + u * 2)
        return x, y + d, z
    fold = lambda u, v: .90 + .13 * math.sin(u * 2 * math.pi * 1.75 + .6 + .8 * v) - .22 * max(0, .06 - v) / .06
    back = lambda u, v: .86 - .13 * math.sin(u * 2 * math.pi * 1.75 + .6 + .8 * v)
    # Facing +Y the viewer's left is +X, so the front sheet runs right to left.
    b.sheet(lambda u, v: cloth(1 - u, v, .007), 12, 13, "banner", shade=lambda u, v: fold(1 - u, v))
    b.sheet(lambda u, v: cloth(u, v, -.007), 12, 13, "banner", shade=back)
    for i in range(5):                                         # brass rings on the rail
        x = -.34 + .17 * i
        ring = [(-.014, .036, .036), (0, .043, .043), (.014, .036, .036)]
        b.loft(ring, 8, pose((x, 0, 3.98), (1, 0, 0), (0, 0, 1)), "gold", brass, mat=1, cap=(False, False))
        b.beam((.035, .024, .055), (x, 0, 3.925), bevel=.006, region="gold", tint=brass, rng=rng, mat=1, skip="U")
    return b


def crate():
    b = Builder(KIT)
    rng = np.random.default_rng(71)
    X, Y, Z, f = .55, .60, 1.0, .13
    frame = lambda: tint(rng, .96, .04)
    board = lambda: mul(tint(rng, .80, .08), (1, .95, .9))
    for sx in (-1, 1):                                         # corner posts
        for sy in (-1, 1):
            b.beam((f, f, Z - 2 * f + .06), (sx * (X - f / 2), sy * (Y - f / 2), Z / 2), bevel=.02, tint=frame(),
                   grain=2, skip="DU", rng=rng)
    for z, hide in ((f / 2, "D"), (Z - f / 2, "")):            # rails, side ones run into the long ones
        for s in (-1, 1):
            b.beam((2 * X, f, f), (0, s * (Y - f / 2), z), bevel=.024, tint=frame(), skip=hide, rng=rng, chip=.008)
            b.beam((f, 2 * Y - 2 * f + .07, f), (s * (X - f / 2), 0, z), bevel=.02, tint=frame(), grain=1,
                   skip=hide + "BF", rng=rng)
    in_h = Z - 2 * f
    for ax, half, wide in ((0, X, Y), (1, Y, X)):
        for s in (-1, 1):
            n = 5
            w = (2 * wide - 2 * f + .04) / n
            r = Matrix.Rotation(math.pi / 2 * (0 if ax == 1 else 1), 3, "Z")
            hidden = "B" if s * (1 if ax == 1 else -1) > 0 else "F"
            for i in range(n):                                  # boards tucked 2 cm behind the frame
                c = -wide + f - .02 + w * (i + .5)
                at = (c, s * (half - .058), Z / 2) if ax == 1 else (s * (half - .058), c, Z / 2)
                b.beam((w - .008, .05, in_h + .04), at, r, .009, tint=board(), grain=2, rng=rng, skip="DU" + hidden, low=.8)
            # Diagonal braces lie on the boards and end inside the frame.
            run, rise = 2 * wide - 2 * f, in_h
            for d in (-1, 1):
                R = r @ Matrix.Rotation(-math.atan2(rise, run) * d, 3, "Y")
                off = half - .021 - (.004 if d > 0 else 0)
                at = (0, s * off, Z / 2) if ax == 1 else (s * off, 0, Z / 2)
                b.beam((math.hypot(run, rise) + .02, .028, .11), at, R, .010, tint=frame(), rng=rng, skip="LR" + hidden)
            for cx in (-1, 1):                                  # two dark nails per corner
                for cz in (-1, 1):
                    for k in (0, 1):
                        p = cx * (wide - f * (.36 if k else .72))
                        q = Z / 2 + cz * (Z / 2 - f * (.70 if k else .34))
                        at = Vector((p, s * half, q)) if ax == 1 else Vector((s * half, p, q))
                        nrm = Vector((0, s, 0)) if ax == 1 else Vector((s, 0, 0))
                        nail(b, at, nrm)
    for i in range(4):                                          # lid boards
        w = (2 * Y - 2 * f + .04) / 4
        b.beam((2 * X - 2 * f + .04, w - .008, .05), (0, -Y + f - .02 + w * (i + .5), Z - .055), bevel=.010, tint=board(),
               skip="LRD", rng=rng)
    return b


def nail(b, at, n, r=.017):
    side = Vector((0, 0, 1)).cross(n).normalized()
    top = b.vert(at + n * .004, n, b.tex("iron", 90, 90), lin((.8, .72, .68)))
    ring = []
    for k in range(4):
        d = side * math.cos(k * math.pi / 2 + .5) + Vector((0, 0, 1)) * math.sin(k * math.pi / 2 + .5)
        ring.append(b.vert(at + d * r - n * .001, n * .4 + d, b.tex("iron", 90 + 6 * k, 96), lin((.45, .4, .38))))
    for k in range(4):
        b.face([ring[k], ring[(k + 1) % 4], top])


KIT_BUILDERS = {
    "stage1_terrace_straight": (terrace_straight, ("Limestone",), "Terrace"),
    "stage1_terrace_fill": (terrace_fill, ("Limestone",), "TerraceFill"),
    "stage1_terrace_end": (terrace_end, ("Limestone",), "TerraceEnd"),
    "stage1_terrace_ramp": (terrace_ramp, ("Limestone",), "TerraceRamp"),
    "stage1_jump_block": (jump_block, ("Limestone",), "JumpBlock"),
    "stage1_banner_v2": (banner, ("Velvet", "Oak"), "Banner"),
    "stage1_crate_v2": (crate, ("Oak",), "Crate"),
}


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def report(name, objects):
    """Measure in Blender memory, before export, against the ordered size."""
    dep = bpy.context.evaluated_depsgraph_get()
    lo, hi, tris = Vector((9, 9, 9)), Vector((-9, -9, -9)), 0
    for o in objects:
        mesh = o.evaluated_get(dep).to_mesh()
        tris += len(mesh.loop_triangles) or sum(len(p.vertices) - 2 for p in mesh.polygons)
        for v in mesh.vertices:
            q = o.matrix_world @ v.co
            lo, hi = Vector(map(min, lo, q)), Vector(map(max, hi, q))
    size = (hi.x - lo.x, hi.z - lo.z, hi.y - lo.y)
    want = SIZES[name]
    ok = tris <= LIMITS[name] and abs(lo.z) < .012 and all(w is None or abs(w - s) < .03 for w, s in zip(want, size))
    print("MEASURED %-24s %4d/%d tris  size %.3f x %.3f x %.3f  base %.3f  %s" % (
        name, tris, LIMITS[name], *size, lo.z, "OK" if ok else "CHECK"), flush=True)
    return ok


def export(name, args, images, animated=False):
    Path(args.source).mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(Path(args.source).resolve() / (name + ".blend")), compress=True)
    extra = dict(export_animation_mode="ACTIONS", export_force_sampling=True) if animated else dict(export_animations=False)
    bpy.ops.export_scene.gltf(
        filepath=str(Path(args.output).resolve() / (name + ".glb")), export_format="GLB",
        export_image_format="AUTO" if images else "NONE", export_vertex_color="ACTIVE",
        export_all_vertex_colors=False, export_yup=True, **extra)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--output", default="assets/models")
    p.add_argument("--source", default="build/blender")
    p.add_argument("--textures", default="assets/materials")
    p.add_argument("--only", default="")
    args = p.parse_args(argv)
    only = {x for x in args.only.split(",") if x}
    tex, src = Path(args.textures).resolve(), Path(args.source).resolve()
    src.mkdir(parents=True, exist_ok=True)
    good = True
    if not only or only & set(KIT_BUILDERS):
        clear()
        paths = paint_kit(tex)
        for name, (build, mats, node) in KIT_BUILDERS.items():
            if only and name not in only:
                continue
            clear()
            mesh = build()
            root = bpy.data.objects.new("SceneryRuntime", None)
            bpy.context.collection.objects.link(root)
            obj = mesh.build(node, [atlas_material(m, paths, m == "Oak") for m in mats], root)
            bpy.context.view_layer.update()
            good &= report(name, [obj])
            export(name, args, images=False)
    if not only or "enemy_guard_v2" in only:
        from stage1_v2_guard import build_guard
        clear()
        paths = paint_guard(tex)
        objs = build_guard(paths)
        bpy.context.view_layer.update()
        good &= report("enemy_guard_v2", objs)
        export("enemy_guard_v2", args, images=False, animated=True)
    print("STAGE1_V2_" + ("OK" if good else "CHECK"), flush=True)


if __name__ == "__main__":
    main()
