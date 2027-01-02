"""Builds what stands about the villages in Blender, in the manner of
blend_house.py and with its four materials.

    v/bin/python tools/blend_props.py assets/props/yard.glb

Measures follow the collisions and the places of work in Structures, Trades
and VillageLife: y up, metres, feet on the ground.
"""
import math
import random
import sys

import blend_house as h
from blend_house import V, Part, board, braid, circle, line, log, plank, strip


def rnd():
    return h.rnd


def ring(p, mat, y, r, tone, k=16, thick=0.014, high=0.022, tilt=0.0):
    """A hoop: only the sides that can be seen."""
    base = len(p.v)
    for i in range(k):
        a = 2 * math.pi * i / k
        for rr, yy in ((r - 0.01, y - high), (r + thick, y - high * 0.6), (r + thick, y + high * 0.6), (r - 0.01, y + high)):
            p.v.append(V((math.cos(a) * rr, yy + tilt * math.cos(a), math.sin(a) * rr)))
    lo, hi = [c / 512 for c in rnd().choice(h.BOARDS)]
    for i in range(k):
        i1 = (i + 1) % k
        for j in range(3):
            q = [base + i * 4 + j, base + i * 4 + j + 1, base + i1 * 4 + j + 1, base + i1 * 4 + j]
            u = [lo + (hi - lo) * c / 3 for c in (j, j + 1)]
            p.face(q, mat, [(u[0], i * 0.05), (u[1], i * 0.05), (u[1], i * 0.05 + 0.05), (u[0], i * 0.05 + 0.05)], tone)


def cask(p, high=1.0, belly=0.37, rim=0.30, n=14, lid=True, water=False):
    """Bent staves held by split willow, the head let in below the rim."""
    prof = [(0.0, rim), (0.25, rim + (belly - rim) * 0.78), (0.5, belly), (0.75, rim + (belly - rim) * 0.78), (1.0, rim)]
    half = math.pi / n
    for i in range(n):
        a0 = 2 * math.pi * i / n
        lo, hi = [c / 512 for c in rnd().choice(h.BOARDS)]
        v0, tone = rnd().random(), rnd().uniform(0.74, 1.06)
        base = len(p.v)
        out = rnd().uniform(-0.004, 0.005)
        top = rnd().uniform(-0.008, 0.006)
        for t, r in prof:
            r += out
            y = t * high + (top if t == 1.0 else 0.0)
            # Outline of a stave: its seams are worn, the inside hollow.
            for a, rr in ((-half * 0.99, r - 0.014), (-half * 0.72, r), (half * 0.72, r), (half * 0.99, r - 0.014), (half * 0.99, r - 0.045), (-half * 0.99, r - 0.045)):
                p.v.append(V((math.cos(a0 + a) * rr, y, math.sin(a0 + a) * rr)))
        u = [lo, lo + (hi - lo) * 0.14, lo + (hi - lo) * 0.86, hi]
        for k in range(len(prof) - 1):
            for j in range(3):
                q = [base + k * 6 + j, base + (k + 1) * 6 + j, base + (k + 1) * 6 + j + 1, base + k * 6 + j + 1]
                v = [v0 + prof[c][0] * high / 2.6 for c in (k, k + 1)]
                p.face(q, "wood", [(u[j], v[0]), (u[j], v[1]), (u[j + 1], v[1]), (u[j + 1], v[0])], tone, False)
        e = base + 24
        p.face([e, e + 5, e + 4, e + 3, e + 2, e + 1], "wood", [(lo, v0), (lo, v0 + 0.01), (hi, v0 + 0.01), (hi, v0), (u[2], v0), (u[1], v0)], tone * 1.1, False)
        # The inside of the rim, seen above the head.
        d = base + 18
        p.face([e + 4, e + 5, d + 5, d + 4], "wood", [(hi, v0), (lo, v0), (lo, v0 + 0.1), (hi, v0 + 0.1)], tone * 0.8, False)
    at = lambda t: next(r0 + (r1 - r0) * (t - t0) / (t1 - t0) for (t0, r0), (t1, r1) in zip(prof, prof[1:]) if t0 <= t <= t1)
    for t in (0.05, 0.095, 0.27, 0.315, 0.69, 0.735, 0.90, 0.945):
        ring(p, "beam", t * high, at(t), rnd().uniform(0.62, 0.9), 14, 0.017, 0.021, rnd().uniform(-0.004, 0.004))
    r = rim - 0.03
    if lid:
        y = high * 0.965
        cuts = [-1.0, -0.56, -0.12, 0.3, 0.7, 1.0]
        for a, b in zip(cuts, cuts[1:]):
            lo, hi = [c / 512 for c in rnd().choice(h.BOARDS)]
            xs = [a + 0.008 + (b - a - 0.016) * k / 3 for k in range(4)]
            pts = [(x, math.sqrt(max(0, 1 - x * x))) for x in xs] + [(x, -math.sqrt(max(0, 1 - x * x))) for x in xs[::-1]]
            i = len(p.v)
            p.v += [V((x * r, y, z * r)) for x, z in pts]
            p.face(list(range(i, i + len(pts))), "wood", [(lo + (hi - lo) * (x - a) / (b - a), z * r / 2.6) for x, z in pts], rnd().uniform(0.85, 1.1), False)
        board(p, (-r * 0.93, y + 0.012, 0.05), (r * 0.93, y + 0.012, 0.05), 0.09, 0.022, V((0, 0, 1)), n=2, c=0.006)
        p.sweep("beam", [(0.11, y, -0.12), (0.11, y + 0.05, -0.12)], circle(6), lambda i, t: 0.026, V((1, 0, 0)), 0.9, strip(), 4.2)
    else:
        i = len(p.v)
        p.v += [V((math.cos(a) * r, high * 0.80, -math.sin(a) * r)) for a in [2 * math.pi * k / 14 for k in range(14)]]
        p.face(list(range(i, i + 14)), "iron", [(0.5 + 0.1 * math.cos(k), 0.5 + 0.1 * math.sin(k)) for k in range(14)], 0.35, False)


