"""Grows the trees and breaks the rocks in Blender.

    v/bin/python tools/blend_woods.py assets

Needles and leaves are modelled one by one and photographed onto needles.png
and birch.png, with a strip of bark below them, so that a near tree is drawn in
one go. The finished trees are photographed in turn for the distance: there a
single picture that faces the camera, far_fir.png or far_birch.png, is a tree. Meshes go to props/woods.glb; y up,
metres, feet on the ground.
"""
import math
import os
import random
import sys
import tempfile

import bpy
import addon_utils
import numpy as np
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

import blend_house as h

V = Vector
OUT = os.path.abspath(sys.argv[-1])
TMP = tempfile.mkdtemp()
GOLD = math.pi * (3 - math.sqrt(5))


# --- Photographs -------------------------------------------------------------------

def studio():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    addon_utils.enable("cycles")
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.samples = 48
    s.cycles.use_denoising = False
    s.cycles.max_bounces = 3
    s.cycles.transparent_max_bounces = 40
    s.cycles.seed = 3
    s.render.film_transparent = True
    s.view_settings.view_transform = "Standard"
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    w = bpy.data.worlds.new("sky")
    s.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    return s


def painted():
    """Dull stuff in the colour of its corners."""
    m = bpy.data.materials.new("paint")
    m.use_nodes = True
    n = m.node_tree
    a = n.nodes.new("ShaderNodeVertexColor")
    a.layer_name = "Color"
    b = n.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 1.0
    b.inputs["Specular IOR Level"].default_value = 0.0
    n.links.new(a.outputs[0], b.inputs["Base Color"])
    return m


def shoot(scene, at, look, up, wide, tall, px, py, name):
    """Straight view of `wide` by `tall`; returns rows from the top, 0..1."""
    cam = bpy.data.cameras.new("eye")
    cam.type = "ORTHO"
    cam.ortho_scale = max(wide, tall)
    cam.clip_end = 200
    o = bpy.data.objects.new("eye", cam)
    z = -V(look).normalized()
    x = V(up).cross(z).normalized()
    o.matrix_world = Matrix.Translation(V(at)) @ Matrix((x, z.cross(x), z)).transposed().to_4x4()
    scene.collection.objects.link(o)
    scene.camera = o
    r = scene.render
    r.resolution_x, r.resolution_y, r.resolution_percentage = px, py, 100
    r.filepath = os.path.join(TMP, name + ".png")
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(o)
    return load(r.filepath)


def load(path):
    im = bpy.data.images.load(path, check_existing=False)
    im.colorspace_settings.name = "Non-Color"
    im.alpha_mode = "CHANNEL_PACKED"
    a = np.empty(im.size[0] * im.size[1] * 4, np.float32)
    im.pixels.foreach_get(a)
    a = a.reshape(im.size[1], im.size[0], 4)[::-1].copy()
    bpy.data.images.remove(im)
    return a


def store(a, name, jpg=False):
    im = bpy.data.images.new(name, a.shape[1], a.shape[0], alpha=not jpg)
    im.colorspace_settings.name = "Non-Color"
    im.alpha_mode = "CHANNEL_PACKED"
    im.pixels.foreach_set(np.clip(a[::-1], 0, 1).astype(np.float32).ravel())
    im.filepath_raw = os.path.join(OUT, "textures", name)
    im.file_format = "JPEG" if jpg else "PNG"
    im.save()


