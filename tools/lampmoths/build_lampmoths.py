# Builds the swamp's LAMPMOTHS (assets/swamp/lampmoth_<kind>.gltf + .bin + _albedo.png): fat, round, furry moth-folk of the first village, who hung a glowing ship part in a tree and keep staring at it.
# Five individuals on one rig (the same joint names, so enemies/lampmoth_npc.gd poses them all with one piece of code): elder, adult_a, adult_b, kid, twitchy.
# Sculpted as SDF clay with the folk kit (tools/folk/kit: sdf, mesher, paint; read only), fur as sculpted tufts plus painted strokes, decimated per piece, baked into one albedo map per
# kind, then cut back into rigid parts, each hung on a joint (an Empty whose js_name is "J_<joint>", which enemies/creature_model.gd reads). The feathered antennae are built as plain
# meshes (comb barbs on a shaft, vertex coloured), three jointed segments each.
#   Headless only: "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup --python tools/lampmoths/build_lampmoths.py -- <kind|all> [--clay] [--views a,b]
#   --clay: the painted clay and its renders only (fast, for shape work); without it the game model is made, exported and rendered too.
# Working files (renders, sheets, bakes, the .blend) go to F:/prog-godot-cache/lampmoths/<kind>/.
# Blender space: metres, Z up, the figure faces -Y, its left is +X (the glTF exporter turns this into Godot's +Z forward, left +X).
import bpy, bmesh, sys, os, math, time, json
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "folk"))
from kit import mesher, look, sdf  # noqa: E402
from kit import paint as kpaint  # noqa: E402
from kit import game as kgame  # noqa: E402
from kit.sdf import Sphere, Ellipsoid, RoundCone, Union, Cut, Clip, Mirror, Move, Inflate, Bump, Half, Slab, rot, v3, basis, noise3  # noqa: E402

CACHE = "F:/prog-godot-cache/lampmoths"
ASSETS = os.path.abspath(os.path.join(HERE, "..", "..", "assets", "swamp"))
F = np.float32

# ---- parts (paint ids) -------------------------------------------------------------------------------------------------------------------------------------------------
FUR, BELLY, COLLAR, FACE, EYE, NOSE, MOUTH, LIP, CREST, PAD, WING, WING2, LIMB, RIM, TONGUE = range(1, 16)
COLOURS = {p: ((0.6, 0.6, 0.6), 0.8, 0.0) for p in range(1, 16)}      # (flat clay colours are never used: every build paints)


def unit(x):
    x = v3(x)
    return x / np.linalg.norm(x)


