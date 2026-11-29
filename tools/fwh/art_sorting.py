# FOINT WAREHOUSE slice: SORTING's static art (levels/fwh/fwh_sorting.gd): the green hall, the sorting tower and its four chutes (GOLD, CUSTOMERS, LATE PAYERS, and the one that ends in a furnace, LOST
# PROPERTY), the gallery and the mezzanine, quality assurance behind glass, the sorting lines, the doors' frames. The tower's head, the parcels and the leaves are the game's (art_dyn2.py).
import math
import numpy as np
from bkit import *
from parts import *
from parts2 import *
from art_dispatch import alcove, curtain

X0, X1, Z0, Z1, G, F, CEIL = 82.0, 138.0, -10.0, 46.0, 8.5, 3.0, 26.0
T = V(112.0, 0.0, 18.0)
DAIS = 4.2
LIP = 15.0
TUBES = ((101.0, 2.0), (126.0, 6.0), (99.0, 35.0), (126.0, 31.0))
MINT = (0.80, 0.91, 1.0)
SAGE = (0.42, 0.76, 0.90)


def rot(v, a):
    c, s = math.cos(a), math.sin(a)
    return V(v[0] * c + v[2] * s, v[1], -v[0] * s + v[2] * c)


def chutes():
    """The same four curves as FwhSorting.chutes()."""
    out = []
    for e, a in ((V(98.0, 11.4, -7.4), 0.55), (V(134.0, 6.2, 22.0), -0.5), (V(102.0, 6.2, 42.4), 0.5), (V(126.0, 7.6, 43.6), -0.55)):
        d = norm(V(e[0] - T[0], 0, e[2] - T[2]))
        s = rot(d, a)
        out.append((T + d * 4.4 + UP * 16.0, T + s * 12.0 + UP * 14.6, e - d * 5.0 + UP * 2.0, e))
    return out


def bez(c, u):
    a, b, d, e = c
    v = 1 - u
    return a * v ** 3 + b * 3 * v * v * u + d * 3 * v * u * u + e * u ** 3


def chute(A, c, mat, n=22, w=0.82):
    """A chute along a curve: a steel trough with fat painted lips, ribs under it, hung from the roof."""
    P = [bez(c, i / n) for i in range(n + 1)]
    S, N = [], []
    for i in range(n + 1):
        t = norm(P[min(i + 1, n)] - P[max(i - 1, 0)])
        s = norm(np.cross(t, UP))
        S.append(s)
        N.append(norm(np.cross(s, t)))
    L = 0.0

    def face4(m, a, b, c_, d, uvs=None, sub=9):
        A.quad(m, a, d, c_, b, uvs=None if uvs is None else [uvs[0], uvs[3], uvs[2], uvs[1]], sub=sub)
    for i in range(n):
        p, q, s0, s1, n0, n1 = P[i], P[i + 1], S[i], S[i + 1], N[i], N[i + 1]
        l = np.linalg.norm(q - p)
        uv = lambda a, b: [(a / 2, L / 2), (b / 2, L / 2), (b / 2, (L + l) / 2), (a / 2, (L + l) / 2)]
        # inside: floor and two sloping sides
        face4("steel", p + s0 * w * 0.6, p - s0 * w * 0.6, q - s1 * w * 0.6, q + s1 * w * 0.6, uvs=uv(0, 1.2), sub=9)
        face4("steel", p - s0 * w * 0.6, p - s0 * w + n0 * 0.5, q - s1 * w + n1 * 0.5, q - s1 * w * 0.6, uvs=uv(1.2, 1.8), sub=9)
        face4("steel", p + s0 * w + n0 * 0.5, p + s0 * w * 0.6, q + s1 * w * 0.6, q + s1 * w + n1 * 0.5, uvs=uv(1.2, 1.8), sub=9)
        # outside
        k0, k1 = n0 * 0.12, n1 * 0.12
        face4(mat, p - s0 * w * 0.62 - k0, p + s0 * w * 0.62 - k0, q + s1 * w * 0.62 - k1, q - s1 * w * 0.62 - k1, sub=9)
        face4(mat, p + s0 * w * 0.62 - k0, p + s0 * (w + 0.1) + n0 * 0.5, q + s1 * (w + 0.1) + n1 * 0.5, q + s1 * w * 0.62 - k1, sub=9)
        face4(mat, p - s0 * (w + 0.1) + n0 * 0.5, p - s0 * w * 0.62 - k0, q - s1 * w * 0.62 - k1, q - s1 * (w + 0.1) + n1 * 0.5, sub=9)
        # lips
        for k in (-1, 1):
            a, b = p + s0 * k * (w + 0.05) + n0 * 0.52, q + s1 * k * (w + 0.05) + n1 * 0.52
            A.cyl(mat, a, b, 0.13, n=8, caps=(i == 0, i == n - 1), sub=9)
        L += l
    for i in range(2, n, 4):
        t = norm(P[i + 1] - P[i])
        Fm = np.stack([S[i], N[i], t], 1)
        A.cbox("cast", P[i] - N[i] * 0.14, V(w * 0.72, 0.1, 0.16), 0.05, B=Fm)
        for k in (-1, 1):
            a = P[i] + S[i] * k * (w + 0.16) + N[i] * 0.5
            A.cbox("cast", a, V(0.1, 0.14, 0.14), 0.04, B=Fm)
            if i % 8 == 2 and P[i][1] > 9.0:
                A.cyl("cast", a, V(a[0], CEIL, a[2]), 0.05, n=6, caps=(False, False), sub=3.0)
    for i in range(1, n, 3):
        t = norm(P[i + 1] - P[i])
        Fm = np.stack([S[i], N[i], t], 1)
        for k in (-1, 1):
            glow(A, P[i] + S[i] * k * (w + 0.19) + N[i] * 0.5, V(0.02, 0.04, 0.14), AMBER, 1.6, Fm)


