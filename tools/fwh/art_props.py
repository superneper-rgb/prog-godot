# FOINT WAREHOUSE: the small props, each its own model (CLAUDE.md: never fused into a room's mesh). Called by art_dyn's build like art_dyn2; the level places them from a list (levels/fwh/fwh_props.gd).
# Origin: the middle of its foot. Sizes are in FwhProps.SIZE.
from bkit import *
from parts import *
import math
import numpy as np
from parts2 import poster, desk
from art_sorting import bin_
from art_dispatch import wrapper, rack, dec, face
from art_roof import mushroom
from art_dyn2 import box_container


class NoLights:
    """Props are lit live: their lamps' glass glows, nothing is baked."""
    def __init__(self, A):
        self.A, self.f = A, A.light

    def __enter__(self):
        self.A.light = lambda *a, **k: None

    def __exit__(self, *a):
        self.A.light = self.f


def build(A, layout):
    with NoLights(A):
        for k, c in enumerate(("cream", "teal", "red")):
            A.zone = "dyn:crate_" + c
            pod(A, V(0, 0, 0), (1.47, 1.5, 1.47), 0.0, "pod_" + c, k)
            A.zone = "dyn:crate_%s_s" % c
            pod(A, V(0, 0, 0), (1.47, 1.5, 1.27), 0.0, "pod_" + c, k + 1)
        for nm, m in (("yellow", "hull_yellow"), ("teal", "hull_teal"), ("orange", "hull_orange")):
            A.zone = "dyn:bin_" + nm
            bin_(A, -1.4, 1.4, 0.0, 2.4, -1.4, 1.4, m)
        for nm in ("lookup", "pound", "jump", "jump2", "belt", "against", "leap", "flip", "volt"):
            A.zone = "dyn:poster_" + nm
            poster(A, nm, V(0, 0, 0), (0, 1))
        for nm, col in (("arch", (0.42, 0.76, 0.90)), ("scanner", RED)):
            A.zone = "dyn:" + nm
            for s in (-1, 1):
                A.box("hull_teal", s * 1.5 - 0.26, s * 1.5 + 0.26, 0.0, 3.0, -0.5, 0.5, 0.12, skip="y")
            A.box("hull_teal", -1.76, 1.76, 2.8, 3.4, -0.6, 0.6, 0.2)
            glow(A, V(0, 2.76, 0), V(1.1, 0.03, 0.12), col, 1.8)
        A.zone = "dyn:wrapper"
        wrapper(A, -1.9, 1.9, 0.0, 3.4, -1.8, 1.8)
        A.zone = "dyn:rack"
        rack(A, -1.9, 1.9, 0.0, 3.4, -0.8, 0.8)
        for nm in ("teal", "slate", "red"):
            A.zone = "dyn:locker_" + nm
            A.box("cast", -0.4, 0.4, 0.0, 0.16, -0.366, 0.366, 0.04, skip="y")
            A.box("hull_" + nm, -0.4, 0.4, 0.16, 2.2, -0.346, 0.346, 0.04)
            A.box("cast", 0.38, 0.42, 1.7, 2.0, -0.2, 0.2, 0.0)
            A.box("steel", 0.4, 0.45, 1.0, 1.22, 0.18, 0.26, 0.02)
        A.zone = "dyn:desk"
        desk(A, -0.5, 0.5, 0.0, 0.72, -0.5, 0.5, n=(0, 1))
        for nm in ("red", "teal", "cream", "orange"):
            A.zone = "dyn:cont_" + nm
            box_container(A, V(0, 0, 0), 0, nm)
            dec(A, "unit", V(0, 1.6, -1.52), face((0, -1)), 0.9, lift=0.1)
        for nm, r, h in (("teal", 0.5, 1.3), ("slate", 0.6, 1.0), ("orange", 0.4, 0.9)):
            A.zone = "dyn:vent_" + nm
            mushroom(A, 0.0, 0.0, 0.0, r, h, "hull_" + nm)
        A.zone = "dyn:carpet"
        A.box("hull_red", -1.7, 1.7, 0.0, 0.03, -0.8, 0.8, 0.0, skip="y")
        for s in (-1, 1):
            for k in range(2):
                q = V(-1.1 + 2.4 * k, 0, s * 1.05)
                A.cyl("hull_yellow", q, q + UP * 0.06, 0.22, n=12)
                A.cyl("hull_yellow", q, q + UP * 0.9, 0.05, n=8)
                A.sphere("hull_yellow", q + UP * 0.95, 0.1, 8, 6)
            A.cyl("hull_red", V(-1.1, 0.8, s * 1.05), V(1.3, 0.8, s * 1.05), 0.05, n=6, sub=9)
