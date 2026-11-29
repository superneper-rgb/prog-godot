# FOINT WAREHOUSE slice, second stretch: what moves in Sorting, the Machine Hall and Freight (the sorter's head, pistons, the gear, coupling rods, presses, volt drums, the carriage and its gate, the crane).
# Same rules as art_dyn.py, which calls build() here: each model is its own zone "dyn:<name>", built round its own origin, shaded only by itself.
import math
import numpy as np
from bkit import *
from parts import *
from art_dispatch import dec, face, flat, ATLAS

UPF = np.stack([V(1, 0, 0), V(0, 0, -1), UP], 1)       # a lathe's axis straight up
XF = np.stack([V(0, 0, 1), UP, V(-1, 0, 0)], 1)        # ... along -x


def zone(A, n):
    A.zone = "dyn:" + n


def leaf_vent(A):
    zone(A, "leaf_vent")
    for k in range(3):
        A.cbox("hull_red", V(0, -1.3 * (k + 0.5) / 3, 0), V(1.2, 0.2, 0.05), 0.05, uvoff=(0.4 * k, 0.3 * k), sub=1.2)
    A.cbox("trim", V(0, -1.22, 0.02), V(1.2, 0.08, 0.08), 0.03, strip=HAZARD, sub=1.2)


def sorter_head(A):
    """The sorter's head: a collar that turns round the tower, four reading arms, two great green eyes."""
    zone(A, "sorter_head")
    A.lathe("hull_yellow", V(0, 0, 0), UPF, [(4.0, -1.0), (4.9, -1.0), (5.3, -0.6), (5.3, 0.6), (4.9, 1.0), (4.0, 1.0)], 28, [0, 1, 0, 1, 0], sub=1.6)
    A.lathe("trim", V(0, -0.22, 0), UPF, [(5.33, 0.0), (5.33, 0.44)], 28, sub=9)
    A.lathe("cast", V(0, 1.0, 0), UPF, [(3.7, 0.0), (4.4, 0.0), (4.2, 0.5), (3.7, 0.5)], 28, [0, 1, 0], sub=9)
    for k in range(4):
        a = math.tau * k / 4
        d = V(math.cos(a), 0, math.sin(a))
        s = V(-math.sin(a), 0, math.cos(a))
        B = np.stack([s, UP, d], 1)
        # the arm: a shoulder, a tapering boom, a lamp head looking down
        A.cbox("hull_yellow", d * 5.6, V(1.0, 0.8, 0.7), 0.22, B=B)
        A.prism("hull_yellow", [(0.0, 0.6), (0.0, -0.6), (4.2, -0.25), (4.2, 0.25)], d * 6.0 - s * 0.35, np.stack([d, UP, s], 1), 0.7, side="hull_yellow")
        A.cyl("cast", d * 10.2 + UP * 0.5, d * 10.2 - UP * 0.5, 0.6, n=12, ch=0.1)
        A.cyl("hull_red", d * 10.2 - UP * 0.5, d * 10.2 - UP * 1.1, 0.5, 0.85, n=14, caps=(True, False), sub=9)
        A.cyl("glow", d * 10.2 - UP * 1.05, d * 10.2 - UP * 1.07, 0.78, n=14, caps=(False, True), sub=9, col=tuple(1.3 * v for v in (0.50, 0.80, 1.0)))
        for j in (-1, 1):
            bolt(A, d * 6.32 + s * j * 0.7 + UP * 0.45, d, 0.1)
            bolt(A, d * 6.32 + s * j * 0.7 - UP * 0.45, d, 0.1)
    for k in range(2):
        a = math.tau * k / 2 + math.pi / 4
        d = V(math.cos(a), 0, math.sin(a))
        G = np.stack([V(-math.sin(a), 0, math.cos(a)), UP, d], 1)
        # an eye: a fat socket, a lens
        A.lathe("hull_slate", d * 4.8, G, [(1.7, 0.0), (1.75, 0.5), (1.45, 1.0), (1.2, 1.05), (1.15, 0.7)], 22, [0, 1, 1, 0.5], sub=9)
        A.lathe("glow", d * 5.5, G, [(1.15, 0.0), (1.0, 0.26), (0.62, 0.46), (0.0, 0.54)], 22, None, sub=9, col=(0.05, 0.24, 0.36))
        A.lathe("glow", d * 5.98, G, [(0.46, 0.0), (0.3, 0.1), (0.0, 0.14)], 16, None, sub=9, col=tuple(3.0 * v for v in (0.72, 0.92, 1.0)))
        for j in range(8):
            b = math.tau * j / 8
            bolt(A, d * 5.36 + G[:, 0] * 1.6 * math.cos(b) + G[:, 1] * 1.6 * math.sin(b), d, 0.09)


