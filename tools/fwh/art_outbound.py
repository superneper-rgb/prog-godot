# FOINT WAREHOUSE: OUTBOUND (levels/fwh/fwh_outbound.gd): a shaft round the parcel lift, landings on brackets up its walls. The Slag Compactor and the piston are the game's (art_dyn3.py, art_dyn2.py).
from art_deep import *

X0, X1, Z0, Z1, F, BASE, CEIL = -34.0, 2.0, 100.0, 136.0, -22.0, -44.0, 16.0
LX0, LX1, LZ0, LZ1 = -20.0, -12.0, 114.0, 122.0


def lift(A):
    """The parcel lift up the middle: a square tower, a lit slot up each face with parcels standing in it, ribs, the number of every floor it passes."""
    cx, cz = (LX0 + LX1) / 2, (LZ0 + LZ1) / 2
    h = 4.0
    A.sub = 2.0
    for (nx, nz) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        f = V(nx, 0, nz)
        r = np.cross(UP, f)
        Fm = np.stack([r, UP, f], 1)
        c = V(cx, 0, cz)
        for s in (-1, 1):
            side = "x+" if nx > 0 else ("x-" if nx < 0 else ("z+" if nz > 0 else "z-"))
            at = (cx + nx * h) if nx else (cz + nz * h)
            mid = cz if nx else cx
            a0, a1 = (mid + 1.3, mid + h) if s > 0 else (mid - h, mid - 1.3)
            wall(A, side, at, a0, a1, [(BASE, CEIL, "wall_dock", F)])
        A.cbox("cast", c + f * (h - 0.9) + UP * (BASE + CEIL) / 2, V(1.3, (CEIL - BASE) / 2, 0.06), 0.0, B=Fm, skip="yz", sub=3.0)
        for s in (-1, 1):
            A.cbox("hull_yellow", c + f * (h - 0.1) + r * s * 1.4 + UP * (BASE + CEIL) / 2, V(0.2, (CEIL - BASE) / 2, 0.34), 0.06, B=Fm, skip="y", sub=2.4)
            glow(A, c + f * (h - 0.78) + r * s * 1.1 + UP * (F + CEIL) / 2, V(0.05, (CEIL - F) / 2, 0.02), TURQ, 1.2, Fm)
        y = BASE + 2.0
        k = 0
        while y < CEIL - 2:
            pod(A, c + f * (h - 0.4) * 1.0 + UP * y, (1.5, 1.2, 0.9), math.atan2(nx, nz), ["pod_teal", "pod_cream", "pod_red"][k % 3], k)
            A.cbox("cast", c + f * (h - 0.45) + UP * (y - 0.1), V(1.2, 0.1, 0.5), 0.03, B=Fm)
            y += 5.0
            k += 1
        for yy in range(int(F) + 2, int(CEIL) - 2, 7):
            A.light("rect", c + f * (h + 0.4) + UP * yy, TURQ, 60.0, tuple(f), 2.2, 4.0)
    for yy in range(int(BASE) + 4, int(CEIL), 6):
        A.box("hull_slate", LX0 - 0.16, LX1 + 0.16, yy - 0.3, yy + 0.3, LZ0 - 0.16, LZ1 + 0.16, 0.1, skip="yY", sub=2.0)
    A.sub = 1.25
    dec(A, "no_up", V(cx + 2.65, F + 4.6, LZ1 + 0.04), face((0, 1)), 0.3, "decals3")


