# FOINT WAREHOUSE slice: THE ROOF's static art (levels/fwh/fwh_roof.gd): the wet decks and what stands on them, the jumps' edges, the facade with the security door, the muzzles' FOINT board above it,
# the window-cleaners' lift he came up on, and far below the west parapet the yard.
import math
import numpy as np
from bkit import *
from parts import *
from art_dispatch import dec, face, flat, line_path, studs, ATLAS, GOLD

Y = 24.0


def lip(A, p, q, out, y, lamp=AMBER):
    """A jump's edge: a bright hazard nosing with little lamps in it."""
    nosing(A, p, q, out, y, 0.62, True, lamp)


def fan_unit(A, x0, x1, z0, z1, y0, y1, n=2):
    """A chiller: a teal body, louvres, fat fan cowls on top (the blades are the game's)."""
    A.box("hull_teal", x0, x1, y0, y1, z0, z1, 0.16, skip="y", sub=1.5)
    A.box("cast", x0 - 0.06, x1 + 0.06, y0, y0 + 0.4, z0 - 0.06, z1 + 0.06, 0.1, skip="y", sub=1.5)
    A.box("trim", x0 - 0.03, x1 + 0.03, y1 - 0.9, y1 - 0.4, z0 - 0.03, z1 + 0.03, 0.02, strip=VENT, sub=1.5)
    along_x = (x1 - x0) >= (z1 - z0)
    for k in range(n):
        t = (k + 0.5) / n
        c = V(x0 + (x1 - x0) * t, y1, (z0 + z1) / 2) if along_x else V((x0 + x1) / 2, y1, z0 + (z1 - z0) * t)
        r = min((x1 - x0), (z1 - z0)) * 0.36 if along_x else min((x1 - x0), (z1 - z0)) * 0.36
        F = np.stack([V(1, 0, 0), V(0, 0, -1), UP], 1)
        A.lathe("hull_cream", c, F, [(r + 0.2, 0.0), (r + 0.2, 0.34), (r + 0.06, 0.46), (r, 0.46), (r, 0.0)], 18, [0, 1, 0.5, 0], sub=9)
        A.cyl("glow", c + UP * 0.02, c + UP * 0.03, r, n=18, caps=(False, True), sub=9, col=(0.006, 0.007, 0.01))
        for j in range(3):
            a = math.pi * j / 3
            d = V(math.cos(a), 0, math.sin(a)) * r
            A.bar("cast", c + UP * 0.42 - d, c + UP * 0.42 + d, 0.07, 0.07, 0.0)
        A.cyl("cast", c + UP * 0.3, c + UP * 0.5, 0.2, n=10, ch=0.04)


def mushroom(A, x, z, y, r=0.5, h=1.2, mat="hull_slate"):
    F = np.stack([V(1, 0, 0), V(0, 0, -1), UP], 1)
    A.lathe(mat, V(x, y, z), F, [(r * 0.75, 0), (r * 0.75, h * 0.6), (r * 1.3, h * 0.64), (r * 1.35, h * 0.74), (r * 0.9, h * 0.96), (0.0, h)], 12, [0, 0, 1, 0, 0], sub=1.0)
    A.lathe("cast", V(x, y, z), F, [(r * 1.15, 0), (r * 1.15, 0.16), (r * 0.8, 0.22)], 12, [0, 1], sub=9)