def barrel(p):
    cask(p)


def tub(p):
    """Half a cask of water for the hot iron."""
    cask(p, 0.56, 0.31, 0.31, 12, False)


def crate(p):
    """One metre each way; the game makes it smaller."""
    r = rnd()
    for s in (-1, 1):
        for ax in (0, 1):
            for i in range(4):
                y = 0.135 + i * 0.235
                q = lambda t, o: (t, y, o) if ax == 0 else (o, y, t)
                p.sweep("wood", line(q(-0.46, s * (0.455 + 0.008 * (i % 2))), q(0.46, s * (0.455 + 0.008 * (i % 2))), 3), plank(0.05, 0.228, 0.012), lambda i, t: 1.0, V((0, 1, 0)), r.uniform(0.75, 1.1), strip(), 4.2, None, 0.008, False)
    for x in (-1, 1):
        for z in (-1, 1):
            board(p, (x * 0.465, 0, z * 0.465), (x * 0.465, 0.985, z * 0.465), 0.12, 0.12, mat="beam", n=3, wear=0.01, c=0.02)
            for y in (0.16, 0.5, 0.84):
                p.lump("iron", (x * 0.465, y, z * 0.528), (0.016, 0.016, 0.01), 1.0, 5, 3, 0.0)
                p.lump("iron", (x * 0.528, y, z * 0.465), (0.01, 0.016, 0.016), 1.0, 5, 3, 0.0)
    # Lid of four boards on two battens.
    for i in range(4):
        x = -0.375 + i * 0.25
        board(p, (x, 0.985 + 0.005 * (i % 2), -0.51 + r.uniform(-0.01, 0.01)), (x, 0.985 + 0.005 * (i % 2), 0.51 + r.uniform(-0.01, 0.01)), 0.246, 0.05, V((0, 1, 0)), n=3, wear=0.008, c=0.012, tone=r.uniform(0.85, 1.12))
    for z in (-0.33, 0.33):
        board(p, (-0.46, 1.025, z), (0.46, 1.025, z), 0.10, 0.04, V((0, 1, 0)), "beam", n=3, c=0.01)
    # Rope to lift it by.
    for s in (-1, 1):
        for e in (-1, 1):
            p.lump("wood", (s * 0.505, 0.69, e * 0.17), (0.03, 0.035, 0.035), 1.2, 6, 4, 0.1)
        p.sweep("wood", [(s * (0.51 + 0.05 * math.sin(a)), 0.69 - 0.16 * math.sin(a), -0.17 * math.cos(a)) for a in [math.pi * i / 8 for i in range(9)]], circle(5), lambda i, t: 0.02, V((1, 0, 0)), 1.25, vper=0.6)


def signpost(p):
    """A carved post with two arms, pointed and cut with runes."""
    post = [(-0.4, 0.10), (0.1, 0.10), (0.9, 0.09), (1.2, 0.088), (1.86, 0.085), (1.90, 0.105), (1.96, 0.105), (2.0, 0.07), (2.10, 0.085), (2.18, 0.045), (2.22, 0.01)]
    p.sweep("beam", [(0, y, 0) for y, _ in post], circle(8, 0.39), lambda i, t: post[i][1], V((1, 0, 0)), 1.0, strip(), 4.2, None, 0.008)
    braid(p, (0, 0.28, 0.085), (0, 1, 0), (1, 0, 0), (0, 0, 1), 0.85, 0.045, 0.30, 0.018, curls=False)
    for at, yaw, roll, far in (((0.28, 1.72, 0.10), 0.25, 0.04, 1), ((-0.26, 1.38, 0.10), -0.4, -0.03, -1)):
        d = V((math.cos(yaw) * far, roll * far, -math.sin(yaw) * far)).normalized()
        out = V((math.sin(yaw), 0, math.cos(yaw)))
        c, up = V(at), V((0, 1, 0))
        pts = [c + d * t for t in (-0.50, -0.25, 0.1, 0.36, 0.52)]
        p.sweep("door", pts, plank(0.24, 0.05, 0.012), lambda i, t: ((1.0, 1.0, 1.0, 1.05, 0.08)[i], 1.0), out, 1.05, strip(), 4.2, None, 0.008, False)
        # Each rune is a stave with twigs: (height, side, rise).
        runes = {"b": [(0.06, 1, -0.03), (0.0, 1, 0.03), (0.0, 1, -0.03), (-0.06, 1, 0.03)], "r": [(0.06, 1, -0.03), (0.0, 1, 0.03), (0.0, 1, -0.06)], "f": [(0.02, 1, 0.035), (-0.02, 1, 0.035)],
                 "t": [(0.06, 1, -0.035), (0.06, -1, -0.035)], "n": [(0.015, 1, -0.03), (0.015, -1, 0.03)], "u": [(0.06, 1, -0.05)], "a": [(0.03, 1, -0.03)], "i": []}
        for i, c_ in enumerate("bruinta"[:6] if far > 0 else "fitnar"):
            along = d * far  # read from left to right on both arms
            a = c + along * ((-0.34 if far > 0 else -0.27) + i * 0.115) + out * 0.0265
            p.sweep("iron", [a - up * 0.062, a + up * 0.062], plank(0.012, 0.008, 0.002), lambda i, t: 1.0, out, 0.45, smooth=False)
            for y, side, rise in runes[c_]:
                p.sweep("iron", [a + up * y, a + up * (y + rise) + along * 0.038 * side], plank(0.012, 0.008, 0.002), lambda i, t: 1.0, out, 0.45, smooth=False)
        q = V((0, at[1], 0.10)) + out * 0.03
        p.lump("iron", q, (0.018, 0.018, 0.012), 1.0, 6, 4, 0.0)
    for i in range(7):
        a = i * 0.9 + 0.2
        p.lump("stone", (math.cos(a) * 0.17, 0.02, math.sin(a) * 0.17), (0.10, 0.09 + 0.02 * (i % 3), 0.09), rnd().uniform(0.75, 1.1), 6, 4)


