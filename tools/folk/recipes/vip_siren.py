## FOINT CITY VIP Goth Siren: Siren (working name). A 1.74 m deep-space bioluminescent indigo-teal alien goth woman with twin
## sweeping dark-violet head-crest tendrils banded in silver & glowing cyan marks, huge sultry half-lidded golden-amber cat-eyes,
## glossy black-cherry lips, a plunging oxblood-crimson & black velvet gothic corset dress slit up the thigh, sheer fishnet tights,
## spiked silver choker, silver bangles, and strappy black platform heels.
import math
import numpy as np
from kit.sdf import (Sphere, Ellipsoid, RoundCone, CappedCone, Box, Torus, Gem, Slab, Half, Union, Cut, Clip, Mirror, Move, Inflate, Bump,
                     loft, rot, v3, basis, place, noise3)

HEIGHT = 1.74
REF = None

SKIN, EYE, LIP, CREST, DRESS, TRIM, NET, STRAP, SILVER, BOOT, SOLE, LASH = range(1, 13)
COLOURS = {
    SKIN: ((0.18, 0.36, 0.48), 0.42, 0.0),
    EYE: ((0.96, 0.68, 0.14), 0.10, 0.0),
    LIP: ((0.22, 0.02, 0.05), 0.20, 0.0),
    CREST: ((0.16, 0.08, 0.28), 0.36, 0.0),
    DRESS: ((0.26, 0.025, 0.055), 0.55, 0.0),
    TRIM: ((0.025, 0.02, 0.03), 0.25, 0.0),
    NET: ((0.16, 0.30, 0.40), 0.52, 0.0),
    STRAP: ((0.025, 0.02, 0.03), 0.28, 0.0),
    SILVER: ((0.85, 0.85, 0.90), 0.18, 1.0),
    BOOT: ((0.025, 0.02, 0.028), 0.16, 0.0),
    SOLE: ((0.018, 0.015, 0.02), 0.48, 0.0),
    LASH: ((0.015, 0.012, 0.018), 0.55, 0.0),
}

NECK_TOP = v3((0.0, -0.005, 1.44))
SHOULDER = v3((0.144, 0.014, 1.265))
ELBOW = v3((0.250, 0.030, 1.03))
WRIST = v3((0.315, -0.015, 0.80))
HIP = v3((0.095, 0.010, 0.86))
KNEE = v3((0.104, -0.015, 0.485))
ANKLE = v3((0.106, 0.025, 0.175))
BALL = v3((0.108, -0.092, 0.0))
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
    def __init__(self, c, rad, fwd, roll=0.0, lid_up=0.20, lid_lo=0.52, arch=11.0, rim=0.0065):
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


EYE_L = Eye((0.037, -0.083, 1.536), (0.028, 0.0195, 0.019), (0.16, -0.985, 0.01), roll=7.0, lid_up=0.38, lid_lo=0.60, arch=12.0, rim=0.0024)
MOUTH_Z = 1.480


def skull():
    return Union([
        # Smooth feminine cranium & soft tall oval-heart face (no wide diamond cheeks, no cheek dents!)
        Ellipsoid((0.0, 0.014, 1.574), (0.089, 0.098, 0.095)),
        Ellipsoid((0.0, -0.020, 1.518), (0.076, 0.079, 0.086)),
        # Gentle soft cheekbones blended smoothly into the face
        Mirror(Ellipsoid((0.045, -0.056, 1.512), (0.031, 0.030, 0.027), R=rot(ry=-12))),
        # Soft graceful feminine jawline & rounded delicate chin
        Ellipsoid((0.0, -0.040, 1.458), (0.048, 0.052, 0.040)),
        Ellipsoid((0.0, -0.050, 1.440), (0.027, 0.034, 0.025)),
    ], k=0.034, part=SKIN)


