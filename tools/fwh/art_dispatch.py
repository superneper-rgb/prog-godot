# FOINT WAREHOUSE slice: DISPATCH's static art, over the layout the level dumps (levels/fwh/fwh_dispatch.gd). The hall, the packing deck, the loading floor, the four launch cannons, the doors' frames.
import json, math
import numpy as np
from bkit import *
from parts import *

GOLD = (1.0, 0.72, 0.50)
ATLAS = json.load(open("F:/prog-godot/assets/fwh/tex/atlas.json"))
UPY, LOW, CEIL = 18.0, 12.0, 30.0
X0, X1, ZN, ZS = -26.0, 26.0, 0.0, 48.0
CANNONS = (-10.5, -2.3, 5.9, 14.1)


def dec(A, name, at, F, h, atlas="decals", kind="decal", lift=0.012, col=None, w=None):
    """A painted mark (or a lit sign: kind "sign") h metres tall at `at`, facing F's z."""
    r = ATLAS[atlas][name]
    ww = w if w is not None else h * r[4]
    A.sheet(atlas, at, F, ww, h, (r[0], r[1], r[2], r[3]), kind=kind, lift=lift, col=col, sub=1.5)


def face(n):
    """Axes of a wall facing n (x, z): x to the right seen from the front, y up, z out."""
    z = V(n[0], 0, n[1])
    return np.stack([np.cross(UP, z), UP, z], 1)


def flat(yaw):
    """Axes of a mark lying on a floor, its top pointing along yaw."""
    s, c = math.sin(yaw), math.cos(yaw)
    y = V(s, 0, c)
    return np.stack([np.cross(y, UP), y, UP], 1)


def line_path(A, pts, w=0.7, start=0.0):
    """The painted route line through points (x, y, z), its corners mitred. The tile (2.8 m of it) lies in the decal sheet, so a piece never crosses the tile's end."""
    r = ATLAS["decals"]["line"]
    P = [np.asarray(p, np.float64) for p in pts]
    n = len(P)
    dirs = [norm(P[i + 1] - P[i]) for i in range(n - 1)]
    side = [norm(np.cross(d, UP)) for d in dirs]
    off = []
    for i in range(n):
        if i == 0:
            off.append(side[0])
        elif i == n - 1:
            off.append(side[-1])
        else:
            m = norm(side[i - 1] + side[i])
            off.append(m / max(0.35, float(np.dot(m, side[i]))))
    acc = start
    for i in range(n - 1):
        L = np.linalg.norm(P[i + 1] - P[i])
        cuts = {0.0, L}
        k = math.ceil(acc / 2.8 + 1e-6) * 2.8 - acc
        while k < L - 1e-6:
            cuts.add(k)
            k += 2.8
        k = 1.4
        while k < L - 0.2:
            cuts.add(k)
            k += 1.4
        cs = sorted(cuts)
        up = norm(np.cross(side[i], dirs[i]))
        if up[1] < 0:
            up = -up
        for c0, c1 in zip(cs[:-1], cs[1:]):
            if c1 - c0 < 1e-4:
                continue
            q = []
            for c in (c0, c1):
                o = off[i] if c == 0.0 else (off[i + 1] if c == L else side[i])
                ctr = P[i] + dirs[i] * c + up * 0.014
                q.append((ctr - o * w / 2, ctr + o * w / 2))
            mid = ((acc + (c0 + c1) / 2) / 2.8) % 1.0
            v0 = mid - (c1 - c0) / 5.6
            v1 = mid + (c1 - c0) / 5.6
            e = 0.0006
            U0, U1 = r[0] + e, r[2] - e
            va, vb = r[3] + (r[1] - r[3]) * v0, r[3] + (r[1] - r[3]) * v1
            A.quad("decals", q[0][0], q[0][1], q[1][1], q[1][0], uvs=[(U0, va), (U1, va), (U1, vb), (U0, vb)], kind="decal", sub=9.0)
        acc += L
    return acc


def studs(A, pts, every=3.0, off=0.62, power=5.0):
    """Cyan lamps let into the floor along the route line."""
    for a, b in zip(pts[:-1], pts[1:]):
        a, b = np.asarray(a, np.float64), np.asarray(b, np.float64)
        d = b - a
        L = np.linalg.norm(d)
        d /= L
        s = norm(np.cross(d, UP))
        n = max(1, int(L / every))
        for i in range(n):
            c = a + d * (L * (i + 0.5) / n)
            for k in (-1, 1):
                p = c + s * k * off
                A.cyl("cast", p, p + UP * 0.03, 0.12, n=8, caps=(False, True), sub=9)
                A.cyl("glow", p + UP * 0.03, p + UP * 0.04, 0.075, n=8, caps=(False, True), sub=9, col=tuple(2.0 * v for v in CYAN))
                if i % 2 == 0:
                    A.light("point", p + UP * 0.22, CYAN, power, size=0.1)