def parapet(A, p, q, out, y):
    """A parapet along p..q (x, z), standing outside it (out), its inner face on the line."""
    P, Q = V(p[0], 0, p[1]), V(q[0], 0, q[1])
    o = V(out[0], 0, out[1])
    L = np.linalg.norm(Q - P)
    F = A.frame(Q - P)
    mid = (P + Q) / 2 + o * 0.45
    A.cbox("hull_slate", mid + UP * (y - 0.2), V(0.45, 1.1, L / 2), 0.06, B=F, sub=1.6)
    A.cbox("cast", mid + UP * (y + 0.98), V(0.6, 0.12, L / 2), 0.08, B=F, sub=1.6)
    A.cbox("trim", mid - o * 0.46 + UP * (y + 0.3), V(0.04, 0.22, L / 2), 0.02, B=F, strip=BOLTS, sub=1.6)
    A.cyl("hull_yellow", P + o * 0.45 + UP * (y + 1.5), Q + o * 0.45 + UP * (y + 1.5), 0.08, n=8, sub=1.6)
    n = max(1, int(round(L / 3.0)))
    d = norm(Q - P)
    for i in range(n + 1):
        c = P + (Q - P) * (i / n) + o * 0.45
        A.cyl("hull_yellow", c + UP * (y + 1.0), c + UP * (y + 1.5), 0.06, n=6, caps=(False, False))
        if i < n and i % 2 == 0:
            m = P + (Q - P) * ((i + 0.5) / n)
            G = np.stack([d, UP, -o], 1)
            A.cbox("cast", m - o * 0.0 + UP * (y + 0.55), V(0.4, 0.12, 0.08), 0.04, B=G)
            glow(A, m - o * 0.1 + UP * (y + 0.53), V(0.3, 0.05, 0.02), WARM, 1.5, G)
            A.light("rect", m - o * 0.22 + UP * (y + 0.5), WARM, 14.0, tuple(-o + V(0, -0.8, 0)), 0.2, 0.7)


def facade(A):
    z = -14.0
    U = [(24.0, 28.0, "wall_lower", 28.0), (28.0, 33.0, "wall_upper", 28.0)]
    wall(A, "z-", z, -30.0, -5.2, U)
    wall(A, "z-", z, 5.2, 30.0, U)
    wall(A, "z-", z, -5.2, 5.2, [(31.0, 33.0, "wall_upper", 28.0)])
    for x in (-27.0, -20.4, -13.8, 13.8, 20.4, 27.0):
        pilaster(A, x, z, 24.0 if abs(x) < 18 else 21.0, 33.0, (0, -1), 1.3, 0.7, "hull_slate")
    # the cornice: a deep band, a pipe rail, vents
    A.box("hull_slate", -30.5, 30.5, 32.4, 33.6, -15.0, -12.8, 0.24, sub=1.8)
    A.box("trim", -30.5, 30.5, 32.5, 32.9, -15.08, -14.9, 0.03, strip=HAZARD, sub=1.8)
    A.pipe("hull_orange", [V(-30, 31.7, -14.45), V(-7.4, 31.7, -14.45)], 0.2, 10, sub=1.8)
    A.pipe("hull_teal", [V(7.4, 31.7, -14.45), V(30, 31.7, -14.45)], 0.2, 10, sub=1.8)
    # ---- the security door's surround
    for s in (-1, 1):
        A.box("cast", s * 6.0 - 0.85, s * 6.0 + 0.85, 23.8, 31.2, -15.2, -12.6, 0.22, skip="y", sub=1.5)
        A.box("hull_yellow", s * 6.0 - 0.55, s * 6.0 + 0.55, 24.9, 30.6, -15.45, -15.1, 0.14, sub=1.5)
        A.box("trim", s * 6.0 - 0.3, s * 6.0 + 0.3, 25.4, 29.8, -15.52, -15.4, 0.03, strip=HAZARD, sub=1.5)
        A.box("cast", s * 6.0 - 1.1, s * 6.0 + 1.1, 23.8, 24.9, -15.6, -12.8, 0.2, skip="y", sub=1.5)
        for yy in (24.1, 24.6):
            for xx in (-0.7, 0.7):
                bolt(A, V(s * 6.0 + xx, yy, -15.6), V(0, 0, -1), 0.12)
        wall_tube(A, V(s * 4.98, 27.6, -14.4), (-s, 0, 0) if False else (0, 0, -1), 4.2, CYAN, 90.0)
        # floodlights on arms
        a = V(s * 7.6, 31.2, -14.6)
        b = V(s * 7.6, 31.9, -17.0)
        A.bar("cast", a, b, 0.18, 0.18, 0.04)
        G = A.frame(V(0, -0.8, -0.35))
        A.cbox("hull_yellow", b + V(0, -0.2, 0), V(0.55, 0.36, 0.3), 0.1, B=G)
        glow(A, b + V(0, -0.52, -0.14), V(0.42, 0.26, 0.02), WARM, 2.2, G)
        A.light("spot", b + V(0, -0.6, -0.2), GOLD, 2600.0, (0, -0.86, -0.5 * 1.0), 0.4, spot=104)
    A.box("cast", -7.0, 7.0, 30.6, 32.3, -15.5, -12.6, 0.26, sub=1.5)
    A.box("trim", -6.6, 6.6, 30.62, 30.96, -15.58, -15.4, 0.03, strip=BOLTS, sub=1.5)
    A.box("cast", -3.4, 3.4, 31.0, 32.6, -15.9, -15.4, 0.14)
    dec(A, "to_dispatch", V(0, 31.8, -15.92), face((0, -1)), 1.26, kind="sign", col=(2.2, 2.2, 2.2), lift=0.01)
    # threshold
    A.box("trim", -5.2, 5.2, 23.9, 24.02, -14.6, -12.6, 0.0, strip=HAZARD, sub=1.4)
    A.light("rect", V(0, 27.0, -15.6), CYAN, 60.0, (0, -0.4, -1), 6.0, 5.0)
    # ---- what hangs on the wall
    dec(A, "foint_word", V(-17.1, 29.6, z - 0.28), face((0, -1)), 2.3, kind="sign", col=(1.5, 1.45, 1.4), lift=0.0)
    A.box("cast", -20.2, -14.0, 28.3, 30.9, z - 0.26, z, 0.1)
    for (xa, xb, ya, yb) in ((-20.1, -14.1, 30.86, 30.98), (-20.1, -14.1, 28.22, 28.34)):
        glow(A, V((xa + xb) / 2, (ya + yb) / 2, z - 0.3), V((xb - xa) / 2, 0.05, 0.03), CYAN, 1.6)
    A.light("rect", V(-17.1, 29.6, z - 0.7), (1.0, 0.5, 0.35), 60.0, (0, -0.3, -1), 2.0, 5.0)
    dec(A, "roundel", V(17.1, 29.4, z - 0.12), face((0, -1)), 3.0, kind="sign", col=(1.4, 1.4, 1.4))
    dec(A, "num1", V(10.3, 29.8, z - 0.02), face((0, -1)), 2.4)
    dec(A, "p_strike", V(-10.4, 26.1, z - 0.02), face((0, -1)), 1.7, "posters")
    dec(A, "p_hack", V(10.4, 26.1, z - 0.02), face((0, -1)), 1.7, "posters")
    dec(A, "keep_clear", V(-24.0, 26.4, z - 0.02), face((0, -1)), 0.8)
    for x in (-24.0, -10.4, 10.4, 24.0):
        G = face((0, -1))
        A.cbox("cast", V(x, 28.6, z - 0.1), V(0.5, 0.16, 0.14), 0.05, B=G)
        glow(A, V(x, 28.46, z - 0.2), V(0.42, 0.03, 0.1), WARM, 2.0)
        A.light("rect", V(x, 28.36, z - 0.3), WARM, 60.0, (0, -1, -0.35), 0.3, 1.0)


