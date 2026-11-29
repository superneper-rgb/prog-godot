# FOINT WAREHOUSE slice: the PARCEL LINE's static art (levels/fwh/fwh_parcel.gd): the deep violet hall, the belts' frames on their pylons, the landings, the chutes and advert screens, the pit of
# return belts, Sorting's shut door. The belts' rubber, the parcels and the sorter drum move: they are the game's (tools/fwh/art_dyn.py models them).
import math
import numpy as np
from bkit import *
from parts import *
from art_dispatch import dec, face, flat, line_path, studs, ATLAS, GOLD

X0, X1, Z0, Z1, PIT, CEIL = 28.0, 78.0, -16.0, 30.0, -4.0, 30.0
DRUM = (53.0, 7.0)
LILAC = (0.60, 0.56, 0.92)
ROSE = (0.50, 0.36, 0.92)


def belt(A, p):
    a, b = np.array(p["a"], np.float64), np.array(p["e"], np.float64)
    w, speed = p["w"], p["speed"]
    d = norm(b - a)
    L = np.linalg.norm(b - a)
    s = np.cross(UP, d)
    F = np.stack([s, UP, d], 1)
    mid = (a + b) / 2
    hw = w / 2
    for k in (-1, 1):
        o = s * k * (hw - 0.16)
        # the side fairing: a fat yellow rail with a rounded nose at each end
        A.cbox("hull_yellow", mid + o - UP * 0.26, V(0.2, 0.34, L / 2 - 0.36), 0.12, B=F, sub=1.4)
        for e, q in ((a, 1), (b, -1)):
            c = e + d * q * 0.36 + o - UP * 0.26
            A.cyl("hull_yellow", c - s * 0.2, c + s * 0.2, 0.34, n=14, ch=0.08, sub=9)
            A.cyl("cast", c + s * k * 0.18, c + s * k * 0.28, 0.2, n=10, ch=0.04, sub=9)
        A.cbox("trim", mid + o + s * k * 0.21 - UP * 0.26, V(0.03, 0.16, L / 2 - 0.5), 0.015, B=F, strip=BOLTS, sub=1.4)
        # arrows of light the way it runs
        n = max(2, int(L / 1.5))
        for i in range(n):
            c = a + d * (L * (i + 0.5) / n) + o + s * k * 0.245 - UP * 0.26
            col = AMBER if speed > 0.1 else (0.06, 0.05, 0.05)
            for j in (-1, 1):
                t = c - d * 0.07 + UP * 0.055 * j
                G = A.frame(norm(d * 0.16 - UP * 0.11 * j))
                glow(A, t, V(0.02, 0.022, 0.1), col, 1.8 if speed > 0.1 else 1.0, G)
    rubber(A, a, b, w - 0.68, speed)
    # the bed and its cross members
    A.cbox("cast", mid - UP * 0.5, V(hw - 0.3, 0.16, L / 2 - 0.4), 0.06, B=F, sub=2.0)
    for e, q in ((a, 1), (b, -1)):
        c = e + d * q * 0.34 - UP * 0.3
        A.cyl("steel", c - s * (hw - 0.36), c + s * (hw - 0.36), 0.27, n=12, sub=2.0)
    # its motor, slung under one side
    c = mid - UP * 0.86 + s * (hw - 0.5)
    A.cyl("hull_orange", c - d * 0.5, c + d * 0.5, 0.3, n=12, ch=0.07)
    A.cbox("cast", c + UP * 0.3, V(0.2, 0.16, 0.3), 0.05, B=F)
    # ---- the pylon down to the pit, a yoke under the bed
    A.cbox("hull_slate", mid - UP * 0.86, V(hw - 0.1, 0.22, 0.42), 0.12, B=F)
    pylon(A, V(mid[0], 0, mid[2]), PIT, a[1] - 1.0, 0.62, 0.4, "hull_slate", 8)
    yy = a[1] - 2.2
    A.ring("glow", V(mid[0], yy, mid[2]), np.stack([V(1, 0, 0), V(0, 0, -1), UP], 1), 0.62, 0.06, 16, 6, col=tuple(1.5 * v for v in (ROSE if speed < 0.1 else AMBER)))
    # a lamp over it, off the far side
    A.light("point", mid - UP * 1.6, AMBER if speed > 0.1 else ROSE, 22.0, size=0.3)