def piston(A):
    zone(A, "piston")
    A.cbox("hull_yellow", V(0, -0.3, 0), V(1.4, 0.3, 1.4), 0.12, skip="Y", sub=1.0)
    A.cbox("floor_plate", V(0, -0.02, 0), V(1.28, 0.02, 1.28), 0.0, skip="y", sub=1.0)
    A.cbox("trim", V(0, -0.42, 0), V(1.44, 0.14, 1.44), 0.05, strip=HAZARD, sub=1.0)
    for s in (-1, 1):
        for t in (-1, 1):
            bolt(A, V(s * 1.12, 0.0, t * 1.12), UP, 0.1)
    A.cyl("cast", V(0, -0.6, 0), V(0, -1.2, 0), 1.0, 0.75, n=16, ch=0.08)
    A.cyl("steel", V(0, -1.1, 0), V(0, -13.0, 0), 0.6, n=16, caps=(False, False), sub=2.0)
    for k in range(4):
        a = math.tau * (k + 0.5) / 4
        A.prism("hull_yellow", [(0.0, 0.0), (0.7, 0.0), (0.0, -0.8)], V(0.62 * math.cos(a), -0.58, 0.62 * math.sin(a)) - V(-math.sin(a), 0, math.cos(a)) * 0.07, np.stack([V(math.cos(a), 0, math.sin(a)), UP, V(-math.sin(a), 0, math.cos(a))], 1), 0.14)


def gear(A):
    """The great gear, lying flat: top at the origin, 8 m round, teeth beyond that, a hub standing up in the middle."""
    zone(A, "gear")
    R = 8.0
    A.lathe("hull_yellow", V(0, 0, 0), UPF, [(6.6, -1.2), (R - 0.2, -1.2), (R, -1.0), (R, -0.2), (R - 0.2, -0.02), (6.6, -0.02)], 48, [0, 1, 0, 1, 0], sub=1.2)
    A.lathe("floor_plate", V(0, 0, 0), UPF, [(6.6, -0.04), (2.2, -0.04)], 48, sub=1.2)
    A.lathe("trim", V(0, 0.005, 0), UPF, [(6.9, 0.0), (6.5, 0.0)], 48, sub=9)
    A.lathe("cast", V(0, 0, 0), UPF, [(6.66, -0.04), (6.62, 0.03), (6.5, 0.04), (6.44, -0.04)], 48, [1, 0.4, 1], sub=9)
    A.lathe("cast", V(0, -1.2, 0), UPF, [(2.0, 0.0), (R - 0.3, 0.0)], 32, sub=2.0)
    for k in range(28):
        a = math.tau * k / 28
        d = V(math.cos(a), 0, math.sin(a))
        s = V(-math.sin(a), 0, math.cos(a))
        A.prism("hull_yellow", [(R - 0.1, -0.62), (R + 0.75, -0.36), (R + 0.75, 0.36), (R - 0.1, 0.62)], V(0, -1.1, 0), np.stack([d, s, UP], 1), 1.0, sub=2.0)
    # spokes let into the face, so you see it turn
    for k in range(6):
        a = math.tau * k / 6
        B = A.yaw(a)
        A.cbox("hull_yellow", B @ V(0, -0.03, 4.4), V(0.55, 0.05, 2.1), 0.04, B=B, skip="y", sub=1.2)
        for j in range(3):
            bolt(A, B @ V(0, 0.02, 3.0 + 1.4 * j), UP, 0.1)
        B2 = A.yaw(a + math.pi / 6)
        A.cbox("trim", B2 @ V(0, -0.02, 7.3), V(0.5, 0.03, 0.46), 0.02, B=B2, skip="y", strip=HAZARD)
    # the hub
    A.lathe("hull_yellow", V(0, 0, 0), UPF, [(2.2, -0.1), (2.2, 0.5), (1.9, 0.8), (1.5, 0.9), (1.5, 2.0), (1.2, 2.5), (0.0, 2.6)], 24, [0, 1, 0, 0, 1, 0], sub=1.0)
    A.lathe("trim", V(0, 0.12, 0), UPF, [(2.23, 0.0), (2.23, 0.3)], 24, sub=9)
    for k in range(8):
        a = math.tau * k / 8
        bolt(A, V(1.7 * math.cos(a), 0.84, 1.7 * math.sin(a)), UP, 0.13)
    for k in range(3):
        a = math.tau * k / 3
        glow(A, V(1.52 * math.cos(a), 1.45, 1.52 * math.sin(a)), V(0.12, 0.3, 0.12), AMBER, 1.6)
    A.cyl("cast", V(0, -1.2, 0), V(0, -3.4, 0), 2.4, 1.8, n=20, ch=0.1)


