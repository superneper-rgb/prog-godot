# Builds the swamp's BOWLFISH (assets/swamp/bowlfish_<kind>.gltf + .bin + _albedo.png): the second village's people, squat swamp fish who walk on land on two stubby webbed legs, their fish
# head inside a round glass bowl of murky swamp water worn over it and sealed round the neck with a collar of tar, mud and reeds.
# Four individuals on one rig (the same joint names, so enemies/bowlfish_npc.gd poses them all with one piece of code): chief, bather, fisher, kid.
# The same pipeline as the Lampmoths (tools/lampmoths/build_lampmoths.py): SDF clay with the folk kit (tools/folk/kit: sdf, mesher, paint, game; read only), painted per vertex, decimated,
# baked into one albedo map per kind, cut back into rigid parts, each hung on a joint (an Empty whose js_name is "J_<joint>", read by enemies/creature_model.gd). The barbels and the fishing
# line are plain vertex-coloured meshes. The glass vessel is a plain lathed mesh named "bf_glass" under J_bowl: the game takes it out of the batch and draws it with its own water shader.
#   Headless only: "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup --python tools/bowlfish/build_bowlfish.py -- <kind|all> [--clay] [--views a,b]
#   --clay: the painted clay and its renders only (fast, for shape work); without it the game model is made, exported and rendered too.
# Working files (renders, sheets, the .blend) go to F:/prog-godot-cache/bowlfish/<kind>/.
# Blender space: metres, Z up, the figure faces -Y, its left is +X (the glTF exporter turns this into Godot's +Z forward, left +X).
import bpy, bmesh, sys, os, math, time, json
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "folk"))
from kit import mesher, look  # noqa: E402
from kit import paint as kpaint  # noqa: E402
from kit import game as kgame  # noqa: E402
from kit.sdf import Sphere, Ellipsoid, RoundCone, Torus, Gem, Union, Cut, Clip, Mirror, Move, Bump, Half, Slab, rot, v3, noise3  # noqa: E402

CACHE = "F:/prog-godot-cache/bowlfish"
ASSETS = os.path.abspath(os.path.join(HERE, "..", "..", "assets", "swamp"))
F = np.float32

# ---- parts (paint ids) -------------------------------------------------------------------------------------------------------------------------------------------------
SKIN, FIN, RAY, EYE, MOUTH, LIP, TONGUE, TAR, REED, WEB, TOE, WOOD, CRYSTAL, LABEL, GUM = range(1, 16)


def unit(x):
    x = v3(x)
    return x / np.linalg.norm(x)