def head_shape():
    sk = skull()
    face = Union([sk, Mirror(EYE_L.mound())], k=0.007)
    face = Cut(face, [Mirror(EYE_L.opening())], k=0.0018)
    # Delicate slim upturned siren nose + dainty nostrils
    nose = Union([
        RoundCone((0.0, -0.088, 1.546), (0.0, -0.107, 1.510), 0.0046, 0.0070, part=SKIN),
        Ellipsoid((0.0, -0.109, 1.511), (0.0066, 0.0072, 0.0058), part=SKIN),
        Mirror(Ellipsoid((0.0076, -0.099, 1.506), (0.0048, 0.0052, 0.0042), part=SKIN)),
    ], k=0.0038)
    face = Union([face, nose], k=0.0048)
    face = Cut(face, [Mirror(Ellipsoid((0.0050, -0.103, 1.502), (0.0018, 0.0034, 0.0016)))], k=0.0010)
    # Plush, soft, proportional crimson-berry Cupid's-bow lips seated naturally into the face
    up, lo, seam = [], [], []
    for t in np.linspace(-1.0, 1.0, 19):
        x = 0.031 * t
        z = MOUTH_Z + 0.0038 * t * t - 0.0010 * t
        y = _surface_y(sk, x, z)
        bow = 0.0026 * np.exp(-((abs(t) - 0.28) / 0.22) ** 2) - 0.0010 * np.exp(-(t / 0.14) ** 2)
        up.append((v3((x, y + 0.0042, z + 0.0036 + bow)), 0.0054 * (1.0 - 0.56 * t * t) + 0.0014))
        if abs(t) < 0.90:
            lo.append((v3((x, y + 0.0040, z - 0.0048)), 0.0072 * (1.0 - 0.64 * t * t) + 0.0015))
        seam.append((v3((x, y + 0.0005, z - 0.0004)), 0.0012 * (1.0 - 0.40 * t * t) + 0.0005))
    lips = Union([loft(up, part=LIP, k=0.0042), loft(lo, part=LIP, k=0.0042)], k=0.0020)
    lips = Cut(lips, [loft(seam, k=0.0018)], k=0.0010)
    face = Union([face, lips], k=0.0020)
    # Swept alien fin-ears
    fin_ear = Mirror(Gem((0.102, 0.028, 1.525), (0.024, 0.050, 0.022, 0.026, 0.022, 0.034), soft=0.45, edge=0.006, R=rot(ry=28, rz=-18), part=SKIN))
    face = Union([face, fin_ear], k=0.012)
    neck = RoundCone((0.0, 0.010, 1.28), (0.0, -0.006, 1.45), 0.041, 0.033, part=SKIN)
    # Sculpted sweeping upper lash-line & dramatic winged cat-eye liner!
    l_pts = [
        (EYE_L.c - EYE_L.s * 0.022 + EYE_L.f * 0.014 + EYE_L.u * 0.005, 0.0014),
        (EYE_L.c - EYE_L.s * 0.004 + EYE_L.f * 0.0175 + EYE_L.u * 0.0105, 0.0024),
        (EYE_L.c + EYE_L.s * 0.015 + EYE_L.f * 0.0145 + EYE_L.u * 0.0102, 0.0028),
        (EYE_L.c + EYE_L.s * 0.029 + EYE_L.f * 0.0070 + EYE_L.u * 0.0115, 0.0026),
        (EYE_L.c + EYE_L.s * 0.042 + EYE_L.f * (-0.001) + EYE_L.u * 0.0190, 0.0010),
    ]
    lash = Mirror(loft(l_pts, k=0.004, part=LASH))
    # Exotic twin sweeping alien head-crests (sculpted space-siren tendrils flowing back & over shoulders!)
    crest_cap = Ellipsoid((0.0, 0.022, 1.595), (0.104, 0.114, 0.090), part=CREST)
    tendril_l = loft([
        (v3((0.048, 0.020, 1.635)), 0.055),
        (v3((0.105, 0.068, 1.580)), 0.052),
        (v3((0.132, 0.098, 1.470)), 0.044),
        (v3((0.125, 0.096, 1.355)), 0.034),
        (v3((0.108, 0.088, 1.245)), 0.022),
        (v3((0.095, 0.078, 1.165)), 0.011),
    ], k=0.018, part=CREST)
    # Central swept crest ridge
    crest_mid = loft([
        (v3((0.0, -0.045, 1.655)), 0.028),
        (v3((0.0, 0.040, 1.692)), 0.042),
        (v3((0.0, 0.128, 1.638)), 0.032),
        (v3((0.0, 0.165, 1.555)), 0.015),
    ], k=0.014, part=CREST)
    crest = Union([crest_cap, Mirror(tendril_l), crest_mid], k=0.022, part=CREST)
    return Union([Union([neck, face], k=0.018), Mirror(EYE_L.ball()), lash, crest], k=0.0)


