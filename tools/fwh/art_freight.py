# FOINT WAREHOUSE slice: FREIGHT's static art (levels/fwh/fwh_freight.gd): the dock and its container lanes, the gallery, the dock shutters, the dock office behind glass, the towers the carriage is hung from,
# and, as its own zone "shaft", the shaft it goes down, with a lit doorway at every floor. The carriage, its gate, the winches and the crane are the game's (art_dyn2.py).
import math
import numpy as np
from bkit import *
from parts import *
from parts2 import *
from art_dispatch import alcove, curtain
from art_dyn2 import box_container

X0, X1, Z0, Z1, G, F, CEIL = 118.0, 182.0, 66.0, 130.0, -4.2, -10.0, 14.0
PX0, PX1, PZ0, PZ1 = 141.0, 159.0, 105.0, 123.0
DEEP = 36.0
LIP = 1.5
TUBES = ((136.0, 88.0), (164.0, 90.0), (133.0, 112.0), (167.0, 114.0))
ICE = (0.72, 0.82, 1.0)
SODIUM = (1.0, 0.55, 0.25)
XF = np.stack([V(0, 0, 1), UP, V(-1, 0, 0)], 1)


def towers(A):
    """The four towers round the shaft, the winch house across their tops, the guide rails."""
    for sx in (-1, 1):
        for sz in (-1, 1):
            c = V(150.0 + sx * 10.4, 0, 114.0 + sz * 10.4)
            A.box("cast", c[0] - 1.3, c[0] + 1.3, F, F + 1.2, c[2] - 1.3, c[2] + 1.3, 0.2, skip="y", sub=1.6)
            A.box("hull_slate", c[0] - 0.9, c[0] + 0.9, F + 1.0, 8.4, c[2] - 0.9, c[2] + 0.9, 0.2, skip="yY", sub=1.8)
            A.box("trim", c[0] - 0.94, c[0] + 0.94, F + 1.4, F + 2.6, c[2] - 0.94, c[2] + 0.94, 0.04, strip=HAZARD, sub=1.6)
            for k in range(3):
                y = F + 5.0 + 4.4 * k
                A.box("cast", c[0] - 1.04, c[0] + 1.04, y, y + 0.6, c[2] - 1.04, c[2] + 1.04, 0.14)
            # a guide rail on the side toward the shaft, lamps up it
            A.box("steel", c[0] - sx * 1.2 - 0.16, c[0] - sx * 1.2 + 0.16, F, 8.0, c[2] - sz * 0.5 - 0.16, c[2] - sz * 0.5 + 0.16, 0.04, skip="yY", sub=2.0)
            for k in range(4):
                glow(A, V(c[0] - sx * 0.94, F + 3.6 + 3.2 * k, c[2] + sz * 0.3), V(0.03, 0.5, 0.1), AMBER, 1.6)
            A.light("point", V(c[0] - sx * 1.6, F + 5.0, c[2] - sz * 1.6), AMBER, 50.0, size=0.5)
    # the winch house: two girders, a floor of beams, the bearings the winches turn in
    for s in (-1, 1):
        A.box("hull_red", 138.6, 161.4, 6.6, 8.6, 114.0 + s * 10.4 - 0.7, 114.0 + s * 10.4 + 0.7, 0.24, sub=1.8)
        A.box("trim", 138.8, 161.2, 7.2, 7.8, 114.0 + s * 10.4 - 0.75, 114.0 + s * 10.4 + 0.75, 0.04, strip=HAZARD, sub=1.8)
        A.box("hull_red", 150.0 + s * 10.4 - 0.7, 150.0 + s * 10.4 + 0.7, 6.8, 8.4, 103.6, 124.4, 0.24, sub=1.8)
    for x in (144.0, 156.0):
        for s in (-1, 1):
            A.box("hull_slate", x + s * 2.4 - 0.45, x + s * 2.4 + 0.45, 7.4, 8.8, 103.6, 124.4, 0.16, sub=2.2)
            A.box("cast", x + s * 1.9 - 0.4, x + s * 1.9 + 0.4, 8.6, 10.4, 113.0, 115.0, 0.2)
    # cables down to the carriage's corner posts
    for sx in (-1, 1):
        for sz in (-1, 1):
            A.cyl("cast", V(150.0 + sx * 8.3, 8.4, 114.0 + sz * 8.3), V(150.0 + sx * 8.3, F, 114.0 + sz * 8.3), 0.07, n=6, caps=(False, False), sub=4.0)
            A.cbox("cast", V(150.0 + sx * 8.3, 8.0, 114.0 + sz * 8.3), V(0.5, 0.5, 0.5), 0.14)
    dec(A, "to_carriage", V(150.0, 7.6, 102.84), face((0, -1)), 1.5, "decals2", kind="sign", col=(2.1, 2.1, 2.1), lift=0.03)
    A.box("cast", 144.6, 155.4, 6.7, 8.5, 102.9, 103.2, 0.08)
    for s in (-1, 1):
        for k in range(3):
            c = V(150.0 + s * (6.8 + 0.9 * k), 7.6, 102.84)
            for j in (-1, 1):
                glow(A, c + V(0.0, 0.3 * j, 0), V(0.34, 0.07, 0.03), CYAN, 1.8, np.array([[math.cos(0.8 * j * s), -math.sin(0.8 * j * s), 0], [math.sin(0.8 * j * s), math.cos(0.8 * j * s), 0], [0, 0, 1]]))
    A.light("rect", V(150.0, 5.6, 103.4), CYAN, 260.0, (0, -1, -0.5), 12.0, 1.5)
    # the gate's track and posts, the curb round the pit
    for s in (-1, 1):
        A.box("hull_yellow", 150.0 + s * 9.3 - 0.35, 150.0 + s * 9.3 + 0.35, F, F + 3.5, PZ0 - 0.75, PZ0 + 0.15, 0.12, skip="y")
        A.box("trim", 150.0 + s * 9.3 - 0.38, 150.0 + s * 9.3 + 0.38, F + 0.6, F + 1.8, PZ0 - 0.78, PZ0 + 0.18, 0.03, strip=HAZARD)
    A.box("steel", PX0 - 9.0, PX1 + 9.0, F - 0.04, F + 0.05, PZ0 - 0.42, PZ0 - 0.18, 0.0, sub=2.0)
    A.box("trim", PX0, PX1, F - 0.02, F + 0.02, PZ0 - 1.4, PZ0 - 0.5, 0.0, strip=HAZARD, sub=2.0)
    for (a0, a1, b0, b1) in ((PX0 - 0.9, PX0, PZ0, PZ1), (PX1, PX1 + 0.9, PZ0, PZ1), (PX0, PX1, PZ1, PZ1 + 0.9)):
        A.box("trim", a0, a1, F - 0.02, F + 0.03, b0, b1, 0.0, strip=HAZARD, sub=2.0)


