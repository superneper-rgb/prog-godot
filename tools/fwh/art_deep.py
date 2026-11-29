# FOINT WAREHOUSE: the third stretch's shared art: it dresses whatever the level lays out (levels/fwh/fwh_layout.gd hall, passage, landing, ramp, rail, belt; fwh_section.gd bay, way_on), so a room's walls,
# floors, doors and lamps follow the level's own numbers. Each room's own file adds what only it has.
import math
import numpy as np
from bkit import *
from parts import *
from parts2 import *
from art_dispatch import alcove, curtain, ATLAS
import art_parcel

ICE = (0.78, 0.94, 1.0)
TURQ = (0.16, 0.92, 1.0)
XF = np.stack([V(0, 0, 1), UP, V(-1, 0, 0)], 1)
LOOK = {"pit": "wall_blue", "works": "wall_dock", "vault": "wall_green", "shaft": "wall_dock"}


COLS = {}       # (zone, the way a wall faces) -> where its columns stand


def mark(A, nm, at, n, h, gap=1.9):
    """A stencil on a wall, moved between two of its columns and made no wider than fits there."""
    at = np.array(at, np.float64)
    ax = 0 if n[1] else 2
    cs = sorted(COLS.get((A.zone, n), []))
    if len(cs) > 1:
        k = min(range(len(cs) - 1), key=lambda i: abs((cs[i] + cs[i + 1]) / 2 - at[ax]))
        at[ax] = (cs[k] + cs[k + 1]) / 2
        h = min(h, (cs[k + 1] - cs[k] - gap) / ATLAS["decals3"][nm][4])
    dec(A, nm, at, face(n), h, "decals3")


def holes_of(p, side):
    return [tuple(h) for h in p["opens"].get(side, [])]


def hall(A, p):
    x0, x1, y0, y1, z0, z1 = p["b"]
    o = p["o"]
    fl = o.get("floor", y0)
    mat = LOOK.get(o.get("look"), "wall_dock")
    pit = y0 < fl - 2.0
    bands0 = []
    if pit:
        bands0.append((y0, fl, "wall_upper", fl))
    dado = fl + 4.0
    bands0 += [(max(y0, fl if pit else y0), dado, "wall_lower", dado), (dado, y1 - 6.0, mat, y1 - 6.0), (y1 - 6.0, y1, "wall_upper", y1 - 2.0)]
    for side, at, a0, a1 in (("z+", z0, x0, x1), ("z-", z1, x0, x1), ("x+", x0, z0, z1), ("x-", x1, z0, z1)):
        nm = {"z+": "n", "z-": "s", "x+": "w", "x-": "e"}[side]
        hs = holes_of(p, nm)
        cuts = sorted({a0, a1, *[h[0] for h in hs], *[h[1] for h in hs]})
        for (q, r) in zip(cuts[:-1], cuts[1:]):
            here = sorted([h for h in hs if q >= h[0] - 1e-6 and r <= h[1] + 1e-6], key=lambda h: h[2])
            spans, y = [], y0
            for h in here:
                spans.append((y, h[2]))
                y = h[3]
            spans.append((y, y1))
            bands = []
            for (a, b) in spans:
                for (b0, b1, m, anc) in bands0:
                    lo, hi = max(a, b0), min(b, b1)
                    if hi > lo + 1e-4:
                        bands.append((lo, hi, m, anc))
            wall(A, side, at, q, r, bands)
        # columns, a tube of light on each, clear of the openings
        n = (0, 1) if side == "z+" else ((0, -1) if side == "z-" else ((1, 0) if side == "x+" else (-1, 0)))
        L = a1 - a0
        k = max(2, int(round(L / 11.0)))
        foot = y0 if not pit else y0
        for i in range(k):
            a = a0 + L * (i + 0.5) / k
            for step in (0.0, 1.6, -1.6, 3.0, -3.0):
                b = a + step
                if all(b + 1.6 < h[0] - 0.9 or b - 1.6 > h[1] + 0.9 for h in hs):
                    break
            else:
                continue
            x, z = (b, at) if side[0] == "z" else (at, b)
            pilaster(A, x, z, foot, y1 - 1.6, n, 1.3, 0.65, "hull_slate")
            COLS.setdefault((A.zone, n), []).append(b)
            for dy in ((5.0,) if not pit else (5.0, -8.0)):
                wall_tube(A, V(x + n[0] * 0.71, fl + dy, z + n[1] * 0.71), (n[0], 0, n[1]), 2.2, ICE if dy > 0 else TURQ, 56.0)
        # a band of bolts round it
        for (yy, st) in ((y1 - 6.0, BOLTS),):
            m = 0.1
            if side[0] == "z":
                d = 1 if side == "z+" else -1
                A.bar("trim", V(x0, yy, at + d * m), V(x1, yy, at + d * m), 0.5, 0.5, 0.1, strip=st, sub=2.4)
            else:
                d = 1 if side == "x+" else -1
                A.bar("trim", V(at + d * m, yy, z0), V(at + d * m, yy, z1), 0.5, 0.5, 0.1, strip=st, sub=2.4)
    for (x, z) in ((x0, z0), (x1, z0), (x0, z1), (x1, z1)):
        A.box("cast", x - 0.9, x + 0.9, y0, y1, z - 0.9, z + 0.9, 0.3, skip="yY", sub=2.8)
    if o.get("ceiling", True):
        under(A, "wall_upper", x0, x1, z0, z1, y1)
        n = max(2, int(round((z1 - z0) / 11.0)))
        for i in range(n):
            z = z0 + (z1 - z0) * (i + 0.5) / n
            girder(A, V(x0, y1 - 0.02, z), V(x1, y1 - 0.02, z), 0.9, 1.6)
        n = max(2, int(round((x1 - x0) / 16.0)))
        for i in range(n):
            x = x0 + (x1 - x0) * (i + 0.5) / n
            beam(A, V(x, y1 - 0.05, z0), V(x, y1 - 0.05, z1), 0.4, 0.6)
    for (dy, r, m) in ((0.0, 0.3, "hull_slate"), (0.8, 0.2, "hull_cream")):
        y = y1 - 4.4 + dy
        A.pipe(m, [V(x0 + 1.1, y, z0 + 1.1), V(x1 - 1.1, y, z0 + 1.1), V(x1 - 1.1, y, z1 - 1.1), V(x0 + 1.1, y, z1 - 1.1), V(x0 + 1.1, y, z0 + 1.1)], r, 10, sub=2.6)


