"""Builds the houses of the villages in Blender and bakes the shade into them.

    python -m venv v && v/bin/pip install bpy   (Python 3.13)
    v/bin/python tools/blend_house.py assets/props/houses.glb

Measures are those of Norse.house with the rooms of Homes and Interior, in
the game's axes: y up, door at +z. There are four materials only, and the
game hangs its own on them: old boards, logs, sawn ends and rock. What is painted,
mossy or iron is told apart by its tone.
"""
import math
import random
import sys

import bpy
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree

LIFT, SILL = 0.55, 0.25
LOG, COURSE = 0.165, 0.3003
# Half width, half length, height of wall and ridge, doorway, rooftop thickness.
HOUSES = {
    "log": (3.15, 4.35, 2.75, 5.9, 1.2, 2.25, 0.30),
    "reed": (3.15, 4.35, 2.75, 5.9, 1.2, 2.25, 0.28),
    "daub": (3.15, 4.35, 2.75, 5.9, 1.2, 2.25, 0.34),
    "home": (3.75, 5.25, 2.75, 6.5, 1.25, 2.30, 0.34),
    "lodge": (3.75, 5.75, 3.6, 7.35, 1.25, 2.30, 0.14),
    "hall": (4.95, 8.85, 3.6, 8.55, 1.8, 2.70, 0.14),
}
# Tone of each stuff over the picture it is cut from, and that of the material.
BASE = {"wood": (1.75, 1.40, 1.22), "log": (0.92, 0.76, 0.62), "end": (1.0, 0.82, 0.66), "stone": (0.82, 0.80, 0.77)}
STUFF = {
    "wood": ("wood", (1.50, 1.28, 1.04)), "door": ("wood", (1.58, 1.20, 0.90)), "stave": ("wood", (1.72, 1.36, 1.14)),
    "beam": ("wood", (1.34, 0.98, 0.74)), "carved": ("wood", (1.75, 0.96, 0.60)),
    "log": ("log", (0.92, 0.76, 0.62)), "moss": ("log", (0.72, 0.70, 0.36)),
    "logend": ("end", (1.0, 0.82, 0.66)), "stone": ("stone", (0.82, 0.80, 0.77)), "iron": ("stone", (0.50, 0.52, 0.56)),
}
# The boards in the picture of old wood, from seam to seam.
BOARDS = [(62, 103), (114, 165), (177, 235), (246, 303), (315, 380), (391, 452)]


def setup(kind):
    global W, L, WALL, RIDGE, OVER, PROFILE, GAP_X, GAP_Y, THICK, KIND, FRONT, rnd
    W, L, WALL, RIDGE, GAP_X, GAP_Y, THICK = HOUSES[kind]
    KIND, low = kind, RIDGE - WALL
    OVER = L + (0.7 if kind == "log" else 0.9)
    FRONT = L + (0.16 if kind == "log" else 0.05)
    if kind == "log":
        PROFILE = [(0.0, RIDGE), (W * 0.4, RIDGE - low * 0.37), (W * 0.8, RIDGE - low * 0.74), (W + 0.75, WALL - 0.3)]
    else:
        PROFILE = [(0.0, RIDGE), (W * 0.35, RIDGE - low * 0.44), (W * 0.72, RIDGE - low * 0.78), (W + 0.95, WALL - 0.28)]
    rnd = random.Random(len(kind) * 7 + W)


V = Vector
rnd = random.Random(7)


def roof_y(x, z):
    ax = abs(x)
    y = PROFILE[-1][1]
    for (x0, y0), (x1, y1) in zip(PROFILE, PROFILE[1:]):
        if x0 <= ax <= x1:
            y = y0 + (y1 - y0) * (ax - x0) / (x1 - x0)
            break
    return y + (abs(z) / OVER) ** 2 * LIFT * (1 - ax / PROFILE[-1][0])