def rod(A):
    """A coupling rod, 9.6 m long, its walking face at the origin's height; its pins at z = +-2.9."""
    zone(A, "rod")
    A.cbox("hull_yellow", V(0, -0.35, 0), V(1.4, 0.33, 4.8), 0.16, skip="Y", sub=1.2)
    A.cbox("floor_plate", V(0, -0.02, 0), V(1.24, 0.02, 4.64), 0.0, skip="y", sub=1.2)
    for s in (-1, 1):
        A.cbox("trim", V(s * 1.42, -0.35, 0), V(0.04, 0.18, 4.6), 0.02, strip=HAZARD, sub=1.4)
        A.cbox("cast", V(0, -0.5, s * 4.7), V(1.2, 0.3, 0.3), 0.14)
        for z in (-2.9, 2.9):
            A.cyl("cast", V(s * 1.3, -0.45, z), V(s * 1.62, -0.45, z), 0.72, n=18, ch=0.08)
            A.cyl("steel", V(s * 1.6, -0.45, z), V(s * 2.2, -0.45, z), 0.34, n=14, ch=0.04)
            for k in range(6):
                a = math.tau * k / 6
                bolt(A, V(s * 1.62, -0.45 + 0.52 * math.sin(a), z + 0.52 * math.cos(a)), V(s, 0, 0), 0.07)
    for z in (-4.2, -1.4, 1.4, 4.2):
        for s in (-1, 1):
            bolt(A, V(s * 1.05, 0.0, z), UP, 0.09)
    for k in range(3):
        A.cbox("cast", V(0, -0.72, -3.2 + 3.2 * k), V(0.5, 0.12, 0.9), 0.06)
    A.lathe("trim", V(0, 0.0, 0), UPF, [(0.0, 0.004), (0.01, 0.004)], 6, sub=9)
    for s in (-1, 1):
        dec(A, "lane", V(0, 0.004, s * 2.2), flat(0.0), 1.1, "decals2", lift=0.006)