def log_pile(p):
    """Ten trunks on two bearers, kept from rolling by four stakes."""
    r = rnd()
    for row in range(3):
        for i in range(4 - row):
            x = (i - (3 - row) * 0.5) * 0.44
            y = 0.27 + row * 0.375
            o = r.uniform(-0.10, 0.10)
            log(p, (x, y, -1.0 + o), (x, y, 1.0 + o + r.uniform(-0.05, 0.05)), r.uniform(0.205, 0.222))
            if r.random() < 0.5:
                # Stub of a branch.
                z, a = r.uniform(-0.7, 0.7), r.uniform(0.6, 2.5)
                d = V((math.cos(a), math.sin(a), 0))
                p.sweep("log", [V((x, y, z)) + d * 0.17, V((x, y, z)) + d * 0.255 + V((0, 0, 0.02))], circle(6), lambda i, t: 0.04 - 0.008 * t, V((0, 0, 1)), 0.9, (0.1, 0.5), 4.2, "logend")
    for z in (-0.62, 0.62):
        log(p, (-1.0, 0.0, z), (1.0, 0.0, z), 0.09, 0.8)
        for s in (-1, 1):
            p.sweep("log", [(s * 0.96, -0.3, z), (s * 0.93, 0.95, z)], circle(6), lambda i, t: 0.05 - 0.008 * t, V((1, 0, 0)), 0.9, (0.1, 0.5), 4.2, "logend")


def bench(p):
    """A trunk split down the middle, flat side up, let into two blocks."""
    r, top = 0.27, 0.50
    half = [(math.cos(a), math.sin(a)) for a in [math.pi + math.pi * i / 7 for i in range(8)]]
    pts = line((-1.1, top, 0), (1.1, top, 0), 6)
    p.sweep("log", pts, half, lambda i, t: r * (0.98 + 0.05 * math.sin(i * 2.0)), V((0, 1, 0)), 0.95, (0.05, 0.9), 4.2, "logend", 0.018)
    # The seat is hewn smooth by axe and breeches.
    for k in range(3):
        z = (k - 1) * 0.165
        board(p, (-1.08, top + 0.004, z), (1.08, top + 0.004, z), 0.167, 0.03, V((0, 1, 0)), "door", n=6, wear=0.008, c=0.008, tone=1.08)
    for s in (-1, 1):
        p.sweep("log", line((s * 0.72, 0.11, -0.34), (s * 0.72, 0.11, 0.34), 3), circle(8), lambda i, t: 0.15, V((0, 1, 0)), 0.85, (0.1, 0.9), 4.2, "logend", 0.012)


def stump(p):
    """A block to sit on or to split on, half a metre high."""
    prof = [(-0.15, 0.27), (0.02, 0.265), (0.10, 0.25), (0.28, 0.24), (0.46, 0.235), (0.48, 0.225)]
    p.sweep("log", [(0, y, 0) for y, _ in prof], circle(11), lambda i, t: prof[i][1], V((1, 0, 0)), 0.95, (0.0, 1.0), 4.2, "logend", 0.02)
    for i in range(4):
        a = i * 1.7 + 0.4
        p.sweep("log", [(math.cos(a) * 0.16, 0.14, math.sin(a) * 0.16), (math.cos(a) * 0.28, 0.05, math.sin(a) * 0.28), (math.cos(a) * 0.38, -0.05, math.sin(a) * 0.38)], circle(6), lambda i, t: 0.07 - 0.035 * t, V((0, 1, 0)), 0.85, (0.1, 0.6), 4.2)


def anvil(p):
    """Iron on a banded block; the face lies at 0.84."""
    prof = [(-0.12, 0.34), (0.05, 0.325), (0.3, 0.30), (0.53, 0.295), (0.55, 0.28)]
    p.sweep("log", [(0, y, 0) for y, _ in prof], circle(12), lambda i, t: prof[i][1], V((1, 0, 0)), 0.9, (0.0, 1.0), 4.2, "logend", 0.014)
    for y, r in ((0.13, 0.322), (0.44, 0.304)):
        ring(p, "iron", y, r, 0.95, 14, 0.012, 0.03)
    # Feet, waist and body, swept upward.
    foot = [(0.55, 0.21, 0.13), (0.60, 0.21, 0.13), (0.635, 0.13, 0.085), (0.68, 0.11, 0.075), (0.715, 0.17, 0.095), (0.74, 0.20, 0.10)]
    p.sweep("iron", [(0.0, y, 0) for y, _, _ in foot], plank(2, 2, 0.35), lambda i, t: (foot[i][1], foot[i][2]), V((0, 0, 1)), 1.0, (0.0, 0.6), 1.0, None, 0.0, False)
    body = [(-0.27, 0.050, 0.095), (-0.25, 0.055, 0.10), (0.16, 0.055, 0.10), (0.19, 0.045, 0.075), (0.28, 0.038, 0.058), (0.38, 0.024, 0.036), (0.45, 0.008, 0.012)]
    # The horn rises to a point while the face stays level.
    p.sweep("iron", [(x, 0.84 - hy, 0) for x, hy, _ in body], plank(2, 2, 0.28), lambda i, t: (body[i][2], body[i][1]), V((0, 1, 0)), 1.25, (0.0, 0.6), 1.0, None, 0.0, False)
    # Long spikes hold it down.
    for s in (-1, 1):
        for e in (-1, 1):
            p.sweep("iron", [(s * 0.17, 0.53, e * 0.15), (s * 0.175, 0.625, e * 0.135)], circle(5), lambda i, t: 0.014, V((1, 0, 0)), 0.9)
    # Tongs and a hammer hang from the band.
    for s in (-1, 1):
        p.sweep("iron", [(0.305, 0.49, s * 0.03 - 0.1), (0.318, 0.30, s * 0.035 - 0.1), (0.335, 0.08, s * 0.05 - 0.1)], circle(5), lambda i, t: 0.012, V((1, 0, 0)), 1.0)


