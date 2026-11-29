# FOINT WAREHOUSE slice: the parts every room is built from, in one shape language (the Foreman's: chunky chamfers, graphite frames, FOINT yellow where it moves, hazard trim, big bolts).
# All take the Art they draw into (tools/fwh/bkit.py). Metres, y up.
import math
import numpy as np
from bkit import *

WARM = (1.0, 0.68, 0.42)
AMBER = (1.0, 0.48, 0.18)
COOL = (0.56, 0.68, 1.0)
CYAN = (0.40, 0.82, 1.0)
RED = (1.0, 0.11, 0.06)
VIOLET = (0.52, 0.42, 0.92)
PINK = (0.56, 0.38, 0.95)
GREEN = (0.50, 0.86, 0.92)
WHITE = (0.92, 0.95, 1.0)

# the trim sheet's strips, metres down the tile
HAZARD, BOLTS, MUSTARD, CREAM, RIB, TRAY, VENT, NOSE = [(0.5 * k, 0.5 * k + 0.5) for k in range(8)]


def glow(A, c, h, color, power=1.0, B=None, e=0.02):
    """A lamp's glass: unlit, `power` its brightness."""
    col = tuple(v * power for v in color)
    z = A.zone
    k = "glow"
    Bm = np.eye(3) if B is None else A.right(B)
    c = np.asarray(c, np.float64)
    h = np.asarray(h, np.float64)
    for ax in range(3):
        o1, o2 = (ax + 1) % 3, (ax + 2) % 3
        for s in (-1.0, 1.0):
            sg = [(-1, -1), (1, -1), (1, 1), (-1, 1)] if s > 0 else [(-1, -1), (-1, 1), (1, 1), (1, -1)]
            vs = []
            for (i, j) in sg:
                v = np.zeros(3)
                v[ax], v[o1], v[o2] = s * h[ax], i * h[o1], j * h[o2]
                vs.append(c + Bm @ v)
            A.quad("glow", *vs, uvs=[(0, 0)] * 4, kind=k, sub=99.0, col=col)


def wall(A, side, at, a0, a1, bands, out=0.0):
    """Flat wall faces lit by the lightmap. side: "x+" (the wall stands at x = at and faces +x), "x-", "z+", "z-". a0..a1 along it. bands: [(y0, y1, material, anchor y)]."""
    for (y0, y1, mat, anc) in bands:
        if y1 - y0 < 0.01 or a1 - a0 < 0.01:
            continue
        if side == "x+":
            A.quad(mat, V(at, y0, a1), V(at, y0, a0), V(at, y1, a0), V(at, y1, a1), lm=True, anchor=anc)
        elif side == "x-":
            A.quad(mat, V(at, y0, a0), V(at, y0, a1), V(at, y1, a1), V(at, y1, a0), lm=True, anchor=anc)
        elif side == "z+":
            A.quad(mat, V(a0, y0, at), V(a1, y0, at), V(a1, y1, at), V(a0, y1, at), lm=True, anchor=anc)
        else:
            A.quad(mat, V(a1, y0, at), V(a0, y0, at), V(a0, y1, at), V(a1, y1, at), lm=True, anchor=anc)


def floor(A, mat, x0, x1, z0, z1, y, lm=True):
    A.quad(mat, V(x0, y, z1), V(x1, y, z1), V(x1, y, z0), V(x0, y, z0), lm=lm)


def under(A, mat, x0, x1, z0, z1, y, lm=True):
    A.quad(mat, V(x0, y, z0), V(x1, y, z0), V(x1, y, z1), V(x0, y, z1), lm=lm)