def cannon(A, x):
    """One launch cannon: the breech block on its cradle, the recoil sleeve, the barrel up and north through the roof. (What moves is the game's: the sleeve's collar, the revolver loader.)"""
    B = V(x, 15.0, 38.5)                       # the breech's middle
    M = V(x, 44.0, -5.0)                       # the muzzle
    d = norm(M - B)
    F = A.frame(d)
    u, r = F[:, 1], F[:, 0]
    # ---- the bed: a cast plate, two big cheeks, struts back and front
    A.box("cast", x - 2.5, x + 2.5, LOW, LOW + 0.5, 34.2, 44.2, 0.14, skip="y")
    A.box("trim", x - 2.62, x + 2.62, LOW, LOW + 0.16, 34.1, 44.3, 0.04, skip="y", strip=HAZARD)
    for s in (-1, 1):
        G = np.stack([V(0, 0, 1), UP, V(-1, 0, 0)], 1)
        cx = x + s * 2.05
        A.prism("hull_yellow", [(34.6, 12.4), (43.6, 12.4), (43.0, 14.2), (41.2, 17.0), (38.0, 17.6), (35.6, 15.0)], V(cx + 0.25, 0, 0), G, 0.5, side="hull_yellow")
        # lightening hole, ribs, pivot boss
        A.cyl("cast", V(cx + s * 0.25, 15.0, 38.5), V(cx + s * 0.55, 15.0, 38.5), 1.15, n=18, ch=0.1, caps=(False, True), capmat="cast")
        A.cyl("steel", V(cx + s * 0.55, 15.0, 38.5), V(cx + s * 0.72, 15.0, 38.5), 0.62, n=14, ch=0.06, caps=(False, True))
        for k in range(8):
            a = math.tau * k / 8
            bolt(A, V(cx + s * 0.53, 15.0 + 0.88 * math.sin(a), 38.5 + 0.88 * math.cos(a)), V(s, 0, 0), 0.07)
        A.bar("cast", V(cx + s * 0.3, 12.5, 35.0), V(cx + s * 0.3, 14.6, 36.4), 0.3, 0.3, 0.06)
        A.bar("cast", V(cx + s * 0.3, 12.5, 43.2), V(cx + s * 0.3, 14.6, 41.4), 0.3, 0.3, 0.06)
        # the elevating rams: from the bed's front edge up to the barrel's belly
        p0, p1 = V(x + s * 1.25, 12.7, 34.6), V(x + s * 0.85, 17.5, 32.6)
        dd = norm(p1 - p0)
        A.cyl("cast", p0, p0 + dd * 2.9, 0.34, n=12, ch=0.07)
        A.cyl("steel", p0 + dd * 2.8, p1, 0.2, n=10)
        A.sphere("cast", p0, 0.42, 10, 6)
        A.sphere("cast", p1, 0.34, 10, 6)
    # ---- the breech block, square to the barrel
    A.cbox("hull_yellow", B - d * 1.2, V(1.75, 1.75, 2.2), 0.42, B=F, sub=1.5)
    A.cbox("cast", B - d * 3.2, V(1.55, 1.55, 0.5), 0.3, B=F, sub=1.5)
    A.cbox("cast", B + d * 0.9, V(1.9, 1.9, 0.24), 0.2, B=F, sub=1.5)
    for (i, j) in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        bolt(A, B + d * 1.14 + r * i * 1.55 + u * j * 1.55, d, 0.14)
        A.cyl("steel", B - d * 2.6 + r * i * 1.5 + u * j * 1.5, B + d * 1.2 + r * i * 1.5 + u * j * 1.5, 0.13, n=8)
    # the furnace slots: hot
    for s in (-1, 1):
        for k in range(3):
            c = B - d * (2.2 - 0.9 * k) + r * s * 1.76
            G = np.stack([d, u, r * s], 1)
            A.cbox("cast", c, V(0.34, 0.9, 0.08), 0.06, B=G, skip="z")
            glow(A, c + r * s * 0.06, V(0.16, 0.7, 0.03), (1.0, 0.42, 0.1), 2.2, G)
        A.light("rect", B - d * 1.2 + r * s * 2.3, (1.0, 0.4, 0.1), 55.0, tuple(r * s), 2.4, 1.2)
    # the breech's mouth, facing back and down to the loader
    A.lathe("steel", B - d * 3.7, np.stack([r, -u, -d], 1), [(1.25, 0.0), (1.25, 0.18), (1.0, 0.18), (0.95, -0.7)], 20, [0.4, 1, 0])
    A.cyl("glow", B - d * 3.2, B - d * 3.21, 0.96, n=20, caps=(False, True), sub=9, col=(0.5, 0.12, 0.02))
    # ---- the barrel
    L = np.linalg.norm(M - B)
    prof = [(1.5, 0.9), (1.5, 2.2), (1.34, 2.4), (1.34, 6.6)]
    A.lathe("hull_cream", B, F, prof, 20, [0, 1, 0], sub=1.6)
    k = 6.6
    i = 0
    tr = (CEIL + 0.6 - B[1]) / d[1]           # where it leaves the hall: beyond, it belongs to the roof's picture
    while k < L - 1.0:
        e = min(k + 6.4, L - 0.6)
        A.zone = "roof" if k > tr - 0.5 else "dispatch"
        rr = 1.18 - 0.02 * i
        A.lathe("cast", B, F, [(1.34 - 0.02 * i, k - 0.05), (1.48, k + 0.06), (1.48, k + 0.46), (rr, k + 0.6)], 20, [1, 0.3, 1], sub=1.6)
        for q in range(10):
            a = math.tau * q / 10
            bolt(A, B + d * (k + 0.26) + (r * math.cos(a) + u * math.sin(a)) * 1.48, r * math.cos(a) + u * math.sin(a), 0.06)
        mats = "hull_cream" if i % 2 == 0 else "hull_orange"
        A.lathe(mats, B, F, [(rr, k + 0.6), (rr, e)], 20, sub=1.6)
        k = e
        i += 1
    A.zone = "roof"
    # the muzzle: a flared brake with slots
    A.lathe("cast", B, F, [(1.1, L - 4.2), (1.62, L - 3.9), (1.62, L - 0.4), (1.45, L), (1.0, L), (0.95, L - 2.4)], 20, [1, 0, 1, 0.6, 0.3], sub=1.6)
    for q in range(6):
        a = math.tau * (q + 0.5) / 6
        n3 = r * math.cos(a) + u * math.sin(a)
        G = np.stack([np.cross(n3, d), n3, d], 1)
        glow(A, B + d * (L - 2.2) + n3 * 1.61, V(0.26, 0.04, 0.9), (0.01, 0.008, 0.01), 1.0, G)
    A.lathe("hull_red", B, F, [(1.63, L - 3.2), (1.66, L - 3.15), (1.66, L - 2.85), (1.63, L - 2.8)], 20, [1, 0, 1], sub=9)
    glow(A, M - d * 0.9 + u * 1.68, V(0.12, 0.1, 0.12), RED, 3.0)
    # floodlights on the facade's top, so the four barrels are seen from the roof
    for s in (-1, 1):
        fl = V(x + s * 1.5, 33.7, -12.4)
        fd = norm((M - d * 4.0) - fl)
        A.box("cast", fl[0] - 0.35, fl[0] + 0.35, 33.0, 33.3, -12.8, -12.0, 0.06, skip="y")
        A.cyl("hull_slate", fl - fd * 0.35, fl + fd * 0.3, 0.3, 0.42, n=12, ch=0.05)
        A.cyl("glow", fl + fd * 0.3, fl + fd * 0.32, 0.36, n=12, caps=(False, True), sub=9, col=(3.0, 2.2, 1.3))
    fl = V(x, 33.9, -12.4)
    A.light("disk", fl, GOLD, 1500.0, tuple(norm((M - d * 4.0) - fl)), 2.4)
    A.zone = "dispatch"
    # the collar where it goes through the roof
    t = (CEIL - B[1]) / d[1]
    C = B + d * t
    A.box("cast", x - 2.0, x + 2.0, CEIL - 0.35, CEIL + 0.02, C[2] - 2.4, C[2] + 2.4, 0.12, skip="Y")
    A.box("trim", x - 2.06, x + 2.06, CEIL - 0.6, CEIL - 0.34, C[2] - 2.46, C[2] + 2.46, 0.04, strip=HAZARD)
    # hoses from the breech down to the bed
    for s in (-1, 1):
        p0 = B - d * 0.6 + r * s * 1.0 - u * 1.7
        A.pipe("hull_orange" if s > 0 else "hull_teal", [p0, p0 + V(0, -0.7, -0.5), V(x + s * 1.2, 12.9, 37.0), V(x + s * 1.2, 12.5, 36.6)], 0.13, 8, sub=1.0)