def hearth(p):
    """Field stones laid dry round a bed of clay, blackened at the lip."""
    r = rnd()
    hx, hz = 0.75, 0.5
    for row in range(5):
        y, n = 0.03 + row * 0.155, 0
        around = [((-hx, hz), (hx, hz)), ((hx, hz), (hx, -hz)), ((hx, -hz), (-hx, -hz)), ((-hx, -hz), (-hx, hz))]
        for a, b in around:
            a, b = V((a[0], y, a[1])), V((b[0], y, b[1]))
            d, run = (b - a).normalized(), (-0.16, -0.02, -0.11, 0.04, -0.07)[row]
            while run < (b - a).length - 0.04:
                w = r.uniform(0.17, 0.42)
                h_ = r.uniform(0.088, 0.112)
                m = a + d * min(run + w / 2, (b - a).length)
                ax = (w * 0.57, h_, 0.13) if abs(d.x) > 0.5 else (0.13, h_, w * 0.57)
                p.lump("stone", m + V((0, r.uniform(-0.02, 0.02), 0)), ax, r.uniform(0.62, 1.12) * (0.42 if row == 4 else 0.8 if row == 3 else 1.0), 7, 4, 0.3)
                run += w * 0.94
    # Charcoal over the glow, thinner in the middle where the blast comes in.
    for k in range(84):
        a, q = k * 2.4, math.sqrt((k + 6) / 90)
        p.lump("iron", (math.cos(a) * q * 0.60, 0.735 + 0.05 * (1 - q) + r.uniform(-0.01, 0.015), math.sin(a) * q * 0.37), (0.062, 0.042, 0.05), r.uniform(0.16, 0.34), 5, 3, 0.35)
    # Clay fills the middle under the coals.
    p.sweep("stone", [(0, 0.5, 0), (0, 0.705, 0)], plank(1.36, 0.86, 0.1), lambda i, t: 1.0, V((0, 0, 1)), 0.3, (0, 1), 1.0, None, 0.0, False)


