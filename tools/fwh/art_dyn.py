# FOINT WAREHOUSE slice: what moves (doors' leaves, parcels, the cannons' loaders and recoil sleeves, the sorter drum, fans). Each model is its own zone "dyn:<name>", built round its own origin, shaded only
# by itself (occlusion in the vertices); the game lights it with real lamps.
import math
import numpy as np
from bkit import *
from parts import *
from art_dispatch import dec, face, flat, ATLAS


def zone(A, n):
    A.zone = "dyn:" + n


def leaf_sec(A):
    """A security shutter's leaf, 4.4 x 4.4, hanging from its top edge (origin), facing +z."""
    zone(A, "leaf_sec")
    n = 8
    for k in range(n):
        y = -4.4 * (k + 0.5) / n
        A.cbox("hull_orange", V(0, y, 0), V(2.2, 4.4 / n * 0.5 - 0.02, 0.09), 0.07, uvoff=(0.3 * k, 0.55 * k), sub=1.2)
    A.cbox("trim", V(0, -4.2, 0.02), V(2.2, 0.2, 0.13), 0.05, strip=HAZARD, sub=1.2)
    A.cbox("cast", V(0, -4.2, -0.1), V(2.2, 0.16, 0.06), 0.03)
    for s in (-1, 1):
        A.cbox("cast", V(s * 1.2, -3.0, 0.12), V(0.3, 0.1, 0.05), 0.03)
    dec(A, "unit", V(0, -2.1, 0.1), face((0, 1)), 0.7, lift=0.005)
    dec(A, "keep_clear", V(0, -3.5, 0.1), face((0, 1)), 0.34, lift=0.005)


def leaf_exit(A):
    """The big door's leaf, 6 x 6, hanging from its top edge, facing +z."""
    zone(A, "leaf_exit")
    for k in range(4):
        y = -6.0 * (k + 0.5) / 4
        A.cbox("hull_slate", V(0, y, 0), V(3.0, 0.74, 0.14), 0.12, uvoff=(0.7 * k, 0.4 * k), sub=1.3)
        for s in (-1, 1):
            A.cbox("cast", V(s * 2.2, y, 0.16), V(0.3, 0.6, 0.07), 0.05, skip="z")
            bolt(A, V(s * 2.2, y + 0.4, 0.23), V(0, 0, 1), 0.08)
            bolt(A, V(s * 2.2, y - 0.4, 0.23), V(0, 0, 1), 0.08)
    A.cbox("trim", V(0, -5.7, 0.03), V(3.0, 0.3, 0.2), 0.08, strip=HAZARD, sub=1.3)
    for k in range(3):
        dec(A, "arrow", V(0, -2.2 - 0.75 * k, 0.15), face((0, 1)), 0.9, lift=0.006)


def roof_leaf(A, side):
    """A leaf of the roof's security door, 5.2 x 7, foot centre at the origin, facing -z (out)."""
    zone(A, "roof_leaf_" + ("l" if side < 0 else "r"))
    A.cbox("hull_yellow", V(0, 3.5, 0), V(2.6, 3.5, 0.24), 0.12, sub=1.4)
    for y in (0.6, 2.5, 4.5, 6.4):
        A.cbox("cast", V(0, y, -0.27), V(2.5, 0.26, 0.06), 0.05, skip="Z", sub=1.4)
    for x in (-2.3, 2.3):
        A.cbox("cast", V(x, 3.5, -0.3), V(0.26, 3.4, 0.08), 0.06, skip="Z", sub=1.4)
    A.cbox("trim", V(-side * 2.42, 3.5, -0.36), V(0.14, 3.3, 0.04), 0.02, strip=HAZARD, sub=1.4)
    A.cbox("trim", V(0, 0.25, -0.34), V(2.5, 0.2, 0.06), 0.03, strip=HAZARD, sub=1.4)
    for y in (0.6, 2.5, 4.5, 6.4):
        for x in (-1.9, -0.6, 0.6, 1.9):
            bolt(A, V(x, y, -0.33), V(0, 0, -1), 0.1)
    for x in (-1.15, 1.15):
        A.cbox("hull_yellow", V(x, 3.5, -0.25), V(0.8, 0.7, 0.05), 0.04, skip="Z", uvoff=(1.0, 0.3))
        A.cbox("hull_yellow", V(x, 5.45, -0.25), V(0.8, 0.55, 0.05), 0.04, skip="Z", uvoff=(0.2, 1.3))
        A.cbox("hull_yellow", V(x, 1.55, -0.25), V(0.8, 0.55, 0.05), 0.04, skip="Z", uvoff=(1.7, 1.6))
    if side < 0:
        dec(A, "unit", V(0, 5.5, -0.31), face((0, -1)), 0.62, lift=0.005)
    else:
        dec(A, "num1", V(0, 5.5, -0.31), face((0, -1)), 0.9, lift=0.005)
    # the lock's half disc
    F = np.stack([V(1, 0, 0), V(0, -1, 0), V(0, 0, -1)], 1)
    A.lathe("steel", V(-side * 2.6, 3.5, -0.3), F, [(0.95, 0.0), (0.95, 0.12), (0.8, 0.18), (0.0, 0.18)], 24, [0.4, 1, 0], arc=(0.25, 0.75) if side < 0 else (-0.25, 0.25), sub=9) if False else None


