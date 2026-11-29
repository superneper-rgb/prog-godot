## FOINT CITY VIP Goth Queen: Crescent (working name). A 1.76 m pale lavender-porcelain alien goth woman with sweeping twin curved
## obsidian crescent horns ringed in silver, pointed elfin ears, sleek swept jet-black hair, huge sultry glowing violet-magenta lidded eyes
## with winged eyeliner, glossy black-plum lips, a glossy cutout black leather corset, buckled micro-skirt, diamond fishnets with thigh garters,
## long black fingerless opera gloves, silver O-ring choker, and sky-high platform boots.
import math
import numpy as np
from kit.sdf import (Sphere, Ellipsoid, RoundCone, CappedCone, Box, Torus, Gem, Slab, Half, Union, Cut, Clip, Mirror, Move, Inflate, Bump,
                     loft, rot, v3, basis, place, noise3)

HEIGHT = 1.76
REF = None

SKIN, EYE, LIP, HAIR, HORN, CORSET, SKIRT, NET, GLOVE, STRAP, SILVER, BOOT, SOLE, LASH = range(1, 15)
COLOURS = {
    SKIN: ((0.76, 0.70, 0.80), 0.45, 0.0),
    EYE: ((0.78, 0.22, 0.88), 0.12, 0.0),
    LIP: ((0.14, 0.02, 0.08), 0.22, 0.0),
    HAIR: ((0.03, 0.025, 0.04), 0.38, 0.0),
    HORN: ((0.04, 0.035, 0.055), 0.22, 0.0),
    CORSET: ((0.03, 0.025, 0.035), 0.24, 0.0),
    SKIRT: ((0.035, 0.028, 0.04), 0.30, 0.0),
    NET: ((0.64, 0.58, 0.68), 0.55, 0.0),
    GLOVE: ((0.03, 0.025, 0.035), 0.26, 0.0),
    STRAP: ((0.025, 0.02, 0.03), 0.28, 0.0),
    SILVER: ((0.84, 0.84, 0.88), 0.18, 1.0),
    BOOT: ((0.025, 0.022, 0.03), 0.16, 0.0),
    SOLE: ((0.018, 0.016, 0.02), 0.50, 0.0),
    LASH: ((0.015, 0.012, 0.018), 0.55, 0.0),
}

# Landmarks (left side +X, facing -Y, Z up)
NECK_TOP = v3((0.0, -0.005, 1.45))
SHOULDER = v3((0.146, 0.014, 1.275))
ELBOW = v3((0.255, 0.030, 1.04))
WRIST = v3((0.320, -0.015, 0.81))
HIP = v3((0.095, 0.010, 0.87))
KNEE = v3((0.105, -0.015, 0.49))
ANKLE = v3((0.108, 0.025, 0.18))
BALL = v3((0.110, -0.095, 0.0))
FLIP = np.diag([-1, 1, 1]).astype(np.float32)
H1 = basis(-(v3((0.18, -0.10, -1.0))), v3((0, 1, 0)))


def _unit(a):
    a = v3(a)
    return a / np.linalg.norm(a)


def _surface_y(shape, x, z, y0=-0.35, y1=0.15):
    ys = np.linspace(y0, y1, 1200, dtype=np.float32)
    P = np.stack([np.full_like(ys, x), ys, np.full_like(ys, z)], 1)
    d = shape.eval(P)[0]
    idx = int(np.argmax(d < 0))
    return float(ys[idx]) if d[idx] < 0 else -0.08


class Eye:
    def __init__(self, c, rad, fwd, roll=0.0, lid_up=0.22, lid_lo=0.52, arch=12.0, rim=0.0065):
        self.c, self.rad = v3(c), v3(rad)
        self.f = _unit(fwd)
        u = v3((0, 0, 1)) - self.f * self.f[2]
        u /= np.linalg.norm(u)
        s = np.cross(self.f, u)
        a = np.radians(roll)
        self.u = (u * np.cos(a) + s * np.sin(a)).astype(np.float32)
        self.s = np.cross(self.u, self.f).astype(np.float32)
        self.M = np.stack([self.s, self.u, self.f], 1).astype(np.float32)
        self.lid_up, self.lid_lo, self.arch, self.rim = lid_up, lid_lo, np.radians(arch), rim

    def mound(self):
        rs, ru, rf = self.rad
        return Ellipsoid(self.c - self.f * 0.003, (rs + self.rim * 1.35, ru + self.rim * 1.45, rf + self.rim * 0.8), R=self.M, part=SKIN)

    def opening(self):
        c, f, u, a = self.c, self.f, self.u, self.arch
        rs, ru, rf = self.rad
        nu = u * np.cos(a) - f * np.sin(a)
        nl = -u * np.cos(a) - f * np.sin(a)
        front = c + f * rf
        return Clip(Sphere(c + f * rf * 0.55, rs * 1.6), [Half(front + u * self.lid_up * ru, nu), Half(front - u * self.lid_lo * ru, nl), Half(c + f * 0.08 * rf, -f)])

    def ball(self):
        return Ellipsoid(self.c, self.rad, R=self.M, part=EYE)

    def local(self, P):
        return ((P - self.c) @ self.M) / self.rad