class Part:
    """One mesh: faces with a material, mapping and tone per corner."""

    def __init__(self):
        self.v, self.f, self.m, self.uv, self.tone, self.smooth = [], [], [], [], [], []

    def face(self, idx, mat, uv, tone, smooth=True):
        self.f.append(idx)
        self.m.append(mat)
        self.uv.append(uv)
        self.tone.append(tone)
        self.smooth.append(smooth)

    def sweep(self, mat, path, shape, size, up=V((0, 1, 0)), tone=1.0, u=(0.0, 1.0), vper=4.2, cap=None, rough=0.0, smooth=True, v0=None):
        """`shape`: closed outline of (x, y); `size(i, t)` scales it along `path`."""
        path = [V(p) for p in path]
        n, k = len(path), len(shape)
        sawn = STUFF[mat][0] == "wood"
        edge = []
        if sawn:
            lo, hi = [c / 512 for c in rnd.choice(BOARDS)]
            vper = 2.6
            a_, b_ = max(abs(q[0]) for q in shape), max(abs(q[1]) for q in shape)
            flat = [min(1.0, abs(c) / max(a_, b_)) * (1 if c > 0 else -1) * 0.5 + 0.5 for q in shape for c in q]
            for j in range(k):
                j1 = (j + 1) % k
                if k == 8 and abs(a_ - b_) > 1e-6 or k == 8 and abs(shape[0][0] - shape[1][0]) < 1e-9:
                    # Every face of a board shows one whole board of the picture.
                    c = 0 if abs(shape[j][0] - shape[j1][0]) >= abs(shape[j][1] - shape[j1][1]) else 1
                    edge.append([lo + (hi - lo) * flat[q * 2 + c] for q in (j, j1)])
                else:
                    edge.append([lo + (hi - lo) * (1 - abs(1 - 2 * q / k)) for q in (j, j + 1)])
        base = len(self.v)
        v0 = rnd.random() if v0 is None else v0
        run = 0.0
        rows = []
        seed = rnd.random() * 90
        for i, p in enumerate(path):
            d = (path[min(i + 1, n - 1)] - path[max(i - 1, 0)]).normalized()
            x = d.cross(up)
            x = x.normalized() if x.length > 1e-4 else V((1, 0, 0))
            y = x.cross(d)
            s = size(i, i / (n - 1))
            sx, sy = s if isinstance(s, tuple) else (s, s)
            if i:
                run += (p - path[i - 1]).length
            rows.append(run / vper + v0)
            for a, b in shape:
                q = p + x * a * sx + y * b * sy
                if rough:
                    q += (x * a + y * b).normalized() * rough * noise.noise(q * 3.1 + V((seed, 0, 0)))
                self.v.append(q)
        for i in range(n - 1):
            for j in range(k):
                j1 = (j + 1) % k
                us = edge[j] if sawn else [u[0] + (u[1] - u[0]) * c / k for c in (j, j + 1)]
                self.face([base + (i + 1) * k + j, base + (i + 1) * k + j1, base + i * k + j1, base + i * k + j], mat,
                          [(us[0], rows[i + 1]), (us[1], rows[i + 1]), (us[1], rows[i]), (us[0], rows[i])], tone, smooth)
        for end in (0, n - 1):
            ring = [base + end * k + j for j in range(k)]
            # Corners of their own, so the sawn face stays flat in the light.
            own = len(self.v)
            self.v += [self.v[c] for c in ring]
            r = max(max(abs(a), abs(b)) for a, b in shape)
            if sawn:
                u = (lo, hi)
            uv = [(0.5 + a / r * 0.47, 0.5 + b / r * 0.47) if cap else (u[0] + (u[1] - u[0]) * (0.5 + a / r * 0.4), b * 0.1) for a, b in shape]
            idx = list(range(own, own + k))
            if end:
                idx, uv = idx[::-1], uv[::-1]
            self.face(idx, cap or mat, uv, tone, False)

    def lump(self, mat, at, size, tone, around=7, rings=4, rough=0.25):
        base, seed = len(self.v), rnd.random() * 90
        at, size = V(at), V(size)
        for r in range(rings + 1):
            a = math.pi * r / rings
            for s in range(around):
                b = 2 * math.pi * s / around
                d = V((math.sin(a) * math.cos(b), math.cos(a), math.sin(a) * math.sin(b)))
                f = 1 + rough * noise.noise(d * 1.6 + V((seed, 0, 0)))
                self.v.append(at + V((d.x * size.x, d.y * size.y, d.z * size.z)) * f)
        for r in range(rings):
            for s in range(around):
                s1 = (s + 1) % around
                q = [base + r * around + s, base + r * around + s1, base + (r + 1) * around + s1, base + (r + 1) * around + s]
                w = [(s / around * 1.2, r * 0.12), ((s + 1) / around * 1.2, r * 0.12), ((s + 1) / around * 1.2, (r + 1) * 0.12), (s / around * 1.2, (r + 1) * 0.12)]
                if r == 0:
                    q, w = [q[0], q[2], q[3]], [w[0], w[2], w[3]]
                elif r == rings - 1:
                    q, w = q[:3], w[:3]
                if STUFF[mat][0] == "wood":
                    w = [(0.63 + a * 0.08, b) for a, b in w]
                self.face(q, mat, w, tone)


def circle(k, turn=0.0):
    return [(math.cos(turn + 2 * math.pi * i / k), math.sin(turn + 2 * math.pi * i / k)) for i in range(k)]


def plank(w, d, c=0.018):
    """Outline of a board with its edges worn off."""
    a, b = w / 2, d / 2
    return [(a, -b + c), (a, b - c), (a - c, b), (-a + c, b), (-a, b - c), (-a, -b + c), (-a + c, -b), (a - c, -b)]


def line(a, b, n):
    a, b = V(a), V(b)
    return [a.lerp(b, i / (n - 1)) for i in range(n)]


def strip(round_=0.3):
    """Where on the picture of old wood a piece is cut from, as wide as it is round."""
    k = rnd.random()
    return (k, k + round_)


def board(p, a, b, w, d, up=V((0, 0, 1)), mat="wood", tone=None, n=5, wear=0.012, c=0.018):
    p.sweep(mat, line(a, b, n), plank(w, d, c), lambda i, t: 1.0, up, tone or rnd.uniform(0.8, 1.05), strip(2 * (w + d)), 4.2, None, wear, False)


def log(p, a, b, r=LOG, tone=None):
    a, b = V(a), V(b)
    n = max(3, int((b - a).length / 1.5) + 2)
    pts = line(a, b, n)
    # The sawn ends are trimmed round with the axe.
    d = (b - a).normalized()
    pts = [pts[0], pts[0] + d * 0.05] + pts[1:-1] + [pts[-1] - d * 0.05, pts[-1]]
    bow = rnd.uniform(-0.014, 0.014)
    m = len(pts)
    pts = [q + V((0, bow * math.sin(math.pi * i / (m - 1)), 0)) for i, q in enumerate(pts)]
    thick = rnd.uniform(0.97, 1.05)
    thin = rnd.uniform(0.93, 1.0)
    if rnd.random() < 0.5:
        thick, thin = thin, thick
    size = lambda i, t: r * (thick + (thin - thick) * t) * (0.86 if i in (0, m - 1) else 1.0)
    u0 = rnd.random()
    p.sweep("log", pts, circle(8, rnd.random()), size, V((0, 1, 0.01)), tone or rnd.uniform(0.74, 1.06), (u0, u0 + 1.0), 4.2, "logend", 0.022)


def walls(p):
    for r in range(int((WALL + 0.1) / COURSE)):
        for s in (-1, 1):
            y = 0.3 + r * COURSE
            log(p, (s * W, y, -L - rnd.uniform(0.26, 0.42)), (s * W, y, L + rnd.uniform(0.26, 0.42)))
            # Moss stuffed between the logs.
            q = y + COURSE * 0.5
            p.sweep("moss", [(s * (W + 0.095), q + 0.012 * math.sin(i * 2.1 + r), -L + 0.15 + i * (2 * L - 0.3) / 7) for i in range(8)], circle(3, 0.5), lambda i, t: 0.03 + 0.014 * math.sin(i * 3.3 + r), tone=rnd.uniform(0.6, 0.9), vper=1.2)
    y, i = 0.3 + COURSE * 0.5, 0
    while True:
        half = W + 0.32
        if i >= int((WALL + 0.1) / COURSE):
            half = W
            while half > 0 and roof_y(half, L) - 0.1 < y + LOG + 0.12:
                half -= 0.05
        if half < 0.25:
            break
        for s in (-1, 1):
            out = rnd.uniform(-0.06, 0.08) if half > W else 0.0
            if s > 0 and y - LOG < GAP_Y:
                for e in (-1, 1):
                    log(p, (e * (half + out), y, L), (e * (GAP_X * 0.5 + 0.08), y, L))
            else:
                log(p, (-half - out, y, s * L), (half + out, y, s * L))
            if half > W:
                for e in (-1, 1):
                    a = GAP_X * 0.5 + 0.3 if s > 0 and y < GAP_Y else 0.0
                    p.sweep("moss", [(e * (a + (W - 0.2 - a) * t / 4), y + COURSE * 0.5 + 0.012 * math.sin(t * 2.7 + i), s * (L + 0.095)) for t in range(5)], circle(3, 0.5), lambda k, t: 0.03 + 0.012 * math.sin(k * 3.1 + i), tone=rnd.uniform(0.6, 0.9), vper=1.2)
        y += COURSE
        i += 1


