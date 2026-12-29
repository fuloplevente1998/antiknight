"""Shared 1024 px atlases of the stage-one v2 kit, painted with numpy only.

Everything is original procedural artwork. Writes for each atlas
  <name>_color.png, <name>_normal.png, <name>_orm.png
The colour maps stay bright: hue shifts, joint shadow and edge light come from
the vertex colours that stage1_v2_kit.py stores in every mesh.
"""
import math

import bpy
import numpy as np

N = 1024
# Regions in pixels, top-left origin: x0, y0, x1, y1.
KIT = {
    "stone": (0, 0, 640, 640),        # 4 x 4 m at 160 px/m
    "paving": (0, 640, 640, 1024),    # 4 x 2.4 m
    "oak": (640, 0, 1024, 320),       # grain runs along u
    "iron": (640, 320, 832, 512),
    "gold": (832, 320, 1024, 512),
    "banner": (640, 512, 1024, 1024), # cloth with border and lily
}
GUARD = {
    "steel": (0, 0, 512, 512),
    "cloth": (512, 0, 1024, 512),     # tabard: blue field, gold hem
    "shield": (0, 512, 512, 1024),
    "mail": (512, 512, 768, 768),
    "leather": (768, 512, 1024, 768),
    "gold": (512, 768, 768, 1024),
    "plume": (768, 768, 1024, 1024),
}


def rgb(hexa):
    return np.array([int(hexa[i:i + 2], 16) / 255 for i in (1, 3, 5)], np.float32)


def blur(a, s):
    """Gaussian blur through FFT; edges wrap, so textures stay tileable."""
    if s <= 0:
        return a
    fy = np.fft.fftfreq(a.shape[0])[:, None]
    fx = np.fft.rfftfreq(a.shape[1])[None]
    g = np.exp(-2 * (math.pi * s) ** 2 * (fx * fx + fy * fy))
    return np.fft.irfft2(np.fft.rfft2(a) * g, a.shape).astype(np.float32)


def noise(rng, h, w, s, sx=None):
    """Smooth noise, zero mean and unit deviation; sx stretches it along u."""
    a = rng.normal(size=(h, w))
    fy = np.fft.fftfreq(h)[:, None]
    fx = np.fft.rfftfreq(w)[None]
    g = np.exp(-2 * math.pi ** 2 * ((s * fy) ** 2 + ((sx or s) * fx) ** 2))
    a = np.fft.irfft2(np.fft.rfft2(a) * g, (h, w))
    return ((a - a.mean()) / a.std()).astype(np.float32)


def mix(a, b, t):
    t = np.clip(t, 0, 1)[..., None]
    return a * (1 - t) + b * t


def spline(points, closed=True, step=8):
    p = np.array(points, float)
    n = len(p)
    out = []
    for i in range(n if closed else n - 1):
        a, b, c, d = (p[(i + k) % n] if closed else p[min(max(i + k, 0), n - 1)] for k in (-1, 0, 1, 2))
        for t in np.arange(step) / step:
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                             + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out)


def lily_parts(step=4):
    """Own heraldic lily, unit height, centred; list of closed outlines."""
    petal = spline([(0, .5), (.075, .36), (.125, .2), (.085, .03), (.05, -.09),
                    (-.05, -.09), (-.085, .03), (-.125, .2), (-.075, .36)], step=step)
    side = [(.075, -.09), (.105, .04), (.19, .17), (.31, .215), (.405, .15), (.425, .03),
            (.365, -.045), (.335, .025), (.275, .055), (.205, -.01), (.165, -.09)]
    tail = [(.055, -.17), (.09, -.27), (.17, -.345), (.255, -.335), (.215, -.275), (.17, -.17)]
    stem = spline([(.05, -.17), (.075, -.31), (0, -.5), (-.075, -.31), (-.05, -.17)], step=step)
    band = np.array([(-.205, -.085), (-.205, -.175), (.205, -.175), (.205, -.085)])
    out = [petal, stem, band]
    for part in (side, tail):
        s = spline(part, step=step)
        out += [s, (s * (-1, 1))[::-1]]
    return out