def smithy(p):
    """Posts, plates and rafters of the open forge, with its wall of tools."""
    r = rnd()
    drop, run = 1.65 / 2.5, 2.5
    roof = lambda z: 3.9 - drop * abs(z)
    for x in (-2.0, 2.0):
        for z in (-1.6, 1.6):
            post = [(-0.4, 0.15), (0.25, 0.15), (0.30, 0.125), (0.38, 0.14), (0.45, 0.115), (1.95, 0.105), (2.02, 0.135), (2.10, 0.11), (2.3, 0.14), (2.45, 0.14)]
            p.sweep("beam", [(x, y, z) for y, _ in post], circle(8, 0.39), lambda i, t: post[i][1], V((1, 0, 0)), 1.0, strip(), 4.2, None, 0.01)
            e, s = (1 if z > 0 else -1), (1 if x > 0 else -1)
            # Knees to both beams, grown to their bend.
            for q in ([(x - s * 0.08, 1.75, z), (x - s * 0.20, 2.05, z), (x - s * 0.50, 2.38, z)], [(x, 1.75, z - e * 0.08), (x, 2.05, z - e * 0.20), (x, 2.38, z - e * 0.50)]):
                p.sweep("beam", q, plank(0.11, 0.11, 0.02), lambda i, t: 1.0, V((0, 0, 1)) if q[0][2] == q[2][2] else V((1, 0, 0)), 0.9, strip(), 4.2, None, 0.006, False)
            p.lump("stone", (x, 0.0, z), (0.27, 0.13, 0.27), r.uniform(0.8, 1.0), 9, 4)
    for z in (-1.6, 1.6):
        board(p, (-2.55, 2.52, z), (2.55, 2.52, z), 0.20, 0.20, V((0, 1, 0)), "beam", n=7, wear=0.015, c=0.03)
        for s in (-1, 1):
            p.sweep("carved", [(s * 2.55, 2.52, z), (s * 2.68, 2.55, z), (s * 2.74, 2.66, z), (s * 2.66, 2.72, z)], circle(6), lambda i, t: 0.095 - 0.07 * t, V((0, 0, 1)), 1.0, strip(), 4.2)
    braid(p, (-2.4, 2.52, 1.71), (1, 0, 0), (0, 1, 0), (0, 0, 1), 4.8, 0.055, 0.46, 0.022, curls=False)
    for x in (-2.0, 2.0):
        board(p, (x, 2.68, -1.75), (x, 2.68, 1.75), 0.18, 0.16, V((0, 1, 0)), "beam", n=5, wear=0.012, c=0.025)
        board(p, (x, 2.74, 0), (x, 3.72, 0), 0.16, 0.16, mat="beam", n=3)
        for s in (-1, 1):
            p.sweep("beam", [(x, 2.76, s * 0.62), (x, 3.0, s * 0.42), (x, 3.3, s * 0.1)], plank(0.11, 0.11, 0.02), lambda i, t: 1.0, V((1, 0, 0)), 0.9, strip(), 4.2, None, 0.0, False)
    # Rafters and the laths that carry the reed.
    for i in range(8):
        x = -2.45 + i * 0.7
        for s in (-1, 1):
            board(p, (x, roof(0.04) - 0.19, s * 0.04), (x, roof(2.42) - 0.19, s * 2.42), 0.085, 0.10, V((1, 0, 0)), "beam", n=3, tone=0.85)
    for s in (-1, 1):
        for k in range(1, 6):
            z = s * (k * 0.45)
            p.sweep("log", [(-2.75, roof(z) - 0.12, z), (0, roof(z) - 0.125, z), (2.75, roof(z) - 0.12, z)], circle(5), lambda i, t: 0.026, V((0, 1, 0)), 1.0, (0.1, 0.4), 4.2)
    log(p, (-2.95, 3.80, 0), (2.95, 3.80, 0), 0.11, 0.85)
    for e in (-1, 1):
        for s in (-1, 1):
            q = [V((e * 2.86, roof(z) - 0.02, s * z)) for z in (-0.06, 0.9, 1.8, 2.62)]
            p.sweep("wood", q, plank(0.07, 0.30, 0.02), lambda i, t: 1.0, V((0, 1, 0)), 0.95, strip(), 4.2, None, 0.01, False)
            q = [V((e * 2.91, roof(z) - 0.02, s * z)) for z in (0.06, 2.55)]
            d = (q[1] - q[0]).normalized()
            braid(p, q[0], d, V((0, 1, 0)) - d * d.y, (e, 0, 0), (q[1] - q[0]).length, 0.065, 0.42, 0.022, curls=False)
    for e in (-1, 1):
        for s in (-1, 1):
            h.beast(p, (e * 2.86, 3.98, s * 0.10), (0, 0, s), (0, 1, 0), 0.55, (e, 0, 0), "carved")
    # The wall behind: upright boards on two rails.
    a, i = -2.0, 0
    while a < 1.98:
        w = min(r.uniform(0.2, 0.32), 2.0 - a)
        board(p, (a + w / 2, r.uniform(-0.05, 0.03), -1.65 + 0.014 * (i % 2)), (a + w / 2, 2.44, -1.65 + 0.014 * (i % 2)), w + 0.003, 0.045, V((0, 0, 1)), "stave", n=3, wear=0.007, c=0.01, tone=r.uniform(0.75, 1.05))
        a, i = a + w, i + 1
    for y in (0.55, 2.08):
        p.sweep("beam", line((-1.95, y, -1.585), (1.95, y, -1.585), 5), plank(0.06, 0.12, 0.015), lambda i, t: 1.0, V((0, 1, 0)), 0.9, strip(), 4.2, None, 0.008, False)
    hearth_at(p, V((-0.9, 0, -0.9)))
    # Tools on the upper rail, over the fire.
    for k, x in enumerate((-1.55, -1.25, -0.95, -0.66, -0.38)):
        z, y = -1.50, 2.06
        p.sweep("wood", [(x, y, z - 0.06), (x, y + 0.02, z + 0.06)], circle(5), lambda i, t: 0.014, V((1, 0, 0)), 0.9, strip(), 4.2)
        if k in (0, 3):
            for s in (-1, 1):
                p.sweep("iron", [(x + s * 0.05, y - 0.50, z + 0.02), (x + s * 0.035, y - 0.2, z + 0.02), (x - s * 0.012, y + 0.0, z + 0.025), (x - s * 0.045, y + 0.07, z + 0.02), (x - s * 0.01, y + 0.13, z + 0.02)], circle(5), lambda i, t: 0.012, V((0, 0, 1)), 1.0)
        else:
            p.sweep("wood", [(x, y + 0.04, z + 0.03), (x + 0.01, y - 0.40, z + 0.03)], circle(6), lambda i, t: 0.017, V((0, 0, 1)), 1.1, strip(), 4.2)
            w = (0, 0.085, 0.065, 0, 0.10)[k]
            p.sweep("iron", [(x - w, y + 0.03, z + 0.03), (x + w, y + 0.03, z + 0.03)], plank(0.065, 0.065, 0.012), lambda i, t: 1.0, V((0, 1, 0)), 1.0, smooth=False)
    # A work table with what is half done.
    tx, tz, top = 1.12, -1.32, 0.80
    for k in range(2):
        board(p, (tx - 0.62, top, tz - 0.11 + k * 0.23), (tx + 0.62, top, tz - 0.11 + k * 0.23), 0.226, 0.06, V((0, 1, 0)), "door", n=4, wear=0.008, tone=r.uniform(0.9, 1.05))
    for s in (-1, 1):
        for e in (-1, 1):
            p.sweep("beam", [(tx + s * 0.48, top - 0.02, tz + e * 0.12), (tx + s * 0.52, -0.05, tz + e * 0.17)], circle(6), lambda i, t: 0.036, V((1, 0, 0)), 0.9, strip(), 4.2)
    for k in range(4):
        x = tx - 0.48 + k * 0.10
        p.sweep("iron", [(x, top + 0.045, tz - 0.16), (x + 0.03, top + 0.045, tz + 0.15)], plank(0.045, 0.02, 0.004), lambda i, t: 1.0, V((0, 1, 0)), r.uniform(0.8, 1.15), smooth=False)
    p.sweep("iron", [(tx + 0.02, top + 0.05, tz + 0.06), (tx + 0.16, top + 0.05, tz + 0.05), (tx + 0.44, top + 0.045, tz - 0.02), (tx + 0.52, top + 0.04, tz - 0.06)], plank(0.06, 0.012, 0.003), lambda i, t: (1.0 if i < 3 else 0.1, 1.0), V((0, 1, 0)), 1.35, smooth=False)
    for k in range(5):
        a = k * 1.256
        p.lump("iron", (tx + 0.32 + 0.05 * math.cos(a), top + 0.045, tz + 0.10 + 0.04 * math.sin(a)), (0.022, 0.018, 0.022), 0.9, 5, 3, 0.1)
    # Charcoal heaped by the fire.
    for k in range(26):
        a, q = k * 2.4, 0.05 * math.sqrt(k)
        p.lump("iron", (0.28 + math.cos(a) * q, 0.20 - q * 0.62, -1.28 + math.sin(a) * q * 0.9), (0.06, 0.045, 0.05), r.uniform(0.16, 0.34), 5, 3, 0.35)