def bin_(A, x0, x1, y0, y1, z0, z1, mat):
    """A collection bin: a fat hopper on a cast foot, its mouth full of pods."""
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    A.box("cast", x0 - 0.1, x1 + 0.1, y0, y0 + 0.5, z0 - 0.1, z1 + 0.1, 0.14, skip="y")
    A.box(mat, x0, x1, y0 + 0.4, y1 - 0.3, z0, z1, 0.2, sub=1.4)
    A.box("trim", x0 - 0.05, x1 + 0.05, y0 + 0.7, y0 + 1.1, z0 - 0.05, z1 + 0.05, 0.03, strip=HAZARD, sub=1.4)
    t = 0.26
    for (a, b, c, d) in ((x0 - 0.14, x1 + 0.14, z0 - 0.14, z0 + t), (x0 - 0.14, x1 + 0.14, z1 - t, z1 + 0.14), (x0 - 0.14, x0 + t, z0, z1), (x1 - t, x1 + 0.14, z0, z1)):
        A.box(mat, a, b, y1 - 0.5, y1 + 0.14, c, d, 0.1, sub=1.4)
    for k in range(4):
        pod(A, V(cx + (-0.6 + 1.2 * (k % 2)) * 0.9, y1 - 0.62, cz + (-0.6 + 1.2 * (k // 2)) * 0.9), (1.1, 0.8, 1.0), 0.5 * k, ["pod_cream", "pod_teal", "pod_red"][k % 3], k)


def furnace(A):
    """LOST PROPERTY: a furnace the width of a lorry, its mouth always open."""
    x0, x1, z0, z1, h = 121.0, 131.0, 42.0, Z1, 6.4
    A.box("cast", x0 - 0.2, x1 + 0.2, F, F + 0.7, z0 - 0.3, z1, 0.18, skip="yZ", sub=1.6)
    A.box("hull_slate", x0, x1, F + 0.6, F + h, z0 + 0.3, z1, 0.5, skip="Zy", sub=1.6)
    A.box("hull_red", x0 + 0.4, x1 - 0.4, F + h - 1.3, F + h - 0.3, z0 - 0.1, z0 + 0.5, 0.2, sub=1.6)
    cx = (x0 + x1) / 2
    # the mouth: a cast jaw with teeth, the fire behind
    for s in (-1, 1):
        A.box("cast", cx + s * 3.3 - 0.5, cx + s * 3.3 + 0.5, F + 0.7, F + 4.7, z0 - 0.2, z0 + 0.6, 0.2, sub=1.4)
    A.box("cast", cx - 3.8, cx + 3.8, F + 4.1, F + 4.9, z0 - 0.25, z0 + 0.6, 0.24, sub=1.4)
    A.box("cast", cx - 3.8, cx + 3.8, F + 0.6, F + 1.2, z0 - 0.35, z0 + 0.6, 0.2, sub=1.4)
    A.quad("glow", V(cx + 2.9, F + 1.2, z0 + 0.24), V(cx - 2.9, F + 1.2, z0 + 0.24), V(cx - 2.9, F + 4.2, z0 + 0.24), V(cx + 2.9, F + 4.2, z0 + 0.24), uvs=[(0, 0)] * 4, kind="glow", sub=0.6, col=(1.0, 0.3, 0.05))
    for k in range(7):
        x = cx - 2.4 + 0.8 * k
        A.prism("cast", [(-0.34, 0.0), (0.34, 0.0), (0.0, -1.0)], V(x, F + 4.2, z0 + 0.0), np.stack([V(1, 0, 0), UP, V(0, 0, 1)], 1), 0.24)
        A.prism("cast", [(-0.34, 0.0), (0.34, 0.0), (0.0, 0.7)], V(x, F + 1.1, z0 + 0.0), np.stack([V(1, 0, 0), UP, V(0, 0, 1)], 1), 0.24)
    for k in range(5):
        glow(A, V(cx - 2.2 + 1.1 * k, F + 1.5 + 0.2 * (k % 2), z0 + 0.2), V(0.34, 0.22, 0.04), (1.0, 0.75, 0.25), 1.8)
    for s in (-1, 1):
        for k in range(3):
            bolt(A, V(cx + s * 3.3, F + 1.4 + 1.2 * k, z0 - 0.22), V(0, 0, -1), 0.14)
        A.cyl("hull_orange", V(cx + s * 4.4, F + 0.7, z0 + 0.2), V(cx + s * 4.4, F + h - 1.6, z0 + 0.2), 0.34, n=12, ch=0.06)
    A.light("rect", V(cx, F + 2.7, z0 - 0.6), (1.0, 0.4, 0.1), 420.0, (0, -0.15, -1), 5.4, 2.8)
    # the stack up through the roof
    A.lathe("hull_slate", V(cx + 2.6, F + h, 44.4), UPF, [(1.5, -0.2), (1.5, 0.6), (1.15, 1.0), (1.15, CEIL - F - h)], 16, [0, 1, 0], sub=1.8)
    for y in (F + h + 5.0, F + h + 10.0):
        A.cyl("cast", V(cx + 2.6, y, 44.4), V(cx + 2.6, y + 0.4, 44.4), 1.3, n=16, ch=0.08)
    dec(A, "lost", V(cx, F + h - 0.8, z0 - 0.14), face((0, -1)), 0.78, "decals2", kind="sign", col=(1.9, 1.8, 1.8), lift=0.01)


def tower(A):
    """The sorting tower on its dais."""
    A.lathe("cast", T + UP * DAIS, UPF, [(4.2, 0.0), (4.2, 0.7), (3.9, 1.0), (3.5, 1.1)], 24, [0, 1, 0], sub=1.4)
    A.lathe("trim", T + UP * (DAIS + 0.2), UPF, [(4.23, 0.0), (4.23, 0.36)], 24, sub=9)
    # (faces cut fine: an octagon's corners are buried in its spines, and light baked only there comes out black)
    for k in range(8):
        a0, a1 = math.tau * (k - 0.5) / 8, math.tau * (k + 0.5) / 8
        d0, d1 = V(math.cos(a0), 0, math.sin(a0)), V(math.cos(a1), 0, math.sin(a1))
        for (y0, r0, y1, r1) in ((DAIS + 1.0, 3.5, 8.4, 3.3), (8.4, 3.3, 10.6, 3.3)):
            A.quad("hull_cream", T + d1 * r0 + UP * y0, T + d0 * r0 + UP * y0, T + d0 * r1 + UP * y1, T + d1 * r1 + UP * y1, sub=0.6)
    A.lathe("hull_red", T, UPF, [(3.34, 7.2), (3.5, 7.3), (3.5, 8.2), (3.34, 8.3)], 8, [1, 0, 1], sub=1.6, smooth=False, phase=math.pi / 8)
    # pigeon-holes round it, lit from inside, one to a face
    for k in range(8):
        a = math.tau * k / 8
        d = V(math.cos(a), 0, math.sin(a))
        B = np.stack([V(-math.sin(a), 0, math.cos(a)), UP, d], 1)
        for j in range(2):
            y = DAIS + 1.6 + 1.5 * j
            A.cbox("cast", T + d * 3.18 + UP * (y + 0.5), V(0.86, 0.56, 0.14), 0.08, B=B, skip="z")
            glow(A, T + d * 3.28 + UP * (y + 0.5), V(0.66, 0.36, 0.05), SAGE if (k + j) % 3 else AMBER, 0.9, B)
            for q in range(2):
                A.cbox(["pod_red", "pod_teal", "pod_cream"][(k + j + q) % 3], T + d * 3.36 + UP * (y + 0.36) + B[:, 0] * (-0.3 + 0.6 * q), V(0.22, 0.2, 0.14), 0.05, B=B)
        A.cbox("hull_slate", T + (d * math.cos(math.pi / 8) + B[:, 0] * math.sin(math.pi / 8)) * 3.42 + UP * 7.4, V(0.26, 3.2, 0.2), 0.08, B=A.yaw(math.pi / 2 - a - math.pi / 8), skip="yY")
    # the neck the head turns on (the head is at 11.2 .. 13.2)
    A.lathe("steel", T, UPF, [(3.5, 10.6), (3.5, 14.0)], 24, sub=1.6)
    # the hopper: what comes down from the roof is dealt out to the chutes
    A.lathe("hull_red", T, UPF, [(3.6, 13.6), (4.0, 14.0), (5.4, 15.2), (5.4, 17.2), (4.8, 17.8), (3.2, 18.4), (2.4, 18.6)], 24, [1, 0, 1, 1, 0, 1], sub=1.6)
    A.lathe("trim", T, UPF, [(5.43, 16.5), (5.43, 16.9)], 24, sub=9)
    A.lathe("hull_cream", T, UPF, [(2.2, 18.4), (2.2, 22.6), (2.8, 23.2), (2.8, CEIL)], 20, [0, 1, 0], sub=1.8)
    for y in (19.6, 21.2):
        A.cyl("cast", T + UP * y, T + UP * (y + 0.36), 2.36, n=20, ch=0.08)
    for k in range(12):
        a = math.tau * k / 12
        bolt(A, T + V(5.42 * math.cos(a), 15.6, 5.42 * math.sin(a)), V(math.cos(a), 0, math.sin(a)), 0.13)
        if k % 2 == 0:
            glow(A, T + V(5.0 * math.cos(a), 14.75, 5.0 * math.sin(a)), V(0.16, 0.16, 0.16), SAGE, 1.6)
    for c in chutes():
        d = norm(V(c[0][0] - T[0], 0, c[0][2] - T[2]))
        B = np.stack([np.cross(UP, d), UP, d], 1)
        A.cbox("cast", c[0] + d * 0.9 + UP * 0.35, V(1.25, 0.8, 0.5), 0.16, B=B)
        A.cbox("glow", c[0] + d * 1.42 + UP * 0.35, V(0.9, 0.5, 0.01), 0.0, B=B, col=(0.01, 0.01, 0.01))
    # fat feed pipes across the ceiling into its neck
    for (x, z) in ((X0, 18.0 - 12.0), (X1, 18.0 + 8.0), (104.0, Z0)):
        p = V(x, 23.6, z)
        A.pipe("hull_orange", [p, V(T[0] + (x - T[0]) * 0.3, 23.6, z if abs(x - 104.0) > 1 else 6.0), T + V(0, 23.6, 0)], 0.6, 12, sub=2.0)
    A.light("point", T + V(0, 14.2, 0) + V(6.6, 0, 0), SAGE, 220.0, size=0.8)
    A.light("point", T + V(0, 14.2, 0) + V(-6.6, 0, 0), SAGE, 220.0, size=0.8)
    A.light("point", T + V(0, 9.2, 6.4), SAGE, 160.0, size=0.8)
    A.light("point", T + V(0, 9.2, -6.4), SAGE, 160.0, size=0.8)


def build(A, layout):
    A.zone = "sorting"
    P = [p for p in layout["pieces"] if p["zone"] == "sorting"]
    # ---- floors
    floor(A, "floor_concrete", 90.0, X1, Z0, Z1, F)
    floor(A, "floor_concrete", X0, 90.0, 26.0, Z1, F)
    floor(A, "floor_plate", X0, 90.0, Z0, 26.0, G)
    floor(A, "floor_plate", 90.0, 122.0, Z0, -3.0, G)
    floor(A, "floor_plate", 78.0, X0, 15.0, 21.0, G)
    floor(A, "floor_concrete", X1, 146.0, 31.0, 37.0, F)
    floor(A, "floor_plate", 104.0, 120.0, 10.0, 26.0, DAIS)
    under_deck(A, 90.0, 122.0, Z0, -3.0, G - 0.8)
    ramp(A, 122.0, 135.0, Z0, -3.0, F, G, "-x")
    ramp(A, X0, 90.0, 26.0, 39.0, F, G, "-z")
    ramp(A, 101.0, 104.0, 15.0, 21.0, F, DAIS, "+x", side="hull_slate")
    ramp(A, 120.0, 123.0, 15.0, 21.0, F, DAIS, "-x", side="hull_slate")
    # ---- walls
    def bands(y0, y1, low=True, anchor=None):
        a = y0 if anchor is None else anchor
        out = []
        for (b0, b1, m) in ((a, a + 4.0, "wall_lower"), (a + 4.0, 20.0, "wall_green"), (20.0, CEIL, "wall_upper")):
            lo, hi = max(y0, b0), min(y1, b1)
            if hi > lo:
                out.append((lo, hi, m, b0 + 4.0 if m == "wall_lower" else (20.0 if m == "wall_green" else 20.0 + 4.0)))
        return out
    wall(A, "x+", X0, Z0, 15.0, bands(G, CEIL))
    wall(A, "x+", X0, 15.0, 21.0, [(G + 6.0, 20.0, "wall_green", 20.0), (20.0, CEIL, "wall_upper", 24.0)])
    wall(A, "x+", X0, 21.0, 26.0, bands(G, CEIL))
    wall(A, "x+", X0, 26.0, Z1, bands(F, CEIL))
    wall(A, "x-", X1, Z0, -0.2, bands(F, CEIL))
    wall(A, "x-", X1, -0.2, 4.2, bands(F + 4.4, CEIL, anchor=F))
    wall(A, "x-", X1, 4.2, 14.8, bands(F, CEIL))
    wall(A, "x-", X1, 14.8, 17.2, bands(F + 1.3, CEIL, anchor=F))
    wall(A, "x-", X1, 17.2, 31.0, bands(F, CEIL))
    wall(A, "x-", X1, 31.0, 37.0, bands(F + 6.0, CEIL, anchor=F))
    wall(A, "x-", X1, 37.0, Z1, bands(F, CEIL))
    wall(A, "z+", Z0, X0, 109.8, bands(G, CEIL))
    wall(A, "z+", Z0, 109.8, 114.2, bands(G + 4.4, CEIL, anchor=G))
    wall(A, "z+", Z0, 114.2, 122.0, bands(G, CEIL))
    wall(A, "z+", Z0, 122.0, X1, bands(F, CEIL))
    wall(A, "z+", Z0, 90.0, 109.8, [(F, F + 4.0, "wall_lower", F + 4), (F + 4.0, G - 0.8, "wall_upper", F + 4)])
    wall(A, "z+", Z0, 109.8, 114.2, [(F + 4.4, G - 0.8, "wall_upper", F + 4)])
    wall(A, "z+", Z0, 114.2, 122.0, [(F, F + 4.0, "wall_lower", F + 4), (F + 4.0, G - 0.8, "wall_upper", F + 4)])
    wall(A, "z-", Z1, X0, 92.8, bands(F, CEIL))
    wall(A, "z-", Z1, 92.8, 97.2, bands(F + 4.4, CEIL, anchor=F))
    wall(A, "z-", Z1, 97.2, X1, bands(F, CEIL))
    # the plinth under the gallery
    for (z0, z1) in ((Z0, 6.8), (9.2, 18.8), (21.2, 26.0)):
        wall(A, "x+", 90.0, z0, z1, [(F, F + 4.0, "wall_lower", F + 4), (F + 4.0, G - 0.8, "wall_lower", F + 8)])
    for (z0, z1) in ((6.8, 9.2), (18.8, 21.2)):
        wall(A, "x+", 90.0, z0, z1, [(F + 1.3, F + 4.0, "wall_lower", F + 4), (F + 4.0, G - 0.8, "wall_lower", F + 8)])
    A.quad("wall_lower", V(X0, F, 26.0), V(90.0, F, 26.0), V(90.0, G - 0.8, 26.0), V(X0, G - 0.8, 26.0))
    # the passages in and out
    for (z, n) in ((15.0, "z+"), (21.0, "z-")):
        wall(A, n, z, 78.0, X0, [(G, G + 6.0, "wall_lower", G + 4)])
    under(A, "wall_upper", 78.0, X0, 15.0, 21.0, G + 6.0)
    for (z, n) in ((31.0, "z+"), (37.0, "z-")):
        wall(A, n, z, X1, 146.0, [(F, F + 4.0, "wall_lower", F + 4), (F + 4.0, F + 6.0, "wall_upper", F + 8)])
    under(A, "wall_upper", X1, 146.0, 31.0, 37.0, F + 6.0)
    for x in (140.6, 143.4):
        for s in (-1, 1):
            A.box("hull_slate", x - 0.4, x + 0.4, F, F + 6.0, 34.0 + s * 3.0 - 0.3, 34.0 + s * 3.0 + 0.3, 0.1, skip="yY", sub=1.6)
            wall_tube(A, V(x, F + 2.6, 34.0 + s * 2.7), (0, 0, -s), 1.6, AMBER, 26.0)
        A.box("hull_slate", x - 0.45, x + 0.45, F + 5.5, F + 6.0, 31.0, 37.0, 0.1, sub=1.6)
    strip_lamp(A, V(80.0, G + 5.8, 18.0), V(0, 0, 1), 3.0, MINT, 150.0)
    strip_lamp(A, V(142.0, F + 5.4, 34.0), V(0, 0, 1), 2.4, WARM, 120.0)
    # ---- the roof
    under(A, "wall_upper", X0, X1, Z0, Z1, CEIL)
    for z in (-4.0, 4.0, 12.0, 24.0, 32.0, 40.0):
        girder(A, V(X0, CEIL - 0.02, z), V(X1, CEIL - 0.02, z), 0.9, 1.5)
    for x in (91.0, 101.0, 123.0, 133.0):
        beam(A, V(x, CEIL - 0.05, Z0), V(x, CEIL - 0.05, Z1), 0.4, 0.6)
    # ---- wall columns and their lamps, two belts of trim
    for z in (-4.0, 4.0 + 5.0, 24.0, 40.0):
        for (x, n) in ((X0, (1, 0)), (X1, (-1, 0))):
            if x < 100 and (z == 9.0):
                z2 = 11.0
            else:
                z2 = z
            if x > 100 and z2 == 9.0:
                z2 = 10.4
            y0 = G if (x < 100 and z2 < 26) else F
            pilaster(A, x, z2, y0, CEIL - 1.5, n)
            wall_tube(A, V(x + n[0] * 0.62, y0 + 4.6, z2), (n[0], 0, 0), 2.0, MINT, 55.0)
    for x in (90.0, 101.0, 123.5, 133.0):
        pilaster(A, x, Z0, G if x < 122 else F, CEIL - 0.6, (0, 1))
        wall_tube(A, V(x, (G if x < 122 else F) + 4.6, Z0 + 0.62), (0, 0, 1), 2.0, MINT, 50.0)
    for x in (88.0, 106.0, 119.6, 133.6):
        pilaster(A, x, Z1, F, CEIL - 0.6, (0, -1))
        wall_tube(A, V(x, F + 5.4, Z1 - 0.62), (0, 0, -1), 2.0, MINT, 50.0)
    for (x, z) in ((X0, Z0), (X1, Z0), (X0, Z1), (X1, Z1)):
        A.box("cast", x - 0.9, x + 0.9, F, CEIL, z - 0.9, z + 0.9, 0.3, skip="yY", sub=2.2)
    for (p0, p1) in ((V(X0 + 0.1, 20.0, Z0), V(X0 + 0.1, 20.0, Z1)), (V(X1 - 0.1, 20.0, Z0), V(X1 - 0.1, 20.0, Z1)), (V(X0, 20.0, Z0 + 0.1), V(X1, 20.0, Z0 + 0.1)), (V(X0, 20.0, Z1 - 0.1), V(X1, 20.0, Z1 - 0.1))):
        A.bar("trim", p0, p1, 0.5, 0.5, 0.1, strip=CREAM, sub=2.0)
    # pneumatic tubes round the hall, parcels' ghosts
    for (dy, r, m) in ((0.0, 0.34, "hull_cream"), (0.85, 0.24, "hull_teal")):
        y = 21.6 + dy
        A.pipe(m, [V(X0 + 1.0, y, Z0 + 1.0), V(X1 - 1.0, y, Z0 + 1.0), V(X1 - 1.0, y, Z1 - 1.0), V(X0 + 1.0, y, Z1 - 1.0), V(X0 + 1.0, y, Z0 + 1.0)], r, 10, sub=2.2)
    # ---- decks' edges, rails, columns
    nosing(A, (90.0, -3.0), (90.0, 26.0), (1, 0), G, 0.95, True, None)
    nosing(A, (90.0, -3.0), (122.0, -3.0), (0, 1), G, 0.95, True, None)
    for p in P:
        if p["kind"] == "rail":
            rail(A, p["p"], p["q"], p["h"])
        elif p["style"] == "column":
            x0, x1, y0, y1, z0, z1 = p["b"]
            c = V((x0 + x1) / 2, 0, (z0 + z1) / 2)
            pylon(A, c, y0, y1, 0.55, 0.5, "hull_slate", 8)
            wall_tube(A, c + V(0, y0 + 2.6, 0.62), (0, 0, 1), 1.2, WARM, 24.0)
    for x in (94.0, 108.0, 117.0):
        strip_lamp(A, V(x, G - 1.35, -6.6), V(0, 0, 1), 2.2, WARM, 170.0)
    for (p, q, o) in (((104.0, 10.0), (120.0, 10.0), (0, -1)), ((120.0, 26.0), (104.0, 26.0), (0, 1)), ((104.0, 26.0), (104.0, 21.0), (-1, 0)), ((104.0, 15.0), (104.0, 10.0), (-1, 0)), ((120.0, 10.0), (120.0, 15.0), (1, 0)), ((120.0, 21.0), (120.0, 26.0), (1, 0))):
        nosing(A, p, q, o, DAIS, 1.2, True, SAGE)
    # ---- the tower, its chutes, its bins
    tower(A)
    cs = chutes()
    for c, m in zip(cs, ("hull_yellow", "hull_teal", "hull_orange", "hull_red")):
        chute(A, c, m)
    dec(A, "gold", V(98.0, G + 4.8, Z0 + 0.05), face((0, 1)), 0.8, "decals2", kind="sign", col=(1.7, 1.7, 1.7))
    dec(A, "standard", V(X1 - 0.05, F + 7.4, 22.0), face((-1, 0)), 0.9, "decals2", kind="sign", col=(1.3, 1.3, 1.3))
    dec(A, "late", V(102.0, F + 7.4, Z1 - 0.05), face((0, -1)), 0.9, "decals2", kind="sign", col=(1.7, 1.7, 1.7))
    furnace(A)
    # ---- quality assurance
    glass_booth(A, 108.0, 118.0, 41.0, Z1, F, 3.4, (0, -1), posts=5)
    A.box("cast", 108.4, 117.6, F + 3.5, F + 4.5, 40.9, 41.2, 0.06)
    dec(A, "quality", V(110.9, F + 4.0, 40.88), face((0, -1)), 0.66, "decals2", kind="sign", col=(1.5, 1.45, 1.4))
    dec(A, "accuracy", V(115.4, F + 4.0, 40.88), face((0, -1)), 0.46, "decals2", kind="sign", col=(1.8, 1.8, 1.8))
    # ---- lines, desks, stacks
    for k, p in enumerate(P):
        if p["kind"] == "belt":
            low_line(A, p, F)
    # (crates, bins, arches, posters: art_props.py, placed by the level)
    # ---- doors
    alcove(A, V(112.0, G, Z0), (0, 0, 1))
    alcove(A, V(112.0, F, Z0), (0, 0, 1))
    alcove(A, V(X1, F, 2.0), (-1, 0, 0))
    alcove(A, V(95.0, F, Z1), (0, 0, -1))
    shutter_frame(A, V(112.0, G, Z0), (0, 0, 1), 4.4, 4.4)
    shutter_frame(A, V(112.0, F, Z0), (0, 0, 1), 4.4, 4.1)
    shutter_frame(A, V(X1, F, 2.0), (-1, 0, 0), 4.4, 4.4)
    shutter_frame(A, V(95.0, F, Z1), (0, 0, -1), 4.4, 4.4)
    for (nm, at, n) in (("s1", V(112.0, G + 5.35, Z0 + 0.95), (0, 1)), ("s3", V(X1 - 0.95, F + 5.35, 2.0), (-1, 0)), ("s4", V(95.0, F + 5.35, Z1 - 0.95), (0, -1))):
        dec(A, nm, at, face(n), 0.5, "decals2", kind="sign", col=(1.3, 1.3, 1.3), lift=0.03)
    for (p, f) in ((V(90.0, F, 8.0), (1, 0, 0)), (V(90.0, F, 20.0), (1, 0, 0)), (V(X1, F, 16.0), (-1, 0, 0))):
        vent_frame(A, p, f)
    for (x, z) in TUBES:
        drone_tube(A, x, z, LIP, CEIL)
    way_on(A, V(X1, F, 34.0), (-1, 0, 0), "to_machine")
    curtain(A, V(145.6, F, 34.0), (-1, 0, 0), 6.0, 6.0)
    A.light("rect", V(145.0, F + 3.0, 34.0), (1.0, 0.5, 0.2), 120.0, (-1, 0, 0), 5.0, 5.0)
    curtain(A, V(79.6, G, 18.0), (-1, 0, 0), 6.0, 6.0)
    # the back of the door he came in by
    shutter_frame(A, V(X0, G, 18.0), (1, 0, 0), 6.0, 6.0, big=True)
    # ---- the line
    path = [V(79.0, G, 18.0), V(84.0, G, 18.0), V(86.0, G, 20.0), V(86.0, G, 26.0), V(86.0, F, 39.0), V(87.4, F, 41.4), V(90.0, F, 41.6), V(95.4, F, 40.6), V(100.0, F, 37.6), V(110.0, F, 35.2), V(124.0, F, 34.0), V(146.0, F, 34.0)]
    line_path(A, path)
    studs(A, path[0:4], 4.0, 0.62, 5.0)
    studs(A, path[3:5], 3.0, 2.0, 5.0)
    studs(A, path[8:12], 4.0, 0.62, 5.0)
    # ---- posters, stencils, adverts
    dec(A, "num3", V(X0 + 0.05, 17.0, 32.0), face((1, 0)), 4.4, "decals2")
    dec(A, "sorting", V(X0 + 0.05, 14.0, 37.6), face((1, 0)), 1.7)
    dec(A, "sorting", V(128.0, 16.4, Z0 + 0.05), face((0, 1)), 1.9)
    dec(A, "num3", V(X1 - 0.05, 16.6, 44.0 - 2.4), face((-1, 0)), 3.4, "decals2")
    advert_board(A, "ad5", V(112.0, 17.0, Z1 - 0.5), (0, -1), 4.4, (0.3, 1.0, 0.5), 110.0)
    advert_board(A, "ad7", V(X1 - 0.5, 14.6, 12.0), (-1, 0), 3.4, (1.0, 0.3, 0.3), 70.0)
    advert_board(A, "ad4", V(92.0 + 13.0, 16.4, Z0 + 0.5), (0, 1), 3.4, (1.0, 0.8, 0.3), 70.0)
    for (x, z, s, n) in ((100, 34, 2.6, "stain"), (124, 36, 2.2, "stain2"), (133, 30, 2.6, "stain"), (110, 6, 2.6, "stain2"), (128, 4, 2.2, "stain"), (95, 24, 2.4, "stain2"), (124, 22, 2.0, "stain")):
        dec(A, n, V(x, F + 0.008, z), flat(x), s)
    for (x, z, n) in ((98, -6, "stain"), (86, 4, "stain2"), (116, -7, "stain")):
        dec(A, n, V(x, G + 0.008, z), flat(z), 1.8)
    dec(A, "keep_clear", V(126.0, F + 0.012, 40.4), flat(math.pi), 0.7)
    # ---- the working light
    for (x, z, y, pw) in ((86, -5, 17.0, 420), (86, 8, 17.0, 420), (86, 20, 17.0, 460), (99, -6, 17.0, 380), (116, -6, 17.0, 380), (94, 34, 15.0, 620), (94, 14, 15.0, 520), (95, 3, 15.0, 420), (106, 33, 15.5, 620), (118, 34, 15.5, 620), (132, 36, 15.0, 560),
                          (131, 22, 15.0, 560), (131, 8, 15.0, 560), (117, 3, 15.5, 520), (106, 4, 15.5, 460), (94, 43, 14.0, 320), (134, 43, 14.0, 260)):
        bay_lamp(A, V(x, y, z), CEIL - 0.4, MINT, pw)
    # washes up the green walls, so the room is its colour
    for (x, z, n) in ((X0 + 1.4, 34.0, (-1, 0.7, 0)), (X1 - 1.4, 24.0, (1, 0.7, 0)), (X1 - 1.4, 8.0, (1, 0.7, 0)), (X1 - 1.4, 42.0, (1, 0.7, 0)), (98.0, Z0 + 1.4, (0, 0.7, -1)), (118.0, Z0 + 1.4, (0, 0.7, -1)), (132.0, Z0 + 1.4, (0, 0.7, -1)),
                      (92.0, Z1 - 1.4, (0, 0.7, 1)), (112.0, Z1 - 1.4, (0, 0.7, 1)), (135.0, Z1 - 1.4, (0, 0.7, 1))):
        A.light("spot", V(x, 9.6, z), SAGE, 420.0, n, 0.4, spot=110)
    # alarm beacons (the second light)
    for (x, y, z) in ((82.6, G + 5.0, -2.0), (X1 - 0.6, F + 6.0, 10.0), (X1 - 0.6, F + 6.0, 26.0), (104.0, F + 6.2, Z1 - 0.6), (100.0, F + 4.0, -9.4), (86.4, F + 3.4, 45.4), (112.0, 20.0, 30.0)):
        A.cyl("cast", V(x, y - 0.12, z), V(x, y, z), 0.26, n=10, ch=0.03)
        A.light("point", V(x, y + 0.3, z), (1, 1, 1), 240.0, size=0.3, layer="alarm")