EYE_L = Eye((0.036, -0.084, 1.546), (0.0275, 0.0195, 0.019), (0.16, -0.985, 0.01), roll=6.5, lid_up=0.38, lid_lo=0.60, arch=12.0, rim=0.0024)
MOUTH_Z = 1.490


def skull():
    return Union([
        # Smooth feminine cranium & soft tall oval-heart face (no wide diamond cheeks, no cheek dents!)
        Ellipsoid((0.0, 0.014, 1.584), (0.088, 0.098, 0.096)),
        Ellipsoid((0.0, -0.020, 1.528), (0.075, 0.079, 0.086)),
        # Gentle soft cheekbones blended smoothly into the face
        Mirror(Ellipsoid((0.044, -0.058, 1.522), (0.031, 0.030, 0.027), R=rot(ry=-12))),
        # Soft graceful feminine jawline & rounded delicate chin
        Ellipsoid((0.0, -0.040, 1.468), (0.048, 0.052, 0.040)),
        Ellipsoid((0.0, -0.050, 1.450), (0.027, 0.034, 0.025)),
    ], k=0.034, part=SKIN)


def head_shape():
    sk = skull()
    face = Union([sk, Mirror(EYE_L.mound())], k=0.007)
    face = Cut(face, [Mirror(EYE_L.opening())], k=0.0018)
    # Delicate slim upturned goth nose + dainty nostrils
    nose = Union([
        RoundCone((0.0, -0.090, 1.556), (0.0, -0.109, 1.520), 0.0046, 0.0070, part=SKIN),
        Ellipsoid((0.0, -0.111, 1.521), (0.0066, 0.0072, 0.0058), part=SKIN),
        Mirror(Ellipsoid((0.0076, -0.101, 1.516), (0.0048, 0.0052, 0.0042), part=SKIN)),
    ], k=0.0038)
    face = Union([face, nose], k=0.0048)
    face = Cut(face, [Mirror(Ellipsoid((0.0050, -0.105, 1.512), (0.0018, 0.0034, 0.0016)))], k=0.0010)
    # Plush, soft, proportional Cupid's-bow lips seated naturally into the face
    up, lo, seam = [], [], []
    for t in np.linspace(-1.0, 1.0, 19):
        x = 0.030 * t
        z = MOUTH_Z + 0.0038 * t * t + 0.0010 * t
        y = _surface_y(sk, x, z)
        bow = 0.0024 * np.exp(-((abs(t) - 0.28) / 0.22) ** 2) - 0.0010 * np.exp(-(t / 0.14) ** 2)
        up.append((v3((x, y + 0.0042, z + 0.0034 + bow)), 0.0052 * (1.0 - 0.56 * t * t) + 0.0014))
        if abs(t) < 0.90:
            lo.append((v3((x, y + 0.0040, z - 0.0046)), 0.0070 * (1.0 - 0.64 * t * t) + 0.0015))
        seam.append((v3((x, y + 0.0005, z - 0.0004)), 0.0012 * (1.0 - 0.40 * t * t) + 0.0005))
    lips = Union([loft(up, part=LIP, k=0.0042), loft(lo, part=LIP, k=0.0042)], k=0.0020)
    lips = Cut(lips, [loft(seam, k=0.0018)], k=0.0010)
    face = Union([face, lips], k=0.0020)
    # Sharp upturned alien elfin ears
    ear = Union([
        RoundCone((0.078, 0.005, 1.528), (0.136, 0.055, 1.568), 0.014, 0.0030),
        Ellipsoid((0.080, 0.008, 1.522), (0.010, 0.016, 0.022)),
    ], k=0.007, part=SKIN)
    face = Union([face, Mirror(ear)], k=0.007)
    # Graceful slender neck
    neck = RoundCone((0.0, 0.010, 1.29), (0.0, -0.006, 1.46), 0.041, 0.034, part=SKIN)
    # Sculpted sweeping upper lash-line & dramatic winged cat-eye liner!
    l_pts = [
        (EYE_L.c - EYE_L.s * 0.021 + EYE_L.f * 0.014 + EYE_L.u * 0.005, 0.0014),
        (EYE_L.c - EYE_L.s * 0.004 + EYE_L.f * 0.0175 + EYE_L.u * 0.0105, 0.0024),
        (EYE_L.c + EYE_L.s * 0.015 + EYE_L.f * 0.0145 + EYE_L.u * 0.0100, 0.0028),
        (EYE_L.c + EYE_L.s * 0.028 + EYE_L.f * 0.0070 + EYE_L.u * 0.0112, 0.0026),
        (EYE_L.c + EYE_L.s * 0.041 + EYE_L.f * (-0.001) + EYE_L.u * 0.0185, 0.0010),
    ]
    lash = Mirror(loft(l_pts, k=0.004, part=LASH))
    # Sleek jet-black swept asymmetric goth bob hair with sharp framing locks
    crown = Ellipsoid((0.0, 0.026, 1.602), (0.108, 0.116, 0.094), part=HAIR)
    back_bob = loft([
        (v3((0.0, 0.052, 1.61)), 0.095),
        (v3((0.0, 0.072, 1.50)), 0.092),
        (v3((0.0, 0.082, 1.38)), 0.078),
    ], k=0.02, part=HAIR)
    side_l = loft([
        (v3((0.068, -0.048, 1.62)), 0.042),
        (v3((0.098, -0.032, 1.52)), 0.036),
        (v3((0.106, -0.028, 1.41)), 0.028),
        (v3((0.095, -0.038, 1.33)), 0.014),
    ], k=0.016, part=HAIR)
    # Asymmetric sweeping bang across right forehead
    bang = loft([
        (v3((0.045, -0.062, 1.648)), 0.036),
        (v3((-0.020, -0.092, 1.615)), 0.032),
        (v3((-0.085, -0.064, 1.555)), 0.028),
        (v3((-0.104, -0.035, 1.435)), 0.024),
        (v3((-0.092, -0.042, 1.340)), 0.012),
    ], k=0.015, part=HAIR)
    hair = Union([crown, back_bob, side_l, bang], k=0.020, part=HAIR)
    # Twin dramatic sweeping obsidian crescent horns!
    horn_l = loft([
        (v3((0.056, -0.018, 1.635)), 0.026),
        (v3((0.115, 0.012, 1.695)), 0.022),
        (v3((0.175, 0.045, 1.745)), 0.017),
        (v3((0.205, 0.062, 1.795)), 0.011),
        (v3((0.182, 0.052, 1.845)), 0.0055),
    ], k=0.008, part=HORN)
    horns = Mirror(horn_l)
    return Union([Union([neck, face], k=0.018), Mirror(EYE_L.ball()), lash, hair, horns], k=0.0)