def hearth_at(p, at):
    n = len(p.v)
    hearth(p)
    for i in range(n, len(p.v)):
        p.v[i] = p.v[i] + at


def campfire(p):
    """Charred logs in a ring of stones on a bed of ash."""
    r = rnd()
    for i in range(6):
        a = math.pi * 2 * i / 6 + r.uniform(-0.1, 0.1)
        d = V((math.cos(a), 0, math.sin(a)))
        q = [d * 0.86 + V((0, 0.07, 0)), d * 0.5 + V((0, 0.25, 0)), d * 0.18 + V((0, 0.41, 0)), d * -0.04 + V((0, 0.52, 0))]
        for (b, c), tone in zip(zip(q, q[1:]), (0.9, 0.34, 0.16)):
            p.sweep("log", [b, c], circle(7, i), lambda k, t: 0.092, V((0, 1, 0)), tone, (0.1, 0.8), 4.2, "logend", 0.0)
    for i in range(12):
        a = math.pi * 2 * i / 12 + r.uniform(-0.05, 0.05)
        w = r.uniform(0.9, 1.2)
        p.lump("stone", (math.cos(a) * 1.13, 0.05, math.sin(a) * 1.13), (0.25 * w, 0.17 * w, 0.24 * w), r.uniform(0.68, 1.05), 8, 5, 0.35)
    for i in range(9):
        a, q = i * 2.4, 0.16 + 0.09 * math.sqrt(i) * 2
        p.lump("iron", (math.cos(a) * q, 0.03, math.sin(a) * q), (0.10, 0.045, 0.08), 0.2 + 0.05 * (i % 3), 6, 3, 0.4)


def torch(p):
    """A peeled pole with an iron basket."""
    p.sweep("log", [(0, -0.4, 0), (0.01, 0.6, 0), (-0.01, 1.3, 0), (0, 1.86, 0)], circle(7), lambda i, t: 0.08 - 0.014 * t, V((1, 0, 0)), 0.9, (0.1, 0.7), 4.2, "logend", 0.008)
    for y, q in ((1.74, 0.072), (1.84, 0.072), (1.98, 0.125), (2.10, 0.155)):
        ring(p, "iron", y, q, 1.0, 10, 0.012, 0.014)
    for i in range(6):
        a = math.pi * 2 * i / 6
        d = V((math.cos(a), 0, math.sin(a)))
        p.sweep("iron", [d * 0.075 + V((0, 1.72, 0)), d * 0.085 + V((0, 1.87, 0)), d * 0.135 + V((0, 1.98, 0)), d * 0.17 + V((0, 2.17, 0))], plank(0.03, 0.012, 0.003), lambda i, t: 1.0, d, 1.0, smooth=False)
    for i in range(4):
        a = math.pi * 2 * i / 4 + 0.4
        p.lump("stone", (math.cos(a) * 0.13, 0.0, math.sin(a) * 0.13), (0.11, 0.08, 0.10), rnd().uniform(0.75, 1.0), 6, 4)
    for i in range(5):
        a = i * 1.257
        p.lump("iron", (math.cos(a) * 0.055, 2.03, math.sin(a) * 0.055), (0.05, 0.05, 0.05), 0.2, 5, 3, 0.3)


def tripod(p):
    """Three poles lashed over the cooking fire, with its stones and embers."""
    for i in range(3):
        a = math.pi * 2 * i / 3 + 0.5
        d = V((math.cos(a), 0, math.sin(a)))
        p.sweep("log", [d * 0.88 + V((0, -0.1, 0)), d * 0.42 + V((0.01, 1.0, 0)), d * -0.12 + V((0, 2.18, 0))], circle(7), lambda i, t: 0.042 - 0.012 * t, V((0, 0, 1)) if abs(d.x) > 0.5 else V((1, 0, 0)), 1.0, (0.1, 0.5), 4.2, "logend", 0.006)
    for i in range(4):
        y = 1.90 + i * 0.032
        p.sweep("wood", [(math.cos(a) * 0.072, y + 0.008 * math.sin(a * 2), math.sin(a) * 0.072) for a in [2 * math.pi * k / 10 for k in range(11)]], circle(4), lambda i, t: 0.017, V((0, 1, 0)), 1.3, vper=0.5)
    for i in range(10):
        a = math.pi * 2 * i / 10
        p.lump("stone", (math.cos(a) * 0.54, 0.02, math.sin(a) * 0.54), (0.145, 0.12, 0.14), rnd().uniform(0.62, 1.0), 7, 4, 0.3)
    for i in range(5):
        a = i * 1.257 + 0.3
        p.sweep("log", [(math.cos(a) * 0.42, 0.05, math.sin(a) * 0.42), (math.cos(a) * 0.05, 0.19, math.sin(a) * 0.05)], circle(6), lambda i, t: 0.05 - 0.008 * t, V((0, 1, 0)), 0.3, (0.1, 0.6), 4.2, "logend")


def table(p):
    """A cook's board on splayed legs, scored by knives; top at 0.82."""
    r = rnd()
    for k in range(3):
        z = (k - 1) * 0.175
        board(p, (-0.64 + r.uniform(-0.01, 0.01), 0.79, z), (0.64 + r.uniform(-0.01, 0.01), 0.79, z), 0.172, 0.055, V((0, 1, 0)), "door", n=4, wear=0.006, c=0.012, tone=r.uniform(0.9, 1.1))
    for s in (-1, 1):
        board(p, (s * 0.46, 0.735, -0.24), (s * 0.46, 0.735, 0.24), 0.10, 0.06, V((0, 1, 0)), "beam", n=2)
        for e in (-1, 1):
            p.sweep("beam", [(s * 0.46, 0.74, e * 0.15), (s * 0.52, -0.1, e * 0.24)], circle(7), lambda i, t: 0.04 - 0.008 * t, V((1, 0, 0)), 0.95, strip(), 4.2)
        p.sweep("beam", [(s * 0.495, 0.28, -0.20), (s * 0.495, 0.28, 0.20)], circle(5), lambda i, t: 0.022, V((1, 0, 0)), 0.9, strip(), 4.2)
    p.sweep("beam", [(-0.495, 0.28, 0), (0.495, 0.28, 0)], circle(5), lambda i, t: 0.024, V((0, 0, 1)), 0.9, strip(), 4.2)