def passage(A, p):
    x0, x1, y0, y1, z0, z1 = p["b"]
    b = [(y0, min(y0 + 4.0, y1), "wall_lower", y0 + 4.0)] + ([(y0 + 4.0, y1, "wall_upper", y0 + 8.0)] if y1 > y0 + 4.0 else [])
    if p["along"] == "z":
        wall(A, "x+", x0, z0, z1, b)
        wall(A, "x-", x1, z0, z1, b)
    else:
        wall(A, "z+", z0, x0, x1, b)
        wall(A, "z-", z1, x0, x1, b)
    floor(A, "floor_plate", x0, x1, z0, z1, y0)
    under(A, "wall_upper", x0, x1, z0, z1, y1)
    c = V((x0 + x1) / 2, y1 - 0.4, (z0 + z1) / 2)
    strip_lamp(A, c, V(1, 0, 0) if p["along"] == "z" else V(0, 0, 1), 3.0, ICE, 120.0)


def landing(A, p, skip=()):
    x0, x1, y0, y1, z0, z1 = p["b"]
    o = p["o"]
    e = o.get("edges", "")
    floor(A, "floor_plate", x0, x1, z0, z1, y1)
    under(A, "wall_upper", x0, x1, z0, z1, y0)
    sides = {"n": ((x0, z0), (x1, z0), (0, -1)), "s": ((x1, z1), (x0, z1), (0, 1)), "w": ((x0, z1), (x0, z0), (-1, 0)), "e": ((x1, z0), (x1, z1), (1, 0))}
    for k in "nsew":
        if k in e:
            q, r, d = sides[k]
            nosing(A, q, r, d, y1, 0.95, True, TURQ)
    base = o.get("base")
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    if o.get("solid"):
        if "n" in e:
            wall(A, "z-", z0, x0, x1, [(base, y0, "wall_lower", base + 4.0)])
        if "s" in e:
            wall(A, "z+", z1, x0, x1, [(base, y0, "wall_lower", base + 4.0)])
        if "w" in e:
            wall(A, "x-", x0, z0, z1, [(base, y0, "wall_lower", base + 4.0)])
    elif o.get("legs"):
        for k in range(3):
            pylon(A, V(x0 + 1.0 + (x1 - x0 - 2.0) * k / 2, 0, z0 + 1.0), base, y0, 0.7, 0.5, "hull_slate", 8)
        strip_lamp(A, V(cx, y0 - 0.12, z1 - 1.6), V(1, 0, 0), 3.0, ICE, 120.0)
    elif o.get("hang"):
        # brackets back to the nearest wall or to the lift in the middle: what a shaft's landings hang from
        pass
    elif base is not None:
        n = 2 if max(x1 - x0, z1 - z0) > 9.0 else 1
        for k in range(n):
            f = 0.0 if n == 1 else (-0.3 + 0.6 * k)
            px, pz = (cx + f * (x1 - x0), cz) if x1 - x0 >= z1 - z0 else (cx, cz + f * (z1 - z0))
            pylon(A, V(px, 0, pz), base, y0, 0.9, 0.6, "hull_slate", 8)
    A.box("hull_slate", x0 + 0.5, x1 - 0.5, y0 - 0.5, y0, z0 + 0.5, z1 - 0.5, 0.14, skip="Y", sub=1.8)