def drive_wheel(A):
    """A driven wheel, its axle along x, its crank pin 0.6 m off the middle toward +z; outer face +x."""
    zone(A, "drive_wheel")
    R = 2.4
    A.lathe("steel", V(0.3, 0, 0), XF, [(R - 0.34, 0.0), (R - 0.1, 0.0), (R, 0.08), (R, 0.5), (R - 0.1, 0.58), (R - 0.34, 0.58)], 32, [0, 1, 0, 1, 0], sub=9)
    A.lathe("hull_red", V(0.26, 0, 0), XF, [(R - 0.7, 0.0), (R - 0.34, 0.0), (R - 0.34, 0.5), (R - 0.7, 0.5)], 32, [0.4, 0, 0.4], sub=9)
    A.lathe("hull_red", V(0.32, 0, 0), XF, [(0.0, 0.0), (0.6, 0.0), (0.72, 0.1), (0.72, 0.56), (0.6, 0.64), (0.0, 0.64)], 20, [0, 1, 0, 1, 0], sub=9)
    for k in range(10):
        a = math.tau * k / 10
        d = V(0, math.sin(a), math.cos(a))
        A.bar("hull_red", d * 0.6, d * (R - 0.6), 0.26, 0.34, 0.06, up=V(1, 0, 0))
    # the counterweight, opposite the pin
    A.lathe("hull_yellow", V(0.3, 0, 0), XF, [(R - 1.0, 0.0), (R - 0.34, 0.0), (R - 0.34, 0.56), (R - 1.0, 0.56)], 32, [1, 0, 1], (True, True), sub=9, arc=(0.36, 0.64), phase=0.0)
    A.cyl("cast", V(-0.34, 0, 0.6), V(0.36, 0, 0.6), 0.4, n=14, ch=0.05)


def flywheel(A):
    zone(A, "flywheel")
    R = 6.5
    A.lathe("hull_yellow", V(0.6, 0, 0), XF, [(R - 0.9, 0.0), (R - 0.14, 0.0), (R, 0.14), (R, 1.06), (R - 0.14, 1.2), (R - 0.9, 1.2)], 44, [0, 1, 0, 1, 0], sub=1.6)
    A.lathe("trim", V(0.22, 0, 0), XF, [(R + 0.02, 0.0), (R + 0.02, 0.44)], 44, sub=9)
    for k in range(6):
        a = math.tau * k / 6
        d = V(0, math.sin(a), math.cos(a))
        A.bar("hull_slate", d * 0.8, d * (R - 0.7), 0.6, 0.9, 0.14, up=V(1, 0, 0), sub=1.6)
        A.cbox("trim", d * (R - 0.45) + V(0.62, 0, 0), V(0.03, 0.3, 0.3), 0.01, strip=HAZARD)
    A.lathe("cast", V(0.9, 0, 0), XF, [(0.0, 0.0), (1.1, 0.0), (1.35, 0.2), (1.35, 1.6), (1.1, 1.8), (0.0, 1.8)], 22, [0, 1, 0, 1, 0], sub=9)
    A.cyl("steel", V(-3.0, 0, 0), V(3.0, 0, 0), 0.5, n=14)


def press_head(A):
    """A press's head: its working face at the origin, its ram up through the crosshead."""
    zone(A, "press_head")
    A.cbox("hull_yellow", V(0, 1.4, 0), V(1.9, 1.0, 2.3), 0.22, sub=1.3)
    A.cbox("cast", V(0, 0.26, 0), V(1.84, 0.26, 2.24), 0.1, sub=1.3)
    A.cbox("trim", V(0, 0.66, 0), V(1.94, 0.22, 2.34), 0.06, strip=HAZARD, sub=1.3)
    A.cbox("steel", V(0, 0.03, 0), V(1.5, 0.03, 1.9), 0.0, skip="Y", sub=1.3)
    for s in (-1, 1):
        A.cbox("cast", V(s * 1.92, 1.4, 0), V(0.08, 0.5, 1.6), 0.05)
        for z in (-1.2, 0, 1.2):
            bolt(A, V(s * 2.0, 1.4, z), V(s, 0, 0), 0.14)
        A.cbox("cast", V(0, 1.6, s * 2.36), V(0.7, 0.7, 0.16), 0.08)
    A.cyl("cast", V(0, 2.4, 0), V(0, 2.9, 0), 1.0, 0.8, n=18, ch=0.08)
    A.cyl("steel", V(0, 2.8, 0), V(0, 9.0, 0), 0.62, n=18, caps=(False, True), sub=2.0)