def bleed(a, rounds=24):
    """Colour runs out under the clear parts, so far pictures get no dark rim."""
    rgb, k = a[..., :3].copy(), a[..., 3] > 0.25
    rgb[~k] = 0
    mean = rgb[k].mean(0)
    for _ in range(rounds):
        s, n = np.zeros_like(rgb), np.zeros(k.shape, np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            kk = np.roll(k, (dy, dx), (0, 1))
            s += np.roll(rgb, (dy, dx), (0, 1)) * kk[..., None]
            n += kk
        new = ~k & (n > 0)
        rgb[new] = s[new] / n[new][:, None]
        k = k | new
    rgb[~k] = mean
    a[..., :3] = rgb
    return a


class Twigs:
    """Thin things by the thousand, each a triangle or two."""

    def __init__(self):
        self.v, self.f, self.c = [], [], []

    def tri(self, a, b, c, tone):
        n = len(self.v)
        self.v += [a, b, c]
        self.f.append((n, n + 1, n + 2))
        self.c.append(tone)

    def stick(self, pts, r0, r1, tone):
        pts = [V(p) for p in pts]
        for i, (a, b) in enumerate(zip(pts, pts[1:])):
            d = (b - a).normalized()
            x = d.cross(V((0, 0, 1)))
            x = x.normalized() if x.length > 0.01 else V((1, 0, 0))
            y = x.cross(d)
            q0, q1 = r0 + (r1 - r0) * i / (len(pts) - 1), r0 + (r1 - r0) * (i + 1) / (len(pts) - 1)
            for k in range(4):
                e0, e1 = [x * math.cos(t) + y * math.sin(t) for t in (k * math.pi / 2, (k + 1) * math.pi / 2)]
                self.tri(a + e0 * q0, b + e0 * q1, b + e1 * q1, tone)
                self.tri(a + e0 * q0, b + e1 * q1, a + e1 * q0, tone)

    def needles(self, pts, long, gap, rnd, dark, light, width=0.0042, lean=0.9):
        pts = [V(p) for p in pts]
        total = sum((b - a).length for a, b in zip(pts, pts[1:]))
        run = 0.0
        for a, b in zip(pts, pts[1:]):
            d = (b - a).normalized()
            x = d.cross(V((0, 0, 1)))
            x = x.normalized() if x.length > 0.01 else V((1, 0, 0))
            y = x.cross(d)
            s = 0.0
            while s < (b - a).length:
                p = a + d * s
                t = (run + s) / total
                w = rnd.random() * 2 * math.pi
                o = x * math.cos(w) + y * math.sin(w) * 0.7
                e = (o + d * lean * rnd.uniform(0.7, 1.3)).normalized()
                q = p + e * long * rnd.uniform(0.75, 1.15) * (1.0 - 0.35 * max(0, t - 0.8) * 5)
                side = e.cross(V((0, 0, 1))).normalized() * width
                k = min(1.0, max(0.0, t * 0.75 + rnd.uniform(-0.2, 0.3)))
                self.tri(p - side, p + side, q, tuple(dark[i] + (light[i] - dark[i]) * k for i in range(3)))
                s += gap
            run += (b - a).length

    def put(self, scene, mat):
        me = bpy.data.meshes.new("twigs")
        me.from_pydata(self.v, [], self.f)
        col = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
        col.data.foreach_set("color", np.repeat(np.array([(*c, 1.0) for c in self.c], np.float32), 3, 0).ravel())
        me.materials.append(mat)
        o = bpy.data.objects.new("twigs", me)
        scene.collection.objects.link(o)
        return o


BROWN = (0.135, 0.075, 0.042)
DARK, LIGHT = (0.030, 0.068, 0.026), (0.115, 0.185, 0.058)


def bough(rnd):
    """A spruce bough a metre long, flat on the table, tip up the page."""
    t = Twigs()
    spine = [V((0.012 * math.sin(i * 1.3), i / 10, 0.0)) for i in range(11)]
    t.stick(spine, 0.011, 0.003, BROWN)
    t.needles(spine[3:], 0.040, 0.0012, rnd, DARK, LIGHT)
    n = 11
    for i in range(n):
        q = 0.05 + 0.88 * i / (n - 1)
        for s in (-1, 1):
            at = V((0.0, q + rnd.uniform(-0.018, 0.018), 0))
            long = (0.44 * (1 - q) ** 0.80 * min(1.0, 0.55 + q * 2.6) + 0.03) * rnd.uniform(0.70, 1.12)
            a = math.radians(62 - 22 * q + rnd.uniform(-7, 7))
            d = V((s * math.sin(a), math.cos(a), 0))
            pts = [at + d * long * k / 5 + V((0, 0.16 * long * (k / 5) ** 2, -0.10 * long * (k / 5) ** 2)) for k in range(6)]
            t.stick(pts, 0.0055, 0.002, BROWN)
            t.needles(pts, 0.027, 0.0014, rnd, DARK, LIGHT, 0.0038, 1.2)
            m = int(long / 0.060)
            for j in range(1, m):
                k = j / m
                p = pts[0].lerp(pts[-1], k)
                for e in (-1, 1):
                    b = a + e * math.radians(rnd.uniform(38, 55))
                    l2 = min(long * 0.34, 0.085) * (1 - k * 0.6) * rnd.uniform(0.6, 1.15)
                    d2 = V((s * math.sin(b), math.cos(b), -0.15))
                    tw = [p, p + d2 * l2 * 0.5, p + d2 * l2 + V((0, 0.02, 0))]
                    t.stick(tw, 0.003, 0.0015, BROWN)
                    t.needles(tw, 0.023, 0.0017, rnd, DARK, LIGHT, 0.0036, 1.3)
    return t


def tuft(rnd):
    """A head of pine needles, seen from the side; one metre across."""
    t = Twigs()
    dark, light = (0.040, 0.078, 0.040), (0.130, 0.195, 0.082)
    for i in range(54):
        a = math.radians(-118 + 236 * (i * 0.618 % 1.0) + rnd.uniform(-5, 5))
        long = rnd.uniform(0.10, 0.40) * (1.0 if abs(a) < 1.3 else 0.85)
        z = rnd.uniform(-0.2, 0.2)
        pts = [V((0, -0.12, 0)), V((math.sin(a) * long * 0.55, -0.12 + math.cos(a) * long * 0.38, z * 0.5)), V((math.sin(a) * long, -0.12 + math.cos(a) * long * 0.9 + 0.05, z))]
        t.stick(pts, 0.006, 0.003, (0.11, 0.07, 0.04))
        t.needles(pts, 0.090, 0.0031, rnd, dark, light, 0.0042, 1.1)
    return t


def snag(rnd):
    """Dead twigs from low on a trunk."""
    t = Twigs()
    grey = (0.20, 0.17, 0.14)
    spine = [V((0.03 * math.sin(i * 1.1), i / 8, 0)) for i in range(9)]
    t.stick(spine, 0.016, 0.004, grey)
    for i in range(9):
        s = 1 if i % 2 else -1
        q = 0.15 + i * 0.09
        l = 0.32 * (1.05 - q) + 0.05
        p = V((0, q, 0))
        e = p + V((s * l * 0.8, l * 0.6, 0))
        t.stick([p, p.lerp(e, 0.5) + V((0, -0.01, 0)), e], 0.008, 0.003, grey)
        t.stick([p.lerp(e, 0.5), p.lerp(e, 0.5) + V((s * l * 0.15, l * 0.42, 0))], 0.005, 0.002, grey)
    return t


def spray(rnd):
    """A spray of birch: fine twigs that hang, a leaf at every joint."""
    t = Twigs()
    for i in range(23):
        a = GOLD * i
        r = 0.44 * math.sqrt((i + 0.6) / 23)
        root = V((math.cos(a) * r * 0.25, 0.14 + math.sin(a) * r * 0.25, 0))
        tip = V((math.cos(a) * r, math.sin(a) * r * 0.92 - 0.02, rnd.uniform(-0.2, 0.2)))
        pts = [root.lerp(tip, k / 5) + V((0, 0.05 * math.sin(k / 5 * math.pi), 0)) for k in range(6)]
        t.stick(pts, 0.004, 0.0015, (0.16, 0.09, 0.06))
        for k in range(15):
            p = root.lerp(tip, 0.25 + 0.75 * k / 14) + V((rnd.uniform(-0.035, 0.035), rnd.uniform(-0.035, 0.035), rnd.uniform(-0.05, 0.05)))
            b = rnd.uniform(-2.4, 2.4)
            d = V((math.sin(b), -abs(math.cos(b)) * 0.8 - 0.2, rnd.uniform(-0.5, 0.5))).normalized()
            x = d.cross(V((rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), 1))).normalized()
            l = rnd.uniform(0.050, 0.072)
            fold = x.cross(d) * l * 0.14
            g = rnd.uniform(0.72, 1.25)
            tone = (0.155 * g, 0.215 * g, 0.045 * g)
            lo = tuple(c * 0.78 for c in tone)
            for s, c in ((1, tone), (-1, lo)):
                w1, w2 = p + d * l * 0.32 + x * s * l * 0.37 + fold, p + d * l * 0.62 + x * s * l * 0.24 + fold
                t.tri(p, p + d * l, w1, c)
                t.tri(p + d * l, w2, w1, c)
    return t


