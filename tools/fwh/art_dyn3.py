# FOINT WAREHOUSE: what moves in the third stretch (Scrap, Reclamation, Containment, Outbound, the Yard). Called by art_dyn's build; the same rules.
import math
import numpy as np
from bkit import *
from parts import *
from parts2 import UPF
from art_dispatch import dec, face, flat

XF = np.stack([V(0, 0, 1), UP, V(-1, 0, 0)], 1)
TURQ = (0.16, 0.92, 1.0)


def zone(A, n):
    A.zone = "dyn:" + n


def hook_load(A):
    """A container hanging from a crane, 4.6 x 7 x 2.8, its walkable roof at the origin; the cables go up out of sight."""
    zone(A, "hook_load")
    A.cbox("floor_plate", V(0, -0.06, 0), V(2.3, 0.06, 3.5), 0.03, skip="y", sub=1.4)
    A.cbox("cont_teal", V(0, -1.5, 0), V(2.2, 1.3, 3.4), 0.06, sub=1.6)
    for sx in (-1, 1):
        for sz in (-1, 1):
            A.cbox("cast", V(sx * 2.2, -1.5, sz * 3.4), V(0.14, 1.36, 0.14), 0.05)
            A.cyl("cast", V(sx * 2.1, -0.1, sz * 3.3), V(sx * 0.9, 13.0, sz * 1.0), 0.06, n=6, caps=(False, False), sub=4.0)
            A.cbox("hull_yellow", V(sx * 2.1, 0.1, sz * 3.3), V(0.22, 0.2, 0.22), 0.06)
        A.cbox("trim", V(sx * 2.3, -0.2, 0), V(0.05, 0.2, 3.4), 0.02, strip=HAZARD, sub=1.4)
    for sz in (-1, 1):
        A.cbox("trim", V(0, -0.2, sz * 3.5), V(2.2, 0.2, 0.05), 0.02, strip=HAZARD, sub=1.4)
        A.cbox("trim", V(0, 0.005, sz * 3.2), V(2.1, 0.01, 0.2), 0.0, skip="y", strip=HAZARD, sub=1.4)
        for k in range(3):
            glow(A, V(-1.2 + 1.2 * k, -0.46, sz * 3.54), V(0.3, 0.05, 0.02), TURQ, 1.7)
    for s in (-1, 1):
        dec(A, "foint", V(s * 2.22, -1.5, 0), face((s, 0)), 1.2, "decals3", lift=0.02)
    A.cbox("hull_yellow", V(0, 13.2, 0), V(1.4, 0.4, 1.5), 0.14)
    A.cyl("cast", V(0, 13.4, 0), V(0, 24.0, 0), 0.12, n=6, caps=(False, False), sub=6.0)
    A.cbox("trim", V(0, 13.2, 0), V(1.43, 0.2, 1.53), 0.03, strip=HAZARD)


def magnet(A):
    """A lifting magnet laid flat, turning: a disc 4.6 m across its radius, its top at the origin."""
    zone(A, "magnet")
    A.lathe("hull_yellow", V(0, 0, 0), UPF, [(3.0, -1.6), (4.3, -1.4), (4.6, -1.1), (4.6, -0.2), (4.4, 0.0)], 32, [1, 0, 1, 1], sub=1.4)
    A.lathe("floor_plate", V(0, 0, 0), UPF, [(4.4, 0.0), (0.0, 0.002)], 32, sub=1.2)
    A.lathe("trim", V(0, 0, 0), UPF, [(4.62, -0.9), (4.62, -0.4)], 32, sub=9)
    A.lathe("cast", V(0, 0, 0), UPF, [(0.9, 0.0), (0.9, 0.34), (0.7, 0.44), (0.0, 0.44)], 18, [1, 1, 0], sub=9)
    for k in range(8):
        a = math.tau * k / 8
        d = V(math.cos(a), 0, math.sin(a))
        A.cbox("steel", d * 2.8 + UP * 0.015, V(0.14, 0.015, 1.1), 0.0, B=A.yaw(math.pi / 2 - a), skip="y")
        glow(A, d * 4.0 + UP * 0.012, V(0.14, 0.012, 0.14), TURQ, 1.8)
    for k in range(3):
        a = math.tau * k / 3
        d = V(math.cos(a), 0, math.sin(a))
        A.cyl("cast", d * 4.2, d * 0.4 + UP * 11.0, 0.06, n=6, caps=(False, False), sub=4.0)
    A.cyl("cast", V(0, 11.0, 0), V(0, 24.0, 0), 0.14, n=6, caps=(False, False), sub=6.0)
    A.lathe("glow", V(0, -1.62, 0), UPF, [(0.0, 0.0), (3.0, 0.0)], 24, sub=9, col=tuple(0.7 * v for v in TURQ))