def sign_tower(A):
    """The FOINT board on the hall's roof, out to the city, its scaffold behind it."""
    c = V(-15.5, 37.6, -3.0)
    w, h = 13.0, 5.2
    A.cbox("cast", c, V(w / 2 + 0.3, h / 2 + 0.3, 0.3), 0.14)
    dec(A, "foint_word", c + V(0, 0, -0.32), face((0, -1)), h, kind="sign", col=(1.9, 1.8, 1.7), lift=0.0, w=w)
    for s in (-1, 1):
        glow(A, c + V(0, s * (h / 2 + 0.2), -0.34), V(w / 2 + 0.2, 0.07, 0.05), CYAN, 1.9)
        glow(A, c + V(s * (w / 2 + 0.2), 0, -0.34), V(0.07, h / 2 + 0.2, 0.05), CYAN, 1.9)
    for x in (-6.0, -2.0, 2.0, 6.0):
        A.bar("hull_yellow", V(c[0] + x, 31.0, -2.4), V(c[0] + x, 40.4, -2.4), 0.22, 0.22, 0.04, sub=2.0)
        A.bar("cast", V(c[0] + x, 31.0, 1.6), V(c[0] + x, 38.6, -2.4), 0.18, 0.18, 0.03, sub=2.0)
    A.light("rect", c + V(0, 0, -1.2), (1.0, 0.42, 0.3), 500.0, (0, -0.35, -1), 4.0, 12.0)