def pilaster(A, x, z, y0, y1, n, w=1.0, d=0.55, mat="hull_slate", boot=True, band=True, num=None):
    """A chunky wall column standing out of a wall: n the way it faces ((1,0) ...)."""
    n3 = V(n[0], 0, n[1])
    s3 = V(-n[1], 0, n[0])
    F = np.stack([s3, UP, n3], 1)
    c = V(x, 0, z)
    A.cbox(mat, c + n3 * d * 0.5 + UP * (y0 + y1) / 2, V(w / 2, (y1 - y0) / 2, d / 2), 0.11, B=F, skip="z", sub=1.4)
    # a recessed spine up its face
    A.cbox("cast", c + n3 * (d + 0.03) + UP * ((y0 + y1) / 2 + 0.6), V(w * 0.2, (y1 - y0) / 2 - 0.9, 0.05), 0.03, B=F, skip="z", sub=1.4)
    if boot:
        A.cbox("cast", c + n3 * (d + 0.22) * 0.5 + UP * (y0 + 0.55), V(w / 2 + 0.2, 0.55, (d + 0.22) / 2), 0.14, B=F, skip="zy")
        for sx in (-1, 1):
            bolt(A, c + n3 * (d + 0.22) + s3 * sx * (w / 2 + 0.02) + UP * (y0 + 0.3), n3, 0.085)
            bolt(A, c + n3 * (d + 0.22) + s3 * sx * (w / 2 + 0.02) + UP * (y0 + 0.8), n3, 0.085)
    if band:
        A.cbox("trim", c + n3 * (d + 0.06) * 0.5 + UP * (y0 + 1.4), V(w / 2 + 0.06, 0.24, (d + 0.06) / 2), 0.04, B=F, skip="z", strip=BOLTS)
    # a collar near the top
    A.cbox("cast", c + n3 * (d + 0.16) * 0.5 + UP * (y1 - 0.5), V(w / 2 + 0.16, 0.5, (d + 0.16) / 2), 0.12, B=F, skip="zY")


def bolt(A, at, n, r=0.07, mat="steel"):
    n = norm(np.asarray(n, np.float64))
    at = np.asarray(at, np.float64)
    A.cyl("cast", at, at + n * r * 0.35, r * 1.35, n=10, caps=(False, True), sub=9)
    A.cyl(mat, at + n * r * 0.35, at + n * r * 1.1, r, r * 0.86, n=6, caps=(False, True), smooth=False, sub=9)


def girder(A, p, q, w=0.9, d=1.5, mat="hull_slate", holes=True):
    """A deep roof girder under a ceiling from p to q (its top line): flanges, a web with round holes painted on as dark rings, gussets at the ends."""
    p, q = np.asarray(p, np.float64), np.asarray(q, np.float64)
    F = A.frame(q - p)
    L = np.linalg.norm(q - p)
    up = F[:, 1]
    mid = (p + q) / 2
    A.cbox(mat, mid - up * 0.14, V(w / 2, 0.14, L / 2), 0.05, B=F, sub=2.0)
    A.cbox(mat, mid - up * (d - 0.14), V(w / 2, 0.14, L / 2), 0.05, B=F, sub=2.0)
    A.cbox("cast", mid - up * d / 2, V(0.14, d / 2 - 0.2, L / 2), 0.0, B=F, sub=2.0)
    if holes:
        n = max(1, int(L / 2.0))
        for i in range(n):
            c = p + (q - p) * ((i + 0.5) / n) - up * d / 2
            for s in (-1, 1):
                G = np.stack([F[:, 2] * s, up, F[:, 0] * s], 1)
                A.lathe("steel", c + F[:, 0] * s * 0.14, G, [(0.44, 0.0), (0.44, 0.07), (0.34, 0.07), (0.34, -0.1)], 14, [0.5, 0, 1], sub=9)
                A.cyl("glow", c + F[:, 0] * s * 0.135, c + F[:, 0] * s * 0.142, 0.36, n=14, caps=(False, True), sub=9, col=(0.004, 0.004, 0.006))
            if i < n - 1:
                g = p + (q - p) * ((i + 1.0) / n) - up * d / 2
                A.cbox(mat, g, V(w / 2 - 0.06, d / 2 - 0.2, 0.06), 0.02, B=F)
    for e, s in ((p, 1.0), (q, -1.0)):
        z = F[:, 2] * s
        G = np.stack([z, up, np.cross(z, up)], 1)
        A.prism(mat, [(0, -d), (0, -d - 1.2), (1.6, -d)], e - G[:, 2] * 0.2, G, 0.4)


def beam(A, p, q, w=0.4, d=0.5, mat="cast", sub=2.0):
    """A plain I-beam (its top line p to q)."""
    p, q = np.asarray(p, np.float64), np.asarray(q, np.float64)
    F = A.frame(q - p)
    L = np.linalg.norm(q - p)
    up = F[:, 1]
    mid = (p + q) / 2
    A.cbox(mat, mid - up * 0.06, V(w / 2, 0.06, L / 2), 0.02, B=F, sub=sub)
    A.cbox(mat, mid - up * (d - 0.06), V(w / 2, 0.06, L / 2), 0.02, B=F, sub=sub)
    A.cbox(mat, mid - up * d / 2, V(0.06, d / 2 - 0.1, L / 2), 0.0, B=F, sub=sub)


