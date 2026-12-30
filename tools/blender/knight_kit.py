"""Shared kit for the faceted knights: closed low-poly parts, a painted bake, a posed rig.

Every figure faces Blender +Y (glTF -Z); its right hand is on +X.
"""
import math
import random

import bpy  # First: it brings bmesh and mathutils along.
import bmesh
from mathutils import Matrix, Vector

V = Vector
UP = V((0, 0, 1))


SOFT = 52  # Faces meeting at a smaller angle, in degrees, share their shading.
ROUND = 1.7  # More sides for every round part than its call asks for.


def wipe():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.engine = "CYCLES"
    bpy.context.scene.cycles.device = "CPU"
    bpy.context.scene.render.fps = 30


def srgb(text):
    """'#rrggbb' to a linear colour."""
    out = []
    for at in (1, 3, 5):
        value = int(text[at:at + 2], 16) / 255
        out.append(value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4)
    return out


def frame(direction, side=None):
    """Matrix whose Z runs along direction and whose X stays close to side."""
    z = V(direction).normalized()
    x = V(side) if side is not None else (V((1, 0, 0)) if abs(z.x) < 0.8 else V((0, 1, 0)))
    x = (x - z * x.dot(z)).normalized()
    return Matrix((x, z.cross(x), z)).transposed()


def sides(n):
    """Even number of sides of a round part; bars of four or five stay bars."""
    return n if n < 6 else 2 * round(n * ROUND / 2)


def finer(steps):
    """A bent plate gets one more line between any two."""
    if len(steps) < 3:
        return steps
    return [value for a, b in zip(steps, steps[1:]) for value in (a, (a + b) / 2)] + [steps[-1]]


def flowing(path, sizes):
    """One more ring between any two, on a smooth curve through all of them."""
    if len(path) < 4:
        return path, sizes
    knots = [V(p) for p in path]
    sizes = [s if isinstance(s, tuple) else (s, s) for s in sizes]
    points, widths = [], []
    for k in range(len(knots) - 1):
        a, b = knots[max(k - 1, 0)], knots[min(k + 2, len(knots) - 1)]
        points += [knots[k], (knots[k] + knots[k + 1]) * 0.5625 - (a + b) * 0.0625]
        widths += [sizes[k], tuple((x + y) / 2 for x, y in zip(sizes[k], sizes[k + 1]))]
    return points + [knots[-1]], widths + [sizes[-1]]


