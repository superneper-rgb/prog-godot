# FOINT WAREHOUSE: CONTAINMENT (levels/fwh/fwh_vault.gd): a clean cold hall round one round vault. The vault's door and Batch 07 are the game's (art_dyn3.py).
from art_deep import *

X0, X1, Z0, Z1, F, G, CEIL = -28.0, 27.2, 142.0, 198.0, -22.0, -18.0, 2.0
C = V(-4.0, F, 170.0)
R = 9.0


def cell(A):
    """The vault: twelve chamfered wall slabs round a lit plinth, a stepped dome, the rail its door rolls along."""
    n = 12
    L = 2 * R * math.tan(math.pi / n)
    for k in range(n):
        a = math.tau * k / n
        o = V(math.cos(a), 0, math.sin(a))
        B = np.stack([V(-math.sin(a), 0, math.cos(a)) * -1.0, UP, o], 1)
        if k:
            A.cbox("hull_slate", C + o * R + UP * 4.0, V(L / 2 + 0.06, 4.0, 0.6), 0.2, B=B, skip="y", sub=1.6)
            A.cbox("trim", C + o * (R + 0.62) + UP * 1.0, V(L / 2 - 0.4, 0.3, 0.04), 0.02, B=B, strip=HAZARD, sub=1.6)
            A.cbox("cast", C + o * (R + 0.66) + UP * 4.2, V(0.9, 1.9, 0.14), 0.1, B=B)
            glow(A, C + o * (R + 0.82) + UP * 4.2, V(0.12, 1.5, 0.02), TURQ, 1.6, B)
            A.light("rect", C + o * (R + 1.4) + UP * 4.2, TURQ, 60.0, tuple(o), 0.6, 3.2)
            # inside: lit panels
            glow(A, C + o * (R - 0.64) + UP * 5.6, V(L / 2 - 0.9, 0.1, 0.02), ICE, 1.6, B)
        else:
            A.cbox("hull_slate", C + o * R + UP * 6.6, V(L / 2 + 0.06, 1.4, 0.6), 0.2, B=B, sub=1.6)
            dec(A, "batch", C + o * (R + 0.64) + UP * 6.6, face((1, 0)), 1.1, "decals3", lift=0.02)
        # the pillars between
        b = a + math.pi / n
        q = V(math.cos(b), 0, math.sin(b)) * (R / math.cos(math.pi / n))
        A.cyl("cast", C + q, C + q + UP * 8.2, 0.62, n=8, caps=(False, False), smooth=False, sub=1.6)
        A.cyl("hull_yellow", C + q, C + q + UP * 0.9, 0.86, 0.74, n=8, caps=(False, True), ch=0.06, smooth=False)
    A.lathe("hull_slate", C + UP * 8.0, UPF, [(R + 0.9, -0.1), (R + 0.9, 0.6), (R - 0.6, 1.4), (R - 2.4, 1.5), (R - 2.8, 2.4), (R - 5.4, 2.7), (0.0, 2.9)], 24, [1, 1, 0, 1, 0, 0], sub=2.0, smooth=False)
    A.lathe("trim", C + UP * 8.0, UPF, [(R + 0.94, 0.02), (R + 0.94, 0.5)], 24, sub=2.0)
    A.lathe("glow", C + UP * 9.42, UPF, [(R - 1.0, 0.0), (R - 1.3, 0.04)], 24, sub=9, col=tuple(1.6 * v for v in TURQ))
    A.lathe("wall_upper", C + UP * 7.95, UPF, [(0.0, 0.0), (R - 0.4, 0.0)], 24, sub=2.4)
    for k in range(6):
        a = math.tau * k / 6
        A.cyl("hull_slate", C + V(2.6 * math.cos(a), 10.4, 2.6 * math.sin(a)), V(C[0] + 2.6 * math.cos(a), CEIL, C[2] + 2.6 * math.sin(a)), 0.5, n=12, caps=(False, False), sub=2.4)
    # inside: the floor's rings, the plinth
    A.lathe("floor_plate", C + UP * 0.012, UPF, [(R - 0.6, 0.0), (0.0, 0.001)], 24, sub=1.6)
    A.lathe("trim", C + UP * 0.02, UPF, [(3.3, 0.0), (2.9, 0.0)], 32, sub=9)
    A.lathe("glow", C + UP * 0.02, UPF, [(2.5, 0.0), (2.36, 0.0)], 32, sub=9, col=tuple(1.6 * v for v in TURQ))
    A.lathe("hull_slate", C, UPF, [(1.5, 0.0), (1.5, 0.3), (1.1, 0.5), (1.0, 0.9), (1.2, 1.0), (1.2, 1.1), (0.0, 1.1)], 20, [1, 1, 0, 1, 1, 0], sub=9)
    A.lathe("glow", C + UP * 0.62, UPF, [(1.09, 0.0), (1.06, 0.1)], 20, sub=9, col=tuple(1.8 * v for v in TURQ))
    A.light("disk", C + UP * 7.6, ICE, 520.0, (0, -1, 0), 4.0)
    A.light("point", C + UP * 2.4, TURQ, 220.0, size=0.5)
    A.light("rect", C + V(R + 1.4, 3.0, 0), TURQ, 120.0, (1, 0, 0), 4.0, 4.0)
    # the rail its door rolls along, the pocket it ends in
    A.box("steel", C[0] + R - 0.5, C[0] + R + 0.5, F, F + 0.05, C[2] - 2.6, C[2] + 8.4, 0.0, sub=2.0)
    A.box("trim", C[0] + R + 0.5, C[0] + R + 0.9, F, F + 0.03, C[2] - 2.6, C[2] + 8.4, 0.0, strip=HAZARD, sub=2.0)
    A.box("trim", C[0] + R - 0.9, C[0] + R - 0.5, F, F + 0.03, C[2] - 2.6, C[2] + 8.4, 0.0, strip=HAZARD, sub=2.0)