def dock(A, pos, f, n):
    """A dock shutter: its frame, bumpers, the dock's number in lights, an amber wash."""
    f3 = norm(np.asarray(f, np.float64))
    r = np.cross(UP, f3)
    Fm = np.stack([r, UP, f3], 1)
    pos = np.asarray(pos, np.float64)
    alcove(A, pos, f)
    shutter_frame(A, pos, f, 4.4, 4.4)
    dec(A, "s%d" % (4 + n), pos + Fm @ V(0, 5.35, 0.95), Fm, 0.62, "decals2", kind="sign", col=(1.5, 1.5, 1.5), lift=0.03)
    for s in (-1, 1):
        A.cbox("rubber", pos + Fm @ V(s * 3.4, 0.7, 0.5), V(0.34, 0.5, 0.3), 0.1, B=Fm)
        A.cbox("hull_yellow", pos + Fm @ V(s * 3.4, 1.5, 0.3), V(0.3, 0.3, 0.3), 0.1, B=Fm)
    A.light("rect", pos + Fm @ V(0, 6.2, 1.6), SODIUM, 110.0, tuple(Fm @ V(0, -1, 0.5)), 0.6, 3.6)
    A.cbox("cast", pos + Fm @ V(0, 6.3, 0.9), V(1.6, 0.12, 0.5), 0.05, B=Fm)
    glow(A, pos + Fm @ V(0, 6.17, 1.1), V(1.4, 0.03, 0.16), SODIUM, 2.0, Fm)


