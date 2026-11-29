# FOINT WAREHOUSE slice: the MACHINE HALL's static art (levels/fwh/fwh_machine.gd): a deep blue hall over a furnace pit, the landings on their pylons, the pistons' housings, the gear's bearing, the frames the
# driven wheels run in, the presses' frames over their belt, boilers and ducts. What moves (pistons, gear, rods, wheels, flywheels, press heads) is the game's (art_dyn2.py).
import math
import numpy as np
from bkit import *
from parts import *
from parts2 import *
from art_parcel import belt as course_belt, chute
from art_dispatch import curtain

X0, X1, Z0, Z1, PIT, CEIL = 146.0, 210.0, 0.0, 62.0, -26.0, 22.0
TOP, LOW = 3.0, -4.2
GEAR = V(187.0, -1.4, 10.0)
FIRE = (1.0, 0.34, 0.10)
COLD = (0.60, 0.70, 1.0)
PRESSES = (174.0, 167.0, 160.0)
XF = np.stack([V(0, 0, 1), UP, V(-1, 0, 0)], 1)


def landing(A, x0, x1, z0, z1, y, edges, pylons, rails=(), mat="floor_plate"):
    floor(A, mat, x0, x1, z0, z1, y)
    under(A, "wall_upper", x0, x1, z0, z1, y - 0.8)
    sides = {"n": ((x0, z0), (x1, z0), (0, -1)), "s": ((x1, z1), (x0, z1), (0, 1)), "w": ((x0, z1), (x0, z0), (-1, 0)), "e": ((x1, z0), (x1, z1), (1, 0))}
    for k, col in edges.items():
        p, q, o = sides[k]
        nosing(A, p, q, o, y, 0.95, True, col)
    for (px, pz) in pylons:
        pylon(A, V(px, 0, pz), PIT, y - 0.8, 1.0, 0.62, "hull_slate", 8)
    for (p, q) in rails:
        rail(A, p, q)


def wallset(A, side, at, a0, a1, opens):
    cuts = sorted({a0, a1, *[o[0] for o in opens], *[o[1] for o in opens]})
    for p, q in zip(cuts[:-1], cuts[1:]):
        ys = [(PIT, CEIL)]
        for (b0, b1, y0, y1) in opens:
            if p >= b0 - 1e-6 and q <= b1 + 1e-6:
                ys = [(PIT, y0), (y1, CEIL)]
        bands = []
        for (y0, y1) in ys:
            for (b0, b1, m, anc) in ((PIT, -10.0, "wall_upper", -10.0), (-10.0, 12.0, "wall_blue", 12.0), (12.0, CEIL, "wall_upper", 16.0)):
                lo, hi = max(y0, b0), min(y1, b1)
                if hi > lo:
                    bands.append((lo, hi, m, anc))
        wall(A, side, at, p, q, bands)


def boiler(A, x, z, y0, h, r, n, mat="hull_red"):
    """A standing boiler against a wall, facing n: riveted straps, a firebox door, a stack to the roof."""
    c = V(x, y0, z)
    A.lathe("cast", c, UPF, [(r * 1.16, 0.0), (r * 1.16, 0.8), (r, 1.2)], 20, [1, 0], sub=1.8)
    A.lathe(mat, c, UPF, [(r, 1.0), (r, h - r * 0.5), (r * 0.8, h - r * 0.12), (r * 0.4, h), (0.0, h + 0.1)], 20, [0, 0, 0, 0], sub=1.8)
    for k in range(4):
        y = y0 + 2.0 + (h - r - 3.0) * k / 3
        A.lathe("cast", V(x, y, z), UPF, [(r, 0.0), (r + 0.1, 0.06), (r + 0.1, 0.5), (r, 0.56)], 20, [1, 0, 1], sub=9)
    A.cyl("hull_slate", V(x, y0 + h, z), V(x, CEIL, z), r * 0.34, n=12, caps=(False, False), sub=2.0)
    f = V(n[0], 0, n[1])
    F = np.stack([np.cross(UP, f), UP, f], 1)
    d = c + f * r * 0.98 + UP * 2.6
    A.cbox("cast", d, V(0.9, 0.9, 0.2), 0.16, B=F)
    for k in range(4):
        glow(A, d + F @ V(0, -0.5 + 0.34 * k, 0.2), V(0.6, 0.07, 0.02), FIRE, 1.6, F)
    A.light("rect", d + f * 0.7, FIRE, 60.0, tuple(f), 1.2, 1.2)
    # a gauge
    g = c + f * r * 0.99 + UP * (h * 0.62)
    A.lathe("hull_cream", g, np.stack([F[:, 0], F[:, 1], f], 1), [(0.46, 0.0), (0.5, 0.12), (0.4, 0.16), (0.0, 0.16)], 16, [1, 0, 0], sub=9)