def purlins(p):
    """The long beams that carry the roof, and the rafters, show their ends."""
    under = THICK - 0.05
    for e in (-1, 1):
        for x in (W * 0.365, W * 0.70):
            for s in (-1, 1):
                z = OVER - 0.12
                log(p, (s * x, roof_y(x, L) - under, e * (L - 0.1)), (s * x, roof_y(x, z) - under, e * z), 0.115, 0.8)
        log(p, (0, roof_y(0, L) - under - 0.05, e * (L - 0.1)), (0, roof_y(0, OVER) - under - 0.02, e * (OVER - 0.1)), 0.14, 0.8)
    n = round(L * 2 / 1.1)
    for s in (-1, 1):
        for i in range(n + 1):
            z = -L + 0.1 + (2 * L - 0.2) * i / n
            x = PROFILE[-1][0] - 0.16
            board(p, (s * (W - 0.05), roof_y(W - 0.05, z) - THICK - 0.07, z), (s * x, roof_y(x, z) - THICK * 1.12 - 0.05, z), 0.10, 0.10, V((0, 1, 0)), "beam", 0.85, 2)


def braid(p, at, along, across, out, length, amp, pitch, r, mat="carved", curls=True):
    """Two serpents wound round each other, cut in relief."""
    along, across, out = V(along), V(across), V(out)
    n = int(length / pitch * 8) + 1
    for k in (0, 1):
        pts = []
        for i in range(n):
            t = length * i / (n - 1)
            a = 2 * math.pi * t / pitch + math.pi * k
            pts.append(V(at) + along * t + across * amp * math.sin(a) + out * (0.012 + r * 0.55 * math.cos(a)))
        size = lambda i, t: (r * 1.25 * min(1.0, 0.35 + 6 * (1 - t), 0.35 + 6 * t), r * 0.9)
        p.sweep(mat, pts, circle(5, 0.3), size, out, 1.0, strip(), 4.2, None, 0.0)
    # A leaf curls off at every bend.
    for i in range(int(length / pitch * 2) if curls else 0):
        t = pitch * (0.25 + i * 0.5)
        if t > length - 0.1:
            break
        for k in (-1, 1):
            o = V(at) + along * (t + pitch * 0.25) + out * 0.014
            pts = []
            for j in range(5):
                a = j / 4 * 3.9
                f = 1 - j / 5
                pts.append(o + across * k * (amp * 0.62 + 0.030 * f * math.cos(a)) + along * 0.030 * f * math.sin(a))
            p.sweep(mat, pts, circle(4), lambda j, t: r * (0.62 - 0.4 * t), out, 0.9, strip(), 4.2, None, 0.0)


def beast(p, root, lean, rise, size, face, mat="wood", tone=0.95):
    """A dragon's neck and head, looking the way of `lean`; `face` is out of the gable."""
    root, lean, rise, face = V(root), V(lean), V(rise), V(face)
    at = lambda a, b, c=0.0: root + (lean * a + rise * b + face * c) * size
    neck = [(-0.30, -0.42), (-0.12, -0.10), (-0.03, 0.22), (0.02, 0.55), (0.14, 0.86), (0.36, 1.05), (0.60, 1.08)]
    wide = [0.17, 0.17, 0.155, 0.14, 0.135, 0.15, 0.13]
    p.sweep(mat, [at(*q) for q in neck], circle(8, 0.39), lambda i, t: (wide[i] * 0.62 * size, wide[i] * size), face, tone, strip(), 4.2, None, 0.01)
    # Upper jaw with a curled nose, lower jaw, ears, a mane of spikes and eyes.
    for pts, r in (([(0.52, 1.12), (0.78, 1.10), (1.00, 1.04), (1.13, 1.08), (1.14, 1.19), (1.06, 1.21)], [0.12, 0.095, 0.07, 0.055, 0.04, 0.02]),
                   ([(0.48, 0.98), (0.68, 0.90), (0.86, 0.80), (0.97, 0.83), (1.00, 0.92)], [0.10, 0.065, 0.05, 0.038, 0.018])):
        p.sweep(mat, [at(*q) for q in pts], circle(7), lambda i, t, r=r: (r[i] * 0.72 * size, r[i] * size), face, tone, strip(), 4.2, None, 0.0)
    for c in (-1, 1):
        p.sweep(mat, [at(0.42, 1.13, c * 0.07), at(0.28, 1.26, c * 0.10), at(0.08, 1.33, c * 0.10)], circle(5), lambda i, t: (0.055 - 0.045 * t) * size, face, tone, strip(), 4.2)
        p.lump("iron", at(0.60, 1.14, c * 0.085), V((0.04, 0.04, 0.03)) * size, 1.0, 6, 4, 0.0)
    for i in range(5):
        a, b = neck[1 + i], neck[2 + i] if i < 4 else (0.5, 1.15)
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        d = V((b[0] - a[0], b[1] - a[1])).normalized()
        o = (-d.y, d.x)
        p.sweep(mat, [at(m[0] + o[0] * 0.08, m[1] + o[1] * 0.08), at(m[0] + o[0] * 0.21 - d.x * 0.05, m[1] + o[1] * 0.21 - d.y * 0.05)], circle(4), lambda i, t: (0.05 - 0.04 * t) * size, face, tone, strip(), 4.2)


