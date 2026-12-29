"""Small mesh writer for the stage-one v2 kit: rounded blocks, beams and lofts.

Units are metres, Z up. glTF export turns Blender +Y into -Z, so every asset
faces Blender +Y. Vertex colours are linear multipliers of the atlas colour.
"""
import math

import bpy
import numpy as np
from mathutils import Matrix, Vector

PX = 160                                   # atlas density of stone, px per metre


def lin(c):
    return tuple(v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in c)


def mul(c, f):
    return tuple(min(1, a * b) for a, b in zip(c, f if isinstance(f, tuple) else (f, f, f)))


JOINT = (.45, .33, .25)                    # warm brown mortar, never grey


class Builder:
    def __init__(self, regions):
        self.regions = regions
        self.v, self.n, self.uv, self.c, self.b = [], [], [], [], []
        self.f, self.m = [], []

    def tex(self, region, px, py):
        x0, y0, x1, y1 = self.regions[region]
        px, py = min(max(px, 2), x1 - x0 - 2), min(max(py, 2), y1 - y0 - 2)
        return (x0 + px) / 1024, 1 - (y0 + py) / 1024

    def vert(self, p, n, uv, c, bone=None):
        self.v.append(Vector(p))
        n = Vector(n)
        self.n.append(n.normalized() if n.length else Vector((0, 0, 1)))
        self.uv.append(uv)
        self.c.append(c)
        self.b.append(bone)
        return len(self.v) - 1

    def face(self, ids, mat=0):
        """Add a polygon as triangles; winding follows the vertex normals."""
        for k in range(1, len(ids) - 1):
            t = [ids[0], ids[k], ids[k + 1]]
            a, b, c = (self.v[i] for i in t)
            g = (b - a).cross(c - a)
            if g.length < 1e-7:
                continue
            if g.dot(self.n[t[0]] + self.n[t[1]] + self.n[t[2]]) < 0:
                t.reverse()
            self.f.append(t)
            self.m.append(mat)

    def beam(self, size, at=(0, 0, 0), rot=None, bevel=.02, region="oak", tint=(1, 1, 1), grain=0,
             skip="", dark="", rng=None, jitter=0.0, chip=0.0, px=PX, mat=0, bone=None, warp=None,
             edge=1.0, low=None, under=None):
        """Rounded box. Local x, y, z faces: L/R = -x/+x, B/F = -y/+y, D/U = -z/+z.

        skip: faces left out; dark: faces inside a joint. The bevel is one strip
        whose normals blend, so it reads as a round edge for few triangles.
        under: extra tint of the bottom face.
        """
        h = [s / 2 for s in size]
        bev = min(bevel, min(h) * .7)
        rot = rot or Matrix.Identity(3)
        cross = 1 - grain if grain < 2 else 0
        x0, y0, x1, y1 = self.regions[region]
        span_u, span_v = (size[grain] + 2 * h[2]) * px, (size[cross] + 2 * size[2]) * px
        ru = rng.uniform(0, max(0, x1 - x0 - span_u)) if rng else 0
        rv = rng.uniform(0, max(0, y1 - y0 - span_v)) if rng else 0
        sign = [(a, b, c) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
        push = {s: [rng.uniform(-jitter, 0) if rng and jitter else 0 for _ in range(3)] for s in sign}
        if rng and chip:
            for s in sign:
                if s[2] > 0 and rng.random() < .3:
                    soft = [.25 if "LR"[s[0] > 0] in dark else 1, .25 if "BF"[s[1] > 0] in dark else 1, .65]
                    push[s] = [q - chip * k * rng.uniform(.4, 1) for q, k in zip(push[s], soft)]   # joints stay closed
        ids = {}
        names = ("LR", "BF", "DU")
        for s in sign:
            for ax in range(3):
                name = names[ax][s[ax] > 0]
                p = [s[k] * (h[k] + push[s][k] - (0 if k == ax else bev)) for k in range(3)]
                drop = h[2] - p[2]
                if ax == grain:
                    u, v = p[grain] + s[grain] * drop, p[cross]
                elif ax == cross and grain < 2:
                    u, v = p[grain], p[cross] + s[cross] * drop
                else:
                    u, v = p[grain], p[cross]
                if grain == 2:
                    u, v = p[2], (p[0] if ax != 0 else s[0] * h[0] + s[0] * (h[1] - s[1] * p[1]))
                uv = self.tex(region, ru + (u + span_u / px / 2) * px, rv + (v + span_v / px / 2) * px)
                shade = JOINT if name in dark else mul(tint, edge if ax == 2 or s[2] > 0 else edge * .93)
                if low and s[2] < 0:
                    shade = mul(shade, low)
                if under and name == "D":
                    shade = mul(tint, under)
                n = [0, 0, 0]
                n[ax] = s[ax]
                q = rot @ Vector(p) + Vector(at)
                if warp:
                    q = warp(q)
                ids[s, ax] = self.vert(q, rot @ Vector(n), uv, lin(shade), bone)
        hidden = {n for n in skip}
        side = lambda s, ax: names[ax][s[ax] > 0] in hidden
        for ax in range(3):
            o = [k for k in range(3) if k != ax]
            for d in (-1, 1):
                if names[ax][d > 0] in hidden:
                    continue
                ring = []
                for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    s = [0, 0, 0]
                    s[ax], s[o[0]], s[o[1]] = d, a, b
                    ring.append(ids[tuple(s), ax])
                self.face(ring, mat)
        for ax in range(3):                                   # edges parallel to ax
            a, b = [k for k in range(3) if k != ax]
            for i in (-1, 1):
                for j in (-1, 1):
                    s, t = [0, 0, 0], [0, 0, 0]
                    s[a], s[b], s[ax] = i, j, -1
                    t[a], t[b], t[ax] = i, j, 1
                    s, t = tuple(s), tuple(t)
                    if side(s, a) or side(s, b):
                        continue
                    self.face([ids[s, a], ids[t, a], ids[t, b], ids[s, b]], mat)
        for s in sign:
            if not any(side(s, ax) for ax in range(3)):
                self.face([ids[s, 0], ids[s, 1], ids[s, 2]], mat)

    def loft(self, rings, sides=12, frame=None, region="steel", tint=(1, 1, 1), px=PX * 2, power=2.0,
             mat=0, bone=None, cap=(True, True), arc=(0, 2 * math.pi), warp=None, seed=0, rep=1.0):
        """Skin through (t, rx, ry[, ox, oy[, shade]]) sections along local z."""
        frame = frame or Matrix.Identity(4)
        closed = abs(arc[1] - arc[0] - 2 * math.pi) < 1e-6
        cols = sides + 1
        pts = np.zeros((len(rings), cols, 3))
        shade = []
        for i, r in enumerate(rings):
            t, rx, ry, ox, oy, sh = (tuple(r) + (0, 0, 1)[len(r) - 3:])
            shade.append(sh)
            for j in range(cols):
                a = arc[0] + (arc[1] - arc[0]) * j / sides
                ca, sa = math.cos(a), math.sin(a)
                k = (abs(ca) ** power + abs(sa) ** power) ** (-1 / power)
                q = Vector((ox + rx * k * ca, oy + ry * k * sa, t))
                pts[i, j] = warp(q) if warp else q
        du = np.zeros_like(pts)
        dv = np.zeros_like(pts)
        du[:, 1:-1] = pts[:, 2:] - pts[:, :-2]
        if closed:
            du[:, 0] = du[:, -1] = pts[:, 1] - pts[:, -2]
        else:
            du[:, 0], du[:, -1] = pts[:, 1] - pts[:, 0], pts[:, -1] - pts[:, -2]
        dv[1:-1] = pts[2:] - pts[:-2]
        dv[0], dv[-1] = pts[1] - pts[0], pts[-1] - pts[-2]
        nor = np.cross(du, dv)
        x0, y0, x1, y1 = self.regions[region]
        w, h = x1 - x0, y1 - y0
        rng = np.random.default_rng(seed)
        ou, ov = rng.uniform(0, w * .3), rng.uniform(0, h * .3)
        R = frame.to_3x3()
        grid, along = [], 0
        for i in range(len(rings)):
            if i:
                along += np.linalg.norm(pts[i] - pts[i - 1], axis=1).max()
            around, row = 0, []
            for j in range(cols):
                if j:
                    around += np.linalg.norm(pts[i, j] - pts[i, j - 1])
                n = Vector(nor[i, j])
                if n.length < 1e-9:
                    n = Vector((0, 0, 1 if i else -1))
                # The reflected fold keeps wrapped parts inside their own region.
                fu, fv = (ou + around * px * rep) % (2 * w), (ov + along * px) % (2 * h)
                uv = self.tex(region, w - abs(w - fu), h - abs(h - fv))
                row.append(self.vert(frame @ Vector(pts[i, j]), R @ n, uv, lin(mul(tint, shade[i])), bone))
            grid.append(row)
        for i in range(len(rings) - 1):
            for j in range(sides):
                self.face([grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]], mat)
        for end, flag in ((0, cap[0]), (-1, cap[1])):
            if flag and max(rings[end][1:3]) > 1e-4:
                n = R @ Vector((0, 0, 1 if end else -1))
                ids = [self.vert(self.v[k], n, self.uv[k], self.c[k], bone) for k in grid[end][:sides]]
                self.face(ids, mat)

    def sheet(self, point, nu, nv, region, tint=(1, 1, 1), flip=False, mat=0, bone=None, shade=None,
              mirror=False):
        """Grid surface point(u, v), v from the top; the region maps once onto it."""
        x0, y0, x1, y1 = self.regions[region]
        e = 1e-3
        ids = []
        for i in range(nv + 1):
            for j in range(nu + 1):
                u, v = j / nu, i / nv
                p = Vector(point(u, v))
                a = Vector(point(min(u + e, 1), v)) - Vector(point(max(u - e, 0), v))
                b = Vector(point(u, max(v - e, 0))) - Vector(point(u, min(v + e, 1)))
                n = a.cross(b) * (-1 if flip else 1)
                k = shade(u, v) if shade else 1
                uv = self.tex(region, (1 - u if mirror else u) * (x1 - x0), v * (y1 - y0))
                ids.append(self.vert(p, n, uv, lin(mul(tint, k)), bone(u, v) if callable(bone) else bone))
        for i in range(nv):
            for j in range(nu):
                a = i * (nu + 1) + j
                self.face([ids[a], ids[a + 1], ids[a + nu + 2], ids[a + nu + 1]], mat)

    def build(self, name, materials, parent=None):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([tuple(p) for p in self.v], [], self.f)
        mesh.polygons.foreach_set("material_index", self.m)
        mesh.polygons.foreach_set("use_smooth", [True] * len(self.f))
        loops = np.array(self.f).ravel()
        uv = mesh.uv_layers.new(name="UVMap")
        uv.data.foreach_set("uv", np.array(self.uv, np.float32)[loops].ravel())
        col = mesh.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
        rgba = np.ones((len(self.v), 4), np.float32)
        rgba[:, :3] = self.c
        col.data.foreach_set("color", rgba.ravel())
        mesh.color_attributes.active_color = col
        mesh.color_attributes.render_color_index = 0
        for m in materials:
            mesh.materials.append(m)
        mesh.normals_split_custom_set_from_vertices([tuple(n) for n in self.n])
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.parent = parent
        groups = {}
        for i, b in enumerate(self.b):
            for bone, w in ([(b, 1)] if isinstance(b, str) else b or []):
                groups.setdefault(bone, {}).setdefault(round(w, 3), []).append(i)
        for bone, sets in groups.items():
            g = obj.vertex_groups.new(name=bone)
            for w, ids in sets.items():
                g.add(ids, w, "REPLACE")
        return obj