def mast(A, x, z, y0, y1):
    for (i, j) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        A.bar("hull_red", V(x + i * 0.9, y0, z + j * 0.9), V(x + i * 0.25, y1, z + j * 0.25), 0.14, 0.14, 0.02, sub=3.0)
    n = int((y1 - y0) / 1.8)
    for k in range(n):
        t = k / n
        r = 0.9 - 0.65 * t
        y = y0 + (y1 - y0) * t
        r2 = 0.9 - 0.65 * (k + 1) / n
        y2 = y0 + (y1 - y0) * (k + 1) / n
        for (a, b) in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            A.bar("hull_cream", V(x + a[0] * r, y, z + a[1] * r), V(x + b[0] * r2, y2, z + b[1] * r2), 0.07, 0.07, 0.0)
    A.sphere("glow", V(x, y1 + 0.3, z), 0.34, 10, 6, col=(2.4, 0.2, 0.1))
    A.light("point", V(x, y1 + 0.9, z), RED, 160.0, size=0.4)
    F = A.frame(V(-0.6, 0.3, -0.7))
    A.lathe("hull_cream", V(x - 0.9, y0 + 7.0, z - 0.9), F, [(0.2, -0.5), (1.0, -0.2), (1.5, 0.16), (1.42, 0.2), (0.5, -0.1), (0.0, -0.14)], 16, [0, 0, 1, 0, 0], sub=1.0)


def gondola(A):
    """The window-cleaners' lift at the parapet: a yellow cradle on two davits, its gate open onto the roof."""
    x0, x1, z0, z1 = -20.6, -18.2, -64.6, -59.6
    A.box("hull_yellow", x0, x1, 23.7, 23.95, z0, z1, 0.08)
    A.box("trim", x0 - 0.04, x1 + 0.04, 23.6, 23.8, z0 - 0.04, z1 + 0.04, 0.03, strip=HAZARD)
    for (x, za, zb) in ((x0 + 0.06, z0, z1),):
        A.box("hull_yellow", x - 0.06, x + 0.06, 23.9, 25.0, za, zb, 0.04, sub=1.4)
    for z in (z0 + 0.06, z1 - 0.06):
        A.box("hull_yellow", x0, x1, 23.9, 25.0, z - 0.06, z + 0.06, 0.04, sub=1.4)
    for z in (z0 + 0.5, z1 - 0.5):
        A.bar("cast", V(x0 + 1.2, 23.9, z), V(x0 + 1.2, 27.6, z), 0.2, 0.2, 0.04)
        A.bar("hull_red", V(-14.6, 24.0, z), V(-16.2, 28.6, z), 0.34, 0.34, 0.06)
        A.bar("hull_red", V(-16.4, 28.5, z), V(x0 + 1.0, 28.9, z), 0.3, 0.34, 0.06)
        A.cyl("cast", V(x0 + 1.2, 27.6, z), V(x0 + 1.2, 28.7, z), 0.05, n=6)
        A.cyl("steel", V(x0 + 1.2, 28.7, z - 0.16), V(x0 + 1.2, 28.7, z + 0.16), 0.34, n=12, ch=0.05)
        A.box("cast", -15.2, -14.0, 24.0, 24.7, z - 0.5, z + 0.5, 0.1, skip="y")
    A.box("hull_cream", x0 + 0.2, x0 + 1.0, 23.95, 24.8, z0 + 0.3, z0 + 1.3, 0.1, skip="y")
    A.cyl("hull_red", V(x0 + 1.5, 23.95, z1 - 1.0), V(x0 + 1.5, 24.5, z1 - 1.0), 0.3, n=10, ch=0.05)