def wreck(A):
    """A crushed wreck in a cradle on a ram, its top at the origin, 3.2 m square."""
    zone(A, "wreck")
    rng = np.random.default_rng(4)
    for k in range(7):
        w, d = rng.uniform(1.1, 1.5), rng.uniform(1.1, 1.5)
        y = -0.2 - 0.26 * k
        A.cbox(["cont_teal", "hull_red", "steel", "cont_cream", "cont_orange"][k % 5], V(rng.uniform(-0.1, 0.1), y, rng.uniform(-0.1, 0.1)), V(min(1.55, w + 0.2), 0.17, min(1.55, d + 0.2)), 0.07, B=A.yaw(rng.uniform(-0.1, 0.1)), uvoff=(0.3 * k, 0.7 * k))
    A.cbox("floor_plate", V(0, -0.03, 0), V(1.5, 0.03, 1.5), 0.02, skip="y")
    for s in (-1, 1):
        A.cbox("trim", V(s * 1.42, 0.005, 0), V(0.12, 0.012, 1.5), 0.0, skip="y", strip=HAZARD)
        A.cbox("hull_yellow", V(s * 1.5, -1.2, 0), V(0.16, 1.1, 0.4), 0.06)
        A.cbox("hull_yellow", V(0, -1.2, s * 1.5), V(0.4, 1.1, 0.16), 0.06)
        glow(A, V(s * 1.67, -0.6, 0), V(0.02, 0.1, 0.24), TURQ, 1.8)
        glow(A, V(0, -0.6, s * 1.67), V(0.24, 0.1, 0.02), TURQ, 1.8)
    A.cbox("hull_yellow", V(0, -2.2, 0), V(1.6, 0.22, 1.6), 0.1)
    A.cyl("steel", V(0, -8.0, 0), V(0, -2.3, 0), 0.5, n=14, caps=(False, False), sub=2.0)
    A.cyl("hull_slate", V(0, -26.0, 0), V(0, -8.0, 0), 0.9, n=12, caps=(False, False), sub=3.0)
    A.cyl("cast", V(0, -8.4, 0), V(0, -7.8, 0), 1.1, n=14, ch=0.1)


def claw(A):
    """A scrap grab with something in it, on its cable (origin: the grab's head)."""
    zone(A, "claw")
    A.lathe("hull_yellow", V(0, 0, 0), UPF, [(0.5, -0.5), (1.2, -0.2), (1.2, 0.5), (0.6, 0.9), (0.0, 0.9)], 18, [1, 0, 1, 0], sub=9)
    A.cyl("cast", V(0, 0.8, 0), V(0, 16.0, 0), 0.1, n=6, caps=(False, False), sub=5.0)
    for k in range(5):
        a = math.tau * k / 5
        d = V(math.cos(a), 0, math.sin(a))
        A.bar("cast", d * 0.9 + UP * -0.2, d * 2.2 + UP * -1.6, 0.36, 0.3, 0.08)
        A.bar("steel", d * 2.2 + UP * -1.6, d * 1.0 + UP * -3.4, 0.3, 0.24, 0.06)
    A.cbox("cont_orange", V(0, -2.0, 0), V(1.2, 0.8, 0.9), 0.2, B=A.yaw(0.4))
    A.cbox("cont_teal", V(0.3, -2.6, 0.2), V(0.9, 0.5, 1.1), 0.16, B=A.yaw(1.2))
    glow(A, V(0, 0.3, 1.22), V(0.3, 0.12, 0.02), RED, 1.8)