def booth(A):
    """The complaints booth on the deck: cream walls, a long window (the glass is the game's), a lit board over it."""
    x0, x1, z0, z1, y = 19.0, 26.0, 0.0, 5.0, UPY
    for (a0, a1, b0, b1) in ((x0, x1, z1 - 0.3, z1), (x0, x0 + 0.3, z0, z1 - 0.2)):
        A.box("hull_cream", a0, a1, y, y + 1.15, b0, b1, 0.08, skip="y", sub=1.0)
    A.box("cast", x0 - 0.08, x1, y, y + 0.3, z1 - 0.2, z1 + 0.08, 0.08, skip="y", sub=1.0)
    A.box("cast", x0 - 0.08, x0 + 0.2, y, y + 0.3, z0, z1 - 0.1, 0.08, skip="y", sub=1.0)
    A.box("trim", x0 - 0.1, x1, y + 1.12, y + 1.3, z1 - 0.5, z1 + 0.1, 0.05, strip=MUSTARD, sub=1.0)
    A.box("trim", x0 - 0.1, x0 + 0.5, y + 1.12, y + 1.3, z0, z1 - 0.4, 0.05, strip=MUSTARD, sub=1.0)
    # window posts
    for (px, pz) in ((x0 + 0.14, z1 - 0.14), (x0 + 0.14, z0 + 0.2), (21.4, z1 - 0.1), (23.8, z1 - 0.1), (x0 + 0.1, 2.5)):
        A.box("hull_cream", px - 0.12, px + 0.12, y + 1.2, y + 3.0, pz - 0.12, pz + 0.12, 0.05, skip="yY")
    A.box("hull_cream", x0 - 0.1, x1, y + 2.9, y + 3.5, z0, z1 + 0.1, 0.16, sub=1.4)
    A.box("hull_red", x0 - 0.16, x1, y + 3.34, y + 3.56, z0, z1 + 0.16, 0.06, sub=1.4)
    # inside: floor, back walls, a lamp, a desk, shelves
    floor(A, "floor_plate", x0 + 0.2, x1, z0, z1 - 0.2, y + 0.05, lm=False)
    A.quad("hull_teal", V(x1 - 0.02, y, z1), V(x1 - 0.02, y, z0), V(x1 - 0.02, y + 3.0, z0), V(x1 - 0.02, y + 3.0, z1))
    A.quad("hull_teal", V(x0, y, z0 + 0.03), V(x1, y, z0 + 0.03), V(x1, y + 3.0, z0 + 0.03), V(x0, y + 3.0, z0 + 0.03))
    A.box("hull_slate", 20.2, 23.0, y + 0.72, y + 0.86, 2.5, 3.9, 0.04)
    A.box("cast", 20.3, 22.9, y + 0.05, y + 0.72, 2.7, 3.8, 0.04, skip="y")
    A.box("hull_red", 22.9, 23.3, y + 0.05, y + 1.0, 3.2, 3.9, 0.06, skip="y")
    A.box("hull_orange", 24.6, 25.8, y, y + 2.4, 0.2, 1.4, 0.08, skip="y")
    for k in range(4):
        A.box("hull_cream", 23.0, 24.2, y + 0.3 + 0.55 * k, y + 0.36 + 0.55 * k, 0.1, 0.6, 0.02)
        for j in range(5):
            A.box(["hull_red", "hull_cream", "hull_teal", "hull_yellow"][(k + j) % 4], 23.05 + j * 0.23, 23.22 + j * 0.23, y + 0.36 + 0.55 * k, y + 0.7 + 0.55 * k, 0.14, 0.52, 0.02, skip="y")
    # trays of forms, a stamp, a mug
    for k in range(3):
        A.box("hull_cream", 20.4 + 0.5 * k, 20.8 + 0.5 * k, y + 0.86, y + 0.96 + 0.1 * k, 3.3, 3.7, 0.02, skip="y")
    strip_lamp(A, V(22.0, y + 2.86, 2.4), V(1, 0, 0), 2.6, WHITE, 120.0)
    dec(A, "complaints", V(20.6, y + 3.95, z1 + 0.12), face((0, 1)), 0.62, kind="sign", col=(1.5, 1.45, 1.35))
    dec(A, "serving", V(23.6, y + 3.95, z1 + 0.12), face((0, 1)), 0.46, kind="sign", col=(1.8, 1.8, 1.8))
    A.box("cast", 18.9, 25.6, y + 3.5, y + 4.36, z1 - 0.2, z1 + 0.1, 0.06)


def wrapper(A, x0, x1, y0, y1, z0, z1):
    """A wrapping machine: a fat drum on its side in a yellow frame, a ring of film rollers round its mouth, a control box."""
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    w = (x1 - x0) / 2
    A.box("cast", x0, x1, y0, y0 + 0.45, z0, z1, 0.14, skip="y", sub=1.4)
    A.box("trim", x0 - 0.04, x1 + 0.04, y0 + 0.1, y0 + 0.36, z0 - 0.04, z1 + 0.04, 0.03, strip=HAZARD, sub=1.4)
    F = np.stack([V(0, 0, 1), UP, V(-1, 0, 0)], 1)
    A.lathe("hull_teal", V(cx + w * 0.8, y0 + 1.75, cz), F, [(0.9, 0.0), (1.2, 0.0), (1.45, 0.22), (1.45, 2 * w * 0.8 - 0.22), (1.2, 2 * w * 0.8), (0.9, 2 * w * 0.8)], 20, [0, 1, 0, 1, 0], sub=1.2)
    for s in (-1, 1):
        o = V(cx + s * w * 0.8, y0 + 1.75, cz)
        G = np.stack([V(0, 0, s), UP, V(s, 0, 0)], 1)
        A.lathe("steel", o, G, [(0.9, -0.5), (0.9, 0.12), (1.15, 0.12)], 20, [0.4, 1], sub=1.2)
        A.ring("hull_orange", o + V(s * 0.16, 0, 0), G, 1.08, 0.12, 20, 8)
        for k in range(6):
            a = math.tau * k / 6 + 0.3
            c = o + V(s * 0.2, 1.08 * math.sin(a), 1.08 * math.cos(a))
            A.cyl("hull_cream", c, c + V(s * 0.3, 0, 0), 0.17, n=10, ch=0.04, caps=(True, True))
        A.cyl("glow", o - V(s * 0.45, 0, 0), o - V(s * 0.46, 0, 0), 0.9, n=20, caps=(True, True), sub=9, col=(0.01, 0.008, 0.008))
        for (za, zb) in ((z0 + 0.02, z0 + 0.36), (z1 - 0.36, z1 - 0.02)):
            A.box("hull_yellow", cx + s * w * 0.5 - 0.22, cx + s * w * 0.5 + 0.22, y0 + 0.4, y0 + 3.3, za, zb, 0.1, skip="y")
        A.box("hull_yellow", cx + s * w * 0.5 - 0.26, cx + s * w * 0.5 + 0.26, y0 + 3.0, y0 + 3.4, z0, z1, 0.12)
    A.box("hull_red", x0 + 0.3, x0 + 1.1, y0 + 0.45, y0 + 1.6, z1 - 0.1, z1 + 0.28, 0.1)
    glow(A, V(x0 + 0.7, y0 + 1.25, z1 + 0.29), V(0.22, 0.12, 0.02), GREEN, 1.4)


def rack(A, x0, x1, y0, y1, z0, z1):
    """A steel rack of parcels against a wall."""
    for x in (x0 + 0.1, (x0 + x1) / 2, x1 - 0.1):
        for z in (z0 + 0.12, z1 - 0.12):
            A.box("hull_teal", x - 0.08, x + 0.08, y0, y1, z - 0.08, z + 0.08, 0.02, skip="y")
    for k in range(3):
        y = y0 + 0.2 + 1.1 * k
        A.box("hull_orange", x0, x1, y, y + 0.16, z0, z0 + 0.14, 0.03)
        A.box("hull_orange", x0, x1, y, y + 0.16, z1 - 0.14, z1, 0.03)
        A.box("cast", x0, x1, y + 0.1, y + 0.16, z0, z1, 0.0)
        w = (x1 - x0) / 2
        for j in range(2):
            pod(A, V(x0 + w * (j + 0.5), y + 0.16, (z0 + z1) / 2), (z1 - z0 - 0.1, 0.84, w - 0.2), math.pi / 2, ["pod_cream", "pod_teal", "pod_red"][(k + j) % 3], k + j)