def yard(A):
    """The yard at the foot of the building: asphalt in floodlight, lanes, container stacks, the fence and the gate."""
    A.sub = 4.0
    floor(A, "floor_concrete", -96.0, -18.4, -84.0, 40.0, 0.0, lm=False)
    A.sub = 1.25
    # the building's west face going down
    A.sub = 3.0
    # (Dispatch's hall is wider than the roof in front of it: its outer wall stands further out)
    m = "wall_upper"
    for (wx, wz0, wz1, top) in ((-18.2, -67.0, -14.0, 22.0), (-27.2, -13.0, 48.8, 34.0)):
        y = top
        while y > -1.0:
            A.quad(m, V(wx, y - 4.0, wz0), V(wx, y - 4.0, wz1), V(wx, y, wz1), V(wx, y, wz0))
            y -= 4.0
    for k in range(6):
        y = 22.0 - 4.0 * k
        A.quad(m, V(-27.2, y - 4.0, -14.0), V(-27.2, y, -14.0), V(-18.2, y, -14.0), V(-18.2, y - 4.0, -14.0))
    A.sub = 1.25
    for (wx, zs, top) in ((-18.2, range(-62, -20, 9), 22.0), (-27.2, range(-11, 46, 9), 33.0)):
        for z in zs:
            A.box("hull_slate", wx - 0.8, wx + 0.2, 0.0, top, z - 0.6, z + 0.6, 0.1, skip="yY", sub=3.0)
            for y in (6.0, 12.0, 18.0):
                for dz in (2.6, 4.5, 6.4):
                    if z + dz < (-14.5 if wx > -20.0 else 47.0) and (z * 7 + int(y) * 3 + int(dz * 10)) % 5 != 0:
                        glow(A, V(wx - 0.04, y, z + dz), V(0.03, 0.8, 0.55), (1.0, 0.62, 0.3) if (z + int(y)) % 3 else (0.5, 0.8, 1.0), 0.5)
    rng = np.random.default_rng(8)
    cols = ["hull_red", "hull_teal", "hull_orange", "hull_cream", "hull_slate"]
    for (cx, cz, yaw) in ((-40, -60, 0.1), (-40, -54, 0.1), (-30, -66, 1.5), (-60, -70, 0.0), (-66, -60, 0.2), (-70, -40, 0.0), (-72, -28, 0.1), (-34, 20, 0.0), (-42, 24, 0.1), (-60, 22, 1.6), (-74, 6, 0.0)):
        for k in range(int(rng.integers(1, 4))):
            A.cbox(cols[int(rng.integers(0, 5))], V(cx + rng.uniform(-0.3, 0.3), 1.3 + 2.6 * k, cz), V(1.2, 1.28, 3.0), 0.06, B=A.yaw(yaw + rng.uniform(-0.05, 0.05)), sub=3.0)
    for z in range(-80, 40, 6):
        A.bar("cast", V(-92, 0, z), V(-92, 5.0, z), 0.2, 0.2, 0.0, sub=4.0)
    A.bar("cast", V(-92, 5.0, -82), V(-92, 5.0, 38), 0.14, 0.14, 0.0, sub=6.0)
    A.bar("cast", V(-92, 2.6, -82), V(-92, 2.6, 38), 0.14, 0.14, 0.0, sub=6.0)
    for (x, z) in ((-48, -44), (-48, -8), (-80, -50), (-80, -6), (-30, -30)):
        A.cyl("cast", V(x, 0, z), V(x, 15.0, z), 0.28, 0.18, n=8, sub=4.0)
        for s in (-1, 1):
            A.box("cast", x + s * 1.2 - 0.6, x + s * 1.2 + 0.6, 14.8, 15.4, z - 0.4, z + 0.4, 0.06)
            glow(A, V(x + s * 1.2, 14.78, z), V(0.5, 0.03, 0.32), WARM, 2.6)
        A.light("disk", V(x, 14.4, z), GOLD, 4200.0, (0, -1, 0), 1.6)
    A.sub = 3.0
    for z in (-52.0, -34.0, -16.0):
        for k in range(6):
            x = -34 - k * 8.0
            F = flat(-math.pi / 2)            # upright from the parapet above
            dec(A, "keep_clear", V(x, 0.03, z), F, 1.2) if k == 2 else None
            A.quad("decals", V(x - 5, 0.03, z + 0.15), V(x, 0.03, z + 0.15), V(x, 0.03, z - 0.15), V(x - 5, 0.03, z - 0.15), uvs=_solid("arrow_y"), kind="decal", sub=9.0)
    A.sub = 1.25


def _solid(name):
    r = ATLAS["decals"][name]
    u, v = r[0] + (r[2] - r[0]) * 0.5, r[1] + (r[3] - r[1]) * 0.16
    return [(u, v)] * 4