def shred_roll(A):
    """A reclaimer's toothed roll, 5.6 m along x."""
    zone(A, "shred_roll")
    A.cyl("cast", V(-2.8, 0, 0), V(2.8, 0, 0), 1.0, n=16, ch=0.1, sub=1.6)
    for i in range(7):
        for k in range(6):
            a = math.tau * (k + 0.5 * (i % 2)) / 6
            d = V(0, math.sin(a), math.cos(a))
            A.cbox("steel", V(-2.4 + 0.8 * i, 0, 0) + d * 1.15, V(0.26, 0.22, 0.22), 0.1, B=np.stack([V(1, 0, 0), d, np.cross(V(1, 0, 0), d)], 1))
    for s in (-1, 1):
        A.cyl("hull_yellow", V(s * 2.8, 0, 0), V(s * 3.0, 0, 0), 1.2, n=18, ch=0.08)


def vault_leaf(A):
    """The vault's round door, facing +x, its middle at the origin; it rolls aside."""
    zone(A, "vault_leaf")
    F = np.stack([V(0, 0, -1), UP, V(1, 0, 0)], 1)
    A.lathe("hull_slate", V(-0.6, 0, 0), F, [(0.0, 0.0), (2.2, 0.0), (2.5, 0.3), (2.5, 0.9), (2.2, 1.2), (1.9, 1.2), (1.8, 1.0), (0.9, 1.0), (0.8, 1.3), (0.0, 1.3)], 32, [0, 1, 0, 1, 0, 1, 0, 1, 0], sub=1.2)
    A.lathe("trim", V(-0.2, 0, 0), F, [(2.53, 0.0), (2.53, 0.4)], 32, sub=9)
    A.lathe("glow", V(0.43, 0, 0), F, [(1.2, 0.0), (1.36, 0.0)], 32, sub=9, col=tuple(1.7 * v for v in TURQ))
    for k in range(10):
        a = math.tau * k / 10
        d = V(0, math.sin(a), math.cos(a))
        bolt(A, V(0.6, 0, 0) + d * 2.05, V(1, 0, 0), 0.14)
        A.cyl("steel", d * 2.4, d * 2.72, 0.16, n=8)
    for k in range(3):
        a = math.tau * k / 3
        d = V(0, math.sin(a), math.cos(a))
        A.bar("hull_yellow", V(0.75, 0, 0), V(0.75, 0, 0) + d * 1.5, 0.22, 0.2, 0.06, up=V(1, 0, 0))
        A.sphere("hull_yellow", V(0.78, 0, 0) + d * 1.55, 0.2, 10, 8)


def batch(A):
    """BATCH 07: a fat canister in a handled cage, something turquoise in it. Its foot at the origin."""
    zone(A, "batch")
    for y in (0.0, 0.96):
        A.lathe("hull_slate", V(0, y, 0), UPF, [(0.0, 0.0), (0.42, 0.0), (0.46, 0.05), (0.46, 0.2), (0.4, 0.26), (0.0, 0.26)], 18, [0, 1, 0, 1, 0], sub=9)
        A.lathe("trim", V(0, y + 0.05, 0), UPF, [(0.47, 0.0), (0.47, 0.14)], 18, sub=9)
    A.cyl("glow", V(0, 0.24, 0), V(0, 0.98, 0), 0.3, n=16, caps=(False, False), sub=9, col=tuple(2.0 * v for v in TURQ))
    for k in range(4):
        a = math.tau * (k + 0.5) / 4
        A.cyl("cast", V(0.38 * math.cos(a), 0.2, 0.38 * math.sin(a)), V(0.38 * math.cos(a), 1.0, 0.38 * math.sin(a)), 0.05, n=8, caps=(False, False))
    A.ring("steel", V(0, 1.34, 0), np.stack([V(1, 0, 0), UP, V(0, 0, 1)], 1), 0.16, 0.035, 16, 6)
    dec(A, "batch", V(0, 1.09, 0.47), face((0, 1)), 0.14, "decals3", lift=0.012)