def lockers(A, x0, x1, y0, y1, z0, z1):
    n = int((z1 - z0) / 0.73)
    w = (z1 - z0) / n
    A.box("cast", x0, x1, y0, y0 + 0.16, z0, z1, 0.04, skip="y")
    for k in range(n):
        za = z0 + w * k
        A.box(["hull_teal", "hull_slate", "hull_teal", "hull_red"][k % 4], x0, x1, y0 + 0.16, y1, za + 0.02, za + w - 0.02, 0.04, skip="x")
        A.box("cast", x1 - 0.02, x1 + 0.02, y1 - 0.5, y1 - 0.2, za + 0.16, za + w - 0.16, 0.0)
        A.box("steel", x1, x1 + 0.05, (y0 + y1) / 2 - 0.1, (y0 + y1) / 2 + 0.12, za + w - 0.18, za + w - 0.1, 0.02)


def curtain(A, pos, f, w, h):
    """The rail of a strip curtain across an opening (the strips are the game's, they part: levels/fwh/fwh_curtains.gd)."""
    f = norm(np.asarray(f, np.float64))
    r = np.cross(UP, f)
    F = np.stack([r, UP, f], 1)
    pos = np.asarray(pos, np.float64)
    A.cbox("cast", pos + F @ V(0, h - 0.06, 0.03), V(w / 2, 0.14, 0.16), 0.04, B=F)
    for i in range(int(w / 0.6)):
        A.cbox("steel", pos + F @ V(-w / 2 + 0.3 + 0.6 * i, h - 0.14, 0.2), V(0.12, 0.05, 0.03), 0.015, B=F, skip="z")


def alcove(A, pos, f, w=4.4, h=4.4, D=6.2):
    """What is behind a security shutter: a dark charging bay, red lamps, a curtain at its back that the robots walk out through."""
    f = norm(np.asarray(f, np.float64))
    r = np.cross(UP, f)
    pos = np.asarray(pos, np.float64)

    def P(x, y, d):
        return pos + r * x + UP * y - f * d
    hw = w / 2
    A.quad("floor_plate", P(-hw, 0, 0), P(hw, 0, 0), P(hw, 0, D), P(-hw, 0, D))
    A.quad("wall_upper", P(-hw, 0, 0), P(-hw, 0, D), P(-hw, h, D), P(-hw, h, 0), anchor=pos[1] + 4)
    A.quad("wall_upper", P(hw, 0, D), P(hw, 0, 0), P(hw, h, 0), P(hw, h, D), anchor=pos[1] + 4)
    A.quad("wall_upper", P(-hw, h, 0), P(-hw, h, D), P(hw, h, D), P(hw, h, 0))
    A.quad("cast", P(-hw, 0, D), P(hw, 0, D), P(hw, h, D), P(-hw, h, D))
    F = np.stack([r, UP, f], 1)
    for s in (-1, 1):
        for d in (1.4, 3.2):
            A.cbox("cast", P(s * (hw - 0.14), h / 2, d), V(0.16, h / 2, 0.2), 0.05, B=F, skip="yY")
        glow(A, P(s * (hw - 0.04), h - 0.7, 2.3), V(0.03, 0.1, 0.5), RED, 1.8, F)
    curtain(A, P(0, 0, 4.2), f, w, h)
    A.light("rect", P(0, h - 0.2, 2.2), RED, 70.0, (0, -1, 0), 2.0, 2.0)
    A.light("rect", P(0, h * 0.6, 5.6), RED, 90.0, tuple(f), 3.0, 2.0)


def lobby(A):
    """The way in from the roof: a landing, a ramp down through four portal frames, the robots' charging lockers along its walls."""
    top, zt = 24.0, -11.5

    def fy(z):
        return top if z < zt else top - 6.0 * (z - zt) / 11.5
    floor(A, "floor_plate", -6.0, 6.0, -14.0, zt, top)
    A.quad("floor_plate", V(-6, UPY, 0), V(6, UPY, 0), V(6, top, zt), V(-6, top, zt), lm=True, uvs=[(-1.5, 0), (1.5, 0), (1.5, -13.0 / 4), (-1.5, -13.0 / 4)])
    wall(A, "x+", -6.0, -12.6, 0.0, [(UPY - 1, 30.0, "wall_upper", 30.0)])
    wall(A, "x-", 6.0, -12.6, 0.0, [(UPY - 1, 30.0, "wall_upper", 30.0)])
    under(A, "wall_upper", -6.0, 6.0, -12.6, 0.0, 30.0)
    wall(A, "z+", -12.6, -6.0, -5.2, [(top, 30.0, "wall_lower", top + 4)])
    wall(A, "z+", -12.6, 5.2, 6.0, [(top, 30.0, "wall_lower", top + 4)])
    for z in (-11.6, -7.7, -3.8, -0.1):
        y = fy(z)
        for s in (-1, 1):
            A.box("hull_slate", s * 6.0 - 0.75, s * 6.0 + 0.75, y - 0.6, 29.4, z - 0.45, z + 0.45, 0.14, skip="yY", sub=1.5)
            A.box("cast", s * 6.0 - 0.95, s * 6.0 + 0.95, y - 0.6, y + 0.9, z - 0.62, z + 0.62, 0.14, skip="y")
            A.box("trim", s * 6.0 - 0.82, s * 6.0 + 0.82, y + 1.0, y + 1.42, z - 0.52, z + 0.52, 0.03, strip=HAZARD)
            A.prism("hull_slate", [(0, 0), (1.6, 0), (0, -1.6)] if s < 0 else [(0, 0), (0, -1.6), (-1.6, 0)], V(s * 5.3, 28.4, z - 0.2), np.stack([V(1, 0, 0), UP, V(0, 0, 1)], 1), 0.4)
            wall_tube(A, V(s * 5.22, y + 3.0, z), (-s, 0, 0), 1.6, COOL if z < -6 else WARM, 34.0)
        A.box("hull_slate", -6.4, 6.4, 28.4, 29.6, z - 0.6, z + 0.6, 0.18, sub=1.5)
        A.box("trim", -5.2, 5.2, 28.3, 28.44, z - 0.4, z + 0.4, 0.02, strip=BOLTS, sub=1.5)
        strip_lamp(A, V(0, 28.2, z), V(1, 0, 0), 3.0, COOL if z < -6 else WARM, 150.0)
    for s in (-1, 1):
        # the skirting rail down the slope
        a, b = V(s * 5.86, top + 0.35, zt), V(s * 5.86, UPY + 0.35, 0.0)
        G = A.frame(b - a)
        A.cbox("trim", (a + b) / 2, V(0.1, 0.4, np.linalg.norm(b - a) / 2), 0.05, B=G, strip=MUSTARD, sub=1.4)
        A.cbox("trim", (a + b) / 2 + UP * 0.9, V(0.14, 0.09, np.linalg.norm(b - a) / 2), 0.05, B=G, strip=BOLTS, sub=1.4)
        # the charging lockers between the frames: shut doors, a small red lamp each
        for z in (-9.6, -5.7, -1.9):
            y = fy(z) - 0.2
            A.box("cast", s * 5.4 - 0.6, s * 5.4 + 0.6, y - 0.6, y + 3.6, z - 1.3, z + 1.3, 0.14, skip="y", sub=1.4)
            A.box("hull_orange", s * 4.82 - 0.06, s * 4.82 + 0.06, y + 0.3, y + 3.2, z - 1.0, z - 0.04, 0.05, sub=1.4)
            A.box("hull_orange", s * 4.82 - 0.06, s * 4.82 + 0.06, y + 0.3, y + 3.2, z + 0.04, z + 1.0, 0.05, sub=1.4)
            glow(A, V(s * 4.78, y + 3.42, z), V(0.03, 0.06, 0.2), RED, 1.6)
        # cable trays overhead
        A.box("trim", s * 3.4 - 0.35, s * 3.4 + 0.35, 29.5, 29.75, -12.6, 0.0, 0.03, strip=TRAY, sub=2.0)
    A.cyl("hull_cream", V(0, 29.3, -12.6), V(0, 29.3, 0.0), 0.5, n=12, caps=(False, False), sub=1.6)
    A.box("cast", -2.1, 2.1, 27.2, 28.3, -4.38, -4.2, 0.08)
    dec(A, "to_dispatch", V(0, 27.75, -4.4), face((0, -1)), 0.9, kind="sign", col=(1.9, 1.9, 1.9), lift=0.0)
    line_path(A, [V(0, top, -14.0), V(0, top, zt), V(0, UPY, 0.0), V(0, UPY, 0.2)])
    studs(A, [V(0, top - 0.6, zt + 1.15), V(0, UPY + 0.6, -1.15)], 2.6, 1.3, 5.0)