def rail(A, p, q, h=1.1, mat="hull_yellow", kick=True, ends=True):
    """A chunky safety rail from p to q (standing on the surface at their y)."""
    p, q = np.asarray(p, np.float64), np.asarray(q, np.float64)
    d = q - p
    L = np.linalg.norm(d)
    if L < 0.3:
        return
    n = max(1, int(round(L / 2.0)))
    flat = norm(V(d[0], 0, d[2]))
    F = np.stack([np.cross(UP, flat), UP, flat], 1)
    for i in range(n + 1):
        c = p + d * (i / n)
        if i == 0:
            c = p + norm(d) * 0.1
        if i == n:
            c = q - norm(d) * 0.1
        A.cbox("cast", c + UP * h * 0.5, V(0.075, h * 0.5, 0.075), 0.03, B=F, skip="y", sub=1.2)
        A.cbox("cast", c + UP * 0.07, V(0.13, 0.07, 0.13), 0.03, B=F, skip="y")
    A.cyl(mat, p + UP * h, q + UP * h, 0.085, n=8, caps=(True, True), ch=0.03, sub=1.5)
    A.cyl("cast", p + UP * h * 0.56, q + UP * h * 0.56, 0.05, n=6, caps=(False, False), sub=1.5)
    if kick:
        G = A.frame(d)
        A.cbox("trim", (p + q) / 2 + UP * 0.2, V(0.03, 0.16, L / 2), 0.015, B=G, strip=BOLTS, sub=1.5)


def nosing(A, p, q, out, y, deep=0.7, hazard=True, lamp=None):
    """The edge of a platform from p to q (x, z), facing `out` (x, z), top at y: a rounded lip, a hazard strip, a fascia under it. lamp: a colour of little lamps let into the fascia."""
    P, Q = V(p[0], y, p[1]), V(q[0], y, q[1])
    o = V(out[0], 0, out[1])
    F = A.frame(Q - P)
    L = np.linalg.norm(Q - P)
    mid = (P + Q) / 2
    A.cbox("cast", mid + o * 0.06 - UP * 0.13, V(0.18, 0.15, L / 2), 0.07, B=F, sub=1.5)
    if hazard:
        A.cbox("trim", mid + o * 0.10 - UP * (0.28 + 0.14), V(0.1, 0.16, L / 2), 0.03, B=F, strip=HAZARD, sub=1.5)
        y1 = 0.58
    else:
        y1 = 0.28
    if deep > y1:
        A.cbox("trim", mid + o * 0.04 - UP * (y1 + deep) / 2, V(0.1, (deep - y1) / 2, L / 2), 0.03, B=F, strip=RIB, sub=1.5)
    if lamp is not None:
        n = max(1, int(L / 2.0))
        for i in range(n):
            c = P + (Q - P) * ((i + 0.5) / n) + o * 0.16 - UP * (y1 + 0.14)
            glow(A, c, V(0.03, 0.05, 0.14) if abs(o[0]) > 0.5 else V(0.14, 0.05, 0.03), lamp, 1.6)


def pod(A, c, size, yaw=0.0, mat="pod_cream", tag=0):
    """A cargo pod, its foot at c: size (w, h, d). A chamfered shell between two cast bumper rings, a lid bar, a lamp."""
    w, h, d = size
    B = A.yaw(yaw)
    c = np.asarray(c, np.float64)
    mid = c + UP * h / 2
    ch = min(w, h, d) * 0.14
    A.cbox(mat, mid, V(w / 2 - 0.04, h / 2 - 0.03, d / 2 - 0.1), ch, B=B, uvoff=(0.37 * tag, 0.21 * tag), sub=1.6)
    for s in (-1, 1):
        A.cbox("cast", mid + B @ V(0, 0, s * (d / 2 - 0.14)), V(w / 2, h / 2, 0.13), ch * 0.9, B=B, sub=2.0)
        A.cbox(mat, mid + B @ V(0, 0, s * (d / 2 - 0.02)), V(w / 2 - 0.2, h / 2 - 0.2, 0.06), 0.05, B=B, uvoff=(0.1, 0.4), sub=2.0)
    # skids
    for s in (-1, 1):
        A.cbox("cast", c + B @ V(s * (w / 2 - 0.22), 0.05, 0), V(0.12, 0.06, d / 2 - 0.05), 0.02, B=B)
    # lid bar and latch
    A.cbox("trim", c + UP * (h - 0.0) + B @ V(0, 0, 0), V(0.16, 0.06, d / 2 - 0.3), 0.04, B=B, strip=BOLTS)
    for s in (-1, 1):
        A.cbox("steel", mid + B @ V(s * (w / 2 - 0.0), h * 0.18, 0), V(0.05, 0.12, 0.2), 0.03, B=B)
    col = [CYAN, AMBER, CYAN][tag % 3]
    glow(A, mid + B @ V(-(w / 2 - 0.35), h / 2 - 0.3, d / 2 + 0.045), V(0.09, 0.05, 0.02), col, 1.4, B)