def build(A, layout):
    A.zone = "outbound"
    P = common(A, layout, "outbound", BASE)
    lift(A)
    for p in P:
        if p["style"] == "landing" and p["o"].get("hang"):
            x0, x1, y0, y1, z0, z1 = p["b"]
            d = [(x0 - X0, ("x", X0)), (X1 - x1, ("x", X1)), (z0 - Z0, ("z", Z0)), (Z1 - z1, ("z", Z1))]
            d.sort(key=lambda t: t[0])
            bracket(A, x0, x1, z0, z1, y1, d[0][1])
            if y1 < -1.0 and p["o"]["id"] != "OL0":
                A.light("point", V((x0 + x1) / 2, y1 - 2.0, (z0 + z1) / 2), TURQ, 26.0, size=0.4)
        if p["kind"] == "piston":
            import art_machine
            x, y, z = p["at"]
            art_machine.PIT, old = BASE, art_machine.PIT
            art_machine.piston_house(A, x, y, z)
            art_machine.PIT = old
    for (p, q) in ((V(-27.9, F, 127.7), V(-27.9, F, 135.9)),):
        rail(A, p, q)
    # ---- the line, where he lands
    line_path(A, [V(-22.0, F, 136.8), V(-22.0, F, 132.0), V(-20.4, F, 130.4), V(-15.5, F, 130.4)])
    line_path(A, [V(-31.4, 0.0, 101.0), V(-31.4, 0.0, 115.4), V(-32.4, 0.0, 117.0), V(-34.0, 0.0, 118.0)])
    for (x0, z0, x1, z1, y) in ((-12.7, 130.3, -8.5, 130.3, -20.9), (-5.5, 129.8, -1.1, 129.8, -19.8), (-3.9, 104.0, 1.0, 104.0, -17.4), (-11.3, 104.0, -7.1, 104.0, -15.2), (-18.7, 104.4, -14.3, 104.4, -14.0), (-26.3, 104.4, -21.9, 104.4, -11.8), (-31.4, 103.0, -31.4, 112.3, -10.2), (-31.0, 121.9, -31.0, 125.9, -6.6),
                                (-30.6, 129.1, -30.6, 134.0, -5.4), (-21.7, 131.4, -16.7, 131.4, -4.8), (-13.1, 130.8, -9.1, 130.8, -2.8), (-3.2, 126.3, -3.2, 130.9, -1.8), (-4.1, 103.8, 1.0, 103.8, 0.0), (-13.3, 103.6, -7.9, 103.6, 0.0), (-25.3, 103.6, -17.5, 103.6, 0.0)):
        line_path(A, [V(x0, y, z0), V(x1, y, z1)])
    mark(A, "num9", V(X1 - 0.05, -8.0, 130.0), (-1, 0), 5.0)
    mark(A, "outbound", V(X1 - 0.05, -14.4, 113.0), (-1, 0), 2.0)
    mark(A, "compact", V(-16.0, -11.0, Z1 - 0.05), (0, -1), 2.2)
    mark(A, "outbound", V(-18.0, 6.0, Z0 + 0.05), (0, 1), 2.4)
    mark(A, "no_up", V(X0 + 0.05, -14.0, 112.0), (1, 0), 1.4)
    mark(A, "num9", V(X0 + 0.05, 7.0, 128.0), (1, 0), 4.6)
    advert3(A, "ad11", V(-8.0, 4.4, Z1 - 0.6), (0, -1), 4.2)
    advert3(A, "ad11", V(-24.0, -14.6, Z0 + 0.6), (0, 1), 4.0)
    # ---- light: a lamp over every step of the climb, red from what comes up
    for (x, y, z) in ((-22, -14, 131), (-10.6, -13.6, 130), (-3, -12.4, 129.6), (-1, -11.6, 118), (-1, -9.6, 104), (-9.2, -7.4, 104), (-16.4, -6.4, 104.4), (-24, -4.0, 104.4), (-31.2, -2.8, 107.6), (-31, -1.6, 117.2), (-31, 2.0, 124), (-30.6, 3.0, 132), (-19.2, 4.0, 131.4), (-11.0, 5.4, 130.8), (-3.2, 6.6, 128.6), (-3.2, 7.4, 117),
                      (-1.2, 8.6, 103.8), (-10.6, 8.6, 103.6), (-21.4, 8.6, 103.6), (-31.4, 8.6, 110.0)):
        A.light("disk", V(x, y, z), ICE, 300.0, (0, -1, 0), 1.2)
        n = min(((abs(x - X0), (1, 0)), (abs(x - X1), (-1, 0)), (abs(z - Z0), (0, 1)), (abs(z - Z1), (0, -1))))[1]
        w = V(X0 if n[0] > 0 else (X1 if n[0] < 0 else x), y + 0.5, Z0 if n[1] > 0 else (Z1 if n[1] < 0 else z))
        A.bar("cast", w, V(x, y + 0.3, z), 0.16, 0.16, 0.04, sub=2.2)
        A.lathe("hull_yellow", V(x, y + 0.16, z), np.stack([V(1, 0, 0), V(0, 0, 1), V(0, -1, 0)], 1), [(0.1, -0.2), (0.3, 0.0), (0.5, 0.24), (0.5, 0.32)], 12, [1, 0, 1], sub=9)
        A.cyl("glow", V(x, y - 0.1, z), V(x, y - 0.12, z), 0.44, n=12, caps=(False, True), sub=9, col=tuple(2.2 * v for v in ICE))
    for (x, z) in ((-30, 108), (-2, 108), (-30, 130), (-2, 130)):
        A.light("point", V(x, F - 14.0, z), RED, 900.0, size=3.0)
    for k in range(3):
        A.light("disk", V(-16.0, CEIL - 1.0, 106.0 + 12.0 * k), ICE, 700.0, (0, -1, 0), 3.0)
