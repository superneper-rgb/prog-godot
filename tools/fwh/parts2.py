# FOINT WAREHOUSE slice, second stretch: the parts its three rooms share, over parts.py.
import math
import numpy as np
from bkit import *
from parts import *
from art_dispatch import dec, face, flat, line_path, studs

UPF = np.stack([V(1, 0, 0), V(0, 0, -1), UP], 1)


def vent_frame(A, pos, f, w=2.4, h=1.3):
    """A spider vent's surround in a wall, and the dark crawlway behind it: pos its bottom centre, f into the room."""
    f = norm(np.asarray(f, np.float64))
    r = np.cross(UP, f)
    F = np.stack([r, UP, f], 1)
    pos = np.asarray(pos, np.float64)
    for s in (-1, 1):
        A.cbox("cast", pos + F @ V(s * (w / 2 + 0.18), h / 2 + 0.1, 0.08), V(0.2, h / 2 + 0.16, 0.2), 0.08, B=F, skip="y")
        bolt(A, pos + F @ V(s * (w / 2 + 0.18), 0.3, 0.28), f, 0.07)
        bolt(A, pos + F @ V(s * (w / 2 + 0.18), h - 0.1, 0.28), f, 0.07)
    A.cbox("hull_red", pos + F @ V(0, h + 0.28, 0.08), V(w / 2 + 0.42, 0.2, 0.26), 0.1, B=F)
    A.cbox("trim", pos + F @ V(0, 0.01, 0.3), V(w / 2 + 0.3, 0.015, 0.3), 0.0, B=F, skip="y", strip=HAZARD)

    def P(x, y, d):
        return pos + r * x + UP * y - f * d
    D = 4.0
    hw = w / 2
    A.quad("cast", P(-hw, 0.0, 0), P(hw, 0.0, 0), P(hw, 0.0, D), P(-hw, 0.0, D))
    A.quad("cast", P(-hw, 0, 0), P(-hw, 0, D), P(-hw, h, D), P(-hw, h, 0))
    A.quad("cast", P(hw, 0, D), P(hw, 0, 0), P(hw, h, 0), P(hw, h, D))
    A.quad("cast", P(-hw, h, 0), P(-hw, h, D), P(hw, h, D), P(hw, h, 0))
    A.quad("cast", P(-hw, 0, D), P(hw, 0, D), P(hw, h, D), P(-hw, h, D))
    A.light("rect", P(0, h - 0.1, 2.0), RED, 14.0, (0, -1, 0), 1.0, 1.0)


def drone_tube(A, x, z, lip, ceil):
    """A launch tube for drones hanging from the ceiling, its open end at `lip`."""
    A.lathe("hull_slate", V(x, lip, z), UPF, [(1.05, 0.3), (1.05, ceil - lip)], 16, sub=1.6)
    A.lathe("hull_red", V(x, lip, z), UPF, [(0.96, -0.02), (1.3, 0.1), (1.3, 0.7), (1.05, 0.9)], 16, [1, 0, 1], sub=9)
    A.lathe("trim", V(x, lip + 0.16, z), UPF, [(1.32, 0.0), (1.32, 0.4)], 16, sub=9)
    A.lathe("cast", V(x, lip, z), UPF, [(0.95, 3.6), (0.95, 0.0)], 16, sub=9)
    A.cyl("glow", V(x, lip + 3.6, z), V(x, lip + 3.58, z), 0.95, n=16, caps=(False, True), sub=9, col=(0.006, 0.004, 0.006))
    for k in range(8):
        a = math.tau * k / 8
        glow(A, V(x + 1.16 * math.cos(a), lip + 0.02, z + 1.16 * math.sin(a)), V(0.07, 0.03, 0.07), RED, 1.8)
    for k in range(3):
        y = lip + 2.0 + (ceil - lip - 3.0) * k / 2.0
        A.cyl("cast", V(x, y, z), V(x, y + 0.3, z), 1.16, n=16, ch=0.06)
    A.cyl("cast", V(x, ceil - 0.5, z), V(x, ceil, z), 1.5, n=16, ch=0.1, caps=(True, False))
    A.light("point", V(x, lip - 0.5, z), RED, 24.0, size=0.5)