def body_shape():
    """Curvaceous hourglass goth couture body: cutout leather corset, buckled mini-skirt, fishnet thighs, opera gloves, platform boots."""
    # Core anatomical hourglass torso
    pelvis = Ellipsoid((0.0, 0.012, 0.875), (0.165, 0.118, 0.115), part=SKIN)
    glutes = Mirror(Ellipsoid((0.072, 0.058, 0.855), (0.085, 0.086, 0.088), part=SKIN))
    waist = Ellipsoid((0.0, 0.008, 1.035), (0.094, 0.078, 0.105), part=SKIN)
    ribs = Ellipsoid((0.0, 0.012, 1.185), (0.128, 0.092, 0.110), part=SKIN)
    shoulders = Ellipsoid((0.0, 0.018, 1.292), (0.162, 0.066, 0.042), part=SKIN)
    bust = Mirror(Ellipsoid((0.064, -0.076, 1.185), (0.070, 0.072, 0.066), R=rot(rx=10, rz=-12), part=SKIN))
    torso_skin = Union([pelvis, glutes, waist, ribs, shoulders, bust], k=0.042, part=SKIN)

    # Glossy black leather corset hugging waist + bust (with sweet cutout chest cleavage!)
    corset_base = Clip(Inflate(torso_skin, 0.008, part=CORSET), [
        Half((0, 0, 0.945), (0, 0, -1)),
        Half((0, 0, 1.242), (0, 0, 1)),
    ])
    # Sweetheart neckline dip revealing decolletage
    dip = Ellipsoid((0.0, -0.105, 1.245), (0.062, 0.068, 0.055))
    corset = Cut(corset_base, [dip], k=0.008)
    # Halter straps rising from bust up to silver O-ring choker
    halter = Mirror(loft([
        (v3((0.066, -0.096, 1.225)), 0.011),
        (v3((0.046, -0.074, 1.295)), 0.010),
        (v3((0.022, -0.046, 1.355)), 0.009),
    ], k=0.005, part=STRAP))
    choker = Torus((0.0, 0.004, 1.362), 0.045, 0.011, part=STRAP)

    # Sleek curve-hugging black leather goth micro-skirt (hugs hourglass hips & glutes, subtle hem flare at z=0.76!)
    # Sleek curve-hugging black leather mini-skirt (seamless coverage over outer hips & thighs!)
    hip_core = Union([pelvis, glutes, Ellipsoid((0.0, 0.014, 0.785), (0.190, 0.130, 0.074))], k=0.034)
    skirt = Clip(Inflate(hip_core, 0.016, part=SKIRT), [
        Half((0, 0, 0.762), (0, 0, -1)),
        Half((0, 0, 0.958), (0, 0, 1)),
    ])
    belt = Torus((0.0, 0.010, 0.955), 0.132, 0.017, part=STRAP)

    # Curvy shapely legs in diamond fishnets + leather thigh garter straps + sky-high platform boots!
    thigh_l = loft([
        (v3((0.092, 0.012, 0.855)), 0.088),
        (v3((0.098, 0.005, 0.700)), 0.076),
        (v3((0.104, -0.008, 0.560)), 0.060),
        (v3((0.105, -0.015, 0.490)), 0.052),
    ], k=0.015, part=NET)
    calf_l = loft([
        (v3((0.105, -0.015, 0.490)), 0.051),
        (v3((0.108, 0.008, 0.380)), 0.054),
        (v3((0.108, 0.022, 0.240)), 0.042),
        (v3((0.108, 0.025, 0.175)), 0.038),
    ], k=0.014, part=NET)
    garter = Torus((0.100, 0.002, 0.665), 0.073, 0.011, part=STRAP)

    # Tall glossy black platform boots (z = 0.0 .. 0.43)
    boot_shaft = loft([
        (v3((0.108, 0.004, 0.425)), 0.059),
        (v3((0.108, 0.012, 0.340)), 0.058),
        (v3((0.108, 0.022, 0.215)), 0.048),
        (v3((0.108, 0.005, 0.145)), 0.048),
    ], k=0.012, part=BOOT)
    boot_foot = Union([
        RoundCone((0.108, 0.018, 0.145), (0.110, -0.105, 0.085), 0.046, 0.036, part=BOOT),
        Ellipsoid((0.110, -0.115, 0.082), (0.042, 0.052, 0.032), part=BOOT),
    ], k=0.012, part=BOOT)
    plat_front = Box((0.110, -0.095, 0.036), (0.044, 0.068, 0.036), rr=0.008, part=SOLE)
    heel_block = Box((0.108, 0.025, 0.072), (0.028, 0.028, 0.072), rr=0.006, part=SOLE)
    boot_straps = Union([
        Torus((0.108, 0.012, 0.385), 0.058, 0.009, part=STRAP),
        Torus((0.108, 0.018, 0.275), 0.053, 0.009, part=STRAP),
    ], k=0.003)
    leg_l = Union([Union([thigh_l, calf_l], k=0.012), garter, boot_shaft, boot_foot, plat_front, heel_block, boot_straps], k=0.004)

    # Slender bare upper arms blended smoothly into shoulders + long glossy fingerless black opera gloves!
    upper_arm = RoundCone(SHOULDER, ELBOW, 0.039, 0.031, part=SKIN)
    forearm = RoundCone(ELBOW, WRIST, 0.032, 0.024, part=GLOVE)
    glove_top = Torus(ELBOW + (SHOULDER - ELBOW) * 0.22, 0.034, 0.0085, part=STRAP)
    torso_arms = Union([torso_skin, Mirror(upper_arm)], k=0.024)
    gloves_m = Mirror(Union([forearm, glove_top], k=0.006))

    return Union([torso_arms, corset, halter, choker, skirt, belt, Mirror(leg_l), gloves_m], k=0.006)