def build(A, layout):
    A.zone = "vault"
    P = common(A, layout, "vault", F)
    for p in P:
        if p["style"] == "booth":
            booth(A, p, (("custody", -2.2, 0.72), ("shh", 2.4, 0.5)))
    cell(A)
    # rings painted on the floor round it
    for (r0, r1) in ((13.2, 12.8), (17.2, 17.0)):
        A.lathe("trim", V(C[0], F + 0.012, C[2]), UPF, [(r0, 0.0), (r1, 0.0)], 48, sub=9)
    # conduits from the vault to the walls
    for (x, z, n) in ((X0, 170.0, (1, 0)), (-4.0, Z0, (0, 1)), (-4.0, Z1, (0, -1))):
        for k in (-1, 0, 1):
            off = V(0, 0, 1.0 * k) if n[0] else V(1.0 * k, 0, 0)
            a = V(x, CEIL - 5.4, z) + off
            b = C + UP * 9.6 + off * 0.8
            A.pipe("hull_slate" if k else "hull_cream", [a, V(b[0], a[1], a[2]) if n[0] else V(a[0], a[1], b[2]), b], 0.34 if k else 0.24, 10, sub=2.4)
    # ---- the line: in, round to the panel, and from the vault to Outbound's door
    line_path(A, [V(28.0, F, 170.0), V(17.8, F, 170.0)])
    line_path(A, [V(14.0, F, 170.0), V(C[0] + R + 1.0, F, 170.0)])
    line_path(A, [V(8.0, F, 166.0), V(8.0, F, 160.0), V(4.0, F, 156.6), V(-10.0, F, 156.6), V(-18.0, F, 152.0), V(-22.0, F, 148.0), V(-22.0, F, 136.8)])
    studs(A, [V(-22.0, F, 148.0), V(-22.0, F, 143.0)], 3.0, 0.9, 5.0)
    mark(A, "num8", V(X1 - 0.05, F + 13.0, 170.0), (-1, 0), 5.0)
    mark(A, "vault", V(X0 + 0.05, F + 11.6, 170.0), (1, 0), 2.0)
    mark(A, "num8", V(X0 + 0.05, F + 11.0, 192.0), (1, 0), 4.4)
    mark(A, "vault", V(16.0, F + 11.0, Z0 + 0.05), (0, 1), 1.7)
    advert3(A, "ad10", V(18.0, F + 12.0, Z1 - 0.6), (0, -1), 4.2)
    advert3(A, "ad10", V(-16.0, F + 12.6, Z0 + 0.6), (0, 1), 4.2)
    for (x, z, s, n) in ((14, 160, 2.6, "stain"), (-18, 168, 2.8, "stain2"), (2, 186, 2.6, "stain"), (20, 176, 2.4, "stain2")):
        dec(A, n, V(x, F + 0.008, z), flat(x), s)
    bays(A, [(22, -10, 170), (18, -10, 154), (18, -10, 186), (12, -10, 163), (12, -10, 177), (4, -10, 151), (4, -10, 189), (-10, -10, 152), (-10, -10, 188), (-20, -10, 150), (-20, -10, 190), (-21, -10, 162), (-21, -10, 178), (-4, -8, 195)], CEIL, 720.0)
    for (x, n) in ((X0 + 1.4, (-1, 0.6, 0)), (X1 - 1.4, (1, 0.6, 0))):
        for z in (148.0, 170.0, 192.0):
            A.light("spot", V(x, F + 6.0, z), ICE, 380.0, n, 0.4, spot=110)
    for s in (-1, 1):
        A.light("spot", V(C[0] + R + 8.0, -6.0, C[2] + s * 6.0), ICE, 900.0, (-1.0, -0.9, -s * 0.4), 0.5, spot=70)
