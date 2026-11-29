# FOINT WAREHOUSE: RECLAMATION (levels/fwh/fwh_reclaim.gd): the works floor, the gallery, the two reclaimers (their toothed rolls are the game's), the inspector's booth.
from art_deep import *

X0, X1, Z0, Z1, G, F, CEIL = 36.0, 94.4, 140.0, 200.0, -18.0, -22.0, 2.0


def reclaimer(A, x0, x1):
    """One of the two machines down the middle: a walkable roof at G, throats both sides for the rolls, a stack to the ceiling."""
    z0, z1 = 165.0, 175.0
    floor(A, "floor_plate", x0, x1, z0, z1, G)
    for (p, q, d) in (((x0, z0), (x1, z0), (0, -1)), ((x1, z1), (x0, z1), (0, 1)), ((x0, z1), (x0, z0), (-1, 0)), ((x1, z0), (x1, z1), (1, 0))):
        nosing(A, p, q, d, G, 0.95, True, TURQ)
    A.box("hull_slate", x0 + 0.1, x1 - 0.1, F, G - 0.6, z0 + 1.6, z1 - 1.6, 0.2, skip="yY", sub=1.8)
    for s, z in ((-1, z0), (1, z1)):
        # the throat the rolls turn in
        A.box("hull_slate", x0 + 0.1, x1 - 0.1, F + 3.1, G - 0.5, min(z, z - s * 1.7), max(z, z - s * 1.7), 0.16, skip="Y", sub=1.6)
        A.box("cast", x0 + 0.1, x1 - 0.1, F, F + 0.5, min(z, z - s * 1.7), max(z, z - s * 1.7), 0.1, skip="y", sub=1.6)
        for x in (x0 + 0.35, (x0 + x1) / 2, x1 - 0.35):
            A.box("hull_yellow", x - 0.35, x + 0.35, F, G - 0.5, min(z - s * 0.0, z - s * 1.8), max(z + s * 0.1, z - s * 1.8), 0.12, skip="yY", sub=1.6)
        A.box("trim", x0 + 0.2, x1 - 0.2, F + 3.14, F + 3.5, min(z, z + s * 0.06), max(z, z + s * 0.06), 0.0, strip=HAZARD, sub=1.6)
        for x in (x0 + 3.4, x1 - 3.4):
            glow(A, V(x, F + 1.7, z - s * 1.62), V(2.6, 1.0, 0.02), TURQ, 0.35)
            A.light("rect", V(x, F + 1.7, z + s * 0.6), TURQ, 46.0, (0, 0, s), 4.0, 1.6)
        dec(A, "jaws", V((x0 + x1) / 2 + 3.0, F + 3.75 - 0.05, z + s * 0.03), face((0, s)), 0.36, "decals3")
    for (x, s) in ((x0, -1), (x1, 1)):
        A.box("hull_slate", min(x, x - s * 0.5), max(x, x - s * 0.5), F, G - 0.5, z0 + 0.4, z1 - 0.4, 0.14, skip="yY", sub=1.8)
        A.box("trim", min(x, x + s * 0.06), max(x, x + s * 0.06), F + 0.8, F + 1.5, z0 + 0.8, z1 - 0.8, 0.0, strip=HAZARD, sub=1.8)
    c = V((x0 + x1) / 2, 0, 170.0)
    A.lathe("cast", V(c[0], G, c[2]), UPF, [(1.9, 0.0), (1.9, 0.4), (1.4, 0.8)], 20, [1, 1], sub=9)
    A.cyl("hull_slate", V(c[0], G + 0.7, c[2]), V(c[0], CEIL, c[2]), 1.3, n=18, caps=(False, False), sub=2.2)
    for k in range(4):
        A.cyl("cast", V(c[0], G + 3.5 + 4.0 * k, c[2]), V(c[0], G + 3.9 + 4.0 * k, c[2]), 1.42, n=18, ch=0.08)