def body_shape():
    """Curvaceous hourglass siren in plunging crimson-velvet & black-lace gothic corset dress + fishnets + strappy platform heels."""
    pelvis = Ellipsoid((0.0, 0.012, 0.865), (0.168, 0.120, 0.116), part=SKIN)
    glutes = Mirror(Ellipsoid((0.074, 0.060, 0.848), (0.088, 0.088, 0.090), part=SKIN))
    waist = Ellipsoid((0.0, 0.008, 1.025), (0.092, 0.076, 0.105), part=SKIN)
    ribs = Ellipsoid((0.0, 0.012, 1.172), (0.126, 0.090, 0.108), part=SKIN)
    shoulders = Ellipsoid((0.0, 0.018, 1.278), (0.158, 0.065, 0.042), part=SKIN)
    bust = Mirror(Ellipsoid((0.065, -0.078, 1.174), (0.073, 0.074, 0.068), R=rot(rx=10, rz=-12), part=SKIN))
    torso_skin = Union([pelvis, glutes, waist, ribs, shoulders, bust], k=0.042, part=SKIN)

    # Plunging deep crimson velvet gothic bustier dress (z=0.72..1.23) with glossy black leather corset waist cincher!
    dress_top = Clip(Inflate(torso_skin, 0.008, part=DRESS), [
        Half((0, 0, 0.76), (0, 0, -1)),
        Half((0, 0, 1.232), (0, 0, 1)),
    ])
    plunge = Ellipsoid((0.0, -0.102, 1.225), (0.056, 0.070, 0.068))
    dress_top = Cut(dress_top, [plunge], k=0.008)
    # Glossy black leather waist cincher over the velvet dress
    cincher = Clip(Inflate(torso_skin, 0.013, part=TRIM), [
        Half((0, 0, 0.935), (0, 0, -1)),
        Half((0, 0, 1.085), (0, 0, 1)),
    ])
    # Sleek curve-hugging crimson velvet gothic mini-skirt (seamless coverage over outer hips & glutes!)
    hip_core = Union([pelvis, glutes, Ellipsoid((0.0, 0.014, 0.778), (0.184, 0.128, 0.072))], k=0.032)
    skirt = Clip(Inflate(hip_core, 0.014, part=DRESS), [
        Half((0, 0, 0.752), (0, 0, -1)),
        Half((0, 0, 0.948), (0, 0, 1)),
    ])
    choker = Torus((0.0, 0.004, 1.352), 0.045, 0.011, part=STRAP)

    # Shapely fishnet legs + strappy goth platform heels
    thigh_l = loft([
        (v3((0.092, 0.012, 0.845)), 0.089),
        (v3((0.098, 0.005, 0.690)), 0.077),
        (v3((0.103, -0.008, 0.555)), 0.060),
        (v3((0.104, -0.015, 0.485)), 0.052),
    ], k=0.015, part=NET)
    calf_l = loft([
        (v3((0.104, -0.015, 0.485)), 0.051),
        (v3((0.106, 0.008, 0.370)), 0.054),
        (v3((0.106, 0.022, 0.235)), 0.041),
        (v3((0.106, 0.025, 0.170)), 0.036),
    ], k=0.014, part=NET)
    # Glossy black ankle-boot heels + crisscross shin straps
    ankle_straps = Union([
        Torus((0.106, 0.018, 0.310), 0.048, 0.0085, part=STRAP),
        Torus((0.106, 0.022, 0.225), 0.043, 0.0085, part=STRAP),
        Torus((0.106, 0.024, 0.175), 0.041, 0.0090, part=STRAP),
    ], k=0.002)
    shoe = Union([
        RoundCone((0.106, 0.018, 0.155), (0.108, -0.102, 0.080), 0.044, 0.035, part=BOOT),
        Ellipsoid((0.108, -0.112, 0.076), (0.040, 0.050, 0.030), part=BOOT),
        Box((0.108, -0.092, 0.034), (0.042, 0.064, 0.034), rr=0.008, part=SOLE),
        Box((0.106, 0.024, 0.070), (0.024, 0.024, 0.070), rr=0.005, part=SOLE),
    ], k=0.006)
    leg_l = Union([Union([thigh_l, calf_l], k=0.012), ankle_straps, shoe], k=0.004)

    # Bare graceful alien arms blended smoothly into shoulders + black lace bicep band
    arm_base = Union([
        RoundCone(SHOULDER, ELBOW, 0.038, 0.030, part=SKIN),
        RoundCone(ELBOW, WRIST, 0.030, 0.023, part=SKIN),
    ], k=0.008)
    torso_arms = Union([torso_skin, Mirror(arm_base)], k=0.024)
    bicep_band = Mirror(Torus(SHOULDER + (ELBOW - SHOULDER) * 0.45, 0.037, 0.0085, part=STRAP))

    return Union([torso_arms, dress_top, cincher, skirt, choker, Mirror(leg_l), bicep_band], k=0.006)