def build(A, layout):
    A.zone = "freight"
    P = [p for p in layout["pieces"] if p["zone"] == "freight"]
    # ---- floors
    for (x0, x1, z0, z1) in ((X0, 134.0, Z0, 74.0), (166.0, X1, Z0, 74.0), (X0, X1, 74.0, PZ0), (X0, PX0, PZ0, Z1), (PX1, X1, PZ0, Z1), (PX0, PX1, PZ1, Z1)):
        floor(A, "floor_concrete", x0, x1, z0, z1, F)
    floor(A, "floor_plate", 134.0, 166.0, Z0, 74.0, G)
    floor(A, "floor_plate", 147.0, 153.0, 62.0, Z0, G)
    ramp(A, 121.0, 134.0, Z0, 74.0, F, G, "+x")
    ramp(A, 166.0, 179.0, Z0, 74.0, F, G, "-x")
    # ---- walls
    def bands(y0, y1, anchor=None):
        a = y0 if anchor is None else anchor
        out = []
        for (b0, b1, m, anc) in ((a, a + 4.0, "wall_lower", a + 4.0), (a + 4.0, 8.0, "wall_dock", 8.0), (8.0, CEIL, "wall_upper", 12.0)):
            lo, hi = max(y0, b0), min(y1, b1)
            if hi > lo:
                out.append((lo, hi, m, anc))
        return out
    for (side, at) in (("x+", X0), ("x-", X1)):
        wall(A, side, at, Z0, 83.8, bands(F, CEIL))
        wall(A, side, at, 83.8, 88.2, bands(F + 4.4, CEIL, F))
        wall(A, side, at, 88.2, 101.8, bands(F, CEIL))
        wall(A, side, at, 101.8, 106.2, bands(F + 4.4, CEIL, F))
        wall(A, side, at, 106.2, Z1, bands(F, CEIL))
    wall(A, "z+", Z0, X0, 134.0, bands(F, CEIL))
    wall(A, "z+", Z0, 134.0, 147.0, bands(G, CEIL))
    wall(A, "z+", Z0, 147.0, 153.0, bands(G + 6.0, CEIL, G))
    wall(A, "z+", Z0, 153.0, 166.0, bands(G, CEIL))
    wall(A, "z+", Z0, 166.0, X1, bands(F, CEIL))
    wall(A, "z-", Z1, X0, 125.8, bands(F, CEIL))
    wall(A, "z-", Z1, 125.8, 130.2, bands(F + 4.4, CEIL, F))
    wall(A, "z-", Z1, 130.2, 169.8, bands(F, CEIL))
    wall(A, "z-", Z1, 169.8, 174.2, bands(F + 4.4, CEIL, F))
    wall(A, "z-", Z1, 174.2, X1, bands(F, CEIL))
    for (x, n) in ((147.0, "x+"), (153.0, "x-")):
        wall(A, n, x, 62.0, Z0, [(G, G + 4.0, "wall_lower", G + 4), (G + 4.0, G + 6.0, "wall_upper", G + 8)])
    under(A, "wall_upper", 147.0, 153.0, 62.0, Z0, G + 6.0)
    strip_lamp(A, V(150.0, G + 5.6, 64.4), V(1, 0, 0), 3.0, ICE, 120.0)
    # under the gallery: the face it stands on
    for (x0, x1) in ((134.0, 138.8), (141.2, 158.8), (161.2, 166.0)):
        wall(A, "z+", 74.0, x0, x1, [(F, F + 4.0, "wall_lower", F + 4), (F + 4.0, G - 0.8, "wall_upper", F + 8)])
    for (x0, x1) in ((138.8, 141.2), (158.8, 161.2)):
        wall(A, "z+", 74.0, x0, x1, [(F + 1.3, F + 4.0, "wall_lower", F + 4), (F + 4.0, G - 0.8, "wall_upper", F + 8)])
    for (x, s) in ((134.0, -1), (166.0, 1)):
        A.quad("wall_lower", *( [V(x, F, Z0), V(x, F, 74.0), V(x, G - 0.8, 74.0), V(x, G - 0.8, Z0)] if s < 0 else [V(x, F, 74.0), V(x, F, Z0), V(x, G - 0.8, Z0), V(x, G - 0.8, 74.0)]))
    # ---- the roof: deep girders, roof lights, the crane's runway
    for (za, zb) in ((66.0, 78.0), (80.0, 92.0), (94.0, 104.0), (106.0, 118.0), (120.0, 130.0)):
        under(A, "wall_upper", X0, X1, za, zb, CEIL)
    for (za, zb) in ((78.0, 80.0), (92.0, 94.0), (104.0, 106.0), (118.0, 120.0)):
        for s in (-1, 1):
            A.box("cast", X0, X1, CEIL - 0.3, CEIL + 0.4, (za if s < 0 else zb) - 0.12, (za if s < 0 else zb) + 0.12, 0.04, sub=2.5)
        A.quad("glow", V(X0, CEIL + 0.22, za), V(X1, CEIL + 0.22, za), V(X1, CEIL + 0.22, zb), V(X0, CEIL + 0.22, zb), uvs=[(0, 0)] * 4, kind="glow", sub=99, col=(0.03, 0.045, 0.07))
        A.light("rect", V(150.0, CEIL - 0.1, (za + zb) / 2), (0.5, 0.7, 1.0), 300.0, (0, -1, 0), 60.0, 1.6)
    for z in (72.0, 86.0, 99.0, 112.0, 125.0):
        girder(A, V(X0, CEIL - 0.02, z), V(X1, CEIL - 0.02, z), 0.9, 1.6)
    for (x, s) in ((X0, 1), (X1, -1)):
        A.box("hull_slate", min(x, x + s * 1.2), max(x, x + s * 1.2), 6.0, 7.6, 74.0, 106.0, 0.16, sub=2.2)
        A.box("trim", min(x + s * 1.2, x + s * 1.26), max(x + s * 1.2, x + s * 1.26), 6.3, 7.0, 74.2, 105.8, 0.0, strip=HAZARD, sub=2.2)
        A.box("steel", x + s * 0.6 - 0.1, x + s * 0.6 + 0.1, 7.6, 7.75, 74.0, 106.0, 0.02, sub=2.2)
    # ---- wall columns, lamps, trim
    for z in (77.6, 94.8, 112.0, 124.0):
        for (x, n) in ((X0, (1, 0)), (X1, (-1, 0))):
            pilaster(A, x, z, F, CEIL - 1.5, n, 1.2, 0.6, "hull_slate")
            wall_tube(A, V(x + n[0] * 0.66, F + 5.0, z), (n[0], 0, 0), 2.2, ICE, 60.0)
    for x in (138.0, 162.0):
        pilaster(A, x, Z0, G, CEIL - 0.6, (0, 1), 1.2, 0.6, "hull_slate")
        wall_tube(A, V(x, G + 4.8, Z0 + 0.66), (0, 0, 1), 2.2, ICE, 60.0)
    for x in (136.0, 164.0):
        pilaster(A, x, Z1, F, CEIL - 0.6, (0, -1), 1.2, 0.6, "hull_slate")
        wall_tube(A, V(x, F + 5.0, Z1 - 0.66), (0, 0, -1), 2.2, ICE, 60.0)
    for (x, z) in ((X0, Z0), (X1, Z0), (X0, Z1), (X1, Z1)):
        A.box("cast", x - 0.9, x + 0.9, F, CEIL, z - 0.9, z + 0.9, 0.3, skip="yY", sub=2.4)
    for (p0, p1) in ((V(X0 + 0.1, 8.0, Z0), V(X0 + 0.1, 8.0, Z1)), (V(X1 - 0.1, 8.0, Z0), V(X1 - 0.1, 8.0, Z1)), (V(X0, 8.0, Z0 + 0.1), V(X1, 8.0, Z0 + 0.1)), (V(X0, 8.0, Z1 - 0.1), V(X1, 8.0, Z1 - 0.1))):
        A.bar("trim", p0, p1, 0.5, 0.5, 0.1, strip=MUSTARD, sub=2.2)
    for (dy, r, m) in ((0.0, 0.3, "hull_orange"), (0.8, 0.2, "hull_cream")):
        y = 10.2 + dy
        A.pipe(m, [V(X0 + 1.0, y, Z0 + 1.0), V(X1 - 1.0, y, Z0 + 1.0), V(X1 - 1.0, y, Z1 - 1.0), V(X0 + 1.0, y, Z1 - 1.0), V(X0 + 1.0, y, Z0 + 1.0)], r, 10, sub=2.2)
    # ---- the gallery's edge, rails
    nosing(A, (134.0, 74.0), (166.0, 74.0), (0, 1), G, 0.95, True, None)
    for p in P:
        if p["kind"] == "rail":
            rail(A, p["p"], p["q"], p["h"])
    # ---- the carriage's towers
    towers(A)
    # (containers, crates, desks, posters: art_props.py, placed by the level)
    # ---- the dock office, up on the south wall
    A.box("hull_slate", 142.6, 157.4, F + 4.2, F + 5.0, 125.6, Z1, 0.16, sub=1.6)
    for x in (144.0, 156.0):
        A.prism("hull_slate", [(0.0, 0.0), (0.0, -2.6), (-3.8, 0.0)], V(x - 0.3, F + 4.3, Z1), np.stack([V(0, 0, 1), UP, V(1, 0, 0)], 1), 0.6)
    glass_booth(A, 143.0, 157.0, 126.0, Z1, F + 5.0, 4.0, (0, -1), posts=6)
    A.box("cast", 144.0, 156.0, F + 9.1, F + 10.2, 125.86, 126.2, 0.08)
    dec(A, "dock_office", V(147.4, F + 9.65, 125.84), face((0, -1)), 0.74, "decals2", kind="sign", col=(1.5, 1.45, 1.4))
    dec(A, "days", V(152.8, F + 9.65, 125.84), face((0, -1)), 0.56, "decals2", kind="sign", col=(1.8, 1.8, 1.8))
    # ---- doors
    for i, (p, f) in enumerate(((V(X0, F, 86.0), (1, 0, 0)), (V(X1, F, 86.0), (-1, 0, 0)), (V(X0, F, 104.0), (1, 0, 0)), (V(X1, F, 104.0), (-1, 0, 0)), (V(128.0, F, Z1), (0, 0, -1)), (V(172.0, F, Z1), (0, 0, -1)))):
        dock(A, p, f, i + 1)
    for x in (140.0, 160.0):
        vent_frame(A, V(x, F, 74.0), (0, 0, 1))
    for (x, z) in TUBES:
        drone_tube(A, x, z, LIP, CEIL)
    shutter_frame(A, V(150.0, G, Z0), (0, 0, 1), 6.0, 6.0, big=True)
    curtain(A, V(150.0, G, 65.6), (0, 0, -1), 6.0, 6.0)
    A.light("rect", V(150.0, G + 3.0, 64.6), ICE, 100.0, (0, 0, -1), 5.0, 5.0)
    # ---- the line
    path = [V(150.0, G, 62.0), V(150.0, G, 68.0), V(148.4, G, 70.0), V(134.0, G, 70.0), V(121.0, F, 70.0), V(119.8, F, 71.4), V(119.8, F, 74.0), V(121.4, F, 76.0), V(140.0, F, 77.2), V(146.0, F, 78.4), V(149.0, F, 81.6), V(149.0, F, 86.0)]
    line_path(A, path)
    line_path(A, [V(149.0, F, 95.6), V(149.0, F, 102.0), V(150.0, F, 103.4), V(150.0, F, 104.6)])
    studs(A, path[2:4], 4.0, 0.62, 5.0)
    studs(A, path[3:5], 3.0, 2.0, 5.0)
    studs(A, path[7:9], 4.0, 0.62, 5.0)
    # yellow lanes between the containers
    for x in (145.0, 155.0):
        for k in range(9):
            z = 78.6 + 2.8 * k
            if z < 103.0:
                dec(A, "lane", V(x, F + 0.012, z), flat(0.0), 0.9, "decals2")
    # ---- posters, stencils, adverts
    dec(A, "num5", V(140.4, 3.0, Z0 + 0.05), face((0, 1)), 4.6, "decals2")
    dec(A, "freight", V(158.6, 3.4, Z0 + 0.05), face((0, 1)), 2.0, "decals2")
    dec(A, "num5", V(X0 + 0.05, 1.4, 120.0), face((1, 0)), 4.6, "decals2")
    dec(A, "freight", V(X1 - 0.05, 1.0, 98.0), face((-1, 0)), 2.2, "decals2")
    advert_board(A, "ad8", V(X0 + 0.5, 2.2, 98.6), (1, 0), 4.4, (0.4, 0.7, 1.0), 110.0)
    advert_board(A, "ad4", V(X1 - 0.5, 2.4, 118.0), (-1, 0), 4.2, (1.0, 0.8, 0.3), 90.0)
    advert_board(A, "ad6", V(176.4, 3.0, Z0 + 0.5), (0, 1), 3.8, (0.5, 0.6, 1.0), 80.0)
    for (x, z, s, n) in ((150, 88, 3.0, "stain"), (128, 88, 2.6, "stain2"), (172, 88, 2.8, "stain"), (136, 106, 2.6, "stain2"), (165, 100, 3.0, "stain"), (126, 116, 2.4, "stain2"), (176, 120, 2.6, "stain"), (146, 96, 2.2, "stain2")):
        dec(A, n, V(x, F + 0.008, z), flat(x), s)
    for (x, z, a) in ((132, 78, 1.5), (160, 88, 0.3), (143, 92, 0.1), (157, 99, 0.2), (126, 101, 0.4)):
        dec(A, "skid", V(x, F + 0.01, z), flat(a), 6.0, w=0.7)
    # ---- the working light: cold floods high up, sodium at the docks
    for (x, z, y, pw) in ((150, 70, 4.6, 560), (139, 70, 4.6, 420), (161, 70, 4.6, 420), (125, 72, 2.0, 460), (175, 72, 2.0, 460), (128, 85, 2.4, 700), (142, 86, 2.4, 640), (158, 86, 2.4, 640), (172, 85, 2.4, 700), (126, 99, 2.4, 640), (141, 99, 2.4, 640), (159, 99, 2.4, 640),
                          (174, 99, 2.4, 640), (126, 115, 2.4, 620), (174, 115, 2.4, 620), (134, 126, 2.0, 420), (166, 126, 2.0, 420), (150, 93, 2.4, 560)):
        bay_lamp(A, V(x, y, z), CEIL - 0.4, ICE, pw)
    for s in (-1, 1):
        A.light("disk", V(150.0 + s * 6.0, 6.0, 114.0), WARM, 420.0, (0, -1, 0), 2.0)
    for (x, n) in ((X0 + 1.4, (-1, 0.6, 0)), (X1 - 1.4, (1, 0.6, 0))):
        for z in (76.0, 96.0, 118.0):
            A.light("spot", V(x, -3.0, z), ICE, 380.0, n, 0.4, spot=110)
    # alarm beacons (the second light)
    for (x, y, z) in ((X0 + 0.6, F + 6.4, 94.0), (X1 - 0.6, F + 6.4, 94.0), (139.0, F + 6.0, 74.6), (161.0, F + 6.0, 74.6), (X0 + 0.6, F + 6.4, 118.0), (X1 - 0.6, F + 6.4, 118.0), (139.6, F + 6.6, 103.2), (160.4, F + 6.6, 103.2)):
        A.cyl("cast", V(x, y - 0.12, z), V(x, y, z), 0.26, n=10, ch=0.03)
        A.light("point", V(x, y + 0.3, z), (1, 1, 1), 240.0, size=0.3, layer="alarm")
    shaft(A)


