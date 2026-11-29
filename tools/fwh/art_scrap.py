# FOINT WAREHOUSE: the SCRAP CRANES (levels/fwh/fwh_scrap.gd): a deep hall over a shredder's throat, heaps of what FOINT dropped, crane runways under the roof. What swings and turns is the game's (art_dyn3.py).
from art_deep import *

X0, X1, Z0, Z1, PIT, CEIL, TOP, LOW = 96.0, 182.0, 137.0, 190.0, -40.0, 12.0, -10.0, -18.0


def heap(A, x, z, r, h, seed):
    """A heap of scrap: a low cone of tumbled plates."""
    rng = np.random.default_rng(seed)
    A.lathe("cast", V(x, PIT, z), UPF, [(r, 0.0), (r * 0.7, h * 0.45), (r * 0.3, h * 0.8), (0.0, h)], 9, smooth=False, sub=3.0)
    for k in range(26):
        a, q = rng.uniform(0, math.tau), rng.uniform(0.1, 0.95)
        y = h * (1 - q) * 0.95
        A.cbox(["cont_teal", "hull_red", "steel", "cont_cream", "hull_slate", "cont_orange"][k % 6], V(x + r * q * math.cos(a), PIT + y + 0.3, z + r * q * math.sin(a)), V(rng.uniform(0.4, 1.4), rng.uniform(0.2, 0.7), rng.uniform(0.4, 1.4)), 0.12, B=A.yaw(rng.uniform(0, 6)) @ np.array([[1, 0, 0], [0, math.cos(0.5), -math.sin(0.5)], [0, math.sin(0.5), math.cos(0.5)]]), sub=2.4)


def build(A, layout):
    A.zone = "scrap"
    P = common(A, layout, "scrap", PIT)
    # ---- the pit: heaps, and the shredder's throat burning between them
    for (x, z, r, h, s) in ((120, 148, 9.0, 9.0, 1), (172, 168, 9.0, 11.0, 2), (166, 144, 8.0, 8.0, 3), (134, 184, 8.0, 8.0, 4), (106, 182, 8.0, 9.0, 5), (110, 142, 7.0, 7.0, 6), (168, 185, 7.0, 8.0, 7)):
        heap(A, x, z, r, h, s)
    for (z, w) in ((156.0, 2.4), (171.0, 3.2)):
        A.quad("glow", V(X0, PIT + 0.1, z + w), V(X1, PIT + 0.1, z + w), V(X1, PIT + 0.1, z - w), V(X0, PIT + 0.1, z - w), uvs=[(0, 0)] * 4, kind="glow", sub=3.0, col=(0.05, 0.75, 0.9))
        for s in (-1, 1):
            A.box("hull_slate", X0, X1, PIT, PIT + 1.6, z + s * (w + 0.9) - 0.9, z + s * (w + 0.9) + 0.9, 0.3, skip="y", sub=3.2)
            A.box("trim", X0, X1, PIT + 1.2, PIT + 1.64, z + s * (w + 0.06) - 0.1, z + s * (w + 0.06) + 0.1, 0.0, strip=HAZARD, sub=3.2)
        for k in range(5):
            A.light("rect", V(X0 + 9.0 + 17.0 * k, PIT + 1.2, z), (0.16, 0.8, 1.0), 2200.0, (0, 1, 0), 2 * w, 15.0)
    # ---- crane runways, hooks' rails
    for x in (138.0, 150.0, 162.0):
        A.box("hull_yellow", x - 0.4, x + 0.4, CEIL - 3.4, CEIL - 2.2, Z0, Z1, 0.14, sub=2.6)
        A.box("trim", x - 0.44, x + 0.44, CEIL - 3.1, CEIL - 2.6, Z0 + 0.2, Z1 - 0.2, 0.0, strip=HAZARD, sub=2.6)
    for z in (171.0, 148.0):
        A.box("hull_yellow", X0, 138.0, CEIL - 3.4, CEIL - 2.2, z - 0.4, z + 0.4, 0.14, sub=2.6)
    # ---- the crane driver's cabin behind the pocket
    A.box("hull_cream", 165.0, 170.0, -9.6, -5.6, 149.4, 155.2, 0.3, sub=1.5)
    for k in range(3):
        A.box("cast", 164.9, 165.1, -8.4, -6.6, 149.9 + 1.8 * k, 151.3 + 1.8 * k, 0.06)
        glow(A, V(164.88, -7.5, 150.6 + 1.8 * k), V(0.02, 0.7, 0.56), WARM, 0.6)
    pylon(A, V(167.5, 0, 152.3), PIT, -9.6, 1.0, 0.8, "hull_slate", 8)
    advert3(A, "ad12", V(X1 - 0.6, 0.0, 160.0), (-1, 0), 5.0)
    # ---- rails where there is no way off
    for (p, q) in ((V(143.1, TOP, 137.2), V(143.1, TOP, 140.9)), (V(156.9, TOP, 137.2), V(156.9, TOP, 140.9)), (V(156.9, -12.0, 167.2), V(156.9, -12.0, 174.9)), (V(143.2, -12.0, 174.9), V(156.9, -12.0, 174.9)), (V(96.2, LOW, 163.7), V(99.2, LOW, 163.7)), (V(96.2, LOW, 176.3), V(99.2, LOW, 176.3)), (V(163.9, -9.4, 149.2), V(163.9, -9.4, 155.4))):
        rail(A, p, q)
    # ---- the line
    line_path(A, [V(150.0, TOP, 124.0), V(150.0, TOP, 140.9)])
    line_path(A, [V(150.0, -12.0, 167.1), V(150.0, -12.0, 169.4), V(148.4, -12.0, 171.0), V(143.1, -12.0, 171.0)])
    line_path(A, [V(99.3, LOW, 170.0), V(96.0, LOW, 170.0)])
    mark(A, "num6", V(X1 - 0.05, 2.0, 176.0), (-1, 0), 5.0)
    mark(A, "scrap", V(126.0, 2.0, Z0 + 0.05), (0, 1), 2.4)
    mark(A, "num6", V(170.0, 0.0, Z0 + 0.05), (0, 1), 5.0)
    mark(A, "scrap", V(X0 + 0.05, -2.0, 182.0), (1, 0), 2.0)
    mark(A, "jaws", V(120.0, -6.0, Z1 - 0.05), (0, -1), 1.6)
    for (x, z, y) in ((150, 137, TOP), (148, 170, -12.0)):
        dec(A, "stain", V(x, y + 0.008, z), flat(x), 2.4)
    bays(A, [(150, 2.0, 139.0), (150, 1.0, 148.5), (150, 0.4, 159.5), (150, 0.0, 171.0), (136, 0.0, 171.0), (126, -1.0, 171.0), (118.4, -1.6, 171.0), (108.4, -2.4, 170.0), (102.0, -3.0, 170.0), (98.0, -6.0, 170.0), (161.0, 2.0, 152.0)], CEIL, 620.0)
    A.light("point", V(150.0, TOP + 3.0, 128.0), ICE, 60.0, size=0.6)