def hands_shape():
    """Delicate manicured goth hands with sharp black-plum nails."""
    palm = Ellipsoid(WRIST - H1[:, 2] * 0.045, (0.026, 0.013, 0.042), R=H1, part=GLOVE)
    fingers = []
    for i, (off_x, flen) in enumerate(((-0.019, 0.058), (-0.006, 0.065), (0.007, 0.060), (0.019, 0.048))):
        base = WRIST - H1[:, 2] * 0.078 + H1[:, 0] * off_x
        tip = base - H1[:, 2] * flen - H1[:, 1] * 0.012
        fingers.append(RoundCone(base, tip, 0.0068, 0.0042, part=SKIN))
    thumb = RoundCone(WRIST - H1[:, 2] * 0.032 - H1[:, 0] * 0.022, WRIST - H1[:, 2] * 0.074 - H1[:, 0] * 0.042, 0.0082, 0.0048, part=SKIN)
    return Mirror(Union([palm, thumb] + fingers, k=0.005))


def jewels_shape():
    """Silver O-ring choker charm, horn rings, dangling crescent/diamond earrings, belt & garter buckles."""
    oring = Torus((0.0, -0.046, 1.355), 0.018, 0.0048, Rm=rot(rx=90), part=SILVER)
    horn_rings = Mirror(Union([
        Torus((0.120, 0.015, 1.700), 0.025, 0.005, Rm=rot(ry=45), part=SILVER),
        Torus((0.165, 0.040, 1.740), 0.020, 0.0045, Rm=rot(ry=38), part=SILVER),
    ], k=0.002))
    ear_drop = Mirror(Gem((0.125, 0.035, 1.505), (0.012, 0.012, 0.005, 0.005, 0.026, 0.026), soft=0.2, edge=0.002, part=SILVER))
    buckle = Box((0.0, -0.148, 0.952), (0.026, 0.008, 0.020), rr=0.003, part=SILVER)
    garter_b = Mirror(Box((0.100, -0.072, 0.665), (0.014, 0.006, 0.012), rr=0.002, part=SILVER))
    return Union([oring, horn_rings, ear_drop, buckle, garter_b], k=0.002)