def hands_shape():
    palm = Ellipsoid(WRIST - H1[:, 2] * 0.045, (0.025, 0.013, 0.040), R=H1, part=SKIN)
    fingers = []
    for off_x, flen in ((-0.018, 0.056), (-0.006, 0.063), (0.006, 0.058), (0.018, 0.046)):
        base = WRIST - H1[:, 2] * 0.076 + H1[:, 0] * off_x
        tip = base - H1[:, 2] * flen - H1[:, 1] * 0.012
        fingers.append(RoundCone(base, tip, 0.0066, 0.0040, part=SKIN))
    thumb = RoundCone(WRIST - H1[:, 2] * 0.030 - H1[:, 0] * 0.021, WRIST - H1[:, 2] * 0.072 - H1[:, 0] * 0.040, 0.0080, 0.0046, part=SKIN)
    return Mirror(Union([palm, thumb] + fingers, k=0.005))


def jewels_shape():
    """Silver choker spikes, tendril cuffs, wrist bangles, and waist medallion."""
    sp = [RoundCone((0.046 * math.sin(a), 0.004 - 0.046 * math.cos(a), 1.352),
                    (0.062 * math.sin(a), 0.004 - 0.062 * math.cos(a), 1.352), 0.006, 0.0015, part=SILVER)
          for a in np.linspace(-1.3, 1.3, 7)]
    cuffs = Mirror(Union([
        Torus((0.125, 0.095, 1.425), 0.044, 0.006, Rm=rot(rx=14), part=SILVER),
        Torus((0.115, 0.090, 1.300), 0.032, 0.0055, Rm=rot(rx=10), part=SILVER),
    ], k=0.002))
    bangles = Mirror(Union([
        Torus(WRIST + (ELBOW - WRIST) * 0.14, 0.029, 0.0055, part=SILVER),
        Torus(WRIST + (ELBOW - WRIST) * 0.24, 0.030, 0.0055, part=SILVER),
    ], k=0.002))
    med = Gem((0.0, -0.094, 1.015), (0.018, 0.018, 0.008, 0.008, 0.024, 0.024), soft=0.25, edge=0.002, part=SILVER)
    return Union(sp + [cuffs, bangles, med], k=0.002)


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

    # Iridescent deep space teal-indigo alien skin with glowing electric-cyan blush/highlighter, smoky winged eyeshadow & arched brows!
    m = c.mask(SKIN)
    front_face = smooth(-0.04, -0.08, y)
    sc = mix(srgb(38, 92, 132), srgb(62, 134, 168), smooth(0.85, 1.56, z)) * (1.0 + 0.04 * mott)[:, None]
    # Bioluminescent cyan glow on cheekbones & nose bridge
    bio_cheek = np.exp(-(((Q[:, 0] - 0.046) / 0.024) ** 2 + ((z - 1.512) / 0.018) ** 2)) * front_face
    hi_nose = np.exp(-((Q[:, 0] / 0.0050) ** 2 + ((z - 1.515) / 0.016) ** 2)) * smooth(-0.090, -0.108, y)
    sc = mix(sc, srgb(112, 238, 255), np.clip(bio_cheek * 0.44 + hi_nose * 0.36, 0.0, 1.0))
    # Sultry upward-swept deep midnight-violet smoky eyeshadow + razor-sharp winged eyeliner
    el = EYE_L.local(Q)
    es, eu = el[:, 0], el[:, 1]
    smoky_up = np.exp(-(((es - 0.22) / 1.35) ** 2 + ((eu - 0.78) / 0.95) ** 2)) * smooth(-0.10, 0.40, eu) * front_face
    smoky_lo = np.exp(-(((es - 0.22) / 1.05) ** 2 + ((eu + 0.95) / 0.42) ** 2)) * front_face
    sc = mix(sc, srgb(22, 8, 42), np.clip(smoky_up * 0.80 + smoky_lo * 0.38, 0.0, 1.0))
    wing_u = 0.46 + 0.40 * np.clip(es - 0.45, 0.0, 1.2)
    liner = np.exp(-(((eu - wing_u) / 0.22) ** 2)) * smooth(-1.05, -0.75, es) * smooth(1.62, 1.22, es) * front_face
    sc = mix(sc, srgb(8, 5, 14), liner * 0.96)
    # Sleek high-arched dark indigo-black eyebrows!
    bx = Q[:, 0]
    brow_z = 1.568 + 0.010 * np.exp(-((bx - 0.048) / 0.022) ** 2) - 0.009 * np.clip((bx - 0.050) / 0.024, 0.0, 1.0)
    brow_h = 0.0026 * (1.0 - 0.45 * np.clip((bx - 0.042) / 0.030, 0.0, 1.0))
    brow = np.exp(-(((z - brow_z) / brow_h) ** 2)) * smooth(0.015, 0.021, bx) * smooth(0.074, 0.064, bx) * front_face
    sc = mix(sc, srgb(12, 8, 28), brow * 0.94)
    put(m, sc[m], 0.36, bump=0.06)
    # Glowing cyan-turquoise bioluminescent skin freckles across shoulders, cheekbones & arms!
    c.spk[m] = np.concatenate([np.broadcast_to(srgb(128, 246, 255), (int(m.sum()), 3)), (0.46 * smooth(1.10, 1.50, z[m]))[:, None]], 1)

    # Hypnotic luminous liquid-gold siren cat-eyes with copper limbal ring, rich pupil & twin bright catchlights!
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
        # Soft shaded pale-gold sclera (never harsh bug-eyed white)
        col = srgb(224, 218, 204) * (1.0 - 0.44 * smooth(-0.05, 0.42, d @ eye_u))[:, None]
        # Molten golden-amber iris with glowing heart & dark bronze-espresso limbal ring
        iris_col = mix(srgb(255, 214, 62), srgb(218, 92, 18), smooth(0.24, 0.50, ang))
        iris_col = mix(iris_col, srgb(54, 16, 8), smooth(0.46, 0.62, ang))
        col = mix(col, iris_col, iris)
        col *= (1.0 - 0.45 * smooth(0.05, 0.40, d @ eye_u))[:, None]
        col = mix(col, srgb(12, 5, 10), smooth(0.28, 0.21, ang))
        # Twin crisp specular catchlights!
        g1 = _unit(gaze + eye_u * 0.30 - v3((0.20, 0, 0)))
        g2 = _unit(gaze - eye_u * 0.22 + v3((0.18, 0, 0)))
        col = mix(col, srgb(255, 255, 255), smooth(0.955, 0.980, d @ g1))
        col = mix(col, srgb(255, 245, 215), smooth(0.978, 0.992, d @ g2) * 0.78)
        ec[mine] = col[mine]
    put(m, ec[m], 0.04)

    # Lush wet-gloss deep crimson-cherry lips with satin highlight & deeper lip outline
    m = c.mask(LIP)
    lip_c = mix(srgb(58, 6, 16), srgb(156, 18, 42), smooth(0.032, 0.008, Q[:, 0]))
    lip_gloss = np.exp(-((Q[:, 0] / 0.015) ** 2 + ((z - (MOUTH_Z - 0.0050)) / 0.0042) ** 2))
    lip_c = mix(lip_c, srgb(245, 138, 158), lip_gloss * 0.55)
    put(m, lip_c[m], 0.08, bump=0.04)
    put(c.mask(LASH), srgb(10, 8, 14), 0.35)

    # Deep violet alien head-crests with glowing cyan bioluminescent stripe rings!
    m = c.mask(CREST)
    cc = mix(srgb(34, 16, 68), srgb(82, 28, 128), smooth(1.18, 1.66, z)) * (1.0 + 0.3 * c.wear + 0.06 * mott)[:, None]
    band = np.exp(-(((z - 1.36) / 0.014) ** 2)) + np.exp(-(((z - 1.24) / 0.012) ** 2))
    cc = mix(cc, srgb(95, 235, 255), band * 0.72)
    put(m, cc[m], 0.32, bump=0.20)

    # Lush deep oxblood-crimson velvet goth dress + glossy black leather cincher & heels
    m = c.mask(DRESS)
    dc = srgb(112, 14, 30) * (1.0 + 0.55 * c.wear - 0.25 * c.cavity + 0.05 * mott)[:, None]
    put(m, dc[m], 0.56, bump=0.35)
    for parts, base, rough in (((TRIM, STRAP), (20, 16, 24), 0.22), ((BOOT,), (18, 15, 20), 0.14)):
        m = c.mask(*parts)
        lc = srgb(*base) * (1.0 + 1.35 * c.wear + 0.05 * mott)[:, None]
        put(m, lc[m], rough, bump=0.45, grain=1.0)
    m = c.mask(SOLE)
    put(m, (srgb(16, 14, 18) * (1.0 + 1.4 * c.wear)[:, None])[m], 0.52, bump=0.4)

    # Diamond fishnet stockings over teal alien legs
    m = c.mask(NET)
    nc = srgb(44, 102, 134) * (1.0 + 0.04 * mott)[:, None]
    put(m, nc[m], 0.48, bump=0.18)
    lc_x = np.interp(z, [0.175, 0.485, 0.86], [0.106, 0.104, 0.095])
    phi = np.arctan2(Q[:, 0] - lc_x, -y)
    radl = np.hypot(Q[:, 0] - lc_x, y)
    uu = phi * radl
    s = 0.011
    d1 = np.abs(((uu + z) / s + 0.5) % 1.0 - 0.5) * s * 0.7071
    d2 = np.abs(((uu - z) / s + 0.5) % 1.0 - 0.5) * s * 0.7071
    c.draw(m, np.minimum(d1, d2), 0.00075, 0.88)

    m = c.mask(SILVER)
    put(m, (srgb(228, 228, 238) * (1.0 - 0.45 * c.cavity)[:, None])[m], 0.16, metal=1.0, bump=0.05, grain=1.0)

    c.col *= (0.32 + 0.68 * c.ao)[:, None]
    c.col *= (1.0 - 0.28 * c.cavity)[:, None]