def compactor(A):
    """The Slag Compactor: what fills the shaft from wall to wall, round the lift in its middle (10 m square hole). Its face at the origin: jaws, red heat between them, rams under it."""
    zone(A, "compactor")
    H, h = 17.8, 4.6
    A.sub = 2.4
    for (x0, x1, z0, z1) in ((-H, H, -H, -h), (-H, H, h, H), (-H, -h, -h, h), (h, H, -h, h)):
        A.box("cast", x0, x1, -4.0, -0.8, z0, z1, 0.2, sub=3.0)
        A.box("hull_slate", x0 + 0.1, x1 - 0.1, -0.9, -0.3, z0 + 0.1, z1 - 0.1, 0.1, skip="y", sub=3.0)
    A.sub = 1.25
    for s in (-1, 1):
        A.box("hull_yellow", -H, H, -2.6, 0.5, s * (H - 0.5) - 0.5, s * (H - 0.5) + 0.5, 0.2, sub=2.4)
        A.box("hull_yellow", s * (H - 0.5) - 0.5, s * (H - 0.5) + 0.5, -2.6, 0.5, -H + 1.0, H - 1.0, 0.2, sub=2.4)
        A.box("trim", -h - 0.5, h + 0.5, -2.0, 0.3, s * (h + 0.25) - 0.25, s * (h + 0.25) + 0.25, 0.06, strip=HAZARD, sub=2.0)
        A.box("trim", s * (h + 0.25) - 0.25, s * (h + 0.25) + 0.25, -2.0, 0.3, -h, h, 0.06, strip=HAZARD, sub=2.0)
        A.box("trim", -H + 1.0, H - 1.0, 0.46, 0.54, s * (H - 0.5) - 0.4, s * (H - 0.5) + 0.4, 0.0, skip="y", strip=HAZARD, sub=2.4)
    # rows of teeth, the heat between them
    for i in range(9):
        z = -15.2 + 3.8 * i
        for k in range(9):
            x = -15.2 + 3.8 * k
            if abs(x) < h + 1.6 and abs(z) < h + 1.6:
                continue
            A.prism("steel", [(-1.3, -0.4), (1.3, -0.4), (0.0, 1.5)], V(x, 0, z - 0.8), np.eye(3), 1.6)
            A.cbox("cast", V(x, -0.2, z), V(1.5, 0.24, 1.1), 0.1, skip="y")
    for i in range(10):
        z = -17.1 + 3.8 * i
        for (x0, x1) in (((-H + 1.0, -h - 0.6), (h + 0.6, H - 1.0)) if abs(z) < h + 0.8 else ((-H + 1.0, H - 1.0),)):
            if abs(z) < H - 0.8:
                A.quad("glow", V(x0, -0.27, z + 0.4), V(x1, -0.27, z + 0.4), V(x1, -0.27, z - 0.4), V(x0, -0.27, z - 0.4), uvs=[(0, 0)] * 4, kind="glow", sub=99, col=(2.0, 0.2, 0.1))
    for (x, z) in ((-11, -11), (11, -11), (-11, 11), (11, 11)):
        A.cyl("steel", V(x, -18.0, z), V(x, -4.0, z), 1.6, n=16, caps=(False, False), sub=3.0)
        A.cyl("cast", V(x, -5.4, z), V(x, -4.0, z), 2.4, n=16, ch=0.2)


def yard_gate(A):
    """Half of the Yard's gate: 4.4 m along z, 6 m tall, its foot's middle at the origin."""
    zone(A, "yard_gate")
    for y in (0.3, 3.0, 5.8):
        A.cbox("hull_yellow", V(0, y, 0), V(0.14, 0.16, 2.2), 0.05, sub=1.6)
    for k in range(9):
        A.cbox("hull_slate", V(0, 3.0, -2.1 + 4.2 * k / 8), V(0.06, 2.8, 0.06), 0.02, skip="yY", sub=1.6)
    for s in (-1, 1):
        A.cbox("cast", V(0, 3.0, s * 2.16), V(0.18, 3.0, 0.14), 0.05, sub=1.6)
        A.cbox("trim", V(s * 0.16, 1.6, 0), V(0.03, 0.3, 2.0), 0.01, strip=HAZARD, sub=1.6)