def piston_house(A, x, y, z):
    """The cylinder a piston's ram comes out of, from the pit to a gland under its travel."""
    top = y - 3.4
    A.cyl("cast", V(x, PIT, z), V(x, PIT + 1.4, z), 2.2, 1.9, n=16, ch=0.2, caps=(False, True))
    A.cyl("hull_red", V(x, PIT + 1.4, z), V(x, top - 0.8, z), 1.3, n=16, caps=(False, False), sub=2.0)
    for k in range(4):
        yy = PIT + 4.0 + (top - PIT - 6.0) * k / 3
        A.cyl("cast", V(x, yy, z), V(x, yy + 0.5, z), 1.46, n=16, ch=0.08)
    A.cyl("cast", V(x, top - 0.9, z), V(x, top, z), 1.6, 1.3, n=16, ch=0.12)
    A.cyl("steel", V(x, top, z), V(x, top + 0.16, z), 0.86, n=16, ch=0.04)
    for k in range(8):
        a = math.tau * k / 8
        bolt(A, V(x + 1.3 * math.cos(a), top - 0.02, z + 1.3 * math.sin(a)), UP, 0.1)
    A.light("point", V(x + 2.4, top + 0.4, z), FIRE, 24.0, size=0.4)


def press_frame(A, x):
    """A press's frame over the belt: two massive legs, a crosshead, the cylinder on top."""
    for s in (-1, 1):
        z = 50.0 + s * 3.4
        A.box("hull_red", x - 1.2, x + 1.2, LOW - 1.2, LOW + 7.8, z - 0.9, z + 0.9, 0.24, skip="yY", sub=1.5)
        A.box("cast", x - 1.5, x + 1.5, LOW - 2.2, LOW + 0.5, z - 1.1, z + 1.1, 0.24, sub=1.5)
        A.box("trim", x - 1.24, x + 1.24, LOW + 0.8, LOW + 1.8, z - 0.94, z + 0.94, 0.04, strip=HAZARD, sub=1.5)
        # the slide's steel ways
        A.box("steel", x - 0.9, x + 0.9, LOW + 0.6, LOW + 7.2, z - s * 0.96 - 0.08, z - s * 0.96 + 0.08, 0.02, sub=1.5)
        for k in range(3):
            bolt(A, V(x + 1.2, LOW + 2.8 + 1.6 * k, z), V(1, 0, 0), 0.16)
            bolt(A, V(x - 1.2, LOW + 2.8 + 1.6 * k, z), V(-1, 0, 0), 0.16)
        pylon(A, V(x, 0, z), PIT, LOW - 2.0, 1.2, 1.0, "hull_slate", 8)
    A.box("hull_red", x - 1.5, x + 1.5, LOW + 7.4, LOW + 9.6, 45.2, 54.8, 0.4, sub=1.5)
    A.box("trim", x - 1.54, x + 1.54, LOW + 7.6, LOW + 8.0, 45.4, 54.6, 0.04, strip=BOLTS, sub=1.5)
    A.cyl("cast", V(x, LOW + 9.4, 50.0), V(x, LOW + 10.2, 50.0), 1.5, n=18, ch=0.12)
    A.cyl("hull_slate", V(x, LOW + 10.0, 50.0), V(x, LOW + 14.0, 50.0), 1.15, n=18, ch=0.14, sub=1.6)
    A.cyl("cast", V(x, LOW + 14.0, 50.0), V(x, LOW + 14.4, 50.0), 1.3, n=18, ch=0.1)
    for s in (-1, 1):
        A.pipe("hull_orange", [V(x, LOW + 13.2, 50.0 + s * 1.1), V(x, LOW + 13.2, 50.0 + s * 3.0), V(x, LOW + 9.6, 50.0 + s * 3.0)], 0.2, 8)
    A.box("cast", x - 1.6, x - 1.3, LOW + 6.5, LOW + 7.5, 48.8, 51.2, 0.06)
    A.box("cast", x + 1.3, x + 1.6, LOW + 6.5, LOW + 7.5, 48.8, 51.2, 0.06)


