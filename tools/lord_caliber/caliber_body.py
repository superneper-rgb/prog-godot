## Lord Caliber: anatomical body cage (exposed upper chest/neck, sturdy legs, arms, and full 5-finger hands).
## Built with clean quad loops at all joints (shoulders, elbows, wrists, knuckles, hips, knees, ankles) for zero-tear posing.
import bpy, bmesh, math
from mathutils import Vector
import caliber_common as C

# ---------------------------------------------------------------- torso rings (bottom to top)
# (z, rx, ry_front, ry_back, cy, exp)
TORSO_RINGS = [
    (0.455, 0.168, 0.118, 0.132, 0.004, 2.3),   # 0: lower hips
    (0.495, 0.172, 0.120, 0.134, 0.004, 2.3),   # 1: hip joint
    (0.535, 0.166, 0.118, 0.125, 0.004, 2.2),   # 2: upper hips
    (0.568, 0.158, 0.116, 0.118, 0.004, 2.2),   # 3: belt line
    (0.605, 0.162, 0.122, 0.118, 0.004, 2.2),   # 4: lower ribs / waist
    (0.650, 0.174, 0.132, 0.122, 0.004, 2.2),   # 5: mid torso
    (0.695, 0.188, 0.142, 0.126, 0.005, 2.3),   # 6: lower chest / pecs
    (0.735, 0.198, 0.146, 0.128, 0.006, 2.3),   # 7: armpit lower (arm hole rows 7..10)
    (0.775, 0.206, 0.145, 0.128, 0.007, 2.3),   # 8: chest mid
    (0.815, 0.210, 0.138, 0.124, 0.007, 2.3),   # 9: upper pecs
    (0.855, 0.196, 0.118, 0.114, 0.006, 2.2),   # 10: shoulder top
    (0.878, 0.115, 0.088, 0.088, 0.003, 2.0),   # 11: trapezius / collar base
    (0.896, 0.074, 0.074, 0.074, 0.000, 2.0),   # 12: neck base
    (0.922, 0.068, 0.069, 0.070, -0.002, 2.0),  # 13: neck mid
    (0.946, 0.066, 0.067, 0.068, -0.003, 2.0),  # 14: neck top (connects cleanly under head)
]
ARM_ROWS = (7, 8, 9, 10)

# Leg rings (left side +X, mirrored for -X): (z, cx, rx, ry_front, ry_back, cy)
LEG_RINGS = [
    (0.440, 0.092, 0.084, 0.095, 0.105, 0.006),  # 0: upper thigh
    (0.395, 0.096, 0.078, 0.088, 0.095, 0.005),  # 1: mid thigh
    (0.345, 0.101, 0.072, 0.080, 0.084, 0.004),  # 2: lower thigh
    (0.295, 0.104, 0.064, 0.072, 0.072, 0.002),  # 3: above knee (loop 1)
    (0.275, 0.105, 0.061, 0.068, 0.066, 0.001),  # 4: knee center (loop 2)
    (0.252, 0.106, 0.062, 0.066, 0.070, 0.004),  # 5: below knee (loop 3)
    (0.205, 0.109, 0.064, 0.064, 0.076, 0.007),  # 6: calf peak
    (0.155, 0.112, 0.056, 0.056, 0.064, 0.006),  # 7: lower calf
    (0.118, 0.114, 0.048, 0.052, 0.054, 0.005),  # 8: ankle (boot shaft overlaps cleanly here)
    (0.085, 0.115, 0.046, 0.054, 0.050, 0.003),  # 9: lower ankle (inside boot)
]

# Arm rings along ARM_DIR from ARM_J: (t, r_e1, r_e2)
# Dense loops around elbow (t=0.175) and wrist (t=0.330)
ARM_RINGS = [
    (0.032, 0.066, 0.062),   # 0: deltoid cap
    (0.075, 0.058, 0.056),   # 1: upper bicep
    (0.125, 0.054, 0.053),   # 2: lower bicep
    (0.158, 0.049, 0.048),   # 3: above elbow
    (0.175, 0.048, 0.047),   # 4: elbow center
    (0.194, 0.050, 0.049),   # 5: below elbow
    (0.240, 0.049, 0.046),   # 6: muscular forearm
    (0.290, 0.042, 0.039),   # 7: lower forearm
    (0.318, 0.036, 0.032),   # 8: pre-wrist
    (0.332, 0.034, 0.029),   # 9: wrist
]

# Palm cross-sections past wrist: (t, half_width_e2, half_thick_e1)
PALM_RINGS = [
    (0.348, 0.036, 0.024),
    (0.372, 0.044, 0.022),
    (0.396, 0.046, 0.020),   # knuckles
]