# ---- the Foreman's arena in the Yard (2026-11-25, after the original warehouse's apron: perches, a traverse between them, lift decks, the cargo it drops)

def _rim(A, hx, hz, y, glow_k=1.6):
    """A platform's rim at top y: a cast lip, a hazard band under it, a turquoise strip along each side so it reads at night."""
    for (c, h) in ((V(0, y - 0.12, hz), V(hx, 0.12, 0.08)), (V(0, y - 0.12, -hz), V(hx, 0.12, 0.08)), (V(hx, y - 0.12, 0), V(0.08, 0.12, hz)), (V(-hx, y - 0.12, 0), V(0.08, 0.12, hz))):
        A.cbox("cast", c, h, 0.05)
    for (c, h) in ((V(0, y - 0.38, hz + 0.02), V(hx - 0.1, 0.13, 0.05)), (V(0, y - 0.38, -hz - 0.02), V(hx - 0.1, 0.13, 0.05)), (V(hx + 0.02, y - 0.38, 0), V(0.05, 0.13, hz - 0.1)), (V(-hx - 0.02, y - 0.38, 0), V(0.05, 0.13, hz - 0.1))):
        A.cbox("trim", c, h, 0.02, strip=HAZARD)
    for s in (-1, 1):
        glow(A, V(0, y - 0.6, s * (hz + 0.04)), V(hx * 0.7, 0.04, 0.02), TURQ, glow_k)
        glow(A, V(s * (hx + 0.04), y - 0.6, 0), V(0.02, 0.04, hz * 0.7), TURQ, glow_k)


def fm_perch(A):
    """A firing perch: a 4 x 4 deck 2.6 m up on four braced legs, its foot's middle at the origin."""
    zone(A, "fm_perch")
    A.box("floor_plate", -2.0, 2.0, 2.3, 2.6, -2.0, 2.0, 0.05, sub=1.4)
    _rim(A, 2.0, 2.0, 2.6)
    A.box("hull_slate", -1.85, 1.85, 1.95, 2.3, -1.85, 1.85, 0.06, skip="Y", sub=1.6)
    for sx in (-1, 1):
        for sz in (-1, 1):
            A.cbox("cast", V(sx * 1.6, 1.0, sz * 1.6), V(0.17, 1.0, 0.17), 0.05, skip="y")
            A.cbox("hull_yellow", V(sx * 1.6, 0.12, sz * 1.6), V(0.32, 0.12, 0.32), 0.05, skip="y")
    for s in (-1, 1):
        A.bar("cast", V(-1.6, 0.3, s * 1.6), V(1.6, 1.9, s * 1.6), 0.1, 0.1, 0.02)
        A.bar("cast", V(s * 1.6, 0.3, -1.6), V(s * 1.6, 1.9, 1.6), 0.1, 0.1, 0.02)
    glow(A, V(0, 1.93, 0), V(0.9, 0.02, 0.9), (0.5, 0.85, 1.0), 0.5)


def fm_step(A):
    """A boarding step: a 3 x 3 steel block 1.3 m high with a tread plate, its foot's middle at the origin."""
    zone(A, "fm_step")
    A.box("hull_slate", -1.45, 1.45, 0.0, 1.05, -1.45, 1.45, 0.08, skip="y", sub=1.6)
    A.box("floor_plate", -1.5, 1.5, 1.05, 1.3, -1.5, 1.5, 0.05, sub=1.4)
    _rim(A, 1.5, 1.5, 1.3, 1.3)
    for sx in (-1, 1):
        for sz in (-1, 1):
            A.cbox("hull_yellow", V(sx * 1.42, 0.5, sz * 1.42), V(0.16, 0.5, 0.16), 0.05, skip="y")