def hexc(h):
    return kpaint.srgb(int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


# ---- the five ----------------------------------------------------------------------------------------------------------------------------------------------------------
# S: overall scale. wf / hf: the body's width / height against the adult's. hs: the head's size, es: the eyes', against the body. brow: how far the brow fur comes down over the
# eyes (0 wide awake .. 1 asleep). ruff: how ruffled the fur is (random tuft angles). collar: (tufts in the outer ring, their length). belly_tufts: tufts on the bib.
# ant: the left antenna's shaft (control points from its root, in head radii; +x out, -y forward, +z up), barbs per side, the longest barb (head radii), where along the shaft it is longest,
#      how much the barbs sweep toward the tip, how ragged they are (0 even .. 1 torn), the shaft's thickness. wing: the forewing's outline (u down the wing, v out from the spine), the
#      hind wing's, and the pattern. pal: the palette (sRGB hex).
KINDS = {
    "elder": dict(
        S=1.13, wf=1.14, hf=1.02, hs=0.97, es=0.92, brow=0.55, ruff=0.25, collar=(20, 1.15), belly_tufts=0, hunch=0.06,
        ant=dict(pts=[(0, 0, 0), (0.2, -0.22, 0.55), (0.75, -0.1, 0.95), (1.35, 0.15, 0.85), (1.75, 0.35, 0.35), (1.9, 0.45, -0.15)], barbs=34, barb=0.42, peak=0.45, sweep=0.75, rag=0.15, thick=0.022),
        wing=dict(fore=[(0, 0), (0.05, 0.07), (0.17, 0.15), (0.31, 0.2), (0.43, 0.2), (0.5, 0.14), (0.52, 0.05), (0.46, -0.03), (0.3, -0.05), (0.12, -0.035)],
                  hind=[(0, 0), (0.05, 0.06), (0.14, 0.11), (0.25, 0.12), (0.32, 0.07), (0.33, 0.0), (0.26, -0.04), (0.1, -0.03)], pattern="lace"),
        pal=dict(main="a39aa2", belly="c9c0c2", collar="ebe5dc", face="d6c8c2", crest="857c88", limb="948b94", pad="5e5458", nose="7c6468", mouth="2a1418", tongue="b07078",
                 eye="0e0b12", eye_lo="3a3848", wing="aba1a8", wing2="958c96", wing_a="f1ece2", wing_b="5f5864", plume="ece6dc", shaft="6e666e"),
        eye_rim="c8c0d8"),
    "adult_a": dict(
        S=1.07, wf=1.0, hf=1.0, hs=1.0, es=1.0, brow=0.0, ruff=0.2, collar=(20, 1.0), belly_tufts=0, hunch=0.0,
        ant=dict(pts=[(0, 0, 0), (0.12, -0.2, 0.6), (0.45, -0.2, 1.2), (0.95, -0.02, 1.55), (1.45, 0.2, 1.6), (1.75, 0.35, 1.45)], barbs=36, barb=0.36, peak=0.5, sweep=0.55, rag=0.08, thick=0.022),
        wing=dict(fore=[(0, 0), (0.05, 0.07), (0.16, 0.14), (0.3, 0.19), (0.42, 0.19), (0.49, 0.13), (0.5, 0.04), (0.44, -0.03), (0.28, -0.045), (0.11, -0.03)],
                  hind=[(0, 0), (0.05, 0.06), (0.13, 0.11), (0.24, 0.12), (0.31, 0.07), (0.32, 0.0), (0.25, -0.04), (0.1, -0.03)], pattern="eyespot"),
        pal=dict(main="e3bea2", belly="f3e3ca", collar="f7eedc", face="f1d8c2", crest="c4957c", limb="d2aa90", pad="7c5246", nose="a8706a", mouth="2e1416", tongue="d07a80",
                 eye="0b0910", eye_lo="242a48", wing="d9b496", wing2="cfa488", wing_a="5a3a36", wing_b="f7e9d2", plume="f2dcb0", shaft="9c7658"),
        eye_rim="d8c8f0"),
    "adult_b": dict(
        S=1.02, wf=0.96, hf=1.04, hs=0.98, es=0.96, brow=0.0, ruff=0.22, collar=(18, 0.95), belly_tufts=0, hunch=0.0,
        ant=dict(pts=[(0, 0, 0), (0.05, -0.22, 0.7), (0.22, -0.28, 1.45), (0.55, -0.15, 1.95), (0.85, 0.05, 1.95), (0.88, 0.12, 1.7), (0.72, 0.06, 1.6)], barbs=34, barb=0.24, peak=0.42, sweep=0.4, rag=0.05, thick=0.02),
        wing=dict(fore=[(0, 0), (0.05, 0.065), (0.17, 0.13), (0.32, 0.17), (0.45, 0.16), (0.51, 0.1), (0.5, 0.02), (0.43, -0.035), (0.27, -0.045), (0.1, -0.03)],
                  hind=[(0, 0), (0.05, 0.055), (0.14, 0.1), (0.26, 0.11), (0.32, 0.06), (0.32, -0.01), (0.24, -0.04), (0.1, -0.03)], pattern="bands"),
        pal=dict(main="b49fbc", belly="d8cadc", collar="ede3ef", face="dccbd6", crest="85728f", limb="a08ca8", pad="52405a", nose="8a6a80", mouth="261420", tongue="c27890",
                 eye="0c0912", eye_lo="2e2448", wing="a898b2", wing2="8e7c8a", wing_a="6c5874", wing_b="ddd0e0", plume="dccce4", shaft="6a5a74"),
        eye_rim="dcd0f4"),
    "kid": dict(
        S=0.74, wf=0.95, hf=0.92, hs=1.24, es=1.22, brow=0.0, ruff=0.3, collar=(16, 1.05), belly_tufts=0, hunch=0.0,
        ant=dict(pts=[(0, 0, 0), (0.12, -0.2, 0.5), (0.4, -0.22, 0.95), (0.8, -0.1, 1.2), (1.1, 0.05, 1.22)], barbs=28, barb=0.46, peak=0.6, sweep=0.45, rag=0.1, thick=0.024),
        wing=dict(fore=[(0, 0), (0.05, 0.07), (0.15, 0.13), (0.27, 0.16), (0.36, 0.14), (0.4, 0.08), (0.39, 0.01), (0.32, -0.04), (0.18, -0.045), (0.07, -0.03)],
                  hind=[(0, 0), (0.05, 0.06), (0.12, 0.1), (0.21, 0.1), (0.26, 0.05), (0.25, -0.01), (0.18, -0.04), (0.08, -0.03)], pattern="spots"),
        pal=dict(main="f0cfb6", belly="fbf0de", collar="fff7e8", face="f6dccb", crest="dcae94", limb="e6bea4", pad="9a6a5a", nose="c08078", mouth="341618", tongue="e08890",
                 eye="0a0a12", eye_lo="26305a", wing="cdb6da", wing2="dcc4e0", wing_a="f9e2c4", wing_b="a88cbc", plume="faead2", shaft="b08a72"),
        eye_rim="e0d8ff"),
    "twitchy": dict(
        S=1.06, wf=0.74, hf=1.12, hs=0.94, es=1.06, brow=0.0, ruff=0.85, collar=(17, 1.1), belly_tufts=0, hunch=0.04,
        ant=dict(pts=[(0, 0, 0), (0.1, -0.3, 0.65), (0.32, -0.55, 1.3), (0.62, -0.7, 1.9), (0.95, -0.72, 2.3)], barbs=26, barb=0.2, peak=0.5, sweep=0.35, rag=0.7, thick=0.016),
        wing=dict(fore=[(0, 0), (0.05, 0.06), (0.15, 0.12), (0.28, 0.15), (0.36, 0.17), (0.42, 0.12), (0.47, 0.13), (0.5, 0.05), (0.45, -0.03), (0.3, -0.04), (0.12, -0.03)],
                  hind=[(0, 0), (0.05, 0.05), (0.13, 0.09), (0.2, 0.08), (0.26, 0.1), (0.31, 0.05), (0.3, -0.01), (0.23, -0.04), (0.1, -0.03)], pattern="zigzag"),
        pal=dict(main="9e8b7e", belly="c6b5a6", collar="d9ccbc", face="c8b3a0", crest="6a5a50", limb="8a786c", pad="4e4038", nose="806458", mouth="281614", tongue="b87070",
                 eye="0e0b0a", eye_lo="3a2c24", wing="978474", wing2="857266", wing_a="5a4a42", wing_b="d6c6ae", plume="cbb9a2", shaft="584a42"),
        eye_rim="d0c8c0"),
}


# ---- the layout of one kind --------------------------------------------------------------------------------------------------------------------------------------------

class L:
    """the landmarks of one lampmoth, worked out from its spec (Blender space)"""
    def __init__(self, k):
        self.k = k
        S = k["S"]
        self.S = S
        self.foot_h = 0.065 * S
        self.bz = 0.1 * S                                   # the body's bottom
        rz = 0.3 * S * k["hf"]
        rx = 0.28 * S * k["wf"]
        ry = 0.25 * S * k["wf"]
        self.body_r = v3((rx, ry, rz))
        self.body_c = v3((0.0, 0.0, self.bz + rz * 0.98))
        self.top = self.body_c[2] + rz                       # the body's top
        self.neck = v3((0.0, -0.01 * S, self.top - 0.045 * S))
        hr = 0.2 * S * k["hs"]
        self.hr = hr
        self.head_r = v3((hr * 1.02, hr * 0.9, hr * 0.95))
        self.head_c = v3((0.0, -0.05 * S - k["hunch"] * S, self.neck[2] + hr * 0.92 - k["hunch"] * S * 0.6))
        es = k["es"]
        self.eye_c = self.head_c + v3((0.55 * hr, -0.6 * hr, 0.17 * hr))
        self.eye_r = v3((0.43 * hr * es, 0.34 * hr * es, 0.52 * hr * es))
        self.eye_R = rot(rz=26.0) @ rot(rx=-4.0)            # (local to world: the left eye's front, local -y, turned out to the side and a touch up)
        self.nose = self.head_c + v3((0.0, -0.92 * hr, -0.36 * hr))
        self.mouth = self.head_c + v3((0.0, -0.86 * hr, -0.55 * hr))
        self.jaw = self.head_c + v3((0.0, -0.5 * hr, -0.48 * hr))
        self.ant_root = self.head_c + v3((0.24 * hr, -0.52 * hr, 0.8 * hr))
        self.shoulder = v3((self.body_r[0] * 0.86, -0.02 * S, self.body_c[2] + rz * 0.5))
        self.elbow = self.shoulder + v3((0.1 * S, -0.03 * S, -0.12 * S))
        self.wrist = self.elbow + v3((0.03 * S, -0.06 * S, -0.11 * S))
        self.hip = v3((0.12 * S * min(1.0, k["wf"] * 1.05), 0.0, self.bz + 0.1 * S))
        self.ankle = v3((self.hip[0] + 0.012 * S, -0.015 * S, self.foot_h + 0.01 * S))
        self.wing_hinge = v3((0.085 * S * k["wf"], self.body_r[1] * 0.62, self.top - 0.07 * S))
        self.seat = v3((0.0, 0.03 * S, self.bz + 0.02 * S))

    def head_pt(self, d):
        """the point of the head's ellipsoid in direction d (unit), and its normal"""
        d = unit(d)
        r = self.head_r
        t = 1.0 / np.sqrt(np.sum((d / r) ** 2))
        p = self.head_c + d * t
        n = unit((p - self.head_c) / (r * r))
        return p, n

    def body_pt(self, d):
        d = unit(d)
        r = self.body_r
        t = 1.0 / np.sqrt(np.sum((d / r) ** 2))
        p = self.body_c + d * t
        n = unit((p - self.body_c) / (r * r))
        return p, n


def tuft(root, d, ln, r1, r2=None, curl=None, part=FUR, normal=None, flat=0.62):
    """a soft fur clump growing out of the surface at `root` along d: a flattened teardrop lying on the skin (thin along `normal`), blunt at the tip; curl bends its outer half that way"""
    d = unit(d)
    r2 = r1 * 0.38 if r2 is None else r2
    n = v3((0, 0, 1)) if normal is None else unit(normal)
    y = n - d * float(n @ d)
    if np.linalg.norm(y) < 1e-3:
        y = np.cross(d, v3((1, 0, 0)))
    y = unit(y)
    x = np.cross(y, d)
    B = np.stack([x, y, d], 1).astype(F)              # local -> world: x across the clump, y its thickness, z along it
    if curl is None:
        loc = RoundCone(v3((0, 0, -r1 * 0.7)), v3((0, 0, ln)), r1, r2, part)
    else:
        cl = v3(curl) @ B                               # the curl in the clump's own axes
        mid = v3((0, 0, ln * 0.55))
        tip = mid + unit(v3((0, 0, 1)) + cl) * ln * 0.5
        loc = Union([RoundCone(v3((0, 0, -r1 * 0.7)), mid, r1, r1 * 0.7, part), RoundCone(mid, tip, r1 * 0.7, r2, part)], k=r1 * 0.4)
    return Move(loc, R=(B @ np.diag([1.0, 1.0 / flat, 1.0])).astype(F), t=root)


def sym(P):
    """P with x made positive: a field read through it is the same on both sides"""
    Q = P.copy()
    Q[:, 0] = np.abs(Q[:, 0])
    return Q


def fuzz(a, b):
    """a soft clumpy surface noise at two sizes, mirror-symmetric"""
    return lambda P: noise3(sym(P), a) * 0.6 + noise3(sym(P) + 3.1, b) * 0.4


# ---- the clay pieces ---------------------------------------------------------------------------------------------------------------------------------------------------

def body_piece(G, kind):
    """the fat round body: smooth fur (the strokes are painted), soft clumps round the hem, a pale fluffy bib down the front"""
    k = G.k
    S = G.S
    rr = np.random.default_rng(11 + len(kind))
    c, r = G.body_c, G.body_r
    core = Union([Ellipsoid(c, r), Ellipsoid(c + v3((0, 0.0, -0.1 * S)), (r[0] * 1.05, r[1] * 1.05, r[2] * 0.66))], k=0.1 * S, part=FUR)
    bib = Ellipsoid(c + v3((0, -r[1] * 0.42, 0.02 * S)), (r[0] * 0.7, r[1] * 0.62, r[2] * 0.74), part=BELLY)
    kids = [core, bib]
    ruff = k["ruff"]
    # (clumps are made for the left half and mirrored: the decimator keeps the figure symmetric, and needs it so)
    # the hem: a ring of fat clumps round the bottom, hanging down and out
    n = 6
    for i in range(n):
        a = -math.pi / 2 + math.radians(115) * (i + 0.5) / n + rr.uniform(-0.05, 0.05) * (1 + ruff)
        d = v3((math.cos(a), math.sin(a), -0.5))
        p, nn = G.body_pt(d)
        dd = unit(nn * 0.55 + v3((0, 0, -1.0)) + v3(rr.normal(0, 0.15 * ruff, 3)))
        kids.append(tuft(p - nn * 0.02 * S, dd, 0.09 * S * rr.uniform(0.85, 1.15), 0.07 * S, r2=0.016 * S, part=FUR, normal=nn, curl=nn * 0.45, flat=0.55))
    # a few clumps at the sides under the arms, and the back of the shoulders, hanging
    for (az, el, ln) in ((-10, 0.25, 0.08), (-5, -0.05, 0.08)):
        a = math.radians(az)
        d = v3((math.cos(a), math.sin(a), el))
        p, nn = G.body_pt(d)
        dd = unit(nn * 0.4 + v3((0, 0, -1.0)) + v3(rr.normal(0, 0.15 * ruff, 3)))
        kids.append(tuft(p - nn * 0.02 * S, dd, ln * S * rr.uniform(0.9, 1.1), 0.06 * S, part=FUR, normal=nn))
    # the bib's own clumps, pointing down: a fluffy chest
    for row in range(k["belly_tufts"]):
        z = c[2] + (0.02 - row * 0.12) * S
        cnt = 3 - (row % 2)
        for i in range(cnt):
            x = (i - (cnt - 1) / 2.0) * 0.11 * S * k["wf"]
            if x < -1e-4:
                continue
            d = unit((x / max(1e-3, r[0]) * 0.8, -1.0, (z - c[2]) / r[2] * 0.6))
            p, nn = G.body_pt(d)
            p = p + v3((0, -0.015 * S, 0))
            dd = unit(nn * 0.35 + v3((0, 0, -1.0)) + v3(rr.normal(0, 0.12 * ruff, 3)))
            kids.append(tuft(p, dd, 0.075 * S * rr.uniform(0.9, 1.1), 0.07 * S, r2=0.035 * S, part=BELLY, normal=nn, flat=0.7))
    return Bump(Mirror(Union(kids, k=0.03 * S)), fuzz(0.03 * S, 0.012 * S), 0.0016 * S)


def collar_piece(G, kind):
    """the mane round the neck: a cloud of big round puffs in three rings (hanging over the shoulders, standing out, rising round the head); it hides where the head meets the body"""
    k = G.k
    S = G.S
    rr = np.random.default_rng(23 + len(kind) * 7)
    n, lnf = k["collar"]
    ruff = k["ruff"]
    c = G.neck + v3((0, 0.01 * S, 0.0))
    wf = max(0.85, k["wf"])
    core = Ellipsoid(c + v3((0, 0, -0.005 * S)), (0.15 * S * wf, 0.135 * S * wf, 0.085 * S), part=COLLAR)
    kids = [core]
    rings = ((n // 2, 0.16, -0.75, 0.1, 0.085, -0.02), (n // 2 - 1, 0.15, -0.05, 0.085, 0.075, 0.02), (n // 2 - 2, 0.11, 0.6, 0.07, 0.065, 0.05))
    for layer, (cnt, rad, el, ln, r1, dz) in enumerate(rings):
        for i in range(cnt):
            a = -math.pi / 2 + math.pi * (i + 0.5 * (layer % 2) + 0.25 + rr.uniform(-0.08, 0.08) * (1 + ruff)) / cnt
            ca, sa = math.cos(a), math.sin(a)
            front = max(0.0, -sa)                 # 1 straight ahead
            if layer == 2 and front > 0.6:        # (the rising ring leaves the face clear)
                continue
            root = c + v3((ca * rad * S * wf, sa * rad * S * 0.92 * wf, (dz - front * (0.03 + 0.03 * layer)) * S))
            e = el - 0.35 * front * (1 if layer > 0 else 0.3)
            d = unit(v3((ca, sa, 0)) + v3((0, 0, e)) + v3(rr.normal(0, 0.2 * ruff, 3)))
            L = ln * S * lnf * rr.uniform(0.88, 1.12) * (1.0 - 0.2 * front * min(1, layer))
            kids.append(tuft(root, d, L, r1 * S * rr.uniform(0.92, 1.08), r2=r1 * S * 0.5, curl=v3((0, 0, -0.35 if layer < 2 else 0.2)), part=COLLAR,
                             normal=v3((-ca * 0.3, -sa * 0.3, 1.0)) if layer < 2 else v3((-ca, -sa, 0.2)), flat=0.78))
    return Bump(Mirror(Union(kids, k=0.032 * S)), fuzz(0.02 * S, 0.01 * S), 0.0012 * S)


def eye_shape(G, side=1.0, grow=0.0):
    c = G.eye_c.copy()
    c[0] *= side
    R = G.eye_R if side > 0 else np.diag([-1, 1, 1]).astype(F) @ G.eye_R @ np.diag([-1, 1, 1]).astype(F)
    return Ellipsoid(c, G.eye_r + grow, R=R, part=EYE)


def eyes_piece(G, kind):
    return Mirror(eye_shape(G, 1.0))


def head_piece(G, kind):
    """a big round fuzzy head: two huge eyes set in soft fur, a fluffy forelock between them, a small button nose, a small mouth; cheek puffs and a soft crest"""
    k = G.k
    S = G.S
    hr = G.hr
    rr = np.random.default_rng(37 + len(kind) * 3)
    ruff = k["ruff"]
    hc = G.head_c
    skull = Ellipsoid(hc, G.head_r, part=FUR)
    # the face: a paler mask under and between the eyes, a little proud
    mask = Ellipsoid(hc + v3((0, -0.4 * hr, -0.26 * hr)), (0.6 * hr, 0.56 * hr, 0.52 * hr), part=FACE)
    # the upper lip: the muzzle above the mouth's line (below it is the jaw piece's)
    muzzle = Clip(Ellipsoid(G.mouth + v3((0, 0.2 * hr, 0.06 * hr)), (0.3 * hr, 0.24 * hr, 0.18 * hr), part=FACE), [Half(G.mouth, v3((0, 0, -1)))], k=0.02 * hr)
    nose = Ellipsoid(G.nose, (0.085 * hr, 0.06 * hr, 0.06 * hr), R=rot(rx=-10), part=NOSE)
    # the forelock: a soft clump between the eyes, falling forward from the brow
    fore = tuft(hc + v3((0, -0.6 * hr, 0.72 * hr)), (0, -0.75, 0.45), 0.3 * hr, 0.17 * hr, r2=0.09 * hr, part=CREST, normal=(0, -0.6, 0.8), curl=(0, -0.1, -0.7), flat=0.7)
    # the socket fur round each eye: a shell, open in front
    sock = []
    e_out = eye_shape(G, 1.0, 0.045 * hr)
    fwd = G.eye_R @ v3((0, -1, 0))
    shell = Clip(e_out, [Half(G.eye_c + fwd * (G.eye_r[1] * 0.25), fwd)], k=0.03 * hr)
    sock.append(Union([shell], part=RIM))
    # the brow: soft fur along the top of the eye; `brow` brings it down over it (the elder's heavy lids)
    b = k["brow"]
    if b > 0.3:
        top = G.eye_c + fwd * (G.eye_r[1] * (0.05 + 0.3 * b)) + v3((0.0, 0.0, G.eye_r[2] * (0.98 - 0.42 * b)))
        brow = Ellipsoid(top, (G.eye_r[0] * (0.8 + 0.25 * b), G.eye_r[1] * (0.35 + 0.5 * b), 0.08 * hr * (1 + 1.2 * b)), R=G.eye_R @ rot(rx=-8 - 20 * b, ry=16), part=RIM)
        sock.append(brow)
    sock = Mirror(Union(sock, k=0.02 * hr))
    kids = [skull, mask, muzzle, nose, sock, fore]
    # cheek puffs: soft round clumps under the eyes, sweeping back; they frame the face
    for (az, el, ln, w) in ((58, -42, 0.4, 0.2), (80, -25, 0.36, 0.18), (40, -60, 0.3, 0.17)):
        d = unit(v3((math.sin(math.radians(az)), -math.cos(math.radians(az)), math.tan(math.radians(el)))))
        p, nn = G.head_pt(d)
        dd = unit(nn * 0.5 + v3((0.2, 0.7, -0.5)) + v3(rr.normal(0, 0.15 * ruff, 3)))
        kids.append(Mirror(tuft(p - nn * 0.04 * hr, dd, ln * hr * rr.uniform(0.92, 1.08), w * hr, part=FUR, normal=nn, curl=(0, 0.3, 0.2))))
    # the crest: soft clumps over the top and down the back of the head, curling back
    for i, (x, y, el, ln, w) in enumerate(((0.0, 0.2, 1.0, 0.42, 0.24), (0.3, 0.35, 0.85, 0.36, 0.21), (0.0, 0.55, 0.75, 0.36, 0.22))):
        d = unit((x, y, el))
        p, nn = G.head_pt(d)
        dd = unit(nn * 0.6 + v3((0, 0.8, -0.1)) + v3(rr.normal(0, 0.2 * ruff, 3)))
        t = tuft(p - nn * 0.06 * hr, dd, ln * hr * rr.uniform(0.92, 1.1), w * hr, r2=w * hr * 0.5, curl=(0, 0.3, -0.6), part=CREST, normal=nn, flat=0.72)
        kids.append(Mirror(t) if x > 0 else t)
    # the antennae's sockets: two small soft knobs the plumes grow from
    kids.append(Mirror(Sphere(G.ant_root - v3((0, 0, 0.05 * hr)), 0.075 * hr, part=CREST)))
    head = Union(kids, k=0.035 * hr)
    # the mouth: a hollow under the upper lip where the chin (the jaw piece) sits, its back wall the dark of the mouth, seen when the jaw drops
    hollow = Cut(Ellipsoid(G.mouth + v3((0, -0.02 * hr, -0.12 * hr)), (0.21 * hr, 0.22 * hr, 0.18 * hr)), [smile(G)])
    head = Cut(head, [hollow], k=0.012 * hr)
    inside = Ellipsoid(G.mouth + v3((0, 0.16 * hr, -0.08 * hr)), (0.17 * hr, 0.1 * hr, 0.1 * hr), part=MOUTH)
    head = Union([head, inside], k=0.0)
    return Bump(head, fuzz(0.03 * S, 0.012 * S), 0.0012 * S)


def smile(G, grow=0.0):
    """the line of the mouth: the bottom of a long cylinder across the face, so the lip line turns up at the corners (a cut ellipse's top would turn down: a frown)"""
    rs = 0.3 * G.hr
    return Ellipsoid(G.mouth + v3((0, 0, rs)), (rs + grow, 6.0 * G.hr, rs + grow))


def jaw_piece(G, kind):
    """the chin and lower lip, filling the mouth's hollow when shut; a tongue behind"""
    hr = G.hr
    chin = Cut(Ellipsoid(G.mouth + v3((0, 0.14 * hr, -0.1 * hr)), (0.17 * hr, 0.15 * hr, 0.14 * hr), part=LIP), [smile(G, 0.006 * hr)], k=0.01 * hr)
    tongue = Ellipsoid(G.mouth + v3((0, 0.13 * hr, -0.065 * hr)), (0.1 * hr, 0.08 * hr, 0.03 * hr), part=TONGUE)
    return Bump(Union([chin, tongue], k=0.01 * hr), fuzz(0.012 * G.S, 0.006 * G.S), 0.0015 * G.S)


def arms_piece(G, kind):
    S = G.S
    rr = np.random.default_rng(5)
    up = RoundCone(G.shoulder, G.elbow, 0.058 * S, 0.046 * S, part=LIMB)
    fl = [up, Sphere(G.shoulder, 0.07 * S, part=LIMB)]
    for i in range(4):      # fluffy shoulder clumps, hanging
        a = i * 1.4
        d = unit(v3((0.6 + 0.3 * math.cos(a), -0.4 * math.sin(a), -1.0)))
        fl.append(tuft(G.shoulder + v3((0.02 * S, 0, -0.01 * S)) + v3((0, 0.02 * S * math.sin(a), 0)), d, 0.08 * S * rr.uniform(0.9, 1.1), 0.035 * S, part=LIMB))
    return Mirror(Bump(Union(fl, k=0.02 * S), lambda P: noise3(P, 0.015 * S), 0.0012 * S))


def hands_piece(G, kind):
    S = G.S
    fore = RoundCone(G.elbow, G.wrist, 0.045 * S, 0.038 * S, part=LIMB)
    cuff = [tuft(G.wrist + v3((math.cos(a) * 0.03 * S, math.sin(a) * 0.03 * S, 0.02 * S)), unit((math.cos(a), math.sin(a), -1.4)), 0.045 * S, 0.022 * S, part=LIMB) for a in np.linspace(0, 2 * math.pi, 6, endpoint=False)]
    # a soft mitten of a hand: a palm and three little round fingers, a thumb in front
    hd = G.wrist + v3((0.008 * S, -0.012 * S, -0.04 * S))
    palm = Ellipsoid(hd, (0.036 * S, 0.042 * S, 0.045 * S), part=PAD)
    fing = [Sphere(hd + v3((0.004 * S + 0.0 * dx, dx, -0.042 * S)), 0.019 * S, part=PAD) for dx in (-0.026 * S, 0.0, 0.026 * S)]
    thumb = Sphere(hd + v3((-0.012 * S, -0.04 * S, -0.01 * S)), 0.017 * S, part=PAD)
    return Mirror(Union([Union([fore] + cuff, k=0.012 * S), Union([palm, thumb] + fing, k=0.012 * S)], k=0.014 * S))


def legs_piece(G, kind):
    S = G.S
    rr = np.random.default_rng(9)
    leg = RoundCone(G.hip, G.ankle, 0.07 * S, 0.05 * S, part=LIMB)
    fl = [leg]
    for i in range(5):      # the fluffy knees
        a = 2 * math.pi * i / 5
        d = unit(v3((math.cos(a) * 0.5, math.sin(a) * 0.5 - 0.2, -1.0)))
        fl.append(tuft(G.ankle + v3((math.cos(a) * 0.04 * S, math.sin(a) * 0.04 * S, 0.06 * S)), d, 0.05 * S * rr.uniform(0.85, 1.1), 0.03 * S, part=LIMB))
    return Mirror(Bump(Union(fl, k=0.015 * S), lambda P: noise3(P, 0.015 * S), 0.0012 * S))


def feet_piece(G, kind):
    S = G.S
    a = G.ankle
    sole = Ellipsoid(v3((a[0] + 0.005 * S, a[1] - 0.04 * S, 0.035 * S)), (0.06 * S, 0.085 * S, 0.04 * S), part=PAD)
    toes = [Sphere(v3((a[0] + dx * S, a[1] - 0.11 * S, 0.026 * S)), 0.027 * S, part=PAD) for dx in (-0.028, 0.0, 0.03)]
    heel = Sphere(v3((a[0], a[1] + 0.015 * S, 0.035 * S)), 0.04 * S, part=PAD)
    foot = Union([sole, heel] + toes, k=0.02 * S)
    foot = Clip(foot, [Half(v3((0, 0, 0.0)), v3((0, 0, -1)))], k=0.008 * S)      # flat underneath
    return Mirror(foot)


def body_core(G):
    c, r, S = G.body_c, G.body_r, G.S
    return Union([Ellipsoid(c, r), Ellipsoid(c + v3((0, 0.0, -0.1 * S)), (r[0] * 1.05, r[1] * 1.05, r[2] * 0.66))], k=0.1 * S)


def wing_poly(G, hind=False):
    """the wing's outline in its own plane, metres: u down from the hinge, v out from the spine"""
    return np.asarray(G.k["wing"]["hind" if hind else "fore"], F) * v3((0.86, 0.95, 1.0))[:2] * G.S


def wing_frame(G, hind=False):
    """the folded wing's plane: tangent to the round back a little off the fur (the two make a tent over the back, as a resting moth's do).
    Returns the hinge (its top, under the collar), u down the wing, v out from the spine, n its normal (out of the back)."""
    S = G.S
    d = v3((0.5, 1.0, 0.3)) if not hind else v3((0.62, 1.0, 0.05))
    p, n = G.body_pt(d)
    p = p + n * (0.02 if not hind else 0.008) * S
    u = v3((0, 0, -1)) - n * float(n @ v3((0, 0, -1)))
    u = unit(u)
    v = unit(np.cross(n, u))
    if v[0] < 0:
        v = -v
    up = (0.17 if not hind else 0.1) * S              # the tangent point is this far down the wing
    hinge = p - u * up
    return hinge, u, v, n


def wing_shape(G, hind=False):
    S = G.S
    hinge, u, v, n = wing_frame(G, hind)
    poly = wing_poly(G, hind)
    R = np.stack([u, v, np.cross(u, v)], 1).astype(F)
    w = Slab(hinge, poly, 0.006 * S, rr=0.0045 * S, R=R, part=WING2 if hind else WING)
    veins = lambda P: np.clip(1.0 - np.abs(np.sin((sym(P) - hinge) @ v * 70.0 / S + (sym(P) - hinge) @ u * 9.0 / S)) * 3.0, 0.0, 1.0)
    return Bump(w, veins, 0.0008 * S)


def wings_piece(G, kind):
    return Mirror(wing_shape(G, False))


def wings2_piece(G, kind):
    return Mirror(wing_shape(G, True))


# name, shape builder, voxel (x S), joint rule, game material, texture density
PIECES = [
    ("body", body_piece, 0.0042, "belly", "fur", 1.0),
    ("collar", collar_piece, 0.0034, "chest", "fur", 0.95),
    ("head", head_piece, 0.0024, "head", "fur", 1.7),
    ("eyes", eyes_piece, 0.0024, "head", "eye", 0.7),
    ("jaw", jaw_piece, 0.0016, "jaw", "fur", 1.4),
    ("arms", arms_piece, 0.0028, "arm", "fur", 0.8),
    ("hands", hands_piece, 0.0022, "hand", "fur", 0.9),
    ("legs", legs_piece, 0.003, "leg", "fur", 0.6),
    ("feet", feet_piece, 0.0026, "foot", "fur", 0.6),
    ("wings", wings_piece, 0.0022, "wing", "wing", 1.25),
    ("wings2", wings2_piece, 0.0022, "wing2", "wing", 1.1),
]
BUDGET = {"body": 1500, "collar": 1900, "head": 2300, "eyes": 360, "jaw": 160, "arms": 420, "hands": 560, "legs": 300, "feet": 340, "wings": 420, "wings2": 300}


# ---- paint ---------------------------------------------------------------------------------------------------------------------------------------------------------------

def streaks(P, N, S, across=0.0045, along=0.03, seed=0.0):
    """fur strokes: value noise stretched down the surface (the way fur lies), -1..1"""
    down = v3((0, 0, -1))
    D = down[None, :] - N * (N @ down)[:, None]
    ln = np.linalg.norm(D, axis=1, keepdims=True)
    D = np.where(ln > 0.2, D / np.maximum(ln, 1e-6), v3((0, 1, 0))[None, :])
    s = np.einsum("ij,ij->i", P, D)
    A = P - D * s[:, None]
    X = A / (across * S) + D * (s / (along * S))[:, None] + seed
    return noise3(X.astype(F), 1.0) * 0.65 + noise3((X * 2.1 + 7.0).astype(F), 1.0) * 0.35


def make_painter(G, kind):
    k = G.k
    pal = {nm: hexc(h) for nm, h in k["pal"].items()}
    S = G.S

    def paint(c):
        P, N = c.P, c.N
        n = len(P)
        col = np.tile(pal["main"], (n, 1))
        pt = c.part
        Pa = P.copy()
        Pa[:, 0] = np.abs(Pa[:, 0])
        front = np.clip(-N[:, 1], 0.0, 1.0)
        up = np.clip(N[:, 2], 0.0, 1.0)
        rough = np.full(n, 0.88, F)
        for part, key in ((BELLY, "belly"), (COLLAR, "collar"), (FACE, "face"), (CREST, "crest"), (LIMB, "limb"), (PAD, "pad"), (NOSE, "nose"), (MOUTH, "mouth"), (LIP, "face"), (TONGUE, "tongue"), (RIM, "face")):
            m = pt == part
            col[m] = pal[key]
        # the tufts on the head: between the fur and the face, so they read as fur, not a cap
        m = pt == CREST
        col[m] = pal["main"] * 0.45 + pal["face"] * 0.3 + pal["crest"] * 0.25
        # the hands and the little lower hands: the limb's fur, a touch darker; only the soles are the pad colour
        m = (pt == PAD) & (P[:, 2] > 0.12 * S)
        col[m] = pal["limb"] * 0.7 + pal["pad"] * 0.3
        # the body: the back darkens toward the crest's colour; the front fades into the pale bib (by place, so the bib has no hard edge)
        m = np.isin(pt, (FUR, BELLY)) & (P[:, 2] < G.top + 0.02 * S)
        back = np.clip(N[:, 1], 0.0, 1.0)
        col[m] = col[m] * (1.0 - 0.3 * back[m, None]) + pal["crest"] * 0.3 * back[m, None]
        zb = P[:, 2]
        bibw = kpaint.smooth(0.25, 0.75, front) * kpaint.smooth(G.bz + 0.02 * S, G.bz + 0.16 * S, zb) * (1.0 - kpaint.smooth(G.top - 0.12 * S, G.top - 0.02 * S, zb))
        bibw = bibw * (1.0 - kpaint.smooth(G.body_r[0] * 0.55, G.body_r[0] * 0.85, np.abs(P[:, 0])))
        col[m] = col[m] * (1.0 - bibw[m, None]) + pal["belly"] * bibw[m, None]
        # fur strokes everywhere but the eyes, the nose and the mouth; lighter tips where the clay comes to a point
        fur = ~np.isin(pt, (EYE, NOSE, MOUTH, TONGUE, WING, WING2))
        st = streaks(P, N, S, across=0.0035)
        col[fur] *= (1.0 + 0.32 * st[fur])[:, None]
        tip = np.clip(c.wear * 1.2, 0.0, 1.0)
        light = np.minimum(1.0, col * 1.18 + 0.06)
        col[fur] = col[fur] * (1.0 - 0.45 * tip[fur, None]) + light[fur] * 0.45 * tip[fur, None]
        # the wings: the pattern in the wing's own plane
        for part, hind in ((WING, False), (WING2, True)):
            m = pt == part
            if not m.any():
                continue
            hinge, u, vv, nn = wing_frame(G, hind)
            U = ((Pa[m] - hinge) @ u) / S
            V = ((Pa[m] - hinge) @ vv) / S
            col[m] = wing_paint(G, k, pal, U, V, hind, P[m], S)
            rough[m] = 0.8
        # the eyes: dark glass, a deeper blue-violet low in the bowl where the moon would sit in it, and a faint grain of facets
        m = pt == EYE
        if m.any():
            e = G.eye_c
            q = Pa[m] - e
            loc = q @ G.eye_R                               # the eye's own axes (x out, y forward-ish, z up)
            zz = loc[:, 2] / G.eye_r[2]
            lo = np.clip(-zz * 0.9 + 0.1, 0.0, 1.0) ** 1.5
            ce = np.tile(pal["eye"], (int(m.sum()), 1))
            ce = ce * (1.0 - lo[:, None]) + pal["eye_lo"] * lo[:, None]
            th = np.arctan2(loc[:, 0], -loc[:, 1])
            ph = np.arcsin(np.clip(zz, -1, 1))
            hexa = 0.5 + 0.5 * np.cos(th * 38.0) * np.cos(ph * 38.0 + np.cos(th * 19.0) * 1.2)
            ce *= (0.9 + 0.2 * hexa)[:, None]
            col[m] = ce
            rough[m] = 0.08
        # the nose: darker in its middle; the mouth's inside darkest at the back
        m = pt == NOSE
        col[m] *= (0.8 + 0.25 * c.wear[m])[:, None]
        # occlusion and creases
        ao = c.ao
        col *= (0.42 + 0.58 * ao)[:, None]
        col *= (1.0 - 0.3 * c.cavity)[:, None]
        c.col = np.clip(col, 0.0, 1.0).astype(F)
        c.rough = rough
        c.bump[:] = 0.0
        # ink: the line of the mouth's corners, a touch of liner where each eye meets its fur
        m = np.isin(pt, (RIM, CREST, FACE, FUR))
        if m.any():
            q = Pa - G.eye_c
            loc = q @ G.eye_R
            r = np.sqrt((loc[:, 0] / G.eye_r[0]) ** 2 + (loc[:, 2] / G.eye_r[2]) ** 2)
            d = np.abs(r - 1.0) * G.eye_r[0]
            near = m & (np.linalg.norm(q, axis=1) < G.eye_r[2] * 1.5)
            c.draw(near, d, 0.0035 * S, 0.6)
    return paint


def wing_paint(G, k, pal, U, V, hind, P, S):
    """the wing's colour at (U, V) (metres over S) in its plane: base, a fringe, and the kind's pattern"""
    n = len(U)
    poly = wing_poly(G, hind) / S
    Lw = float(poly[:, 0].max())
    Wd = float(poly[:, 1].max())
    un = U / Lw
    vn = V / max(1e-3, Wd)
    base = pal["wing2"] if hind else pal["wing"]
    col = np.tile(base, (n, 1))
    # darker towards the root, the scales' dust: a soft value noise
    col *= (0.82 + 0.22 * np.clip(un, 0, 1))[:, None]
    col *= (0.93 + 0.1 * noise3((P / (0.006 * S)).astype(F), 1.0))[:, None]
    pat = k["wing"]["pattern"]
    A, B = pal["wing_a"], pal["wing_b"]

    def mix(m, c, a=1.0):
        a = np.broadcast_to(np.asarray(a, F), (n,))
        w = (m.astype(F) * a)[:, None]
        return col * (1.0 - w) + c * w
    edge_r = np.sqrt((un - 0.45) ** 2 * 1.0 + (vn - 0.2) ** 2 * 0.5)
    if pat == "lace":      # the elder's shawl: a pale lace border of scallops and holes, fine vein lines
        border = edge_r > 0.42
        col = mix(border, A, 0.85)
        sc = np.sin(np.arctan2(vn - 0.2, un - 0.45) * 22.0)
        col = mix((edge_r > 0.36) & (edge_r < 0.42) & (sc > 0.0), A, 0.7)
        holes = ((np.sin(un * 70.0) * np.sin(vn * 46.0)) > 0.75) & (edge_r > 0.44)
        col = mix(holes, B, 0.8)
        vein = np.abs(np.sin(np.arctan2(vn + 0.3, un) * 9.0)) < 0.08
        col = mix(vein & (edge_r < 0.4), B, 0.5)
    elif pat == "eyespot":      # adult A: one big eye on each forewing (a round on the hind), a soft band
        cu, cv, r0 = (0.66, 0.5, 0.17) if not hind else (0.6, 0.55, 0.13)
        d = np.sqrt(((un - cu) * Lw) ** 2 + ((vn - cv) * Wd) ** 2) / (r0 * Lw)
        col = mix(d < 1.0, A, 1.0)
        col = mix(d < 0.78, hexc("e8a07e"), 1.0)
        col = mix(d < 0.5, B, 1.0)
        col = mix(d < 0.2, A, 1.0)
        band = np.abs(un - 0.35 - 0.08 * np.sin(vn * 6.0)) < 0.04
        col = mix(band & (d > 1.1), A, 0.5)
        col = mix(edge_r > 0.47, B, 0.6)
    elif pat == "bands":      # adult B: wavy bands across, a row of dots near the edge
        w = np.sin(un * 18.0 + np.sin(vn * 7.0) * 1.2)
        col = mix(w > 0.55, A, 0.85)
        col = mix((w < -0.75), B, 0.6)
        dots = (np.sqrt((np.mod(vn * 6.0, 1.0) - 0.5) ** 2 + ((un - 0.86) * 6.0) ** 2) < 0.25)
        col = mix(dots, B, 1.0)
    elif pat == "spots":      # the kid: soft round spots, pastel
        for (cu, cv, r0) in ((0.35, 0.45, 0.09), (0.62, 0.62, 0.11), (0.82, 0.3, 0.08), (0.55, 0.15, 0.06)):
            d = np.sqrt(((un - cu) * Lw) ** 2 + ((vn - cv) * Wd) ** 2) / (r0 * Lw)
            col = mix(d < 1.0, A, np.clip((1.0 - d) * 3.0, 0, 1))
            col = mix(d < 0.45, B, np.clip((0.45 - d) * 6.0, 0, 1) * 0.6)
    elif pat == "zigzag":      # the twitchy one: jagged stripes, nervous
        zz = np.mod(vn * 7.0, 2.0)
        zz = np.where(zz > 1.0, 2.0 - zz, zz)
        w = np.mod(un * 8.0 + zz * 0.9, 1.0)
        col = mix(w < 0.22, A, 0.9)
        col = mix((w > 0.55) & (w < 0.65), B, 0.7)
    # a soft pale fringe all round the edge
    return np.clip(col, 0.0, 1.0)


# ---- the antennae (plain meshes) -----------------------------------------------------------------------------------------------------------------------------------------

def catmull(pts, n):
    pts = [v3(p) for p in pts]
    out = []
    for i in range(len(pts) - 1):
        p0 = pts[max(0, i - 1)]
        p1, p2 = pts[i], pts[i + 1]
        p3 = pts[min(len(pts) - 1, i + 2)]
        for j in range(n):
            t = j / n
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t))
    out.append(pts[-1])
    return np.array(out, F)


def antenna_geo(G, kind):
    """the left antenna as three segments: [(verts, faces, colours)] each in Blender space, plus the joints' positions (root and two knuckles)"""
    k = G.k
    a = k["ant"]
    hr = G.hr
    S = G.S
    rr = np.random.default_rng(101 + len(kind) * 13)
    root = G.ant_root
    shaft = catmull([root + v3(p) * hr for p in a["pts"]], 10)
    seg = np.linalg.norm(np.diff(shaft, axis=0), axis=1)
    s = np.concatenate([[0.0], np.cumsum(seg)])
    total = float(s[-1])
    tt = s / total
    T = np.gradient(shaft, axis=0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    cuts = [0.0, 0.33, 0.66, 1.01]
    knuckles = [shaft[int(np.searchsorted(tt, c))] for c in cuts[:3]]
    pc = hexc(k["pal"]["plume"])
    sc = hexc(k["pal"]["shaft"])
    segs = [([], [], []) for _ in range(3)]

    def add(si, verts, faces, cols):
        V, Fc, C = segs[si]
        b = len(V)
        V.extend(verts)
        C.extend(cols)
        Fc.extend([[b + i for i in f] for f in faces])

    def seg_of(t):
        return 0 if t < cuts[1] else (1 if t < cuts[2] else 2)
    # the shaft: a tube, thinning to the tip, broken at the knuckles (each segment overlaps into the next by a ring)
    th = a["thick"] * S
    sides = 6
    for si in range(3):
        idx = [i for i in range(len(shaft)) if cuts[si] - 0.04 <= tt[i] <= cuts[si + 1] + 0.02]
        verts, faces, cols = [], [], []
        for j, i in enumerate(idx):
            r = th * (1.0 - 0.55 * tt[i]) * 0.5
            t_ = T[i]
            x = unit(np.cross(t_, v3((0, 1, 0)) if abs(t_[1]) < 0.9 else v3((1, 0, 0))))
            y = np.cross(t_, x)
            for q in range(sides):
                an = 2 * math.pi * q / sides
                verts.append(shaft[i] + (x * math.cos(an) + y * math.sin(an)) * r)
                cols.append(sc * (0.75 + 0.25 * tt[i]))
            if j > 0:
                b0 = (j - 1) * sides
                b1 = j * sides
                for q in range(sides):
                    q2 = (q + 1) % sides
                    faces.append([b0 + q, b0 + q2, b1 + q2, b1 + q])
        tipc = len(verts)
        verts.append(shaft[idx[-1]] + T[idx[-1]] * th * 0.3)
        cols.append(sc)
        b1 = (len(idx) - 1) * sides
        for q in range(sides):
            faces.append([b1 + q, b1 + (q + 1) % sides, tipc])
        faces.append(list(reversed(range(sides))))      # (the root end, capped)
        add(si, verts, faces, cols)
        # a knuckle at the segment's root, so a bend never shows a gap
        if si > 0:
            kv, kf = ball_mesh(knuckles[si], th * 0.62 * (1.0 - 0.55 * cuts[si]), 6, 4)
            add(si, kv, kf, [sc * 0.9] * len(kv))
    # the barbs: two combs, angled forward into a shallow V, longest a little past half way; each a flat tapering blade that curves toward the tip
    nb = a["barbs"]
    fwd = v3((0, -1, 0))
    for side in (-1.0, 1.0):
        for b in range(nb):
            t = 0.06 + 0.92 * (b + 0.5 * (side > 0)) / nb
            if rr.random() < a["rag"] * 0.35:
                continue
            i = int(np.searchsorted(tt, t))
            i = min(i, len(shaft) - 1)
            p, t_ = shaft[i], T[i]
            bvec = unit(np.cross(t_, fwd))
            if bvec[0] < 0 and side > 0:
                pass
            fw = unit(np.cross(bvec, t_))
            if fw[1] > 0:
                fw = -fw
            env = math.sin(math.pi * min(1.0, t / (2 * a["peak"])) ) if t < a["peak"] else math.cos(0.5 * math.pi * (t - a["peak"]) / (1.0 - a["peak"] + 1e-3)) ** 0.7
            env = max(0.12, env)
            ln = a["barb"] * hr * env * (1.0 - a["rag"] * rr.uniform(0, 0.6))
            d = unit(bvec * side + t_ * a["sweep"] + fw * 0.45)
            w = 0.011 * S * (0.6 + 0.4 * env)
            h = 0.0026 * S
            base = p + d * th * 0.3
            mid = base + d * ln * 0.55 + t_ * ln * 0.12
            tip = base + d * ln + t_ * ln * 0.3
            verts, faces = [], []
            for c0, ww in ((base, w), (mid, w * 0.7)):
                verts += [c0 + t_ * ww * 0.5, c0 + fw * h, c0 - t_ * ww * 0.5, c0 - fw * h]
            verts.append(tip)
            faces = [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 8], [5, 6, 8], [6, 7, 8], [7, 4, 8], [3, 2, 1, 0]]
            cols = [pc * 0.62] * 4 + [pc * 0.86] * 4 + [np.minimum(1.0, pc * 1.08)]
            add(seg_of(t), verts, faces, cols)
    return segs, knuckles


def ball_mesh(c, r, sides, rings):
    verts, faces = [], []
    for i in range(rings + 1):
        th = math.pi * i / rings
        for q in range(sides):
            an = 2 * math.pi * q / sides
            verts.append(c + v3((math.sin(th) * math.cos(an) * r, math.sin(th) * math.sin(an) * r, math.cos(th) * r)))
    for i in range(rings):
        for q in range(sides):
            q2 = (q + 1) % sides
            faces.append([i * sides + q, i * sides + q2, (i + 1) * sides + q2, (i + 1) * sides + q])
    return verts, faces


def mesh_from(name, verts, faces, cols, mirror=False):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    vs = []
    for p in verts:
        q = (-p[0], p[1], p[2]) if mirror else (p[0], p[1], p[2])
        vs.append(bm.verts.new(q))
    lay = bm.loops.layers.float_color.new("Col")
    for f in faces:
        ff = list(reversed(f)) if mirror else f
        try:
            bm.faces.new([vs[i] for i in ff])
        except ValueError:
            pass
    bm.normal_update()
    for f in bm.faces:
        f.smooth = True
        for lp in f.loops:
            c = cols[lp.vert.index]
            lp[lay] = (float(c[0]), float(c[1]), float(c[2]), 1.0)
    # (weld the degenerate rings of a blade's tip; recompute normals outward)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.color_attributes.active_color = me.color_attributes["Col"]
    me.color_attributes.render_color_index = me.color_attributes.find("Col")
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


# ---- joints --------------------------------------------------------------------------------------------------------------------------------------------------------------

def joints(G, knuckles):
    """the rig: name -> (world position, parent). Shared by every kind (only the positions differ)."""
    S = G.S
    J = {}
    J["pelvis"] = (v3((0, 0, G.hip[2])), None)
    J["spine"] = (G.body_c.copy(), "pelvis")
    J["belly"] = (G.body_c.copy(), "spine")
    J["chest"] = (v3((0, 0, G.top - 0.06 * S)), "spine")
    J["neck"] = (G.neck.copy(), "chest")
    J["head"] = (G.head_c + v3((0, 0.1 * G.hr, -0.55 * G.hr)), "neck")
    J["jaw"] = (G.jaw.copy(), "head")
    J["mouth"] = (G.mouth + v3((0, -0.12 * G.hr, 0)), "head")
    J["seat"] = (G.seat.copy(), "pelvis")
    for s, t in ((1.0, "L"), (-1.0, "R")):
        m = v3((s, 1, 1))
        J["arm" + t] = (G.shoulder * m, "chest")
        J["hand" + t] = (G.elbow * m, "arm" + t)
        J["leg" + t] = (G.hip * m, "pelvis")
        J["foot" + t] = (G.ankle * m, "leg" + t)
        J["wing" + t] = (wing_frame(G, False)[0] * m, "chest")
        J["wing2" + t] = (wing_frame(G, True)[0] * m, "chest")
        J["ant" + t + "0"] = (knuckles[0] * m, "head")
        J["ant" + t + "1"] = (knuckles[1] * m, "ant" + t + "0")
        J["ant" + t + "2"] = (knuckles[2] * m, "ant" + t + "1")
    return J


def make_joints(J):
    E = {}
    for nm, (p, par) in J.items():
        e = bpy.data.objects.new("J_" + nm, None)
        e.empty_display_size = 0.03
        e["js_name"] = "J_" + nm
        bpy.context.scene.collection.objects.link(e)
        if par:
            e.parent = E[par]
            e.location = tuple(p - J[par][0])
        else:
            e.location = tuple(p)
        E[nm] = e
    bpy.context.view_layer.update()
    return E


# ---- game materials ------------------------------------------------------------------------------------------------------------------------------------------------------

def game_mat(name, rough, img=None, vcol=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes.get("Principled BSDF")
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = 0.0
    if img is not None:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = img
        nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    elif vcol:
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "Col"
        nt.links.new(vc.outputs["Color"], b.inputs["Base Color"])
    return m


def bake_albedo(low, highs, pmat, path, size):
    """the painted clay's colour baked onto the low model's UVs (only the albedo: the game's rigid batch reads no other map). Takes the folk kit's machine-wide bake lock."""
    kgame._lock()
    try:
        sc = bpy.context.scene
        try:
            kgame._gpu(sc)
            return _bake(low, highs, pmat, path, size)
        except RuntimeError:
            sc.cycles.device = "CPU"
            return _bake(low, highs, pmat, path, size)
    finally:
        kgame._unlock()


def _bake(low, highs, pmat, path, size):
    m = bpy.data.materials.new("lm_bake")
    m.use_nodes = True
    low.data.materials.clear()
    low.data.materials.append(m)
    tex = m.node_tree.nodes.new("ShaderNodeTexImage")
    m.node_tree.nodes.active = tex
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    for h in highs:
        h.select_set(True)
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    img = bpy.data.images.new(os.path.splitext(os.path.basename(path))[0], size, size, alpha=False)
    img.colorspace_settings.name = "sRGB"
    tex.image = img
    kgame._rewire(pmat, "albedo")
    bpy.ops.object.bake(type="EMIT", use_selected_to_active=True, cage_extrusion=0.006, max_ray_distance=0.025, margin=10)
    kgame._rewire(pmat, "normal")
    if size > 1024:
        img.scale(1024, 1024)
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.materials.remove(m)
    return img


def split_low(low, piece_names, E, mats):
    """cut the baked low model back into rigid parts: each piece's faces go to its joint (left / right by the side of x = 0), with its game material"""
    me = low.data
    nf = len(me.polygons)
    fp = np.zeros(nf, np.int32)
    me.attributes["piece"].data.foreach_get("value", fp)
    cen = np.zeros(nf * 3, F)
    me.polygons.foreach_get("center", cen)
    cen = cen.reshape(-1, 3)
    groups = {}
    for i in range(nf):
        pn = piece_names[fp[i]]
        rule = next(p for p in PIECES if p[0] == pn)
        j = rule[3]
        if j in ("arm", "hand", "leg", "foot", "wing", "wing2"):
            j = j + ("L" if cen[i, 0] >= 0 else "R")
        groups.setdefault((j, rule[4]), []).append(i)
    out = []
    for (j, mt), faces in groups.items():
        keep = np.zeros(nf, bool)
        keep[faces] = True
        bm = bmesh.new()
        bm.from_mesh(me)
        bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if not keep[f.index]], context="FACES")
        loose = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=loose, context="VERTS")
        nm = bpy.data.meshes.new("lm_%s_%s" % (j, mt))
        bm.to_mesh(nm)
        bm.free()
        nm.materials.clear()
        nm.materials.append(mats[mt])
        for a in [a for a in nm.attributes if a.name == "piece"]:
            nm.attributes.remove(a)
        ob = bpy.data.objects.new(nm.name, nm)
        bpy.context.scene.collection.objects.link(ob)
        ob.parent = E[j]
        ob.matrix_parent_inverse = E[j].matrix_world.inverted()
        out.append(ob)
    return out