def pieces():
    return [
        ("head", head_shape(), 0.0022),
        ("body", body_shape(), 0.0036),
        ("hands", hands_shape(), 0.0022),
        ("jewels", jewels_shape(), 0.0020),
    ]


def paint(c):
    from kit.paint import srgb, smooth
    P = c.P
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    Q = P.copy()
    Q[:, 0] = np.abs(x)
    mott = noise3(P, 18.0)

    def put(m, col, rough, metal=0.0, bump=0.0, grain=0.0):
        c.col[m] = col
        c.rough[m] = rough
        c.metal[m] = metal
        c.bump[m] = bump
        c.grain[m] = grain

    def mix(a, b, k):
        kk = np.clip(k, 0.0, 1.0)[:, None]
        return a * (1.0 - kk) + b * kk

    # Pale lavender-porcelain alien skin with sultry smoky winged eyeshadow, sculpted blush, highlighter & arched goth brows!
    m = c.mask(SKIN)
    front_face = smooth(-0.04, -0.08, y)
    sc = srgb(212, 188, 222) * (1.0 + 0.03 * mott)[:, None]
    # Soft sculpted mauve-rose blush swept up along cheekbones
    cheek = np.exp(-(((Q[:, 0] - 0.046) / 0.026) ** 2 + ((z - 1.518) / 0.020) ** 2)) * front_face
    sc = mix(sc, srgb(192, 102, 168), cheek * 0.42)
    # Subtle luminous highlighter on cheekbone tops & nose bridge
    hi_cheek = np.exp(-(((Q[:, 0] - 0.044) / 0.018) ** 2 + ((z - 1.528) / 0.012) ** 2)) * front_face
    hi_nose = np.exp(-((Q[:, 0] / 0.0050) ** 2 + ((z - 1.525) / 0.016) ** 2)) * smooth(-0.092, -0.110, y)
    sc = mix(sc, srgb(245, 232, 255), np.clip(hi_cheek * 0.35 + hi_nose * 0.40, 0.0, 1.0))
    # Sultry upward-swept smoky violet-black eyeshadow (heavier above lid & outer wing, soft kohl smudge below)
    el = EYE_L.local(Q)
    es, eu = el[:, 0], el[:, 1]
    smoky_up = np.exp(-(((es - 0.22) / 1.35) ** 2 + ((eu - 0.78) / 0.95) ** 2)) * smooth(-0.10, 0.40, eu) * front_face
    smoky_lo = np.exp(-(((es - 0.22) / 1.05) ** 2 + ((eu + 0.95) / 0.42) ** 2)) * front_face
    sc = mix(sc, srgb(48, 18, 66), np.clip(smoky_up * 0.78 + smoky_lo * 0.38, 0.0, 1.0))
    # Razor-sharp winged jet-black eyeliner along upper lid & outer flick
    wing_u = 0.46 + 0.38 * np.clip(es - 0.45, 0.0, 1.2)
    liner = np.exp(-(((eu - wing_u) / 0.22) ** 2)) * smooth(-1.05, -0.75, es) * smooth(1.62, 1.22, es) * front_face
    sc = mix(sc, srgb(12, 8, 16), liner * 0.96)
    # High-arched sleek dark goth eyebrows!
    bx = Q[:, 0]
    brow_z = 1.577 + 0.010 * np.exp(-((bx - 0.048) / 0.022) ** 2) - 0.009 * np.clip((bx - 0.050) / 0.024, 0.0, 1.0)
    brow_h = 0.0026 * (1.0 - 0.45 * np.clip((bx - 0.042) / 0.030, 0.0, 1.0))
    brow = np.exp(-(((z - brow_z) / brow_h) ** 2)) * smooth(0.015, 0.021, bx) * smooth(0.072, 0.062, bx) * front_face
    sc = mix(sc, srgb(18, 12, 26), brow * 0.94)
    put(m, sc[m], 0.38, bump=0.06)
    # Subtle starry silver shimmer freckles across collarbones & upper cheeks
    c.spk[m] = np.concatenate([np.broadcast_to(srgb(238, 228, 255), (int(m.sum()), 3)), (0.32 * smooth(1.22, 1.34, z[m]) * smooth(-0.02, -0.07, y[m]))[:, None]], 1)

    # Hypnotic glossy amethyst-magenta cat-eyes with dark limbal ring, rich pupil & twin bright catchlights!
    m = c.mask(EYE)
    ec = np.zeros_like(c.col)
    for sg in (1.0, -1.0):
        mine = m & (x * sg > 0.0)
        if not mine.any():
            continue
        ctr = EYE_L.c * v3((sg, 1, 1))
        d = P - ctr
        d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-6)
        gaze = EYE_L.f * v3((sg, 1, 1))
        eye_u = EYE_L.u * v3((sg, 1, 1))
        ang = np.arccos(np.clip(d @ gaze, -1.0, 1.0))
        iris = smooth(0.68, 0.56, ang)
        # Soft shaded lavender-white sclera (never harsh bug-eyed white)
        col = srgb(224, 212, 236) * (1.0 - 0.42 * smooth(-0.05, 0.42, d @ eye_u))[:, None]
        # Jewel-toned magenta-orchid iris with glowing center & deep smoky violet limbal ring
        iris_col = mix(srgb(238, 92, 255), srgb(138, 24, 185), smooth(0.24, 0.50, ang))
        iris_col = mix(iris_col, srgb(32, 8, 48), smooth(0.46, 0.62, ang))
        col = mix(col, iris_col, iris)
        # Upper-lid sultry shadow across top of iris
        col *= (1.0 - 0.45 * smooth(0.05, 0.40, d @ eye_u))[:, None]
        # Bold dark pupil
        col = mix(col, srgb(10, 4, 16), smooth(0.28, 0.21, ang))
        # Twin crisp specular catchlights (big enough to shine cleanly after texture bake!)
        g1 = _unit(gaze + eye_u * 0.30 - v3((0.20, 0, 0)))
        g2 = _unit(gaze - eye_u * 0.22 + v3((0.18, 0, 0)))
        col = mix(col, srgb(255, 255, 255), smooth(0.955, 0.980, d @ g1))
        col = mix(col, srgb(255, 232, 255), smooth(0.978, 0.992, d @ g2) * 0.78)
        ec[mine] = col[mine]
    put(m, ec[m], 0.04)

    # Lush wet-gloss dark plum-berry lips with satin center highlight & deeper lip outline
    m = c.mask(LIP)
    lip_c = mix(srgb(42, 6, 28), srgb(112, 18, 66), smooth(0.032, 0.008, Q[:, 0]))
    lip_gloss = np.exp(-((Q[:, 0] / 0.015) ** 2 + ((z - (MOUTH_Z - 0.0048)) / 0.0042) ** 2))
    lip_c = mix(lip_c, srgb(212, 128, 178), lip_gloss * 0.55)
    put(m, lip_c[m], 0.09, bump=0.04)
    put(c.mask(LASH), srgb(10, 8, 14), 0.35)

    # Sleek jet-black hair with midnight-violet sheen & obsidian crescent horns
    m = c.mask(HAIR)
    hc = srgb(20, 16, 30) * (1.0 + 0.35 * c.wear + 0.06 * mott)[:, None]
    put(m, hc[m], 0.34, bump=0.25)
    m = c.mask(HORN)
    hrc = mix(srgb(22, 18, 34), srgb(76, 48, 108), smooth(1.74, 1.84, z)) * (1.0 + 0.4 * c.wear)[:, None]
    put(m, hrc[m], 0.18, bump=0.22, grain=1.0)

    # Glossy black leather corset, skirt, gloves, straps, boots
    for parts, base, rough in (
        ((CORSET,), (22, 18, 26), 0.22),
        ((SKIRT,), (26, 22, 30), 0.28),
        ((GLOVE,), (20, 17, 24), 0.24),
        ((STRAP,), (18, 15, 22), 0.26),
        ((BOOT,), (18, 16, 22), 0.14),
    ):
        m = c.mask(*parts)
        lc = srgb(*base) * (1.0 + 1.35 * c.wear + 0.05 * mott)[:, None]
        put(m, lc[m], rough, bump=0.45, grain=1.0)
    # Corset front lacing lines
    cm = c.mask(CORSET) & (y < -0.04) & (Q[:, 0] < 0.032) & (z > 0.96) & (z < 1.18)
    u_lac = (z - 0.96) / 0.028
    zig = np.abs((u_lac - np.floor(u_lac)) - 0.5) * 2.0 * 0.024
    c.draw(cm, np.abs(Q[:, 0] - zig), 0.0014, 0.85)
    m = c.mask(SOLE)
    put(m, (srgb(16, 14, 18) * (1.0 + 1.4 * c.wear)[:, None])[m], 0.52, bump=0.4)

    # Sheer diamond fishnets over pale lavender-porcelain thighs!
    m = c.mask(NET)
    nc = srgb(186, 162, 198) * (1.0 + 0.04 * mott)[:, None]
    put(m, nc[m], 0.50, bump=0.18)
    lc_x = np.interp(z, [0.18, 0.49, 0.87], [0.108, 0.105, 0.095])
    phi = np.arctan2(Q[:, 0] - lc_x, -y)
    radl = np.hypot(Q[:, 0] - lc_x, y)
    uu = phi * radl
    s = 0.011
    d1 = np.abs(((uu + z) / s + 0.5) % 1.0 - 0.5) * s * 0.7071
    d2 = np.abs(((uu - z) / s + 0.5) % 1.0 - 0.5) * s * 0.7071
    c.draw(m, np.minimum(d1, d2), 0.00075, 0.88)

    # Bright polished chrome-silver jewelry & horn rings
    m = c.mask(SILVER)
    put(m, (srgb(228, 226, 236) * (1.0 - 0.45 * c.cavity)[:, None])[m], 0.16, metal=1.0, bump=0.05, grain=1.0)

    c.col *= (0.32 + 0.68 * c.ao)[:, None]
    c.col *= (1.0 - 0.28 * c.cavity)[:, None]