def stack(A, x0, x1, y0, y1, z0, z1, seed=0):
    """Pods filling a cover box."""
    mats = ["pod_cream", "pod_teal", "pod_red", "pod_cream", "pod_teal"]
    w, h, d = x1 - x0, y1 - y0, z1 - z0
    layers = 2 if h > 2.2 else 1
    k = seed
    for l in range(layers):
        lh = h / layers
        yy = y0 + lh * l
        if w > d * 1.3:
            for i in range(2):
                pod(A, V(x0 + w * (0.25 + 0.5 * i), yy, (z0 + z1) / 2), (d * 0.98, lh, w * 0.49), math.pi / 2, mats[(k + i) % 5], k + i)
        elif d > w * 1.3:
            for i in range(2):
                pod(A, V((x0 + x1) / 2, yy, z0 + d * (0.25 + 0.5 * i)), (w * 0.98, lh, d * 0.49), 0.0, mats[(k + i) % 5], k + i)
        else:
            pod(A, V((x0 + x1) / 2, yy, (z0 + z1) / 2), (w * 0.98, lh, d * 0.98), 0.0 if (k + l) % 2 == 0 else math.pi / 2, mats[(k + l) % 5], k + l)
        k += 2


def bay_lamp(A, at, hang, color=WARM, power=420.0, r=0.62):
    """A high-bay pendant: a fat bell on a rod, its glass, its light."""
    at = np.asarray(at, np.float64)
    F = np.stack([V(1, 0, 0), V(0, 0, 1), V(0, -1, 0)], 1)
    A.cyl("cast", at + UP * 0.6, V(at[0], hang, at[2]), 0.05, n=6, caps=(False, False), sub=2.5)
    A.lathe("hull_teal", at + UP * 0.75, F, [(0.0, 0.0), (0.22, 0.0), (0.26, 0.12), (0.34, 0.3), (r, 0.72), (r + 0.06, 0.78), (r + 0.06, 0.86), (r - 0.06, 0.86)], 14, [0, 1, 0, 0, 1, 0, 1], sub=9)
    A.cyl("glow", at - UP * 0.09, at - UP * 0.11, r - 0.05, n=14, caps=(False, True), sub=9, col=tuple(2.2 * v for v in color))
    A.light("disk", at - UP * 0.25, color, power, (0, -1, 0), r * 2.0)


def strip_lamp(A, at, along, L=1.8, color=WARM, power=90.0, dir=(0, -1, 0)):
    """A strip light: a chunky white housing with a glowing bar, length L along `along`, shining toward dir."""
    at = np.asarray(at, np.float64)
    d = norm(np.asarray(dir, np.float64))
    z = norm(np.asarray(along, np.float64))
    F = np.stack([np.cross(-d, z), -d, z], 1)
    A.cbox("hull_cream", at - d * 0.1, V(0.2, 0.08, L / 2 + 0.12), 0.05, B=F)
    glow(A, at - d * 0.0, V(0.11, 0.03, L / 2), color, 2.0, F)
    if power > 0:
        A.light("rect", at + d * 0.12, color, power, tuple(d), 0.3, L)


def wall_tube(A, at, n, h=1.6, color=CYAN, power=30.0):
    """A vertical glowing tube on a wall or column, facing n."""
    at = np.asarray(at, np.float64)
    n = norm(np.asarray(n, np.float64))
    F = np.stack([np.cross(UP, n), UP, n], 1)
    A.cbox("cast", at + n * 0.06, V(0.16, h / 2 + 0.16, 0.07), 0.05, B=F, skip="z")
    glow(A, at + n * 0.15, V(0.06, h / 2, 0.05), color, 1.9, F)
    if power > 0:
        A.light("rect", at + n * 0.5, color, power * 0.75, tuple(n), h, 0.3)