class Parts:
    """Collects closed parts; each face knows its paint, each corner its bones."""

    def __init__(self, paints):
        self.paints = paints  # name -> (colour, metal, rough)
        self.names = list(paints)
        self.points, self.faces, self.marks, self.binds = [], [], [], []
        self.place = None  # Moves every new point: a body shape or a hand's grip.
        self.hold = None  # Binds every new part to this bone instead of its own.

    def add(self, points, faces, paint, bone):
        base = len(self.points)
        self.points += [self.place(V(p)) if self.place else V(p) for p in points]
        bone = self.hold or bone
        self.binds += [bone(V(p)) if callable(bone) else ({bone: 1.0} if isinstance(bone, str) else bone) for p in points]
        marks = paint if isinstance(paint, list) else [paint] * len(faces)
        for face, mark in zip(faces, marks):
            self.faces.append([base + i for i in face])
            self.marks.append(self.names.index(mark))

    def loft(self, rings, paint, bone):
        n = len(rings[0])
        points = [p for ring in rings for p in ring]
        faces = []
        for k in range(len(rings) - 1):
            for i in range(n):
                j = (i + 1) % n
                faces.append((k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i))
        faces.append(tuple(range(n))[::-1])
        faces.append(tuple((len(rings) - 1) * n + i for i in range(n)))
        self.add(points, faces, paint, bone)

    def hull(self, levels, paint, bone, n=12, at=V((0, 0, 0)), turn=None, power=2.0, phase=0.5):
        """Rings (height, rx, ry[, shift x, shift y]) stacked along the local Z axis."""
        turn = turn or Matrix.Identity(3)
        n = sides(n)
        rings = []
        for level in levels:
            h, rx, ry = level[:3]
            dx, dy = (level[3], level[4]) if len(level) > 3 else (0, 0)
            ring = []
            for i in range(n):
                a = (i + phase) / n * math.tau
                c, s = math.cos(a), math.sin(a)
                k = (abs(c) ** power + abs(s) ** power) ** (-1 / power)
                ring.append(V(at) + turn @ V((dx + c * k * rx, dy + s * k * ry, h)))
            rings.append(ring)
        self.loft(rings, paint, bone)

    def limb(self, a, b, levels, paint, bone, n=8, side=None, power=2.4):
        """Hull along a..b; level heights are shares of the length."""
        a, b = V(a), V(b)
        length = (b - a).length
        self.hull([(l[0] * length,) + tuple(l[1:]) for l in levels], paint, bone, n, a, frame(b - a, side), power)

    def block(self, at, size, paint, bone, turn=None, chamfer=0.25, taper=1.0):
        """Chamfered box; size is full extents, taper shrinks the top."""
        x, y, z = (s / 2 for s in size)
        c = min(x, y, z) * chamfer
        turn = turn or Matrix.Identity(3)

        def ring(h, inset, t):
            a, b = (x - inset) * t, (y - inset) * t
            k = c * 0.9
            return [V(at) + turn @ V(p + (h,)) for p in
                    ((a, -b + k), (a, b - k), (a - k, b), (-a + k, b), (-a, b - k), (-a, -b + k), (-a + k, -b), (a - k, -b))]
        self.loft([ring(-z, c, 1), ring(-z + c, 0, 1), ring(z - c, 0, taper), ring(z, c, taper)], paint, bone)

    def shell(self, f, us, vs, thick, paint, bone, lift=0.0, edge=None):
        """A bent plate: f(u, v) is its inner face; lift pushes the plate off that face."""
        us, vs = finer(us), finer(vs)
        nu, nv = len(us), len(vs)
        rows = [[V(f(u, v)) for u in us] for v in vs]
        inner, outer = [], []
        for j in range(nv):
            for i in range(nu):
                du = rows[j][min(i + 1, nu - 1)] - rows[j][max(i - 1, 0)]
                dv = rows[min(j + 1, nv - 1)][i] - rows[max(j - 1, 0)][i]
                normal = du.cross(dv)
                normal = normal.normalized() if normal.length > 1e-9 else UP
                inner.append(rows[j][i] + normal * lift)
                outer.append(rows[j][i] + normal * (lift + thick))
        m = nu * nv
        faces, marks = [], []
        rim = edge or paint
        for j in range(nv - 1):
            for i in range(nu - 1):
                a, b, c, d = j * nu + i, j * nu + i + 1, (j + 1) * nu + i + 1, (j + 1) * nu + i
                faces += [(a, d, c, b), (m + a, m + b, m + c, m + d)]
                marks += [paint, paint]
        for i in range(nu - 1):
            for j in (0, nv - 1):
                a, b = j * nu + i, j * nu + i + 1
                faces.append((a, b, m + b, m + a))
                marks.append(rim)
        for j in range(nv - 1):
            for i in (0, nu - 1):
                a, b = j * nu + i, (j + 1) * nu + i
                faces.append((a, b, m + b, m + a))
                marks.append(rim)
        self.add(inner + outer, faces, marks, bone)

    def trimmed(self, f, us, vs, thick, paint, trim, bone, width=0.03, sides="n", raised=0.012):
        """A plate with metal strips along its edges: n = last v, s = first v, e/w = u ends."""
        self.shell(f, us, vs, thick, paint, bone)
        lu = sum((V(f(a, vs[len(vs) // 2])) - V(f(b, vs[len(vs) // 2]))).length for a, b in zip(us, us[1:]))
        lv = sum((V(f(us[len(us) // 2], a)) - V(f(us[len(us) // 2], b))).length for a, b in zip(vs, vs[1:]))
        du, dv = width / lu * (us[-1] - us[0]), width / lv * (vs[-1] - vs[0])
        out_u, out_v = du * 0.25, dv * 0.25
        wide = [us[0] - out_u] + us[1:-1] + [us[-1] + out_u]
        tall = [vs[0] - out_v] + vs[1:-1] + [vs[-1] + out_v]
        lift, t = -raised * 0.5, thick + raised * 1.5
        if "n" in sides:
            self.shell(f, wide, [vs[-1] - dv, vs[-1] + out_v], t, trim, bone, lift)
        if "s" in sides:
            self.shell(f, wide, [vs[0] - out_v, vs[0] + dv], t, trim, bone, lift)
        if "w" in sides:
            self.shell(f, [us[0] - out_u, us[0] + du], tall, t, trim, bone, lift)
        if "e" in sides:
            self.shell(f, [us[-1] - du, us[-1] + out_u], tall, t, trim, bone, lift)

    def sweep(self, path, sizes, paint, bone, n=6, side=None):
        """Tapered tube along a bent path."""
        path, sizes = flowing(path, sizes)
        path, n = [V(p) for p in path], sides(n)
        rings = []
        for k, p in enumerate(path):
            along = path[min(k + 1, len(path) - 1)] - path[max(k - 1, 0)]
            turn = frame(along, side)
            r = sizes[k] if isinstance(sizes[k], tuple) else (sizes[k], sizes[k])
            rings.append([p + turn @ V((math.cos(i / n * math.tau) * r[0], math.sin(i / n * math.tau) * r[1], 0)) for i in range(n)])
        self.loft(rings, paint, bone)

    def hoop(self, at, turn, rx, ry, w, t, paint, bone, n=10, power=2.4, wobble=None):
        """A closed band around the local Z axis."""
        points, faces = [], []
        n = sides(n)
        for i in range(n):
            a = (i + 0.5) / n * math.tau
            c, s = math.cos(a), math.sin(a)
            k = (abs(c) ** power + abs(s) ** power) ** (-1 / power)
            dz = wobble(a) if wobble else 0.0
            for r, h in ((0, -w / 2), (t, -w / 2 + min(w, t) * 0.3), (t, w / 2 - min(w, t) * 0.3), (0, w / 2)):
                points.append(V(at) + turn @ V((c * k * (rx + r), s * k * (ry + r), h + dz)))
        for i in range(n):
            j = (i + 1) % n
            for q in range(4):
                p = (q + 1) % 4
                faces.append((i * 4 + q, j * 4 + q, j * 4 + p, i * 4 + p))
        self.add(points, faces, paint, bone)

    def build(self, name, armature=None):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.points, [], self.faces)
        paint = mesh.attributes.new("Paint", "FLOAT_COLOR", "CORNER")
        surf = mesh.attributes.new("Surf", "FLOAT_COLOR", "CORNER")
        for poly, mark in zip(mesh.polygons, self.marks):
            colour, metal, rough = self.paints[self.names[mark]]
            for loop in poly.loop_indices:
                paint.data[loop].color = (*colour, 1)
                surf.data[loop].color = (metal, rough, 0, 1)
        thing = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(thing)
        groups = {}
        for index, bind in enumerate(self.binds):
            for bone, weight in bind.items():
                if weight > 0.001 and armature:
                    if bone not in groups:
                        groups[bone] = thing.vertex_groups.new(name=bone)
                    groups[bone].add([index], weight, "REPLACE")
        work = bmesh.new()
        work.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(work, faces=work.faces)
        bmesh.ops.triangulate(work, faces=work.faces)
        bmesh.ops.dissolve_degenerate(work, dist=1e-5, edges=work.edges)
        work.to_mesh(mesh)
        work.free()
        if armature:
            thing.parent = armature
            thing.modifiers.new("Armature", "ARMATURE").object = armature
        return thing


# --- Painted bake -----------------------------------------------------------

def bake(things, size, name, low=0.0, high=2.0, edge=0.010, samples=20, surf_size=None, grime=0.35):
    """Unwraps the things together and paints one colour and one metal/rough picture."""
    bpy.ops.object.select_all(action="DESELECT")
    for thing in things:
        thing.select_set(True)
    bpy.context.view_layer.objects.active = things[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(58), island_margin=0.003, area_weight=0.0)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(margin=0.003, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    surf_size = surf_size or size // 2
    colour = bpy.data.images.new(name + "_color", size, size)
    surf = bpy.data.images.new(name + "_surface", surf_size, surf_size)
    surf.colorspace_settings.name = "Non-Color"

    material = bpy.data.materials.new(name)
    material.use_nodes = True
    tree = material.node_tree
    tree.nodes.clear()

    def node(kind, **values):
        made = tree.nodes.new(kind)
        for key, value in values.items():
            setattr(made, key, value)
        return made

    def math_node(operation, a, b=None, c=None, clamp=False):
        made = node("ShaderNodeMath", operation=operation, use_clamp=clamp)
        for slot, value in enumerate((a, b, c)):
            if value is None:
                continue
            if isinstance(value, (int, float)):
                made.inputs[slot].default_value = value
            else:
                tree.links.new(value, made.inputs[slot])
        return made.outputs[0]

    def mixed(kind, share, a, b):
        made = node("ShaderNodeMix", data_type="RGBA", blend_type=kind)
        for slot, value in ((0, share), (6, a), (7, b)):
            if isinstance(value, (int, float)):
                made.inputs[slot].default_value = value
            elif isinstance(value, tuple):
                made.inputs[slot].default_value = value
            else:
                tree.links.new(value, made.inputs[slot])
        return made.outputs[2]

    paint = node("ShaderNodeAttribute", attribute_name="Paint").outputs["Color"]
    raw = node("ShaderNodeSeparateColor")
    tree.links.new(node("ShaderNodeAttribute", attribute_name="Surf").outputs["Color"], raw.inputs[0])
    metal, rough = raw.outputs[0], raw.outputs[1]
    shape = node("ShaderNodeNewGeometry")
    place = node("ShaderNodeTexCoord").outputs["Object"]
    round_edge = node("ShaderNodeBevel", samples=8)
    round_edge.inputs["Radius"].default_value = edge
    bend = node("ShaderNodeVectorMath", operation="DOT_PRODUCT")
    tree.links.new(round_edge.outputs[0], bend.inputs[0])
    tree.links.new(shape.outputs["Normal"], bend.inputs[1])
    worn = math_node("MULTIPLY", math_node("SUBTRACT", 0.965, bend.outputs["Value"]), 14.0, clamp=True)
    shade = node("ShaderNodeAmbientOcclusion", samples=16, only_local=False)
    shade.inputs["Distance"].default_value = 0.22
    dark = math_node("POWER", shade.outputs["AO"], 1.35)
    cloud = node("ShaderNodeTexNoise")
    cloud.inputs["Scale"].default_value = 7.0
    cloud.inputs["Detail"].default_value = 4.0
    tree.links.new(place, cloud.inputs["Vector"])
    fleck = node("ShaderNodeTexNoise")
    fleck.inputs["Scale"].default_value = 38.0
    fleck.inputs["Detail"].default_value = 3.0
    tree.links.new(place, fleck.inputs["Vector"])
    axis = node("ShaderNodeSeparateXYZ")
    tree.links.new(place, axis.inputs[0])
    climb = node("ShaderNodeMapRange")
    climb.inputs["From Min"].default_value = low
    climb.inputs["From Max"].default_value = high
    climb.inputs["To Min"].default_value = 1.0 - grime
    climb.inputs["To Max"].default_value = 1.12
    tree.links.new(axis.outputs["Z"], climb.inputs["Value"])

    # Broad brush: patches, height, crevices, then a light catching every edge.
    patch = math_node("MULTIPLY_ADD", cloud.outputs[0], 0.55, 0.74)
    tone = math_node("MULTIPLY", patch, climb.outputs[0])
    tone = math_node("MULTIPLY", tone, math_node("MULTIPLY_ADD", dark, 0.72, 0.28))
    scaled = node("ShaderNodeVectorMath", operation="SCALE")
    tree.links.new(paint, scaled.inputs[0])
    tree.links.new(tone, scaled.inputs["Scale"])
    lit = mixed("MIX", 0.42, paint, (1.0, 0.93, 0.80, 1.0))
    # The edge shows where the metal is open to the sky and the fleck breaks it up.
    broken = math_node("MULTIPLY", worn, math_node("MULTIPLY_ADD", fleck.outputs[0], 1.6, -0.25, clamp=True), clamp=True)
    share = math_node("MULTIPLY", math_node("MULTIPLY", broken, dark), math_node("MULTIPLY_ADD", metal, 0.95, 0.20))
    final = mixed("MIX", share, scaled.outputs[0], lit)
    glow = node("ShaderNodeEmission")
    out = node("ShaderNodeOutputMaterial")
    tree.links.new(glow.outputs[0], out.inputs["Surface"])
    board = node("ShaderNodeTexImage")
    tree.nodes.active = board

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.render.bake.margin = 6
    for thing in things:
        thing.data.materials.clear()
        thing.data.materials.append(material)
    lift = {}
    for thing in things:
        for modifier in thing.modifiers:
            lift[modifier] = modifier.show_render
            modifier.show_render = False

    def shoot(image, source):
        board.image = image
        tree.links.new(source, glow.inputs["Color"])
        first = True
        for thing in things:
            bpy.ops.object.select_all(action="DESELECT")
            thing.select_set(True)
            bpy.context.view_layer.objects.active = thing
            bpy.ops.object.bake(type="EMIT", use_clear=first, margin=6)
            first = False

    shoot(colour, final)
    pack = node("ShaderNodeCombineColor")
    pack.inputs[0].default_value = 1.0
    uneven = math_node("ADD", rough, math_node("MULTIPLY_ADD", fleck.outputs[0], 0.24, -0.12))
    uneven = math_node("SUBTRACT", uneven, math_node("MULTIPLY", share, 0.2), clamp=True)
    tree.links.new(uneven, pack.inputs[1])
    tree.links.new(metal, pack.inputs[2])
    shoot(surf, pack.outputs[0])
    for modifier, value in lift.items():
        modifier.show_render = value

    tree.nodes.clear()
    out = node("ShaderNodeOutputMaterial")
    body = node("ShaderNodeBsdfPrincipled")
    tree.links.new(body.outputs[0], out.inputs[0])
    tree.links.new(node("ShaderNodeTexImage", image=colour).outputs[0], body.inputs["Base Color"])
    split = node("ShaderNodeSeparateColor")
    tree.links.new(node("ShaderNodeTexImage", image=surf).outputs[0], split.inputs[0])
    tree.links.new(split.outputs[1], body.inputs["Roughness"])
    tree.links.new(split.outputs[2], body.inputs["Metallic"])
    material.use_backface_culling = True
    for thing in things:
        for name_ in ("Paint", "Surf"):
            thing.data.attributes.remove(thing.data.attributes[name_])
        # Round plates read as round; every real edge stays crisp.
        thing.data.polygons.foreach_set("use_smooth", [True] * len(thing.data.polygons))
        thing.data.set_sharp_from_angle(angle=math.radians(SOFT))
    colour.pack()
    surf.pack()
    return material


# --- Rig --------------------------------------------------------------------

def rig(name, bones):
    """bones: name -> (parent, head, tail, z axis hint)."""
    data = bpy.data.armatures.new(name)
    thing = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(thing)
    bpy.context.view_layer.objects.active = thing
    bpy.ops.object.mode_set(mode="EDIT")
    for key, (parent, head, tail, roll) in bones.items():
        bone = data.edit_bones.new(key)
        bone.head, bone.tail = V(head), V(tail)
        bone.align_roll(V(roll))
        if parent:
            bone.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return thing


class Pose:
    """Poses bones in armature space and writes keys; parents must be set first."""

    def __init__(self, armature):
        self.armature = armature
        self.rest = {b.name: b.matrix_local.copy() for b in armature.data.bones}
        self.parent = {b.name: b.parent.name if b.parent else None for b in armature.data.bones}
        self.order = [b.name for b in armature.data.bones]
        self.clear()

    def clear(self):
        self.turns, self.now = {}, {}

    def carried(self, bone):
        up = self.parent[bone]
        if up is None:
            return self.rest[bone].copy()
        return self.at(up) @ self.rest[up].inverted() @ self.rest[bone]

    def at(self, bone):
        if bone not in self.now:
            self.now[bone] = self.carried(bone)
        return self.now[bone]

    def head(self, bone):
        return self.at(bone).to_translation()

    def turn(self, bone, x=0.0, y=0.0, z=0.0, move=(0, 0, 0)):
        """Turn about the armature axes through the bone's head."""
        base = self.carried(bone)
        spin = (Matrix.Rotation(z, 4, "Z") @ Matrix.Rotation(y, 4, "Y") @ Matrix.Rotation(x, 4, "X"))
        head = base.to_translation()
        self.now[bone] = Matrix.Translation(head + V(move)) @ spin @ Matrix.Translation(-head) @ base

    def aim(self, bone, along, side, axis="x"):
        """Point local Y along a direction; side is where local X (or Z) should look."""
        y = V(along).normalized()
        s = V(side)
        s = (s - y * s.dot(y)).normalized()
        x, z = (s, s.cross(y)) if axis == "x" else (y.cross(s), s)
        head = self.carried(bone).to_translation()
        self.now[bone] = Matrix.Translation(head) @ Matrix((x, y, z)).transposed().to_4x4()

    def swing(self, bone, along):
        """Shortest turn that brings the carried bone onto a direction."""
        base = self.carried(bone)
        y = base.to_3x3() @ V((0, 1, 0))
        spin = y.rotation_difference(V(along)).to_matrix().to_4x4()
        head = base.to_translation()
        self.now[bone] = Matrix.Translation(head) @ spin @ Matrix.Translation(-head) @ base

    def reach(self, a, b, end, target, pole):
        """Two-bone reach: a and b bend towards pole so that end's head meets target."""
        start = self.carried(a).to_translation()
        la = (self.rest[b].to_translation() - self.rest[a].to_translation()).length
        lb = (self.rest[end].to_translation() - self.rest[b].to_translation()).length if isinstance(end, str) else end
        line = V(target) - start
        far = min(max(line.length, abs(la - lb) + 0.01), (la + lb) * 0.998)
        line.normalize()
        lean = V(pole) - line * V(pole).dot(line)
        lean.normalize()
        share = (la * la + far * far - lb * lb) / (2 * la * far)
        bend = math.acos(max(-1, min(1, share)))
        elbow = start + (line * math.cos(bend) + lean * math.sin(bend)) * la
        self.swing(a, elbow - start)
        self.swing(b, start + line * far - elbow)

    def key(self, frame_number):
        for bone in self.order:
            local = self.carried(bone).inverted() @ self.at(bone)
            pose = self.armature.pose.bones[bone]
            pose.rotation_mode = "QUATERNION"
            spin = local.to_quaternion()
            if frame_number > 1 and spin.dot(pose.rotation_quaternion) < 0:
                spin.negate()
            pose.rotation_quaternion = spin
            pose.location = local.to_translation()
            pose.keyframe_insert("rotation_quaternion", frame=frame_number)
            pose.keyframe_insert("location", frame=frame_number)


def clip(armature, name, frames, pose):
    """pose(p, t) with t from 0 to 1."""
    if armature.animation_data is None:
        armature.animation_data_create()
    action = bpy.data.actions.new(name)
    armature.animation_data.action = action
    for bone in armature.pose.bones:
        bone.matrix_basis = Matrix.Identity(4)
    p = Pose(armature)
    for number in range(frames):
        p.clear()
        pose(p, number / (frames - 1))
        p.key(number + 1)
    track = armature.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, 1, action)
    track.mute = True
    armature.animation_data.action = None
    return action


def show(armature, name, share):
    """Puts the armature on a clip's frame for a picture."""
    action = bpy.data.actions[name]
    armature.animation_data.action = action
    if action.slots and armature.animation_data.action_slot is None:
        armature.animation_data.action_slot = action.slots[0]
    a, b = action.frame_range
    bpy.context.scene.frame_set(round(a + (b - a) * share))


def ease(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def keyed(t, keys):
    """Smoothly walks through [(time, value or tuple)]."""
    for (a, one), (b, two) in zip(keys, keys[1:]):
        if t <= b:
            s = ease((t - a) / max(b - a, 1e-6))
            if isinstance(one, (tuple, Vector)):
                return V([x + (y - x) * s for x, y in zip(one, two)])
            return one + (two - one) * s
    last = keys[-1][1]
    return V(last) if isinstance(last, (tuple, Vector)) else last


def export(path, things, animated):
    bpy.ops.object.select_all(action="DESELECT")
    for thing in things:
        thing.select_set(True)
    bpy.context.view_layer.objects.active = things[0]
    bpy.context.scene.frame_set(1)
    extra = dict(export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=True) if animated else dict(export_animations=False)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                              export_materials="EXPORT", export_apply=False, export_tangents=False, **extra)


def picture(path, eye, look, lens=50, size=(700, 700), samples=24, ground=True):
    scene = bpy.context.scene
    if "Sun" not in bpy.data.objects:
        sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
        sun.data.energy = 4.0
        sun.data.color = (1.0, 0.86, 0.66)
        sun.data.angle = 0.03
        sun.rotation_euler = V((-0.75, -0.55, -0.72)).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(sun)
        world = bpy.data.worlds.new("Sky")
        world.use_nodes = True
        world.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.70, 0.85, 1)
        world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
        scene.world = world
        floor = bpy.data.objects.new("Floor", bpy.data.meshes.new("Floor"))
        floor.data.from_pydata([(-9, -9, 0), (9, -9, 0), (9, 9, 0), (-9, 9, 0)], [], [(0, 1, 2, 3)])
        stone = bpy.data.materials.new("Stone")
        stone.use_nodes = True
        stone.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.55, 0.42, 0.28, 1)
        floor.data.materials.append(stone)
        scene.collection.objects.link(floor)
        camera = bpy.data.objects.new("Eye", bpy.data.cameras.new("Eye"))
        scene.collection.objects.link(camera)
        scene.camera = camera
    bpy.data.objects["Floor"].hide_render = not ground
    camera = bpy.data.objects["Eye"]
    camera.data.lens = lens
    camera.location = V(eye)
    camera.rotation_euler = (V(look) - V(eye)).to_track_quat("-Z", "Y").to_euler()
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.view_settings.view_transform = "Standard"
    scene.render.image_settings.file_format = "JPEG"
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