def build(A, layout):
    A.zone = "roof"
    # ---- the decks
    floor(A, "roof", -17.0, 3.0, -66.0, -57.0, Y)
    floor(A, "roof", -17.0, 8.5, -54.8, -49.5, Y) if False else None
    floor(A, "roof", -17.0, 5.0, -54.8, -49.5, Y)
    floor(A, "roof", 5.0, 8.5, -50.0, -49.5, Y)
    floor(A, "roof", -17.0, 8.5, -43.5, -40.0, Y)
    floor(A, "roof", -17.0, 17.0, -35.4, -14.0, Y)
    # ---- gap 1: the cable trench
    floor(A, "grate", -17.0, 9.0, -57.0, -54.8, 22.0)
    wall(A, "z+", -57.0, -17.0, 9.0, [(22.0, Y, "wall_upper", 26.0)])
    wall(A, "z-", -54.8, -17.0, 5.0, [(22.0, Y, "wall_upper", 26.0)])
    wall(A, "z-", -54.8, 8.5, 9.0, [(22.0, Y, "wall_upper", 26.0)])
    wall(A, "x+", -17.0, -57.0, -54.8, [(22.0, Y, "wall_upper", 26.0)])
    wall(A, "x-", 9.0, -57.0, -54.8, [(22.0, Y, "wall_upper", 26.0)])
    A.quad("floor_plate", V(5, 22, -54.8), V(8.5, 22, -54.8), V(8.5, Y, -50.0), V(5, Y, -50.0), lm=True, n=norm(V(0, 4.8, -2.0))) if False else None
    A.quad("floor_plate", V(8.5, 22, -54.8), V(5, 22, -54.8), V(5, Y, -50.0), V(8.5, Y, -50.0), lm=True, uvs=[(8.5 / 4, -13.7), (5 / 4, -13.7), (5 / 4, -12.4), (8.5 / 4, -12.4)])
    wall(A, "x+", 5.0, -54.8, -50.0, [(22.0, Y, "wall_upper", 26.0)])
    A.box("hull_yellow", 4.86, 5.14, 23.9, 24.16, -54.8, -50.0, 0.06)
    A.pipe("hull_orange", [V(-17, 22.36, -56.6), V(9, 22.36, -56.6)], 0.16, 10)
    A.pipe("hull_teal", [V(-17, 22.8, -56.72), V(9, 22.8, -56.72)], 0.12, 10)
    for x in (-14.0, -9.0, -4.0, 1.0, 6.0):
        A.box("cast", x - 0.1, x + 0.1, 22.0, 23.1, -57.0, -56.3, 0.03)
    for x in (-12.0, -2.0):
        glow(A, V(x, 23.2, -54.83), V(0.5, 0.05, 0.03), AMBER, 2.0)
        A.light("rect", V(x, 23.1, -55.05), AMBER, 26.0, (0, -0.4, -1), 0.2, 1.0)
    lip(A, (-17.0, -57.0), (3.0, -57.0), (0, 1), Y)
    lip(A, (5.0, -54.8), (-17.0, -54.8), (0, -1), Y)
    # ---- the start: parapets, the lift, the chiller beside it
    parapet(A, (-17.0, -14.0), (-17.0, -59.4), (-1, 0), Y)
    parapet(A, (-17.0, -64.8), (-17.0, -66.0), (-1, 0), Y)
    parapet(A, (-17.0, -66.0), (3.0, -66.0), (0, -1), Y)
    gondola(A)
    A.box("trim", -18.0, -17.0, 23.96, 24.02, -64.6, -59.6, 0.0, strip=HAZARD)
    fan_unit(A, 3.0, 9.0, -66.6, -57.0, 21.0, 28.0, 2)
    A.box("hull_slate", 8.5, 10.5, 21.0, 28.0, -57.0, -35.4, 0.14, skip="y", sub=1.6)
    for z in (-54.0, -49.0, -44.0, -39.0):
        pilaster(A, 8.5, z, 24.0 if z < -50 or z > -46 else 25.1, 28.0, (-1, 0), 0.9, 0.35, "hull_teal", boot=False, band=False)
        F = np.stack([V(0, 0, -1), UP, V(-1, 0, 0)], 1)
        A.lathe("cast", V(8.48, 26.2 if z != -44 else 26.6, z + 2.5), F, [(1.0, 0.0), (1.0, 0.3), (0.8, 0.36), (0.8, 0.0)], 16, [0, 1, 0])
        A.cyl("glow", V(8.46, 26.2 if z != -44 else 26.6, z + 2.5), V(8.45, 26.2 if z != -44 else 26.6, z + 2.5), 0.8, n=16, caps=(False, True), sub=9, col=(0.005, 0.006, 0.01))
        for j in range(4):
            a = math.pi * j / 4
            A.bar("cast", V(8.2, 26.2 + (0.4 if z == -44 else 0) + 0.8 * math.sin(a), z + 2.5 + 0.8 * math.cos(a)), V(8.2, 26.2 + (0.4 if z == -44 else 0) - 0.8 * math.sin(a), z + 2.5 - 0.8 * math.cos(a)), 0.06, 0.06, 0.0)
    A.pipe("hull_orange", [V(9.4, 28.3, -57), V(9.4, 28.3, -35.6)], 0.28, 10)
    # ---- the plinth and the air main
    A.box("hull_slate", -17.0, 8.5, Y, 25.1, -49.5, -46.0, 0.1, skip="yx", sub=1.5)
    A.box("trim", -17.0, 8.5, 24.72, 25.04, -49.56, -49.44, 0.03, strip=HAZARD, sub=1.5)
    for x in (-13.0, -5.0, 3.0):
        glow(A, V(x, 24.5, -49.53), V(0.5, 0.05, 0.03), AMBER, 1.9)
        A.light("rect", V(x, 24.4, -49.8), AMBER, 20.0, (0, -0.6, -1), 0.2, 1.0)
    A.box("hull_cream", -17.0, 8.5, Y, 27.7, -46.0, -43.5, 0.16, skip="yx", sub=1.5)
    for x in (-16.2, -12.2, -8.2, -4.2, -0.2, 3.8, 7.8):
        A.box("cast", x - 0.28, x + 0.28, Y, 27.74, -46.12, -43.38, 0.1, skip="y", sub=1.5)
    A.box("trim", -17.0, 8.5, 27.5, 27.72, -46.08, -45.9, 0.03, strip=HAZARD, sub=1.5)
    for x in (-10.2, -6.2, -2.2):
        for k in range(2):
            dec(A, "arrow", V(x, 26.0 + 0.8 * k, -46.02), face((0, -1)), 0.62, lift=0.02)
    dec(A, "unit", V(-14.2, 26.6, -46.02), face((0, -1)), 0.6, lift=0.02)
    dec(A, "hazard_tri", V(1.8, 26.6, -46.02), face((0, -1)), 0.9, lift=0.02)
    # ---- gap 2: the skylight over Dispatch
    for (za, zb, s, at) in ((-40.0, -40.0, "z+", -40.0), (-35.4, -35.4, "z-", -35.4)):
        wall(A, s, at, -17.0, 8.5 if s == "z-" else 8.5, [(21.4, Y, "wall_upper", 25.4)])
    wall(A, "x+", -17.0, -40.0, -35.4, [(21.4, Y, "wall_upper", 25.4)])
    A.quad("glow", V(-17, 21.36, -35.4), V(6, 21.36, -35.4), V(6, 21.36, -40), V(-17, 21.36, -40), uvs=[(0, 0)] * 4, kind="glow", sub=99, col=(0.85, 0.5, 0.2))
    for k in range(11):
        x = -17.0 + 2.3 * k
        A.box("cast", x - 0.1, x + 0.1, 21.2, 21.46, -40.0, -35.4, 0.03)
    for z in (-38.5, -36.9):
        A.box("cast", -17.0, 6.0, 21.2, 21.46, z - 0.1, z + 0.1, 0.03, sub=2.0)
    for x in (-13.0, -5.5, 2.0):
        A.light("rect", V(x, 21.6, -37.7), (1.0, 0.58, 0.24), 130.0, (0, 1, 0), 4.2, 7.0)
    A.quad("floor_plate", V(6, 21.4, -35.4), V(8.5, 21.4, -35.4), V(8.5, Y, -40.0), V(6, Y, -40.0), lm=True, uvs=[(1.5, -8.85), (2.1, -8.85), (2.1, -10.1), (1.5, -10.1)])
    A.quad("wall_upper", V(6, 21.4, -35.4), V(6, Y, -40.0), V(6, 21.4, -40.0), V(6, 21.4, -40.0))
    A.box("hull_yellow", 5.9, 6.06, 21.4, 21.7, -36.2, -35.4, 0.04)
    lip(A, (-17.0, -40.0), (8.5, -40.0), (0, 1), Y)
    lip(A, (8.5, -35.4), (-17.0, -35.4), (0, -1), Y)
    # ---- the far deck
    parapet(A, (17.0, -35.4), (17.0, -14.0), (1, 0), Y)
    parapet(A, (10.5, -35.4), (17.0, -35.4), (0, -1), Y)
    fan_unit(A, 10.5, 16.0, -34.0, -30.0, Y, 26.2, 2)
    A.box("cast", -15.5, -12.5, Y, 24.3, -32.0, -27.0, 0.08, skip="y")
    A.pipe("hull_orange", [V(16.6, 24.25, -29.0), V(16.6, 24.25, -15.0)], 0.18, 10)
    A.pipe("hull_cream", [V(-16.6, 24.2, -34.0), V(-16.6, 24.2, -15.0)], 0.14, 10)
    facade(A)
    sign_tower(A)
    mast(A, 23.0, -8.0, 31.0, 52.0)
    # ---- the line
    line_path(A, [V(-10.0, Y, -63.5), V(-8.0, Y, -60.5), V(-8.0, Y, -57.2)])
    line_path(A, [V(-8.0, Y, -54.5), V(-8.0, Y, -49.6)])
    line_path(A, [V(-8.0, 25.1, -49.2), V(-8.0, 25.1, -46.2)])
    line_path(A, [V(-8.0, 27.71, -45.8), V(-8.0, 27.71, -43.7)])
    line_path(A, [V(-8.0, Y, -43.3), V(-8.0, Y, -40.2)])
    line_path(A, [V(-8.0, Y, -35.2), V(-8.0, Y, -30.0), V(-5.0, Y, -24.5), V(0.0, Y, -20.0), V(0.0, Y, -14.0)])
    studs(A, [V(-8.0, Y, -34.0), V(-8.0, Y, -30.0), V(-5.0, Y, -24.5), V(0.0, Y, -20.0), V(0.0, Y, -15.0)], 3.0, 0.62, 5.0)
    # a spur to the console
    line_path(A, [V(0.6, Y, -19.2), V(4.2, Y, -18.6), V(6.6, Y, -18.4)], 0.4)
    for (x, z, s, n) in ((-12, -62, 2.4, "stain"), (4, -26, 2.8, "stain2"), (-9, -17.5, 2.2, "stain"), (11, -18, 2.6, "stain2"), (-13, -52, 2.0, "stain2"), (0, -42, 1.8, "stain")):
        dec(A, n, V(x, Y + 0.008, z), flat(x), s)
    yard(A)
    # the moon
    A.light("sun", V(0, 60, 0), (0.55, 0.68, 1.0), 0.5, (0.45, -0.8, 0.4), 0.1)