def volt_drum(A):
    zone(A, "volt_drum")
    A.lathe("hull_yellow", V(0, 0, 0), UPF, [(0.3, 0.03), (0.44, 0.03), (0.5, 0.1), (0.5, 1.06), (0.44, 1.14), (0.0, 1.14)], 16, [0, 1, 0, 1, 0], sub=9)
    for y in (0.1, 0.86):
        A.lathe("cast", V(0, y, 0), UPF, [(0.5, 0.0), (0.54, 0.03), (0.54, 0.14), (0.5, 0.17)], 16, [1, 0, 1], sub=9)
    for s in (-1, 1):
        A.cyl("cast", V(s * 0.22, 1.12, 0), V(s * 0.22, 1.22, 0), 0.13, n=10, ch=0.03)
        A.cyl("glow", V(s * 0.22, 1.22, 0), V(s * 0.22, 1.32, 0), 0.07, n=8, caps=(False, True), sub=9, col=tuple(2.0 * v for v in (0.5, 0.9, 1.0)))
    A.lathe("glow", V(0, 1.145, 0), UPF, [(0.36, 0.0), (0.3, 0.0)], 16, sub=9, col=tuple(1.4 * v for v in (0.5, 0.9, 1.0)))
    for k in range(3):
        a = math.tau * k / 3
        F = np.stack([V(math.cos(a), 0, -math.sin(a)), UP, V(math.sin(a), 0, math.cos(a))], 1)
        dec(A, "bolt", F[:, 2] * 0.49 + UP * 0.54, F, 0.4, "decals2", lift=0.015)


def carriage(A):
    """The freight carriage: a deck 17.8 m square, its top at the origin, girders under it, a lamp post at each corner."""
    zone(A, "carriage")
    h = 8.9
    for i in range(6):
        for j in range(6):
            x0, z0 = -h + 0.6 + i * 2.767, -h + 0.6 + j * 2.767
            A.cbox("floor_plate", V(x0 + 1.383, -0.03, z0 + 1.383), V(1.37, 0.03, 1.37), 0.02, skip="y", uvoff=(0.7 * i, 0.9 * j), sub=1.5)
    A.cbox("cast", V(0, -0.34, 0), V(h - 0.5, 0.28, h - 0.5), 0.0, skip="Y", sub=3.0)
    for s in (-1, 1):
        A.cbox("hull_yellow", V(0, -0.5, s * (h - 0.28)), V(h, 0.58, 0.28), 0.14, sub=1.6)
        A.cbox("hull_yellow", V(s * (h - 0.28), -0.5, 0), V(0.28, 0.58, h - 0.5), 0.14, sub=1.6)
        A.cbox("trim", V(0, -0.02, s * (h - 0.9)), V(h - 0.8, 0.03, 0.3), 0.0, skip="y", strip=HAZARD, sub=1.6)
        A.cbox("trim", V(s * (h - 0.9), -0.02, 0), V(0.3, 0.03, h - 1.4), 0.0, skip="y", strip=HAZARD, sub=1.6)
        A.cbox("trim", V(0, -0.5, s * h), V(h - 0.4, 0.26, 0.05), 0.02, strip=BOLTS, sub=1.6)
        A.cbox("trim", V(s * h, -0.5, 0), V(0.05, 0.26, h - 0.4), 0.02, strip=BOLTS, sub=1.6)
        for k in range(3):
            A.bar("hull_slate", V(-h + 0.4, -1.0, -5.6 + 5.6 * k), V(h - 0.4, -1.0, -5.6 + 5.6 * k), 0.6, 0.9, 0.1, sub=2.2)
        for t in (-1, 1):
            c = V(s * (h - 0.6), 0, t * (h - 0.6))
            A.cbox("cast", c + UP * 0.35, V(0.5, 0.35, 0.5), 0.12, skip="y")
            A.cbox("hull_yellow", c + UP * 2.6, V(0.26, 2.0, 0.26), 0.08, sub=1.2)
            A.cbox("trim", c + UP * 1.3, V(0.29, 0.5, 0.29), 0.04, strip=HAZARD)
            A.cbox("cast", c + UP * 4.7, V(0.4, 0.2, 0.4), 0.1)
            d = norm(V(-s, 0, -t))
            A.cyl("hull_red", c + UP * 4.6 + d * 0.3, c + UP * 4.35 + d * 0.9, 0.2, 0.36, n=12, ch=0.03)
            A.cyl("glow", c + UP * 4.345 + d * 0.905, c + UP * 4.335 + d * 0.93, 0.31, n=12, caps=(False, True), sub=9, col=tuple(2.2 * v for v in WARM))
            # the shoe that grips the shaft's rail
            A.cbox("cast", c + V(s * 0.62, 0.9, t * 0.0) + UP * 0.2, V(0.2, 0.5, 0.4), 0.08)
            A.cyl("steel", c + V(s * 0.7, 1.1, -0.36), c + V(s * 0.7, 1.1, 0.36), 0.22, n=12)
    dec(A, "foint_big", V(0, 0.0, 1.6), flat(math.pi), 2.0, "decals2", lift=0.01)
    dec(A, "max_load", V(0, 0.0, -2.0), flat(math.pi), 0.8, "decals2", lift=0.01)
    for s in (-1, 1):
        dec(A, "hazard_tri", V(s * 5.6, 0.0, -5.4), flat(math.pi), 1.5, lift=0.01)