def landing(A, x0, x1, z0, z1, y, edges, pylons, rails=()):
    """edges: {"n": colour or None ...}: which sides are open edges and the colour of their lamps ("n" = -z)."""
    floor(A, "floor_plate", x0, x1, z0, z1, y)
    under(A, "wall_upper", x0, x1, z0, z1, y - 0.8)
    sides = {"n": ((x0, z0), (x1, z0), (0, -1)), "s": ((x1, z1), (x0, z1), (0, 1)), "w": ((x0, z1), (x0, z0), (-1, 0)), "e": ((x1, z0), (x1, z1), (1, 0))}
    for k, col in edges.items():
        p, q, o = sides[k]
        nosing(A, p, q, o, y, 0.95, True, col)
    for (px, pz) in pylons:
        pylon(A, V(px, 0, pz), PIT, y - 0.8, 0.8, 0.55, "hull_slate", 8)
    for (p, q) in rails:
        rail(A, p, q)


def chute(A, at, n, w=3.0, h=2.4, col=ROSE):
    """A parcel chute in a wall: a hooded mouth, a lit throat, a strip curtain, a short slide."""
    F = face(n)
    at = np.asarray(at, np.float64)
    A.cbox("hull_orange", at + F @ V(0, h / 2, 0.45), V(w / 2 + 0.35, h / 2 + 0.35, 0.45), 0.2, B=F, skip="z", sub=1.5)
    glow(A, at + F @ V(0, h / 2, 0.92), V(w / 2 - 0.1, h / 2 - 0.12, 0.01), col, 0.16, F)
    k = int(w / 0.34)
    for i in range(k):
        x = -w / 2 + w * (i + 0.5) / k
        A.cbox("rubber", at + F @ V(x, h / 2 + 0.06, 0.96), V(w / k * 0.42, h / 2 - 0.2, 0.012), 0.0, B=F)
    A.cbox("trim", at + F @ V(0, h + 0.1, 0.94), V(w / 2 + 0.2, 0.12, 0.05), 0.03, B=F, strip=HAZARD)
    A.quad("steel", at + F @ V(-w / 2, 0.1, 0.9), at + F @ V(w / 2, 0.1, 0.9), at + F @ V(w / 2, -1.3, 2.6), at + F @ V(-w / 2, -1.3, 2.6)) if False else None
    a, b, c, d = at + F @ V(-w / 2, -1.3, 2.6), at + F @ V(w / 2, -1.3, 2.6), at + F @ V(w / 2, 0.1, 0.9), at + F @ V(-w / 2, 0.1, 0.9)
    A.quad("steel", a, b, c, d)
    A.quad("cast", b - UP * 0.12, a - UP * 0.12, d - UP * 0.12, c - UP * 0.12)
    for s in (-1, 1):
        A.prism("hull_yellow", [(0.4, 0.5), (0.4, -0.5), (2.7, -1.9), (2.7, -0.9)], at + F @ V(s * (w / 2 + 0.1) - 0.1, 0.1, 0), np.stack([F[:, 2], UP, F[:, 0]], 1), 0.2)
    A.light("rect", at + F @ V(0, h / 2, 1.2), col, 46.0, tuple(F[:, 2]), w, h)


def wallset(A, side, at, a0, a1, opens):
    """A wall of the hall with rectangular openings [(b0, b1, y0, y1)]."""
    cuts = sorted({a0, a1, *[o[0] for o in opens], *[o[1] for o in opens]})
    for p, q in zip(cuts[:-1], cuts[1:]):
        ys = [(PIT, CEIL)]
        for (b0, b1, y0, y1) in opens:
            if p >= b0 - 1e-6 and q <= b1 + 1e-6:
                ys = [(PIT, y0), (y1, CEIL)]
        bands = []
        for (y0, y1) in ys:
            for (b0, b1, m) in ((PIT, 6.2, "wall_upper"), (6.2, 21.4, "wall_violet"), (21.4, CEIL, "wall_upper")):
                lo, hi = max(y0, b0), min(y1, b1)
                if hi > lo:
                    bands.append((lo, hi, m, 6.2 if m == "wall_violet" else 22.2))
        wall(A, side, at, p, q, bands)


def board(A, nm, at, n):
    from art_roof import board as b
    b(A, nm, at, n)