def _build_hand(bm, side, wrist_ring, lp, li):
    """Builds a sculpted masculine palm + 5 articulated 3-phalanx fingers (thumb + 4 fingers) seamlessly bridged from wrist_ring."""
    sg = 1.0 if side > 0 else -1.0
    J = Vector((sg * C.ARM_J.x, C.ARM_J.y, C.ARM_J.z))
    a = Vector((sg * C.ARM_DIR.x, C.ARM_DIR.y, C.ARM_DIR.z))
    e1 = Vector((sg * C.ARM_E1.x, C.ARM_E1.y, C.ARM_E1.z))  # dorsal (back of hand)
    e2 = C.ARM_E2.copy()                                     # toward thumb (-Y, forward)

    def mk_vert(p, part, idx):
        v = bm.verts.new(p)
        v[lp] = part
        v[li] = idx
        return v

    # Palm rings (12 around matching wrist_ring's 12 verts)
    n_arm = len(wrist_ring)
    prev = wrist_ring
    palm_rings = []
    for k, (t, hw, ht) in enumerate(PALM_RINGS):
        ring = []
        # slight palm arch/cupping
        for j in range(n_arm):
            th = 2.0 * math.pi * j / n_arm
            cs = C.sup(math.cos(th), 2.3)   # e1 (dorsal +, palmar -)
            sn = C.sup(math.sin(th), 2.3)   # e2 (thumb +, pinky -)
            p = J + a * t + e1 * (ht * cs) + e2 * (hw * sn)
            ring.append(mk_vert(p, 2, 10 + k))
        C.bridge_rings(bm, prev, ring)
        prev = ring
        palm_rings.append(ring)

    # Close knuckle cap nicely across palm tip (12 verts -> 4x2 grid of quads)
    kn = palm_rings[-1]
    # kn indices: 0=+e1 (dorsal center), 3=+e2 (index side), 6=-e1 (palmar center), 9=-e2 (pinky side)
    # Cap with simple quad strip between dorsal (11,0,1,2) and palmar (7,6,5,4) and sides
    cap_center = mk_vert(J + a * (PALM_RINGS[-1][0] + 0.008), 2, 13)
    for j in range(n_arm):
        try:
            f = bm.faces.new((kn[j], kn[(j + 1) % n_arm], cap_center))
            f.smooth = True
        except ValueError:
            pass

    # 4 Fingers (index=0, middle=1, ring=2, pinky=3) as clean 8-sided multi-segment tubes rooted slightly into palm
    for i in range(4):
        sp = math.radians((1.5 - i) * 4.5)
        fdir = (a * math.cos(sp) + e2 * math.sin(sp)).normalized()
        # Slight natural curl toward palm (-e1)
        fnrm = (e1 * math.cos(0.08) - a * math.sin(0.08)).normalized()
        fside = fdir.cross(fnrm).normalized()
        base_e2 = 0.033 - i * 0.022
        base_t = 0.392 - abs(i - 1.2) * 0.004
        base = J + a * base_t + e2 * base_e2 - e1 * 0.002
        Ln = C.FINGER_LEN[i]
        R0 = C.FINGER_RAD[i]
        # 7 rings along finger (base embedded, knuckle, p1, mid joint, p2, tip joint, fingertip)
        segs = [
            (-0.006, 1.05, 0.0),
            (0.004, 1.00, 0.0),
            (0.22 * Ln, 0.94, -0.001),
            (0.42 * Ln, 0.96, -0.003),   # PIP joint
            (0.66 * Ln, 0.86, -0.006),
            (0.84 * Ln, 0.80, -0.009),   # DIP joint
            (0.96 * Ln, 0.62, -0.011),
        ]
        frings = []
        for si, (u, rs, curl) in enumerate(segs):
            c = base + fdir * u + e1 * curl
            r_x = R0 * rs
            r_y = R0 * rs * 0.92
            ring = []
            for j in range(8):
                th = 2.0 * math.pi * j / 8
                p = c + fnrm * (r_y * math.cos(th)) + fside * (r_x * math.sin(th))
                ring.append(mk_vert(p, 3 + i, si))
            frings.append(ring)
        for ra, rb in zip(frings, frings[1:]):
            C.bridge_rings(bm, ra, rb)
        tip_v = mk_vert(base + fdir * (1.02 * Ln) + e1 * (-0.012), 3 + i, 7)
        for j in range(8):
            try:
                f = bm.faces.new((frings[-1][j], frings[-1][(j + 1) % 8], tip_v))
                f.smooth = True
            except ValueError:
                pass
        # Back cap inside palm
        root_v = mk_vert(base - fdir * 0.010, 3 + i, 0)
        for j in range(8):
            try:
                f = bm.faces.new((frings[0][(j + 1) % 8], frings[0][j], root_v))
                f.smooth = True
            except ValueError:
                pass

    # Thumb (part 7)
    tdir = (e2 * 0.72 + a * 0.64 - e1 * 0.26).normalized()
    tnrm = (e1 * 0.85 + e2 * 0.35 - a * 0.20).normalized()
    tside = tdir.cross(tnrm).normalized()
    tnrm = tside.cross(tdir).normalized()
    tbase = J + a * 0.352 + e2 * 0.026 - e1 * 0.008
    tlen = 0.056
    tr0 = 0.0115
    tsegs = [
        (-0.008, 1.15, 0.0),
        (0.006, 1.05, 0.0),
        (0.28 * tlen, 0.98, -0.001),
        (0.55 * tlen, 0.95, -0.003),
        (0.80 * tlen, 0.84, -0.005),
        (0.95 * tlen, 0.64, -0.006),
    ]
    trings = []
    for si, (u, rs, curl) in enumerate(tsegs):
        c = tbase + tdir * u + tnrm * curl
        ring = []
        for j in range(8):
            th = 2.0 * math.pi * j / 8
            p = c + tnrm * (tr0 * rs * 0.92 * math.cos(th)) + tside * (tr0 * rs * math.sin(th))
            ring.append(mk_vert(p, 7, si))
        trings.append(ring)
    for ra, rb in zip(trings, trings[1:]):
        C.bridge_rings(bm, ra, rb)
    ttip = mk_vert(tbase + tdir * (1.03 * tlen) + tnrm * (-0.007), 7, 6)
    for j in range(8):
        try:
            f = bm.faces.new((trings[-1][j], trings[-1][(j + 1) % 8], ttip))
            f.smooth = True
        except ValueError:
            pass
    troot = mk_vert(tbase - tdir * 0.012, 7, 0)
    for j in range(8):
        try:
            f = bm.faces.new((trings[0][(j + 1) % 8], trings[0][j], troot))
            f.smooth = True
        except ValueError:
            pass