# ---- renders -------------------------------------------------------------------------------------------------------------------------------------------------------------

def render(G, out_prefix, views, top, px=760):
    sc = bpy.context.scene
    look._engine(sc, True)
    sc.render.resolution_x = int(px * 0.8)
    sc.render.resolution_y = px
    top += 0.03
    paths = []
    for v in views:
        if v.startswith("face@"):
            a = math.radians(float(v[5:]))
            hz = G.head_c[2]
            d = G.hr * 9.0
            loc = (d * math.sin(a), -d * math.cos(a), hz + G.hr * 0.3)
            cam = look._camera("cam_" + v, loc, (0.0, G.head_c[1], hz), lens=85.0)
        else:
            a = {"front": 0.0, "q3": -35.0, "side": -90.0, "back": 180.0, "q3l": 40.0}[v]
            a = math.radians(a)
            loc = (8.0 * math.sin(a), -8.0 * math.cos(a), top * 0.5 + (0.6 if v.startswith("q3") else 0.0))
            cam = look._camera("cam_" + v, loc, (0.0, 0.0, top * 0.5), ortho=top * 1.06)
        sc.camera = cam
        p = "%s_%s.png" % (out_prefix, v)
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        paths.append(p)
    return paths


def import_settings(png):
    """the albedo's Godot import, written before Godot sees it: lossless with mipmaps, never moved to VRAM compression (the rigid batch copies it into its own array uncompressed)"""
    want = {"compress/mode": "0", "mipmaps/generate": "true", "detect_3d/compress_to": "0"}
    imp = png + ".import"
    if os.path.exists(imp):
        lines = open(imp, encoding="utf-8").read().splitlines()
        out = []
        for ln in lines:
            kk = ln.split("=", 1)[0]
            out.append("%s=%s" % (kk, want.pop(kk)) if kk in want else ln)
        if want:
            i = out.index("[params]") + 1 if "[params]" in out else len(out)
            out[i:i] = ["%s=%s" % kv for kv in want.items()]
        text = "\n".join(out) + "\n"
    else:
        text = "\n".join(['[remap]', '', 'importer="texture"', 'type="CompressedTexture2D"', '', '[params]', ''] + ["%s=%s" % kv for kv in want.items()]) + "\n"
    with open(imp, "w", encoding="utf-8") as f:
        f.write(text)