GAME = {
    "budget": {"head": 3400, "body": 4600, "hands": 700, "jewels": 700},
    "density": {"head": 1.4, "hands": 1.2, "jewels": 1.1},
    "tex": 2048,
    "stride": {"walk": 0.90, "run": 1.50},
    "speed": 1.05,
    "look": ["head"], "neck": "neck",
    "look_pivot": (0.0, 0.0, 1.44),
    "radius": 0.45,
}


def rig_bones():
    from kit.rig import Bone, mirror
    return mirror([
        Bone("root", (0, 0, 0), (0, 0.15, 0), None, 0.0),
        Bone("hips", (0, 0.012, 0.87), (0, 0.010, 1.03), "root", 0.13),
        Bone("spine", (0, 0.010, 1.03), (0, 0.012, 1.16), "hips", 0.08),
        Bone("chest", (0, 0.012, 1.16), (0, 0.015, 1.32), "spine", 0.10),
        Bone("neck", (0, 0.012, 1.32), NECK_TOP, "chest", 0.03),
        Bone("head", NECK_TOP, (0, -0.015, 1.66), "neck", 0.05),
        Bone("shoulder.L", (0.03, 0.015, 1.29), SHOULDER, "chest", 0.04),
        Bone("upper_arm.L", SHOULDER, ELBOW, "shoulder.L", 0.04),
        Bone("forearm.L", ELBOW, WRIST, "upper_arm.L", 0.035),
        Bone("hand.L", WRIST, WRIST - H1[:, 2] * 0.14, "forearm.L", 0.025),
        Bone("thigh.L", HIP, KNEE, "hips", 0.085),
        Bone("shin.L", KNEE, ANKLE, "thigh.L", 0.055),
        Bone("foot.L", ANKLE, (0.110, -0.15, 0.05), "shin.L", 0.045),
    ])