def low_line(A, p, legs):
    """A waist-high conveyor over the layout's belt: skirts, legs, end rollers, its rubber."""
    a, b = np.array(p["a"], np.float64), np.array(p["e"], np.float64)
    w, speed = p["w"], p["speed"]
    d = norm(b - a)
    s = np.cross(UP, d)
    F = np.stack([s, UP, d], 1)
    L = np.linalg.norm(b - a)
    mid = (a + b) / 2
    for k in (-1, 1):
        A.cbox("hull_yellow", mid + s * k * (w / 2 + 0.02) - UP * 0.19, V(0.14, 0.31, L / 2 + 0.1), 0.09, B=F, sub=1.5)
        A.cbox("trim", mid + s * k * (w / 2 + 0.17) - UP * 0.22, V(0.03, 0.18, L / 2 - 0.2), 0.02, B=F, strip=BOLTS, sub=1.5)
    A.cbox("cast", mid - UP * 0.46, V(w / 2 - 0.1, 0.16, L / 2), 0.04, B=F, sub=2.0)
    n = max(2, int(L / 4.0) + 1)
    for i in range(n):
        c = a + d * (0.8 + (L - 1.6) * i / (n - 1))
        for k in (-1, 1):
            A.cbox("cast", V(c[0], (legs + a[1] - 0.5) / 2, c[2]) + s * k * (w / 2 - 0.2), V(0.16, (a[1] - 0.5 - legs) / 2, 0.16), 0.06, B=F, skip="y")
    for e in (a, b):
        c = e - UP * 0.2
        A.cyl("steel", c - s * (w / 2 - 0.05), c + s * (w / 2 - 0.05), 0.2, n=12)
        for k in (-1, 1):
            A.cyl("hull_yellow", c + s * k * (w / 2 - 0.1), c + s * k * (w / 2 + 0.16), 0.34, n=14, ch=0.06)
    rubber(A, a, b, w, speed)


def ramp(A, x0, x1, z0, z1, y0, y1, up, mat="floor_plate", side="hull_yellow"):
    """A ramp's faces (top, underside), a beam down each side. up: the way it rises ("+x" ...)."""
    if up in ("+x", "-x"):
        lo, hi = (x0, x1) if up == "+x" else (x1, x0)
        a, b, c, d = V(lo, y0, z0), V(lo, y0, z1), V(hi, y1, z1), V(hi, y1, z0)
        along = V(hi - lo, 0, 0)
        edges = ((V(lo, y0, z0), V(hi, y1, z0), V(0, 0, -1)), (V(lo, y0, z1), V(hi, y1, z1), V(0, 0, 1)))
    else:
        lo, hi = (z0, z1) if up == "+z" else (z1, z0)
        a, b, c, d = V(x0, y0, lo), V(x1, y0, lo), V(x1, y1, hi), V(x0, y1, hi)
        along = V(0, 0, hi - lo)
        edges = ((V(x0, y0, lo), V(x0, y1, hi), V(-1, 0, 0)), (V(x1, y0, lo), V(x1, y1, hi), V(1, 0, 0)))
    n = np.cross(b - a, d - a)
    L = np.linalg.norm(d - a)
    W = np.linalg.norm(b - a)
    if n[1] < 0:
        a, b, c, d = b, a, d, c
    A.quad(mat, a, b, c, d, lm=True, uvs=[(0, 0), (W / 4, 0), (W / 4, -L / 4), (0, -L / 4)])
    k = UP * 0.7
    A.quad("wall_upper", b - k, a - k, d - k, c - k, lm=True)
    for (p, q, o) in edges:
        G = A.frame(q - p)
        ln = np.linalg.norm(q - p)
        m = (p + q) / 2 - G[:, 1] * 0.3 + o * -0.1
        A.cbox(side, m, V(0.16, 0.46, ln / 2), 0.1, B=G, sub=1.5)
        A.cbox("trim", m + o * 0.18, V(0.03, 0.2, ln / 2 - 0.3), 0.02, B=G, strip=HAZARD, sub=1.5)
    # treads of hazard at its foot and head
    u = norm(along)
    s = np.cross(UP, u)
    for (p, yy) in ((a if n[1] >= 0 else b, y0), (d if n[1] >= 0 else c, y1)):
        pass


def under_deck(A, x0, x1, z0, z1, y, along="z", every=6.0):
    """The underside of a deck: beams across it, strip lamps between."""
    under(A, "wall_upper", x0, x1, z0, z1, y)
    if along == "z":
        n = max(1, int((x1 - x0) / every))
        for i in range(n + 1):
            x = x0 + 0.4 + (x1 - x0 - 0.8) * i / n
            beam(A, V(x, y, z0), V(x, y, z1), 0.36, 0.5)
    else:
        n = max(1, int((z1 - z0) / every))
        for i in range(n + 1):
            z = z0 + 0.4 + (z1 - z0 - 0.8) * i / n
            beam(A, V(x0, y, z), V(x1, y, z), 0.36, 0.5)