def bracket(A, x0, x1, z0, z1, y, walls):
    """Two struts from a landing's underside back to a wall: walls = (("x", at) or ("z", at))."""
    ax, at = walls
    for t in (0.22, 0.78):
        if ax == "x":
            z = z0 + (z1 - z0) * t
            far = x0 if abs(x0 - at) > abs(x1 - at) else x1
            A.bar("hull_slate", V(far + (at - far) * 0.25, y - 0.8, z), V(at, y - 4.2, z), 0.6, 0.6, 0.12, sub=2.2)
            A.cbox("cast", V(at + (0.2 if far > at else -0.2), y - 4.2, z), V(0.3, 0.8, 0.6), 0.12)
        else:
            x = x0 + (x1 - x0) * t
            far = z0 if abs(z0 - at) > abs(z1 - at) else z1
            A.bar("hull_slate", V(x, y - 0.8, far + (at - far) * 0.25), V(x, y - 4.2, at), 0.6, 0.6, 0.12, sub=2.2)
            A.cbox("cast", V(x, y - 4.2, at + (0.2 if far > at else -0.2)), V(0.6, 0.8, 0.3), 0.12)


def belt(A, p, pit):
    old = art_parcel.PIT
    art_parcel.PIT = pit
    art_parcel.belt(A, p)
    art_parcel.PIT = old


def door(A, p):
    o = p["o"]
    pos = np.array(p["at"], np.float64)
    if o["kind"] == "tube":
        drone_tube(A, pos[0], pos[2], pos[1], o["ceil"])
        return
    f = norm(np.array(o["f"], np.float64))
    r = np.cross(UP, f)
    F = np.stack([r, UP, f], 1)
    if o["kind"] == "vent":
        vent_frame(A, pos, f)
        return
    alcove(A, pos, f)
    shutter_frame(A, pos, f, 4.4, 4.4)
    dec(A, "s%d" % o["n"], pos + F @ V(0, 5.35, 0.95), F, 0.62, "decals3", kind="sign", col=(1.5, 1.5, 1.5), lift=0.03)
    A.cbox("cast", pos + F @ V(0, 6.3, 0.9), V(1.6, 0.12, 0.5), 0.05, B=F)
    glow(A, pos + F @ V(0, 6.17, 1.1), V(1.4, 0.03, 0.16), ICE, 2.0, F)
    A.light("rect", pos + F @ V(0, 6.1, 1.6), ICE, 100.0, tuple(F @ V(0, -1, 0.5)), 0.6, 3.6)


def exit_door(A, p):
    o = p["o"]
    f = norm(np.array(o["f"], np.float64))
    r = np.cross(UP, f)
    F = np.stack([r, UP, f], 1)
    pos = np.array(p["at"], np.float64)
    shutter_frame(A, pos, f, 6.0, 6.0, big=True)
    A.cbox("cast", pos + F @ V(0, 7.9, 0.8), V(3.2, 0.66, 0.22), 0.1, B=F)
    dec(A, o["sign"], pos + F @ V(0, 7.9, 1.1), F, 1.1, "decals3", kind="sign", col=(2.0, 2.0, 2.0), lift=0.02)
    for s in (-1, 1):
        for k in range(5):
            glow(A, pos + F @ V(s * 3.75, 1.2 + 0.9 * k, 0.64), V(0.1, 0.2, 0.03), TURQ, 1.8, F)
    A.light("rect", pos + F @ V(0, 3.4, 1.2), CYAN, 130.0, tuple(f), 4.5, 5.0)