def atlas_material(name, paths, metallic=True, double=False):
    """Principled material: atlas colour x vertex colour, normal and ORM maps."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = not double
    t = mat.node_tree
    bsdf = t.nodes["Principled BSDF"]

    def image(path, data):
        node = t.nodes.new("ShaderNodeTexImage")
        node.image = bpy.data.images.load(path, check_existing=True)
        if data:
            node.image.colorspace_settings.name = "Non-Color"
        return node
    mix = t.nodes.new("ShaderNodeMix")
    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    mix.inputs[0].default_value = 1
    vc = t.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Color"
    t.links.new(image(paths["color"], False).outputs[0], mix.inputs[6])
    t.links.new(vc.outputs[0], mix.inputs[7])
    t.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    normal = t.nodes.new("ShaderNodeNormalMap")
    t.links.new(image(paths["normal"], True).outputs[0], normal.inputs["Color"])
    t.links.new(normal.outputs[0], bsdf.inputs["Normal"])
    split = t.nodes.new("ShaderNodeSeparateColor")
    t.links.new(image(paths["orm"], True).outputs[0], split.inputs[0])
    t.links.new(split.outputs[1], bsdf.inputs["Roughness"])
    if metallic:
        t.links.new(split.outputs[2], bsdf.inputs["Metallic"])
    return mat