def car_gate(A):
    """Half of the carriage's gate, 9 m wide and 3 tall, its foot's middle at the origin."""
    zone(A, "car_gate")
    for y in (0.25, 1.6, 2.85):
        A.cbox("hull_yellow", V(0, y, 0), V(4.46, 0.13, 0.12), 0.05, sub=1.6)
    for k in range(13):
        x = -4.36 + 8.72 * k / 12
        A.cbox("hull_yellow", V(x, 1.55, 0), V(0.07, 1.3, 0.07), 0.02, skip="yY", sub=1.6)
    for s in (-1, 1):
        A.cbox("cast", V(s * 4.36, 1.55, 0), V(0.14, 1.5, 0.16), 0.05)
    A.cbox("trim", V(0, 1.0, 0.13), V(4.2, 0.24, 0.03), 0.01, strip=HAZARD, sub=1.6)
    A.cbox("trim", V(0, 1.0, -0.13), V(4.2, 0.24, 0.03), 0.01, strip=HAZARD, sub=1.6)
    dec(A, "keep_clear", V(0, 2.2, -0.16), face((0, -1)), 0.5, "decals2", lift=0.01)


def winch(A):
    zone(A, "winch")
    A.lathe("hull_yellow", V(1.2, 0, 0), XF, [(0.6, 0.0), (2.3, 0.0), (2.5, 0.14), (2.5, 0.4), (2.0, 0.5), (2.0, 1.9), (2.5, 2.0), (2.5, 2.26), (2.3, 2.4), (0.6, 2.4)], 28, [0, 1, 0, 1, 0, 1, 0, 1, 0], sub=1.2)
    for k in range(9):
        A.lathe("steel", V(0.62 - 0.14 * k, 0, 0), XF, [(2.0, 0.0), (2.07, 0.03), (2.07, 0.09), (2.0, 0.12)], 28, [1, 0, 1], sub=9)
    for s in (-1, 1):
        for k in range(5):
            a = math.tau * k / 5
            d = V(0, math.sin(a), math.cos(a))
            A.cbox("cast", d * 1.4 + V(s * 1.24, 0, 0), V(0.05, 0.36, 0.36), 0.02)
    A.cyl("cast", V(-1.9, 0, 0), V(1.9, 0, 0), 0.6, n=16, ch=0.08)