def shutter_frame(A, pos, face, w, h, num=None, big=False):
    """A security shutter's surround in a wall: pos the opening's bottom centre, face into the room. The leaf itself moves and is the game's."""
    f = norm(np.asarray(face, np.float64))
    r = np.cross(UP, f)
    F = np.stack([r, UP, f], 1)
    pos = np.asarray(pos, np.float64)
    jw = 0.75 if big else 0.6
    for s in (-1, 1):
        A.cbox("cast", pos + F @ V(s * (w / 2 + jw / 2), h / 2 + 0.2, 0.18), V(jw / 2, h / 2 + 0.2, 0.42), 0.12, B=F, skip="y", sub=1.4)
        A.cbox("trim", pos + F @ V(s * (w / 2 + jw / 2 - 0.02), h * 0.42, 0.62), V(jw * 0.36, h * 0.36, 0.05), 0.03, B=F, strip=HAZARD, sub=1.4)
        A.cbox("hull_red" if not big else "hull_slate", pos + F @ V(s * (w / 2 + jw / 2), 0.35, 0.3), V(jw / 2 + 0.14, 0.35, 0.5), 0.12, B=F, skip="y")
        for yy in (0.18, 0.52):
            bolt(A, pos + F @ V(s * (w / 2 + jw / 2), yy, 0.8), f, 0.075)
        # the inside of the jamb
        A.cbox("cast", pos + F @ V(s * (w / 2 + 0.06), h / 2, -0.5), V(0.1, h / 2, 0.6), 0.0, B=F, sub=1.4)
    # header: the roll drum's housing
    A.cbox("hull_slate" if big else "hull_red", pos + F @ V(0, h + 0.75, 0.22), V(w / 2 + jw + 0.1, 0.62, 0.5), 0.2, B=F, sub=1.5)
    A.cbox("trim", pos + F @ V(0, h + 0.2, 0.7), V(w / 2 + jw * 0.8, 0.1, 0.06), 0.03, B=F, strip=BOLTS, sub=1.5)
    for s in (-1, 1):
        A.cyl("steel", pos + F @ V(s * (w / 2 + jw + 0.1), h + 0.75, 0.22), pos + F @ V(s * (w / 2 + jw + 0.32), h + 0.75, 0.22), 0.4, n=12, ch=0.06)
    A.cbox("cast", pos + F @ V(0, h + 0.06, -0.5), V(w / 2 + 0.1, 0.1, 0.6), 0.0, B=F)
    # floor guide
    A.cbox("trim", pos + F @ V(0, 0.015, 0.2), V(w / 2, 0.02, 0.5), 0.0, B=F, strip=HAZARD, sub=1.4)


def pylon(A, c, y0, y1, r0=0.55, r1=0.4, mat="hull_slate", n=8):
    """A tapered support column with a boot and collars."""
    c = np.asarray(c, np.float64)
    A.cyl("cast", V(c[0], y0, c[2]), V(c[0], y0 + 0.9, c[2]), r0 * 1.7, r0 * 1.45, n=n, caps=(False, True), ch=0.12, smooth=False)
    A.cyl(mat, V(c[0], y0 + 0.9, c[2]), V(c[0], y1 - 0.5, c[2]), r0, r1, n=n, caps=(False, False), smooth=False, sub=1.6)
    A.cyl("cast", V(c[0], y1 - 0.9, c[2]), V(c[0], y1, c[2]), r1 * 1.15, r1 * 1.7, n=n, caps=(False, False), smooth=False)
    k = y0 + 4.0
    while k < y1 - 2.0:
        A.cyl("cast", V(c[0], k, c[2]), V(c[0], k + 0.4, c[2]), r0 * 1.18, n=n, ch=0.08, smooth=False)
        k += 5.0


def rubber(A, a, b, w, speed):
    """A conveyor's rubber from a to b: lit by the lightmap, run by the game (its edge mark carries its speed: 1 = 10 m/s)."""
    a, b = np.asarray(a, np.float64), np.asarray(b, np.float64)
    d = norm(b - a)
    s = np.cross(UP, d) * w / 2
    L = np.linalg.norm(b - a)
    u = UP * 0.006
    A.quad("belt", a + s + u, a - s + u, b - s + u, b + s + u, uvs=[(0.5 + w / 4, 0.0), (0.5 - w / 4, 0.0), (0.5 - w / 4, -L / 2), (0.5 + w / 4, -L / 2)], lm=True, edge=speed / 10.0)