def fm_deck(A):
    """A lift deck, 6 x 6: its top at the origin. Under it, bellows and four rams that go down into its pit (they show as it rises, up to 1.8 m)."""
    zone(A, "fm_deck")
    A.box("floor_plate", -3.0, 3.0, -0.3, 0.0, -3.0, 3.0, 0.05, sub=1.4)
    _rim(A, 3.0, 3.0, 0.0, 1.8)
    for k in range(4):
        y = -0.5 - 0.42 * k
        A.box("hull_slate", -2.75 + 0.06 * (k % 2), 2.75 - 0.06 * (k % 2), y - 0.36, y, -2.75 + 0.06 * (k % 2), 2.75 - 0.06 * (k % 2), 0.12, skip="yY", sub=1.6)
    for sx in (-1, 1):
        for sz in (-1, 1):
            A.cyl("steel", V(sx * 2.2, -2.2, sz * 2.2), V(sx * 2.2, -0.3, sz * 2.2), 0.16, n=10, caps=(False, False))
            A.cyl("cast", V(sx * 2.2, -0.55, sz * 2.2), V(sx * 2.2, -0.3, sz * 2.2), 0.26, n=10, caps=(True, False))
    for s in (-1, 1):
        A.cbox("trim", V(0, 0.004, s * 2.55), V(2.6, 0.004, 0.22), 0.0, skip="y", strip=HAZARD)
        A.cbox("trim", V(s * 2.55, 0.004, 0), V(0.22, 0.004, 2.3), 0.0, skip="y", strip=HAZARD)


def fm_pit(A):
    """The lift deck's pit frame, flush with the yard: a cast kerb round 6.3 m, a lamp post at two corners."""
    zone(A, "fm_pit")
    for (c, h) in ((V(0, 0.04, 3.18), V(3.3, 0.04, 0.15)), (V(0, 0.04, -3.18), V(3.3, 0.04, 0.15)), (V(3.18, 0.04, 0), V(0.15, 0.04, 3.05)), (V(-3.18, 0.04, 0), V(0.15, 0.04, 3.05))):
        A.cbox("cast", c, h, 0.03, skip="y")
    for (sx, sz) in ((-1, -1), (1, 1)):
        A.cbox("hull_yellow", V(sx * 3.45, 0.7, sz * 3.45), V(0.12, 0.7, 0.12), 0.04, skip="y")
        A.cbox("cast", V(sx * 3.45, 1.45, sz * 3.45), V(0.18, 0.08, 0.18), 0.03)
        glow(A, V(sx * 3.45, 1.62, sz * 3.45), V(0.1, 0.1, 0.1), TURQ, 1.8)


def fm_rail(A):
    """The traverse's track between two perches: two I-beams 12 m along x on two posts, their tops 2.2 m up, its middle's foot at the origin."""
    zone(A, "fm_rail")
    for s in (-1, 1):
        A.box("hull_slate", -6.0, 6.0, 1.95, 2.2, s * 1.2 - 0.18, s * 1.2 + 0.18, 0.03, sub=2.0)
        A.box("cast", -6.0, 6.0, 1.86, 1.95, s * 1.2 - 0.26, s * 1.2 + 0.26, 0.02, sub=2.0)
        A.box("trim", -6.0, 6.0, 2.0, 2.15, s * 1.2 + 0.18, s * 1.2 + 0.2, 0.0, strip=HAZARD, sub=2.0)
    for x in (-3.2, 3.2):
        A.cbox("cast", V(x, 0.93, 0), V(0.2, 0.93, 1.45), 0.05, skip="y")
        A.cbox("hull_yellow", V(x, 0.1, 0), V(0.4, 0.1, 1.6), 0.04, skip="y")
        glow(A, V(x, 1.4, 1.47), V(0.12, 0.3, 0.02), TURQ, 1.4)
        glow(A, V(x, 1.4, -1.47), V(0.12, 0.3, 0.02), TURQ, 1.4)