def gable_boards(p):
    rich = KIND in ("lodge", "hall")
    big = {"log": 0.82, "reed": 0.95, "lodge": 1.1, "hall": 1.45}[KIND]
    high = {"log": 0.36, "reed": 0.34, "lodge": 0.40, "hall": 0.48}[KIND]
    drop = 0.07 if KIND == "log" else high * 0.5 - 0.12
    for e in (-1, 1):
        z = e * (OVER + 0.06)
        for s in (-1, 1):
            far = PROFILE[-1][0]
            pts = [V((s * x, roof_y(x, OVER) - drop, z)) for x in [-0.05] + [far * k / 6 for k in range(1, 6)] + [far + 0.08]]
            p.sweep("wood", pts, plank(0.09, high, 0.02), lambda i, t: (1.0, 1.0 + 0.25 * max(0, t - 0.8) * 5), V((0, 1, 0)), 0.95, strip(0.9), 4.2, None, 0.012, False)
            # A lath covers the joint to the roof.
            p.sweep("beam", [q + V((0, high * 0.5 + 0.01, e * 0.02)) for q in pts], plank(0.15, 0.06, 0.012), lambda i, t: 1.0, V((0, 1, 0)), 0.9, strip(0.42), 4.2, None, 0.008, False)
            for i in range(len(pts) - 2 if e > 0 and KIND != "reed" else 0):
                a, b = pts[i].lerp(pts[i + 1], 0.25 if i == 0 else 0.0), pts[i + 1]
                d = (b - a).normalized()
                braid(p, a + V((0, 0, e * 0.045)), d, V((-d.y, d.x, 0)), (0, 0, e), (b - a).length, high * 0.24, high * 1.22, high * 0.072, curls=False)
            beast(p, V((s * 0.16 * big / 0.82, RIDGE + LIFT + 0.22 * big / 0.82, z)), (s, 0, 0), (0, 1, 0), big, (0, 0, e), "carved" if rich else "wood")


def doorway(p):
    z = FRONT
    face = z + 0.22
    rich = KIND in ("lodge", "hall")
    wide = 0.42 if KIND == "hall" else 0.35
    back = L - 0.31
    for s in (-1, 1):
        x = s * (GAP_X * 0.5 + wide * 0.5 - 0.005)
        mid = (back + z + 0.17) * 0.5
        board(p, (x, SILL - 0.22, mid), (x, GAP_Y + 0.02, mid), wide, z + 0.17 - back, tone=0.9, n=6)
        board(p, (x, SILL - 0.05, face), (x, GAP_Y, face), wide - 0.05, 0.07, tone=1.0, n=5)
        braid(p, (x, SILL + 0.05, face + 0.035), (0, 1, 0), (1, 0, 0), (0, 0, 1), GAP_Y - SILL - 0.12, wide * 0.235, 0.46, 0.027, curls=KIND != "daub")
    half = GAP_X * 0.5 + 0.56
    board(p, (-half, GAP_Y + 0.17, z), (half, GAP_Y + 0.17, z), 0.34, 0.50, V((0, 0, 1)), tone=0.95, n=7)
    if KIND != "reed":
        braid(p, (-half + 0.18, GAP_Y + 0.17, z + 0.25), (1, 0, 0), (0, 1, 0), (0, 0, 1), half * 2 - 0.36, 0.09, 0.49, 0.03, curls=KIND != "daub")
    if rich:
        for s in (-1, 1):
            beast(p, (s * half, GAP_Y + 0.22, z + 0.10), (s, 0, 0), (0, 1, 0), 0.55, (0, 0, 1), "carved", 0.95)
    # Small roof of split boards on two struts.
    top = GAP_Y + 0.72
    edge = half + 0.1
    n = round(edge * 2 / 0.31)
    for i in range(n + 1):
        x = -edge + i * edge * 2 / n
        q = rnd.uniform(-0.05, 0.05)
        board(p, (x, top + 0.02 + 0.012 * (i % 2), L + 0.02), (x, top - 0.42 + 0.012 * (i % 2), z + 0.92 + q), 0.31, 0.04, V((0, 1, 0)), n=2, wear=0.008, c=0.01)
    for s in (-1, 1):
        x = s * (half - 0.04)
        board(p, (x, top - 0.36, z + 0.74), (x, top - 0.02, L + 0.06), 0.09, 0.10, V((0, 1, 0)), "beam", n=2)
        p.sweep("beam", [(x, GAP_Y - 0.25, z + 0.04), (x, GAP_Y - 0.10, z + 0.26), (x, GAP_Y + 0.12, z + 0.44), (x, top - 0.38, z + 0.70)], plank(0.085, 0.10), lambda i, t: 1.0, V((1, 0, 0)), 0.9, strip(), 4.2, None, 0.006, False)
    board(p, (-edge - 0.1, top - 0.42, z + 0.72), (edge + 0.1, top - 0.42, z + 0.72), 0.09, 0.10, V((0, 1, 0)), "beam", n=4)
    mid = (back + z + 0.17) * 0.5
    board(p, (-GAP_X * 0.5, SILL - 0.02, mid), (GAP_X * 0.5, SILL - 0.02, mid), z + 0.17 - back, 0.08, V((0, 1, 0)), tone=0.8, n=3)