def parcels(A):
    for nm, mat, sz, k in (("parcel_a", "pod_cream", (1.3, 0.95, 1.3), 0), ("parcel_b", "pod_teal", (1.1, 0.8, 1.2), 1), ("parcel_c", "pod_red", (1.2, 0.9, 1.0), 2)):
        zone(A, nm)
        pod(A, V(0, 0, 0), sz, 0.0, mat, k)
        dec(A, "lab%d" % (k + 1), V(0, sz[1] * 0.55, sz[2] / 2 + 0.05), face((0, 1)), 0.34, lift=0.01)
    for nm, mat, k in (("hang_a", "pod_cream", 0), ("hang_b", "pod_teal", 1), ("hang_c", "pod_red", 2)):
        zone(A, nm)
        pod(A, V(0, -3.6, 0), (1.7, 1.5, 1.9), 0.0, mat, k)
        A.bar("cast", V(0, -2.05, 0), V(0, -0.5, 0), 0.16, 0.16, 0.03)
        A.cbox("hull_yellow", V(0, -2.0, 0), V(0.14, 0.16, 0.7), 0.06)
        A.cbox("hull_yellow", V(0, -0.35, 0), V(0.3, 0.3, 0.5), 0.1)
        for s in (-1, 1):
            A.cyl("steel", V(s * 0.16, -0.3, 0.3), V(s * 0.34, -0.3, 0.3), 0.16, n=10)
            A.cyl("steel", V(s * 0.16, -0.3, -0.3), V(s * 0.34, -0.3, -0.3), 0.16, n=10)
        glow(A, V(0, -0.62, 0.52), V(0.1, 0.05, 0.02), AMBER, 1.6)


def loader(A):
    """The revolver loader: three cradles on a wheel, its axle along x, a parcel in each."""
    zone(A, "loader")
    A.cyl("cast", V(-2.1, 0, 0), V(2.1, 0, 0), 0.26, n=12, ch=0.06)
    for s in (-1, 1):
        G = np.stack([V(0, 0, s), UP, V(s, 0, 0)], 1)
        A.lathe("hull_yellow", V(s * 1.1, 0, 0), G, [(0.0, -0.1), (0.62, -0.1), (0.7, 0.0), (0.62, 0.12), (0.0, 0.12)], 14, [0, 1, 1, 0])
        for k in range(3):
            a = math.tau * k / 3
            o = V(s * 1.1, math.sin(a), math.cos(a))
            A.bar("hull_yellow", V(s * 1.1, 0.3 * math.sin(a), 0.3 * math.cos(a)), V(s * 1.1, 1.05 * math.sin(a), 1.05 * math.cos(a)), 0.22, 0.34, 0.06, up=V(1, 0, 0))
    for k in range(3):
        a = math.tau * k / 3
        c = V(0, 1.25 * math.sin(a), 1.25 * math.cos(a))
        B = np.stack([V(1, 0, 0), V(0, math.cos(a), -math.sin(a)), V(0, math.sin(a), math.cos(a))], 1)
        A.cbox("cast", c - B[:, 2] * 0.32, V(1.0, 0.5, 0.08), 0.04, B=B)
        A.cbox("cast", c - B[:, 1] * 0.5, V(1.0, 0.07, 0.36), 0.04, B=B)
        m = ["pod_cream", "pod_red", "pod_teal"][k]
        A.cbox(m, c + B[:, 2] * 0.06, V(0.72, 0.38, 0.34), 0.1, B=B)
        for s in (-1, 1):
            A.cbox("cast", c + B[:, 2] * 0.06 + V(s * 0.7, 0, 0), V(0.09, 0.42, 0.38), 0.07, B=B)


def sleeve(A):
    """The recoil sleeve round a launch tube, its axis +z."""
    zone(A, "sleeve")
    F = np.eye(3)
    A.lathe("hull_yellow", V(0, 0, 0), F, [(1.52, 0.0), (1.78, 0.14), (1.78, 1.5), (1.52, 1.66)], 22, [1, 0, 1], sub=1.0)
    A.lathe("trim", V(0, 0, 0.5), F, [(1.8, 0.0), (1.8, 0.5)], 22, sub=9)
    for k in range(4):
        a = math.tau * (k + 0.5) / 4
        d = V(math.cos(a), math.sin(a), 0)
        A.cyl("cast", d * 1.95 + V(0, 0, 0.3), d * 1.95 + V(0, 0, 2.0), 0.2, n=10, ch=0.05)
        A.cyl("steel", d * 1.95 + V(0, 0, -1.6), d * 1.95 + V(0, 0, 0.3), 0.11, n=8)
        A.cbox("cast", d * 1.84 + V(0, 0, 0.9), V(0.3, 0.3, 0.3), 0.08)