def hexc(h):
    return kpaint.srgb(int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def sym(P):
    Q = P.copy()
    Q[:, 0] = np.abs(Q[:, 0])
    return Q


def lumpy(a, b):
    """a soft lumpy surface noise at two sizes, mirror-symmetric"""
    return lambda P: noise3(sym(P), a) * 0.6 + noise3(sym(P) + 3.1, b) * 0.4


# ---- the four ----------------------------------------------------------------------------------------------------------------------------------------------------------
# S: overall scale. wf / hf: the body's width / height against the standard. lf: the legs' length. hs: the fish head's size against its vessel, es: the eyes'. vr: the vessel's radius
# (x S). sq: the bowl's height over its width. vessel: "bowl" (a round fishbowl worn upside down, its mouth round the neck) or "jar" (a jam jar, upside down). hunch: how far forward the
# neck carries the bowl (x S). barb: the upper barbels' length (x vessel radius) and droop (0 straight out .. 1 hanging). chin: the chin barbels' length. crest: the dorsal fin (height x S,
# spines, how torn 0..1). tail: the tail's length. patches: tar patches on the bowl [(direction, radius x vr)]. dent: (direction, depth x vr, radius x vr). pal: the palette (sRGB hex).
KINDS = {
    "chief": dict(
        S=1.0, wf=1.32, hf=1.12, lf=0.85, hs=0.95, es=1.0, vr=0.3, sq=0.95, vessel="bowl", hunch=0.07,
        barb=(1.25, 0.9), chin=0.36, crest=(0.13, 6, 0.7), tail=0.9, mouth_droop=0.5,
        patches=[((0.55, -0.45, 0.7), 0.24), ((-0.75, -0.2, 0.25), 0.17), ((0.1, 0.7, 0.75), 0.2)], dent=None, stick=False, label=False,
        pal=dict(skin="6e6b55", back="3f3d30", belly="b8ad86", spot="2c2a20", fleck="a7a385", fin="7c7658", ray="3a3626", lip="9c8a72", mouth="1c120e", tongue="8a5a52",
                 eye="0c0a06", iris="c8a24a", tar="17120e", mud="4a3a26", reed="7d7a3a", reed2="b0a35a", web="8d8564", toe="575240", gum="5a4a3a")),
    "bather": dict(
        S=1.0, wf=1.28, hf=1.02, lf=0.78, hs=1.06, es=0.95, vr=0.24, sq=1.0, vessel="bowl", hunch=0.0,
        barb=(0.8, 0.55), chin=0.3, crest=(0.075, 5, 0.1), tail=1.0, mouth_droop=-0.3,
        patches=[], dent=None, stick=False, label=False,
        pal=dict(skin="8a6a4a", back="5a4030", belly="d6bc94", spot="4a3224", fleck="c49a70", fin="a07a58", ray="5a3c28", lip="c09080", mouth="24120e", tongue="b06a66",
                 eye="0a0806", iris="d8b25a", tar="1a130e", mud="5a4430", reed="7a823e", reed2="aab060", web="a88a68", toe="6a5040", gum="6a5040")),
    "fisher": dict(
        S=1.0, wf=0.8, hf=0.98, lf=1.85, hs=0.98, es=1.08, vr=0.25, sq=1.03, vessel="bowl", hunch=0.03,
        barb=(0.95, 0.35), chin=0.3, crest=(0.11, 7, 0.35), tail=1.1, mouth_droop=0.1,
        patches=[], dent=((0.55, -0.62, 0.45), 0.22, 0.34), stick=True, label=False,
        pal=dict(skin="5a6440", back="2c3420", belly="b4b07c", spot="1e2416", fleck="8e9a5c", fin="6c7448", ray="2a3018", lip="9a9070", mouth="18120c", tongue="94605a",
                 eye="0a0a06", iris="d4c050", tar="15120c", mud="463a24", reed="6e7a34", reed2="a4ac58", web="7c8456", toe="444a30", gum="4a4a30")),
    "kid": dict(
        S=0.7, wf=1.05, hf=1.0, lf=1.0, hs=1.12, es=1.6, vr=0.17, sq=1.0, vessel="jar", hunch=0.0,
        barb=(0.55, 0.2), chin=0.22, crest=(0.085, 4, 0.0), tail=1.05, mouth_droop=-0.6,
        patches=[], dent=None, stick=False, label=True,
        pal=dict(skin="8c8a52", back="56562e", belly="dcd49a", spot="4e4c28", fleck="c4c27a", fin="a4a064", ray="5e5a30", lip="c4a888", mouth="20140e", tongue="c07070",
                 eye="080806", iris="e6c858", tar="1a140e", mud="5a4a30", reed="7e8a40", reed2="b4bc64", web="aca870", toe="66643a", gum="5e5434")),
}


# ---- the layout of one kind --------------------------------------------------------------------------------------------------------------------------------------------

class L:
    """the landmarks of one bowlfish, worked out from its spec (Blender space)"""
    def __init__(self, k):
        self.k = k
        S = k["S"]
        self.S = S
        wf, hf = k["wf"], k["hf"]
        self.ankle = v3((0.1 * S * min(1.15, wf), -0.01 * S, 0.065 * S))
        self.hip = v3((0.105 * S * min(1.2, wf), 0.0, self.ankle[2] + 0.13 * S * k["lf"]))
        self.bz = self.hip[2] - 0.06 * S                     # the body's bottom
        rz = 0.22 * S * hf
        self.body_r = v3((0.24 * S * wf, 0.22 * S * min(1.15, 0.5 + 0.5 * wf), rz))
        self.body_c = v3((0.0, 0.0, self.bz + rz * 0.95))
        self.top = self.body_c[2] + rz * 0.92                # the shoulders' top
        self.vr = k["vr"] * S
        hunch = k["hunch"] * S
        self.z_open = self.top + 0.035 * S                   # the vessel's mouth, round the neck: the collar sits here
        self.y_open = -hunch * 0.5
        if k["vessel"] == "bowl":
            oz = 0.78
            self.open_r = self.vr * math.sqrt(1 - oz * oz)
            self.vc = v3((0.0, -hunch, self.z_open + self.vr * oz))
            self.vtop = self.vc[2] + self.vr * k["sq"]
        else:
            self.open_r = 0.1 * S
            self.jar_h = 2.0 * self.vr                       # from the mouth to the jar's bottom (on top)
            self.vc = v3((0.0, -hunch, self.z_open + self.jar_h * 0.56))
            self.vtop = self.z_open + self.jar_h
        self.neck_c = v3((0.0, self.y_open, self.z_open))
        vr = self.vr
        hs = k["hs"]
        if k["vessel"] == "jar":
            hs *= 0.95
        self.head_r = v3((0.64 * vr * hs, 0.56 * vr * hs, 0.43 * vr * hs))
        self.hc = self.vc + v3((0.0, -0.06 * vr, -0.13 * vr))
        hr = self.head_r
        self.snout_c = self.hc + v3((0.0, -0.5 * hr[1], -0.12 * hr[2]))
        self.front_y = self.snout_c[1] - 0.6 * hr[1]
        self.mouth = v3((0.0, self.front_y + 0.04 * hr[1], self.hc[2] - 0.3 * hr[2]))
        self.mw = 0.8 * hr[0]                                # the mouth's half width
        es = k["es"]
        self.eye_r = 0.17 * hr[0] * es
        self.eye_c = self.hc + v3((0.58 * hr[0] - 0.1 * hr[0] * (es - 1), -0.64 * hr[1] - 0.05 * hr[1] * (es - 1), 0.34 * hr[2] + 0.25 * hr[2] * (es - 1)))
        self.eye_R = rot(rz=36.0) @ rot(rx=-8.0)
        self.jaw = v3((0.0, self.mouth[1] + 0.45 * hr[1], self.mouth[2] + 0.02 * hr[2]))
        self.barb_root = v3((self.mw * 0.86, self.mouth[1] + 0.18 * hr[1], self.mouth[2] + 0.12 * hr[2]))
        self.shoulder = v3((self.body_r[0] * 0.84, -0.02 * S, self.body_c[2] + self.body_r[2] * 0.42))
        self.elbow = self.shoulder + v3((0.055 * S, -0.03 * S, -0.075 * S))
        self.tail_root = v3((0.0, self.body_r[1] * 0.55, self.bz + 0.1 * S))
        self.seat = v3((0.0, 0.02 * S, self.bz + 0.01 * S))
        self.crystal = self.vc + v3((0.5 * vr, -0.42 * vr, -0.52 * vr)) if k["vessel"] == "bowl" else self.vc + v3((0.45 * vr, -0.45 * vr, -0.4 * self.jar_h))

    def body_pt(self, d):
        d = unit(d)
        r = self.body_r
        t = 1.0 / np.sqrt(np.sum((d / r) ** 2))
        p = self.body_c + d * t
        n = unit((p - self.body_c) / (r * r))
        return p, n

    def vessel_pt(self, d):
        """a point on the bowl's glass in direction d from its centre, and the outward normal (the bowl only)"""
        d = unit(d)
        r = v3((self.vr, self.vr, self.vr * self.k["sq"]))
        t = 1.0 / np.sqrt(np.sum((d / r) ** 2))
        p = self.vc + d * t
        return p, unit((p - self.vc) / (r * r))


# ---- the clay pieces ---------------------------------------------------------------------------------------------------------------------------------------------------

def body_piece(G, kind):
    """the squat upright fish body: a fat round belly, the chest narrowing to the neck under the collar"""
    S = G.S
    c, r = G.body_c, G.body_r
    core = Ellipsoid(c, r, part=SKIN)
    low = Ellipsoid(c + v3((0, -0.035 * S, -0.07 * S)), (r[0] * 1.03, r[1] * 1.07, r[2] * 0.74), part=SKIN)
    chest = RoundCone(c + v3((0, 0.0, r[2] * 0.4)), v3((0, G.y_open, G.z_open - 0.005 * S)), r[0] * 0.66, 0.108 * S, part=SKIN)
    hips = Mirror(Ellipsoid(v3((G.hip[0] * 0.9, 0.0, G.hip[2] + 0.02 * S)), (0.085 * S, 0.09 * S, 0.075 * S), part=SKIN))
    return Bump(Union([core, low, chest, hips], k=0.07 * S), lumpy(0.04 * S, 0.014 * S), 0.0018 * S)


def tail_piece(G, kind):
    """a short thick fish tail out of the lower back, curling down near the ground, a rounded fan of a fin on its end (a catfish's, faintly forked)"""
    S = G.S
    tl = G.k["tail"]
    r0 = G.tail_root
    a = r0 + v3((0, 0.12 * S * tl, -0.04 * S))
    b = a + v3((0, 0.1 * S * tl, -0.035 * S))
    tube = Union([RoundCone(r0, a, 0.1 * S, 0.062 * S, part=SKIN), RoundCone(a, b, 0.062 * S, 0.03 * S, part=SKIN)], k=0.02 * S)
    poly = np.asarray([(0, -0.025), (0.05, -0.075), (0.12, -0.1), (0.165, -0.075), (0.15, -0.012), (0.175, 0.045), (0.14, 0.1), (0.07, 0.085), (0, 0.025)], F) * S * tl
    R = np.stack([unit((0, 1.0, -0.25)), unit((0, 0.25, 1.0)), v3((1, 0, 0))], 1).astype(F)
    R[:, 2] = np.cross(R[:, 0], R[:, 1])
    fin = Slab(b - v3((0, 0.02 * S, 0)), poly, 0.006 * S, rr=0.0045 * S, R=R, part=FIN)
    rays = [RoundCone(b, b + (R[:, 0] * p[0] + R[:, 1] * p[1]) * 0.92, 0.0065 * S, 0.003 * S, part=RAY) for p in poly[1:-1:1]]
    return Union([tube, Union([fin] + rays, k=0.004 * S)], k=0.012 * S)


def crest_piece(G, kind):
    """the spiny fin crest down the back, from under the collar to the small of the back; torn for the chief"""
    S = G.S
    h, n, rag = G.k["crest"]
    h *= S
    rr = np.random.default_rng(3 + len(kind))
    c, r = G.body_c, G.body_r
    z0, z1 = G.z_open - 0.02 * S, c[2] - r[2] * 0.15
    zs = np.linspace(z0, z1, 24)

    def back(z):
        q = np.clip((z - c[2]) / r[2], -0.99, 0.99)
        yb = r[1] * math.sqrt(1 - q * q)
        if z > c[2] + r[2] * 0.4:
            t = np.clip((z - (c[2] + r[2] * 0.4)) / (G.z_open - (c[2] + r[2] * 0.4)), 0, 1)
            yb = yb * (1 - t) + 0.1 * S * t + G.y_open * t
        return yb
    inner = [(back(z) - 0.025 * S, z) for z in zs]
    outer = []
    for i in range(n * 2 + 1):
        u = i / (n * 2)
        z = z0 + (z1 - z0) * u
        env = math.sin(math.pi * min(1.0, 0.18 + u * 0.95)) ** 0.6
        if i % 2 == 1:      # a spine's tip
            torn = 1.0 - rag * rr.uniform(0.0, 0.8)
            outer.append((back(z) + h * env * torn, z + 0.012 * S))
        else:               # the webbing between, lower
            outer.append((back(z) + h * env * (0.45 - 0.25 * rag * rr.random()), z))
    poly = np.asarray(outer + inner[::-1], F)
    R = np.stack([v3((0, 1, 0)), v3((0, 0, 1)), v3((1, 0, 0))], 1).astype(F)
    fin = Slab(v3((0, 0, 0)), poly, 0.0055 * S, rr=0.004 * S, R=R, part=FIN)
    rays = []
    for i in range(1, n * 2, 2):
        y, z = outer[i]
        rays.append(RoundCone(v3((0, back(z) - 0.01 * S, z - 0.01 * S)), v3((0, y - 0.004 * S, z)), 0.0075 * S, 0.0035 * S, part=RAY))
    return Union([fin] + rays, k=0.004 * S)


def head_piece(G, kind):
    """the fish head inside the bowl: broad and flat-topped like a catfish's, a wide mouth across its whole front under a thick upper lip, small eyes set high and wide, two nostrils,
    gill covers behind; the neck runs down out of it through the collar into the body"""
    k = G.k
    S = G.S
    hr = G.head_r
    hc = G.hc
    skull = Ellipsoid(hc, hr, part=SKIN)
    cheeks = Ellipsoid(hc + v3((0, 0.05 * hr[1], -0.3 * hr[2])), (hr[0] * 1.06, hr[1] * 0.92, hr[2] * 0.72), part=SKIN)
    snout = Ellipsoid(G.snout_c, (hr[0] * 0.84, hr[1] * 0.62, hr[2] * 0.66), part=SKIN)
    flat = Half(hc + v3((0, 0, hr[2] * 0.78)), v3((0, 0.25, 1.0)))       # (the flat brow of a catfish)
    neck = RoundCone(hc + v3((0, 0.3 * hr[1], -0.45 * hr[2])), G.neck_c - v3((0, 0, 0.05 * S)), 0.62 * hr[2] + 0.01 * S, 0.1 * S, part=SKIN)
    # gill covers: a soft flap behind each cheek
    gill = Mirror(Clip(Ellipsoid(hc + v3((0.62 * hr[0], 0.32 * hr[1], -0.32 * hr[2])), (0.42 * hr[0], 0.5 * hr[1], 0.56 * hr[2]), R=rot(rz=-20), part=SKIN),
                       [Half(hc + v3((0.6 * hr[0], 0.25 * hr[1], 0)), unit((-0.6, -0.8, 0.0)))], k=0.01 * S))
    # the eye sockets: a lid rim round each small eye
    fwd = G.eye_R @ v3((0, -1, 0))
    rim = Mirror(Clip(Ellipsoid(G.eye_c, (G.eye_r * 1.32, G.eye_r * 1.1, G.eye_r * 1.32), R=G.eye_R, part=SKIN), [Half(G.eye_c + fwd * G.eye_r * 0.3, fwd)], k=0.004 * S))
    # the upper lip: a fat rubbery roll along the mouth's arc, its corners swept back
    lip = []
    for a in np.linspace(0.0, 1.0, 6):
        x = a * G.mw
        y = G.mouth[1] + (a ** 2) * 0.55 * hr[1]
        z = G.mouth[2] + 0.075 * hr[2] - (a ** 2) * 0.12 * hr[2] * k["mouth_droop"]
        lip.append(Sphere(v3((x, y, z)), (0.13 - 0.03 * a) * hr[2] + 0.006 * S, part=LIP))
    lip = Mirror(Union(lip, k=0.02 * S))
    head = Union([Clip(Union([skull, cheeks, snout], k=0.04 * S), [flat], k=0.03 * S), neck, gill, rim, lip], k=0.022 * S)
    # the nostrils: two small pits on top of the snout
    nos = Mirror(Sphere(v3((0.3 * hr[0], G.front_y + 0.2 * hr[1], G.mouth[2] + 0.42 * hr[2])), 0.016 * S))
    head = Cut(head, [nos], k=0.005 * S)
    # the mouth: a long hollow under the upper lip where the lower jaw sits; its back is the dark of the mouth
    hollow = Clip(Ellipsoid(G.mouth + v3((0, 0.18 * hr[1], -0.1 * hr[2])), (G.mw * 0.98, 0.36 * hr[1], 0.2 * hr[2])), [below_mouth(G)])
    head = Cut(head, [hollow], k=0.006 * S)
    inside = Ellipsoid(G.mouth + v3((0, 0.32 * hr[1], -0.06 * hr[2])), (G.mw * 0.8, 0.14 * hr[1], 0.13 * hr[2]), part=MOUTH)
    head = Union([head, inside], k=0.0)
    return Bump(head, lumpy(0.025 * S, 0.01 * S), 0.0012 * S)


def below_mouth(G, grow=0.0):
    """the region under the line of the mouth (its inside is below): the bottom of a long wide cylinder above it, so the corners turn up (a smile), or for a droop the top of one
    below it, so they turn down. grow > 0 shrinks the region (a gap under the lip)."""
    hr = G.head_r
    d = G.k["mouth_droop"]
    if d < 0:
        rs = hr[0] * (2.6 + 1.6 * d)
        cyl = Ellipsoid(G.mouth + v3((0, 0, rs + 0.04 * hr[2])), (rs + grow, 8.0 * hr[1], rs + grow))
        return Cut(Half(G.mouth + v3((0, 0, 0.5 * G.S)), v3((0, 0, 1))), [cyl])
    rs = hr[0] * (2.6 - 1.6 * d)
    return Ellipsoid(G.mouth + v3((0, 0, -rs + 0.04 * hr[2])), (rs - grow, 8.0 * hr[1], rs - grow))


def jaw_piece(G, kind):
    """the lower jaw: a broad shallow chin filling the mouth's hollow when shut, a fat lower lip, a tongue behind"""
    hr = G.head_r
    S = G.S
    chin = Ellipsoid(G.mouth + v3((0, 0.2 * hr[1], -0.14 * hr[2])), (G.mw * 0.95, 0.34 * hr[1], 0.19 * hr[2]), part=SKIN)
    lip = []
    for a in np.linspace(0.0, 1.0, 5):
        x = a * G.mw * 0.9
        lip.append(Sphere(v3((x, G.mouth[1] + 0.03 * hr[1] + (a ** 2) * 0.5 * hr[1], G.mouth[2] - 0.06 * hr[2])), (0.1 - 0.02 * a) * hr[2] + 0.005 * S, part=LIP))
    jaw = Union([chin, Mirror(Union(lip, k=0.015 * S))], k=0.012 * S)
    jaw = Clip(jaw, [below_mouth(G, 0.004 * S)], k=0.004 * S)
    tongue = Ellipsoid(G.mouth + v3((0, 0.3 * hr[1], -0.04 * hr[2])), (G.mw * 0.55, 0.14 * hr[1], 0.05 * hr[2]), part=TONGUE)
    return Bump(Union([jaw, tongue], k=0.008 * S), lumpy(0.012 * S, 0.006 * S), 0.0012 * S)


def eyes_piece(G, kind):
    return Mirror(Ellipsoid(G.eye_c, (G.eye_r, G.eye_r * 0.9, G.eye_r), R=G.eye_R, part=EYE))


def collar_piece(G, kind):
    """the seal round the neck: a fat lumpy ring of tar and mud packed into the vessel's mouth, reeds wound round it and tied, a little reed spout at the front left to pour water in"""
    S = G.S
    rr = np.random.default_rng(17 + len(kind))
    c = G.neck_c
    R0 = G.open_r - 0.004 * S
    tube = 0.042 * S
    ring = Torus(c + v3((0, 0, -0.004 * S)), R0, tube, part=TAR)
    blobs = []
    for i in range(9):
        a = 2 * math.pi * (i + rr.uniform(-0.3, 0.3)) / 9
        p = c + v3((math.cos(a) * R0, math.sin(a) * R0, -0.01 * S + rr.uniform(-0.01, 0.01) * S))
        blobs.append(Sphere(p, tube * rr.uniform(0.75, 1.1), part=TAR))
        if rr.random() < 0.5:      # a drip of tar running down onto the shoulders
            blobs.append(RoundCone(p, p + v3((math.cos(a) * 0.02 * S, math.sin(a) * 0.02 * S, -0.05 * S * rr.uniform(0.6, 1.2))), tube * 0.5, tube * 0.22, part=TAR))
    tar = Bump(Union([ring] + blobs, k=0.018 * S), lumpy(0.02 * S, 0.008 * S), 0.004 * S)
    # the reeds: three windings round the ring, a little tilted, and a few ties across it
    reeds = []
    for i, (tilt, dz, off) in enumerate(((5, 0.012, 0.0), (-7, -0.012, 0.8), (3, 0.026, 1.7))):
        Rm = rot(rx=tilt, ry=tilt * 0.6)
        reeds.append(Torus(c + v3((0, 0, dz * S)), R0 + tube * 0.82, 0.0075 * S, Rm=Rm, part=REED))
    for i in range(7):
        a = 2 * math.pi * (i + 0.4) / 7
        o = v3((math.cos(a), math.sin(a), 0))
        reeds.append(Torus(c + o * R0, tube * 1.05, 0.006 * S, Rm=np.stack([o, v3((0, 0, 1)), v3((-math.sin(a), math.cos(a), 0))], 1).astype(F), part=REED))
    # the spout: a short hollow reed stuck through the seal, its end open
    a = math.radians(-58)
    root = c + v3((math.cos(a) * R0, math.sin(a) * R0, 0.0))
    d = unit((math.cos(a), math.sin(a), 0.7))
    tip = root + d * 0.075 * S
    spout = Cut(RoundCone(root - d * 0.02 * S, tip, 0.016 * S, 0.019 * S, part=REED), [RoundCone(root, tip + d * 0.02 * S, 0.009 * S, 0.012 * S)])
    return Union([tar, Union(reeds + [spout], k=0.003 * S)], k=0.006 * S)


def patch_piece(G, kind):
    """tar slapped over the bowl's cracks (the chief's)"""
    S = G.S
    out = []
    for d, rad in G.k["patches"]:
        p, n = G.vessel_pt(d)
        shell = Cut(Ellipsoid(G.vc, (G.vr + 0.007 * S, G.vr + 0.007 * S, G.vr * G.k["sq"] + 0.007 * S)), [Ellipsoid(G.vc, (G.vr - 0.002 * S, G.vr - 0.002 * S, G.vr * G.k["sq"] - 0.002 * S))])
        blob = Clip(shell, [Ellipsoid(p, (rad * G.vr, rad * G.vr * 0.8, rad * G.vr), R=np.stack([unit(np.cross(n, v3((0, 0, 1))) + 1e-4), unit(np.cross(n, np.cross(n, v3((0, 0, 1))) + 1e-4)), n], 1).astype(F))], k=0.006 * S)
        out.append(Bump(blob, lumpy(0.012 * S, 0.005 * S), 0.003 * S))
    return Union(out, part=TAR)


def label_piece(G, kind):
    """the kid's jar still has a scrap of its paper label, peeling"""
    S = G.S
    zc = G.z_open + G.jar_h * 0.55
    r = jar_radius(G)
    band = Cut(RoundCone(v3((0, G.vc[1], zc - 0.05 * S)), v3((0, G.vc[1], zc + 0.06 * S)), r + 0.0035 * S, r + 0.0035 * S), [RoundCone(v3((0, G.vc[1], zc - 0.2 * S)), v3((0, G.vc[1], zc + 0.2 * S)), r - 0.001 * S, r - 0.001 * S)])
    keep = [Half(v3((0.0, G.vc[1], 0)), unit((-1.0, -0.6, 0.0))), Half(v3((0.0, G.vc[1], 0)), unit((0.5, -1.0, 0.0))),
            Half(v3((0, 0, zc + 0.045 * S)), v3((0, 0, 1))), Half(v3((0, 0, zc - 0.04 * S)), v3((0, 0, -1)))]
    return Union([Clip(band, keep, k=0.002 * S)], part=LABEL)


def jar_radius(G):
    return G.vr


def arms_piece(G, kind):
    S = G.S
    up = RoundCone(G.shoulder, G.elbow, 0.045 * S, 0.035 * S, part=SKIN)
    return Mirror(Union([up, Sphere(G.shoulder, 0.052 * S, part=SKIN)], k=0.015 * S))


def fin_hand(G):
    """a pectoral fin for a hand: a fleshy wrist and a paddle of fin with four bony rays ending in little knuckle nubs, hanging along the body"""
    S = G.S
    w = G.elbow
    u = unit((0.2 + 0.4 * max(0.0, G.k["wf"] - 1.0), -0.12, -1.0))
    v = unit(np.cross(u, v3((1, 0, 0))))
    if v[1] > 0:
        v = -v
    n = np.cross(u, v)
    v = unit(v * math.cos(math.radians(40)) - n * math.sin(math.radians(40)))      # (the paddle turned to face forward a little: edge on, from the front it read as a twig)
    n = np.cross(u, v)
    R = np.stack([u, v, n], 1).astype(F)
    poly = np.asarray([(0.0, -0.022), (0.04, -0.045), (0.09, -0.052), (0.125, -0.036), (0.14, -0.006), (0.133, 0.024), (0.105, 0.045), (0.05, 0.042), (0.0, 0.022)], F) * S
    fin = Slab(w + u * 0.02 * S, poly, 0.0055 * S, rr=0.004 * S, R=R, part=FIN)
    wrist = RoundCone(w, w + u * 0.035 * S, 0.036 * S, 0.026 * S, part=SKIN)
    rays = []
    for p in (poly[2], poly[3], poly[4], poly[5], poly[6]):
        tip = w + u * 0.02 * S + (u * p[0] + v * p[1]) * 0.97
        rays.append(RoundCone(w + u * 0.02 * S, tip, 0.008 * S, 0.0045 * S, part=RAY))
        rays.append(Sphere(tip, 0.0085 * S, part=RAY))
    return Union([Union([fin] + rays, k=0.004 * S), wrist], k=0.01 * S)


def hands_piece(G, kind):
    return Mirror(fin_hand(G))


def legs_piece(G, kind):
    S = G.S
    knee = (G.hip + G.ankle) * 0.5 + v3((0.004 * S, -0.012 * S * G.k["lf"], 0))
    r0 = 0.068 * S if G.k["lf"] < 1.3 else 0.052 * S
    leg = Union([RoundCone(G.hip, knee, r0, r0 * 0.86, part=SKIN), RoundCone(knee, G.ankle, r0 * 0.86, r0 * 0.72, part=SKIN)], k=0.012 * S)
    return Mirror(Bump(leg, lambda P: noise3(sym(P), 0.015 * S), 0.0012 * S))


def feet_piece(G, kind):
    """a webbed foot: three long toes splayed forward, webbing between, a heel; flat underneath"""
    S = G.S
    a = G.ankle
    heel = Ellipsoid(v3((a[0], a[1] + 0.01 * S, 0.03 * S)), (0.05 * S, 0.055 * S, 0.035 * S), part=TOE)
    toes, tips = [], []
    for ang, ln in ((-26, 0.15), (0, 0.17), (24, 0.14)):
        d = unit((math.sin(math.radians(ang)), -math.cos(math.radians(ang)), 0.0))
        tip = v3((a[0], a[1], 0.014 * S)) + d * ln * S
        toes.append(RoundCone(v3((a[0], a[1] - 0.02 * S, 0.03 * S)), tip, 0.022 * S, 0.012 * S, part=TOE))
        toes.append(Sphere(tip + d * 0.006 * S, 0.015 * S, part=TOE))
        tips.append(tip)
    rel = [(float(t[0] - a[0]), float(t[1] - a[1])) for t in tips]
    notch = lambda p, q: ((p[0] + q[0]) * 0.5, (p[1] + q[1]) * 0.5 + 0.035 * S)
    poly = [(-0.03 * S, -0.02 * S), rel[0], notch(rel[0], rel[1]), rel[1], notch(rel[1], rel[2]), rel[2], (0.03 * S, -0.02 * S)]
    web = Slab(v3((a[0], a[1], 0.012 * S)), np.asarray(poly, F), 0.0055 * S, rr=0.004 * S, part=WEB)
    foot = Union([heel, Union(toes, k=0.01 * S), web], k=0.012 * S)
    foot = Clip(foot, [Half(v3((0, 0, 0.0)), v3((0, 0, -1)))], k=0.004 * S)
    return Mirror(foot)


def stick_piece(G, kind):
    """the fisher's fishing stick: a crooked swamp branch held in the right fin, pointing out and up, a knot or two"""
    S = G.S
    w = G.elbow * v3((-1, 1, 1))
    grip = w + v3((-0.01 * S, -0.02 * S, -0.085 * S))
    pts = [grip + v3((0.01, 0.06, -0.1)) * S, grip, grip + v3((-0.06, -0.16, 0.14)) * S, grip + v3((-0.1, -0.3, 0.33)) * S, grip + v3((-0.11, -0.42, 0.55)) * S, grip + v3((-0.15, -0.5, 0.74)) * S]
    rads = [0.017, 0.016, 0.014, 0.012, 0.009, 0.006]
    segs = [RoundCone(pts[i], pts[i + 1], rads[i] * S, rads[i + 1] * S, part=WOOD) for i in range(len(pts) - 1)]
    knots = [Sphere(pts[2] + v3((0.008, 0, 0)) * S, 0.017 * S, part=WOOD), Sphere(pts[3] + v3((-0.006, 0.0, 0.004)) * S, 0.014 * S, part=WOOD)]
    twig = RoundCone(pts[3], pts[3] + v3((-0.08, 0.02, 0.05)) * S, 0.008 * S, 0.003 * S, part=WOOD)
    G.stick_tip = pts[-1]
    return Bump(Union(segs + knots + [twig], k=0.008 * S), lambda P: noise3(P, 0.01 * S), 0.0015 * S)


def crystal_piece(G, kind):
    """a little cluster of DORBATELEPHINIUM in the bowl's water, by the neck (hidden until the trade: the game shows it with set_warm)"""
    S = G.S
    c = G.crystal
    s = 0.85 if G.k["vessel"] == "bowl" else 0.6
    kids = [Gem(c, np.asarray([0.016, 0.016, 0.016, 0.016, 0.012, 0.05], F) * S * s, soft=0.05, R=rot(rx=12, ry=-18), part=CRYSTAL),
            Gem(c + v3((0.018, 0.006, -0.008)) * S * s, np.asarray([0.011, 0.011, 0.011, 0.011, 0.01, 0.034], F) * S * s, soft=0.05, R=rot(rx=-10, ry=40), part=CRYSTAL),
            Gem(c + v3((-0.016, 0.004, -0.01)) * S * s, np.asarray([0.01, 0.01, 0.01, 0.01, 0.008, 0.028], F) * S * s, soft=0.05, R=rot(rx=8, ry=-48), part=CRYSTAL)]
    return Union(kids, k=0.002 * S)


# name, shape builder, voxel (x S), joint rule, game material, texture density
PIECES = [
    ("body", body_piece, 0.0042, "belly", "skin", 1.0),
    ("tail", tail_piece, 0.0026, "tail", "skin", 0.7),
    ("crest", crest_piece, 0.0022, "spine", "skin", 0.7),
    ("head", head_piece, 0.0022, "head", "head", 1.8),
    ("jaw", jaw_piece, 0.0016, "jaw", "head", 1.3),
    ("eyes", eyes_piece, 0.0014, "head", "eye", 0.8),
    ("collar", collar_piece, 0.0024, "bowl", "tar", 0.9),
    ("arms", arms_piece, 0.0028, "arm", "skin", 0.5),
    ("hands", hands_piece, 0.0019, "hand", "skin", 0.8),
    ("legs", legs_piece, 0.003, "leg", "skin", 0.5),
    ("feet", feet_piece, 0.0022, "foot", "skin", 0.7),
    ("patch", patch_piece, 0.0022, "bowl", "tar", 0.6),
    ("label", label_piece, 0.0016, "bowl", "skin", 0.8),
    ("stick", stick_piece, 0.0022, "handR", "skin", 0.5),
    ("crystal", crystal_piece, 0.0012, "crystal", "glow", 0.3),
]
BUDGET = {"body": 1500, "tail": 500, "crest": 420, "head": 2400, "jaw": 420, "eyes": 260, "collar": 1300, "arms": 220, "hands": 560, "legs": 300, "feet": 640, "patch": 300,
          "label": 160, "stick": 340, "crystal": 120}


def pieces_of(kind):
    k = KINDS[kind]
    out = []
    for p in PIECES:
        if p[0] == "patch" and not k["patches"]:
            continue
        if p[0] == "label" and not k["label"]:
            continue
        if p[0] == "stick" and not k["stick"]:
            continue
        out.append(p)
    return out


# ---- paint ---------------------------------------------------------------------------------------------------------------------------------------------------------------

def make_painter(G, kind):
    k = G.k
    pal = {nm: hexc(h) for nm, h in k["pal"].items()}
    S = G.S

    def mix(col, m, c, a):
        a = np.broadcast_to(np.asarray(a, F), (len(col),))
        w = (m.astype(F) * a)[:, None]
        return col * (1.0 - w) + c * w

    def paint(c):
        P, N = c.P, c.N
        n = len(P)
        pt = c.part
        Pa = sym(P)
        col = np.tile(pal["skin"], (n, 1))
        rough = np.full(n, 0.5, F)
        skin = np.isin(pt, (SKIN, LIP, FIN, RAY, WEB, TOE))
        # countershading: the back and top dark, the belly and throat pale (by place and facing, so it has no hard edge)
        back = np.clip(N[:, 1] * 0.8 + 0.2, 0.0, 1.0)
        up = np.clip(N[:, 2], 0.0, 1.0)
        dark = np.clip(back * 0.7 + up * 0.45, 0.0, 1.0)
        col = mix(col, skin, pal["back"], dark * 0.75)
        front = np.clip(-N[:, 1], 0.0, 1.0)
        belly = kpaint.smooth(0.45, 0.85, front) * (1.0 - kpaint.smooth(G.body_c[2] + 0.2 * G.body_r[2], G.top, P[:, 2])) * (1.0 - kpaint.smooth(G.body_r[0] * 0.3, G.body_r[0] * 0.65, np.abs(P[:, 0])))
        belly = np.maximum(belly, kpaint.smooth(0.3, 0.9, -N[:, 2]) * (P[:, 2] > G.bz) * 0.8)
        # the head's own throat and chin pale
        inhead = P[:, 2] > G.z_open
        throat = kpaint.smooth(0.0, 0.7, -N[:, 2] + 0.3 * front) * inhead
        col = mix(col, skin & (pt == SKIN), pal["belly"], np.maximum(belly, throat * 0.85))
        # mottling: big soft dark blotches, then small light flecks
        bl = noise3(Pa * v3((1.0, 1.0, 0.8)), 0.045 * S) * 0.7 + noise3(Pa + 5.0, 0.02 * S) * 0.3
        col = mix(col, skin, pal["spot"], kpaint.smooth(0.08, 0.32, bl) * 0.8 * (1.0 - 0.5 * belly))
        fl = noise3(Pa + 9.0, 0.011 * S)
        col = mix(col, skin, pal["fleck"], kpaint.smooth(0.42, 0.62, fl) * 0.55)
        # fins: the membrane paler and see-through looking, the rays dark, a dark rim
        m = pt == FIN
        col[m] = col[m] * 0.4 + pal["fin"] * 0.6
        col = mix(col, m, pal["ray"], kpaint.smooth(0.6, 1.0, c.wear) * 0.6)
        m = pt == RAY
        col[m] = col[m] * 0.35 + pal["ray"] * 0.65
        for part, key in ((LIP, "lip"), (MOUTH, "mouth"), (TONGUE, "tongue"), (WEB, "web"), (TOE, "toe"), (GUM, "gum")):
            m = pt == part
            col[m] = col[m] * 0.25 + pal[key] * 0.75 if part in (LIP, WEB, TOE) else pal[key]
        # the lips: paler at their roll, the line of the mouth dark
        m = pt == LIP
        col = mix(col, m, np.minimum(1.0, pal["lip"] * 1.25), kpaint.smooth(0.4, 1.0, c.wear) * 0.5)
        # the toes' tips and the knuckle nubs worn pale
        m = np.isin(pt, (TOE, RAY))
        col = mix(col, m, np.minimum(1.0, pal["belly"] * 0.9), kpaint.smooth(0.55, 1.0, c.wear) * 0.35)
        # tar: near black, glossy, mud brown in its hollows and rubbed edges
        m = pt == TAR
        if m.any():
            mud = kpaint.smooth(-0.1, 0.4, noise3(P + 2.0, 0.018 * S))
            col[m] = pal["tar"] * (1.0 - 0.75 * mud[m, None]) + pal["mud"] * 0.75 * mud[m, None]
            col = mix(col, m, pal["mud"] * 1.6, kpaint.smooth(0.4, 1.0, c.wear) * 0.55)
            rough[m] = 0.3
        m = pt == REED
        if m.any():
            st = noise3((P * v3((1.0, 1.0, 0.2))).astype(F) + 4.0, 0.004 * S)
            col[m] = pal["reed"] * (1.0 - 0.5 * kpaint.smooth(-0.2, 0.6, st[m])[:, None]) + pal["reed2"] * 0.5 * kpaint.smooth(-0.2, 0.6, st[m])[:, None]
        m = pt == WOOD
        if m.any():
            st = noise3((P * v3((3.0, 3.0, 0.3))).astype(F), 0.01 * S)
            col[m] = hexc("4a3626") * (0.75 + 0.35 * st[m, None]) + hexc("7a6044") * kpaint.smooth(0.55, 1.0, c.wear[m])[:, None] * 0.4
        m = pt == CRYSTAL
        col[m] = hexc("ff7ae0") * (0.7 + 0.3 * c.wear[m, None])
        rough[m] = 0.15
        m = pt == LABEL
        if m.any():
            zc = G.z_open + G.jar_h * 0.55
            ang = np.arctan2(P[m, 0], -(P[m, 1] - G.vc[1]))
            stripe = (np.abs(P[m, 2] - zc) < 0.012 * S) | (np.abs(np.sin(ang * 9.0)) < 0.12) & (np.abs(P[m, 2] - zc) < 0.03 * S)
            lc = np.tile(hexc("d8cca8"), (int(m.sum()), 1))
            lc[stripe] = hexc("a04a3a")
            stain = kpaint.smooth(0.0, 0.5, noise3(P[m] + 1.0, 0.015 * S))
            col[m] = lc * (1.0 - 0.45 * stain[:, None]) + hexc("6a5a36") * 0.45 * stain[:, None]
        # the eyes: a black pupil in a gold ring, a dim olive edge, a fixed catchlight high and to the outside
        m = pt == EYE
        if m.any():
            q = Pa[m] - G.eye_c
            loc = q @ G.eye_R
            r = np.sqrt(loc[:, 0] ** 2 + loc[:, 2] ** 2) / G.eye_r
            facing = -loc[:, 1] / G.eye_r
            ce = np.tile(pal["eye"], (int(m.sum()), 1))
            iris = (r < 0.82) & (facing > 0.2)
            ce[iris] = pal["iris"] * (0.65 + 0.35 * np.clip(1.0 - r[iris] * 0.8 + 0.1 * np.sin(np.arctan2(loc[iris, 2], loc[iris, 0]) * 14.0)[:], 0, 1))[:, None]
            pupil = (r < 0.44) & (facing > 0.2)
            ce[pupil] = pal["eye"]
            glint = np.sqrt((loc[:, 0] / G.eye_r - 0.22) ** 2 + (loc[:, 2] / G.eye_r - 0.3) ** 2) < 0.17
            ce[glint & (facing > 0.3)] = v3((0.95, 0.95, 0.9))
            col[m] = ce
            rough[m] = 0.06
        # occlusion and creases (light: the head sits in water, the batch adds no more)
        col *= (0.5 + 0.5 * c.ao)[:, None]
        col *= (1.0 - 0.28 * c.cavity)[:, None]
        c.col = np.clip(col, 0.0, 1.0).astype(F)
        c.rough = rough
        c.bump[:] = 0.0
        # ink: a liner round each eye, the crescent of each gill cover, the mouth's corners
        mk = np.isin(pt, (SKIN, LIP))
        q = Pa - G.eye_c
        loc = q @ G.eye_R
        rr_ = np.sqrt(loc[:, 0] ** 2 + loc[:, 2] ** 2)
        near = mk & (np.linalg.norm(q, axis=1) < G.eye_r * 1.6)
        c.draw(near, np.abs(rr_ - G.eye_r * 1.02), 0.0028 * S, 0.7)
        hr = G.head_r
        gc = G.hc + v3((0.5 * hr[0], 0.05 * hr[1], -0.25 * hr[2]))
        gq = Pa - gc
        gd = np.abs(np.sqrt((gq[:, 1] / (0.42 * hr[1])) ** 2 + (gq[:, 2] / (0.62 * hr[2])) ** 2) - 1.0) * 0.5 * hr[1]
        gm = mk & (Pa[:, 0] > 0.55 * hr[0]) & (gq[:, 1] > 0.0) & (gq[:, 2] < 0.2 * hr[2]) & (gq[:, 2] > -0.55 * hr[2]) & (P[:, 2] > G.z_open + 0.02 * S)
        c.draw(gm, gd, 0.0022 * S, 0.6)
    return paint


# ---- plain meshes: barbels and the fishing line ------------------------------------------------------------------------------------------------------------------------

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


def tube(path, r0, r1, c0, c1, sides=6):
    """a tapering tube along path (verts, faces, colours), capped at both ends"""
    T = np.gradient(path, axis=0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    verts, faces, cols = [], [], []
    n = len(path)
    for i in range(n):
        u = i / max(1, n - 1)
        r = r0 * (1 - u) + r1 * u
        t_ = T[i]
        x = unit(np.cross(t_, v3((0, 0, 1)) if abs(t_[2]) < 0.9 else v3((1, 0, 0))))
        y = np.cross(t_, x)
        for q in range(sides):
            an = 2 * math.pi * q / sides
            verts.append(path[i] + (x * math.cos(an) + y * math.sin(an)) * r)
            cols.append(c0 * (1 - u) + c1 * u)
        if i > 0:
            b0, b1 = (i - 1) * sides, i * sides
            for q in range(sides):
                q2 = (q + 1) % sides
                faces.append([b0 + q, b0 + q2, b1 + q2, b1 + q])
    tip = len(verts)
    verts.append(path[-1] + T[-1] * r1)
    cols.append(c1)
    b1 = (n - 1) * sides
    for q in range(sides):
        faces.append([b1 + q, b1 + (q + 1) % sides, tip])
    faces.append(list(reversed(range(sides))))
    return verts, faces, cols


def inside_vessel(G, p, margin=0.88):
    """p pulled inside the vessel (barbels curl along the glass, never through it)"""
    if G.k["vessel"] == "bowl":
        r = v3((G.vr, G.vr, G.vr * G.k["sq"])) * margin
        q = (p - G.vc) / r
        L = float(np.linalg.norm(q))
        return G.vc + q / L * r if L > 1.0 else p
    rj = jar_radius(G) * margin
    q = p - G.vc
    h = math.hypot(q[0], q[1])
    if h > rj:
        p = G.vc + v3((q[0] * rj / h, q[1] * rj / h, q[2]))
    return p


def barbel_geo(G, kind):
    """the left upper barbel in two segments (from the lip's corner, out and drooping, curling inside the bowl) and the two short chin barbels (one mesh, on the jaw).
    Returns [(verts, faces, cols)] for barbL0, barbL1, the chin, and the knuckle between the segments."""
    k = G.k
    hr = G.head_r
    S = G.S
    ln, droop = k["barb"]
    ln *= G.vr
    root = G.barb_root
    pts = [root]
    d = unit((1.0, -0.7, -0.05 - 0.5 * droop))
    p = root.copy()
    for i in range(6):
        p = p + d * ln / 6
        p = inside_vessel(G, p)
        pts.append(p.copy())
        d = unit(d + v3((0.15, 0.25, -0.55 * droop - 0.1)))
    path = catmull(pts, 4)
    base = hexc(k["pal"]["back"]) * 0.9
    tipc = hexc(k["pal"]["lip"]) * 0.9
    mid = len(path) // 2
    r0 = 0.0085 * S
    s0 = tube(path[:mid + 1], r0, r0 * 0.6, base, base * 0.7 + tipc * 0.3)
    s1 = tube(path[mid:], r0 * 0.6, r0 * 0.18, base * 0.7 + tipc * 0.3, tipc)
    # chin barbels: two pairs under the jaw, short, hanging
    cv, cf, cc = [], [], []
    for side in (1.0, -1.0):
        for dx, ln2 in ((0.42, k["chin"]),):
            a = v3((side * dx * G.mw, G.mouth[1] + 0.12 * hr[1] + dx * 0.25 * hr[1], G.mouth[2] - 0.22 * hr[2]))
            q = [a, a + v3((side * 0.35, -0.25, -0.45)) * ln2 * G.vr * 0.5, a + v3((side * 0.85, -0.2, -0.7)) * ln2 * G.vr * 0.5, a + v3((side * 1.25, -0.05, -0.75)) * ln2 * G.vr * 0.5]      # (flaring out and curling up: hanging straight they read as fangs)
            q = [inside_vessel(G, x) for x in q]
            v, f, c = tube(catmull(q, 4), 0.0055 * S, 0.002 * S, base, tipc, sides=5)
            b = len(cv)
            cv += v
            cc += c
            cf += [[b + i for i in ff] for ff in f]
    return [s0, s1, (cv, cf, cc)], path[0], path[mid]


def line_geo(G):
    """the fishing line from the stick's tip, hanging, and a fat seed-pod float on it"""
    S = G.S
    tip = G.stick_tip
    end = tip + v3((-0.02, -0.04, -0.38)) * S
    path = catmull([tip, tip + v3((-0.01, -0.03, -0.12)) * S, end], 5)
    v, f, c = tube(path, 0.0016 * S, 0.0016 * S, v3((0.6, 0.58, 0.5)), v3((0.5, 0.48, 0.42)), sides=4)
    bv, bf = ball_mesh(end + v3((0, 0, 0.03 * S)), 0.022 * S, 8, 6)
    b = len(v)
    v += bv
    f += [[b + i for i in ff] for ff in bf]
    for p in bv:
        c.append(hexc("c45a2a") if p[2] > end[2] + 0.03 * S else hexc("e8dcc0"))
    return v, f, c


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
            c = cols[lp.vert.index] if lp.vert.index < len(cols) else cols[-1]
            lp[lay] = (float(c[0]), float(c[1]), float(c[2]), 1.0)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.color_attributes.active_color = me.color_attributes["Col"]
    me.color_attributes.render_color_index = me.color_attributes.find("Col")
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


# ---- the glass ---------------------------------------------------------------------------------------------------------------------------------------------------------

def glass_profile(G):
    """the vessel's outline as (radius, height) from its top down to its mouth round the neck (Blender space, about the vessel's axis)"""
    k = G.k
    vr = G.vr
    S = G.S
    if k["vessel"] == "bowl":
        sq = k["sq"]
        oz = 0.78
        phi_open = math.acos(-oz)
        prof = []
        for i in range(29):
            ph = phi_open * i / 28
            prof.append((vr * math.sin(ph), G.vc[2] + vr * sq * math.cos(ph)))
        r, z = prof[-1]
        prof += [(r + 0.008 * S, z - 0.004 * S), (r + 0.006 * S, z - 0.012 * S)]      # (the rim of its mouth, flared a little, under the tar)
        return prof
    rj = jar_radius(G)
    z0 = G.z_open
    h = G.jar_h
    rn = G.open_r + 0.004 * S
    prof = [(0.0, z0 + h), (rj * 0.55, z0 + h), (rj * 0.85, z0 + h - 0.004 * S)]
    for i in range(6):      # the bottom's rounded edge (the jar is upside down: its bottom is the top)
        a = math.pi * 0.5 * (i + 1) / 6
        prof.append((rj - 0.022 * S * (1 - math.sin(a)), z0 + h - 0.022 * S * (1 - math.cos(a))))
    prof += [(rj, z0 + h * 0.3)]
    for i in range(7):      # the shoulder, down to the neck
        a = math.pi * 0.5 * (i + 1) / 7
        prof.append((rn + (rj - rn) * math.cos(a), z0 + h * 0.3 - h * 0.18 * math.sin(a)))
    zn = z0 + h * 0.12
    prof += [(rn, zn - 0.006 * S), (rn + 0.006 * S, zn - 0.012 * S), (rn, zn - 0.018 * S), (rn + 0.006 * S, zn - 0.024 * S), (rn, zn - 0.03 * S), (rn + 0.004 * S, z0 - 0.008 * S)]
    return prof


def make_glass(G):
    """the vessel as a lathed shell, normals out; the fisher's is dented, the chief's old glass a little wavy"""
    k = G.k
    S = G.S
    prof = glass_profile(G)
    seg = 40
    bm = bmesh.new()
    rings = []
    ax = v3((G.vc[0], G.vc[1], 0.0))
    rng = np.random.default_rng(4)
    for (r, z) in prof:
        ring = []
        for q in range(seg if r > 1e-5 else 1):
            a = 2 * math.pi * q / seg
            p = ax + v3((r * math.sin(a), -r * math.cos(a), z))
            if k["dent"] is not None:
                d, depth, rad = k["dent"]
                d = unit(d)
                rel = p - G.vc
                w = math.exp(-(np.linalg.norm(unit(rel) - d) / (rad)) ** 2 * 1.2)
                p = p - unit(rel) * depth * G.vr * w * 0.6
            if kind_is(G, "chief"):
                rel = p - G.vc
                p = p + unit(rel) * 0.003 * S * math.sin(z * 90.0 + a * 3.0)
            ring.append(bm.verts.new(tuple(p)))
        rings.append(ring)
    for i in range(len(rings) - 1):
        a, b = rings[i], rings[i + 1]
        if len(a) == 1:
            for q in range(seg):
                bm.faces.new((a[0], b[(q + 1) % seg], b[q]))
        else:
            for q in range(seg):
                q2 = (q + 1) % seg
                bm.faces.new((a[q], a[q2], b[q2], b[q]))
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = True
    me = bpy.data.meshes.new("bf_glass")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("bf_glass", me)
    bpy.context.scene.collection.objects.link(ob)
    m = bpy.data.materials.new("bowl_glass")
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (0.32, 0.36, 0.2, 1.0)
    b.inputs["Roughness"].default_value = 0.05
    b.inputs["Alpha"].default_value = 0.3
    try:
        m.surface_render_method = "BLENDED"
    except Exception:
        pass
    me.materials.append(m)
    return ob


def kind_is(G, name):
    return G.k is KINDS[name]


# ---- joints --------------------------------------------------------------------------------------------------------------------------------------------------------------

def joints(G, barb_knots):
    """the rig: name -> (world position, parent). Shared by every kind (only the positions differ)."""
    S = G.S
    J = {}
    J["pelvis"] = (v3((0, 0, G.hip[2])), None)
    J["spine"] = (G.body_c.copy(), "pelvis")
    J["belly"] = (G.body_c.copy(), "spine")
    J["chest"] = (v3((0, 0, G.top - 0.05 * S)), "spine")
    J["neck"] = (v3((0, G.y_open, G.z_open - 0.03 * S)), "chest")
    J["bowl"] = (G.neck_c.copy(), "neck")                      # the vessel and its collar; the game draws the glass on this joint
    J["crystal"] = (G.crystal.copy(), "bowl")
    J["head"] = (G.neck_c + v3((0, 0, 0.01 * S)), "neck")      # the fish head, turning inside its bowl
    J["jaw"] = (G.jaw.copy(), "head")
    J["mouth"] = (G.mouth + v3((0, -0.04 * G.head_r[1], -0.02 * G.head_r[2])), "head")
    J["tail"] = (G.tail_root.copy(), "pelvis")
    J["seat"] = (G.seat.copy(), "pelvis")
    for s, t in ((1.0, "L"), (-1.0, "R")):
        m = v3((s, 1, 1))
        J["arm" + t] = (G.shoulder * m, "chest")
        J["hand" + t] = (G.elbow * m, "arm" + t)
        J["leg" + t] = (G.hip * m, "pelvis")
        J["foot" + t] = (G.ankle * m, "leg" + t)
        J["barb" + t + "0"] = (barb_knots[0] * m, "head")
        J["barb" + t + "1"] = (barb_knots[1] * m, "barb" + t + "0")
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

def game_mat(name, rough, img=None, vcol=False, emit_tex=False, emit=None):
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
        if emit_tex:
            nt.links.new(t.outputs["Color"], b.inputs["Emission Color"])
            b.inputs["Emission Strength"].default_value = 1.0
    elif vcol:
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "Col"
        nt.links.new(vc.outputs["Color"], b.inputs["Base Color"])
    if emit is not None:
        b.inputs["Emission Color"].default_value = tuple(emit) + (1.0,)
        b.inputs["Emission Strength"].default_value = 1.0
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
    m = bpy.data.materials.new("bf_bake")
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


SIDED = ("arm", "hand", "leg", "foot")


def split_low(low, piece_names, rules, E, mats):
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
        j, mt = rules[pn]
        if j in SIDED:
            j = j + ("L" if cen[i, 0] >= 0 else "R")
        groups.setdefault((j, mt), []).append(i)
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
        nm = bpy.data.meshes.new("bf_%s_%s" % (j, mt))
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

def render(G, out_prefix, views, top, glass, px=760):
    sc = bpy.context.scene
    look._engine(sc, True)
    sc.render.resolution_x = int(px * 0.8)
    sc.render.resolution_y = px
    top += 0.03
    paths = []
    for v in views:
        if v.startswith("face@"):
            a = math.radians(float(v[5:]))
            hz = G.hc[2]
            d = G.vr * 7.0
            loc = (d * math.sin(a), -d * math.cos(a), hz + G.vr * 0.4)
            cam = look._camera("cam_" + v, loc, (0.0, G.hc[1], hz), lens=85.0)
            if glass is not None:
                glass.hide_render = True
        else:
            a = {"front": 0.0, "q3": -35.0, "side": -90.0, "back": 180.0, "q3l": 40.0}[v]
            a = math.radians(a)
            loc = (8.0 * math.sin(a), -8.0 * math.cos(a), top * 0.5 + (0.6 if v.startswith("q3") else 0.0))
            cam = look._camera("cam_" + v, loc, (0.0, 0.0, top * 0.5), ortho=top * 1.06)
            if glass is not None:
                glass.hide_render = False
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
    pmat = kpaint.material("M_bf_paint_" + kind)
    plist = pieces_of(kind)
    pieces = [(nm, fn(G, kind), h * G.S, rule, mt, dens) for nm, fn, h, rule, mt, dens in plist]
    world = Union([p[1] for p in pieces if p[0] != "crystal"])
    painter = make_painter(G, kind)
    highs = []
    for nm, shape, h, _, _, _ in pieces:
        t = time.time()
        ob = mesher.build(shape, "%s_%s" % (kind, nm), h=h)
        kpaint.paint(ob, shape, world, painter, pmat)
        highs.append(ob)
        print("PIECE %s %s: %d faces, %.1f s" % (kind, nm, len(ob.data.polygons), time.time() - t), flush=True)
    segs, k0, k1 = barbel_geo(G, kind)
    extra = []
    for si, (V, Fc, C) in enumerate(segs[:2]):
        for t, mir in (("L", False), ("R", True)):
            extra.append(("barb%s%d" % (t, si), mesh_from("bf_barb%s%d" % (t, si), V, Fc, C, mirror=mir)))
    extra.append(("jaw", mesh_from("bf_chinbarbs", *segs[2])))
    if KINDS[kind]["stick"]:
        extra.append(("handR", mesh_from("bf_line", *line_geo(G))))
    bm_ = game_mat("wet_c8c0a0_8_0_b", 0.5, vcol=True)
    for _, ob in extra:
        ob.data.materials.append(bm_)
    glass = make_glass(G)
    J = joints(G, (k0, k1))
    top = G.vtop
    if clay:
        paths = render(G, os.path.join(out, "clay"), views, top, glass)
        look.sheet(paths, os.path.join(out, "sheet_clay.png"), h=760)
        print("SHEET", os.path.join(out, "sheet_clay.png"), "%.1f s" % (time.time() - t0), flush=True)
        return
    # the game model
    names = [p[0] for p in pieces]
    low = kgame.make_low([(nm, ob) for nm, ob in zip(names, highs)], BUDGET, "bf_low_" + kind)
    kgame.unwrap(low, names, {p[0]: p[5] for p in pieces})
    png = os.path.join(out, "bowlfish_%s_albedo.png" % kind)
    img = bake_albedo(low, highs, pmat, png, 2048)
    tris = kgame._tris(low.data)
    print("GAME %s low %d tris, baked, %.1f s" % (kind, tris, time.time() - t0), flush=True)
    # materials: their names carry the batch's options (enemies/creature_model.gd): wet_<rim hex>_<rim %>_<glow source>_<tag>; the head's glows with the copy's glow A (set_warm)
    mats = {"skin": game_mat("wet_b8c890_9_0_s", 0.5, img), "head": game_mat("wet_c0d0a0_10_1_h", 0.42, img, emit_tex=True), "eye": game_mat("wet_e0e8d0_30_0_e", 0.06, img),
            "tar": game_mat("tar_t", 0.3, img), "glow": game_mat("glow_1_c", 0.15, img, emit=(1.0, 0.24, 0.78))}
    rules = {p[0]: (p[3], p[4]) for p in plist}
    E = make_joints(J)
    parts = split_low(low, names, rules, E, mats)
    for nm, ob in extra:
        ob.parent = E[nm]
        ob.matrix_parent_inverse = E[nm].matrix_world.inverted()
        parts.append(ob)
    glass.parent = E["bowl"]
    glass.matrix_parent_inverse = E["bowl"].matrix_world.inverted()
    parts.append(glass)
    for h in highs:
        bpy.data.objects.remove(h, do_unlink=True)
    bpy.data.objects.remove(low, do_unlink=True)
    ptris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for _, o in extra)
    gtris = sum(len(p.vertices) - 2 for p in glass.data.polygons)
    # export: glTF with its map beside it (a GLB's embedded map would be extracted again by Godot: two copies in the repository)
    os.makedirs(ASSETS, exist_ok=True)
    gl = os.path.join(ASSETS, "bowlfish_%s.gltf" % kind)
    bpy.context.view_layer.update()
    for o in list(bpy.context.scene.objects):
        o.select_set(o in parts or o.name.startswith("J_"))
    bpy.ops.export_scene.gltf(filepath=gl, export_format="GLTF_SEPARATE", export_texture_dir="", use_selection=True, export_apply=True, export_yup=True, export_normals=True,
                              export_tangents=False, export_materials="EXPORT", export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_active_vertex_color_when_no_material=True, export_extras=True, export_cameras=False, export_lights=False, export_animations=False)
    with open(gl, encoding="utf-8") as f:
        js = json.load(f)
    js.setdefault("asset", {}).setdefault("extras", {})["built"] = time.strftime("%Y-%m-%d %H:%M:%S")      # (a rebuild that only changes the .bin must still change the .gltf, or Godot keeps its old import)
    with open(gl, "w", encoding="utf-8") as f:
        json.dump(js, f, indent=1)
    import_settings(os.path.join(ASSETS, "bowlfish_%s_albedo.png" % kind))
    info = {"kind": kind, "tris": tris + ptris, "baked_tris": tris, "plain_tris": ptris, "glass_tris": gtris, "parts": len(parts), "joints": len(J), "height": float(G.vtop),
            "mouth": [round(float(x), 3) for x in J["mouth"][0]], "head": [round(float(x), 3) for x in J["head"][0]], "vessel_c": [round(float(x), 3) for x in G.vc]}
    print("EXPORT", gl, info, flush=True)
    paths = render(G, os.path.join(out, "game"), views, top, glass)
    look.sheet(paths, os.path.join(out, "sheet_game.png"), h=760)
    print("SHEET", os.path.join(out, "sheet_game.png"), "%.1f s" % (time.time() - t0), flush=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "bowlfish_%s.blend" % kind))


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