def staves(p):
    """Walls of upright boards, no two of a width, between round posts."""
    out = 0.022
    for s in (-1, 1):
        for gable in (True, False):
            end = W if gable else L
            a = -end + 0.02
            i = 0
            while a < end - 0.05:
                w = min(rnd.uniform(0.25, 0.37), end - 0.02 - a)
                if end - 0.02 - a - w < 0.14:
                    w = end - 0.02 - a
                m, i = a + w / 2, i + 1
                off = out + 0.014 * (i % 2)
                bottom = rnd.uniform(0.12, 0.17)
                if gable:
                    top = roof_y(max(abs(a), abs(a + w)), L) - THICK + 0.02
                    if s > 0 and abs(m) < GAP_X * 0.5 + 0.2:
                        bottom = GAP_Y + 0.3
                    board(p, (m, bottom, s * (L + off)), (m, top, s * (L + off)), w + 0.004, 0.05, mat="stave", n=3, wear=0.007, c=0.012)
                else:
                    board(p, (s * (W + off), bottom, m), (s * (W + off), WALL + 0.12, m), 0.05, w + 0.004, mat="stave", n=2, wear=0.007, c=0.012)
                a += w
    # Posts, turned with rings at the foot and the head; slanting props outside.
    n = int(L * 2 / 2.2)
    for s in (-1, 1):
        for i in range(n + 1):
            z = -L + 2 * L * i / n
            post = [(0.05, 0.19), (0.30, 0.19), (0.34, 0.15), (0.42, 0.17), (0.48, 0.135), (WALL - 0.45, 0.13), (WALL - 0.38, 0.17), (WALL - 0.30, 0.14), (WALL - 0.1, 0.19), (WALL + 0.1, 0.19)]
            if i in (0, n) or KIND != "reed":
                p.sweep("beam", [(s * (W + 0.03), y, z) for y, _ in post], circle(8, 0.39), lambda k, t, post=post: post[k][1], V((1, 0, 0)), 0.95, strip(0.9), 4.2, None, 0.008)
            else:
                board(p, (s * (W + 0.05), 0.1, z), (s * (W + 0.05), WALL + 0.1, z), 0.18, 0.16, V((1, 0, 0)), "beam", n=3)
            board(p, (s * (W + 0.78), -0.4, z), (s * (W + 0.10), WALL + 0.10, z), 0.19, 0.19, V((1, 0, 0)), "wood", n=4, wear=0.02, c=0.03)
            p.sweep("wood", [(s * (W + 0.05), WALL - 0.28, z + 0.0), (s * (W + 0.36), WALL - 0.28, z)], circle(5), lambda k, t: 0.035, V((0, 1, 0)), 1.0, strip(), 4.2, "logend")
        # Sill below, plate above.
        board(p, (s * (W + 0.05), 0.24, -L), (s * (W + 0.05), 0.24, L), 0.17, 0.20, V((0, 1, 0)), "beam", n=6, wear=0.02)
    for e in (-1, 1):
        z = e * (L + 0.10)
        board(p, (-W - 0.16, WALL + 0.25, z), (W + 0.16, WALL + 0.25, z), 0.26, 0.24, V((0, 0, 1)), "beam", n=7, wear=0.015, c=0.03)
        if e > 0:
            braid(p, (-W + 0.1, WALL + 0.25, z + 0.12), (1, 0, 0), (0, 1, 0), (0, 0, 1), 2 * W - 0.2, 0.072, 0.44, 0.026, curls=False)
        top = roof_y(0, L) - THICK - 0.05
        board(p, (0, WALL + 0.35, z), (0, top, z), 0.22, 0.18, V((0, 0, 1)), "beam", n=4)
        for s in (-1, 1):
            x = W * 0.52
            p.sweep("beam", [(s * x, WALL + 0.36, z), (s * x * 0.72, WALL + 0.60, z), (s * x * 0.36, WALL + 1.0, z), (s * 0.08, WALL + 1.5, z)], plank(0.15, 0.15, 0.02), lambda i, t: 1.0, V((0, 0, 1)), 0.9, strip(0.6), 4.2, None, 0.006, False)
            if e > 0:
                xx = [GAP_X * 0.5 + 0.38, W - 0.15]
                board(p, (s * xx[0], 0.24, z - 0.02), (s * xx[1], 0.24, z - 0.02), 0.20, 0.16, V((0, 0, 1)), "beam", n=3)
        if e < 0:
            board(p, (-W, 0.24, z + 0.02), (W, 0.24, z + 0.02), 0.20, 0.16, V((0, 0, 1)), "beam", n=5)
    # The ridge beam, notched like the back of a serpent on the halls.
    pts = [V((0, RIDGE + 0.10 + (abs(z) / OVER) ** 2 * LIFT, z)) for z in [-OVER + 2 * OVER * i / 10 for i in range(11)]]
    p.sweep("wood", pts, plank(0.26, 0.24, 0.05), lambda i, t: 1.0, V((0, 1, 0)), 0.95, strip(0.9), 4.2, None, 0.015, False)
    if KIND != "reed":
        m = round(OVER * 2 / 0.55)
        for i in range(1, m):
            z = -OVER + 2 * OVER * i / m
            y = RIDGE + 0.20 + (abs(z) / OVER) ** 2 * LIFT
            p.sweep("carved", [(0, y, z), (0, y + 0.13, z + 0.03), (0, y + 0.25, z + 0.13)], plank(0.07, 0.24, 0.02), lambda i, t: (1.0, 1.0 - 0.75 * t), V((0, 0, 1)), 0.95, strip(), 4.2, None, 0.0, False)
    if KIND == "hall":
        # Two carved pillars carry the gable either side of the door.
        for s in (-1, 1):
            x, z = s * 2.95, L + 0.24
            post = [(0.0, 0.24), (0.30, 0.24), (0.36, 0.19), (0.46, 0.22), (0.54, 0.165), (WALL - 0.55, 0.15), (WALL - 0.45, 0.20), (WALL - 0.34, 0.165), (WALL - 0.05, 0.24), (WALL + 0.12, 0.24)]
            p.sweep("beam", [(x, y, z) for y, _ in post], circle(10), lambda k, t: post[k][1], V((1, 0, 0)), 1.0, strip(1.1), 4.2, None, 0.008)
            for k in range(3):
                q = [(x + math.cos(a * 2.6 + k * 2.094) * 0.165, 0.62 + (WALL - 1.25) * a / 6, z + math.sin(a * 2.6 + k * 2.094) * 0.165) for a in [6 * j / 30 for j in range(31)]]
                p.sweep("carved", q, circle(5), lambda i, t: 0.032, V((0.01, 0, 1)), 1.0, strip(), 4.2)