def wheel_frame(A, x, z0, z1, y):
    """The plate frame a pair of driven wheels run in, outside them."""
    for s in (-1, 1):
        xx = x + s * 3.5
        A.box("hull_slate", xx - 0.24, xx + 0.24, y - 3.4, y - 1.6, z0, z1, 0.14, sub=1.8)
        A.box("trim", xx + s * 0.26 - 0.02, xx + s * 0.26 + 0.02, y - 2.9, y - 2.3, z0 + 0.3, z1 - 0.3, 0.0, strip=BOLTS, sub=2.0)
        for z in ((z0 + z1) / 2 - 2.9, (z0 + z1) / 2 + 2.9):
            A.box("cast", xx - 0.4, xx + 0.4, y - 1.5, y + 0.5, z - 0.7, z + 0.7, 0.18)
            A.cyl("steel", V(x + s * 2.6, y - 0.45, z), V(xx + s * 0.5, y - 0.45, z), 0.36, n=12)
            A.cyl("cast", V(xx + s * 0.3, y - 0.45, z), V(xx + s * 0.6, y - 0.45, z), 0.6, n=14, ch=0.06)
            pylon(A, V(xx, 0, z), PIT, y - 3.2, 0.8, 0.5, "hull_slate", 8)


def build(A, layout):
    A.zone = "machine"
    P = [p for p in layout["pieces"] if p["zone"] == "machine"]
    # ---- the hall
    wallset(A, "x+", X0, Z0, Z1, [(31.0, 37.0, TOP, TOP + 6.0)])
    wallset(A, "x-", X1, Z0, Z1, [])
    wallset(A, "z+", Z0, X0, X1, [])
    wallset(A, "z-", Z1, X0, X1, [(147.0, 153.0, LOW, LOW + 6.0)])
    under(A, "wall_upper", X0, X1, Z0, Z1, CEIL)
    for z in (6.0, 16.0, 26.0, 36.0, 46.0, 56.0):
        girder(A, V(X0, CEIL - 0.02, z), V(X1, CEIL - 0.02, z), 0.9, 1.6)
    for x in (156.0, 170.0, 187.0, 200.0):
        beam(A, V(x, CEIL - 0.05, Z0), V(x, CEIL - 0.05, Z1), 0.4, 0.6)
    for (y, st, h) in ((-10.0, HAZARD, 0.5), (12.0, BOLTS, 0.5)):
        for (p0, p1) in ((V(X0 + 0.1, y, Z0), V(X0 + 0.1, y, Z1)), (V(X1 - 0.1, y, Z0), V(X1 - 0.1, y, Z1)), (V(X0, y, Z0 + 0.1), V(X1, y, Z0 + 0.1)), (V(X0, y, Z1 - 0.1), V(X1, y, Z1 - 0.1))):
            A.bar("trim", p0, p1, 0.6, h, 0.1, strip=st, sub=2.2)
    # ---- columns and lamps
    for z in (6.0, 16.0, 26.0, 46.0, 56.0):
        for (x, n) in ((X0, (1, 0)), (X1, (-1, 0))):
            if x < 150 and z == 26.0:
                z = 27.0
            pilaster(A, x, z, PIT, CEIL - 1.6, n, 1.6, 0.8, "hull_slate")
            for y in (-4.0, 6.0, 15.0):
                if x < 150 and 44 < z and y < 0:
                    continue
                wall_tube(A, V(x + n[0] * 0.86, y, z), (n[0], 0, 0), 2.6, COLD if y > 0 else FIRE, 60.0)
    for x in (156.0, 178.0, 196.0):
        pilaster(A, x, Z0, PIT, CEIL - 0.6, (0, 1), 1.6, 0.8, "hull_slate")
        wall_tube(A, V(x, 6.0, 0.86), (0, 0, 1), 2.6, COLD, 60.0)
        wall_tube(A, V(x, -5.0, 0.86), (0, 0, 1), 2.6, FIRE, 60.0)
    for x in (160.0, 174.0, 190.0, 202.0):
        pilaster(A, x, Z1, PIT, CEIL - 0.6, (0, -1), 1.6, 0.8, "hull_slate")
        wall_tube(A, V(x, 6.0, Z1 - 0.86), (0, 0, -1), 2.6, COLD, 60.0)
    for (x, z) in ((X0, Z0), (X1, Z0), (X0, Z1), (X1, Z1)):
        A.box("cast", x - 1.2, x + 1.2, PIT, CEIL, z - 1.2, z + 1.2, 0.3, skip="yY", sub=2.6)
    # ---- the pit: a black floor, channels of molten metal, all the light from underneath
    A.sub = 3.0
    floor(A, "cast", X0, X1, Z0, Z1, PIT, lm=False)
    A.sub = 1.25
    for (z, w) in ((10.0, 2.2), (26.0, 3.0), (42.0, 2.2), (54.0, 2.6)):
        A.quad("glow", V(X0, PIT + 0.08, z + w), V(X1, PIT + 0.08, z + w), V(X1, PIT + 0.08, z - w), V(X0, PIT + 0.08, z - w), uvs=[(0, 0)] * 4, kind="glow", sub=2.5, col=(1.0, 0.26, 0.04))
        for s in (-1, 1):
            A.box("cast", X0, X1, PIT, PIT + 0.7, z + s * (w + 0.5) - 0.5, z + s * (w + 0.5) + 0.5, 0.2, skip="y", sub=3.0)
        for k in range(4):
            x = X0 + 8.0 + 16.0 * k
            A.light("rect", V(x, PIT + 1.0, z), FIRE, 2800.0, (0, 1, 0), 2 * w, 14.0)
    for (x0, x1, z0, z1) in ((152.0, 158.0, 16.0, 21.0), (176.0, 182.0, 31.0, 37.0), (196.0, 204.0, 16.0, 21.0), (160.0, 168.0, 31.0, 37.0)):
        A.box("hull_slate", x0, x1, PIT, PIT + 3.4, z0, z1, 0.4, skip="y", sub=2.4)
        A.box("trim", x0 - 0.04, x1 + 0.04, PIT + 1.0, PIT + 1.6, z0 - 0.04, z1 + 0.04, 0.03, strip=VENT, sub=2.4)
    # ---- 1: the leaps
    landing(A, X0, 149.4, 30.0, 38.0, TOP, {"e": CYAN, "n": None, "s": None}, [(148.0, 31.4), (148.0, 36.6)], [(V(146.2, TOP, 30.1), V(149.3, TOP, 30.1)), (V(146.2, TOP, 37.9), V(149.3, TOP, 37.9))])
    landing(A, 154.2, 162.2, 31.0, 37.0, TOP, {"w": FIRE, "e": CYAN, "n": None, "s": CYAN}, [(156.2, 34.0), (160.4, 34.0)])
    landing(A, 167.4, 172.6, 30.0, 38.0, 2.2, {"w": FIRE, "n": CYAN, "e": None, "s": None}, [(170.0, 36.0), (170.0, 32.0)], [(V(172.5, 2.2, 30.4), V(172.5, 2.2, 37.9)), (V(167.6, 2.2, 37.9), V(172.5, 2.2, 37.9))])
    # the cabin off the way: its roof is the landing
    landing(A, 157.0, 163.6, 41.6, 45.4, 3.2, {"n": FIRE, "w": None, "e": None, "s": None}, [], [(V(157.2, 3.2, 45.3), V(163.4, 3.2, 45.3))])
    A.box("hull_cream", 157.2, 163.4, -0.4, 2.4, 42.0, 45.2, 0.2, sub=1.4)
    for k in range(3):
        A.box("cast", 157.8 + 1.9 * k, 159.4 + 1.9 * k, 0.5, 1.9, 41.9, 42.1, 0.06)
        glow(A, V(158.6 + 1.9 * k, 1.2, 41.88), V(0.66, 0.5, 0.02), WARM, 0.7)
        glow(A, V(158.6 + 1.9 * k, 1.2, 45.24), V(0.66, 0.5, 0.02), WARM, 0.7)
    A.bar("hull_slate", V(160.3, -0.4, 43.6), V(160.3, -6.0, 46.4), 0.8, 0.8, 0.14)
    pylon(A, V(160.3, 0, 43.6), PIT, -0.4, 0.9, 0.6, "hull_slate", 8)
    # ---- 2: the pistons
    for p in P:
        if p["kind"] == "piston":
            piston_house(A, *p["at"])
    landing(A, 164.0, 176.4, 5.6, 12.8, -0.6, {"s": FIRE, "e": CYAN, "n": None, "w": None}, [(166.4, 8.0), (174.4, 8.0)], [(V(164.1, -0.6, 5.7), V(176.3, -0.6, 5.7)), (V(164.1, -0.6, 5.7), V(164.1, -0.6, 12.7)), (V(164.1, -0.6, 12.7), V(167.6, -0.6, 12.7)), (V(172.4, -0.6, 12.7), V(176.3, -0.6, 12.7))])
    # ---- 3: the gear's bearing
    A.lathe("cast", V(GEAR[0], PIT, GEAR[2]), UPF, [(5.0, 0.0), (5.0, 1.6), (3.6, 3.0), (2.6, 4.0)], 24, [1, 0, 0], sub=2.2)
    A.lathe("hull_slate", V(GEAR[0], PIT + 4.0, GEAR[2]), UPF, [(2.6, 0.0), (2.2, 15.0), (3.0, 16.6), (3.0, 17.2)], 20, [0, 0, 1], sub=2.2)
    for k in range(3):
        A.cyl("cast", V(GEAR[0], PIT + 6.0 + 4.0 * k, GEAR[2]), V(GEAR[0], PIT + 6.5 + 4.0 * k, GEAR[2]), 2.7, n=20, ch=0.1)
    for k in range(4):
        a = math.tau * (k + 0.5) / 4
        d = V(math.cos(a), 0, math.sin(a))
        A.bar("hull_slate", V(GEAR[0], PIT + 3.0, GEAR[2]) + d * 7.0, V(GEAR[0], PIT + 13.0, GEAR[2]) + d * 2.4, 0.9, 0.9, 0.16, sub=2.2)
    # the pinion that drives it, in its housing on the north wall
    A.box("hull_red", 184.0, 190.0, -4.2, 0.6, Z0, 1.0, 0.3, skip="z", sub=1.6)
    A.cyl("cast", V(187.0, -3.2, 0.9), V(187.0, -3.2, 1.6), 1.5, n=18, ch=0.12)
    # ---- 4: the rods' wheels' frames
    wheel_frame(A, 187.0, 20.6, 29.8, -2.6)
    wheel_frame(A, 187.0, 32.6, 41.8, -3.4)
    landing(A, 180.5, 194.0, 44.4, 56.0, LOW, {"n": FIRE, "w": None, "e": None, "s": None}, [(183.4, 53.0), (191.0, 53.0), (191.0, 47.0)], [(V(180.6, LOW, 55.9), V(193.9, LOW, 55.9)), (V(193.9, LOW, 44.5), V(193.9, LOW, 55.9)), (V(180.6, LOW, 44.5), V(184.4, LOW, 44.5)), (V(189.6, LOW, 44.5), V(193.9, LOW, 44.5)), (V(180.6, LOW, 44.5), V(180.6, LOW, 47.4)), (V(180.6, LOW, 52.6), V(180.6, LOW, 55.9))])
    # ---- 5: the press line
    for p in P:
        if p["kind"] == "belt":
            course_belt(A, p)
    for x in PRESSES:
        press_frame(A, x)
        dec(A, "caution", V(x + 1.56, LOW + 8.7, 50.0), face((1, 0)), 0.7, "decals2")
    landing(A, X0, 154.6, 46.0, Z1, LOW, {"e": FIRE, "n": None}, [(152.6, 50.0), (152.6, 58.0)], [(V(154.5, LOW, 46.1), V(154.5, LOW, 47.6)), (V(154.5, LOW, 52.4), V(154.5, LOW, 61.9)), (V(146.2, LOW, 46.1), V(154.5, LOW, 46.1))])
    # ---- what stands round it: boilers, ducts, chutes
    boiler(A, 152.0, 3.4, PIT, 30.0, 2.6, (0, 1))
    boiler(A, 160.0, 3.0, PIT, 26.0, 2.2, (0, 1), "hull_teal")
    boiler(A, 206.4, 12.0, PIT, 31.0, 2.8, (-1, 0))
    boiler(A, 206.6, 22.0, PIT, 27.0, 2.4, (-1, 0), "hull_teal")
    boiler(A, 206.4, 50.0, PIT, 29.0, 2.6, (-1, 0))
    A.cyl("hull_slate", V(X0, 17.4, Z1 - 1.8), V(X1, 17.4, Z1 - 1.8), 1.1, n=14, caps=(False, False), sub=2.0)
    for k in range(13):
        x = X0 + 3.0 + 5.0 * k
        A.cyl("cast", V(x, 17.4, Z1 - 1.8), V(x + 0.4, 17.4, Z1 - 1.8), 1.22, n=14, ch=0.06)
    for (dy, r, m) in ((0.0, 0.36, "hull_orange"), (0.9, 0.24, "hull_cream")):
        A.pipe(m, [V(X0 + 1.2, 14.0 + dy, Z1 - 1.0), V(X0 + 1.2, 14.0 + dy, Z0 + 1.2), V(X1 - 1.2, 14.0 + dy, Z0 + 1.2), V(X1 - 1.2, 14.0 + dy, Z1 - 1.0)], r, 10, sub=2.2)
    # the flywheels' bearings
    for (x, y, z, k) in ((158.0, 2.0, 18.0, 1.0), (203.0, 0.0, 34.0, 1.15)):
        for s in (-1, 1):
            A.box("cast", x + s * 2.7 * k - 0.5, x + s * 2.7 * k + 0.5, y - 1.3, y + 1.2, z - 1.0, z + 1.0, 0.24)
            A.prism("hull_slate", [(-1.0, 0.0), (1.0, 0.0), (2.4, -20.0), (-2.4, -20.0)], V(x + s * 2.7 * k - 0.4, y - 1.2, z), np.stack([V(0, 0, 1), UP, V(1, 0, 0)], 1), 0.8, sub=2.4)
    for (at, n, col) in ((V(X0, 8.0, 12.0), (1, 0), FIRE), (V(X1, 7.0, 40.0), (-1, 0), FIRE), (V(178.0 + 6.0, 8.0, Z1), (0, -1), FIRE)):
        chute(A, at, n, col=col)
    # ---- in from Sorting, out to Freight
    shutter_frame(A, V(X0, TOP, 34.0), (1, 0, 0), 6.0, 6.0, big=True)
    way_on(A, V(150.0, LOW, Z1), (0, 0, -1), "to_freight")
    # ---- the line
    line_path(A, [V(X0, TOP, 34.0), V(149.3, TOP, 34.0)])
    line_path(A, [V(154.3, TOP, 34.0), V(162.1, TOP, 34.0)])
    line_path(A, [V(167.5, 2.2, 34.0), V(168.8, 2.2, 34.0), V(170.0, 2.2, 32.8), V(170.0, 2.2, 30.1)])
    line_path(A, [V(170.0, -0.6, 12.7), V(170.0, -0.6, 10.4), V(171.2, -0.6, 9.2), V(176.3, -0.6, 9.2)])
    line_path(A, [V(187.0, LOW, 44.5), V(187.0, LOW, 48.4), V(185.4, LOW, 50.0), V(180.6, LOW, 50.0)])
    line_path(A, [V(154.5, LOW, 50.0), V(151.4, LOW, 50.0), V(150.0, LOW, 51.4), V(150.0, LOW, Z1)])
    studs(A, [V(150.0, LOW, 52.0), V(150.0, LOW, 61.0)], 3.0, 0.9, 5.0)
    # ---- posters, stencils, adverts
    dec(A, "num4", V(X0 + 0.05, 8.4, 47.6), face((1, 0)), 5.0, "decals2")
    dec(A, "machine", V(X0 + 0.05, 5.0, 55.0), face((1, 0)), 1.6, "decals2")
    dec(A, "machine", V(187.0, 10.2, Z0 + 0.05), face((0, 1)), 2.0, "decals2")
    dec(A, "num4", V(X1 - 0.05, 8.6, 30.0), face((-1, 0)), 5.0, "decals2")
    dec(A, "press_line", V(166.0, 9.4, Z1 - 0.05), face((0, -1)), 1.8, "decals2")
    advert_board(A, "ad6", V(182.0, 11.6, Z1 - 0.6), (0, -1), 4.2, (0.5, 0.6, 1.0), 100.0)
    advert_board(A, "ad5", V(X1 - 0.6, 10.6, 12.0), (-1, 0), 4.0, (0.3, 1.0, 0.5), 80.0)
    for (x, z, y, s, n) in ((149, 33, TOP, 2.2, "stain"), (170, 8, -0.6, 2.2, "stain2"), (188, 52, LOW, 2.4, "stain"), (150, 56, LOW, 2.4, "stain2")):
        dec(A, n, V(x, y + 0.008, z), flat(x), s)
    # ---- light: cold bays over the course, the fire from below
    for (x, z, y, pw) in ((148.4, 34.0, 12.0, 480), (157.6, 34.0, 12.0, 560), (170.0, 34.0, 12.0, 480), (170.0, 21.5, 11.0, 520), (170.0, 9.4, 10.0, 520), (183.0, 8.0, 9.6, 560), (190.0, 13.0, 9.6, 460), (187.0, 25.0, 8.0, 520), (187.0, 37.0, 7.6, 520),
                          (187.0, 50.0, 7.0, 560), (177.4, 50.0, 13.6, 320), (170.5, 50.0, 13.6, 320), (163.5, 50.0, 13.6, 320), (157.0, 50.0, 8.0, 420), (150.0, 54.0, 6.0, 560), (160.0, 43.6, 11.0, 320), (200.0, 34.0, 10.0, 420)):
        bay_lamp(A, V(x, y, z), CEIL - 0.4, COLD, pw)
    for (x, z, y) in ((147.6, 40.0, 9.0), (174.0, 45.6, 4.0), (167.0, 45.6, 4.0), (160.0, 47.0, 4.0)):
        A.light("point", V(x, y, z), COLD, 60.0, size=0.6)
    # ---- the presses lit along their faces
    for x in PRESSES:
        for s in (-1, 1):
            strip_lamp(A, V(x + 1.9, LOW + 7.0, 50.0 + s * 2.4), V(0, 0, 1), 1.0, WHITE, 60.0, (0.6, -1, 0))