def drum(A):
    """The sorter: a turning tower of parcels, 7 m round, standing in its bearings from y -2.2 to 23.6 (origin at y 0 on its axis)."""
    zone(A, "drum")
    F = np.stack([V(1, 0, 0), V(0, 0, -1), UP], 1)
    A.lathe("cast", V(0, -2.2, 0), F, [(5.2, 0.0), (5.2, 25.6)], 24, sub=3.2)
    rings = (-1.6, 2.6, 6.8, 11.0, 15.2, 19.4, 23.0)
    for i, y in enumerate(rings):
        A.lathe("hull_yellow", V(0, y, 0), F, [(5.2, -0.34), (6.7, -0.34), (7.0, -0.1), (7.0, 0.22), (6.7, 0.4), (5.2, 0.4)], 24, [0, 1, 0, 1, 0], sub=2.4)
        A.lathe("trim", V(0, y - 0.06, 0), F, [(7.02, -0.02), (7.02, 0.24)], 24, sub=9)
        for k in range(24):
            a = math.tau * k / 24
            if k % 2 == 0:
                glow(A, V(6.86 * math.cos(a), y + 0.34, 6.86 * math.sin(a)), V(0.08, 0.05, 0.08), [ROSEV, AMBER][i % 2], 1.8)
    n = 12
    for k in range(n):
        a = math.tau * k / n
        d = V(math.cos(a), 0, math.sin(a))
        s = V(-math.sin(a), 0, math.cos(a))
        B = np.stack([s, UP, d], 1)
        A.cbox("hull_slate", d * 6.3 + UP * 10.7, V(0.22, 12.4, 0.5), 0.1, B=B, skip="yY", sub=3.0)
        a2 = a + math.pi / n
        d2 = V(math.cos(a2), 0, math.sin(a2))
        for i in range(6):
            y = rings[i] + 0.4
            h = rings[i + 1] - 0.34 - y
            if (k * 5 + i * 3) % 7 == 0:
                glow(A, d2 * 5.28 + UP * (y + h * 0.5), V(0.5, 0.06, 0.02), (0.52, 0.42, 0.95), 0.9, np.stack([V(-d2[2], 0, d2[0]), UP, d2], 1))
                continue
            m = ["pod_cream", "pod_teal", "pod_red", "pod_cream", "pod_teal"][(k * 2 + i) % 5]
            G = np.stack([V(-d2[2], 0, d2[0]), UP, d2], 1)
            hh = h * (0.36 if (k + i) % 3 else 0.44)
            A.cbox(m, d2 * 5.9 + UP * (y + hh), V(1.14, hh, 0.62), 0.16, B=G, uvoff=(0.3 * k, 0.2 * i), sub=1.6)
            A.cbox("cast", d2 * 5.9 + UP * (y + hh) + G[:, 0] * 1.0, V(0.16, hh + 0.03, 0.66), 0.08, B=G)
            A.cbox("cast", d2 * 5.9 + UP * (y + hh) - G[:, 0] * 1.0, V(0.16, hh + 0.03, 0.66), 0.08, B=G)
            glow(A, d2 * 6.54 + UP * (y + hh * 1.5) + G[:, 0] * 0.5, V(0.1, 0.05, 0.02), [CYAN, AMBER, CYAN][(k + i) % 3], 1.4, G)


ROSEV = (0.52, 0.42, 0.95)


def fan(A):
    zone(A, "fan")
    for k in range(5):
        a = math.tau * k / 5
        B = A.yaw(a)
        tilt = np.array([[1, 0, 0], [0, math.cos(0.5), -math.sin(0.5)], [0, math.sin(0.5), math.cos(0.5)]])
        A.cbox("hull_slate", B @ V(0.62, 0, 0), V(0.42, 0.03, 0.24), 0.02, B=B @ tilt)
    A.cyl("cast", V(0, -0.1, 0), V(0, 0.1, 0), 0.22, n=10, ch=0.03)


def build(A, layout):
    leaf_sec(A)
    leaf_exit(A)
    roof_leaf(A, -1)
    roof_leaf(A, 1)
    parcels(A)
    loader(A)
    sleeve(A)
    drum(A)
    fan(A)
    import art_dyn2
    art_dyn2.build(A, layout)
    import art_props
    art_props.build(A, layout)
    import art_dyn3
    art_dyn3.build(A, layout)
