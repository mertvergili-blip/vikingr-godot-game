"""Builds the log house of the smith in Blender and bakes the shade into it.

    python -m venv v && v/bin/pip install bpy   (Python 3.13)
    v/bin/python tools/blend_house.py assets/props/log_house.glb

Measures are those of Norse.house("log") with Homes.ROOM, in the game's axes:
y up, door at +z. Materials carry names only; the game hangs its own on them.
"""
import math
import random
import sys

import bpy
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree

W, L, WALL, RIDGE, OVER, LIFT = 3.15, 4.35, 2.75, 5.9, 5.05, 0.55
PROFILE = [(0.0, 5.9), (1.26, 4.7345), (2.52, 3.569), (3.9, 2.45)]
GAP_X, GAP_Y, SILL = 1.2, 2.25, 0.25
LOG, COURSE = 0.165, 0.3003
V = Vector
rnd = random.Random(7)


def roof_y(x, z):
    ax = abs(x)
    y = PROFILE[-1][1]
    for (x0, y0), (x1, y1) in zip(PROFILE, PROFILE[1:]):
        if x0 <= ax <= x1:
            y = y0 + (y1 - y0) * (ax - x0) / (x1 - x0)
            break
    return y + (abs(z) / OVER) ** 2 * LIFT * (1 - ax / 3.9)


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
                us = [u[0] + (u[1] - u[0]) * c / k for c in (j, j + 1)]
                self.face([base + (i + 1) * k + j, base + (i + 1) * k + j1, base + i * k + j1, base + i * k + j], mat,
                          [(us[0], rows[i + 1]), (us[1], rows[i + 1]), (us[1], rows[i]), (us[0], rows[i])], tone, smooth)
        for end in (0, n - 1):
            ring = [base + end * k + j for j in range(k)]
            # Corners of their own, so the sawn face stays flat in the light.
            own = len(self.v)
            self.v += [self.v[c] for c in ring]
            r = max(max(abs(a), abs(b)) for a, b in shape)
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
    n = max(3, int((b - a).length / 1.15) + 2)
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
    p.sweep("log", pts, circle(9, rnd.random()), size, V((0, 1, 0.01)), tone or rnd.uniform(0.74, 1.06), (u0, u0 + 1.0), 4.2, "logend", 0.022)


def walls(p):
    for r in range(int((WALL + 0.1) / COURSE)):
        for s in (-1, 1):
            y = 0.3 + r * COURSE
            log(p, (s * W, y, -L - rnd.uniform(0.26, 0.42)), (s * W, y, L + rnd.uniform(0.26, 0.42)))
            # Moss stuffed between the logs.
            q = y + COURSE * 0.5
            p.sweep("moss", [(s * (W + 0.095), q + 0.012 * math.sin(i * 2.1 + r), -L + 0.15 + i * (2 * L - 0.3) / 9) for i in range(10)], circle(4, 0.78), lambda i, t: 0.03 + 0.014 * math.sin(i * 3.3 + r), tone=rnd.uniform(0.6, 0.9), vper=1.2)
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
                    p.sweep("moss", [(e * (a + (W - 0.2 - a) * t / 5), y + COURSE * 0.5 + 0.012 * math.sin(t * 2.7 + i), s * (L + 0.095)) for t in range(6)], circle(4, 0.78), lambda k, t: 0.03 + 0.012 * math.sin(k * 3.1 + i), tone=rnd.uniform(0.6, 0.9), vper=1.2)
        y += COURSE
        i += 1
    # The long beams that carry the roof show their ends under it.
    for s in (-1, 1):
        for x in (1.15, 2.2):
            for e in (-1, 1):
                z = OVER - 0.12
                log(p, (s * x, roof_y(x, L) - 0.27, e * (L - 0.1)), (s * x, roof_y(x, z) - 0.24, e * z), 0.115, 0.8)
    for e in (-1, 1):
        log(p, (0, roof_y(0, L) - 0.3, e * (L - 0.1)), (0, roof_y(0, OVER) - 0.27, e * (OVER - 0.1)), 0.14, 0.8)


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
    for e in (-1, 1):
        z = e * (OVER + 0.06)
        for s in (-1, 1):
            pts = [V((s * x, roof_y(x, OVER) - 0.07 + 0.0, z)) for x in (-0.05, 0.63, 1.26, 1.9, 2.52, 3.2, 3.98)]
            p.sweep("wood", pts, plank(0.09, 0.36, 0.02), lambda i, t: (1.0, 1.0 + 0.25 * max(0, t - 0.8) * 5), V((0, 1, 0)), 0.95, strip(0.9), 4.2, None, 0.012, False)
            # A lath covers the joint to the turf.
            p.sweep("wood", [q + V((0, 0.19, e * 0.02)) for q in pts], plank(0.15, 0.06, 0.012), lambda i, t: 1.0, V((0, 1, 0)), 0.8, strip(0.42), 4.2, None, 0.008, False)
            a, b = pts[1], pts[5]
            d = (b - a).normalized()
            for i in range(len(pts) - 2 if e > 0 else 0):
                a, b = pts[i].lerp(pts[i + 1], 0.25 if i == 0 else 0.0), pts[i + 1]
                d = (b - a).normalized()
                braid(p, a + V((0, 0, e * 0.045)), d, V((-d.y, d.x, 0)), (0, 0, e), (b - a).length, 0.085, 0.44, 0.026, curls=False)
            beast(p, V((s * 0.16, RIDGE + LIFT + 0.22, z)), (s, 0, 0), (0, 1, 0), 0.82, (0, 0, e))