def packing_line(A):
    """The packing belt's frame: side skirts, legs, a scanner arch, the chute over the deck's edge."""
    x, y = 14.5, UPY + 0.9
    for s in (-1, 1):
        A.box("hull_yellow", x + s * 1.02 - 0.14, x + s * 1.02 + 0.14, y - 0.5, y + 0.12, 1.0, 21.2, 0.09, sub=1.5)
        A.box("trim", x + s * 1.17 - 0.03, x + s * 1.17 + 0.03, y - 0.42, y - 0.06, 1.2, 21.0, 0.02, strip=BOLTS, sub=1.5)
    for z in (2.0, 6.0, 10.0, 14.0, 18.0):
        for s in (-1, 1):
            A.box("cast", x + s * 0.8 - 0.16, x + s * 0.8 + 0.16, UPY, y - 0.45, z - 0.16, z + 0.16, 0.06, skip="y")
        A.box("cast", x - 0.9, x + 0.9, UPY + 0.2, UPY + 0.36, z - 0.1, z + 0.1, 0.04)
    A.box("cast", x - 0.9, x + 0.9, y - 0.62, y - 0.3, 1.2, 21.0, 0.05, sub=2.0)
    rubber(A, V(x, y, 1.0), V(x, y, 21.0), 1.8, 1.4)
    for z in (1.0, 21.1):
        A.cyl("steel", V(x - 0.95, y - 0.2, z), V(x + 0.95, y - 0.2, z), 0.2, n=12)
        for s in (-1, 1):
            A.cyl("hull_yellow", V(x + s * 0.95, y - 0.2, z), V(x + s * 1.2, y - 0.2, z), 0.34, n=14, ch=0.06)
    # where the parcels come in: a hooded hatch in the north wall
    A.box("hull_orange", x - 1.5, x + 1.5, UPY + 0.4, UPY + 2.7, 0.0, 0.9, 0.2, skip="yz")
    A.quad("glow", V(x - 1.05, UPY + 0.95, 0.92), V(x + 1.05, UPY + 0.95, 0.92), V(x + 1.05, UPY + 2.2, 0.92), V(x - 1.05, UPY + 2.2, 0.92), uvs=[(0, 0)] * 4, kind="glow", sub=99, col=(0.006, 0.005, 0.008))
    for k in range(7):
        A.box("rubber", x - 1.0 + k * 0.3, x - 0.76 + k * 0.3, UPY + 1.0, UPY + 2.2, 0.93, 0.96, 0.0)
    # the chute off the edge
    A.box("cast", x - 1.2, x - 1.05, UPY - 1.4, UPY + 0.9, 21.2, 23.6, 0.04)
    A.box("cast", x + 1.05, x + 1.2, UPY - 1.4, UPY + 0.9, 21.2, 23.6, 0.04)
    A.quad("steel", V(x - 1.05, UPY + 0.7, 21.2), V(x - 1.05, UPY - 1.2, 23.6), V(x + 1.05, UPY - 1.2, 23.6), V(x + 1.05, UPY + 0.7, 21.2))


def desks(A, pieces):
    for p in pieces:
        if p["style"] != "bench":
            continue
        x0, x1, y0, y1, z0, z1 = p["b"]
        A.box("hull_slate", x0 - 0.06, x1 + 0.06, y1 - 0.12, y1, z0 - 0.35, z1 + 0.35, 0.04)
        A.box("cast", x0 + 0.1, x1 - 0.1, y0, y1 - 0.1, z0 - 0.2, z1 + 0.2, 0.05, skip="y")
        A.box("hull_cream", x1 - 0.3, x1 + 0.02, y1, y1 + 0.5, z0 + 0.1, z0 + 0.5, 0.06, skip="y")
        glow(A, V(x1 - 0.31, y1 + 0.28, z0 + 0.3), V(0.015, 0.13, 0.13), GREEN, 1.3)
        # a lamp on an arm over it
        A.cyl("cast", V(x1 - 0.1, y1, z1 + 0.2), V(x1 - 0.1, y1 + 1.3, z1 + 0.2), 0.035, n=6)
        A.cyl("cast", V(x1 - 0.1, y1 + 1.3, z1 + 0.2), V(x0 + 0.2, y1 + 1.45, (z0 + z1) / 2), 0.035, n=6)
        A.cyl("hull_orange", V(x0 + 0.2, y1 + 1.52, (z0 + z1) / 2), V(x0 + 0.2, y1 + 1.3, (z0 + z1) / 2), 0.1, 0.24, n=10)
        A.cyl("glow", V(x0 + 0.2, y1 + 1.31, (z0 + z1) / 2), V(x0 + 0.2, y1 + 1.3, (z0 + z1) / 2), 0.2, n=10, caps=(False, True), sub=9, col=tuple(2.0 * v for v in WARM))
        A.light("disk", V(x0 + 0.2, y1 + 1.22, (z0 + z1) / 2), WARM, 22.0, (0, -1, 0), 0.4)


def loading_belt(A):
    y, z = LOW + 1.0, 46.4
    for s in (-1, 1):
        A.box("hull_yellow", -24.2, 24.2, y - 0.5, y + 0.14, z + s * 1.04 - 0.14, z + s * 1.04 + 0.14, 0.09, sub=2.0)
    A.box("cast", -24.0, 24.0, y - 0.66, y - 0.3, z - 0.9, z + 0.9, 0.05, sub=2.0)
    rubber(A, V(-24.0, y, z), V(24.0, y, z), 1.8, 1.6)
    for k in range(13):
        x = -24.0 + 4.0 * k
        A.box("cast", x - 0.2, x + 0.2, LOW, y - 0.5, z - 0.95, z + 0.95, 0.06, skip="y")


