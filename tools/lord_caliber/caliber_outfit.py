## Lord Caliber: lavish signature outfit — unbuttoned black dress shirt with collar & buttons,
## fitted black jeans, leather belt + metallic buckle, chunky platform combat boots,
## and his opulent crimson velvet & gold brocade cape-coat (high flared vampire collar, lapels, cuffs, and flowing physics-ready skirt).
import bpy, bmesh, math
from mathutils import Vector
import caliber_common as C
import caliber_body as CB


def _torso_profile_at(z):
    """Interpolates (rx, ry_front, ry_back, cy, exp) along TORSO_RINGS at height z."""
    rows = CB.TORSO_RINGS
    if z <= rows[0][0]:
        return rows[0][1:]
    if z >= rows[-1][0]:
        return rows[-1][1:]
    for a, b in zip(rows, rows[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / max(1e-6, b[0] - a[0])
            return tuple(a[i] + (b[i] - a[i]) * t for i in range(1, 6))
    return rows[-1][1:]


def _torso_point(z, th, pad=0.0):
    """Point on torso surface at height z, azimuth th (0=front -Y, pi/2=left +X, pi=back +Y)."""
    rx, ryf, ryb, cy, exp = _torso_profile_at(z)
    cs = C.sup(math.cos(th), exp)
    sn = C.sup(math.sin(th), exp)
    ry = ryf if cs >= 0.0 else ryb
    # Add front pec bulge matching _sculpt_torso_chest
    pec_add = 0.0
    if cs > 0.25 and 0.68 < z < 0.86:
        ax = abs(rx * sn)
        px = (ax - 0.075) / 0.068
        pz = (z - 0.775) / (0.062 if z > 0.775 else 0.048)
        pec_add = 0.015 * math.exp(-(px * px + pz * pz)) * C.smooth01((cs - 0.25) / 0.45)
    return Vector(((rx + pad) * sn, cy - (ry + pad + pec_add) * cs, z))


# ---------------------------------------------------------------- 1. Unbuttoned Black Dress Shirt
def make_shirt():
    """Fitted black dress shirt with plunging open V-neck exposing muscular chest hair, folded shirt collar wings, and front buttons."""
    bm = bmesh.new()
    NA = 32
    zs = [0.540, 0.568, 0.605, 0.648, 0.690, 0.725, 0.760, 0.795, 0.830, 0.862, 0.884]

    # V-neck half-opening angle in radians: crisp masculine V-neck (club_001.png & club_290.png!)
    def v_open_th(z):
        if z <= 0.728:
            return 0.0
        t = C.smooth01((z - 0.728) / (0.884 - 0.728))
        return 0.08 + 0.42 * (t ** 0.95)

    rings = []
    for z in zs:
        r = []
        for j in range(NA):
            th = -math.pi + 2.0 * math.pi * j / NA  # -pi back .. 0 front .. +pi back
            # Push slightly outside chest skin (pad=0.008 m)
            p = _torso_point(z, th, pad=0.008)
            r.append((bm.verts.new(p), th))
        rings.append(r)

    # Bridge quads skipping the front V-neck opening!
    for idx in range(len(rings) - 1):
        za, zb = zs[idx], zs[idx + 1]
        va_open = v_open_th((za + zb) * 0.5)
        ra, rb = rings[idx], rings[idx + 1]
        for j in range(NA):
            jn = (j + 1) % NA
            tha = ra[j][1]; thb = ra[jn][1]
            # Wrap-safe midpoint angle near front (0)
            if abs(tha - thb) < 1.0:
                thm = 0.5 * (tha + thb)
                if abs(thm) < va_open:
                    continue
            f = bm.faces.new((ra[j][0], ra[jn][0], rb[jn][0], rb[j][0]))
            f.smooth = True
            f.material_index = 0

    # Sculpted open dress-shirt collar wings along the upper V-neck (visible in club_290.png!)
    for side in (1.0, -1.0):
        c_pts = [
            # (z_inner, th_inner, z_outer, th_outer, lift_out)
            (0.886, 0.92, 0.870, 1.02, 0.016),
            (0.882, 0.72, 0.856, 0.88, 0.019),
            (0.862, 0.56, 0.828, 0.74, 0.020),
            (0.832, 0.42, 0.798, 0.62, 0.018),
            (0.795, 0.30, 0.768, 0.48, 0.014),
            (0.745, 0.16, 0.730, 0.28, 0.009),
        ]
        c_in = []
        c_out = []
        for zi, thi, zo, tho, lift in c_pts:
            pi = _torso_point(zi, side * thi, pad=0.009)
            po = _torso_point(zo, side * tho, pad=0.009 + lift)
            c_in.append(bm.verts.new(pi))
            c_out.append(bm.verts.new(po))
        for k in range(len(c_in) - 1):
            quad = (c_in[k], c_in[k + 1], c_out[k + 1], c_out[k]) if side > 0 else (c_in[k], c_out[k], c_out[k + 1], c_in[k + 1])
            f = bm.faces.new(quad)
            f.smooth = True; f.material_index = 0

    # 3 subtle glossy black shirt buttons down the lower placket + 1 collar button (club_290.png!)
    btn_coords = [
        _torso_point(0.705, 0.0, pad=0.012),
        _torso_point(0.655, 0.0, pad=0.012),
        _torso_point(0.605, 0.0, pad=0.012),
        _torso_point(0.848, 0.64, pad=0.022),
    ]
    for bc in btn_coords:
        res = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.0048)
        for v in res["verts"]:
            v.co.y *= 0.45
            v.co += bc
            for f in v.link_faces:
                f.smooth = True
                f.material_index = 1

    # Give shirt subtle solidify thickness only on collar/open edges by keeping clean outer shell
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    ob = C.obj_from_bm(bm, "SM_Caliber_Shirt", subsurf=1)
    bm.free()
    return ob


# ---------------------------------------------------------------- 2. Fitted Black Jeans / Trousers
def make_pants():
    """Fitted dark charcoal-black jeans with clean pelvis/crotch bridge and 3-loop knee joints for deep bending."""
    bm = bmesh.new()
    # Pelvis rings (z = 0.575 belt down to z = 0.460 hip bottom)
    pelv_zs = [0.578, 0.540, 0.500, 0.462]
    NA = 20
    prings = []
    for z in pelv_zs:
        pts = [_torso_point(z, -math.pi + 2.0 * math.pi * j / NA, pad=0.012) for j in range(NA)]
        prings.append([bm.verts.new(p) for p in pts])
    for ra, rb in zip(prings, prings[1:]):
        C.bridge_rings(bm, rb, ra)

    # Close crotch / pelvis underside cleanly so zero gaps appear from low camera angles (wrestling flips!)
    crotch_c = bm.verts.new(Vector((0.0, 0.006, 0.422)))
    for j in range(NA):
        bm.faces.new((prings[-1][j], prings[-1][(j + 1) % NA], crotch_c)).smooth = True

    # Two sturdy jeans legs (smoothly rooted inside pelvis down into boot cuffs at z = 0.115)
    # (z, cx, rx, ry_f, ry_b, cy)
    jeans_rows = [
        (0.478, 0.088, 0.098, 0.110, 0.120, 0.006),   # rooted smoothly inside pelvis
        (0.435, 0.092, 0.094, 0.104, 0.114, 0.006),   # upper thigh
        (0.388, 0.096, 0.087, 0.097, 0.104, 0.005),
        (0.335, 0.101, 0.081, 0.089, 0.093, 0.004),
        (0.295, 0.104, 0.076, 0.083, 0.084, 0.003),   # knee loop 1
        (0.275, 0.105, 0.074, 0.081, 0.080, 0.002),   # knee center
        (0.252, 0.106, 0.075, 0.079, 0.084, 0.004),   # knee loop 3
        (0.205, 0.109, 0.075, 0.076, 0.086, 0.006),   # calf
        (0.155, 0.112, 0.068, 0.070, 0.076, 0.005),   # boot overlap cuff
        (0.118, 0.114, 0.058, 0.060, 0.062, 0.004),   # tucked inside boot
    ]
    for side in (1.0, -1.0):
        lrings = []
        for z, cx, rx, ryf, ryb, cy in jeans_rows:
            pts = C.ring_ellipse(16, side * cx, cy, z, rx, ryf, ryb, 2.0)
            lrings.append([bm.verts.new(p) for p in pts])
        for ra, rb in zip(lrings, lrings[1:]):
            C.bridge_rings(bm, rb, ra)
        # Cap top inside pelvis & bottom inside boot
        tc = bm.verts.new(Vector((side * 0.088, 0.006, 0.505)))
        bc = bm.verts.new(Vector((side * 0.114, 0.004, 0.105)))
        for j in range(16):
            bm.faces.new((lrings[0][j], lrings[0][(j + 1) % 16], tc)).smooth = True
            bm.faces.new((lrings[-1][(j + 1) % 16], lrings[-1][j], bc)).smooth = True

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    ob = C.obj_from_bm(bm, "SM_Caliber_Pants", subsurf=1)
    bm.free()
    return ob


# ---------------------------------------------------------------- 3. Belt & Metallic Buckle
def make_belt():
    """Thick black leather belt + belt loops + crisp beveled silver-gunmetal rectangular buckle (club_001.png!)."""
    bm = bmesh.new()
    NA = 32
    z0, z1 = 0.542, 0.588
    pad_in = 0.011
    pad_out = 0.022
    r_b_in = [bm.verts.new(_torso_point(z0, -math.pi + 2.0 * math.pi * j / NA, pad=pad_in)) for j in range(NA)]
    r_t_in = [bm.verts.new(_torso_point(z1, -math.pi + 2.0 * math.pi * j / NA, pad=pad_in)) for j in range(NA)]
    r_b_out = [bm.verts.new(_torso_point(z0, -math.pi + 2.0 * math.pi * j / NA, pad=pad_out)) for j in range(NA)]
    r_t_out = [bm.verts.new(_torso_point(z1, -math.pi + 2.0 * math.pi * j / NA, pad=pad_out)) for j in range(NA)]
    for f in C.bridge_rings(bm, r_b_out, r_t_out): f.material_index = 0
    for f in C.bridge_rings(bm, r_t_in, r_b_in): f.material_index = 0
    for f in C.bridge_rings(bm, r_t_out, r_t_in): f.material_index = 0
    for f in C.bridge_rings(bm, r_b_in, r_b_out): f.material_index = 0

    # Ornate rectangular frame buckle centered at front (material_index = 1: brushed silver metal)
    front_p = _torso_point(0.565, 0.0, pad=pad_out + 0.004)
    bw, bh, bt, rim = 0.036, 0.029, 0.008, 0.0075
    # Four bars of buckle frame + center prong
    bars = [
        (0.0, bh - rim * 0.5, bw * 2.0, rim, bt),          # top bar
        (0.0, -(bh - rim * 0.5), bw * 2.0, rim, bt),       # bottom bar
        (-(bw - rim * 0.5), 0.0, rim, bh * 2.0, bt),       # right bar
        (bw - rim * 0.5, 0.0, rim, bh * 2.0, bt),          # left bar
        (-0.005, 0.0, 0.005, bh * 1.6, bt * 0.85),         # buckle pin/bar
    ]
    for ox, oz, sx, sz, sy in bars:
        res = bmesh.ops.create_cube(bm, size=1.0)
        for v in res["verts"]:
            v.co = Vector((front_p.x + ox + v.co.x * sx, front_p.y + v.co.y * sy, front_p.z + oz + v.co.z * sz))
            for f in v.link_faces:
                f.smooth = False
                f.material_index = 1

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    ob = C.obj_from_bm(bm, "SM_Caliber_Belt", subsurf=0)
    bm.free()
    return ob


# ---------------------------------------------------------------- 4. Chunky Black Combat Boots
def make_boots():
    """Sturdy glossy black platform combat boots with thick lugged soles, wide rounded toe boxes, ankle collars, and lace ridges."""
    bm = bmesh.new()
    for side in (1.0, -1.0):
        cx = side * 0.114
        # Build boot as lofted cross-sections from ground (z=0.0) up to collar (z=0.172)
        # (z, rx, y_front, y_back, exp, mat_idx)
        # Note: front is -Y! Foot points slightly outward (toe-out 8 deg) for heroic stance.
        toe_out = side * math.radians(8.0)
        cs_t, sn_t = math.cos(toe_out), math.sin(toe_out)

        def boot_ring(z, rx, yf, yb, exp):
            pts = []
            cy = 0.5 * (yf + yb)
            ry = 0.5 * (yb - yf)
            for j in range(16):
                th = 2.0 * math.pi * j / 16
                c = C.sup(math.cos(th), exp)   # +1 front, -1 back
                s = C.sup(math.sin(th), exp)   # +1 left, -1 right
                lx = rx * s
                ly = cy - ry * c
                # Rotate around ankle (cx, 0.0)
                wx = cx + lx * cs_t - ly * sn_t
                wy = lx * sn_t + ly * cs_t
                pts.append(bm.verts.new(Vector((wx, wy, z))))
            return pts

        sole_specs = [
            (0.000, 0.068, -0.142, 0.072, 2.6),   # bottom tread
            (0.016, 0.072, -0.148, 0.075, 2.6),   # lugged sole middle
            (0.036, 0.071, -0.146, 0.074, 2.5),   # welt rim
        ]
        upper_specs = [
            (0.040, 0.064, -0.140, 0.068, 2.4),   # leather vamp base
            (0.066, 0.062, -0.132, 0.065, 2.3),   # rounded armored toe box
            (0.088, 0.058, -0.098, 0.063, 2.2),   # instep
            (0.114, 0.058, -0.068, 0.062, 2.1),   # ankle
            (0.146, 0.064, -0.068, 0.068, 2.1),   # padded boot collar
            (0.170, 0.067, -0.068, 0.070, 2.1),   # collar rim
            (0.172, 0.058, -0.058, 0.060, 2.0),   # inner cuff tuck
        ]

        s_rings = [boot_ring(*sp) for sp in sole_specs]
        u_rings = [boot_ring(*sp) for sp in upper_specs]

        for ra, rb in zip(s_rings, s_rings[1:]):
            for f in C.bridge_rings(bm, ra, rb):
                f.material_index = 1   # matte rubber lug sole
        for f in C.bridge_rings(bm, s_rings[-1], u_rings[0]):
            f.material_index = 1
        for ra, rb in zip(u_rings, u_rings[1:]):
            for f in C.bridge_rings(bm, ra, rb):
                f.material_index = 0   # glossy black leather

        # Flat bottom sole cap
        bc = bm.verts.new(Vector((cx, -0.032, 0.000)))
        for j in range(16):
            f = bm.faces.new((s_rings[0][(j + 1) % 16], s_rings[0][j], bc))
            f.smooth = False; f.material_index = 1

        # 4 sculpted horizontal lace bars across instep
        for k in range(4):
            u = k / 3.0
            lz = 0.084 + u * 0.062
            ly = -0.098 + u * 0.030
            res = bmesh.ops.create_cube(bm, size=1.0)
            for v in res["verts"]:
                lx = v.co.x * 0.044
                ly2 = ly + v.co.y * 0.008
                wx = cx + lx * cs_t - ly2 * sn_t
                wy = lx * sn_t + ly2 * cs_t
                v.co = Vector((wx, wy, lz + v.co.z * 0.006))
                for f in v.link_faces:
                    f.smooth = True; f.material_index = 1

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    ob = C.obj_from_bm(bm, "SM_Caliber_Boots", subsurf=1)
    bm.free()
    return ob


# ---------------------------------------------------------------- 5. Lavish Velvet & Gold Brocade Cape-Coat
# Shared waist/skirt parametric curve so CoatUpper and CoatSkirt join SEAMLESSLY at z = 0.605!
SKIRT_Z_TOP = 0.605
SKIRT_Z_BOT = 0.105
SKIRT_OPEN_TOP = 0.64    # radians from front center (0) where coat opens across chest/waist (~37 deg each side)
SKIRT_OPEN_BOT = 0.78    # flares slightly wider open at ankles (~45 deg each side) so legs stride cleanly!


def skirt_shell_pt(u_wrap, v_down, inner=False):
    """Exact parametric point on the flowing split cape-coat skirt.
    u_wrap in [-1..1]: -1 = right front edge (-X), 0 = center back (+Y), +1 = left front edge (+X).
    v_down in [0..1]: 0 = waist seam (z=0.605), 1 = flowing hem (z=0.105).
    Returns (pos, th_from_front) where th=0 is front (-Y), +/-pi is back (+Y).
    """
    z = SKIRT_Z_TOP + (SKIRT_Z_BOT - SKIRT_Z_TOP) * v_down
    open_ang = SKIRT_OPEN_TOP + (SKIRT_OPEN_BOT - SKIRT_OPEN_TOP) * (v_down ** 0.85)
    # Map u_wrap in [-1..1] around the back: u=0 -> back (pi), u=+1 -> left front (+open_ang), u=-1 -> right front (-open_ang)
    if u_wrap >= 0.0:
        th = math.pi - u_wrap * (math.pi - open_ang)
    else:
        th = -math.pi - u_wrap * (math.pi - open_ang)

    # Base waist dimensions at z=0.605 (rx=0.162, ryf=0.122, ryb=0.118) + generous regal A-line cape flare!
    flare = v_down ** 1.15
    rx = 0.186 + 0.145 * flare       # flares from 18.6 cm at waist to 33.1 cm at hem (like club_001.png!)
    ry_f = 0.148 + 0.075 * flare
    ry_b = 0.148 + 0.165 * flare     # dramatic sweeping cape drape in back!

    # Subtle natural vertical velvet drape pleats along the lower skirt
    pleat = 0.011 * math.sin(u_wrap * 3.0 * math.pi) * (v_down ** 1.4)
    thick = 0.012 if not inner else 0.0
    r_add = thick + pleat

    cs = math.cos(th)
    sn = math.sin(th)
    ry = ry_f if cs >= 0.0 else ry_b
    p = Vector(((rx + r_add) * sn, 0.008 - (ry + r_add) * cs, z))
    return p, th


def make_coat_upper():
    """Builds the fitted opulent upper coat:
      - Open-front velvet bodice (from waist z=0.605 up to padded shoulders z=0.875)
      - Dramatic HIGH FLARED VAMPIRE COLLAR rising behind neck/jaw to z=1.085 with sharp wing points!
      - Wide ornate gold-brocade front lapels (mat 1 = brocade, mat 0 = velvet, mat 2 = crimson lining, mat 3 = gold trim)
      - Lavish plush sleeves + wide folded-back gold-brocade cuffs cleanly clearing wrists & arms!
    """
    bm = bmesh.new()

    # ---- A. Upper Bodice (open front matching SKIRT_OPEN_TOP at z=0.605, curving smoothly to shoulders) ----
    NU = 28
    bod_zs = [0.605, 0.648, 0.692, 0.735, 0.778, 0.820, 0.858, 0.882]

    def bodice_pt(u_wrap, zi, inner=False):
        z = bod_zs[zi]
        # Match skirt seam EXACTLY at zi == 0!
        if zi == 0:
            p, th = skirt_shell_pt(u_wrap, 0.0, inner=inner)
            return p, th
        # Front opening stays cleanly open over shirt V-neck, narrowing slightly at upper chest then flaring into lapels
        t_up = (z - 0.605) / (0.882 - 0.605)
        open_ang = SKIRT_OPEN_TOP + 0.06 * math.sin(t_up * math.pi) + 0.16 * (t_up ** 2.0)
        if u_wrap >= 0.0:
            th = math.pi - u_wrap * (math.pi - open_ang)
        else:
            th = -math.pi - u_wrap * (math.pi - open_ang)
        # Pad outside shirt (+0.022 m outer, +0.012 m inner; thicker padded shoulders near top!)
        sh_pad = 0.016 * C.smooth01((z - 0.78) / 0.08) * (abs(math.sin(th)) ** 1.4)
        pad = (0.024 if not inner else 0.013) + sh_pad
        # Blend smoothly from skirt waist (0.605) into torso contour
        p_t = _torso_point(z, th, pad=pad)
        p_s, _ = skirt_shell_pt(u_wrap, 0.0, inner=inner)
        p_s.z = z
        w_blend = C.smooth01((z - 0.605) / 0.085)
        p = p_s.lerp(p_t, w_blend)
        return p, th

    out_rows = []
    in_rows = []
    for zi in range(len(bod_zs)):
        ro = []; ri = []
        for ui in range(NU + 1):
            u = -1.0 + 2.0 * ui / NU
            po, _ = bodice_pt(u, zi, inner=False)
            pi, _ = bodice_pt(u, zi, inner=True)
            ro.append(bm.verts.new(po))
            ri.append(bm.verts.new(pi))
        out_rows.append(ro)
        in_rows.append(ri)

    for zi in range(len(bod_zs) - 1):
        for ui in range(NU):
            u_mid = abs(-1.0 + 2.0 * (ui + 0.5) / NU)
            # Wide ornate gold-brocade lapel panels along front edges (u_mid > 0.72)!
            mat_out = 1 if u_mid > 0.72 else 0
            fo = bm.faces.new((out_rows[zi][ui], out_rows[zi][ui + 1], out_rows[zi + 1][ui + 1], out_rows[zi + 1][ui]))
            fo.smooth = True; fo.material_index = mat_out
            fi = bm.faces.new((in_rows[zi][ui], in_rows[zi + 1][ui], in_rows[zi + 1][ui + 1], in_rows[zi][ui + 1]))
            fi.smooth = True; fi.material_index = 2   # crimson silk lining

    # Stitch left & right front vertical edges (gold brocade trim edge!)
    for ui_edge, rev in ((0, False), (NU, True)):
        for zi in range(len(bod_zs) - 1):
            a, b, c, d = out_rows[zi][ui_edge], out_rows[zi + 1][ui_edge], in_rows[zi + 1][ui_edge], in_rows[zi][ui_edge]
            f = bm.faces.new((a, d, c, b) if rev else (a, b, c, d))
            f.smooth = True; f.material_index = 3   # metallic gold trim piping

    # ---- B. DRAMATIC FLARED HIGH VAMPIRE COLLAR (signature look from club_001.png & club_290.png!) ----
    # Rises from shoulders (z=0.865) to cheek height (z=1.055), flaring WIDE horizontally into plush vampire wings!
    NC = 24
    NV_C = 7

    def collar_pt(u_wrap, s, inner=False):
        au = abs(u_wrap)
        tip_peak = math.exp(-((au - 0.78) / 0.25) ** 2)
        front_drop = C.smooth01((au - 0.84) / 0.16)
        z_top = (1.032 + 0.028 * tip_peak) * (1.0 - 0.75 * front_drop) + 0.885 * (0.75 * front_drop)
        z_base = 0.866 - 0.015 * (au ** 1.5)
        z = z_base + (z_top - z_base) * s

        open_c = 0.76 - 0.12 * s
        th = (math.pi - u_wrap * (math.pi - open_c)) if u_wrap >= 0 else (-math.pi - u_wrap * (math.pi - open_c))

        # Wide horizontal trumpet flare framing his bob hair & jaw (club_001.png!)
        flare = (s ** 1.15)
        wing = 0.072 * tip_peak * flare
        rx = 0.128 + 0.125 * flare + wing
        ry_b = 0.118 + 0.082 * flare
        ry_f = 0.110 + 0.052 * flare

        thick = 0.016 * (1.0 - 0.25 * s)
        r_off = thick if not inner else 0.0
        cs, sn = math.cos(th), math.sin(th)
        ry = ry_f if cs >= 0.0 else ry_b
        return Vector(((rx + r_off) * sn, 0.014 - (ry + r_off) * cs, z))

    c_out_rows = []
    c_in_rows = []
    for si in range(NV_C):
        s = si / float(NV_C - 1)
        ro = []; ri = []
        for ui in range(NC + 1):
            u = -1.0 + 2.0 * ui / NC
            ro.append(bm.verts.new(collar_pt(u, s, inner=False)))
            ri.append(bm.verts.new(collar_pt(u, s, inner=True)))
        c_out_rows.append(ro)
        c_in_rows.append(ri)

    for si in range(NV_C - 1):
        for ui in range(NC):
            fo = bm.faces.new((c_out_rows[si][ui], c_out_rows[si][ui + 1], c_out_rows[si + 1][ui + 1], c_out_rows[si + 1][ui]))
            fo.smooth = True; fo.material_index = 0    # deep burgundy velvet exterior
            fi = bm.faces.new((c_in_rows[si][ui], c_in_rows[si + 1][ui], c_in_rows[si + 1][ui + 1], c_in_rows[si][ui + 1]))
            fi.smooth = True; fi.material_index = 2    # plush crimson velvet interior!

    # Rolled gold trim piping along the entire top crest & front wings of the standing collar!
    for ui in range(NC):
        f = bm.faces.new((c_out_rows[-1][ui], c_out_rows[-1][ui + 1], c_in_rows[-1][ui + 1], c_in_rows[-1][ui]))
        f.smooth = True; f.material_index = 3
    for ui in range(NC):
        f = bm.faces.new((c_in_rows[0][ui], c_in_rows[0][ui + 1], c_out_rows[0][ui + 1], c_out_rows[0][ui]))
        f.smooth = True; f.material_index = 0
    for ui_edge, rev in ((0, False), (NC, True)):
        for si in range(NV_C - 1):
            a, b, c, d = c_out_rows[si][ui_edge], c_out_rows[si + 1][ui_edge], c_in_rows[si + 1][ui_edge], c_in_rows[si][ui_edge]
            f = bm.faces.new((a, d, c, b) if rev else (a, b, c, d))
            f.smooth = True; f.material_index = 3

    # ---- C. Smooth Tailored Velvet Sleeves + Ornate Folded Gold-Brocade Cuffs (L/R) ----
    # Smoothly blended shoulder slope tucked inside bodice (no sharp shoulder notch!) + wide gold-embroidered cuffs!
    sleeve_specs = [
        (-0.045, 0.064, 0.062, 0),   # deeply seated inside shoulder bodice
        (-0.008, 0.073, 0.071, 0),   # tailored deltoid blend
        (0.042,  0.074, 0.071, 0),   # upper sleeve
        (0.110,  0.069, 0.067, 0),   # lower bicep
        (0.156,  0.065, 0.064, 0),   # above elbow
        (0.175,  0.064, 0.063, 0),   # elbow
        (0.196,  0.065, 0.063, 0),   # below elbow
        (0.232,  0.063, 0.061, 0),   # mid forearm
        (0.246,  0.070, 0.068, 1),   # folded-back wide gold-brocade cuff step!
        (0.290,  0.067, 0.065, 1),   # ornate gold brocade cuff!
        (0.322,  0.060, 0.057, 3),   # gold trim rim at wrist
        (0.325,  0.044, 0.040, 2),   # inner cuff return
        (0.295,  0.042, 0.038, 2),   # inner sleeve tuck
    ]
    for side in (1.0, -1.0):
        sg = side
        J = Vector((sg * C.ARM_J.x, C.ARM_J.y, C.ARM_J.z))
        a = Vector((sg * C.ARM_DIR.x, C.ARM_DIR.y, C.ARM_DIR.z))
        e1 = Vector((sg * C.ARM_E1.x, C.ARM_E1.y, C.ARM_E1.z))
        e2 = C.ARM_E2.copy()

        srings = []
        for t, r1, r2, _ in sleeve_specs:
            ring = []
            for j in range(16):
                th = 2.0 * math.pi * j / 16
                p = J + a * t + e1 * (r1 * math.cos(th)) + e2 * (r2 * math.sin(th))
                ring.append(bm.verts.new(p))
            srings.append(ring)
        for k in range(len(srings) - 1):
            mat_i = sleeve_specs[k][3]
            for f in C.bridge_rings(bm, srings[k], srings[k + 1]):
                f.material_index = mat_i
        # Shoulder inner cap inside torso
        sc = bm.verts.new(J - a * 0.040)
        for j in range(16):
            f = bm.faces.new((srings[0][(j + 1) % 16], srings[0][j], sc))
            f.smooth = True; f.material_index = 0

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    ob = C.obj_from_bm(bm, "SM_Caliber_CoatUpper", subsurf=1)
    bm.free()
    return ob


def make_coat_skirt():
    """Builds the flowing, double-sided velvet & gold-brocade split cape / coat-tails (z=0.605 -> z=0.105).
    High-resolution quad grid (28 circumferential x 14 vertical rings) specifically built for smooth 7-chain cloth bone physics!
    """
    bm = bmesh.new()
    NU = 28
    NV = 14

    out_rows = []
    in_rows = []
    for vi in range(NV + 1):
        v = vi / float(NV)
        ro = []; ri = []
        for ui in range(NU + 1):
            u = -1.0 + 2.0 * ui / NU
            po, _ = skirt_shell_pt(u, v, inner=False)
            pi, _ = skirt_shell_pt(u, v, inner=True)
            ro.append(bm.verts.new(po))
            ri.append(bm.verts.new(pi))
        out_rows.append(ro)
        in_rows.append(ri)

    for vi in range(NV):
        v_mid = (vi + 0.5) / float(NV)
        for ui in range(NU):
            u_mid = abs(-1.0 + 2.0 * (ui + 0.5) / NU)
            # Wide ornate baroque gold-brocade border running down front lapels & along the bottom hem!
            is_brocade = (u_mid > 0.72) or (v_mid > 0.76)
            mat_out = 1 if is_brocade else 0
            fo = bm.faces.new((out_rows[vi][ui], out_rows[vi + 1][ui], out_rows[vi + 1][ui + 1], out_rows[vi][ui + 1]))
            fo.smooth = True; fo.material_index = mat_out
            fi = bm.faces.new((in_rows[vi][ui], in_rows[vi][ui + 1], in_rows[vi + 1][ui + 1], in_rows[vi + 1][ui]))
            fi.smooth = True; fi.material_index = 2    # deep crimson velvet lining!

    # Gold trim piping along the entire bottom hem & both front split edges!
    for ui in range(NU):
        f = bm.faces.new((out_rows[-1][ui], in_rows[-1][ui], in_rows[-1][ui + 1], out_rows[-1][ui + 1]))
        f.smooth = True; f.material_index = 3
    for ui_edge, rev in ((0, True), (NU, False)):
        for vi in range(NV):
            a, b, c, d = out_rows[vi][ui_edge], out_rows[vi + 1][ui_edge], in_rows[vi + 1][ui_edge], in_rows[vi][ui_edge]
            f = bm.faces.new((a, d, c, b) if rev else (a, b, c, d))
            f.smooth = True; f.material_index = 3

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    # Keep subsurf=0 (already 28x14 = ~1,600 crisp quads!) so bone weights stay razor-clean and lightweight
    ob = C.obj_from_bm(bm, "SM_Caliber_CoatSkirt", subsurf=0)
    bm.free()
    return ob


def make_outfit_parts():
    return {
        "shirt": make_shirt(),
        "pants": make_pants(),
        "belt": make_belt(),
        "boots": make_boots(),
        "coat_upper": make_coat_upper(),
        "coat_skirt": make_coat_skirt(),
    }