# ---- one kind ------------------------------------------------------------------------------------------------------------------------------------------------------------

def build(kind, clay, views):
    t0 = time.time()
    look.reset()
    G = L(KINDS[kind])
    out = os.path.join(CACHE, kind)
    os.makedirs(out, exist_ok=True)
    pmat = kpaint.material("M_lm_paint_" + kind)
    pieces = [(nm, fn(G, kind), h * G.S, rule, mt, dens) for nm, fn, h, rule, mt, dens in PIECES]
    world = Union([p[1] for p in pieces])
    painter = make_painter(G, kind)
    highs = []
    for nm, shape, h, _, _, _ in pieces:
        t = time.time()
        ob = mesher.build(shape, "%s_%s" % (kind, nm), h=h)
        kpaint.paint(ob, shape, world, painter, pmat)
        highs.append(ob)
        print("PIECE %s %s: %d faces, %.1f s" % (kind, nm, len(ob.data.polygons), time.time() - t), flush=True)
    segs, knuckles = antenna_geo(G, kind)
    J = joints(G, knuckles)
    plume_obs = []
    for si, (V, Fc, C) in enumerate(segs):
        for t, mir in (("L", False), ("R", True)):
            plume_obs.append(("ant%s%d" % (t, si), mesh_from("lm_ant%s%d" % (t, si), V, Fc, C, mirror=mir)))
    pl = game_mat("plume_0", 0.75, vcol=True)
    for _, ob in plume_obs:
        ob.data.materials.append(pl)
    top = float(max(np.max(np.asarray(V)[:, 2]) for V, _, _ in segs if V))
    if clay:
        paths = render(G, os.path.join(out, "clay"), views, top)
        look.sheet(paths, os.path.join(out, "sheet_clay.png"), h=760)
        print("SHEET", os.path.join(out, "sheet_clay.png"), "%.1f s" % (time.time() - t0), flush=True)
        return
    # the game model
    names = [p[0] for p in pieces]
    low = kgame.make_low([(nm, ob) for nm, ob in zip(names, highs)], BUDGET, "lm_low_" + kind)
    kgame.unwrap(low, names, {p[0]: p[5] for p in pieces})
    png = os.path.join(out, "lampmoth_%s_albedo.png" % kind)
    img = bake_albedo(low, highs, pmat, png, 2048)
    tris = kgame._tris(low.data)
    print("GAME %s low %d tris, baked, %.1f s" % (kind, tris, time.time() - t0), flush=True)
    rim = KINDS[kind]["eye_rim"]
    mats = {"fur": game_mat("wet_e8dcf0_9_0_0", 0.9, img), "eye": game_mat("wet_%s_42_0_0" % rim, 0.07, img), "wing": game_mat("wet_f0e6f4_7_0_0", 0.8, img)}
    E = make_joints(J)
    parts = split_low(low, names, E, mats)
    for nm, ob in plume_obs:
        ob.parent = E[nm]
        ob.matrix_parent_inverse = E[nm].matrix_world.inverted()
        parts.append(ob)
    for h in highs:
        bpy.data.objects.remove(h, do_unlink=True)
    bpy.data.objects.remove(low, do_unlink=True)
    ptris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for _, o in plume_obs)
    # export: glTF with its map beside it (a GLB's embedded map would be extracted again by Godot: two copies in the repository)
    os.makedirs(ASSETS, exist_ok=True)
    gl = os.path.join(ASSETS, "lampmoth_%s.gltf" % kind)
    bpy.context.view_layer.update()
    for o in list(bpy.context.scene.objects):      # (not view_layer.objects: it still lists the highs just removed, as None)
        o.select_set(o in parts or o.name.startswith("J_"))
    bpy.ops.export_scene.gltf(filepath=gl, export_format="GLTF_SEPARATE", export_texture_dir="", use_selection=True, export_apply=True, export_yup=True, export_normals=True,
                              export_tangents=False, export_materials="EXPORT", export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_active_vertex_color_when_no_material=True, export_extras=True, export_cameras=False, export_lights=False, export_animations=False)
    with open(gl, encoding="utf-8") as f:
        js = json.load(f)
    js.setdefault("asset", {}).setdefault("extras", {})["built"] = time.strftime("%Y-%m-%d %H:%M:%S")      # (a rebuild that only changes the .bin must still change the .gltf, or Godot keeps its old import)
    with open(gl, "w", encoding="utf-8") as f:
        json.dump(js, f, indent=1)
    import_settings(os.path.join(ASSETS, "lampmoth_%s_albedo.png" % kind))
    info = {"kind": kind, "tris": tris + ptris, "baked_tris": tris, "plume_tris": ptris, "parts": len(parts), "joints": len(J), "height_head": float(G.head_c[2] + G.head_r[2]),
            "height_antennae": top}
    print("EXPORT", gl, info, flush=True)
    paths = render(G, os.path.join(out, "game"), views, top)
    look.sheet(paths, os.path.join(out, "sheet_game.png"), h=760)
    print("SHEET", os.path.join(out, "sheet_game.png"), "%.1f s" % (time.time() - t0), flush=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "lampmoth_%s.blend" % kind))


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    which = argv[0] if argv else "all"
    clay = "--clay" in argv
    views = ("front", "q3", "side", "back", "face@0", "face@-40", "face@-90")
    if "--views" in argv:
        views = tuple(argv[argv.index("--views") + 1].split(","))
    for kind in (KINDS if which == "all" else which.split(",")):
        build(kind, clay, views)


main()
