"""Contact renders of the stage-one v2 samples, from the saved .blend sources.

    python stage1_v2_preview.py -- --source build/blender --output build/previews [--shots a,b]
"""
import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector


def lin(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return [v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in c]


class Stage:
    def __init__(self, src, res, samples):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.src, self.cache = src, {}
        s = self.scene = bpy.context.scene
        s.render.engine = "CYCLES"
        s.cycles.samples, s.cycles.use_denoising = samples, True
        s.cycles.max_bounces = 5
        s.render.resolution_x, s.render.resolution_y = res
        s.view_settings.view_transform = "Standard"
        s.view_settings.look = "None"
        s.view_settings.exposure = -.1
        w = s.world = bpy.data.worlds.new("Sky")
        w.use_nodes = True
        t = w.node_tree
        ramp, co, sep = (t.nodes.new("ShaderNode" + k) for k in ("ValToRGB", "TexCoord", "SeparateXYZ"))
        t.links.new(co.outputs["Generated"], sep.inputs[0])
        t.links.new(sep.outputs[2], ramp.inputs[0])
        t.links.new(ramp.outputs[0], t.nodes["Background"].inputs[0])
        e = ramp.color_ramp.elements
        e[0].position, e[1].position = .0, .55
        e[0].color, e[1].color = (*lin("#a9d3f2"), 1), (*lin("#4f98dc"), 1)
        path, power = t.nodes.new("ShaderNodeLightPath"), t.nodes.new("ShaderNodeMath")   # full sky for the eye, softer fill
        power.operation = "MULTIPLY_ADD"
        t.links.new(path.outputs["Is Camera Ray"], power.inputs[0])
        power.inputs[1].default_value, power.inputs[2].default_value = .42, .58
        t.links.new(power.outputs[0], t.nodes["Background"].inputs[1])

    def sun(self, direction, power=4.6, color="#ffe2b8", angle=3):
        l = bpy.data.lights.new("Sun", "SUN")
        l.energy, l.color, l.angle = power, lin(color), math.radians(angle)
        o = bpy.data.objects.new("Sun", l)
        o.rotation_euler = Vector(direction).to_track_quat("-Z", "Y").to_euler()
        self.scene.collection.objects.link(o)

    def put(self, name, at=(0, 0, 0), yaw=0.0, frame=None, action=None):
        with bpy.data.libraries.load(str(self.src / (name + ".blend"))) as (a, b):
            b.objects = list(a.objects)
            b.actions = [x for x in a.actions if x == action]
        root = bpy.data.objects.new("Put", None)
        self.scene.collection.objects.link(root)
        for o in b.objects:
            self.scene.collection.objects.link(o)
            if o.parent is None:
                o.parent = root
            if o.type == "ARMATURE" and b.actions:
                o.animation_data_create().action = b.actions[0]
                if b.actions[0].slots:
                    o.animation_data.action_slot = b.actions[0].slots[0]
                if frame is not None:                  # freeze the pose at this frame
                    self.scene.frame_set(frame)
                    basis = {p.name: p.matrix_basis.copy() for p in o.pose.bones}
                    o.animation_data_clear()
                    for p in o.pose.bones:
                        p.matrix_basis = basis[p.name]
        root.location, root.rotation_euler = at, (0, 0, yaw)
        return root

    def floor(self, z=0, color="#cbb594"):
        bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, z))
        m = bpy.data.materials.new("Floor")
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*lin(color), 1)
        m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1
        bpy.context.object.data.materials.append(m)

    def shoot(self, path, eye, to, lens=50, ortho=None, frame=1):
        c = bpy.data.cameras.new("Cam")
        c.lens = lens
        if ortho:
            c.type, c.ortho_scale = "ORTHO", ortho
        o = bpy.data.objects.new("Cam", c)
        o.location = eye
        o.rotation_euler = (Vector(to) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
        self.scene.collection.objects.link(o)
        self.scene.camera = o
        self.scene.frame_set(frame)
        self.scene.render.filepath = str(path)
        bpy.ops.render.render(write_still=True)
        print("SHOT", path, flush=True)


SUN = (.52, -.68, -.76)                       # low, from the viewer's upper left


POSES = {                                        # shot: file, (clip, frame, yaw) from left to right
    "walk": ("05a_or_jaras.png", [("walk", f, -90) for f in (0, 6, 12, 18)]),
    "attack": ("05b_or_tamadas.png", [("attack", 6, -90), ("attack", 6, 150), ("attack", 10, -90)]),
    "hurt": ("05c_or_talalat_eses.png", [("hit", 3, -90), ("death", 12, -90), ("death", 30, -90)]),
}


def track(st, guard=True):
    """Two terraces, ramp, gap, jump block; forward runs to local -X."""
    st.put("stage1_terrace_straight", (4, 0, 0))
    st.put("stage1_terrace_ramp", (0, 0, 0))
    st.put("stage1_terrace_fill", (-2.5, 0, .733))
    st.put("stage1_terrace_end", (-3.5, 0, .733))
    st.put("stage1_jump_block", (-6.2, 0, 2.6))
    st.put("stage1_terrace_end", (-8.9, 0, .733), math.pi)
    st.put("stage1_terrace_straight", (-11.4, 0, .733))
    st.put("stage1_banner_v2", (2.5, -1.5, 3.12), -.6)
    st.put("stage1_crate_v2", (4.5, -1.2, 3.12), .15)
    st.put("stage1_crate_v2", (-12.4, -1.0, 3.853), -.2)
    st.put("stage1_banner_v2", (-11.0, -1.4, 3.853), -.6)
    st.floor(.80, "#7f9a52")                     # stand-in ground; hides the feet of both levels
    if guard:
        st.put("enemy_guard_v2", (-9.2, .6, 3.853), -math.pi / 2, action="idle")


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--source", default="build/blender")
    p.add_argument("--output", default="build/previews")
    p.add_argument("--shots", default="stone,props,guard,side,third")
    p.add_argument("--samples", type=int, default=48)
    p.add_argument("--scale", type=float, default=1)
    a = p.parse_args(argv)
    src, out = Path(a.source).resolve(), Path(a.output).resolve()
    out.mkdir(parents=True, exist_ok=True)
    res = (int(1600 * a.scale), int(900 * a.scale))
    guard = (src / "enemy_guard_v2.blend").exists()
    for shot in a.shots.split(","):
        st = Stage(src, res, a.samples)
        if shot == "stone":
            st.sun(SUN)
            st.floor()
            for n, x, yaw in (("straight", 6.6, 0), ("fill", 3.2, 0), ("end", 1.0, 0), ("ramp", -2.6, 0)):
                st.put("stage1_terrace_" + n, (x, 0, 0), yaw)
            st.put("stage1_jump_block", (-7.0, .6, 0))
            st.shoot(out / "01_ko_elemek.png", (-9.5, 17.5, 8.2), (.3, 0, 1.2), 42)
        elif shot == "detail":
            st.sun(SUN)
            st.floor()
            st.put("stage1_terrace_straight", (2, 0, 0))
            st.put("stage1_terrace_end", (-.5, 0, 0))
            st.shoot(out / "02_ko_kozelrol.png", (-3.2, 7.6, 4.6), (.6, 1.6, 2.1), 46)
        elif shot == "props":
            st.sun(SUN)
            st.floor()
            st.put("stage1_banner_v2", (1.5, 0, 0), .25)
            st.put("stage1_crate_v2", (-1.4, .4, 0), .45)
            st.put("stage1_crate_v2", (-3.4, -.4, 0), -.3)
            st.shoot(out / "03_zaszlo_lada.png", (-.7, 12.5, 2.9), (-.7, 0, 2.0), 46)
        elif shot == "guard" and guard:
            st.sun(SUN)
            st.floor()
            for i, yaw in enumerate((0, math.radians(-55), math.radians(-90), math.pi)):
                st.put("enemy_guard_v2", (2.4 - 1.6 * i, 0, 0), yaw, action="idle")
            st.shoot(out / "04_or.png", (0, 8.5, 1.5), (0, 0, .95), 41)
        elif shot in POSES and guard:
            st.sun(SUN)
            st.floor()
            name, poses = POSES[shot]
            step = 2.3 if len(poses) > 3 else 2.7
            for i, (act, frame, yaw) in enumerate(poses):
                x = ((len(poses) - 1) / 2 - i) * step
                st.put("enemy_guard_v2", (x, 0, 0), math.radians(yaw), frame, act)
            st.shoot(out / name, (0, 12, 2.6), (0, 0, 1.0), 40)
        elif shot == "side":
            st.sun(SUN)
            track(st, guard)
            st.shoot(out / "06_oldalnezet.png", (-4.0, 26, 5.6), (-4.0, 0, 4.0), 50)
        elif shot == "third":
            st.sun((-.35, -.55, -.62))
            track(st, guard)
            st.shoot(out / "07_harmadik_szemely.png", (8.6, .9, 6.0), (-6, -.1, 3.0), 30)


main()