def skin_rules(P, part, piece, names):
    n = len(P)
    ix = {nm: i for i, nm in enumerate(names)}
    A = np.zeros((n, len(names)), bool)
    rig = np.full(n, -1)
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    L, Rt = x > 0, x <= 0

    def allow(m, *bn):
        for b in bn:
            A[m, ix[b]] = True

    def seg(a, b):
        ab = b - a
        t = np.clip(((P - a) @ ab) / float(ab @ ab), 0, 1)
        return np.linalg.norm(P - a - np.outer(t, ab), axis=1)

    hp = piece == 0
    allow(hp, "chest", "neck", "head")
    rig[hp & (z > 1.42)] = ix["head"]

    bp = piece == 1
    fl = FLIP.diagonal()
    armd = np.minimum(np.minimum(seg(SHOULDER, ELBOW), seg(ELBOW, WRIST)), np.minimum(seg(SHOULDER * fl, ELBOW * fl), seg(ELBOW * fl, WRIST * fl)))
    arm = bp & (armd < 0.075) & (np.abs(x) > 0.14) & (z > 0.72) & np.isin(part, (SKIN, GLOVE, STRAP))
    allow(arm & L, "shoulder.L", "upper_arm.L", "forearm.L")
    allow(arm & Rt, "shoulder.R", "upper_arm.R", "forearm.R")
    allow(arm & (z > 1.22), "chest")

    legs = bp & ~arm & (np.isin(part, (NET, SKIRT)) | ((part == STRAP) & (z < 0.90)))
    allow(legs, "hips")
    allow(legs & (x > -0.03), "thigh.L")
    allow(legs & (x < 0.03), "thigh.R")
    allow(legs & L & (z < 0.62), "shin.L")
    allow(legs & Rt & (z < 0.62), "shin.R")
    allow(bp & ~arm & (part == SKIRT), "spine")

    boots = bp & ~arm & (np.isin(part, (BOOT, SOLE)) | ((part == STRAP) & (z < 0.45)))
    A[boots] = False
    allow(boots & L, "shin.L", "foot.L")
    allow(boots & Rt, "shin.R", "foot.R")

    torso = bp & ~arm & ~legs & ~boots
    allow(torso, "hips", "spine", "chest", "neck")
    allow(torso & L & (x > 0.09) & (z > 1.22), "shoulder.L")
    allow(torso & Rt & (x < -0.09) & (z > 1.22), "shoulder.R")

    hd = piece == 2
    allow(hd & L, "hand.L")
    allow(hd & Rt, "hand.R")
    rig[hd & L] = ix["hand.L"]
    rig[hd & Rt] = ix["hand.R"]

    jp = piece == 3
    j_head = jp & (z > 1.44)
    allow(j_head, "head"); rig[j_head] = ix["head"]
    j_neck = jp & (z > 1.26) & (z <= 1.44)
    allow(j_neck, "neck"); rig[j_neck] = ix["neck"]
    j_gar = jp & (z < 0.80)
    allow(j_gar & L, "thigh.L"); rig[j_gar & L] = ix["thigh.L"]
    allow(j_gar & Rt, "thigh.R"); rig[j_gar & Rt] = ix["thigh.R"]
    j_rest = jp & ~j_head & ~j_neck & ~j_gar
    allow(j_rest, "hips"); rig[j_rest] = ix["hips"]
    return A, rig