def doorway(p):
    z = L + 0.16
    face = z + 0.22
    for s in (-1, 1):
        x = s * (GAP_X * 0.5 + 0.17)
        board(p, (x, SILL - 0.22, z - 0.15), (x, GAP_Y + 0.02, z - 0.15), 0.35, 0.64, tone=0.9, n=7)
        board(p, (x, SILL - 0.05, face + 0.0), (x, GAP_Y, face), 0.30, 0.07, tone=1.0, n=6)
        braid(p, (x, SILL + 0.05, face + 0.035), (0, 1, 0), (1, 0, 0), (0, 0, 1), GAP_Y - SILL - 0.12, 0.082, 0.46, 0.027)
    board(p, (-1.16, GAP_Y + 0.17, z), (1.16, GAP_Y + 0.17, z), 0.34, 0.50, V((0, 0, 1)), tone=0.95, n=8)
    braid(p, (-0.98, GAP_Y + 0.17, z + 0.25), (1, 0, 0), (0, 1, 0), (0, 0, 1), 1.96, 0.09, 0.49, 0.03)
    for s in (-1, 1):
        beast(p, (s * 1.16, GAP_Y + 0.20, z + 0.06), (s, 0, 0), (0, 1, 0), 0.40, (0, 0, 1), "carved", 0.95)
    # Small roof of split boards on two struts.
    top = GAP_Y + 0.72
    for i in range(9):
        x = -1.24 + i * 0.31
        q = rnd.uniform(-0.05, 0.05)
        board(p, (x, top + 0.02 + 0.012 * (i % 2), L + 0.10), (x, top - 0.42 + 0.012 * (i % 2), z + 0.92 + q), 0.30, 0.04, V((0, 1, 0)), n=3, wear=0.008, c=0.01)
    for s in (-1, 1):
        x = s * 1.12
        board(p, (x, top - 0.36, z + 0.74), (x, top - 0.02, L + 0.12), 0.09, 0.10, V((0, 1, 0)), n=3)
        p.sweep("wood", [(x, GAP_Y - 0.25, z + 0.04), (x, GAP_Y - 0.10, z + 0.26), (x, GAP_Y + 0.12, z + 0.44), (x, top - 0.38, z + 0.70)], plank(0.085, 0.10), lambda i, t: 1.0, V((1, 0, 0)), 0.9, strip(), 4.2, None, 0.006, False)
    board(p, (-1.34, top - 0.42, z + 0.72), (1.34, top - 0.42, z + 0.72), 0.09, 0.10, V((0, 1, 0)), n=4)
    board(p, (-GAP_X * 0.5, SILL - 0.02, z - 0.06), (GAP_X * 0.5, SILL - 0.02, z - 0.06), 0.46, 0.08, V((0, 1, 0)), tone=0.8, n=4)
    # A horseshoe over the door, for it is the smith who lives here.
    c = V((0, GAP_Y + 0.17, z + 0.30))
    p.sweep("iron", [c + V((math.sin(a) * 0.095, -math.cos(a) * 0.11, 0)) for a in [-2.5 + 5.0 * i / 10 for i in range(11)]], plank(0.045, 0.02, 0.006), lambda i, t: 1.0, V((0, 0, 1)), 1.0, vper=1.0)