GAME = {
    "budget": {"head": 3400, "body": 4600, "hands": 700, "jewels": 700},
    "density": {"head": 1.4, "hands": 1.2, "jewels": 1.1},
    "tex": 2048,
    "stride": {"walk": 0.90, "run": 1.48},
    "speed": 1.0,
    "look": ["head"], "neck": "neck",
    "look_pivot": (0.0, 0.0, 1.43),
    "radius": 0.45,
}


def rig_bones():
    from kit.rig import Bone, mirror
    return mirror([
        Bone("root", (0, 0, 0), (0, 0.15, 0), None, 0.0),
        Bone("hips", (0, 0.012, 0.86), (0, 0.010, 1.02), "root", 0.13),
        Bone("spine", (0, 0.010, 1.02), (0, 0.012, 1.15), "hips", 0.08),
        Bone("chest", (0, 0.012, 1.15), (0, 0.015, 1.31), "spine", 0.10),
        Bone("neck", (0, 0.012, 1.31), NECK_TOP, "chest", 0.03),
        Bone("head", NECK_TOP, (0, -0.015, 1.65), "neck", 0.05),
        Bone("shoulder.L", (0.03, 0.015, 1.28), SHOULDER, "chest", 0.04),
        Bone("upper_arm.L", SHOULDER, ELBOW, "shoulder.L", 0.04),
        Bone("forearm.L", ELBOW, WRIST, "upper_arm.L", 0.035),
        Bone("hand.L", WRIST, WRIST - H1[:, 2] * 0.14, "forearm.L", 0.025),
        Bone("thigh.L", HIP, KNEE, "hips", 0.085),
        Bone("shin.L", KNEE, ANKLE, "thigh.L", 0.055),
        Bone("foot.L", ANKLE, (0.108, -0.15, 0.05), "shin.L", 0.045),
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
    rig[hp & (z > 1.40)] = ix["head"]

    bp = piece == 1
    fl = FLIP.diagonal()
    armd = np.minimum(np.minimum(seg(SHOULDER, ELBOW), seg(ELBOW, WRIST)), np.minimum(seg(SHOULDER * fl, ELBOW * fl), seg(ELBOW * fl, WRIST * fl)))
    arm = bp & (armd < 0.072) & (np.abs(x) > 0.14) & (z > 0.72) & np.isin(part, (SKIN, STRAP))
    allow(arm & L, "shoulder.L", "upper_arm.L", "forearm.L")
    allow(arm & Rt, "shoulder.R", "upper_arm.R", "forearm.R")
    allow(arm & (z > 1.20), "chest")

    legs = bp & ~arm & (np.isin(part, (NET, DRESS)) & (z < 0.96))
    allow(legs, "hips")
    allow(legs & (x > -0.03), "thigh.L")
    allow(legs & (x < 0.03), "thigh.R")
    allow(legs & L & (z < 0.62), "shin.L")
    allow(legs & Rt & (z < 0.62), "shin.R")
    allow(bp & ~arm & (part == DRESS) & (z < 0.96), "spine")

    boots = bp & ~arm & (np.isin(part, (BOOT, SOLE)) | ((part == STRAP) & (z < 0.36)))
    A[boots] = False
    allow(boots & L, "shin.L", "foot.L")
    allow(boots & Rt, "shin.R", "foot.R")

    torso = bp & ~arm & ~legs & ~boots
    allow(torso, "hips", "spine", "chest", "neck")
    allow(torso & L & (x > 0.09) & (z > 1.20), "shoulder.L")
    allow(torso & Rt & (x < -0.09) & (z > 1.20), "shoulder.R")

    hd = piece == 2
    allow(hd & L, "hand.L")
    allow(hd & Rt, "hand.R")
    rig[hd & L] = ix["hand.L"]
    rig[hd & Rt] = ix["hand.R"]

    jp = piece == 3
    j_head = jp & (z > 1.38)
    allow(j_head, "head"); rig[j_head] = ix["head"]
    j_neck = jp & (z > 1.28) & (z <= 1.38)
    allow(j_neck, "neck"); rig[j_neck] = ix["neck"]
    j_w = jp & (np.abs(x) > 0.24)
    allow(j_w & L, "forearm.L"); rig[j_w & L] = ix["forearm.L"]
    allow(j_w & Rt, "forearm.R"); rig[j_w & Rt] = ix["forearm.R"]
    j_rest = jp & ~j_head & ~j_neck & ~j_w
    allow(j_rest, "spine"); rig[j_rest] = ix["spine"]
    return A, rig


WALK = dict(stride=0.90, stance=0.60, foot_x=0.104, lift=0.09, bob=0.022, drop=0.05, sway=0.038, roll=8.5, yaw=10.5, counter=1.35, lean=2.0, toe_off=10.0, toe_out=5.0, swing_point=0.0)
RUN = dict(stride=1.48, stance=0.38, foot_x=0.108, lift=0.14, bob=0.032, drop=0.08, sway=0.024, roll=6.0, yaw=11.0, counter=1.3, lean=8.0, toe_off=20.0, toe_out=5.0, swing_point=8.0, spine_lean=4.0)


def motions(rig):
    from kit.gait import Pose, Leg, R, biped_walk, stand, TAU
    from mathutils import Vector
    f = np.array([-1, 1, 1], np.float32)
    legs = [Leg("thigh.L", "shin.L", "foot.L", BALL.tolist(), "L"), Leg("thigh.R", "shin.R", "foot.R", (BALL * f).tolist(), "R")]

    def walkish(u, g, run):
        p = Pose()
        biped_walk(rig, p, u, g, legs)
        A = 24.0 if run else 15.0
        c = math.cos(TAU * u)
        for side, s, sg in (("L", 1.0, 1.0), ("R", -1.0, -1.0)):
            sw = c * sg
            p.rot("upper_arm." + side, A * sw, -s * 5.0, 0)
            p.rot("forearm." + side, -(44.0 if run else 12.0) - 8.0 * max(0.0, -sw), 0, 0)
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