def build_body_cage():
    """Returns separate clean meshes: torso+neck (skin exposed at V-neck), hands+wrists (skin), and full body reference for outfit fitting."""
    bm = bmesh.new()
    lp = bm.verts.layers.int.new("part")   # 0=torso, 1=leg, 2=arm/palm, 3..7=fingers
    li = bm.verts.layers.int.new("idx")

    def mk_ring(pts, part, idx):
        out = []
        for p in pts:
            v = bm.verts.new(p)
            v[lp] = part
            v[li] = idx
            out.append(v)
        return out

    # 1. Torso + Neck (16 columns: 0=front, 4=+X left, 8=back, 12=-X right)
    n_t = 16
    trings = []
    for idx, (z, rx, ryf, ryb, cy, exp) in enumerate(TORSO_RINGS):
        pts = C.ring_ellipse(n_t, 0.0, cy, z, rx, ryf, ryb, exp)
        trings.append(mk_ring(pts, 0, idx))

    for i in range(len(trings) - 1):
        C.bridge_rings(bm, trings[i], trings[i + 1])

    # Cap bottom of torso pelvis cleanly
    bot_c = bm.verts.new(Vector((0.0, 0.004, 0.432)))
    bot_c[lp] = 0
    bot_c[li] = 0
    for j in range(n_t):
        try:
            f = bm.faces.new((trings[0][(j + 1) % n_t], trings[0][j], bot_c))
            f.smooth = True
        except ValueError:
            pass

    # 2. Legs (12 columns each, left & right, smoothly rooted into pelvis)
    for side in (1.0, -1.0):
        lrings = []
        for idx, (z, cx, rx, ryf, ryb, cy) in enumerate(LEG_RINGS):
            pts = C.ring_ellipse(12, side * cx, cy, z, rx, ryf, ryb, 2.0)
            lrings.append(mk_ring(pts, 1, idx))
        for a, b in zip(lrings, lrings[1:]):
            C.bridge_rings(bm, a, b)
        # Top cap inside pelvis & bottom cap inside boot
        tc = bm.verts.new(Vector((side * 0.090, 0.006, 0.475)))
        tc[lp] = 1; tc[li] = 0
        for j in range(12):
            bm.faces.new((lrings[0][j], lrings[0][(j + 1) % 12], tc)).smooth = True
        bc = bm.verts.new(Vector((side * 0.115, 0.003, 0.072)))
        bc[lp] = 1; bc[li] = len(LEG_RINGS)
        for j in range(12):
            bm.faces.new((lrings[-1][(j + 1) % 12], lrings[-1][j], bc)).smooth = True

    # 3. Arms + 5-Finger Hands (12 columns each, rooted inside shoulder deltoid)
    for side in (1.0, -1.0):
        sg = side
        J = Vector((sg * C.ARM_J.x, C.ARM_J.y, C.ARM_J.z))
        a = Vector((sg * C.ARM_DIR.x, C.ARM_DIR.y, C.ARM_DIR.z))
        e1 = Vector((sg * C.ARM_E1.x, C.ARM_E1.y, C.ARM_E1.z))
        e2 = C.ARM_E2.copy()

        arings = []
        # Shoulder plug inside torso so no gap can ever show
        for idx, (t, r1, r2) in enumerate([(0.0, 0.068, 0.064)] + ARM_RINGS):
            ring = []
            for j in range(12):
                th = 2.0 * math.pi * j / 12
                p = J + a * t + e1 * (r1 * math.cos(th)) + e2 * (r2 * math.sin(th))
                v = bm.verts.new(p)
                v[lp] = 2
                v[li] = idx
                ring.append(v)
            arings.append(ring)
        for ra, rb in zip(arings, arings[1:]):
            C.bridge_rings(bm, ra, rb)
        # Shoulder cap inside torso
        sc = bm.verts.new(J - a * 0.025)
        sc[lp] = 2; sc[li] = 0
        for j in range(12):
            bm.faces.new((arings[0][(j + 1) % 12], arings[0][j], sc)).smooth = True

        # Sculpted palm + 5 fingers
        _build_hand(bm, side, arings[-1], lp, li)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm


def _sculpt_torso_chest(bm):
    """Sculpt masculine clavicles, sternocleidomastoid neck tendons, muscular pecs & sternum groove for the open V-neck shirt."""
    for v in bm.verts:
        x, y, z = v.co.x, v.co.y, v.co.z
        if z < 0.62 or z > 0.94:
            continue
        front = C.smooth01((-y - 0.04) / 0.07)
        if front <= 0.001:
            continue
        ax = abs(x)
        # Muscular pec pads
        px = (ax - 0.075) / 0.068
        pz = (z - 0.775) / (0.062 if z > 0.775 else 0.048)
        pec = math.exp(-(px * px + pz * pz)) * front
        v.co.y -= 0.014 * pec
        # Center sternum cleavage between pecs
        stern = math.exp(-(x / 0.018) ** 2) * C.smooth01((z - 0.71) / 0.04) * C.smooth01((0.855 - z) / 0.03) * front
        v.co.y += 0.008 * stern
        # Collarbones (clavicles)
        cl_z = 0.856 + 0.018 * (ax / 0.14)
        cl = math.exp(-((z - cl_z) / 0.011) ** 2) * C.smooth01((ax - 0.018) / 0.02) * C.smooth01((0.15 - ax) / 0.03) * front
        v.co.y -= 0.006 * cl
        # Suprasternal hollow (throat pit)
        pit = math.exp(-((x / 0.022) ** 2 + ((z - 0.862) / 0.016) ** 2)) * front
        v.co.y += 0.007 * pit
        # Neck V-tendons (SCM)
        scm_x = 0.018 + (z - 0.865) * 0.42
        scm = math.exp(-((ax - scm_x) / 0.011) ** 2) * C.smooth01((z - 0.865) / 0.018) * C.smooth01((0.945 - z) / 0.018) * front
        v.co.y -= 0.0035 * scm


def make_body_parts():
    """Creates:
      - SM_Caliber_BodySkin: exposed neck/upper-chest + forearms/wrists/hands (zero hidden torso/legs underneath clothes to prevent poke-through!)
      - SM_Caliber_BodyRef: full body cage used for fitting clothes & skin-weight transfers (not exported directly).
    """
    bm_full = build_body_cage()
    _sculpt_torso_chest(bm_full)
    body_ref = C.obj_from_bm(bm_full, "SM_Caliber_BodyRef", subsurf=1)
    bm_full.free()

    # Create exposed skin mesh: upper chest + neck (above z=0.68) AND wrists + hands (parts 2 with idx>=7, plus fingers 3..7)
    bm_skin = build_body_cage()
    _sculpt_torso_chest(bm_skin)
    lp = bm_skin.verts.layers.int["part"]
    li = bm_skin.verts.layers.int["idx"]
    kill = []
    for f in bm_skin.faces:
        ps = [v[lp] for v in f.verts]
        idxs = [v[li] for v in f.verts]
        zc = f.calc_center_median().z
        keep = False
        # Exposed neck + V-neck chest skin (keep down to z=0.66 so open shirt never exposes a gap)
        if all(p == 0 for p in ps) and zc >= 0.655:
            keep = True
        # Exposed wrist + palm + 5 fingers (keep from idx >= 7 so coat cuffs overlap wrists cleanly)
        elif all(p >= 2 for p in ps):
            if any(p >= 3 for p in ps) or max(idxs) >= 7:
                keep = True
        if not keep:
            kill.append(f)
    bmesh.ops.delete(bm_skin, geom=kill, context='FACES')
    skin_ob = C.obj_from_bm(bm_skin, "SM_Caliber_BodySkin", subsurf=1)
    bm_skin.free()

    return {"body_ref": body_ref, "body_skin": skin_ob}