def build(A, layout):
    A.zone = "reclaim"
    P = common(A, layout, "reclaim", F)
    for p in P:
        if p["style"] == "booth":
            booth(A, p, (("inspect", -2.2, 0.72), ("all_final", 2.6, 0.5)))
    reclaimer(A, 66.6, 79.0)
    reclaimer(A, 49.6, 62.0)
    # ---- hoppers high on the walls, a scrap chute feeding each machine
    for (x, z, s) in ((72.8, Z0, 1), (55.8, Z1, -1)):
        a, b = V(x, -6.0, z + s * 1.0), V(x, G + 8.0, 170.0 - s * 2.4)
        A.box("hull_red", x - 2.4, x + 2.4, -8.0, -2.0, min(z, z + s * 3.4), max(z, z + s * 3.4), 0.3, sub=1.8)
        A.bar("hull_slate", a, b, 2.2, 1.0, 0.16, sub=2.2)
        A.bar("trim", a + V(1.15, 0.3, 0), b + V(1.15, 0.3, 0), 0.1, 0.4, 0.02, strip=HAZARD, sub=2.2)
        A.bar("trim", a + V(-1.15, 0.3, 0), b + V(-1.15, 0.3, 0), 0.1, 0.4, 0.02, strip=HAZARD, sub=2.2)
    # ---- the line
    path = [V(96.0, G, 170.0), V(93.0, G, 170.0), V(91.4, G, 168.4), V(91.4, G, 163.0), V(91.4, F, 150.0), V(90.0, F, 148.0), V(86.0, F, 148.6), V(80.0, F, 157.0), V(78.0, F, 160.0), V(48.0, F, 160.0), V(44.0, F, 163.0), V(42.0, F, 168.4), V(40.4, F, 170.0), V(28.0, F, 170.0)]
    line_path(A, path)
    studs(A, path[3:5], 3.0, 1.6, 5.0)
    studs(A, path[8:10], 4.0, 0.62, 5.0)
    mark(A, "num7", V(X1 - 0.05, F + 13.0, 152.0), (-1, 0), 5.0)
    mark(A, "reclaim", V(84.0, F + 10.4, Z1 - 0.05), (0, -1), 1.9)
    mark(A, "reclaim", V(X0 + 0.05, F + 11.0, 184.0), (1, 0), 1.9)
    mark(A, "num7", V(46.0, F + 11.0, Z0 + 0.05), (0, 1), 4.6)
    advert3(A, "ad9", V(X0 + 0.6, F + 13.0, 154.0), (1, 0), 4.6)
    advert3(A, "ad12", V(68.0, F + 12.0, Z1 - 0.6), (0, -1), 4.2)
    for (x, z, s, n) in ((84, 156, 3.0, "stain"), (70, 160, 2.6, "stain2"), (54, 158, 2.8, "stain"), (46, 176, 2.6, "stain2"), (64, 170, 3.0, "stain"), (72, 188, 2.4, "stain2"), (56, 190, 2.6, "stain")):
        dec(A, n, V(x, F + 0.008, z), flat(x), s)
    for (x, z, a) in ((82, 160, 0.4), (60, 160, 1.5), (46, 168, 0.1), (74, 180, 1.4), (60, 192, 1.2)):
        dec(A, "skid", V(x, F + 0.01, z), flat(a), 6.0, w=0.7)
    bays(A, [(90, -9, 170), (88, -11, 152), (88, -11, 188), (76, -11, 150), (76, -11, 190), (62, -11, 151), (62, -11, 189), (48, -11, 150), (48, -11, 190), (72.8, -10.4, 164), (55.8, -10.4, 176), (64.3, -11, 170), (42, -11, 160), (42, -11, 180), (72.8, -10.4, 176), (55.8, -10.4, 164)], CEIL, 640.0)
    for (x, n) in ((X0 + 1.4, (-1, 0.6, 0)), (X1 - 1.4, (1, 0.6, 0))):
        for z in (150.0, 190.0):
            A.light("spot", V(x, F + 6.0, z), ICE, 380.0, n, 0.4, spot=110)