def crane(A):
    """The travelling crane's bridge, along x, 64 m: rails on top for the trolley (its own model), trucks at both ends."""
    zone(A, "crane")
    for s in (-1, 1):
        A.cbox("hull_yellow", V(0, 0.2, s * 1.5), V(31.2, 0.8, 0.34), 0.14, sub=3.0)
        A.cbox("trim", V(0, 0.2, s * 1.86), V(30.6, 0.26, 0.03), 0.01, strip=HAZARD, sub=3.0)
        A.cbox("steel", V(0, 1.06, s * 1.5), V(31.0, 0.06, 0.1), 0.02, sub=3.0)
        for k in range(16):
            A.cbox("cast", V(-30 + 4.0 * k, 0.2, s * 1.5), V(0.16, 0.86, 0.42), 0.04)
        A.cbox("hull_slate", V(s * 30.6, 0.1, 0), V(0.8, 1.0, 2.6), 0.2, sub=1.6)
        for t in (-1, 1):
            A.cyl("steel", V(s * 30.6 - 0.5, -0.9, t * 1.7), V(s * 30.6 + 0.5, -0.9, t * 1.7), 0.6, n=16, ch=0.06)
    dec(A, "foint_big", V(0, 0.2, 1.9), face((0, 1)), 1.2, "decals2", lift=0.02)
    dec(A, "foint_big", V(0, 0.2, -1.9), face((0, -1)), 1.2, "decals2", lift=0.02)


def crane_load(A):
    """The crane's trolley and the container hanging from it (origin: the bridge's middle height)."""
    zone(A, "crane_load")
    A.cbox("hull_red", V(0, 1.6, 0), V(1.5, 0.5, 1.9), 0.16)
    A.cyl("cast", V(-1.2, 1.5, 0), V(1.2, 1.5, 0), 0.5, n=14)
    for s in (-1, 1):
        for t in (-1, 1):
            A.cyl("cast", V(s * 0.9, 1.4, t * 0.6), V(s * 2.6, -3.1, t * 1.0), 0.05, n=6, caps=(False, False), sub=3.0)
    A.cbox("hull_yellow", V(0, -3.2, 0), V(3.2, 0.2, 1.3), 0.08)
    box_container(A, V(0, -6.4, 0), 0, "orange")


def box_container(A, foot, along_z, col):
    """A freight container 7 x 3 x 3, its foot at `foot`: corrugated sides, cast corner posts and rails, doors at one end."""
    m = "cont_" + col
    F = np.eye(3) if not along_z else np.stack([V(0, 0, 1), UP, V(-1, 0, 0)], 1)
    c = np.asarray(foot, np.float64) + UP * 1.5
    A.cbox(m, c, V(3.4, 1.42, 1.42), 0.05, B=F, uvoff=(0.0, 1.5), sub=1.6)
    for sx in (-1, 1):
        for sz in (-1, 1):
            A.cbox("cast", c + F @ V(sx * 3.36, 0, sz * 1.38), V(0.14, 1.5, 0.12), 0.05, B=F)
            A.cbox("cast", c + F @ V(sx * 3.3, 1.42, sz * 1.34), V(0.2, 0.09, 0.17), 0.03, B=F)
    for sy in (-1, 1):
        for sz in (-1, 1):
            A.cbox("cast", c + F @ V(0, sy * 1.43, sz * 1.42), V(3.3, 0.08, 0.09), 0.03, B=F, sub=1.8)
        for sx in (-1, 1):
            A.cbox("cast", c + F @ V(sx * 3.4, sy * 1.43, 0), V(0.1, 0.08, 1.3), 0.03, B=F)
    for k in range(4):
        z = -0.96 + 0.64 * k
        A.cyl("steel", c + F @ V(3.52, -1.3, z), c + F @ V(3.52, 1.3, z), 0.045, n=6, sub=3)
        A.cbox("cast", c + F @ V(3.54, -0.2, z), V(0.05, 0.1, 0.12), 0.02, B=F)


def build(A, layout):
    for f in (leaf_vent, sorter_head, piston, gear, rod, drive_wheel, flywheel, press_head, volt_drum, carriage, car_gate, winch, crane, crane_load):
        f(A)