WALK = dict(stride=0.90, stance=0.60, foot_x=0.105, lift=0.09, bob=0.022, drop=0.05, sway=0.036, roll=8.0, yaw=10.0, counter=1.35, lean=2.0, toe_off=10.0, toe_out=5.0, swing_point=0.0)
RUN = dict(stride=1.50, stance=0.38, foot_x=0.110, lift=0.14, bob=0.032, drop=0.08, sway=0.024, roll=6.0, yaw=11.0, counter=1.3, lean=8.0, toe_off=20.0, toe_out=5.0, swing_point=8.0, spine_lean=4.0)


def motions(rig):
    from kit.gait import Pose, Leg, R, biped_walk, stand, TAU
    from mathutils import Vector
    f = np.array([-1, 1, 1], np.float32)
    legs = [Leg("thigh.L", "shin.L", "foot.L", BALL.tolist(), "L"), Leg("thigh.R", "shin.R", "foot.R", (BALL * f).tolist(), "R")]

    def walkish(u, g, run):
        p = Pose()
        biped_walk(rig, p, u, g, legs)
        A = 26.0 if run else 16.0
        c = math.cos(TAU * u)
        for side, s, sg in (("L", 1.0, 1.0), ("R", -1.0, -1.0)):
            sw = c * sg
            p.rot("upper_arm." + side, A * sw, -s * 5.0, 0)
            p.rot("forearm." + side, -(45.0 if run else 12.0) - 8.0 * max(0.0, -sw), 0, 0)
        p.world["head"] = R(-2.0, 4.0 * math.sin(TAU * u), 4.0 * math.sin(TAU * u - 0.6))
        return p

    walk = [walkish(i / 32.0, WALK, False) for i in range(33)]
    run = [walkish(i / 24.0, RUN, True) for i in range(25)]
    idle = []
    for i in range(181):
        t = i / 30.0
        p = Pose()
        pop = math.sin(TAU * t / 6.0)
        stand(rig, p, legs, {"L": (Vector((0.12, -0.04, 0.0)), 8.0), "R": (Vector((-0.12, 0.02, 0.0)), -10.0)},
              hip_shift=(0.028 * pop, 0.0, -0.015), roll=-5.0 * pop, yaw=4.0 * pop)
        p.rot("spine", 0, 3.0 * pop, 0)
        p.rot("chest", 1.5 * math.sin(TAU * t / 3.0), -2.5 * pop, 0)
        p.rot("upper_arm.L", 4.0, -6.0, 0)
        p.rot("forearm.L", -16.0, 0, 0)
        p.rot("upper_arm.R", -6.0, 8.0, 0)
        p.rot("forearm.R", -22.0, 0, 0)
        p.world["head"] = R(-2.0 + 1.5 * math.sin(TAU * t / 3.0), 4.0 * pop, 12.0 * math.sin(TAU * t / 6.0 + 0.5))
        idle.append(p)
    return {"walk": walk, "run": run, "idle": idle}