# Parts of the two sheets in pixels: x, y, width, height. A strip of bark is
# three metres long, lies on its side and goes round half the trunk.
NEEDLES, LEAVES = (768, 896), (512, 704)
AREA = {"bark": (0, 640, 768, 256), "leaf": (0, 0, 512, 512), "white": (0, 512, 512, 192), "bough": (0, 0, 512, 640), "tuft": (512, 0, 256, 256), "snag": (512, 256, 256, 384)}


def photographs():
    s = studio()
    mat = painted()
    sheet = np.zeros((NEEDLES[1], NEEDLES[0], 4), np.float32)
    rnd = random.Random("needles")
    for name, make, frame in (("bough", bough, (-0.452, -0.01, 0.904, 1.13)), ("tuft", tuft, (-0.46, -0.36, 0.92, 0.92)), ("snag", snag, (-0.34, -0.01, 0.68, 1.02))):
        o = make(rnd).put(s, mat)
        x, y, w, t = AREA[name]
        a = shoot(s, (frame[0] + frame[2] / 2, frame[1] + frame[3] / 2, 5), (0, 0, -1), (0, 1, 0), frame[2], frame[3], w, t, name)
        sheet[y:y + t, x:x + w] = a
        bpy.data.objects.remove(o)
    wood = np.rot90(load(os.path.join(OUT, "textures", "bark.jpg")))
    sheet[640:896] = np.concatenate([wood, wood], 1)[128:384, :768]
    sheet[640:896, :, 3] = 1
    store(bleed(sheet), "needles.png")
    o = spray(random.Random("spray")).put(s, mat)
    sheet = np.zeros((LEAVES[1], LEAVES[0], 4), np.float32)
    sheet[:512] = shoot(s, (0, 0, 5), (0, 0, -1), (0, 1, 0), 1.0, 1.0, 512, 512, "spray")
    bpy.data.objects.remove(o)
    # Bark of a birch: white paper with dark slits, black and torn near knots.
    r = np.random.default_rng(5)
    H, W = 512, 256
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    soft = sum(np.cos(2 * np.pi * (xx * kx / W + yy * ky / H) + p) / (1 + abs(kx) + abs(ky) * 0.3) for kx, ky, p in [(int(r.integers(-3, 4)), int(r.integers(-24, 25)), r.uniform(0, 6)) for _ in range(40)])
    soft = (soft - soft.min()) / (soft.max() - soft.min())
    ink = np.zeros((H, W), np.float32)
    for _ in range(150):
        cy, cx, l, t = r.integers(0, H), r.integers(0, W), r.uniform(5, 42), r.uniform(0.7, 2.1)
        dx, dy = np.abs((xx - cx + W / 2) % W - W / 2), np.abs((yy - cy + H / 2) % H - H / 2)
        ink = np.maximum(ink, np.clip(1.5 - (dx / l) ** 2 - (dy / t) ** 2, 0, 1) * r.uniform(0.35, 0.95))
    for _ in range(7):
        cy, cx, l = r.integers(0, H), r.integers(0, W), r.uniform(9, 24)
        dx, dy = np.abs((xx - cx + W / 2) % W - W / 2), (yy - cy + H / 2) % H - H / 2
        ink = np.maximum(ink, np.clip(1.6 - (dx / (l * 1.5)) ** 2 + np.sin(xx * 0.5) * 0.16 * np.sin(yy * 0.3) - (dy / (l * 0.5)) ** 2 + (soft - 0.5), 0, 1))
    fine = r.uniform(-0.03, 0.03, (H, 1)) + r.uniform(-0.025, 0.025, (H, W))
    lum = 0.74 + soft * 0.16 + fine
    a = np.ones((H, W, 4), np.float32)
    for i, (c, k) in enumerate(zip((1.0, 0.975, 0.925), (0.12, 0.10, 0.09))):
        a[..., i] = lum * c * (1 - ink) + k * ink
    store(a, "birchbark.jpg", True)
    wide = np.concatenate([np.rot90(a), np.rot90(a)], 0)[:192]
    sheet[512:] = wide
    store(bleed(sheet), "birch.png")


# --- Trees -------------------------------------------------------------------------

class Tree:
    def __init__(self):
        self.v, self.n, self.uv, self.c, self.f, self.m = [], [], [], [], [], []

    def quad(self, mat, pts, uv, tone, normals):
        """tone: (shade, sway) for each corner."""
        b = len(self.v)
        self.v += [V(p) for p in pts]
        self.n += [V(n).normalized() for n in normals]
        self.uv += uv
        self.c += tone
        self.f.append(tuple(range(b, b + len(pts))))
        self.m.append(mat)

    def tube(self, mat, bark, pts, rad, k=8, tone=lambda y: 1.0, rough=0.0, flare=0.0):
        """Trunks are measured by height, boughs along their run."""
        pts = [V(p) for p in pts]
        b, run = len(self.v), 0.0
        upright = pts[-1].y - pts[0].y > 4
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            x = d.cross(V((0, 0, 1)))
            x = x.normalized() if x.length > 0.05 else V((1, 0, 0))
            y = x.cross(d)
            run += (p - pts[i - 1]).length if i else 0.0
            for j in range(k + 1):
                a = 2 * math.pi * (j % k) / k
                e = x * math.cos(a) + y * math.sin(a)
                # Roots run out from the foot.
                r = rad[i] * (1 + flare * max(0.0, 1 - i / 2) * (0.25 + 0.75 * math.sin(a * 3 + 0.7)) + rough * noise.noise(p * 1.7 + e * 2))
                self.v.append(p + e * r)
                self.n.append(e + V((0, 0.25, 0)))
                # There and back again, so that no seam shows.
                self.uv.append(area(bark, fold((p.y if upright else run) / 3), fold(2 * j / k) * 0.98 + 0.01))
                self.c.append((tone(p.y), 0.0))
        for i in range(len(pts) - 1):
            for j in range(k):
                q = b + i * (k + 1) + j
                self.f.append((q, q + k + 1, q + k + 2, q + 1))
                self.m.append(mat)