def stall(p):
    """Frame and counter of a market stall; the cloth is hung by the game."""
    r = rnd()
    for x in (-1.5, 1.5):
        for z, top in ((0.75, 2.15), (-0.95, 2.65)):
            p.sweep("log", [(x, -0.4, z), (x + 0.015, 0.9, z), (x, top, z)], circle(7), lambda i, t: 0.062 - 0.012 * t, V((1, 0, 0)), 0.95, (0.1, 0.7), 4.2, "logend", 0.007)
            for k in range(3):
                y = top - 0.06 - k * 0.032
                p.sweep("wood", [(x + math.cos(a) * 0.062, y, z + math.sin(a) * 0.062) for a in [2 * math.pi * q / 8 for q in range(9)]], circle(4), lambda i, t: 0.016, V((0, 1, 0)), 1.3, vper=0.5)
        p.sweep("log", [(x, 2.08, 1.0), (x, 2.67, -1.15)], circle(6), lambda i, t: 0.036, V((1, 0, 0)), 0.9, (0.1, 0.5), 4.2, "logend")
        p.sweep("log", [(x, 0.45, 0.80), (x, 0.52, -1.0)], circle(6), lambda i, t: 0.03, V((1, 0, 0)), 0.9, (0.1, 0.5), 4.2, "logend")
    for y, z in ((2.14, 0.75), (2.62, -0.95)):
        p.sweep("log", line((-1.75, y, z), (1.75, y, z), 4), circle(6), lambda i, t: 0.04, V((0, 1, 0)), 0.95, (0.1, 0.5), 4.2, "logend", 0.006)
    for k in range(4):
        z = -0.04 + k * 0.19
        board(p, (-1.47 + r.uniform(-0.03, 0.03), 0.86, z), (1.47 + r.uniform(-0.03, 0.03), 0.86, z), 0.186, 0.055, V((0, 1, 0)), "door", n=6, wear=0.008, c=0.012, tone=r.uniform(0.85, 1.1))
    for x in (-1.12, 1.12):
        board(p, (x, 0.80, -0.14), (x, 0.80, 0.64), 0.10, 0.07, V((0, 1, 0)), "beam", n=2)
        for s in (-1, 1):
            for e in (-1, 1):
                p.sweep("beam", [(x, 0.80, 0.25 + e * 0.06), (x + s * 0.13, -0.15, 0.25 + e * 0.32)], circle(6), lambda i, t: 0.034, V((1, 0, 0)), 0.95, strip(), 4.2)
    for k in range(2):
        board(p, (-1.15, 0.30, 0.14 + k * 0.21), (1.15, 0.30, 0.14 + k * 0.21), 0.20, 0.035, V((0, 1, 0)), n=4, tone=0.85)