def build(A, layout):
    A.zone = "parcel"
    P = [p for p in layout["pieces"] if p["zone"] == "parcel"]
    # ---- the hall
    wallset(A, "x+", X0, Z0, Z1, [(23.0, 29.0, 12.0, 18.0)])
    wallset(A, "x-", X1, Z0, Z1, [(15.0, 21.0, 8.5, 14.5)])
    wallset(A, "z+", Z0, X0, X1, [])
    wallset(A, "z-", Z1, X0, X1, [])
    for (xa, xb) in ((28.0, 37.0), (39.0, 48.0), (50.0, 57.0), (59.0, 67.0), (69.0, 78.0)):
        under(A, "wall_violet", xa, xb, Z0, Z1, CEIL)
    for (xa, xb) in ((37.0, 39.0), (48.0, 50.0), (57.0, 59.0), (67.0, 69.0)):
        for s in (-1, 1):
            x = xa if s < 0 else xb
            A.box("cast", x - 0.12, x + 0.12, CEIL - 0.3, CEIL + 0.4, Z0, Z1, 0.04, sub=2.5)
        A.quad("glow", V(xa, CEIL + 0.22, Z0), V(xb, CEIL + 0.22, Z0), V(xb, CEIL + 0.22, Z1), V(xa, CEIL + 0.22, Z1), uvs=[(0, 0)] * 4, kind="glow", sub=99, col=(0.03, 0.02, 0.07))
        A.light("rect", V((xa + xb) / 2, CEIL - 0.1, 7.0), (0.40, 0.34, 0.95), 320.0, (0, -1, 0), 44.0, 1.6)
    for z in (-11.0, -2.0, 7.0, 16.0, 25.0):
        girder(A, V(X0, CEIL - 0.02, z), V(X1, CEIL - 0.02, z), 0.9, 1.6, "hull_slate")
    # ---- two belts of trim round the hall, and a band of plain sheet low down, so the walls are not one pattern
    for (y, st, m) in ((6.2, MUSTARD, 0.5), (21.4, BOLTS, 0.45)):
        for (p0, p1) in ((V(X0 + 0.1, y, Z0), V(X0 + 0.1, y, Z1)), (V(X1 - 0.1, y, Z0), V(X1 - 0.1, y, Z1)), (V(X0, y, Z0 + 0.1), V(X1, y, Z0 + 0.1)), (V(X0, y, Z1 - 0.1), V(X1, y, Z1 - 0.1))):
            A.bar("trim", p0, p1, 0.5, m, 0.1, strip=st, sub=2.0)
    # ---- columns, neon, pipes
    for z in (-11.0, -2.0, 7.0, 16.0):
        pilaster(A, X0, z, PIT, CEIL - 1.6, (1, 0), 1.2, 0.6, "hull_slate")
        for y in (4.0, 17.0, 23.0):
            wall_tube(A, V(X0 + 0.66, y, z), (1, 0, 0), 2.4, LILAC if y > 10 else ROSE, 50.0)
    for z in (-11.0, -2.0, 7.0, 25.0):
        pilaster(A, X1, z, PIT, CEIL - 1.6, (-1, 0), 1.2, 0.6, "hull_slate")
        for y in (4.0, 21.0):
            wall_tube(A, V(X1 - 0.66, y, z), (-1, 0, 0), 2.4, LILAC if y > 10 else ROSE, 50.0)
    for x in (37.0, 46.0, 55.0, 64.0, 73.0):
        pilaster(A, x, Z0, PIT, CEIL - 0.6, (0, 1), 1.2, 0.6, "hull_slate")
        pilaster(A, x, Z1, PIT, CEIL - 0.6, (0, -1), 1.2, 0.6, "hull_slate")
        for y in (4.0, 18.5):
            wall_tube(A, V(x, y, Z0 + 0.66), (0, 0, 1), 2.4, LILAC if y > 10 else ROSE, 50.0)
            wall_tube(A, V(x, y + (3.0 if y > 10 else 0.0), Z1 - 0.66), (0, 0, -1), 2.4, LILAC if y > 10 else ROSE, 50.0)
    for (x, z) in ((X0, Z0), (X1, Z0), (X0, Z1), (X1, Z1)):
        A.box("cast", x - 1.0, x + 1.0, PIT, CEIL, z - 1.0, z + 1.0, 0.3, skip="yY", sub=2.4)
    for (y, r, m) in ((27.0, 0.3, "hull_orange"), (27.8, 0.18, "hull_teal")):
        A.pipe(m, [V(X0 + 0.9, y, Z0 + 0.9), V(X1 - 0.9, y, Z0 + 0.9), V(X1 - 0.9, y, Z1 - 0.9), V(X0 + 0.9, y, Z1 - 0.9), V(X0 + 0.9, y, Z0 + 0.9)], r, 10, sub=2.2)
    A.cyl("hull_slate", V(X0, 24.6, Z0 + 1.8), V(X1, 24.6, Z0 + 1.8), 0.9, n=14, caps=(False, False), sub=1.8)
    for k in range(13):
        x = X0 + 2.0 + 3.8 * k
        A.cyl("cast", V(x, 24.6, Z0 + 1.8), V(x + 0.3, 24.6, Z0 + 1.8), 1.0, n=14, ch=0.06)
    # ---- the pit: return belts running under everything, lit from below in rose
    A.sub = 3.0
    floor(A, "cast", X0, X1, Z0, Z1, PIT, lm=False)
    A.sub = 1.25
    for z in (-12.0, -4.5, 3.0, 10.5, 18.0, 25.5):
        for s in (-1, 1):
            A.box("hull_yellow", X0 + 1.0, X1 - 1.0, PIT, PIT + 0.9, z + s * 1.7 - 0.16, z + s * 1.7 + 0.16, 0.1, skip="y", sub=2.5)
        A.box("rubber", X0 + 1.0, X1 - 1.0, PIT, PIT + 0.6, z - 1.5, z + 1.5, 0.0, skip="y", sub=3.0)
        for k in range(5):
            x = X0 + 5.0 + 10.0 * k + (z * 1.7 % 4.0)
            A.light("point", V(x, PIT + 2.0, z + 3.6), ROSE, 60.0, size=0.5)
            A.box("cast", x - 0.4, x + 0.4, PIT, PIT + 0.4, z + 3.2, z + 4.0, 0.08, skip="y")
            glow(A, V(x, PIT + 0.42, z + 3.6), V(0.28, 0.03, 0.28), ROSE, 1.6)
    # ---- belts
    for p in P:
        if p["kind"] == "belt":
            belt(A, p)
    # ---- landings (edge lamps: cyan where you leave, rose where you arrive)
    landing(A, X0, 36.0, 22.0, Z1, 12.0, {"n": CYAN, "e": ROSE}, [(34.4, 24.0)], [(V(34.2, 12.0, 22.1), V(35.9, 12.0, 22.1)), (V(35.9, 12.0, 22.1), V(35.9, 12.0, 29.0)), (V(28.4, 12.0, 22.1), V(29.8, 12.0, 22.1))])
    landing(A, X0, 37.0, Z0, -4.8, 12.0, {"s": ROSE, "e": CYAN}, [(34.6, -7.0), (34.6, -13.4)], [(V(34.2, 12.0, -4.9), V(36.9, 12.0, -4.9)), (V(36.9, 12.0, -4.9), V(36.9, 12.0, -7.8)), (V(36.9, 12.0, -12.2), V(36.9, 12.0, -15.4)), (V(28.4, 12.0, -4.9), V(29.8, 12.0, -4.9))])
    landing(A, 64.6, X1, Z0, -5.0, 12.0, {"w": ROSE, "s": CYAN}, [(67.4, -13.4), (67.4, -7.4), (74.5, -7.4)], [(V(64.7, 12.0, -12.2), V(64.7, 12.0, -15.4)), (V(64.7, 12.0, -7.8), V(64.7, 12.0, -5.1)), (V(64.7, 12.0, -5.1), V(69.8, 12.0, -5.1)), (V(74.2, 12.0, -5.1), V(77.4, 12.0, -5.1))])
    landing(A, 66.0, X1, 15.4, Z1, 17.4, {"n": ROSE, "w": CYAN}, [(68.4, 27.0), (75.0, 27.0), (68.4, 24.6)], [(V(66.1, 17.4, 15.5), V(69.8, 17.4, 15.5)), (V(74.2, 17.4, 15.5), V(77.4, 17.4, 15.5)), (V(66.1, 17.4, 15.5), V(66.1, 17.4, 22.2)), (V(66.1, 17.4, 26.8), V(66.1, 17.4, 29.4))])
    landing(A, 37.6, 43.2, 15.6, 28.0, 16.8, {"n": None, "s": None, "w": None, "e": CYAN}, [(40.4, 24.5), (40.4, 18.5)], [(V(37.7, 16.8, 15.7), V(43.1, 16.8, 15.7)), (V(37.7, 16.8, 15.7), V(37.7, 16.8, 27.9)), (V(37.7, 16.8, 27.9), V(43.1, 16.8, 27.9)), (V(43.1, 16.8, 20.6), V(43.1, 16.8, 22.4))])
    landing(A, 70.6, X1, 13.0, 23.0, 8.5, {"w": ROSE, "n": None, "s": None}, [(73.4, 15.0), (73.4, 21.0)], [(V(70.7, 8.5, 13.1), V(77.6, 8.5, 13.1)), (V(70.7, 8.5, 22.9), V(77.6, 8.5, 22.9)), (V(70.7, 8.5, 13.1), V(70.7, 8.5, 15.6)), (V(70.7, 8.5, 20.4), V(70.7, 8.5, 22.9))])
    # the stray shelf: an arm out from the drum's collar
    floor(A, "floor_plate", 48.5, 52.5, -3.8, -1.2, 14.0, lm=False)
    for (p, q, o) in (((48.5, -3.8), (52.5, -3.8), (0, -1)), ((52.5, -1.2), (48.5, -1.2), (0, 1)), ((48.5, -1.2), (48.5, -3.8), (-1, 0)), ((52.5, -3.8), (52.5, -1.2), (1, 0))):
        nosing(A, p, q, o, 14.0, 0.6, True, None)
    A.bar("hull_yellow", V(50.5, 13.2, -2.4), V(52.0, 9.0, 1.2), 0.5, 0.5, 0.1)
    A.bar("hull_yellow", V(50.5, 13.4, -2.4), V(52.4, 13.4, 0.4), 0.5, 0.5, 0.1)
    # ---- the drum's bearings: a plinth in the pit, a collar, a crown under the roof
    F = np.stack([V(1, 0, 0), V(0, 0, -1), UP], 1)
    A.lathe("hull_slate", V(DRUM[0], PIT, DRUM[1]), F, [(8.6, 0.0), (8.6, 0.6), (8.0, 1.0), (7.6, 1.9), (7.0, 2.0)], 28, [0, 1, 0, 0], sub=1.8)
    A.lathe("trim", V(DRUM[0], PIT + 0.1, DRUM[1]), F, [(8.64, 0.0), (8.64, 0.44)], 28, sub=2)
    A.lathe("hull_yellow", V(DRUM[0], 23.6, DRUM[1]), F, [(6.2, 0.0), (7.5, 0.3), (7.5, 1.1), (6.4, 1.5), (3.0, 2.4), (1.4, 3.0), (1.4, 6.4)], 28, [1, 0, 1, 0, 0, 0], sub=1.8)
    A.cyl("cast", V(DRUM[0], 28.2, DRUM[1]), V(DRUM[0], 29.0, DRUM[1]), 1.9, n=20, ch=0.15)
    for k in range(6):
        a = math.tau * k / 6
        A.bar("hull_yellow", V(DRUM[0] + 1.6 * math.cos(a), 28.4, DRUM[1] + 1.6 * math.sin(a)), V(DRUM[0] + 5.6 * math.cos(a), 25.0, DRUM[1] + 5.6 * math.sin(a)), 0.4, 0.4, 0.08)
        A.light("spot", V(DRUM[0] + 9.0 * math.cos(a), PIT + 1.4, DRUM[1] + 9.0 * math.sin(a)), ROSE, 900.0, (-0.22 * math.cos(a), 1.0, -0.22 * math.sin(a)), 0.4, spot=70)
        A.box("cast", DRUM[0] + 9.0 * math.cos(a) - 0.4, DRUM[0] + 9.0 * math.cos(a) + 0.4, PIT, PIT + 0.9, DRUM[1] + 9.0 * math.sin(a) - 0.4, DRUM[1] + 9.0 * math.sin(a) + 0.4, 0.1, skip="y")
        glow(A, V(DRUM[0] + 9.0 * math.cos(a), PIT + 0.94, DRUM[1] + 9.0 * math.sin(a)), V(0.3, 0.03, 0.3), ROSE, 2.0)
    # ---- chutes
    for (at, n, col) in ((V(X0, 18.6, -8.0 + 0.0), (1, 0), ROSE), (V(X0, 19.0, 3.0), (1, 0), LILAC), (V(41.0, 18.0, Z0), (0, 1), ROSE), (V(60.0, 19.2, Z0), (0, 1), ROSE), (V(X1, 9.6, -1.6 + 4.2), (-1, 0), ROSE), (V(X1, 22.6, 3.0), (-1, 0), LILAC),
                         (V(60.0, 8.8, Z1), (0, -1), ROSE), (V(51.0, 8.2, Z1), (0, -1), LILAC)):
        chute(A, at, n, col=col)
    # ---- the back of Dispatch's upstairs security bay, standing out of the wall over the first belts
    A.box("hull_slate", X0 - 0.2, 32.6, 17.3, 23.0, 7.2, 12.8, 0.2, skip="x", sub=1.4)
    A.box("trim", X0, 32.7, 17.5, 17.9, 7.1, 12.9, 0.05, strip=HAZARD, sub=1.6)
    for z in (7.7, 10.0, 12.3):
        A.box("cast", X0, 32.82, 17.16, 23.1, z - 0.2, z + 0.2, 0.08, skip="x", sub=1.6)
        A.prism("cast", [(0.0, 0.0), (3.6, 0.0), (0.0, -2.2)], V(X0, 17.2, z - 0.16), np.stack([V(1, 0, 0), UP, V(0, 0, 1)], 1), 0.32)
        for y in (18.6, 20.4, 22.2):
            bolt(A, V(32.83, y, z), V(1, 0, 0), 0.07)
    A.box("hull_orange", 29.4, 31.4, 23.0, 24.0, 8.4, 11.6, 0.14, skip="y")
    A.cyl("hull_teal", V(30.4, 23.4, 12.6), V(30.4, 26.8, 12.6), 0.3, n=10)
    dec(A, "sec1", V(32.64, 21.5, 11.15), face((1, 0)), 0.5, kind="sign", col=(1.3, 1.3, 1.3), lift=0.02)
    for z in (8.85, 11.15):
        glow(A, V(32.63, 19.2, z), V(0.03, 0.5, 0.12), RED, 1.6)
    A.light("rect", V(33.2, 19.4, 10.0), RED, 26.0, (1, 0, 0), 3.0, 1.0)
    # ---- the tubes the parcels drop out of, over the near ends of the two fast belts
    for x in (61.6, 51.2):
        F = np.stack([V(1, 0, 0), V(0, 0, -1), UP], 1)
        A.lathe("hull_cream", V(x, 21.6, 24.5), F, [(1.2, 0.0), (1.2, 8.4)], 16, sub=1.6)
        A.lathe("hull_orange", V(x, 21.4, 24.5), F, [(1.1, 0.0), (1.42, 0.12), (1.42, 0.7), (1.2, 0.9)], 16, [1, 0, 1])
        A.lathe("trim", V(x, 21.6, 24.5), F, [(1.44, 0.0), (1.44, 0.4)], 16, sub=9)
        A.cyl("glow", V(x, 21.46, 24.5), V(x, 21.44, 24.5), 1.1, n=16, caps=(False, True), sub=9, col=(0.02, 0.012, 0.016))
        for k in range(8):
            a = math.tau * k / 8
            glow(A, V(x + 1.3 * math.cos(a), 21.42, 24.5 + 1.3 * math.sin(a)), V(0.06, 0.03, 0.06), AMBER, 2.0)
        A.light("disk", V(x, 21.2, 24.5), AMBER, 60.0, (0, -1, 0), 1.6)
    # ---- adverts and stencils
    for (nm, at, n) in (("ad2", V(50.6, 20.6, Z0 + 0.5), (0, 1)), ("ad1", V(X1 - 0.5, 24.0 - 1.6, 11.5), (-1, 0)), ("ad3", V(50.5, 24.4, Z1 - 0.5), (0, -1)), ("ad1", V(X0 + 0.5, 23.4, 17.6), (1, 0))):
        F2 = face(n)
        A.cbox("cast", at - F2[:, 2] * 0.2, V(3.5, 2.4, 0.26), 0.12, B=F2)
        dec(A, nm, at, F2, 4.2, "posters", kind="sign", col=(1.25, 1.2, 1.3), lift=0.08)
        A.light("rect", at + F2[:, 2] * 0.6, {"ad1": (1.0, 0.25, 0.3), "ad2": (0.5, 0.35, 1.0), "ad3": (0.2, 0.8, 0.8)}[nm], 90.0, tuple(F2[:, 2]), 4.0, 6.0)
    dec(A, "parcel", V(50.5, 14.4, Z0 + 0.03), face((0, 1)), 1.7)
    dec(A, "num2", V(32.6, 16.6, Z0 + 0.03), face((0, 1)), 4.4)
    dec(A, "parcel", V(X0 + 0.03, 8.2, 7.0 - 12.0), face((1, 0)), 1.5)
    # ---- light: big bays over the course
    for (x, z, y, pw) in ((32.0, 26.0, 20.0, 520), (33.6, 15.0, 20.0, 440), (32.0, 2.0, 20.0, 420), (33.0, -10.0, 20.0, 520), (44.0, -10.0, 20.5, 420), (55.0, -10.0, 20.5, 420), (71.0, -10.0, 20.0, 560), (72.0, 0.0, 22.5, 460), (72.0, 10.0, 24.0, 420),
                          (72.0, 23.0, 25.0, 560), (59.0, 24.5, 25.0, 460), (49.0, 24.5, 25.0, 460), (40.4, 21.0, 24.6, 520), (50.0, 18.5, 22.0, 380), (60.0, 18.0, 21.0, 420), (68.0, 18.0, 16.0, 120)):
        if y < 17:
            A.light("disk", V(x, y, z), WHITE, pw, (0, -1, 0), 0.8)
            continue
        bay_lamp(A, V(x, y, z), CEIL - 0.4, (0.86, 0.89, 1.0), pw)
    for (x, z) in ((73.4, 15.6), (73.4, 20.4)):
        strip_lamp(A, V(x, 16.4, z), V(1, 0, 0), 3.0, WHITE, 120.0)
    # ---- in from Dispatch
    shutter_frame(A, V(X0, 12.0, 26.0), (1, 0, 0), 6.0, 6.0, big=True)
    dec(A, "to_dispatch", V(X0 + 0.95, 19.2, 26.0), face((1, 0)), 0.9, kind="sign", col=(1.4, 1.4, 1.4), lift=0.03)
    # ---- Sorting's door
    shutter_frame(A, V(X1, 8.5, 18.0), (-1, 0, 0), 6.0, 6.0, big=True)
    A.box("cast", X1 - 1.02, X1 - 0.6, 15.2, 16.5, 15.2, 20.8, 0.1)
    dec(A, "to_sorting", V(X1 - 1.06, 15.85, 18.0), face((-1, 0)), 1.1, kind="sign", col=(2.2, 2.2, 2.2), lift=0.02)
    dec(A, "num2", V(X1 - 0.02, 11.4, 23.6 - 0.0), face((-1, 0)), 0.0 + 2.0) if False else None
    for s in (-1, 1):
        for k in range(5):
            glow(A, V(X1 - 0.64, 9.7 + 0.9 * k, 18.0 + s * 3.75), V(0.03, 0.2, 0.1), GREEN, 1.8)
    A.light("rect", V(X1 - 1.2, 11.6, 18.0), GREEN, 120.0, (-1, 0, 0), 4.5, 5.0)
    # ---- the line
    line_path(A, [V(28.0, 12.0, 26.0), V(30.6, 12.0, 25.6), V(32.0, 12.0, 24.2), V(32.0, 12.0, 22.2)])
    line_path(A, [V(32.0, 12.0, -5.0), V(32.0, 12.0, -8.4), V(33.6, 12.0, -10.0), V(36.8, 12.0, -10.0)])
    line_path(A, [V(64.8, 12.0, -10.0), V(70.4, 12.0, -10.0), V(72.0, 12.0, -8.4), V(72.0, 12.0, -5.2)])
    line_path(A, [V(72.0, 17.4, 15.6), V(72.0, 17.4, 22.6), V(70.0, 17.4, 24.5), V(66.2, 17.4, 24.5)])
    line_path(A, [V(43.0, 16.8, 24.5), V(41.6, 16.8, 24.5), V(40.4, 16.8, 23.2), V(40.4, 16.8, 19.8), V(41.6, 16.8, 18.5), V(43.0, 16.8, 18.5)])
    line_path(A, [V(70.8, 8.5, 18.0), V(78.0, 8.5, 18.0)])
    for (x, z, y, s, n) in ((31, 24, 12, 2.0, "stain"), (34, -12, 12, 2.4, "stain2"), (70, -13, 12, 2.6, "stain"), (74, 20, 17.4, 2.4, "stain2"), (40, 21, 16.8, 1.8, "stain"), (74, 19, 8.5, 2.0, "stain2")):
        dec(A, n, V(x, y + 0.008, z), flat(x), s)
    # spares on the landings
    # alarm light: none here