def frame(p):
    """Timber frame with clay between, pegged, with bowed braces."""
    bays = max(round(L * 2 / 2.4), 2)
    for s in (-1, 1):
        x = s * (W + 0.04)
        for i in range(bays + 1):
            z = -L + 2 * L * i / bays
            board(p, (x, -0.1, z), (x, WALL + 0.1, z), 0.24, 0.24, V((1, 0, 0)), "beam", n=5, wear=0.02, c=0.03)
            for d in (-1, 1):
                if 0 <= i + d <= bays:
                    p.sweep("beam", [(x, WALL - 0.75, z + d * 0.06), (x, WALL - 0.45, z + d * 0.17), (x, WALL - 0.16, z + d * 0.48)], plank(0.13, 0.14, 0.02), lambda k, t: 1.0, V((1, 0, 0)), 0.9, strip(0.5), 4.2, None, 0.006, False)
        board(p, (x, 0.32, -L), (x, 0.32, L), 0.20, 0.20, V((0, 1, 0)), "beam", n=7, wear=0.02)
        board(p, (x, WALL, -L - 0.25), (x, WALL, L + 0.25), 0.20, 0.22, V((0, 1, 0)), "beam", n=7, wear=0.02)
        board(p, (x, 1.45, -L), (x, 1.45, L), 0.11, 0.14, V((0, 1, 0)), "beam", n=7, wear=0.015)
        # A shuttered hatch lets the smoke and the light through.
        z = L / bays * (1 if bays % 2 == 0 else 2)
        y = 2.0
        for k, w in ((-0.2, 0.19), (0.0, 0.19), (0.2, 0.19)):
            board(p, (s * (W + 0.07), y - 0.30, z + k), (s * (W + 0.07), y + 0.30, z + k), 0.05, w, V((1, 0, 0)), "door", n=2, c=0.01)
        for k in (-0.18, 0.18):
            p.sweep("iron", [(s * (W + 0.108), y + k, z - 0.30), (s * (W + 0.108), y + k, z + 0.24)], plank(0.05, 0.02, 0.005), lambda i, t: 1.0 - 0.4 * t, V((0, 1, 0)), 1.0, smooth=False)
        for k in (-0.36, 0.36):
            board(p, (s * (W + 0.06), y - 0.36, z + k), (s * (W + 0.06), y + 0.36, z + k), 0.10, 0.10, V((1, 0, 0)), "beam", n=2)
            board(p, (s * (W + 0.07), y + k, z - 0.44), (s * (W + 0.07), y + k, z + 0.44), 0.10, 0.12, V((0, 1, 0)), "beam", n=2)
        # One panel has lost its clay and shows the wattle.
        zz = s * (L - 0.65)
        for k in range(7):
            p.sweep("log", [(s * (W + 0.03 + 0.03 * ((j + k) % 2)), 0.50 + k * 0.085 + 0.01 * math.sin(j + k), zz - 0.42 + j * 0.14) for j in range(7)], circle(4), lambda i, t: 0.026, V((0, 1, 0)), rnd.uniform(0.8, 1.1), strip(0.2), 4.2)
    for e in (-1, 1):
        z = e * (L + 0.05)
        board(p, (-W - 0.14, WALL + 0.02, z), (W + 0.14, WALL + 0.02, z), 0.26, 0.24, V((0, 0, 1)), "beam", n=7, wear=0.02, c=0.03)
        top = lambda x: roof_y(x, L) - THICK - 0.06
        board(p, (0, WALL + 0.1, z), (0, top(0), z), 0.24, 0.20, V((0, 0, 1)), "beam", n=5, wear=0.015)
        board(p, (-W * 0.50, WALL + (RIDGE - WALL) * 0.40, z), (W * 0.50, WALL + (RIDGE - WALL) * 0.40, z), 0.17, 0.17, V((0, 0, 1)), "beam", n=5)
        for s in (-1, 1):
            # Rafters follow the slope.
            xs = [W * 0.93, W * 0.72, W * 0.52, W * 0.35, W * 0.16, 0.08]
            p.sweep("beam", [(s * x, top(x), z) for x in xs], plank(0.17, 0.16, 0.02), lambda i, t: 1.0, V((0, 0, 1)), 0.9, strip(0.6), 4.2, None, 0.01, False)
            p.sweep("beam", [(s * W * 0.60, WALL + 0.12, z), (s * W * 0.42, WALL + 0.42, z), (s * W * 0.2, WALL + 0.72, z), (s * 0.1, WALL + 1.0, z)], plank(0.15, 0.15, 0.02), lambda i, t: 1.0, V((0, 0, 1)), 0.95, strip(0.6), 4.2, None, 0.008, False)
            at = GAP_X * 0.5 + 0.78 if e > 0 else W * 0.38
            board(p, (s * at, 0.3, z), (s * at, WALL, z), 0.19, 0.18, V((0, 0, 1)), "beam", n=4, wear=0.015)
            board(p, (s * W, 0.32, z), (s * (GAP_X * 0.5 + 0.34 if e > 0 else 0.0), 0.32, z), 0.20, 0.18, V((0, 0, 1)), "beam", n=3)
            a, b = at + 0.1, W - 0.12
            p.sweep("beam", [(s * a, 0.46, z), (s * (a * 0.55 + b * 0.45), 1.15, z), (s * b, 2.15, z)], plank(0.14, 0.14, 0.02), lambda i, t: 1.0, V((0, 0, 1)), 0.9, strip(0.5), 4.2, None, 0.008, False)
            # Pegs stand out of the tie beam.
            for x in (W - 0.1, at, 0.0):
                p.sweep("wood", [(s * x, WALL + 0.02, z + e * 0.1), (s * x, WALL + 0.02, z + e * 0.17)], circle(5), lambda i, t: 0.03, V((0, 1, 0)), 1.1, strip(), 4.2, "logend")
    if KIND in ("daub", "home"):
        # Onions and herbs dry beside the door.
        z = L + 0.22
        for k, x in enumerate((-GAP_X * 0.5 - 0.62, -GAP_X * 0.5 - 1.02)):
            p.sweep("wood", [(x, 2.02, L), (x, 2.05, z + 0.05)], circle(5), lambda i, t: 0.018, V((1, 0, 0)), 0.9, strip(), 4.2)
            for j in range(9 if k == 0 else 0):
                a = j * 2.4
                p.lump("wood", (x + 0.055 * math.cos(a), 1.94 - j * 0.07, z + 0.045 * math.sin(a)), (0.05, 0.05, 0.05), rnd.uniform(0.9, 1.15), 6, 4, 0.1)
            for j in range(12 if k == 1 else 0):
                a = j * 2.4
                p.sweep("moss", [(x, 2.0, z), (x + 0.05 * math.cos(a), 1.80, z + 0.04 * math.sin(a)), (x + 0.14 * math.cos(a), 1.50 + 0.05 * math.sin(j * 3), z + 0.09 * math.sin(a))], circle(4), lambda i, t: 0.008 + 0.014 * t, V((1, 0, 0)), rnd.uniform(0.5, 1.0), strip(), 1.0)


def bench(p):
    """Half a log on four legs, under the wall."""
    z = FRONT + 0.07
    x1 = W - 0.2
    x0 = x1 - 1.5
    half = [(math.cos(a) * 1.0, math.sin(a) * 0.72) for a in [math.pi + math.pi * i / 6 for i in range(7)]]
    p.sweep("log", line((x0, 0.62, z + 0.36), (x1, 0.62, z + 0.36), 5), half, lambda i, t: 0.19, V((0, 1, 0)), 1.0, (0.1, 0.9), 4.2, "logend", 0.01)
    for x in (x0 + 0.2, x1 - 0.2):
        for d in (-0.1, 0.1):
            p.sweep("wood", [(x, 0.55, z + 0.36 + d), (x + 0.02, 0.0, z + 0.36 + d * 1.9)], circle(6), lambda i, t: 0.035, V((1, 0, 0)), 0.8, strip(), 4.2)


