## Lord Caliber: hero sculpted head — iconic broad square jaw & cleft chin, clean masculine cheekbone structure,
## heavy hooded eyes with real 3D spherical eyeballs and zero-clipping spherical eyelids (blink_L / blink_R / squint),
## slit mouth with dark anatomical oral cavity, sculpted upper & lower teeth arches, tongue, thick angular brows, and lush jet-black bob hair.
import bpy, bmesh, math
import numpy as np
from mathutils import Vector
import caliber_common as C

NCOL = 36

# Head cage rings: (front_y, back_y, front_z, back_z, half_width_x, exp, subdiv_before_next)
# Broad, solid masculine rectangle/trapezoid silhouette matching club_290.png (no peanut waist pinch!).
HEAD_RINGS = [
    (-0.070, 0.068, 0.905, 0.905, 0.070, 2.0, 0),   # 0: neck join
    (-0.070, 0.066, 0.928, 0.930, 0.068, 2.0, 0),   # 1: upper neck
    (-0.090, 0.070, 0.922, 0.950, 0.076, 2.2, 1),   # 2: under chin
    (-0.114, 0.084, 0.924, 0.968, 0.092, 2.8, 2),   # 3: broad square jawline + cleft chin
    (-0.116, 0.092, 0.956, 0.992, 0.096, 2.8, 2),   # 4: strong lower mandible
    (-0.117, 0.098, 0.986, 1.012, 0.096, 2.7, 3),   # 5: mouth line (extra loops for lush lips!)
    (-0.116, 0.104, 1.016, 1.036, 0.096, 2.5, 2),   # 6: philtrum / cheeks
    (-0.116, 0.108, 1.044, 1.060, 0.097, 2.4, 2),   # 7: high cheekbones / mid nose
    (-0.114, 0.110, 1.074, 1.084, 0.096, 2.3, 3),   # 8: eye line (dense socket loops)
    (-0.119, 0.110, 1.102, 1.108, 0.095, 2.3, 2),   # 9: heavy overhanging brow ridge
    (-0.113, 0.106, 1.132, 1.134, 0.093, 2.2, 1),   # 10: broad forehead
    (-0.102, 0.098, 1.162, 1.160, 0.087, 2.1, 0),   # 11: hairline
    (-0.080, 0.082, 1.186, 1.184, 0.073, 2.0, 0),   # 12: upper cranium
    (-0.048, 0.052, 1.202, 1.200, 0.046, 2.0, 0),   # 13: crown ring
]

# Eye aperture parameters (matching intense hooded masculine eyes in club_290.png!)
EYE_HALF_W = 0.0172
EYE_TOP_H = 0.0064     # hooded upper lid sits low across upper iris!
EYE_BOT_H = 0.0058     # taut lower lid touches bottom of iris!
EYE_TILT = math.radians(4.5)

# Thick low-set aggressive dark eyebrows polyline (|x|, z)
BROW_PTS = [
    (0.008, 1.088),
    (0.024, 1.091),
    (0.042, 1.096),
    (0.059, 1.101),
    (0.073, 1.095),
]


def _col_angle(j):
    s = j / NCOL * 2.0
    if s > 1.0:
        s -= 2.0
    return math.pi * (0.42 * s + 0.58 * s * abs(s) ** 0.78)


def _head_ring_pts(fy, by, fz, bz, hw, exp):
    pts = []
    mid_y = (fy + by) * 0.5
    half_y = (by - fy) * 0.5
    for j in range(NCOL):
        th = _col_angle(j)
        cs = C.sup(math.cos(th), exp)
        sn = C.sup(math.sin(th), exp)
        t = (cs + 1.0) * 0.5
        pts.append(Vector((hw * sn, mid_y - half_y * cs, bz + (fz - bz) * t)))
    return pts