def desk(A, x0, x1, y0, y1, z0, z1, n=(0, -1)):
    """A bench where a TICKET PUNCH stands (it stands on its -n side... n: toward the worker)."""
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    A.box("hull_slate", x0 - 0.35, x1 + 0.35, y1 - 0.12, y1, z0 - 0.06, z1 + 0.06, 0.04)
    A.box("cast", x0 - 0.2, x1 + 0.2, y0, y1 - 0.1, z0 + 0.1, z1 - 0.1, 0.05, skip="y")
    f = V(n[0], 0, n[1])
    r = np.cross(UP, f)
    back = V(cx, y1, cz) - f * 0.36
    A.cbox("hull_cream", back + r * 0.3 + UP * 0.25, V(0.2, 0.25, 0.16), 0.06, B=np.stack([r, UP, f], 1), skip="y")
    glow(A, back + r * 0.3 + UP * 0.28 + f * 0.165, V(0.13, 0.13, 0.012) if abs(f[2]) > 0.5 else V(0.012, 0.13, 0.13), GREEN, 1.3)
    p = back - r * 0.55
    A.cyl("cast", p, p + UP * 1.3, 0.035, n=6)
    q = V(cx, y1 + 1.45, cz) - r * 0.2
    A.cyl("cast", p + UP * 1.3, q, 0.035, n=6)
    A.cyl("hull_orange", q + UP * 0.07, q - UP * 0.15, 0.1, 0.24, n=10)
    A.cyl("glow", q - UP * 0.14, q - UP * 0.15, 0.2, n=10, caps=(False, True), sub=9, col=tuple(2.0 * v for v in WARM))
    A.light("disk", q - UP * 0.23, WARM, 22.0, (0, -1, 0), 0.4)


def glass_booth(A, x0, x1, z0, z1, y, h, n, mat="hull_cream", roof="hull_red", back="hull_teal", posts=4):
    """An employee's booth against a wall: a sill, window posts and a roof on the side facing n (+-z), solid ends; desk, shelves and a lamp inside. The glass and who sits there are the game's."""
    f = n[1]
    zf = z1 if f > 0 else z0            # the window's side
    zi = -f                             # into the booth
    A.box(mat, x0, x1, y, y + 1.15, min(zf, zf + zi * 0.3), max(zf, zf + zi * 0.3), 0.08, skip="y", sub=1.0)
    A.box("cast", x0 - 0.08, x1 + 0.08, y, y + 0.3, min(zf - zi * 0.1, zf + zi * 0.2), max(zf - zi * 0.1, zf + zi * 0.2), 0.08, skip="y", sub=1.0)
    A.box("trim", x0 - 0.1, x1 + 0.1, y + 1.12, y + 1.3, min(zf - zi * 0.1, zf + zi * 0.5), max(zf - zi * 0.1, zf + zi * 0.5), 0.05, strip=MUSTARD, sub=1.0)
    for s, x in ((-1, x0), (1, x1)):
        A.box(mat, min(x, x - s * 0.3), max(x, x - s * 0.3), y, y + h, z0, z1, 0.08, skip="y", sub=1.2)
    for k in range(posts):
        x = x0 + 0.14 + (x1 - x0 - 0.28) * k / (posts - 1)
        A.box(mat, x - 0.12, x + 0.12, y + 1.2, y + h - 0.4, zf + zi * 0.14 - 0.12, zf + zi * 0.14 + 0.12, 0.05, skip="yY")
    A.box(mat, x0 - 0.1, x1 + 0.1, y + h - 0.5, y + h + 0.1, min(zf - zi * 0.1, z0 if f > 0 else z1), max(zf - zi * 0.1, z0 if f > 0 else z1), 0.16, sub=1.4)
    A.box(roof, x0 - 0.16, x1 + 0.16, y + h - 0.06, y + h + 0.16, min(zf - zi * 0.16, z0 if f > 0 else z1), max(zf - zi * 0.16, z0 if f > 0 else z1), 0.06, sub=1.4)
    floor(A, "floor_plate", x0 + 0.2, x1 - 0.2, z0, z1, y + 0.05, lm=False)
    zb = z0 if f > 0 else z1            # the wall at its back
    if f > 0:
        A.quad(back, V(x0, y, zb + 0.03), V(x1, y, zb + 0.03), V(x1, y + h - 0.4, zb + 0.03), V(x0, y + h - 0.4, zb + 0.03))
    else:
        A.quad(back, V(x1, y, zb - 0.03), V(x0, y, zb - 0.03), V(x0, y + h - 0.4, zb - 0.03), V(x1, y + h - 0.4, zb - 0.03))
    xm = (x0 + x1) / 2
    zd = zf + zi * 1.4
    A.box("hull_slate", xm - 1.8, xm + 1.8, y + 0.72, y + 0.86, zd - 0.5, zd + 0.5, 0.04)
    A.box("cast", xm - 1.7, xm + 1.7, y + 0.05, y + 0.72, zd - 0.4, zd + 0.4, 0.04, skip="y")
    for k in range(4):
        A.box("hull_cream", xm - 1.5 + 0.55 * k, xm - 1.1 + 0.55 * k, y + 0.86, y + 0.96 + 0.07 * k, zd - 0.2, zd + 0.2, 0.02, skip="y")
    for side in (-1, 1):
        sx = xm + side * ((x1 - x0) / 2 - 1.1)
        for k in range(4):
            A.box("hull_cream", sx - 0.6, sx + 0.6, y + 0.3 + 0.5 * k, y + 0.36 + 0.5 * k, min(zb, zb - zi * 0.5), max(zb, zb - zi * 0.5), 0.02)
            for j in range(5):
                A.box(["hull_red", "hull_cream", "hull_teal", "hull_yellow"][(k + j) % 4], sx - 0.55 + j * 0.23, sx - 0.38 + j * 0.23, y + 0.36 + 0.5 * k, y + 0.68 + 0.5 * k, min(zb, zb - zi * 0.4), max(zb, zb - zi * 0.4), 0.02, skip="y")
    strip_lamp(A, V(xm, y + h - 0.54, (z0 + z1) / 2), V(1, 0, 0), min(3.6, (x1 - x0) * 0.5), WHITE, 130.0)