def firewood(p):
    """Split logs stacked dry under the eaves."""
    for row in range(6):
        for i in range(17 - row % 2):
            zz = -3.2 + i * 0.158 + (row % 2) * 0.079
            r = rnd.uniform(0.070, 0.086)
            k = rnd.choice([3, 4, 6])
            out = W + 0.62 + rnd.uniform(-0.04, 0.05)
            p.sweep("log", [(W + 0.17, 0.16 + row * 0.138, zz), (out, 0.16 + row * 0.138, zz)], circle(k, rnd.random() * 6), lambda i, t, r=r: r * (1.15 if k < 6 else 1.0), V((0, 1, 0)), rnd.uniform(0.8, 1.1), (0.1, 0.6), 4.2, "logend", 0.0, k == 6)
    for zz in (-3.34, -0.60):
        board(p, (W + 0.42, -0.1, zz), (W + 0.42, 1.12, zz), 0.07, 0.07, n=3)


def oars(p):
    """Two oars and a boat hook lean by the door of the plank houses."""
    z = L + 0.10
    for x, lean, h in ((-W + 0.55, 0.10, 2.45), (-W + 0.80, 0.04, 2.35)):
        a, b = V((x, 0.05, z + 0.42)), V((x + lean, h, z + 0.04))
        at = lambda t: a.lerp(b, t)
        p.sweep("wood", [at(t) for t in (0.0, 0.5, 0.74)], circle(6), lambda i, t: 0.026, V((1, 0, 0)), 1.1, strip(), 4.2)
        p.sweep("wood", [at(t) for t in (0.72, 0.78, 0.9, 1.0)], plank(0.13, 0.03, 0.008), lambda i, t: ((0.3, 0.8, 1.0, 0.9)[i], 1.0), V((0, 0, 1)), 1.1, strip(), 4.2, None, 0.0, False)
    a, b = V((-W + 1.02, 0.05, z + 0.40)), V((-W + 0.98, 2.2, z + 0.05))
    p.sweep("wood", [a, b], circle(6), lambda i, t: 0.02, V((1, 0, 0)), 0.9, strip(), 4.2)
    p.sweep("iron", [b, b + V((0, 0.16, 0)), b + V((0.05, 0.20, 0)), b + V((0.09, 0.14, 0))], circle(5), lambda i, t: 0.017, V((0, 0, 1)), 1.0)


def smith(p):
    """A horseshoe over the door, tongs and two hammers on pegs."""
    z = L + 0.16
    c = V((0, GAP_Y + 0.17, z + 0.30))
    p.sweep("iron", [c + V((math.sin(a) * 0.095, -math.cos(a) * 0.11, 0)) for a in [-2.5 + 5.0 * i / 10 for i in range(11)]], plank(0.045, 0.02, 0.006), lambda i, t: 1.0, V((0, 0, 1)), 1.0, vper=1.0)
    z = L + 0.23
    for i, x in enumerate((-1.45, -1.85, -2.25)):
        y = 1.62
        p.sweep("wood", [(x, y, z - 0.12), (x, y + 0.03, z + 0.07)], circle(6), lambda i, t: 0.018, V((1, 0, 0)), 0.9, strip(), 4.2)
        if i == 0:
            for s in (-1, 1):
                p.sweep("iron", [(x + s * 0.07, y - 0.62, z + 0.03), (x + s * 0.045, y - 0.25, z + 0.03), (x - s * 0.012, y + 0.02, z + 0.035), (x - s * 0.05, y + 0.10, z + 0.03), (x - s * 0.01, y + 0.17, z + 0.03)], circle(5), lambda i, t: 0.014, V((0, 0, 1)), 1.0)
        else:
            p.sweep("wood", [(x, y + 0.04, z + 0.03), (x + 0.01, y - 0.46, z + 0.03)], circle(6), lambda i, t: 0.019, V((0, 0, 1)), 1.1, strip(), 4.2)
            w = 0.10 if i == 1 else 0.075
            p.sweep("iron", [(x - w, y + 0.03, z + 0.03), (x + w, y + 0.03, z + 0.03)], plank(0.075, 0.075, 0.014), lambda i, t: 1.0, V((0, 1, 0)), 1.0, smooth=False)


def stones(p):
    def row(a, b):
        a, b = V(a), V(b)
        d, run = (b - a).normalized(), 0.0
        while run < (b - a).length - 0.1:
            w = rnd.uniform(0.34, 0.70)
            h = rnd.uniform(0.18, 0.27)
            m = a + d * (run + w / 2)
            ax = V((w * 0.56, h, 0.25)) if abs(d.x) > 0.5 else V((0.25, h, w * 0.56))
            p.lump("stone", m + V((0, 0.08 + rnd.uniform(-0.03, 0.03), 0)), ax, rnd.uniform(0.72, 1.1))
            run += w * 0.93
    for s in (-1, 1):
        row((s * (W + 0.14), 0, -L - 0.2), (s * (W + 0.14), 0, L + 0.2))
        row((s * (W + 0.1), 0, L + 0.16), (s * (GAP_X * 0.5 + 0.38), 0, L + 0.16))
    row((-W, 0, -L - 0.16), (W, 0, -L - 0.16))


