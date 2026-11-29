# FOINT WAREHOUSE: THE YARD (levels/fwh/fwh_apron.gd): wet concrete under floodlights, the plant's wall, the fence and the gate, container stacks past it. The Foreman, the van, the gate's leaves are the game's.
from art_deep import *

X0, X1, Z0, Z1, MID = -112.0, -42.0, 84.0, 152.0, 118.0
NIGHT = (0.5, 0.62, 1.0)


def facade(A, p):
    z0, z1, h = p["o"]["z0"], p["o"]["z1"], p["o"]["h"]
    holes = [(97.8, 102.2, 4.4), (115.0, 121.0, 6.0), (133.8, 138.2, 4.4)]
    cuts = sorted({z0, z1, *[a for q in holes for a in q[:2]]})
    for a, b in zip(cuts[:-1], cuts[1:]):
        y0 = 0.0
        for (q, r, y) in holes:
            if a >= q - 1e-6 and b <= r + 1e-6:
                y0 = y
        wall(A, "x-", X1, a, b, [(y0, 4.0, "wall_lower", 4.0), (max(y0, 4.0), 18.0, "wall_dock", 18.0), (18.0, h, "wall_upper", 20.0)])
    for z in (80.0, 90.0, 108.4, 127.6, 146.0, 156.0):
        pilaster(A, X1, z, 0.0, h - 1.0, (-1, 0), 1.6, 0.9, "hull_slate")
        wall_tube(A, V(X1 - 0.96, 6.0, z), (-1, 0, 0), 2.6, ICE, 80.0)
        wall_tube(A, V(X1 - 0.96, 14.0, z), (-1, 0, 0), 2.6, TURQ, 60.0)
    A.box("hull_slate", X1 - 1.4, X1 + 0.2, h - 1.2, h + 0.4, z0, z1, 0.3, sub=2.4)
    A.box("trim", X1 - 1.46, X1 - 1.3, h - 1.0, h - 0.5, z0, z1, 0.03, strip=HAZARD, sub=2.4)
    for (y, r, m) in ((9.4, 0.36, "hull_slate"), (10.4, 0.24, "hull_cream")):
        A.pipe(m, [V(X1 - 0.7, y, z0), V(X1 - 0.7, y, z1)], r, 10, sub=2.4)
    # strip windows, cold
    for z in range(int(z0) + 4, int(z1) - 2, 4):
        if not (108 < z < 128):
            glow(A, V(X1 - 0.03, 21.0, z), V(0.02, 0.7, 1.2), (0.4, 0.8, 1.0), 0.5 if z % 8 else 0.9)
    # the plant's name over the way out
    A.box("cast", X1 - 0.7, X1 - 0.2, 15.0, 20.6, 109.8, 126.2, 0.2, sub=2.0)
    dec(A, "foint", V(X1 - 0.74, 17.8, MID), face((-1, 0)), 4.6, "decals3", kind="sign", col=(1.1, 1.9, 2.0), lift=0.03)
    A.light("rect", V(X1 - 2.0, 17.8, MID), TURQ, 420.0, (-1, -0.3, 0), 5.0, 14.0)
    dec(A, "num10", V(X1 - 0.03, 12.6, 94.0), face((-1, 0)), 4.0, "decals3")
    dec(A, "yard", V(X1 - 0.03, 13.0, 137.0), face((-1, 0)), 2.6, "decals3")
    advert3(A, "ad9", V(X1 - 0.8, 13.6, 100.6), (-1, 0), 5.0)
    # the way out of the shaft: its surround and canopy
    for s in (-1, 1):
        A.box("cast", X1 - 1.6, X1 + 0.2, 0.0, 7.4, MID + s * 3.7 - 0.7, MID + s * 3.7 + 0.7, 0.2, skip="y", sub=1.5)
        A.box("trim", X1 - 1.7, X1 - 1.56, 0.8, 5.8, MID + s * 3.7 - 0.3, MID + s * 3.7 + 0.3, 0.03, strip=HAZARD, sub=1.5)
    A.box("hull_yellow", X1 - 3.4, X1 + 0.2, 6.4, 7.6, MID - 4.6, MID + 4.6, 0.24, sub=1.6)
    strip_lamp(A, V(X1 - 1.8, 6.36, MID), V(0, 0, 1), 5.0, ICE, 220.0)


def fence(A, p):
    a, b = np.array(p["p"], np.float64), np.array(p["q"], np.float64)
    d = b - a
    L = np.linalg.norm(d)
    d = d / L
    n = int(L / 4.0)
    for i in range(n + 1):
        c = a + d * L * i / n
        A.cbox("hull_slate", c + UP * 3.0, V(0.14, 3.0, 0.14), 0.04, skip="y", sub=2.4)
        A.cbox("cast", c + UP * 0.25, V(0.3, 0.25, 0.3), 0.06, skip="y")
    for y in (0.5, 3.0, 5.8):
        A.bar("hull_slate", a + UP * y, b + UP * y, 0.1, 0.1, 0.0, sub=3.0)
    m = int(L / 0.5)
    for i in range(m + 1):
        c = a + d * L * i / m
        A.bar("cast", c + UP * 0.3, c + UP * 5.8, 0.04, 0.04, 0.0, sub=9.0, up=V(1, 0, 0))
    s = np.cross(UP, d)
    for i in range(n):
        c = a + d * L * (i + 0.5) / n
        if i % 3 == 1:
            A.cbox("trim", c + UP * 1.6, V(0.03 if abs(d[2]) > 0.5 else 1.4, 0.4, 1.4 if abs(d[2]) > 0.5 else 0.03), 0.0, strip=HAZARD)