def _make_head_cage():
    rows = []
    for a, b in zip(HEAD_RINGS, HEAD_RINGS[1:] + [None]):
        rows.append(a[:6])
        if b is None:
            break
        n = a[6]
        for k in range(1, n + 1):
            t = k / (n + 1.0)
            rows.append(tuple(a[i] + (b[i] - a[i]) * t for i in range(6)))

    bm = bmesh.new()
    rings = [[bm.verts.new(p) for p in _head_ring_pts(*r)] for r in rows]
    for ra, rb in zip(rings, rings[1:]):
        C.bridge_rings(bm, ra, rb)

    top = rings[-1]
    m = NCOL // 4
    r = top[m // 2:] + top[:m // 2]
    g = {}
    for i in range(m): g[(i, 0)] = r[i]
    for i in range(m): g[(m, i)] = r[m + i]
    for i in range(m): g[(m - i, m)] = r[2 * m + i]
    for i in range(m): g[(0, m - i)] = r[3 * m + i]
    co = lambda u, v: g[(u, v)].co
    for u in range(1, m):
        for v in range(1, m):
            s = u / m; t = v / m
            p = ((1 - s) * co(0, v) + s * co(m, v) + (1 - t) * co(u, 0) + t * co(u, m)
                 - ((1 - s) * (1 - t) * co(0, 0) + s * (1 - t) * co(m, 0) + (1 - s) * t * co(0, m) + s * t * co(m, m)))
            p = p.copy()
            p.z += 0.010 * (1.0 - (2.0 * s - 1.0) ** 2) * (1.0 - (2.0 * t - 1.0) ** 2)
            g[(u, v)] = bm.verts.new(p)
    for u in range(m):
        for v in range(m):
            f = bm.faces.new((g[(u, v)], g[(u + 1, v)], g[(u + 1, v + 1)], g[(u, v + 1)]))
            f.smooth = True

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return bm


# ---------------------------------------------------------------- analytic facial sculpt fields
def eye_local_np(X, Z):
    dx = np.abs(X) - C.EYE_X
    dz = Z - C.EYE_Z
    c, s = math.cos(EYE_TILT), math.sin(EYE_TILT)
    return dx * c + dz * s, -dx * s + dz * c


def eye_top_curve(un):
    return EYE_TOP_H * np.clip(1.0 - np.abs(un) ** 2.3, 0.0, 1.0) ** 0.56


def eye_bot_curve(un):
    return EYE_BOT_H * np.clip(1.0 - np.abs(un) ** 2.1, 0.0, 1.0) ** 0.65


def eye_signed_dist(X, Z):
    u, w = eye_local_np(X, Z)
    un = u / EYE_HALF_W
    ext = np.where(w >= 0.0, eye_top_curve(un), eye_bot_curve(un))
    inside = np.abs(w) - ext
    beyond = np.hypot((np.abs(un) - 1.0) * EYE_HALF_W, w)
    return np.where(np.abs(un) < 1.0, inside, beyond), u, w


def poly_dist_np(X, Z, pts):
    d = np.full(X.shape, 1e9)
    for (ax, az), (bx, bz) in zip(pts, pts[1:]):
        px = X - ax; pz = Z - az
        vx = bx - ax; vz = bz - az
        t = np.clip((px * vx + pz * vz) / (vx * vx + vz * vz + 1e-12), 0.0, 1.0)
        d = np.minimum(d, np.hypot(px - t * vx, pz - t * vz))
    return d


def lips_upper_field(X, Z, m0):
    # Wider, fuller, sharply defined Cupid's bow matching club_290.png!
    cupid = np.maximum(
        C.np_gauss2(X, Z, 0.0110, m0 + 0.0068, 0.0130, 0.0046),
        0.78 * C.np_gauss(X, Z, 0.0, m0 + 0.0050, 0.0075, 0.0038),
    )
    width_env = C.np_sstep((0.0365 - np.abs(X)) / 0.0075)
    slit_mask = C.np_sstep((Z - (m0 - 0.0010)) / 0.0020)
    return cupid * width_env * slit_mask


def lips_lower_field(X, Z, m0):
    body = np.maximum(
        C.np_gauss(X, Z, 0.0, m0 - 0.0080, 0.0235, 0.0062),
        0.82 * C.np_gauss2(X, Z, 0.0130, m0 - 0.0074, 0.0120, 0.0054),
    )
    width_env = C.np_sstep((0.0355 - np.abs(X)) / 0.0075)
    slit_mask = C.np_sstep(((m0 + 0.0010) - Z) / 0.0020)
    return body * width_env * slit_mask


def _sculpt_face(head, m0):
    """Sculpts Lord Caliber's chiseled masculine likeness: clean broad square jaw, subtle interior cheek planes,
    heavy hooded brow, strong straight nose, full sculpted lips, and dimpled cleft chin."""
    co = C.get_coords(head)
    X, Y, Z = co[:, 0], co[:, 1], co[:, 2]
    aX = np.abs(X)
    front = C.np_sstep((-Y - 0.032) / 0.052)
    side_mask = C.np_sstep((aX - 0.050) / 0.035) * C.np_sstep((-Y + 0.030) / 0.055)

    push = np.zeros_like(X)
    out_x = np.zeros_like(X)

    # 1. Orbital sockets (tightly shaped around the hooded eyelids!)
    ed, eu, ew = eye_signed_dist(X, Z)
    socket = C.np_sstep((0.0035 - ed) / 0.009)
    push -= 0.0185 * socket
    # Subtle lower orbital rim
    push += 0.0022 * np.exp(-((ed - 0.006) / 0.0045) ** 2) * C.np_sstep((-ew + 0.002) / 0.006)

    # 2. Heavy overhanging brow ridge & glabella frown creases (club_290.png!)
    brow_d = poly_dist_np(aX, Z, BROW_PTS)
    push += 0.0110 * np.exp(-(brow_d / 0.0105) ** 2)
    push -= 0.0042 * C.np_gauss(X, Z, 0.0, 1.091, 0.0048, 0.011)
    push += 0.0032 * C.np_gauss2(X, Z, 0.0095, 1.092, 0.0052, 0.010)

    # 3. Strong straight masculine nose (wider bridge, heroic sculpted tip & flared nostrils)
    bridge_win = C.np_sstep((Z - 1.028) / 0.014) * C.np_sstep((1.086 - Z) / 0.014)
    bridge_w = 0.0110 + 0.0035 * C.np_sstep((1.058 - Z) / 0.025)
    push += 0.0170 * np.exp(-(X / bridge_w) ** 2) * bridge_win
    push += 0.0230 * C.np_gauss(X, Z, 0.0, C.Z_NOSE_TIP - 0.002, 0.0130, 0.0115)
    push += 0.0115 * C.np_gauss2(X, Z, 0.0165, C.Z_NOSE_TIP - 0.005, 0.0078, 0.0072)
    push -= 0.0050 * C.np_gauss(X, Z, 0.0, C.Z_NOSE_TIP - 0.014, 0.016, 0.0045)
    push -= 0.0045 * C.np_gauss2(X, Z, 0.0095, C.Z_NOSE_TIP - 0.010, 0.0040, 0.0032)
    push -= 0.0024 * C.np_gauss(X, Z, 0.0, m0 + 0.016, 0.0048, 0.008)

    # 4. Prominent full sculpted lips + mentolabial crease
    lu = lips_upper_field(X, Z, m0)
    ll = lips_lower_field(X, Z, m0)
    push += 0.0095 * lu + 0.0110 * ll
    push -= 0.0032 * C.np_gauss2(X, Z, 0.036, m0, 0.006, 0.006)
    push -= 0.0060 * C.np_gauss(X, Z, 0.0, m0 - 0.0175, 0.024, 0.0065)

    # 5. Broad square hero chin with prominent cleft + clean straight masculine jaw silhouette (NO peanut pinch!)
    chin_w = C.np_sstep((0.038 - aX) / 0.015) * C.np_sstep((Z - 0.916) / 0.012) * C.np_sstep((m0 - 0.022 - Z) / 0.012)
    push += 0.0125 * chin_w
    push -= 0.0040 * C.np_gauss(X, Z, 0.0, 0.941, 0.0045, 0.011)

    # Subtle forward cheekbone highlight + gentle INTERIOR cheek hollow (leaves outer jaw-cheek silhouette solid & straight!)
    cheek_bone = C.np_gauss2(X, Z, 0.062, 1.044, 0.022, 0.014)
    push += 0.0065 * cheek_bone
    # Gentle interior hollow strictly inside |x| < 0.072 (never dents outer silhouette!)
    hollow = C.np_gauss2(X, Z, 0.056, 1.004, 0.015, 0.018) * C.np_sstep((0.080 - aX) / 0.014)
    push -= 0.0045 * hollow

    # Crisp square gonial corners along lower jaw matching cheekbone width cleanly
    jaw_zone = C.np_sstep((Z - 0.930) / 0.014) * C.np_sstep((1.015 - Z) / 0.025)
    jaw_y = C.np_sstep((-Y + 0.022) / 0.032) * C.np_sstep((Y + 0.115) / 0.045)
    out_x += 0.0055 * jaw_zone * jaw_y * side_mask

    # Nasolabial crease
    fold_d = poly_dist_np(aX, Z, [(0.024, 1.026), (0.038, 1.002), (0.042, 0.978)])
    push += 0.0022 * np.exp(-(fold_d / 0.006) ** 2)

    # Clean jawline undercut separating jaw from neck
    jaw_line_z = 0.925 + 0.036 * np.clip(aX / 0.096, 0.0, 1.0) ** 1.6
    under_jaw = C.np_sstep((jaw_line_z - Z) / 0.012) * C.np_sstep((Z - 0.908) / 0.010)
    co[:, 1] = co[:, 1] - push * front + 0.020 * under_jaw * C.np_sstep((-Y - 0.02) / 0.05)
    co[:, 0] = co[:, 0] + np.sign(X) * out_x

    C.set_coords(head, co)


def _find_mouth_row_z(head):
    co = C.get_coords(head)
    m = (np.abs(co[:, 0]) < 2e-3) & (co[:, 1] < -0.08) & (co[:, 2] > C.Z_MOUTH - 0.018) & (co[:, 2] < C.Z_MOUTH + 0.018)
    zs = co[m, 2]
    return float(zs[np.argmin(np.abs(zs - C.Z_MOUTH))])


def _cut_eye_holes(head):
    """Cuts clean eye socket openings BEFORE mouth slitting so vertex indices never shift afterwards."""
    def fn(bm):
        kill = []
        for f in bm.faces:
            c = f.calc_center_median()
            if c.y > -0.060:
                continue
            ed, _, _ = eye_signed_dist(np.array([c.x]), np.array([c.z]))
            # Keep hole slightly tighter (-0.0018) so eyelid outer rim overlaps socket skin seamlessly with ZERO gaps!
            if float(ed[0]) < -0.0018:
                kill.append(f)
        if kill:
            bmesh.ops.delete(bm, geom=kill, context='FACES')
    C.edit_bm(head, fn)


def _cut_mouth_and_bag(bm, mouth_z, half_w=0.0345):
    """Slits mouth cleanly along horizontal loop at mouth_z and builds a spacious dark oral cavity BEHIND the teeth."""
    bm.verts.ensure_lookup_table()
    cands = [v for v in bm.verts if abs(v.co.x) < 2e-3 and v.co.y < -0.08 and abs(v.co.z - mouth_z) < 0.015]
    v0 = min(cands, key=lambda v: abs(v.co.z - mouth_z))

    def walk(v, sgn):
        out = []
        while abs(v.co.x) < half_w - 0.002:
            nb = [e.other_vert(v) for e in v.link_edges if (e.other_vert(v).co.x - v.co.x) * sgn > 1e-4]
            if not nb:
                break
            v = min(nb, key=lambda o: abs(o.co.z - v.co.z))
            out.append(v)
        return out

    R_side = walk(v0, 1.0)
    L_side = walk(v0, -1.0)
    row = L_side[::-1] + [v0] + R_side
    row_z = v0.co.z
    inner = row[1:-1]

    dup = {}
    for v in inner:
        dup[v] = bm.verts.new(v.co.copy())

    faces_below = set()
    for v in inner:
        for f in v.link_faces:
            if f.calc_center_median().z < v.co.z:
                faces_below.add(f)
    for f in list(faces_below):
        vs = [dup.get(v, v) for v in f.verts]
        bm.faces.remove(f)
        nf = bm.faces.new(vs)
        nf.smooth = True

    loose = [e for e in bm.edges if not e.link_faces]
    if loose:
        bmesh.ops.delete(bm, geom=loose, context='EDGES')

    lower_lip = [dup[v] for v in inner]
    for v in inner:
        v.co.z += 0.00005
    for v in lower_lip:
        v.co.z -= 0.00005

    ring = row + lower_lip[::-1]
    n = len(ring)
    m = len(row)

    def inset_ring(depth_y, scale_x, gap_z):
        out = []
        for i, v in enumerate(ring):
            up = 1.0 if i < m else -1.0
            edge = 0.0 if (i == 0 or i == m - 1) else 1.0
            # Taper gap smoothly toward mouth corners so cavity wraps cleanly around teeth arches!
            c_taper = C.smooth01((half_w - abs(v.co.x)) / 0.012)
            p = Vector((
                v.co.x * scale_x,
                v.co.y + depth_y,
                row_z + (v.co.z - row_z) * 0.65 + up * edge * gap_z * (0.25 + 0.75 * c_taper),
            ))
            out.append(bm.verts.new(p))
        return out

    # Roll inner lip cleanly back behind the front teeth (y=-0.114), then open into a wide dark oral cave!
    r1 = inset_ring(0.008, 0.98, 0.006)
    r2 = inset_ring(0.022, 1.18, 0.024)
    r3 = inset_ring(0.048, 1.22, 0.028)
    r4 = inset_ring(0.068, 0.85, 0.020)

    for ra, rb in ((ring, r1), (r1, r2), (r2, r3), (r3, r4)):
        for i in range(n):
            f = bm.faces.new((ra[i], ra[(i + 1) % n], rb[(i + 1) % n], rb[i]))
            f.smooth = True
            f.material_index = 1   # dark inner mouth cavity!

    up_back = r4[:m]
    lo_back = [r4[0]] + r4[m:][::-1] + [r4[m - 1]]
    for i in range(1, m - 2):
        f = bm.faces.new((up_back[i], up_back[i + 1], lo_back[i + 1], lo_back[i]))
        f.smooth = True; f.material_index = 1
    for tri in ((up_back[0], up_back[1], lo_back[1]), (up_back[m - 2], up_back[m - 1], lo_back[m - 2])):
        f = bm.faces.new(tri)
        f.smooth = True; f.material_index = 1

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.verts.index_update()

    # Exact sets (guaranteed valid because NO faces/verts are deleted after this!)
    lower_set = set(v.index for v in lower_lip)
    upper_set = set(v.index for v in inner)
    corner_set = {row[0].index, row[-1].index}
    for r_in in (r1, r2, r3, r4):
        for i, v in enumerate(r_in):
            if i == 0 or i == m - 1:
                corner_set.add(v.index)
            elif i >= m:
                lower_set.add(v.index)
            else:
                upper_set.add(v.index)

    return {"row_z": row_z, "lower": sorted(lower_set), "upper": sorted(upper_set), "corners": sorted(corner_set)}


def _make_eyelid_mesh(side, name):
    """Spherical-track hooded upper & lower eyelids wrapped tightly over the eyeball with ZERO clipping & ZERO socket gaps."""
    cx = side * C.EYE_X
    center = Vector((cx, C.EYE_Y, C.EYE_Z))
    R_in = C.EYE_R + 0.0018     # 16.8 mm (1.8 mm clear of 15.0 mm eyeball!)
    R_out = C.EYE_R + 0.0040    # 19.0 mm lid skin
    R_rim = C.EYE_R + 0.0072    # generous outer flange embedded seamlessly into socket walls (ZERO gaps!)

    NU = 20
    NV = 6
    c_t, s_t = math.cos(EYE_TILT), math.sin(EYE_TILT)

    def lid_point(u, v_idx, is_upper, blink_t):
        az = side * u * math.radians(54.0)   # slightly wider azimuth to seal inner/outer eye corners completely!
        arch = max(0.0, 1.0 - abs(u) ** 2.25) ** 0.56
        if is_upper:
            # Hooded, intense resting gaze (+15.5 deg at center -> rests across top ~20% of iris like club_290.png!)
            phi_open = math.radians(15.5 * arch - 0.5)
            phi_closed = math.radians(-11.5 * arch - 2.0)
            phi_margin = phi_open + (phi_closed - phi_open) * blink_t
            phi_outer = math.radians(52.0 + 8.0 * arch)
        else:
            # Taut masculine lower lid (-16.5 deg -> kisses bottom of iris, no surprised white gap!)
            phi_open = math.radians(-16.5 * arch - 2.0)
            phi_closed = math.radians(-11.5 * arch - 2.0)
            phi_margin = phi_open + (phi_closed - phi_open) * blink_t
            phi_outer = math.radians(-48.0 - 6.0 * arch)

        if v_idx == 0:
            r = R_in
            phi = phi_margin + (math.radians(3.5) if is_upper else -math.radians(3.5))
        elif v_idx == 1:
            r = (R_in + R_out) * 0.52
            phi = phi_margin
        else:
            frac = (v_idx - 1) / float(NV - 2)
            phi = phi_margin + (phi_outer - phi_margin) * (frac ** 0.90)
            r = R_out + (R_rim - R_out) * (frac ** 1.25)

        x_loc = r * math.cos(phi) * math.sin(az)
        y_loc = -r * math.cos(phi) * math.cos(az)
        z_loc = r * math.sin(phi)
        xr = x_loc * c_t - side * z_loc * s_t
        zr = side * x_loc * s_t + z_loc * c_t
        if v_idx >= NV - 2:
            y_loc += 0.0055 * (v_idx - (NV - 3))
        return center + Vector((xr, y_loc, zr))

    bm = bmesh.new()
    meta = []
    for is_upper in (True, False):
        grid = []
        for vi in range(NV):
            row = []
            for ui in range(NU + 1):
                u = -1.0 + 2.0 * ui / NU
                row.append(bm.verts.new(lid_point(u, vi, is_upper, 0.0)))
                meta.append((u, vi, is_upper))
            grid.append(row)
        for vi in range(NV - 1):
            for ui in range(NU):
                a, b, c, d = grid[vi][ui], grid[vi][ui + 1], grid[vi + 1][ui + 1], grid[vi + 1][ui]
                f = bm.faces.new((a, b, c, d) if (is_upper == (side > 0)) else (a, d, c, b))
                f.smooth = True

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    ob = C.obj_from_bm(bm, name, subsurf=0)
    bm.free()

    sk_name = "blink_L" if side > 0 else "blink_R"
    ob.shape_key_add(name="Basis")
    sk_blink = ob.shape_key_add(name=sk_name)
    sk_squint = ob.shape_key_add(name="squint")
    for idx, (u, vi, is_upper) in enumerate(meta):
        sk_blink.data[idx].co = lid_point(u, vi, is_upper, 1.0)
        sk_squint.data[idx].co = lid_point(u, vi, is_upper, 0.35 if is_upper else 0.65)
    sk_blink.value = 0.0
    sk_squint.value = 0.0
    return ob


def _make_eyeball(side, name):
    cx = side * C.EYE_X
    center = Vector((cx, C.EYE_Y, C.EYE_Z))
    bm = bmesh.new()
    N_LAT, N_LON = 14, 20
    rings = []
    pole_front = bm.verts.new(center + Vector((0.0, -C.EYE_R, 0.0)))
    for i in range(1, N_LAT):
        th = math.pi * i / N_LAT
        r = C.EYE_R * math.sin(th)
        y = -C.EYE_R * math.cos(th)
        rings.append([bm.verts.new(center + Vector((r * math.cos(2 * math.pi * j / N_LON), y, r * math.sin(2 * math.pi * j / N_LON)))) for j in range(N_LON)])
    pole_back = bm.verts.new(center + Vector((0.0, C.EYE_R, 0.0)))

    for j in range(N_LON):
        bm.faces.new((pole_front, rings[0][(j + 1) % N_LON], rings[0][j])).smooth = True
    for ra, rb in zip(rings, rings[1:]):
        for j in range(N_LON):
            bm.faces.new((ra[j], ra[(j + 1) % N_LON], rb[(j + 1) % N_LON], rb[j])).smooth = True
    for j in range(N_LON):
        bm.faces.new((rings[-1][j], rings[-1][(j + 1) % N_LON], pole_back)).smooth = True

    uvl = bm.loops.layers.uv.verify()
    for f in bm.faces:
        for l in f.loops:
            d = (l.vert.co - center) / C.EYE_R
            ang = math.acos(max(-1.0, min(1.0, -d.y))) / math.pi
            rad = math.hypot(d.x, d.z)
            if rad > 1e-6:
                u = 0.5 + (d.x / rad) * ang * 0.96
                v = 0.5 + (d.z / rad) * ang * 0.96
            else:
                u = v = 0.5
            l[uvl].uv = (max(0.01, min(0.99, u)), max(0.01, min(0.99, v)))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    ob = C.obj_from_bm(bm, name, subsurf=0)
    bm.free()
    return ob


def _make_teeth_arch(is_upper, name):
    """Sculpted horseshoe dental arch positioned anatomically right behind the inner lips (y = -0.1145 / -0.1130)
    so teeth & pink gums gleam clearly whenever the jaw opens (matching stream_310.png!)."""
    bm = bmesh.new()
    arch_rx = 0.0265 if is_upper else 0.0242
    arch_ry = 0.0275 if is_upper else 0.0256
    cy = -0.0865 if is_upper else -0.0895    # upper at y=-0.114, lower slightly forward at y=-0.1151 when jaw opens!
    z_gum = (C.Z_MOUTH + 0.0076) if is_upper else (C.Z_MOUTH - 0.0056)
    dir_z = -1.0 if is_upper else 1.0

    # 1. Gum Arch (mat 0)
    N_G = 18
    g_rings = []
    for k in range(N_G + 1):
        ang = -math.radians(78.0) + math.radians(156.0) * (k / N_G)
        cx = arch_rx * math.sin(ang)
        py = cy - arch_ry * math.cos(ang)
        nx, ny = math.sin(ang), -math.cos(ang)
        prof = [
            (-0.0055, -0.004 * dir_z), (0.0050, -0.004 * dir_z), (0.0055, 0.002 * dir_z),
            (0.0036, 0.005 * dir_z), (-0.0036, 0.005 * dir_z), (-0.0055, 0.002 * dir_z),
        ]
        g_rings.append([bm.verts.new(Vector((cx + nx * dr, py + ny * dr, z_gum + dz))) for dr, dz in prof])
    for ra, rb in zip(g_rings, g_rings[1:]):
        for f in C.bridge_rings(bm, ra, rb):
            f.material_index = 0
    for end_r, rev in ((g_rings[0], True), (g_rings[-1], False)):
        f = bm.faces.new(end_r[::-1] if rev else end_r); f.smooth = True; f.material_index = 0

    # 2. 10 Individual Sculpted Tooth Crowns (mat 1 = bright ivory enamel!)
    tooth_specs = [
        (-62.0, 0.0060, 0.0072, 0.0046), (-48.0, 0.0062, 0.0078, 0.0045),
        (-34.0, 0.0064, 0.0088, 0.0044), (-20.5, 0.0066, 0.0086, 0.0042),
        (-7.2,  0.0076, 0.0094, 0.0044), (7.2,   0.0076, 0.0094, 0.0044),
        (20.5,  0.0066, 0.0086, 0.0042), (34.0,  0.0064, 0.0088, 0.0044),
        (48.0,  0.0062, 0.0078, 0.0045), (62.0,  0.0060, 0.0072, 0.0046),
    ]
    if not is_upper:
        tooth_specs = [(a, w * 0.88, h * 0.82, th * 0.88) for a, w, h, th in tooth_specs]

    for deg, tw, th, td in tooth_specs:
        ang = math.radians(deg)
        cx = arch_rx * math.sin(ang)
        py = cy - arch_ry * math.cos(ang)
        nx, ny = math.sin(ang), -math.cos(ang)
        tx, ty = math.cos(ang), math.sin(ang)
        t_rings = []
        for s_z, w_sc, d_sc in ((0.0, 0.80, 0.90), (0.35, 0.98, 1.00), (0.78, 0.96, 0.78), (1.00, 0.86, 0.40)):
            z = z_gum + dir_z * (0.001 + s_z * th)
            ring = []
            for j in range(8):
                a2 = 2.0 * math.pi * j / 8
                dt = 0.5 * tw * w_sc * C.sup(math.sin(a2), 2.8)
                dn = 0.5 * td * d_sc * C.sup(math.cos(a2), 2.4)
                ring.append(bm.verts.new(Vector((cx + tx * dt + nx * dn, py + ty * dt + ny * dn, z))))
            t_rings.append(ring)
        for ra, rb in zip(t_rings, t_rings[1:]):
            for f in C.bridge_rings(bm, ra, rb):
                f.material_index = 1
        tip_c = bm.verts.new(Vector((cx, py, z_gum + dir_z * (0.001 + th + 0.0006))))
        for j in range(8):
            f = bm.faces.new((t_rings[-1][j], t_rings[-1][(j + 1) % 8], tip_c))
            f.smooth = True; f.material_index = 1

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    ob = C.obj_from_bm(bm, name, subsurf=0)
    bm.free()
    return ob


def _make_tongue(name):
    bm = bmesh.new()
    slices = [
        (-0.062, 0.020, 0.0095, C.Z_MOUTH - 0.013),
        (-0.074, 0.019, 0.0090, C.Z_MOUTH - 0.012),
        (-0.086, 0.017, 0.0075, C.Z_MOUTH - 0.011),
        (-0.096, 0.014, 0.0058, C.Z_MOUTH - 0.0115),
        (-0.103, 0.009, 0.0038, C.Z_MOUTH - 0.0125),
    ]
    rings = []
    for y, rx, rz, zc in slices:
        ring = []
        for j in range(12):
            th = 2.0 * math.pi * j / 12
            x = rx * math.sin(th)
            z = zc + rz * math.cos(th)
            if math.cos(th) > 0.3:
                z -= 0.0018 * math.exp(-(x / 0.005) ** 2)
            ring.append(bm.verts.new(Vector((x, y, z))))
        rings.append(ring)
    for ra, rb in zip(rings, rings[1:]):
        C.bridge_rings(bm, ra, rb)
    tip = bm.verts.new(Vector((0.0, -0.107, C.Z_MOUTH - 0.013)))
    root = bm.verts.new(Vector((0.0, -0.056, C.Z_MOUTH - 0.014)))
    for j in range(12):
        bm.faces.new((rings[-1][j], rings[-1][(j + 1) % 12], tip)).smooth = True
        bm.faces.new((rings[0][(j + 1) % 12], rings[0][j], root)).smooth = True
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    ob = C.obj_from_bm(bm, name, subsurf=1)
    bm.free()
    return ob


def _make_eyebrows(name):
    """Extra-thick, bushy, low-set fierce jet-black angular eyebrows sitting cleanly proud of the brow ridge (club_290.png!)."""
    bm = bmesh.new()
    for side in (1.0, -1.0):
        pts = [
            (0.009, -0.1275, 1.088, 0.0074, 0.0052),
            (0.023, -0.1270, 1.091, 0.0082, 0.0054),
            (0.039, -0.1225, 1.096, 0.0086, 0.0052),
            (0.056, -0.1135, 1.101, 0.0078, 0.0046),
            (0.069, -0.1025, 1.097, 0.0056, 0.0038),
            (0.077, -0.0920, 1.092, 0.0028, 0.0026),
        ]
        rings = []
        for idx, (x, y, z, rz, ry) in enumerate(pts):
            p_cur = Vector((side * x, y, z))
            p_nxt = Vector((side * pts[min(idx + 1, len(pts) - 1)][0], pts[min(idx + 1, len(pts) - 1)][1], pts[min(idx + 1, len(pts) - 1)][2]))
            p_prv = Vector((side * pts[max(idx - 1, 0)][0], pts[max(idx - 1, 0)][1], pts[max(idx - 1, 0)][2]))
            tang = (p_nxt - p_prv).normalized()
            out = tang.cross(Vector((0.0, 0.0, 1.0))).normalized()
            if out.y > 0:
                out = -out
            up = out.cross(tang).normalized()
            rings.append([bm.verts.new(p_cur + up * (rz * math.sin(2 * math.pi * j / 8)) + out * (ry * math.cos(2 * math.pi * j / 8))) for j in range(8)])
        for ra, rb in zip(rings, rings[1:]):
            C.bridge_rings(bm, ra, rb)
        c0 = bm.verts.new(Vector((side * 0.005, -0.118, 1.087)))
        c1 = bm.verts.new(Vector((side * 0.080, -0.085, 1.090)))
        for j in range(8):
            bm.faces.new((rings[0][(j + 1) % 8], rings[0][j], c0)).smooth = True
            bm.faces.new((rings[-1][j], rings[-1][(j + 1) % 8], c1)).smooth = True
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    ob = C.obj_from_bm(bm, name, subsurf=1)
    bm.free()
    return ob


def _make_hair(name):
    """Lush, voluminous jet-black pageboy/bob hair sweeping smoothly over crown & flaring softly around his square jaw (club_290.png!)."""
    bm = bmesh.new()
    NA = 40
    NS = 14

    def hair_pt(th, s, inner=False):
        cs = math.cos(th)
        sn = math.sin(th)
        abs_th = abs(th)

        # Crisp widow's peak hairline across forehead (z ~ 1.150), dropping cleanly outside temples (abs_th ~ 0.92 rad)
        widow = 0.010 * math.exp(-(th / 0.24) ** 2)
        z_fore = 1.152 - widow
        t_drop = C.smooth01((abs_th - 0.80) / 0.30)
        z_hem = 0.912 + 0.025 * C.smooth01((abs_th - 2.2) / 0.8)
        z_bot = z_fore * (1.0 - t_drop) + z_hem * t_drop

        z_top = 1.242 if not inner else 1.202
        z = z_bot + (z_top - z_bot) * (s ** 0.82)

        crown_t = C.smooth01((z - 1.140) / 0.105)
        dome = math.sqrt(max(0.02, 1.0 - (crown_t ** 2.2) * 0.95))

        # Lush wide Farquaad/Caliber bob flare past both cheeks and jawline (club_290.png!)
        hem_flare = (1.0 - s) * t_drop * 0.044
        mid_vol = math.sin(s * math.pi) * t_drop * 0.016
        # Very soft organic wave (NOT ribbed plastic flutes!)
        wave = 0.0018 * math.sin(th * 9.0 + s * 1.4) * (1.0 - crown_t) * t_drop

        if inner:
            rx = (0.098 + hem_flare * 0.40) * dome
            ry_f = 0.107 * dome
            ry_b = (0.106 + hem_flare * 0.28) * dome
        else:
            rx = (0.122 + hem_flare + mid_vol + wave) * dome
            fore_lift = 0.016 * C.smooth01((0.92 - abs_th) / 0.45) * (1.0 - crown_t * 0.45)
            ry_f = (0.114 + fore_lift) * dome
            ry_b = (0.128 + hem_flare * 0.55 + mid_vol + wave) * dome

        if s == 0.0 and inner:
            rx = (0.112 + hem_flare * 0.82) * dome
            ry_f = 0.110 * dome
            ry_b = (0.118 + hem_flare * 0.48) * dome

        ry = ry_f if cs >= 0.0 else ry_b
        return Vector((rx * sn, C.HEAD_CY - ry * cs, z))

    outer_rings, inner_rings = [], []
    for si in range(NS):
        s = 0.96 if si == NS - 1 else si / float(NS - 1)
        o_r, i_r = [], []
        for ai in range(NA):
            th = -math.pi + 2.0 * math.pi * ai / NA
            o_r.append(bm.verts.new(hair_pt(th, s, False)))
            i_r.append(bm.verts.new(hair_pt(th, s, True)))
        outer_rings.append(o_r)
        inner_rings.append(i_r)

    for ra, rb in zip(outer_rings, outer_rings[1:]):
        C.bridge_rings(bm, ra, rb)
    for ra, rb in zip(inner_rings, inner_rings[1:]):
        C.bridge_rings(bm, rb, ra)
    C.bridge_rings(bm, inner_rings[0], outer_rings[0])

    top_o = bm.verts.new(Vector((0.0, C.HEAD_CY, 1.245)))
    top_i = bm.verts.new(Vector((0.0, C.HEAD_CY, 1.204)))
    for j in range(NA):
        bm.faces.new((outer_rings[-1][j], outer_rings[-1][(j + 1) % NA], top_o)).smooth = True
        bm.faces.new((inner_rings[-1][(j + 1) % NA], inner_rings[-1][j], top_i)).smooth = True

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    ob = C.obj_from_bm(bm, name, subsurf=0)
    bm.free()
    return ob


def _add_head_shape_keys(head, mouth_info):
    if head.data.shape_keys:
        head.shape_key_clear()
    head.shape_key_add(name="Basis")
    sk_brow = head.shape_key_add(name="brow_furrow")
    sk_smirk = head.shape_key_add(name="smirk")
    sk_wide = head.shape_key_add(name="mouth_wide")

    co = C.get_coords(head)
    X, Y, Z = co[:, 0], co[:, 1], co[:, 2]
    front = C.np_sstep((-Y - 0.05) / 0.04)
    m0 = mouth_info["row_z"]
    lower_set = set(mouth_info["lower"])
    upper_set = set(mouth_info["upper"])

    brow_k = C.np_gauss2(X, Z, 0.022, 1.094, 0.024, 0.016) * front
    smirk_k = C.np_gauss(X, Z, 0.032, m0 + 0.001, 0.017, 0.014) * front
    wide_k = C.np_gauss2(X, Z, 0.032, m0, 0.017, 0.015) * front
    upper_lift = C.np_gauss(X, Z, 0.0, m0 + 0.007, 0.024, 0.008) * front

    for i in range(len(co)):
        kb = float(brow_k[i])
        if kb > 1e-4:
            sk_brow.data[i].co = Vector((X[i] - math.copysign(0.0025 * kb, X[i]), Y[i] - 0.0020 * kb, Z[i] - 0.0045 * kb))
        ks = float(smirk_k[i])
        if ks > 1e-4:
            sk_smirk.data[i].co = Vector((X[i] + 0.0032 * ks, Y[i] + 0.0022 * ks, Z[i] + 0.0048 * ks))
        kw = float(wide_k[i])
        ku = float(upper_lift[i]) if (i not in lower_set and Z[i] >= m0 - 0.0002) else 0.0
        if kw > 1e-4 or ku > 1e-4:
            sk_wide.data[i].co = Vector((X[i] + math.copysign(0.0038 * kw, X[i]), Y[i] + 0.0020 * kw, Z[i] + 0.0042 * ku))

    for sk in (sk_brow, sk_smirk, sk_wide):
        sk.value = 0.0


def make_head_parts():
    bm_cage = _make_head_cage()
    head = C.obj_from_bm(bm_cage, "SM_Caliber_Head", subsurf=1)
    bm_cage.free()

    m0 = _find_mouth_row_z(head)
    _sculpt_face(head, m0)
    # CRITICAL ORDER: cut eye holes FIRST so mouth vertex indices never shift afterwards!
    _cut_eye_holes(head)
    mouth_info = C.edit_bm(head, lambda bm: _cut_mouth_and_bag(bm, m0))
    _add_head_shape_keys(head, mouth_info)

    lid_l = _make_eyelid_mesh(1.0, "SM_Caliber_Eyelid_L")
    lid_r = _make_eyelid_mesh(-1.0, "SM_Caliber_Eyelid_R")
    eye_l = _make_eyeball(1.0, "SM_Caliber_Eye_L")
    eye_r = _make_eyeball(-1.0, "SM_Caliber_Eye_R")
    teeth_u = _make_teeth_arch(True, "SM_Caliber_Teeth_Upper")
    teeth_l = _make_teeth_arch(False, "SM_Caliber_Teeth_Lower")
    tongue = _make_tongue("SM_Caliber_Tongue")
    brows = _make_eyebrows("SM_Caliber_Eyebrows")
    hair = _make_hair("SM_Caliber_Hair")

    return {
        "head": head,
        "mouth": mouth_info,
        "lid_l": lid_l,
        "lid_r": lid_r,
        "eye_l": eye_l,
        "eye_r": eye_r,
        "teeth_u": teeth_u,
        "teeth_l": teeth_l,
        "tongue": tongue,
        "brows": brows,
        "hair": hair,
    }