def shaft(A):
    """The shaft: four walls of ribbed plate, rails in the corners, a lit doorway wherever staff gets on, the bottom with Scrap's door."""
    A.zone = "shaft"
    bot = F - DEEP
    ops = {"w": [F - 9.0, F - 18.0, F - 27.0], "e": [F - 18.0, F - 27.0]}

    def column(side, at, holes):
        ys = sorted({bot, F, *[h for h in holes], *[h + 4.4 for h in holes]})
        for y0, y1 in zip(ys[:-1], ys[1:]):
            hole = any(abs(y0 - h) < 1e-6 for h in holes)
            spans = ((PZ0, 111.8), (116.2, PZ1)) if hole else ((PZ0, PZ1),)
            for (a, b) in spans:
                wall(A, side, at, a, b, [(y0, y1, "wall_dock", F)])
    column("x+", PX0, ops["w"])
    column("x-", PX1, ops["e"])
    wall(A, "z+", PZ0, PX0, PX1, [(bot, F, "wall_dock", F)])
    wall(A, "z-", PZ1, PX0, PX1, [(bot + 6.0, F, "wall_dock", F)])
    wall(A, "z-", PZ1, PX0, 147.0, [(bot, bot + 6.0, "wall_dock", F)])
    wall(A, "z-", PZ1, 153.0, PX1, [(bot, bot + 6.0, "wall_dock", F)])
    # the pit's floor: buffers under where the carriage lands
    floor(A, "floor_concrete", PX0, PX1, PZ0, PZ1, bot - 1.25)
    for (s, t) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        x, z = 150.0 + s * 8.6, 114.0 + t * 8.6
        A.box("steel", x - 0.2, x + 0.2, bot - 1.2, F, z - 0.2, z + 0.2, 0.04, skip="yY", sub=2.2)
        for k in range(12):
            y = bot + 1.5 + 3.0 * k
            A.box("cast", x - 0.34, x + 0.34, y, y + 0.3, z - 0.34, z + 0.34, 0.06)
    # ribs round it every three metres, lamps between
    k = 0
    y = bot + 3.0
    while y < F - 0.4:
        busy_w = any(h - 0.6 < y < h + 5.4 for h in ops["w"])
        busy_e = any(h - 0.6 < y < h + 5.4 for h in ops["e"])
        for (x, busy) in ((PX0 + 0.2, busy_w), (PX1 - 0.2, busy_e)):
            for (a, b) in (((PZ0, 110.6), (117.4, PZ1)) if busy else ((PZ0, PZ1),)):
                A.box("hull_slate", x - 0.2, x + 0.2, y - 0.25, y + 0.25, a, b, 0.08, sub=1.8)
        A.box("hull_slate", PX0, PX1, y - 0.25, y + 0.25, PZ0, PZ0 + 0.4, 0.08, sub=1.8)
        if y > bot + 8.6:
            A.box("hull_slate", PX0, PX1, y - 0.25, y + 0.25, PZ1 - 0.4, PZ1, 0.08, sub=1.8)
        if k % 2 == 0:
            for (x, n) in ((145.0, 1), (155.0, 1)):
                wall_tube(A, V(x, y + 1.5, PZ0 + 0.05), (0, 0, 1), 1.6, AMBER, 60.0)
                if y > bot + 8.6:
                    wall_tube(A, V(x, y + 1.5, PZ1 - 0.05), (0, 0, -1), 1.6, AMBER, 60.0)
        else:
            for z in (108.0, 120.0):
                wall_tube(A, V(PX0 + 0.05, y + 1.5, z), (1, 0, 0), 1.6, ICE, 50.0)
                wall_tube(A, V(PX1 - 0.05, y + 1.5, z), (-1, 0, 0), 1.6, ICE, 50.0)
        y += 3.0
        k += 1
    # cables and pipes down the back wall
    for (x, r, m) in ((143.0, 0.3, "hull_orange"), (143.8, 0.2, "hull_teal"), (157.0, 0.26, "hull_cream")):
        A.cyl(m, V(x, bot + 7.0, PZ1 - 0.7), V(x, F, PZ1 - 0.7), r, n=10, caps=(False, False), sub=2.2)
    for i, x in enumerate((148.0, 150.0, 152.0)):
        A.cyl("cast", V(x, bot + 7.0, PZ0 + 0.6), V(x, F, PZ0 + 0.6), 0.1, n=6, caps=(False, False), sub=3.0)
    # ---- the floors
    for (h, nm, big) in ((F - 9.0, "returns", "B1"), (F - 18.0, "complaints2", "B2"), (F - 27.0, "hr", "B3")):
        for (x, f, has) in ((PX0, (1, 0, 0), h in ops["w"]), (PX1, (-1, 0, 0), h in ops["e"])):
            if not has:
                continue
            alcove(A, V(x, h, 114.0), f)
            shutter_frame(A, V(x, h, 114.0), f, 4.4, 4.4)
            dec(A, nm, V(x + f[0] * 0.95, h + 5.5, 114.0), face((f[0], 0)), 0.8, "decals2", kind="sign", col=(1.9, 1.9, 1.9), lift=0.03)
            A.light("rect", V(x + f[0] * 1.6, h + 5.6, 114.0), WARM, 130.0, (f[0] * 0.5, -1, 0), 0.6, 3.6)
        dec(A, big, V(150.0, h + 1.5, PZ0 + 0.03), face((0, 1)), 2.3, "decals2")
        dec(A, big, V(150.0, h + 1.5, PZ1 - 0.03), face((0, -1)), 2.3, "decals2")
    dec(A, "B4", V(150.0, bot + 1.5, PZ0 + 0.03), face((0, 1)), 2.3, "decals2")
    # ---- the bottom: Scrap's door
    shutter_frame(A, V(150.0, bot, PZ1), (0, 0, -1), 6.0, 6.0, big=True)
    A.box("cast", 146.8, 153.2, bot + 7.2, bot + 8.6, PZ1 - 1.0, PZ1 - 0.6, 0.1)
    dec(A, "to_scrap", V(150.0, bot + 7.9, PZ1 - 1.04), face((0, -1)), 1.1, "decals2", kind="sign", col=(2.0, 2.0, 2.0), lift=0.02)
    A.light("rect", V(150.0, bot + 4.0, PZ1 - 1.4), SODIUM, 160.0, (0, -0.4, -1), 5.0, 4.0)
    for (x, z) in ((143.0, 107.0), (157.0, 107.0), (143.0, 121.0), (157.0, 121.0)):
        A.light("point", V(x, bot + 6.0, z), AMBER, 120.0, size=0.6)
    for y in (F - 4.0, F - 13.0, F - 22.0, F - 31.0):
        A.light("disk", V(150.0, y, 114.0), WARM, 360.0, (0, -1, 0), 3.0)