def leaf(p, wide=1.2, high=2.0):
    """The door itself, hinge at the origin and reaching to +x."""
    edges = [wide * e for e in (0.0, 0.225, 0.42, 0.66, 0.825, 1.0)]
    for i, (a, b) in enumerate(zip(edges, edges[1:])):
        board(p, ((a + b) / 2, 0.015, 0), ((a + b) / 2, high, 0), b - a - 0.008, 0.07 + 0.012 * (i % 2), n=6, wear=0.006, c=0.012, tone=rnd.uniform(0.78, 1.05), mat="door")
    for y in (high * 0.2, high * 0.8):
        p.sweep("iron", [(0.0, y, 0.05), (wide * 0.5, y, 0.05), (wide * 0.72, y, 0.05)], plank(0.085, 0.022, 0.006), lambda i, t: (1.0 - 0.45 * t, 1.0), V((0, 0, 1)), 1.0, smooth=False)
        # The strap splits into two curls.
        for s in (-1, 1):
            p.sweep("iron", [(wide * 0.70 + 0.12 * math.sin(a) * (1 - a * 0.06), y + s * (0.075 - 0.075 * math.cos(a) * (1 - a * 0.10)), 0.05) for a in [i * 0.62 for i in range(8)]], circle(5), lambda i, t: 0.016 * (1 - 0.6 * t), V((0, 0, 1)), 1.0)
        for x in (0.10, 0.38, 0.62):
            p.lump("iron", (x, y, 0.064), (0.022, 0.022, 0.014), 1.0, 6, 4, 0.0)
        board(p, (0.05, y, -0.06), (wide - 0.05, y, -0.06), 0.13, 0.05, V((0, 0, 1)), n=3)
        p.sweep("iron", [(0.0, y, -0.088), (wide * 0.5, y, -0.088)], plank(0.07, 0.014, 0.004), lambda i, t: 1.0, V((0, 0, 1)), 1.0, smooth=False)
    for f in (1, -1):
        c = V((wide - 0.14, high * 0.5, f * 0.065))
        p.lump("iron", c + V((0, 0.07, -f * 0.012)), (0.045, 0.045, 0.014), 1.0, 8, 4, 0.0)
        p.sweep("iron", [c + V((math.sin(a) * 0.065, math.cos(a) * 0.075, 0)) for a in [2 * math.pi * i / 10 for i in range(11)]], circle(5), lambda i, t: 0.013, V((0, 0, f)), 1.0)


def rays():
    out, g = [], math.pi * (3 - math.sqrt(5))
    for i in range(40):
        y = 1 - (i + 0.5) / 40 * 2
        r = math.sqrt(1 - y * y)
        out.append(V((math.cos(g * i) * r, y, math.sin(g * i) * r)))
    return out


def shade(p, others, reach):
    """How much of the sky each corner sees, near things darkening most."""
    tree = BVHTree.FromPolygons(others[0], others[1])
    sky = rays()
    light = {}
    normals = [V((0, 0, 0)) for _ in p.v]
    for f in p.f:
        n = (p.v[f[1]] - p.v[f[0]]).cross(p.v[f[2]] - p.v[f[0]])
        for c in f:
            normals[c] += n
    for i, v in enumerate(p.v):
        if normals[i].length < 1e-12:
            light[i] = 1.0
            continue
        n = normals[i].normalized()
        o = v + n * 0.012
        got = all_ = 0.0
        for d in sky:
            c = d.dot(n)
            if c <= 0.05:
                continue
            all_ += c
            hit = tree.ray_cast(o, d, reach)
            got += c if hit[0] is None else c * (hit[3] / reach) ** 1.0 * 0.8
        light[i] = got / all_ if all_ else 1.0
    return light


def write(p, name, light):
    me = bpy.data.meshes.new(name)
    me.from_pydata([(v.x, -v.z, v.y) for v in p.v], [], p.f)
    names = [n for n in BASE if any(STUFF[m][0] == n for m in p.m)]
    for n in names:
        me.materials.append(bpy.data.materials.get(n) or bpy.data.materials.new(n))
    hue = {k: (names.index(m), [(c / b) ** 2.2 for c, b in zip(t, BASE[m])]) for k, (m, t) in STUFF.items() if m in names}
    uv = me.uv_layers.new(name="UVMap")
    col = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    for k, poly in enumerate(me.polygons):
        poly.material_index, c = hue[p.m[k]]
        poly.use_smooth = p.smooth[k]
        for j, li in enumerate(poly.loop_indices):
            u, v = p.uv[k][j]
            uv.data[li].uv = (u, 1.0 - v)
            g = min(1.0, p.tone[k] * (0.16 + 0.84 * light[p.f[k][j]] ** 1.15))
            col.data[li].color = (min(1.0, g * c[0]), min(1.0, g * c[1]), min(1.0, g * c[2]), 1.0)
    me.update()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


bpy.ops.wm.read_factory_settings(use_empty=True)


def surroundings(p):
    """The roof, the walls behind and the ground throw shade but are not written."""
    ov, of = list(p.v), [list(f) for f in p.f]

    def block(q):
        n = len(ov)
        ov.extend(V(c) for c in q)
        of.append([n, n + 1, n + 2, n + 3])

    for s in (-1, 1):
        for i in range(3):
            (x0, _), (x1, _) = PROFILE[i], PROFILE[i + 1]
            for k in range(8):
                z0, z1 = -OVER + OVER * k / 4, -OVER + OVER * (k + 1) / 4
                d = 0.05 if KIND == "log" else THICK * 0.5
                block([(s * x0, roof_y(x0, z0) - d, z0), (s * x1, roof_y(x1, z0) - d, z0), (s * x1, roof_y(x1, z1) - d, z1), (s * x0, roof_y(x0, z1) - d, z1)])
        x = s * (W - 0.02)
        block([(x, 0, -L), (x, 0, L), (x, WALL, L), (x, WALL, -L)])
    block([(-19, 0, -19), (19, 0, -19), (19, 0, 19), (-19, 0, 19)])
    return ov, of


PARTS = {
    "log": (walls, purlins, stones, doorway, gable_boards, bench, firewood),
    "reed": (staves, purlins, stones, doorway, gable_boards, oars, bench),
    "daub": (frame, purlins, stones, doorway, bench), "home": (frame, purlins, stones, doorway, bench),
    "lodge": (staves, purlins, stones, doorway, gable_boards), "hall": (staves, purlins, stones, doorway, gable_boards),
}


def save(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_normals=True, export_tangents=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_materials="EXPORT", export_image_format="NONE")


def main():
    for kind, makers in PARTS.items():
        setup(kind)
        house, count = Part(), []
        for make in makers:
            n = sum(len(f) - 2 for f in house.f)
            make(house)
            count.append(f"{make.__name__} {sum(len(f) - 2 for f in house.f) - n}")
        write(house, kind, shade(house, surroundings(house), 1.1))
        print(kind, "tris", sum(len(f) - 2 for f in house.f), count)
    setup("log")
    for name, make, size in (("smith", smith, ()), ("leaf", leaf, (1.2, 2.0)), ("leaf_wide", leaf, (0.9, 2.45))):
        part = Part()
        make(part, *size)
        write(part, name, shade(part, (part.v, part.f), 0.25))
    save(sys.argv[-1])


if __name__ == "__main__":
    main()