def yard(p):
    """What stands and hangs about the house."""
    z = L + 0.23
    # Bench under the wall: half a log on four legs.
    for x0, x1 in ((1.45, 2.95),):
        half = [(math.cos(a) * 1.0, math.sin(a) * 0.72) for a in [math.pi + math.pi * i / 6 for i in range(7)]]
        p.sweep("log", line((x0, 0.62, z + 0.36), (x1, 0.62, z + 0.36), 5), half, lambda i, t: 0.19, V((0, 1, 0)), 1.0, (0.1, 0.9), 4.2, "logend", 0.01)
        for x in (x0 + 0.2, x1 - 0.2):
            for d in (-0.1, 0.1):
                p.sweep("wood", [(x, 0.55, z + 0.36 + d), (x + 0.02, 0.0, z + 0.36 + d * 1.9)], circle(6), lambda i, t: 0.035, V((1, 0, 0)), 0.8, strip(), 4.2)
    # Tools on pegs: tongs and two hammers.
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
    # Split firewood stacked dry under the eaves.
    for row in range(6):
        for i in range(17 - row % 2):
            zz = -3.2 + i * 0.158 + (row % 2) * 0.079
            r = rnd.uniform(0.070, 0.086)
            k = rnd.choice([3, 4, 6])
            out = W + 0.62 + rnd.uniform(-0.04, 0.05)
            p.sweep("log", [(W + 0.17, 0.16 + row * 0.138, zz), (out, 0.16 + row * 0.138, zz)], circle(k, rnd.random() * 6), lambda i, t, r=r: r * (1.15 if k < 6 else 1.0), V((0, 1, 0)), rnd.uniform(0.8, 1.1), (0.1, 0.6), 4.2, "logend", 0.0, k == 6)
    for zz in (-3.34, -0.60):
        board(p, (W + 0.42, -0.1, zz), (W + 0.42, 1.12, zz), 0.07, 0.07, n=3)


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


def leaf(p):
    """The door itself, hinge at the origin and reaching to +x."""
    wide, high = GAP_X, GAP_Y - SILL
    edges = [0.0, 0.27, 0.50, 0.79, 0.99, wide]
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
    names = sorted(set(p.m))
    for n in names:
        me.materials.append(bpy.data.materials.get(n) or bpy.data.materials.new(n))
    uv = me.uv_layers.new(name="UVMap")
    col = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    for k, poly in enumerate(me.polygons):
        poly.material_index = names.index(p.m[k])
        poly.use_smooth = p.smooth[k]
        for j, li in enumerate(poly.loop_indices):
            u, v = p.uv[k][j]
            uv.data[li].uv = (u, 1.0 - v)
            g = min(1.0, p.tone[k] * (0.16 + 0.84 * light[p.f[k][j]] ** 1.15))
            col.data[li].color = (g, g, g, 1.0)
    me.update()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


bpy.ops.wm.read_factory_settings(use_empty=True)
house, door = Part(), Part()
for make in (walls, stones, doorway, gable_boards, yard):
    make(house)
leaf(door)
# The roof, the walls behind and the ground throw shade but are not written.
ov, of = list(house.v), [list(f) for f in house.f]


def block(q):
    n = len(ov)
    ov.extend(V(c) for c in q)
    of.append([n, n + 1, n + 2, n + 3])


for s in (-1, 1):
    for i in range(3):
        (x0, _), (x1, _) = PROFILE[i], PROFILE[i + 1]
        for k in range(8):
            z0, z1 = -OVER + OVER * k / 4, -OVER + OVER * (k + 1) / 4
            block([(s * x0, roof_y(x0, z0) - 0.05, z0), (s * x1, roof_y(x1, z0) - 0.05, z0), (s * x1, roof_y(x1, z1) - 0.05, z1), (s * x0, roof_y(x0, z1) - 0.05, z1)])
    block([(s * (W - 0.02), 0, -L), (s * (W - 0.02), 0, L), (s * (W - 0.02), 3, L), (s * (W - 0.02), 3, -L)])
block([(-9, 0, -9), (9, 0, -9), (9, 0, 9), (-9, 0, 9)])
objs = [write(house, "house", shade(house, (ov, of), 1.1)), write(door, "leaf", shade(door, (door.v, door.f), 0.25))]
for o in objs:
    o.data.calc_loop_triangles()
    print(o.name, "tris", len(o.data.loop_triangles), [m.name for m in o.data.materials])
bpy.ops.export_scene.gltf(filepath=sys.argv[-1], export_format="GLB", export_yup=True, export_normals=True, export_tangents=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_materials="EXPORT", export_image_format="NONE")