def fill(h, w, poly):
    """Even-odd raster of one outline given in pixels."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    inside = np.zeros((h, w), bool)
    p = np.asarray(poly)
    for (x0, y0), (x1, y1) in zip(p, np.roll(p, -1, 0)):
        if y0 == y1:
            continue
        inside ^= ((yy < y0) != (yy < y1)) & (xx < (x1 - x0) * (yy - y0) / (y1 - y0) + x0)
    return inside.astype(np.float32)


def lily_mask(h, w, size, cx, cy, width, height):
    """Lily of width x height metres on a cloth of size metres, in pixels."""
    m = np.zeros((h, w), np.float32)
    sx, sy = w / size[0], h / size[1]
    for part in lily_parts(8):
        m = np.maximum(m, fill(h, w, part * (width / .85 * sx, -height * sy) + (cx * sx, cy * sy)))
    return m


class Atlas:
    def __init__(self, regions):
        self.regions = regions
        self.color = np.ones((N, N, 3), np.float32)
        self.height = np.zeros((N, N), np.float32)
        self.orm = np.ones((N, N, 3), np.float32) * (1, .85, 0)

    def put(self, name, color, height, rough, metal):
        x0, y0, x1, y1 = self.regions[name]
        s = np.s_[y0:y1, x0:x1]
        self.color[s] = np.clip(color, 0, 1)
        self.height[s] = height - height.mean()
        self.orm[s] = np.stack([np.ones_like(height), np.clip(rough + 0 * height, .05, 1),
                                np.clip(metal + 0 * height, 0, 1)], -1)

    def size(self, name):
        x0, y0, x1, y1 = self.regions[name]
        return y1 - y0, x1 - x0

    def save(self, folder, name):
        gy, gx = np.gradient(self.height)
        for x0, y0, x1, y1 in self.regions.values():      # no ridge between regions
            gx[y0:y1, [x0, x1 - 1]] = 0
            gy[[y0, y1 - 1], x0:x1] = 0
        n = np.stack([-gx, gy, np.ones_like(gx)], -1)
        n /= np.linalg.norm(n, axis=-1, keepdims=True)
        paths = {}
        for kind, data in (("color", self.color), ("normal", n * .5 + .5), ("orm", self.orm)):
            img = bpy.data.images.new(name + "_" + kind, N, N, alpha=False)
            img.colorspace_settings.name = "sRGB" if kind == "color" else "Non-Color"
            rgba = np.ones((N, N, 4), np.float32)
            rgba[..., :3] = data[::-1]
            img.pixels.foreach_set(rgba.ravel())
            path = str(folder / f"{name}_{kind}.png")
            img.filepath_raw = path
            img.file_format = "PNG"
            img.save()
            paths[kind] = path
        return paths


def stone(rng, h, w, light, warm, cool, pits=1.0, dull=.40):
    """Hand-painted limestone: broad tone clouds, soft dressing, a few pits, cracks."""
    cloud, mid, fine = noise(rng, h, w, 45), noise(rng, h, w, 13), noise(rng, h, w, 1.6)
    c = mix(rgb(light), rgb(warm), .38 + .26 * cloud + .12 * mid)
    c = mix(c, rgb(cool), dull * np.clip(mid * .6 - cloud * .5 - .75, 0, 1))
    tool = noise(rng, h, w, 4.5)
    hole = np.clip(noise(rng, h, w, 1.7) - 2.75, 0, 1) * pits
    vein = np.abs(noise(rng, h, w, 26) + .22 * noise(rng, h, w, 5))
    crack = np.clip(1 - vein / .022, 0, 1) * np.clip(noise(rng, h, w, 40) - .75, 0, 1)
    c = c * (1 + .016 * fine + .02 * tool)[..., None]
    c = mix(c, rgb("#8a6442"), .55 * np.clip(hole * 1.6, 0, 1) + .6 * crack)
    height = 2.4 * mid + .3 * fine + .75 * tool - 5 * hole - 3.2 * crack
    return c, height * .62, .86 + .03 * fine


def oak(rng, h, w):
    grain, broad = noise(rng, h, w, 1.5, 70), noise(rng, h, w, 9, 120)
    ring = np.sin(broad * 5 + np.linspace(0, 14, h)[:, None])
    c = mix(rgb("#c98f5c"), rgb("#8a5834"), .45 + .2 * grain + .22 * ring)
    crack = np.clip(noise(rng, h, w, 1.3, 40) - 2.0, 0, 1)
    c = mix(c, rgb("#3c2415"), crack * 1.2)
    return c, .5 * grain + .35 * ring - 2.2 * crack, .74 + .04 * grain


def metal(rng, h, w, light, dark, rough):
    cloud, fine = noise(rng, h, w, 18), noise(rng, h, w, 1.2, 5)
    dent = noise(rng, h, w, 9)
    c = mix(rgb(light), rgb(dark), .38 + .2 * cloud + .05 * fine)
    return c, .75 * dent + .12 * fine, rough + .06 * cloud


def cloth(rng, h, w, light, dark):
    yy, xx = np.mgrid[0:h, 0:w]
    weave = np.sin(xx * math.pi / 2) * np.sin(yy * math.pi / 2)
    cloud = noise(rng, h, w, 22)
    c = mix(rgb(light), rgb(dark), .4 + .05 * cloud + .05 * weave)
    return c, .22 * weave + .6 * noise(rng, h, w, 14), .88


def heraldic(rng, h, w, light, dark, size, hem=0, lily=None):
    """Cloth of size metres with a gold hem, a fine inner line and one lily."""
    c, height, rough = cloth(rng, h, w, light, dark)
    yy, xx = np.mgrid[0:h, 0:w]
    ex, ey = np.minimum(xx, w - 1 - xx) * size[0] / w, np.minimum(yy, h - 1 - yy) * size[1] / h
    edge = np.minimum(ex, ey)
    mask = ((edge < hem) | ((edge > hem * 1.7) & (edge < hem * 2.0))).astype(np.float32) if hem else 0 * c[..., 0]
    if lily:
        mask = np.maximum(mask, lily_mask(h, w, size, *lily))
    mask = blur(mask, .7)
    soft = blur(mask, 2.2)
    stitch = .5 + .5 * np.sin((xx + yy) * .9)
    gold = mix(rgb("#ffd362"), rgb("#c98a22"), .15 + .25 * stitch + .9 * (1 - soft))
    c = c * (1 - .6 * np.clip(blur(mask, 5) - mask, 0, 1))[..., None]
    return mix(c, gold, mask), height + 5 * soft + .35 * stitch * mask, rough * (1 - mask) + .48 * mask, mask * .3


def paint_kit(folder):
    a, rng = Atlas(KIT), np.random.default_rng(1401)
    a.put("stone", *stone(rng, *a.size("stone"), "#eccdaa", "#cda07a", "#a97c5a"), 0)
    a.put("paving", *stone(rng, *a.size("paving"), "#fbdfb0", "#eec994", "#d0a06c", .4, .15), 0)
    a.put("oak", *oak(rng, *a.size("oak")), 0)
    a.put("iron", *metal(rng, *a.size("iron"), "#6d625c", "#3a3230", .52), .8)
    a.put("gold", *metal(rng, *a.size("gold"), "#ffd06a", "#dd9a2c", .34), .85)
    h, w = a.size("banner")
    a.put("banner", *heraldic(rng, h, w, "#c81c25", "#a81119", (.8, 1.95), .045, (.4, .86, .52, .84)))
    return a.save(folder, "stage1_kit_atlas")


def paint_guard(folder):
    a, rng = Atlas(GUARD), np.random.default_rng(77)
    h, w = a.size("steel")                       # satin plate, no streaks or dents
    broad = noise(rng, h, w, 34)
    a.put("steel", mix(rgb("#bccbe2"), rgb("#94a6c4"), .42 + .13 * broad), .8 * broad, .40 + .03 * broad, .62)
    h, w = a.size("cloth")
    a.put("cloth", *heraldic(rng, h, w, "#2c61b4", "#173c80", (.42, .46), .03))
    h, w = a.size("shield")
    a.put("shield", *heraldic(rng, h, w, "#3673d2", "#2459ae", (.62, .95), 0, (.31, .42, .36, .52)))
    h, w = a.size("mail")
    yy, xx = np.mgrid[0:h, 0:w]
    ring = np.sin(xx * math.pi / 8 + (yy // 8 % 2) * math.pi / 2 * 2) * np.sin(yy * math.pi / 8)
    a.put("mail", mix(rgb("#4a5361"), rgb("#8c98a8"), .5 + .5 * ring), 1.6 * ring, .5, .7)
    a.put("leather", *metal(rng, *a.size("leather"), "#7d5133", "#4d2f1d", .78), 0)
    a.put("gold", *metal(rng, *a.size("gold"), "#ffd06a", "#dd9a2c", .34), .85)
    h, w = a.size("plume")
    c, height, _ = oak(rng, h, w)
    strand = noise(rng, h, w, 2, 60)
    a.put("plume", mix(rgb("#3c78d8"), rgb("#1b4390"), .45 + .28 * strand), strand * .9, .8, 0)
    return a.save(folder, "enemy_guard_v2")