def build(A, layout):
    A.zone = "yard"
    P = common(A, layout, "yard", 0.0)
    for p in P:
        if p["style"] == "facade":
            facade(A, p)
        elif p["kind"] == "fence":
            fence(A, p)
    # ---- the ground, its lanes
    for (x0, x1) in ((X0 - 30.0, -124.0), (-124.0, -106.0), (-106.0, -90.0), (-90.0, -74.0), (-74.0, -58.0), (-58.0, X1)):
        for (z0, z1) in ((Z0 - 8.0, 104.0), (104.0, 132.0), (132.0, Z1 + 8.0)):
            floor(A, "floor_concrete", x0, x1, z0, z1, 0.0)
    for z in (106.0, 130.0):
        A.box("trim", X0 + 4.0, X1 - 6.0, 0.0, 0.012, z - 0.14, z + 0.14, 0.0, skip="y", strip=HAZARD, sub=2.4)
    for x in (-58.0, -74.0, -90.0):
        A.box("trim", x - 0.12, x + 0.12, 0.0, 0.012, Z0 + 12.0, Z1 - 12.0, 0.0, skip="y", strip=CREAM, sub=2.4)
    A.box("trim", X0 - 1.4, X0 - 0.4, 0.0, 0.014, 113.6, 122.4, 0.0, skip="y", strip=HAZARD, sub=2.0)
    line_path(A, [V(X1 + 0.0, 0.0, MID), V(-58.0, 0.0, MID)])
    line_path(A, [V(-100.0, 0.0, MID), V(X0 - 2.0, 0.0, MID)])
    dec(A, "foint", V(-76.0, 0.014, MID), flat(-math.pi / 2), 8.0, "decals3")
    for (x, z, s, n) in ((-60, 110, 3.4, "stain"), (-80, 126, 3.6, "stain2"), (-96, 112, 3.4, "stain"), (-70, 140, 3.0, "stain2"), (-66, 98, 3.0, "stain"), (-100, 134, 3.2, "stain2")):
        dec(A, n, V(x, 0.008, z), flat(x), s)
    for (x, z, a) in ((-64, 114, 1.4), (-84, 120, 1.6), (-74, 98, 0.8), (-96, 128, 2.2), (-58, 130, 0.5)):
        dec(A, "skid", V(x, 0.01, z), flat(a), 9.0, w=0.9)
    # ---- the gate's posts and its sign
    for s in (-1, 1):
        A.box("cast", X0 - 0.6, X0 + 0.6, 0.0, 8.0, MID + s * 5.0 - 0.6, MID + s * 5.0 + 0.6, 0.2, skip="y", sub=1.8)
        A.box("trim", X0 - 0.64, X0 + 0.64, 1.0, 2.4, MID + s * 5.0 - 0.64, MID + s * 5.0 + 0.64, 0.04, strip=HAZARD, sub=1.8)
        glow(A, V(X0 + 0.64, 5.4, MID + s * 5.0), V(0.03, 1.4, 0.2), TURQ, 1.8)
    A.box("hull_slate", X0 - 0.5, X0 + 0.5, 7.6, 9.4, MID - 6.2, MID + 6.2, 0.24, sub=1.8)
    dec(A, "to_yard", V(X0 + 0.54, 8.5, MID), face((1, 0)), 1.2, "decals3", kind="sign", col=(1.8, 1.8, 1.8)) if False else None
    dec(A, "yard", V(X0 + 0.54, 8.5, MID), face((1, 0)), 1.2, "decals3")
    A.light("rect", V(X0 + 1.4, 7.4, MID), TURQ, 160.0, (0.5, -1, 0), 1.0, 8.0)
    # ---- stacks past the fence, gantry legs, the road out
    rng = np.random.default_rng(12)
    A.sub = 3.0
    for (cx, cz, yaw) in ((-100, 80, 0), (-92, 80, 0), (-84, 79.8, 0), (-72, 80, 0), (-64, 80, 0), (-56, 79.6, 0), (-100, 156.4, 0), (-90, 156.4, 0), (-80, 156, 0), (-70, 156.6, 0), (-60, 156, 0), (-52, 156.4, 0), (-117, 96, 1.57), (-117, 104, 1.57), (-117, 134, 1.57), (-117, 142, 1.57)):
        for k in range(int(rng.integers(2, 5))):
            A.cbox(["cont_teal", "cont_red", "cont_cream", "cont_orange"][int(rng.integers(0, 4))], V(cx + rng.uniform(-0.2, 0.2), 1.5 + 3.0 * k, cz + rng.uniform(-0.2, 0.2)), V(3.4, 1.46, 1.4), 0.06, B=A.yaw(yaw + rng.uniform(-0.03, 0.03)), uvoff=(0.3 * k, 1.5), sub=3.0)
    A.sub = 1.25
    # ---- light: floods at the corners, a moon's worth of sky
    for (x, z) in ((-46, 88), (-46, 148), (-109, 87), (-109, 149)):
        to = norm(V(-76 - x, -9.0, MID - z))
        A.light("spot", V(x, 10.8, z), ICE, 9000.0, tuple(to), 0.8, spot=100)
        A.light("disk", V(x, 10.2, z), ICE, 700.0, (0, -1, 0), 1.6)
    for (x, z) in ((-76, 104), (-76, 132), (-92, 118), (-60, 118)):
        A.light("disk", V(x, 24.0, z), NIGHT, 2600.0, (0, -1, 0), 10.0)
    for z in (100.0, 136.0):
        A.light("rect", V(X1 - 2.0, 6.0, z), ICE, 160.0, (-0.4, -1, 0), 0.8, 4.0)