def beacon(A, p):
    x, y, z = p["at"]
    A.cyl("cast", V(x, y - 0.12, z), V(x, y, z), 0.26, n=10, ch=0.03)
    A.light("point", V(x, y + 0.3, z), (1, 1, 1), 240.0, size=0.3, layer="alarm")


def advert3(A, nm, at, n, h=4.2, col=(0.5, 0.85, 1.0), power=90.0):
    F2 = face(n)
    at = np.asarray(at, np.float64)
    k = h / 4.2
    A.cbox("cast", at - F2[:, 2] * 0.2, V(3.5 * k, 2.4 * k, 0.26), 0.12, B=F2)
    dec(A, nm, at, F2, h, "posters3", kind="sign", col=(1.25, 1.22, 1.22), lift=0.08)
    A.light("rect", at + F2[:, 2] * 0.6, col, power, tuple(F2[:, 2]), 4.0 * k, 6.0 * k)


def booth(A, p, signs):
    x0, x1, y0, y1, z0, z1 = p["b"]
    f = p["o"].get("f", 1)
    n = (0, f)
    zw, zf = (z0, z1) if f > 0 else (z1, z0)
    A.box("hull_slate", x0 - 0.4, x1 + 0.4, y0 - 0.8, y0, z0, z1 + 0.4 if f > 0 else z1, 0.16, sub=1.6)
    for x in (x0 + 1.0, x1 - 1.0):
        pts = [(0.0, 0.0), (0.0, -2.4), (3.6 * f, 0.0)] if f < 0 else [(0.0, 0.0), (3.6, 0.0), (0.0, -2.4)][::-1]
        A.prism("hull_slate", pts, V(x - 0.3, y0 - 0.7, zw), np.stack([V(0, 0, 1), UP, V(1, 0, 0)], 1), 0.6)
    glass_booth(A, x0, x1, z0, z1, y0, y1 - y0, n, posts=5)
    cx = (x0 + x1) / 2
    zs = zf + f * 0.16
    A.box("cast", x0 + 0.6, x1 - 0.6, y1 + 0.1, y1 + 1.2, min(zf, zs), max(zf, zs), 0.08)
    for (nm, dx, h) in signs:
        dec(A, nm, V(cx + dx, y1 + 0.65, zs + f * 0.02), face(n), h, "decals3", kind="sign", col=(1.6, 1.6, 1.6))


def common(A, layout, zone, pit, skip_landing=()):
    """Everything the layout says about a zone, but what its own file draws."""
    P = [p for p in layout["pieces"] if p["zone"] == zone]
    for p in P:
        k, st = p["kind"], p["style"]
        if k == "hall":
            hall(A, p)
        elif k == "passage":
            passage(A, p)
        elif st == "landing":
            landing(A, p)
        elif st == "floor" and p["o"].get("id") in ("main", "sill"):
            x0, x1, y0, y1, z0, z1 = p["b"]
            floor(A, "floor_concrete", x0, x1, z0, z1, y1)
        elif st == "trench":
            x0, x1, y0, y1, z0, z1 = p["b"]
            A.sub = 3.0
            floor(A, "cast", x0, x1, z0, z1, y1, lm=False)
            A.sub = 1.25
        elif k == "ramp":
            x0, x1, y0, y1, z0, z1 = p["b"]
            ramp(A, x0, x1, z0, z1, y0, y1, p["dir"])
        elif k == "rail":
            rail(A, p["p"], p["q"], p["h"])
        elif k == "belt":
            belt(A, p, pit)
        elif st == "door":
            door(A, p)
        elif st == "way_on":
            exit_door(A, p)
        elif st == "beacon":
            beacon(A, p)
    return P


def bays(A, at, ceil, power, color=ICE):
    for (x, y, z) in at:
        bay_lamp(A, V(x, y, z), ceil - 0.4, color, power)