def carousel(A):
    """The overhead line the pods hang from: a rail loop over the north half of the deck, hung from the roof. (The pods are the game's.)"""
    y = 25.2
    P = carousel_path(40)
    for a, b in zip(P, P[1:] + P[:1]):
        A.bar("hull_yellow", V(a[0], y, a[1]), V(b[0], y, b[1]), 0.34, 0.42, 0.06, sub=2.2)
        A.bar("cast", V(a[0], y - 0.3, a[1]), V(b[0], y - 0.3, b[1]), 0.16, 0.18, 0.02, sub=2.2)
    for i in range(0, len(P), 4):
        a = P[i]
        A.cyl("cast", V(a[0], y + 0.2, a[1]), V(a[0], CEIL, a[1]), 0.07, n=6, caps=(False, False), sub=2.5)


def carousel_path(n):
    """Points (x, z) round the overhead loop: a stadium."""
    x0, x1, z0, z1 = -21.0, 12.0, 3.2, 9.8
    r = (z1 - z0) / 2
    L = (x1 - x0 - 2 * r)
    per = 2 * L + math.tau * r
    out = []
    for i in range(n):
        s = per * i / n
        if s < L:
            out.append((x0 + r + s, z0))
        elif s < L + math.pi * r:
            a = (s - L) / r
            out.append((x1 - r + r * math.sin(a), z0 + r - r * math.cos(a)))
        elif s < 2 * L + math.pi * r:
            out.append((x1 - r - (s - L - math.pi * r), z1))
        else:
            a = (s - 2 * L - math.pi * r) / r
            out.append((x0 + r - r * math.sin(a), z1 - r + r * math.cos(a)))
    return out