def fm_traverse(A):
    """The traverse: a 3 x 4 cart riding the rails, its top at the origin."""
    zone(A, "fm_traverse")
    A.box("floor_plate", -1.5, 1.5, -0.3, 0.0, -2.0, 2.0, 0.05, sub=1.4)
    _rim(A, 1.5, 2.0, 0.0, 1.9)
    for s in (-1, 1):
        A.box("hull_yellow", -1.4, 1.4, -0.62, -0.3, s * 1.2 - 0.3, s * 1.2 + 0.3, 0.06)
        for x in (-0.9, 0.9):
            A.cyl("cast", V(x, -0.55, s * 1.2 - 0.36), V(x, -0.55, s * 1.2 + 0.36), 0.2, n=12, ch=0.03)
    A.cbox("cast", V(1.3, 0.5, 1.8), V(0.08, 0.5, 0.08), 0.02, skip="y")
    A.cbox("hull_yellow", V(1.3, 1.06, 1.8), V(0.14, 0.08, 0.14), 0.03)
    glow(A, V(1.3, 1.2, 1.8), V(0.1, 0.07, 0.1), (1.0, 0.55, 0.15), 2.0)


def fm_cargo(A):
    """A freight crate the Foreman drops: 4 x 4, 1.2 high, its foot's middle at the origin; a platform while it lies there."""
    zone(A, "fm_cargo")
    A.cbox("cont_orange", V(0, 0.6, 0), V(1.92, 0.52, 1.92), 0.08, sub=1.6)
    A.box("floor_plate", -1.95, 1.95, 1.08, 1.2, -1.95, 1.95, 0.04, sub=1.4)
    for sx in (-1, 1):
        for sz in (-1, 1):
            A.cbox("cast", V(sx * 1.88, 0.6, sz * 1.88), V(0.14, 0.6, 0.14), 0.04)
    for s in (-1, 1):
        A.cbox("steel", V(0, 0.6, s * 0.9), V(1.96, 0.54, 0.08), 0.02, skip="y")
        A.cbox("trim", V(0, 0.16, s * 1.95), V(1.7, 0.1, 0.03), 0.01, strip=HAZARD)
        A.cbox("trim", V(s * 1.95, 0.16, 0), V(0.03, 0.1, 1.7), 0.01, strip=HAZARD)
        dec(A, "foint", V(s * 1.95, 0.66, -0.9), face((s, 0)), 0.5, "decals3", lift=0.02)