def fold(x):
    x = abs(x) % 2
    return 2 - x if x > 1 else x


def rings(high, *ys):
    """Heights for a trunk, with one wherever its bark turns back."""
    return sorted({y for y in ys} | {3.0 * i for i in range(1, 5) if 3.0 * i < high * 0.9})


def area(name, u, v):
    """Point of a picture on the sheet: u across, v from its foot up."""
    x, y, w, t = AREA[name]
    if name not in ("bark", "white"):
        # Keep off the rim, or the neighbour shows through when far.
        u, v = (min(0.98, max(0.02, c)) for c in (u, v))
    wide, tall = LEAVES if name in ("leaf", "white") else NEEDLES
    return ((x + u * w) / wide, (y + (1 - v) * t) / tall)


def skyward(at, up=0.9):
    r = V((at.x, 0, at.z))
    return (r.normalized() if r.length > 1e-3 else V((0, 0, 0))) + V((0, up, 0))


def hang(t, at, yaw, long, wide, fall, lift, shade, segs, twist=0.0, curtain=True):
    """One bough: bends over its length, droops on both sides of its spine."""
    out = V((math.cos(yaw), 0, math.sin(yaw)))
    side = V((-out.z, 0, out.x))
    side = (side + V((0, twist, 0))).normalized()
    spine = []
    for i in range(segs + 1):
        q = i / segs
        spine.append(V(at) + out * long * q * (1 - 0.08 * q) + V((0, long * (fall * q + lift * q * q), 0)))
    tone = [(shade * (0.34 + 0.66 * min(1, (i / segs) * 1.25)), 0.15 + 0.85 * i / segs) for i in range(segs + 1)]
    for s in (-1, 1):
        # Breadth follows the picture; the edge hangs.
        edge = [p + side * s * wide * 0.5 - V((0, wide * 0.19, 0)) for p in spine]
        for i in range(segs):
            a, b = i / segs, (i + 1) / segs
            n = skyward(out, 1.0)
            m = n.normalized() + side * s * 0.4
            lo = lambda c: (c[0] * 0.84, c[1])
            t.quad("needles", [spine[i], spine[i + 1], edge[i + 1], edge[i]], [area("bough", 0.5, a), area("bough", 0.5, b), area("bough", 0.5 + s * 0.5, b), area("bough", 0.5 + s * 0.5, a)],
                   [tone[i], tone[i + 1], lo(tone[i + 1]), lo(tone[i])], [n, n, m, m])
    if curtain:
        # Twigs that hang under it close the gap to the bough below.
        a, b = spine[max(1, segs // 3)], spine[-1]
        d = V((0, -wide * 0.42, 0))
        k = (shade * 0.50, 0.5)
        t.quad("needles", [a, b, b + d * 0.35, a + d], [area("bough", 0.5, 0.30), area("bough", 0.5, 0.97), area("bough", 0.96, 0.97), area("bough", 0.96, 0.30)], [k, k, k, k], [skyward(out)] * 4)


def spruce(high, spread, count, seed, low=0.11):
    t, rnd = Tree(), random.Random(seed)
    bend = rnd.uniform(-0.06, 0.06)
    r = high * 0.021 + 0.02
    axis = lambda y: V((bend * math.sin(y / high * 3), y, 0.04 * math.sin(y / high * 4)))
    ys = rings(high, -0.3, 0.05, 0.4, 1.1, high * 0.97)
    t.tube("needles", "bark", [axis(y) for y in ys], [r * (1.02 - 0.96 * max(0, y) / high + 0.32 * max(0, 1 - max(0, y) / 0.4)) for y in ys], 8, lambda y: 0.55 + 0.25 * min(1, max(0, y) / 1.0) - 0.3 * max(0, y / high), 0.2, 0.35)
    # Dark heart, so that no sky shows through the crown.
    for k in range(2):
        a = k * math.pi / 2 + 0.4
        e = V((math.cos(a), 0, math.sin(a)))
        for s in (-1, 1):
            y0, y1 = high * (low + 0.07), high * 0.93
            w = spread * 0.52
            c = [(0.20, 0.12), (0.28, 0.2), (0.34, 0.2), (0.24, 0.12)]
            t.quad("needles", [axis(y0), axis(y1), axis(y1) + e * s * 0.1, axis(y0) + e * s * w], [area("bough", 0.5, 0.97), area("bough", 0.5, 0.12), area("bough", 0.5 + s * 0.12, 0.12), area("bough", 0.5 + s * 0.5, 0.97 - 0.5)], c, [skyward(e * s)] * 4)
    for i in range(count):
        q = min(1, max(0, (i + rnd.uniform(-0.5, 0.5)) / (count - 1)))
        y = high * (low + (0.955 - low) * q ** 0.90)
        yaw = i * GOLD + rnd.uniform(-0.35, 0.35)
        # Full in the lower third, thin and open above; some boughs are broken short.
        long = (spread * (1 - q) ** 0.88 * (0.80 + 0.20 * min(1, q / 0.12)) + 0.26) * rnd.uniform(0.78, 1.13)
        if rnd.random() < 0.10 and q < 0.8:
            long *= 0.6
        fall = -0.46 + 1.05 * q + rnd.uniform(-0.12, 0.12)
        lift = 0.30 * (1 - q) + 0.04
        wide = min(long * 0.90 + 0.12, 1.85)
        hang(t, axis(y), yaw, long, wide, fall, lift, (0.74 + 0.26 * q) * rnd.uniform(0.86, 1.0), 3 if q < 0.38 else 2, rnd.uniform(-0.22, 0.22), i % 2 == 0 and q < 0.7)
    # The leader.
    for k in range(2):
        e = V((math.cos(k * 1.57), 0, math.sin(k * 1.57))) * 0.24
        p = axis(high * 0.90)
        t.quad("needles", [p - e, p - e * 0.8 + V((0, high * 0.10 + 0.25, 0)), p + e * 0.8 + V((0, high * 0.10 + 0.25, 0)), p + e], [area("bough", 0.2, 0.45), area("bough", 0.2, 1), area("bough", 0.8, 1), area("bough", 0.8, 0.45)], [(0.8, 0.3), (1, 1), (1, 1), (0.8, 0.3)], [V((0.2, 1, 0.2))] * 4)
    for i in range(5):
        a = i * 2.2 + seed
        p = axis(high * low * (0.45 + 0.12 * i))
        d = V((math.cos(a), -0.12, math.sin(a)))
        e = V((0, 0.28, 0))
        t.quad("needles", [p - e, p + d * 0.95 - e, p + d * 0.95 + e, p + e], [area("snag", 0, 0), area("snag", 0, 1), area("snag", 1, 1), area("snag", 1, 0)], [(0.7, 0.12)] * 4, [skyward(d)] * 4)
    return t


def pine(high, seed):
    """A Scots pine: fox-red and bare below, flat clouds of needles on top."""
    t, rnd = Tree(), random.Random(seed)
    axis = lambda y: V((0.34 * math.sin(y / high * 2.6) * y / high, y, 0.22 * math.sin(y / high * 4.4 + 1) * y / high))
    ys = rings(high, -0.3, 0.05, 0.4, high * 0.22, high * 0.5, high * 0.92)
    trunk = len(t.v)
    t.tube("needles", "bark", [axis(y) for y in ys], [0.20 * (1.0 - 0.80 * (max(0, y) / high) ** 1.3 + 0.32 * max(0, 1 - max(0, y) / 0.4)) for y in ys], 8, lambda y: 0.66 + 0.25 * min(1, max(0, y)), 0.2, 0.35)
    limbs = 15
    for i in range(limbs):
        q = i / (limbs - 1)
        y = high * (0.48 + 0.45 * q)
        yaw = i * GOLD + 0.5
        long = (1.75 * math.sin(math.pi * (0.30 + 0.52 * q)) + 0.10) * rnd.uniform(0.72, 1.12)
        d = V((math.cos(yaw), 0, math.sin(yaw)))
        p = axis(y)
        if i % 2 == 0:
            t.tube("needles", "bark", [p, p + d * long * 0.45 + V((0, 0.02 * long, 0)), p + d * long * 0.82 + V((0, 0.26 * long, 0))], [0.055, 0.038, 0.015], 4, lambda y: 0.75, 0.1)
        n = 5
        for j in range(n):
            f = 0.30 + 0.72 * j / (n - 1)
            c = p + d * long * f + V((rnd.uniform(-0.36, 0.36), 0.05 + 0.17 * f * long + rnd.uniform(-0.16, 0.24), rnd.uniform(-0.36, 0.36)))
            size = rnd.uniform(0.54, 0.80)
            shade = (0.62 + 0.38 * f) * (0.80 + 0.20 * q) * rnd.uniform(0.86, 1.0)
            turn = rnd.random() * 3
            for k in range(2):
                e = V((math.cos(turn + k * 1.57), rnd.uniform(-0.3, 0.3), math.sin(turn + k * 1.57))) * size
                u = V((rnd.uniform(-0.25, 0.25), 0.72, rnd.uniform(-0.25, 0.25))) * size
                a, b = skyward(c - axis(y) - e * 0.4, 0.5), skyward(c - axis(y) + e * 0.4, 0.5)
                t.quad("needles", [c - e - u, c - e + u, c + e + u, c + e - u], [area("tuft", 0, 0), area("tuft", 0, 1), area("tuft", 1, 1), area("tuft", 1, 0)], [(shade * 0.60, 0.5), (shade, 1.0), (shade, 1.0), (shade * 0.60, 0.5)], [a, a + V((0, 0.9, 0)), b + V((0, 0.9, 0)), b])
            if j % 2 == 0:
                # A level card under the cloud keeps it whole from below.
                e, g = V((math.cos(turn), 0.1, math.sin(turn))) * size * 0.9, V((-math.sin(turn), 0.1, math.cos(turn))) * size * 0.9
                t.quad("needles", [c - e - g, c - e + g, c + e + g, c + e - g], [area("tuft", 0, 0), area("tuft", 0, 1), area("tuft", 1, 1), area("tuft", 1, 0)], [(shade * 0.55, 0.6)] * 4, [skyward(c)] * 4)
    # Higher up the bark is thin and red as a fox.
    for i in range(trunk, len(t.v)):
        if t.c[i][1] == 0.0:
            k, g = min(1, max(0, (t.v[i].y / high - 0.25) / 0.25)), t.c[i][0]
            g *= 1 + 0.12 * k
            t.c[i] = (g, g * (1 - 0.36 * k), g * (1 - 0.60 * k), 0.0)
    for i in range(3):
        p, a = axis(high * (0.24 + 0.07 * i)), i * 2.1 + 1
        d, e = V((math.cos(a), 0.1, math.sin(a))), V((0, 0.3, 0))
        t.quad("needles", [p - e, p + d - e, p + d + e, p + e], [area("snag", 0, 0), area("snag", 0, 1), area("snag", 1, 1), area("snag", 1, 0)], [(0.8, 0.12)] * 4, [skyward(d)] * 4)
    return t


def birch(high, seed):
    t, rnd = Tree(), random.Random(seed)
    axis = lambda y: V((0.30 * math.sin(y / high * 2.4), y, 0.16 * math.sin(y / high * 3.6)))
    ys = rings(high, -0.3, 0.05, 0.4, 1.4, high * 0.66, high * 0.93)
    # Black and cracked at the foot, white above.
    t.tube("leaves", "white", [axis(y) for y in ys], [0.155 * (1.0 - 0.93 * max(0, y) / high + 0.34 * max(0, 1 - max(0, y) / 0.4)) for y in ys], 8, lambda y: 0.30 if y < 0.1 else 0.62 if y < 0.5 else 0.95, 0.15, 0.35)
    limbs, sprays = 12, 6
    for i in range(limbs):
        q = (i + 0.5) / limbs
        y = 1.95 + (high * 0.90 - 1.95) * q
        yaw = i * GOLD + 1
        long = (1.75 * math.sin(math.pi * (0.20 + 0.72 * q)) + 0.22) * rnd.uniform(0.82, 1.15)
        d = V((math.cos(yaw), 0, math.sin(yaw)))
        p = axis(y)
        at = lambda f: p + d * long * f * (1 - 0.12 * f) + V((0, long * (0.95 * f - 0.55 * f * f), 0))
        t.tube("leaves", "white", [at(0), at(0.45), at(0.9)], [0.038, 0.022, 0.007], 3, lambda y: 0.6)
        for j in range(sprays):
            f = 0.20 + 0.84 * j / (sprays - 1)
            c = at(f) + V((rnd.uniform(-0.34, 0.34), rnd.uniform(-0.42, 0.16), rnd.uniform(-0.34, 0.34)))
            size = rnd.uniform(0.54, 0.78)
            out = (V((c.x - axis(c.y).x, 0, c.z - axis(c.y).z)).normalized() + V((rnd.uniform(-0.7, 0.7), rnd.uniform(-0.3, 0.5), rnd.uniform(-0.7, 0.7)))).normalized()
            x = out.cross(V((0, 1, 0))).normalized()
            u = x.cross(out)
            a = rnd.uniform(-0.5, 0.5)
            e, g = (x * math.cos(a) + u * math.sin(a)) * size, (u * math.cos(a) - x * math.sin(a)) * size * 1.08
            shade = (0.56 + 0.40 * f) * (0.80 + 0.20 * q) * rnd.uniform(0.88, 1.05)
            flip = rnd.random() < 0.5
            us = (1, 0) if flip else (0, 1)
            n = skyward(c - axis(c.y), 0.35)
            t.quad("leaves", [c - e - g, c - e + g, c + e + g, c + e - g], [area("leaf", us[0], 0), area("leaf", us[0], 1), area("leaf", us[1], 1), area("leaf", us[1], 0)], [(shade * 0.72, 1.0), (shade, 0.6), (shade, 0.6), (shade * 0.72, 1.0)], [n - V((0, 0.3, 0)), n + V((0, 0.5, 0)), n + V((0, 0.5, 0)), n - V((0, 0.3, 0))])
    return t


def shrub(seed):
    """Dwarf birch and bilberry, knee high."""
    t, rnd = Tree(), random.Random(seed)
    for i in range(15):
        a, q = i * GOLD, (i + 0.5) / 15
        c = V((math.cos(a) * 0.56 * math.sqrt(1 - q * 0.8), 0.20 + 0.50 * q, math.sin(a) * 0.56 * math.sqrt(1 - q * 0.8)))
        out = (V((c.x, 0.15 + q * 0.8, c.z)).normalized() + V((rnd.uniform(-0.4, 0.4), rnd.uniform(-0.2, 0.4), rnd.uniform(-0.4, 0.4)))).normalized()
        x = out.cross(V((0, 1, 0.01))).normalized()
        u = x.cross(out)
        b, s = rnd.random() * 6.3, rnd.uniform(0.34, 0.48)
        e, g = (x * math.cos(b) + u * math.sin(b)) * s, (u * math.cos(b) - x * math.sin(b)) * s
        k = (0.50 + 0.5 * q) * rnd.uniform(0.85, 1.0)
        n = skyward(c, 0.6)
        t.quad("leaves", [c - e - g, c - e + g, c + e + g, c + e - g], [area("leaf", 0, 0), area("leaf", 0, 1), area("leaf", 1, 1), area("leaf", 1, 0)], [(k, 0.6)] * 4, [n] * 4)
    for i in range(6):
        a = i * 1.05
        t.tube("leaves", "white", [V((0, -0.05, 0)), V((math.cos(a) * 0.40, 0.55, math.sin(a) * 0.40))], [0.016, 0.004], 3, lambda y: 0.25)
    return t


TREES = {
    "tree0": lambda: spruce(8.5, 2.25, 62, 11),
    "tree1": lambda: pine(8.4, 5),
    "tree2": lambda: spruce(10.5, 2.35, 70, 23, 0.14),
    "tree3": lambda: birch(6.9, 9),
}
# Height of the picture of each, from 0.3 below the ground, as in flora.gd; it
# is 4 wide to 7 high.
FRAME = {"tree0": 9.2, "tree1": 10.2, "tree2": 11.2, "tree3": 8.4}


def plant(t, name):
    """Into Blender's axes, with its own normals."""
    me = bpy.data.meshes.new(name)
    me.from_pydata([(v.x, -v.z, v.y) for v in t.v], [], t.f)
    names = list(dict.fromkeys(t.m))
    for n in names:
        me.materials.append(bpy.data.materials.get(n) or bpy.data.materials.new(n))
    uv = me.uv_layers.new(name="UVMap")
    col = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    for k, poly in enumerate(me.polygons):
        poly.material_index = names.index(t.m[k])
        poly.use_smooth = True
        for li in poly.loop_indices:
            i = me.loops[li].vertex_index
            uv.data[li].uv = (t.uv[i][0], 1.0 - t.uv[i][1])
            c = t.c[i]
            col.data[li].color = (c[0], c[0], c[0], c[1]) if len(c) == 2 else c
    me.normals_split_custom_set_from_vertices([(n.x, -n.z, n.y) for n in (q.normalized() for q in t.n)])
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def glowing(name, file):
    """Just the colour of the picture times its shade, for the far pictures."""
    m = bpy.data.materials.get(name)
    m.use_nodes = True
    n = m.node_tree
    n.nodes.clear()
    img = n.nodes.new("ShaderNodeTexImage")
    img.image = bpy.data.images.load(os.path.join(OUT, "textures", file))
    img.image.alpha_mode = "CHANNEL_PACKED"
    col = n.nodes.new("ShaderNodeVertexColor")
    col.layer_name = "Color"
    mul = n.nodes.new("ShaderNodeVectorMath")
    mul.operation = "MULTIPLY"
    em, out = n.nodes.new("ShaderNodeEmission"), n.nodes.new("ShaderNodeOutputMaterial")
    n.links.new(img.outputs[0], mul.inputs[0])
    n.links.new(col.outputs[0], mul.inputs[1])
    n.links.new(mul.outputs[0], em.inputs[0])
    k, mix, clear = n.nodes.new("ShaderNodeMath"), n.nodes.new("ShaderNodeMixShader"), n.nodes.new("ShaderNodeBsdfTransparent")
    k.operation = "GREATER_THAN"
    k.inputs[1].default_value = 0.4
    n.links.new(img.outputs[1], k.inputs[0])
    n.links.new(k.outputs[0], mix.inputs[0])
    n.links.new(clear.outputs[0], mix.inputs[1])
    n.links.new(em.outputs[0], mix.inputs[2])
    n.links.new(mix.outputs[0], out.inputs[0])


# --- Rocks -------------------------------------------------------------------------

def ball(n):
    """Even points over a cube blown up to a ball."""
    import bmesh
    b = bmesh.new()
    bmesh.ops.create_icosphere(b, subdivisions=n, radius=1.0)
    me = bpy.data.meshes.new("ball")
    b.to_mesh(me)
    b.free()
    return me


def rock(name, seed, kind, tris, far=0):
    rnd = random.Random(seed)
    me = ball(5)
    off = V((seed * 3.7, seed * 1.3, 5.1))
    cuts = []
    for i in range({"boulder": 15, "stone": 9, "slab": 8}[kind]):
        n = V((rnd.gauss(0, 1), rnd.uniform(-0.5, 1.1), rnd.gauss(0, 1))).normalized()
        cuts.append((n, rnd.uniform(0.62, 0.90)))
    bed = V((rnd.uniform(-0.35, 0.35), 1, rnd.uniform(-0.35, 0.35))).normalized()
    for v in me.vertices:
        d = v.co.normalized()
        if kind == "stone":
            # Standing stone: a squarish blade, broader below, its head broken aslant.
            e = 0.34
            p = V((math.copysign(abs(d.x) ** e, d.x), math.copysign(abs(d.y) ** 0.5, d.y), math.copysign(abs(d.z) ** e, d.z)))
            k = p.y * 0.5 + 0.5
            w = 1.0 - 0.30 * k ** 1.6
            top = 1.0 + p.x * 0.20 * (1 if seed % 2 else -1) * max(0, k - 0.6) * 2.5 - 0.16 * abs(p.x) * max(0, k - 0.8) * 5
            p = V((p.x * 0.42 * w + 0.07 * math.sin(k * 2.2 + seed), p.y * top, p.z * 0.25 * (1.0 - 0.25 * k)))
            q = p * 1.0
            f = 1 + 0.16 * noise.fractal(q * 1.5 + off, 1.0, 2.0, 3) + 0.035 * noise.noise(q * 9 + off)
            p = V((p.x * f, p.y, p.z * (f + 0.10 * noise.noise(V((q.x * 3, q.y * 0.8, 0)) + off))))
        else:
            far_ = 1.0
            for n, c in cuts:
                into = d.dot(n)
                if into > 0.05:
                    hit = c / into
                    # Broken faces meet in an edge that weather has rounded.
                    m = min(1, max(0, 0.5 + 0.5 * (far_ - hit) / 0.07))
                    far_ = far_ + (hit - far_) * m - 0.07 * m * (1 - m)
            p = d * far_ * 1.14
            p *= 1 + 0.13 * noise.fractal(p * 1.3 + off, 1.0, 2.0, 2)
            s = p.dot(bed) * 7.0 + noise.noise(p * 1.4 + off) * 1.3
            step = s - math.floor(s)
            p *= 1 + 0.030 * (min(1, step * 5) - step) + 0.030 * noise.fractal(p * 6 + off, 1.0, 2.0, 3)
            p = V((p.x, p.y * (0.80 if kind == "boulder" else 0.40), p.z * (1.0 if kind == "boulder" else 0.72)))
            if p.y < -0.34:
                p.y = -0.34 + (p.y + 0.34) * 0.3
        v.co = p
    me.update()
    fine = BVHTree.FromPolygons([v.co.copy() for v in me.vertices], [tuple(p.vertices) for p in me.polygons])
    o = bpy.data.objects.new("tmp", me)
    bpy.context.scene.collection.objects.link(o)
    sky = h.rays()
    for label, want in ((name, tris),) + (((name + "_far", far),) if far else ()):
        d = o.modifiers.new("less", "DECIMATE")
        d.ratio = want / len(me.polygons)
        low = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        o.modifiers.remove(d)
        t = Tree()
        cs = [v.co.copy() for v in low.vertices]
        fs = [tuple(p.vertices) for p in low.polygons]
        around = [[] for _ in cs]
        for f in fs:
            n = (cs[f[1]] - cs[f[0]]).cross(cs[f[2]] - cs[f[0]])
            for c in f:
                around[c].append(n)
        light = []
        for i, c in enumerate(cs):
            n = sum(around[i], V((0, 0, 0))).normalized()
            got = all_ = 0.0
            for r in sky:
                k = r.dot(n)
                if k <= 0.05:
                    continue
                all_ += k
                hit = fine.ray_cast(c + n * 0.03, r, 0.9)
                down = r.y < -0.05 and (-0.25 - c.y) / r.y < 1.2
                got += 0.0 if down else k if hit[0] is None else k * hit[3] / 0.9 * 0.7
            light.append(got / all_ if all_ else 1.0)
        for f in fs:
            n = (cs[f[1]] - cs[f[0]]).cross(cs[f[2]] - cs[f[0]])
            if n.length < 1e-9:
                continue
            u = n.normalized()
            # Laid on from the side each face looks to: one look at the picture is enough.
            ax = max(range(3), key=lambda k: abs(u[k]))
            pts, uvs, tones, ns = [], [], [], []
            for c in f:
                p = cs[c]
                m = sum((q for q in around[c] if q.normalized().dot(u) > 0.70), V((0, 0, 0)))
                m = m.normalized()
                a, b = [(p.z, -p.y), (p.x, p.z), (p.x, -p.y)][ax]
                spot, patch = noise.noise(p * 3.4 + off), noise.noise(p * 1.9 - off)
                g = 0.30 + 0.70 * light[c] ** 0.9
                col = V((0.90, 0.87, 0.80)).lerp(V((0.74, 0.74, 0.73)), min(1, max(0, 0.5 + patch * 1.4)))
                # Pale lichen in rings, moss where water lies, earth round the foot.
                col = col.lerp(V((1.0, 0.98, 0.82)), min(1, max(0, (spot - 0.12) * 4)) * 0.65)
                moss = min(1, max(0, (m.y + patch * 0.9 - 0.62) * 2.2)) * (0.42 if kind == "stone" else 0.72)
                col = col.lerp(V((0.40, 0.50, 0.17)), moss)
                foot = min(1, max(0, (p.y - (-0.72 if kind == "stone" else -0.22)) / 0.35))
                col = col.lerp(V((0.50, 0.42, 0.30)), (1 - foot) * 0.6)
                pts.append(p)
                uvs.append((a * 0.62 + ax * 0.37, b * 0.62))
                tones.append((col.x * g, col.y * g, col.z * g, 1.0))
                ns.append(m)
            t.quad("rock", pts, uvs, tones, ns)
        weld(t)
        plant(t, label)
        print(label, "tris", len(t.f))
    bpy.data.objects.remove(o)


def weld(t):
    """Corners alike in everything become one."""
    seen, turn, keep = {}, [], []
    for i in range(len(t.v)):
        k = (tuple(round(c, 5) for c in t.v[i]), tuple(round(c, 3) for c in t.n[i]), tuple(round(c, 4) for c in t.uv[i]))
        if k not in seen:
            seen[k] = len(keep)
            keep.append(i)
        turn.append(seen[k])
    t.v, t.n, t.uv, t.c = [[l[i] for i in keep] for l in (t.v, t.n, t.uv, t.c)]
    t.f = [tuple(turn[i] for i in f) for f in t.f]


def windfall():
    """A trunk the wind threw years ago, half sunk, moss along its back."""
    h.rnd = rnd = random.Random("windfall")
    p = h.Part()
    pts = [V(q) for q in ((-1.9, 0.20, 0), (-1.2, 0.19, 0.05), (-0.4, 0.17, 0.06), (0.5, 0.14, 0), (1.3, 0.10, -0.03), (2.1, 0.05, 0.05))]
    size = lambda i, t: 0.25 - 0.11 * t
    p.sweep("log", pts, h.circle(10), size, V((0, 1, 0.01)), 0.85, (0, 2), 4.2, "logend", 0.03)
    for i in range(16):
        q = i / 15
        a = pts[0].lerp(pts[-1], q)
        p.lump("moss", a + V((0, size(0, q) * 0.86, rnd.uniform(-0.07, 0.07))), (0.17, 0.045, 0.11), rnd.uniform(0.7, 1.15), 7, 3, 0.5)
    for x, y, z, w in ((-0.9, 0.55, 0.42, 0.25), (0.1, 0.46, -0.38, 0.5), (1.0, 0.38, 0.30, 0.2), (-0.3, 0.6, 0.05, 0.12)):
        p.sweep("log", [(x, 0.2, 0), (x + w * 0.5, 0.2 + (y - 0.2) * 0.6, z * 0.5), (x + w, y, z)], h.circle(5), lambda i, t: 0.05 - 0.032 * t, V((0, 1, 0.01)), 0.9, (0.1, 0.5), 4.2, "logend")
    block = list(p.v), [list(f) for f in p.f]
    n = len(block[0])
    block[0].extend([V((-4, 0, -4)), V((4, 0, -4)), V((4, 0, 4)), V((-4, 0, 4))])
    block[1].append([n, n + 1, n + 2, n + 3])
    h.write(p, "windfall", h.shade(p, block, 0.5))


def main():
    photographs()
    s = studio()
    trees = {}
    for name, make in TREES.items():
        t = make()
        o = plant(t, name)
        o.hide_render = True
        trees[name] = o
        print(name, "tris", sum(len(f) - 2 for f in t.f))
    glowing("needles", "needles.png")
    glowing("leaves", "birch.png")
    shots = {}
    for name, t in FRAME.items():
        o = trees[name]
        o.hide_render = False
        shots[name] = shoot(s, (0, -40, t / 2 - 0.3), (0, 1, 0), (0, 0, 1), t * 4 / 7, t, 256, 448, name)
        o.hide_render = True
    store(bleed(np.concatenate([shots["tree0"], shots["tree1"], shots["tree2"]], 1)), "far_fir.png")
    store(bleed(shots["tree3"]), "far_birch.png")
    for o in trees.values():
        o.hide_render = False
    plant(shrub("shrub"), "bush")
    for i in range(3):
        rock(f"rock{i}", i + 2, "boulder", 540, 230)
        rock(f"stone{i}", i + 4, "stone", 440)
    rock("slab", 3, "slab", 340)
    windfall()
    for m in bpy.data.materials:
        m.use_nodes = False
    h.save(os.path.join(OUT, "props", "woods.glb"))


main()