def build(A, layout):
    A.zone = "dispatch"
    P = [p for p in layout["pieces"] if p["zone"] == "dispatch"]
    # ---- floors
    floor(A, "floor_concrete", X0, 28.0, 9.4, ZS, LOW)
    floor(A, "floor_plate", X0, X1, ZN, 22.0, UPY)
    under(A, "wall_upper", X0, X1, 10.0, 22.0, UPY - 0.8)
    # the ramp
    A.quad("floor_plate", V(X0, LOW, 36.0), V(-17.0, LOW, 36.0), V(-17.0, UPY, 22.0), V(X0, UPY, 22.0), lm=True,
           uvs=[(X0 / 4, 36.0 / 4), (-17 / 4, 36.0 / 4), (-17 / 4, 20.8 / 4), (X0 / 4, 20.8 / 4)])
    A.quad("wall_upper", V(X0, LOW - 0.6, 36.0), V(X0, UPY - 0.8, 22.0), V(-17.0, UPY - 0.8, 22.0), V(-17.0, LOW - 0.6, 36.0), lm=True)
    slope = norm(V(0, 6.0, -14.0))
    for (x, o) in ((-17.0, 1),):
        a, b = V(x + 0.12, LOW - 0.1, 36.0), V(x + 0.12, UPY - 0.1, 22.0)
        G = A.frame(b - a)
        L = np.linalg.norm(b - a)
        A.cbox("hull_yellow", (a + b) / 2 - G[:, 1] * 0.2, V(0.16, 0.46, L / 2), 0.1, B=G, sub=1.5)
        A.cbox("trim", (a + b) / 2 - G[:, 1] * 0.2 + V(0.18, 0, 0), V(0.03, 0.2, L / 2 - 0.3), 0.02, B=G, strip=HAZARD, sub=1.5)
    for k in range(8):
        t = (k + 0.5) / 8
        A.bar("cast", V(X0, LOW + 6 * t - 0.75, 36 - 14 * t), V(-17.0, LOW + 6 * t - 0.75, 36 - 14 * t), 0.3, 0.36, 0.04)
    # little treads of hazard at the ramp's head and foot
    A.box("trim", X0, -17.0, UPY - 0.02, UPY + 0.02, 21.6, 22.0, 0.0, strip=HAZARD)
    A.box("trim", X0, -17.0, LOW - 0.02, LOW + 0.02, 36.0, 36.4, 0.0, strip=HAZARD)
    # ---- walls (inner faces)
    U = [(UPY, UPY + 4, "wall_lower", UPY + 4), (UPY + 4, CEIL, "wall_upper", UPY + 4)]
    Lw = [(LOW, LOW + 4, "wall_lower", LOW + 4), (LOW + 4, CEIL, "wall_upper", LOW + 4)]
    Lu = [(LOW, LOW + 4, "wall_lower", LOW + 4), (LOW + 4, UPY - 0.8, "wall_upper", LOW + 4)]
    # west
    wall(A, "x+", X0, 0.0, 22.0, U)
    wall(A, "x+", X0, 10.0, 22.0, Lu)
    wall(A, "x+", X0, 22.0, 39.8, Lw)
    wall(A, "x+", X0, 44.2, ZS, Lw)
    wall(A, "x+", X0, 39.8, 44.2, [(LOW + 4.4, CEIL, "wall_upper", LOW + 4)])
    # east
    wall(A, "x-", X1, 0.0, 7.8, U)
    wall(A, "x-", X1, 7.8, 12.2, [(UPY + 4.4, CEIL, "wall_upper", UPY + 4)])
    wall(A, "x-", X1, 12.2, 22.0, U)
    wall(A, "x-", X1, 10.0, 22.0, Lu)
    wall(A, "x-", X1, 22.0, 23.0, Lw)
    wall(A, "x-", X1, 23.0, 29.0, [(LOW + 6.0, CEIL, "wall_upper", LOW + 4)])
    wall(A, "x-", X1, 29.0, ZS, Lw)
    # north
    wall(A, "z+", 0.0, X0, -20.2, U)
    wall(A, "z+", 0.0, -20.2, -15.8, [(UPY + 4.4, CEIL, "wall_upper", UPY + 4)])
    wall(A, "z+", 0.0, -15.8, -6.0, U)
    wall(A, "z+", 0.0, 6.0, X1, U)
    # south
    wall(A, "z-", ZS, X0, X1, Lw)
    # under the deck
    wall(A, "z+", 10.0, X0, -0.2, Lu)
    wall(A, "z+", 10.0, 4.2, X1, Lu)
    wall(A, "z+", 10.0, -0.2, 4.2, [(LOW + 4.4, UPY - 0.8, "wall_upper", LOW + 4)])
    # the tunnel out
    wall(A, "z+", 23.0, 26.0, 28.0, [(LOW, LOW + 6, "wall_lower", LOW + 4)])
    wall(A, "z-", 29.0, 26.0, 28.0, [(LOW, LOW + 6, "wall_lower", LOW + 4)])
    under(A, "wall_upper", 26.0, 28.0, 23.0, 29.0, LOW + 6.0)
    # ---- roof: the ceiling (with skylight bands), girders, purlins
    for (za, zb) in ((0.0, 3.0), (5.0, 11.0), (13.0, 19.0), (21.0, 27.0), (29.0, 35.0), (37.0, 43.0), (45.0, 48.0)):
        under(A, "wall_upper", X0, X1, za, zb, CEIL)
    for (za, zb) in ((3.0, 5.0), (11.0, 13.0), (19.0, 21.0), (27.0, 29.0), (35.0, 37.0), (43.0, 45.0)):
        # a roof light: night sky through dirty glass, between lips
        for s in (-1, 1):
            A.box("cast", X0, X1, CEIL - 0.3, CEIL + 0.4, (za if s < 0 else zb) - 0.12, (za if s < 0 else zb) + 0.12, 0.04, sub=2.5)
        for k in range(13):
            x = X0 + 4.0 * k
            A.box("cast", x + 0.02, x + 0.14, CEIL, CEIL + 0.2, za, zb, 0.0)
        A.quad("glow", V(X0, CEIL + 0.22, za), V(X1, CEIL + 0.22, za), V(X1, CEIL + 0.22, zb), V(X0, CEIL + 0.22, zb), uvs=[(0, 0)] * 4, kind="glow", sub=99, col=(0.035, 0.038, 0.10))
        A.light("rect", V(0, CEIL - 0.1, (za + zb) / 2), (0.42, 0.44, 1.0), 1700.0, (0, -1, 0), 50.0, 1.6)
    for z in (8.0, 16.0, 24.0, 32.0, 40.0):
        girder(A, V(X0, CEIL - 0.02, z), V(X1, CEIL - 0.02, z), 0.9, 1.6)
    for x in (-19.0, -9.4, 9.4, 19.0):
        beam(A, V(x, CEIL - 0.05, 0), V(x, CEIL - 0.05, ZS), 0.4, 0.6)
    # ---- wall columns under every girder, with lamps
    for z in (8.0, 16.0, 24.0, 32.0, 40.0):
        for (x, n) in ((X0, (1, 0)), (X1, (-1, 0))):
            if x > 0 and z == 8.0:
                continue          # the shutter is there
            y0 = UPY if z < 22 else LOW
            if x < 0 and z in (24.0, 32.0):
                y0 = LOW + 6.0 * (36.0 - z) / 14.0 - 0.1
            pilaster(A, x, z, y0, CEIL - 1.6, n, boot=True)
            wall_tube(A, V(x + n[0] * 0.62, y0 + 4.2, z), (n[0], 0, 0), 2.0, COOL, 60.0)
            if z < 22:
                pilaster(A, x, z if z > 10 else 11.0, LOW, UPY - 0.8, n, band=True)
    for x in (-19.0 + 9.6, 9.4, 19.0):
        if x == 19.0:
            continue
        pilaster(A, x, 0.0, UPY, CEIL - 0.6, (0, 1))
        wall_tube(A, V(x, UPY + 4.2, 0.62), (0, 0, 1), 2.0, COOL, 50.0)
    for x in (-19.0, -9.4, 0.0, 9.4, 19.0):
        pilaster(A, x, ZS, LOW, CEIL - 0.6, (0, -1))
        wall_tube(A, V(x, LOW + 5.2, ZS - 0.62), (0, 0, -1), 2.0, COOL, 50.0)
    # corners
    for (x, z) in ((X0, ZS), (X1, ZS)):
        A.box("cast", x - 0.9, x + 0.9, LOW, CEIL, z - 0.9, z + 0.9, 0.3, skip="yY", sub=2.0)
    for x in (X0, X1):
        A.box("cast", x - 0.9, x + 0.9, UPY, CEIL, -0.9, 0.9, 0.3, skip="yY", sub=2.0)
    # ---- pipes round the walls, up high
    for (dy, r, m) in ((0.0, 0.26, "hull_orange"), (0.6, 0.18, "hull_teal"), (-0.55, 0.14, "hull_cream")):
        y = 25.6 + dy
        A.pipe(m, [V(X0 + 1.0, y, 1.6), V(X0 + 1.0, y, ZS - 1.0), V(X1 - 1.0, y, ZS - 1.0), V(X1 - 1.0, y, 1.6)], r, 10, sub=2.0)
        for z in range(3, 47, 4):
            for sx in (X0 + 1.0, X1 - 1.0):
                A.box("cast", sx - 0.1 if sx > 0 else X0, X1 if sx > 0 else sx + 0.1, y - 0.06, y + 0.06, z - 0.08, z + 0.08, 0.0)
    # a fat duct along the south wall
    A.cyl("hull_slate", V(X0, 22.4, ZS - 1.6), V(X1, 22.4, ZS - 1.6), 0.95, n=14, caps=(False, False), sub=1.8)
    for k in range(14):
        x = X0 + 2.0 + 3.7 * k
        A.cyl("cast", V(x, 22.4, ZS - 1.6), V(x + 0.3, 22.4, ZS - 1.6), 1.06, n=14, ch=0.06)
    # ---- the deck's edge, its rails, its columns and beams
    nosing(A, (-17.0, 22.0), (X1, 22.0), (0, 1), UPY, 0.95, True, None)
    for p in P:
        if p["kind"] == "rail":
            rail(A, p["p"], p["q"], p["h"])
    for p in P:
        if p["style"] == "column":
            x0, x1, y0, y1, z0, z1 = p["b"]
            c = V((x0 + x1) / 2, 0, (z0 + z1) / 2)
            pylon(A, c, y0, y1, 0.62, 0.55, "hull_yellow", 8)
            for s in (-1, 1):
                dec(A, "num1", c + V(0, y0 + 2.9, s * 0.62), face((0, s)), 0.9)
            wall_tube(A, c + V(0, y0 + 3.0, -0.66), (0, 0, -1), 1.2, WARM, 26.0)
    for x in (-22.0, -16.0, -10.0, -4.0, 2.0, 8.0, 14.0, 20.0):
        beam(A, V(x, UPY - 0.8, 10.0), V(x, UPY - 0.8, 22.0), 0.36, 0.5)
    for z in (13.0, 19.0):
        A.bar("hull_yellow", V(X0, UPY - 1.1, z), V(X1, UPY - 1.1, z), 0.5, 0.62, 0.1, sub=2.0)
    for x in (-23.0, -13.0, -7.0, -1.0, 5.0, 11.0, 17.0, 23.0):
        strip_lamp(A, V(x, UPY - 1.35, 16.0), V(0, 0, 1), 2.4, WARM, 190.0)
    # ---- what stands about
    # (crates, wrapping machines, rack, lockers, desks, scanner arch: art_props.py, placed by the level)
    for x in CANNONS:
        cannon(A, x)
        dec(A, "launch", V(x - 2.31, LOW + 1.5, 41.6), face((-1, 0)), 0.42)
    for i, x in enumerate(CANNONS):
        dec(A, "num%d" % (i + 1), V(x, LOW + 0.012, 33.2), flat(math.pi), 1.7)      # upright from the floor in front
        A.box("trim", x - 3.0, x + 3.0, LOW - 0.02, LOW + 0.014, 33.9, 34.2, 0.0, strip=HAZARD)
    lobby(A)
    booth(A)
    packing_line(A)
    loading_belt(A)
    carousel(A)
    # a service gantry behind the cannons, for depth
    for x in (-21.0, 21.0):
        pylon(A, V(x, 0, 45.2), LOW, 24.0, 0.45, 0.4, "hull_yellow", 8)
    A.bar("hull_yellow", V(-22.5, 23.6, 45.2), V(22.5, 23.6, 45.2), 0.8, 1.1, 0.14, sub=2.0)
    A.box("cast", -22.0, 22.0, 24.0, 24.14, 44.6, 45.8, 0.02, sub=2.5)
    dec(A, "dispatch", V(0, 23.55, 44.78), face((0, -1)), 0.9, kind="sign", col=(1.5, 1.2, 0.7), lift=0.02)
    # ---- doors
    alcove(A, V(X1, UPY, 10.0), (-1, 0, 0))
    alcove(A, V(-18.0, UPY, 0.0), (0, 0, 1))
    alcove(A, V(2.0, LOW, 10.0), (0, 0, 1))
    alcove(A, V(X0, LOW, 42.0), (1, 0, 0))
    curtain(A, V(27.7, LOW, 26.0), (-1, 0, 0), 6.0, 6.0)
    A.light("rect", V(27.3, LOW + 3.0, 26.0), (0.75, 0.5, 1.0), 120.0, (-1, 0, 0), 5.0, 5.0)
    shutter_frame(A, V(X1, UPY, 10.0), (-1, 0, 0), 4.4, 4.4)
    shutter_frame(A, V(-18.0, UPY, 0.0), (0, 0, 1), 4.4, 4.4)
    shutter_frame(A, V(2.0, LOW, 10.0), (0, 0, 1), 4.4, 4.4)
    shutter_frame(A, V(X0, LOW, 42.0), (1, 0, 0), 4.4, 4.4)
    shutter_frame(A, V(X1, LOW, 26.0), (-1, 0, 0), 6.0, 6.0, big=True)
    for (nm, at, n) in (("sec1", V(X1 - 0.95, UPY + 5.35, 10.0), (-1, 0)), ("sec2", V(-18.0, UPY + 5.35, 0.95), (0, 1)), ("sec4", V(X0 + 0.95, LOW + 5.35, 42.0), (1, 0))):
        dec(A, nm, at, face(n), 0.5, kind="sign", col=(1.3, 1.3, 1.3), lift=0.03)
    dec(A, "sec3", V(2.0, LOW + 5.0, 10.95), face((0, 1)), 0.0 + 0.36, kind="sign", col=(1.3, 1.3, 1.3), lift=0.03)
    # the way on: its board, arrows of light down both jambs, a glow from inside
    dec(A, "to_parcel", V(X1 - 1.1, LOW + 7.9, 26.0), face((-1, 0)), 1.1, kind="sign", col=(2.0, 2.0, 2.0), lift=0.02)
    A.box("cast", X1 - 1.02, X1 - 0.6, LOW + 7.25, LOW + 8.55, 22.9, 29.1, 0.1)
    for s in (-1, 1):
        for k in range(5):
            glow(A, V(X1 - 0.64, LOW + 1.2 + 0.9 * k, 26.0 + s * 3.75), V(0.03, 0.2, 0.1), CYAN, 1.8)
    A.light("rect", V(X1 - 1.2, LOW + 3.4, 26.0), CYAN, 110.0, (-1, 0, 0), 4.5, 5.0)
    # ---- the line
    path = [V(0, UPY, 0.2), V(0, UPY, 4.0), V(-5.0, UPY, 9.5), V(-17.0, UPY, 19.0), V(-20.0, UPY, 20.4), V(-21.5, UPY, 22.0), V(-21.5, LOW, 36.0), V(-20.6, LOW, 37.8), V(-18.4, LOW, 38.4), V(-16.2, LOW, 37.4), V(-15.4, LOW, 35.0), V(-15.2, LOW, 32.6), V(-13.4, LOW, 30.2), V(8.0, LOW, 28.0), V(18.0, LOW, 26.0), V(28.0, LOW, 26.0)]
    line_path(A, path)
    studs(A, path[5:7], 3.0, 2.0, 5.0)
    studs(A, path[0:4], 4.0, 0.62, 5.0)
    studs(A, path[12:16], 4.0, 0.62, 5.0)
    # posters by the way in; boards and adverts
    dec(A, "p_strike", V(-8.0, UPY + 2.5, 0.03), face((0, 1)), 1.6, "posters")
    dec(A, "p_shoot", V(-11.6, UPY + 2.5, 0.03), face((0, 1)), 1.6, "posters")
    dec(A, "p_strafe", V(8.6, UPY + 2.5, 0.03), face((0, 1)), 1.6, "posters")
    dec(A, "same_minute", V(0, 27.4, ZS - 0.04), face((0, -1)), 1.5, kind="sign", col=(1.5, 1.5, 1.5))
    dec(A, "dispatch", V(-12.6, 26.6, 0.05), face((0, 1)), 1.6)
    dec(A, "num1", V(-20.4, 26.4, 0.05), face((0, 1)), 3.2)
    dec(A, "ad1", V(X0 + 0.05, 25.0 - 1.0, 12.0), face((1, 0)), 2.6, "posters", kind="sign", col=(1.1, 1.1, 1.1))
    dec(A, "keep_clear", V(-13.0, LOW + 0.012, 31.6), flat(math.pi / 2), 0.6)
    for (x, z, s, n) in ((-6, 20, 2.6, "stain"), (9, 24, 2.2, "stain2"), (-12, 24, 3.0, "stain"), (17, 31, 2.4, "stain2"), (3, 29, 2.8, "stain")):
        dec(A, n, V(x, LOW + 0.008, z), flat(x), s)
    for (x, z, n) in ((-12, 12, "stain"), (6, 15, "stain2"), (-20, 8, "stain")):
        dec(A, n, V(x, UPY + 0.008, z), flat(z), 2.0)
    # ---- the working light
    for x in (-21.0, -10.5, 0.0, 10.5, 21.0):
        for z in (5.5, 14.5):
            if abs(x) < 1 and z < 6:
                continue
            bay_lamp(A, V(x, 24.2 if z < 10 else 24.0, z + (0.0 if z > 10 else -3.6 + 5.5 - 1.9)), CEIL - 0.4, GOLD, 520.0)
    for x in (-21.0, -9.4, 0.0, 9.4, 21.0):
        bay_lamp(A, V(x, 21.0, 27.6), CEIL - 0.4, GOLD, 760.0)
    for x in (-19.0, -9.4, 0.0, 9.4, 19.0):
        bay_lamp(A, V(x, 20.5, 45.6), CEIL - 0.4, AMBER, 260.0)
    for (x, z) in ((-20.6, 38.6), (20.6, 38.0)):
        bay_lamp(A, V(x, 20.6, z), CEIL - 0.4, GOLD, 620.0)
    # alarm beacons (the second light)
    for (x, y, z) in ((-25.0, UPY + 5.2, 18.0), (25.0, UPY + 5.2, 18.0), (-25.0, LOW + 5.6, 34.0), (25.0, LOW + 5.6, 36.0), (0.0, UPY - 1.6, 16.0), (-10.0, UPY - 1.6, 20.5), (12.0, UPY - 1.6, 20.5), (0.0, 22.0, 46.0)):
        A.cyl("cast", V(x, y - 0.12, z), V(x, y, z), 0.26, n=10, ch=0.03)
        A.light("point", V(x, y + 0.3, z), (1, 1, 1), 240.0, size=0.3, layer="alarm")