def board(A, nm, at, n):
    """A safety poster on a stand with a lamp over it, and a plate under it (the game writes the button on that)."""
    F = face(n)
    at = np.asarray(at, np.float64)
    for s in (-1, 1):
        A.cbox("cast", at + F @ V(s * 0.6, 1.0, -0.06), V(0.07, 1.0, 0.06), 0.02, B=F, skip="y")
        A.cbox("cast", at + F @ V(s * 0.6, 0.06, 0.1), V(0.12, 0.06, 0.36), 0.03, B=F, skip="y")
    A.cbox("hull_teal", at + F @ V(0, 1.5, -0.02), V(0.72, 0.86, 0.05), 0.04, B=F)
    dec(A, "p_" + nm, at + F @ V(0, 1.5, 0.04), F, 1.54, "posters", lift=0.005)
    A.cbox("cast", at + F @ V(0, 2.5, 0.16), V(0.6, 0.07, 0.16), 0.04, B=F)
    glow(A, at + F @ V(0, 2.42, 0.2), V(0.5, 0.02, 0.08), WARM, 2.0, F)
    A.light("rect", at + F @ V(0, 2.36, 0.34), WARM, 16.0, tuple(F @ V(0, -1, -0.35)), 0.2, 1.0)
    A.cbox("cast", at + F @ V(0, 0.46, 0.0), V(0.5, 0.17, 0.06), 0.03, B=F)