def way_on(A, pos, f, sign, w=6.0, h=6.0, sign_h=1.1, power=110.0):
    """The door you need: its frame, its board, arrows of light down both jambs, cyan thrown on the floor."""
    f = norm(np.asarray(f, np.float64))
    r = np.cross(UP, f)
    F = np.stack([r, UP, f], 1)
    pos = np.asarray(pos, np.float64)
    shutter_frame(A, pos, f, w, h, big=True)
    dec(A, sign, pos + F @ V(0, h + 1.9, 1.1), F, sign_h, "decals2", kind="sign", col=(2.0, 2.0, 2.0), lift=0.02)
    A.cbox("cast", pos + F @ V(0, h + 1.9, 0.8), V(w / 2 + 0.2, 0.66, 0.22), 0.1, B=F)
    for s in (-1, 1):
        for k in range(5):
            glow(A, pos + F @ V(s * (w / 2 + 0.75), 1.2 + 0.9 * k, 0.64), V(0.1, 0.2, 0.03), CYAN, 1.8, F)
    A.light("rect", pos + F @ V(0, 3.4, 1.2), CYAN, power, tuple(f), w * 0.75, 5.0)


def poster(A, nm, at, n):
    """A safety poster on a stand with a lamp over it (the second stretch's sheet)."""
    F = face(n)
    at = np.asarray(at, np.float64)
    for s in (-1, 1):
        A.cbox("cast", at + F @ V(s * 0.6, 1.0, -0.06), V(0.07, 1.0, 0.06), 0.02, B=F, skip="y")
        A.cbox("cast", at + F @ V(s * 0.6, 0.06, 0.1), V(0.12, 0.06, 0.36), 0.03, B=F, skip="y")
    A.cbox("hull_teal", at + F @ V(0, 1.5, -0.02), V(0.72, 0.86, 0.05), 0.04, B=F)
    dec(A, "p_" + nm, at + F @ V(0, 1.5, 0.04), F, 1.54, "posters2" if nm in ("lookup", "pound", "leap", "flip", "volt") else "posters", lift=0.005)
    A.cbox("cast", at + F @ V(0, 2.5, 0.16), V(0.6, 0.07, 0.16), 0.04, B=F)
    glow(A, at + F @ V(0, 2.42, 0.2), V(0.5, 0.02, 0.08), WARM, 2.0, F)
    A.light("rect", at + F @ V(0, 2.36, 0.34), WARM, 16.0, tuple(F @ V(0, -1, -0.35)), 0.2, 1.0)
    A.cbox("cast", at + F @ V(0, 0.46, 0.0), V(0.5, 0.17, 0.06), 0.03, B=F)


def advert_board(A, nm, at, n, h=4.2, col=(0.8, 0.8, 0.8), power=90.0):
    F2 = face(n)
    at = np.asarray(at, np.float64)
    k = h / 4.2
    A.cbox("cast", at - F2[:, 2] * 0.2, V(3.5 * k, 2.4 * k, 0.26), 0.12, B=F2)
    dec(A, nm, at, F2, h, "posters2" if nm in ("ad4", "ad5", "ad6", "ad7", "ad8") else "posters", kind="sign", col=(1.25, 1.22, 1.22), lift=0.08)
    A.light("rect", at + F2[:, 2] * 0.6, col, power, tuple(F2[:, 2]), 4.0 * k, 6.0 * k)