def build(A, layout):
    for f in (hook_load, magnet, wreck, claw, shred_roll, vault_leaf, batch, compactor, yard_gate, fm_perch, fm_step, fm_deck, fm_pit, fm_rail, fm_traverse, fm_cargo):
        f(A)
    # ---- small props (FwhProps)
    rng = np.random.default_rng(9)
    for nm, w, d in (("bale_a", 0.8, 0.6), ("bale_b", 0.75, 0.75)):
        zone(A, nm)
        for k in range(5):
            A.cbox(["cont_teal", "steel", "hull_red", "cont_cream", "cont_orange"][(k * 2 + int(w * 10)) % 5], V(rng.uniform(-0.04, 0.04), 0.12 + 0.24 * k, rng.uniform(-0.04, 0.04)), V(w - rng.uniform(0.0, 0.08), 0.14, d - rng.uniform(0.0, 0.08)), 0.06, B=A.yaw(rng.uniform(-0.05, 0.05)), uvoff=(0.4 * k, 0.3 * k))
        for s in (-1, 1):
            A.cbox("cast", V(s * w * 0.45, 0.6, 0), V(0.07, 0.62, d + 0.02), 0.02, skip="y")
    for nm, m in (("teal", "hull_teal"), ("navy", "hull_red"), ("olive", "hull_yellow")):
        zone(A, "barrel_" + nm)
        A.lathe(m, V(0, 0, 0), UPF, [(0.0, 0.0), (0.36, 0.0), (0.4, 0.05), (0.4, 1.1), (0.36, 1.15), (0.0, 1.12)], 16, [0, 1, 0, 1, 0], sub=9)
        for y in (0.34, 0.74):
            A.lathe("cast", V(0, y, 0), UPF, [(0.4, 0.0), (0.43, 0.03), (0.43, 0.07), (0.4, 0.1)], 16, [1, 0, 1], sub=9)
        A.cyl("steel", V(0.18, 1.1, 0), V(0.18, 1.17, 0), 0.07, n=8)
    zone(A, "tank")
    A.lathe("cast", V(0, 0, 0), UPF, [(0.0, 0.0), (1.3, 0.0), (1.3, 0.5), (1.1, 0.7)], 20, [0, 1, 1], sub=9)
    A.lathe("hull_slate", V(0, 0, 0), UPF, [(1.06, 3.9), (1.3, 4.1), (1.3, 4.5), (0.8, 4.6), (0.0, 4.6)], 20, [1, 0, 1, 0], sub=9)
    A.cyl("glow", V(0, 0.6, 0), V(0, 4.0, 0), 1.0, n=20, caps=(False, False), sub=9, col=(0.03, 0.2, 0.22))
    for k in range(5):
        a = math.tau * k / 5
        A.cyl("cast", V(1.1 * math.cos(a), 0.6, 1.1 * math.sin(a)), V(1.1 * math.cos(a), 4.0, 1.1 * math.sin(a)), 0.08, n=8, caps=(False, False))
    for y in (1.6, 3.0):
        A.lathe("hull_yellow", V(0, y, 0), UPF, [(1.06, 0.0), (1.16, 0.04), (1.16, 0.14), (1.06, 0.18)], 20, [1, 0, 1], sub=9)
    A.lathe("glow", V(0, 0.72, 0), UPF, [(1.08, 0.0), (1.02, 0.06)], 20, sub=9, col=tuple(1.6 * v for v in TURQ))
    zone(A, "barrier")
    A.cbox("hull_slate", V(0, 0.62, 0), V(1.6, 0.55, 0.3), 0.14)
    A.cbox("cast", V(0, 0.14, 0), V(1.6, 0.14, 0.45), 0.06, skip="y")
    A.cbox("trim", V(0, 1.1, 0), V(1.5, 0.1, 0.33), 0.04, strip=HAZARD)
    for s in (-1, 1):
        A.cbox("hull_yellow", V(s * 1.5, 0.62, 0), V(0.14, 0.62, 0.36), 0.06)
        glow(A, V(0, 0.72, s * 0.31), V(1.1, 0.04, 0.02), TURQ, 1.6)
    zone(A, "console")
    A.cbox("cast", V(0, 0.4, 0), V(0.8, 0.4, 0.34), 0.06, skip="y")
    A.cbox("hull_slate", V(0, 0.98, 0.02), V(0.9, 0.22, 0.42), 0.08)
    A.cbox("hull_cream", V(0, 1.2, 0.12), V(0.8, 0.1, 0.16), 0.04)
    G = A.frame(V(0, 0.8, -0.6))
    glow(A, V(-0.34, 1.14, -0.3), V(0.26, 0.02, 0.1), TURQ, 1.3)
    glow(A, V(0.34, 1.14, -0.3), V(0.26, 0.02, 0.1), (0.6, 0.9, 1.0), 1.0)
    for k in range(5):
        glow(A, V(-0.5 + 0.25 * k, 0.92, -0.41), V(0.05, 0.05, 0.015), RED if k == 2 else TURQ, 1.4)
    zone(A, "flood")
    A.cbox("cast", V(0, 0.3, 0), V(0.5, 0.3, 0.5), 0.1, skip="y")
    A.cyl("hull_slate", V(0, 0.5, 0), V(0, 10.4, 0), 0.24, 0.16, n=10, sub=2.4)
    A.cbox("cast", V(0, 10.5, 0), V(1.5, 0.12, 0.2), 0.05)
    B2 = A.frame(norm(V(0, -0.7, 1.0)))
    for s in (-1, 0, 1):
        c = V(s * 1.0, 10.7, 0.16)
        A.cbox("hull_yellow", c, V(0.4, 0.34, 0.2), 0.08, B=B2)
        glow(A, c + B2 @ V(0, 0, 0.21), V(0.32, 0.26, 0.01), (0.8, 0.95, 1.0), 2.4, B2)