def store(p):
    """The raised store: mushroom stones, squared sill, round logs, carved door."""
    r = rnd()
    w = 1.3
    h.PROFILE = [(0.0, 4.28), (0.7, 3.73), (1.4, 3.18), (2.1, 2.62)]
    h.OVER, h.L, h.W = 1.95, w, w
    for x in (-1.25, 1.25):
        for z in (-1.25, 1.25):
            p.lump("stone", (x, 0.0, z), (0.30, 0.42, 0.30), 0.85, 9, 5, 0.3)
            p.lump("stone", (x, 0.47, z), (0.41, 0.115, 0.41), 1.0, 11, 4, 0.14)
    for s in (-1, 1):
        board(p, (-1.72, 0.665, s * 1.3), (1.72, 0.665, s * 1.3), 0.24, 0.19, V((0, 1, 0)), "beam", n=5, wear=0.015, c=0.03)
        board(p, (s * 1.3, 0.70, -1.72), (s * 1.3, 0.70, 1.72), 0.24, 0.19, V((0, 1, 0)), "beam", n=5, wear=0.015, c=0.03)
    for k in range(8):
        board(p, (-1.1 + k * 0.315, 0.74, -1.25), (-1.1 + k * 0.315, 0.74, 1.25), 0.31, 0.05, V((0, 1, 0)), n=2, tone=0.7)
    gap = 0.27
    for i in range(8):
        y = 0.90 + i * gap
        for s in (-1, 1):
            o = lambda: r.uniform(0.30, 0.42)
            if i < 7:
                log(p, (s * w, y, -w - o()), (s * w, y, w + o()), 0.15)
                p.sweep("moss", [(s * (w + 0.085), y + gap / 2 + 0.01 * math.sin(k * 2 + i), -w + 0.12 + k * (2 * w - 0.24) / 5) for k in range(6)], circle(3, 0.5), lambda i, t: 0.03, tone=r.uniform(0.6, 0.9), vper=1.2)
            y2 = y + gap * 0.5
            if s > 0 and y2 < 2.45:
                for e in (-1, 1):
                    log(p, (e * 0.55, y2, w), (e * (w + o()), y2, w), 0.15)
            else:
                log(p, (-w - o(), y2, s * w), (w + o(), y2, s * w), 0.15)
    for i in range(4):
        half = 1.5 - (i + 1) * 0.33
        for s in (-1, 1):
            log(p, (-half, 3.18 + i * gap, s * w), (half, 3.18 + i * gap, s * w), 0.15)
    for e in (-1, 1):
        for x in (0.62, 1.22):
            for s in (-1, 1):
                log(p, (s * x, h.roof_y(x, w) - 0.25, e * (w - 0.1)), (s * x, h.roof_y(x, 1.85) - 0.25, e * 1.85), 0.085, 0.8)
        z = e * 2.01
        for s in (-1, 1):
            q = [V((s * x, h.roof_y(x, 1.95) - 0.05, z)) for x in (-0.05, 0.6, 1.25, 1.85, 2.24)]
            p.sweep("wood", q, plank(0.07, 0.30, 0.02), lambda i, t: 1.0, V((0, 1, 0)), 0.95, strip(), 4.2, None, 0.01, False)
            p.sweep("beam", [c + V((0, 0.16, 0)) for c in q], plank(0.12, 0.05, 0.01), lambda i, t: 1.0, V((0, 1, 0)), 0.9, strip(), 4.2, None, 0.006, False)
            if e > 0:
                for a, b in zip(q, q[1:]):
                    if a.x * s < 0:
                        a = V((0, a.y, a.z))
                    d = (b - a).normalized()
                    braid(p, a + V((0, 0, 0.036)), d, V((-d.y, d.x, 0)), (0, 0, 1), (b - a).length, 0.07, 0.36, 0.023, curls=False)
            h.beast(p, (s * 0.10, 4.28 + h.LIFT + 0.06, z), (s, 0, 0), (0, 1, 0), 0.52, (0, 0, e), "carved")
    # Eaves boards hold the turf.
    for s in (-1, 1):
        q = [V((s * 2.14, h.roof_y(2.1, z) - 0.02, z)) for z in (-1.95, -1.0, 0, 1.0, 1.95)]
        p.sweep("wood", q, plank(0.07, 0.20, 0.02), lambda i, t: 1.0, V((0, 1, 0)), 0.9, strip(), 4.2, None, 0.012, False)
    # Door frame, door and its lock.
    f = w + 0.20
    for s in (-1, 1):
        board(p, (s * 0.58, 0.74, f - 0.08), (s * 0.58, 2.42, f - 0.08), 0.22, 0.30, V((0, 0, 1)), "beam", n=4, wear=0.01, c=0.025)
        braid(p, (s * 0.58, 0.86, f + 0.075), (0, 1, 0), (1, 0, 0), (0, 0, 1), 1.45, 0.05, 0.36, 0.022, curls=False)
    p.sweep("beam", line((-0.88, 2.51, f - 0.06), (0.88, 2.51, f - 0.06), 4), plank(0.34, 0.24, 0.03), lambda i, t: 1.0, V((0, 1, 0)), 1.0, strip(), 4.2, None, 0.01, False)
    for k in range(4):
        x = -0.36 + k * 0.24
        board(p, (x, 0.78, f - 0.10 + 0.01 * (k % 2)), (x, 2.40, f - 0.10 + 0.01 * (k % 2)), 0.245, 0.06, V((0, 0, 1)), "door", n=3, wear=0.006, c=0.012, tone=r.uniform(0.85, 1.05))
    for y in (1.10, 2.06):
        p.sweep("iron", [(-0.46, y, f - 0.055), (0.0, y, f - 0.055), (0.30, y, f - 0.055)], plank(0.08, 0.02, 0.005), lambda i, t: (1.0 - 0.5 * t, 1.0), V((0, 0, 1)), 1.0, smooth=False)
        for x in (-0.38, -0.12, 0.12):
            p.lump("iron", (x, y, f - 0.042), (0.02, 0.02, 0.013), 1.0, 5, 3, 0.0)
    p.sweep("beam", line((-0.50, 1.58, f - 0.03), (0.50, 1.58, f - 0.03), 2), plank(0.06, 0.11, 0.012), lambda i, t: 1.0, V((0, 1, 0)), 1.05, strip(), 4.2, None, 0.0, False)
    p.lump("iron", (0.30, 1.48, f + 0.02), (0.055, 0.075, 0.03), 1.0, 8, 5, 0.0)
    # Steps of split logs on two strings.
    for i in range(3):
        y, z = 0.16 + i * 0.2, 2.2 - i * 0.28
        board(p, (-0.52, y, z), (0.52, y, z), 0.29, 0.085, V((0, 1, 0)), n=4, wear=0.01, c=0.02, tone=r.uniform(0.9, 1.08))
    for s in (-1, 1):
        board(p, (s * 0.34, -0.08, 2.36), (s * 0.34, 0.60, 1.52), 0.10, 0.12, V((1, 0, 0)), "beam", n=2)


REACH = {"smithy": 0.9, "store": 0.9, "log_pile": 0.5, "stall": 0.6}
PARTS = (barrel, tub, crate, signpost, log_pile, bench, stump, anvil, smithy, campfire, torch, tripod, table, stall, store)


def around(p, name):
    """The ground and the roofs throw shade but are not written."""
    ov, of = list(p.v), [list(f) for f in p.f]

    def block(q):
        n = len(ov)
        ov.extend(V(c) for c in q)
        of.append([n, n + 1, n + 2, n + 3])

    if name != "tripod":
        block([(-9, 0, -9), (9, 0, -9), (9, 0, 9), (-9, 0, 9)])
    if name == "smithy":
        for s in (-1, 1):
            block([(-2.8, 3.86, 0), (2.8, 3.86, 0), (2.8, 2.21, s * 2.5), (-2.8, 2.21, s * 2.5)])
    if name == "store":
        for s in (-1, 1):
            for (x0, y0), (x1, y1) in zip(h.PROFILE, h.PROFILE[1:]):
                block([(s * x0, y0 - 0.1, -1.95), (s * x1, y1 - 0.1, -1.95), (s * x1, y1 - 0.1, 1.95), (s * x0, y0 - 0.1, 1.95)])
    return ov, of


def main():
    for make in PARTS:
        name = make.__name__
        h.rnd = random.Random(name)
        part = Part()
        make(part)
        h.write(part, name, h.shade(part, around(part, name), REACH.get(name, 0.35)))
        print(name, "tris", sum(len(f) - 2 for f in part.f))
    h.save(sys.argv[-1])


main()
