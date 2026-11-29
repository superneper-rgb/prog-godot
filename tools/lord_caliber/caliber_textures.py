## Lord Caliber: UVs and high-resolution PBR texture generation (Head 2K skin + glossy coral lips,
## Body 1K skin + chest hair, 512px detailed iris/eye, 1K embossed baroque gold brocade on burgundy velvet with
## albedo/roughness/metallic/normal maps, hair strands, denim, leather, teeth, gums, and tongue).
import bpy, bmesh, math, os
import numpy as np
import caliber_common as C
import caliber_head as CH

TEX_DIR = os.path.join(C.CACHE_DIR, "tex")


def _save_img(name, arr_rgb_or_rgba, path, colorspace='sRGB'):
    """Writes float32 HxWx3 or HxWx4 array (0..1) into a Blender Image and saves PNG."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    h, w = arr_rgb_or_rgba.shape[:2]
    if arr_rgb_or_rgba.shape[2] == 3:
        rgba = np.concatenate([np.clip(arr_rgb_or_rgba, 0.0, 1.0), np.ones((h, w, 1), dtype=np.float32)], axis=2)
    else:
        rgba = np.clip(arr_rgb_or_rgba, 0.0, 1.0).astype(np.float32)
    old = bpy.data.images.get(name)
    if old:
        bpy.data.images.remove(old)
    im = bpy.data.images.new(name, w, h, alpha=False)
    im.colorspace_settings.name = colorspace
    im.pixels.foreach_set(rgba.astype(np.float32).ravel())
    im.filepath_raw = path
    im.file_format = 'PNG'
    im.save()
    return im


def _hash2(x, y):
    """Fast deterministic pseudo-noise in [0, 1] for micro-grain, pores, and hair wisps."""
    s = np.sin(x * 127.1 + y * 311.7) * 43758.5453123
    return s - np.floor(s)


def _vnoise2(x, y):
    """Smooth bilinear value noise in [0, 1]."""
    ix = np.floor(x); iy = np.floor(y)
    fx = x - ix; fy = y - iy
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)
    a = _hash2(ix, iy)
    b = _hash2(ix + 1.0, iy)
    c = _hash2(ix, iy + 1.0)
    d = _hash2(ix + 1.0, iy + 1.0)
    return a * (1 - ux) * (1 - uy) + b * ux * (1 - uy) + c * (1 - ux) * uy + d * ux * uy


def _fbm2(x, y, octaves=4):
    val = np.zeros_like(x, dtype=np.float64)
    amp = 0.5
    freq = 1.0
    for _ in range(octaves):
        val += amp * _vnoise2(x * freq, y * freq)
        freq *= 2.03
        amp *= 0.5
    return val


def _height_to_normal(hmap, strength=2.5):
    """Converts HxW height field to tangent-space RGB normal map (0..1, OpenGL +Y up)."""
    dx = (np.roll(hmap, -1, axis=1) - np.roll(hmap, 1, axis=1)) * 0.5 * strength
    dy = (np.roll(hmap, -1, axis=0) - np.roll(hmap, 1, axis=0)) * 0.5 * strength
    nx = -dx
    ny = -dy
    nz = np.ones_like(hmap)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-12)
    return np.stack([nx * inv * 0.5 + 0.5, ny * inv * 0.5 + 0.5, nz * inv * 0.5 + 0.5], axis=2).astype(np.float32)


def unwrap_cyl(ob, yc, zmin, zmax, skip_mat=None):
    """Cylindrical UV projection centered at (0, yc), front (-Y) at u = 0.5."""
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uvl = bm.loops.layers.uv.verify()
    span = max(1e-5, zmax - zmin)
    for f in bm.faces:
        us = []
        for l in f.loops:
            p = l.vert.co
            us.append(0.5 + math.atan2(p.x, -(p.y - yc)) / (2.0 * math.pi))
        if max(us) - min(us) > 0.5:
            us = [u + 1.0 if u < 0.5 else u for u in us]
        for l, u in zip(f.loops, us):
            if skip_mat is not None and f.material_index == skip_mat:
                l[uvl].uv = (0.01, 0.01)
            else:
                v = (l.vert.co.z - zmin) / span
                l[uvl].uv = (u, min(0.995, max(0.005, v)))
    bm.to_mesh(me)
    bm.free()


def unwrap_box_planar(ob, scale=3.5):
    """Clean triplanar-like box UV unwrap so tiled fabrics/denim/leather have uniform texel density with zero stretching."""
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uvl = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for l in f.loops:
            p = l.vert.co
            if az >= ax and az >= ay:
                u, v = p.x * scale, p.y * scale
            elif ax >= ay:
                u, v = p.y * scale, p.z * scale
            else:
                u, v = p.x * scale, p.z * scale
            l[uvl].uv = (u + 0.5, v + 0.5)
    bm.to_mesh(me)
    bm.free()


def unwrap_coat_skirt(ob):
    """Continuous cylindrical UV map for CoatSkirt so the velvet drape & bottom gold brocade border align cleanly."""
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uvl = bm.loops.layers.uv.verify()
    for f in bm.faces:
        us = []
        for l in f.loops:
            p = l.vert.co
            us.append(0.5 + math.atan2(p.x, -(p.y - 0.008)) / (2.0 * math.pi))
        if max(us) - min(us) > 0.5:
            us = [u + 1.0 if u < 0.5 else u for u in us]
        for l, u in zip(f.loops, us):
            v = (l.vert.co.z - 0.10) / 0.52
            l[uvl].uv = (u * 2.5, v * 2.0)
    bm.to_mesh(me)
    bm.free()


def _bake_meshes_uv(obs, fn, size, base_rgb, skip_mat=None):
    """Rasterizes analytic world-space function fn(X, Y, Z) -> (rgb, rough) over one or more UV-mapped meshes."""
    img = np.zeros((size, size, 3), dtype=np.float32)
    rgh = np.full((size, size), 0.52, dtype=np.float32)
    filled = np.zeros((size, size), dtype=bool)

    for ob in obs:
        me = ob.data
        uv = me.uv_layers.active.data
        me.calc_loop_triangles()
        for t in me.loop_triangles:
            if skip_mat is not None and t.material_index == skip_mat:
                continue
            P = np.array([me.vertices[i].co[:] for i in t.vertices], dtype=np.float64)
            U = np.array([uv[i].uv[:] for i in t.loops], dtype=np.float64) * size
            x0 = int(math.floor(U[:, 0].min())) - 1
            x1 = int(math.ceil(U[:, 0].max())) + 1
            y0 = int(math.floor(U[:, 1].min())) - 1
            y1 = int(math.ceil(U[:, 1].max())) + 1
            if x1 - x0 > size * 0.65 or y1 - y0 > size * 0.65:
                continue
            xs, ys = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
            d = (U[1, 1] - U[2, 1]) * (U[0, 0] - U[2, 0]) + (U[2, 0] - U[1, 0]) * (U[0, 1] - U[2, 1])
            if abs(d) < 1e-12:
                continue
            w0 = ((U[1, 1] - U[2, 1]) * (xs - U[2, 0]) + (U[2, 0] - U[1, 0]) * (ys - U[2, 1])) / d
            w1 = ((U[2, 1] - U[0, 1]) * (xs - U[2, 0]) + (U[0, 0] - U[2, 0]) * (ys - U[2, 1])) / d
            w2 = 1.0 - w0 - w1
            eps = -0.65 / max(1.0, math.sqrt(abs(d)))
            m = (w0 >= eps) & (w1 >= eps) & (w2 >= eps)
            if not m.any():
                continue
            pos = w0[m][:, None] * P[0] + w1[m][:, None] * P[1] + w2[m][:, None] * P[2]
            col, rv = fn(pos[:, 0], pos[:, 1], pos[:, 2])
            px = np.floor(xs[m]).astype(int) % size
            py = np.clip(np.floor(ys[m]).astype(int), 0, size - 1)
            img[py, px] = col
            rgh[py, px] = rv
            filled[py, px] = True

    # Dilate past UV borders to prevent dark mipmap seams
    for _ in range(14):
        if filled.all():
            break
        acc = np.zeros_like(img)
        acc_r = np.zeros_like(rgh)
        cnt = np.zeros((size, size), dtype=np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            f2 = np.roll(filled, (dy, dx), (0, 1))
            acc += np.roll(img, (dy, dx), (0, 1)) * f2[..., None]
            acc_r += np.roll(rgh, (dy, dx), (0, 1)) * f2
            cnt += f2
        new = (~filled) & (cnt > 0)
        img[new] = acc[new] / cnt[new][:, None]
        rgh[new] = acc_r[new] / cnt[new]
        filled |= new
    img[~filled] = base_rgb
    return img, rgh


def _mix(c, col, k):
    kk = np.clip(k, 0.0, 1.0)[:, None]
    return c * (1.0 - kk) + np.array(col, dtype=np.float64)[None, :] * kk


# ---------------------------------------------------------------- 1. Head & Eyelid 2K Skin Paint
SKIN_BASE = np.array([0.74, 0.51, 0.39], dtype=np.float64)   # warm olive-tan skin (club_290.png!)


def _head_paint_fn(m0):
    def fn(X, Y, Z):
        n = len(X)
        c = np.tile(SKIN_BASE, (n, 1))
        rough = np.full(n, 0.46, dtype=np.float64)
        aX = np.abs(X)
        front = C.np_sstep((-Y - 0.030) / 0.045)

        # Subtle skin micro-grain & tone variation (warmth on cheeks/nose, cooler stubble on jaw!)
        pores = _fbm2(X * 140.0 + 3.1, Z * 140.0 + 7.4, octaves=3) - 0.5
        c = c * (1.0 + pores[:, None] * 0.055)

        # Warm ruddy cheek & nose-bridge blood flow
        warm = (C.np_gauss2(X, Z, 0.052, 1.036, 0.030, 0.022) * 0.22
                + C.np_gauss(X, Z, 0.0, 1.036, 0.018, 0.018) * 0.16) * front
        c = _mix(c, (0.78, 0.44, 0.34), warm)

        # Subtle masculine 5-o'clock beard shadow around upper lip, chin & jawbone (club_290.png!)
        stubble_zone = (C.np_sstep((0.088 - aX) / 0.025)
                        * C.np_sstep((Z - 0.922) / 0.016)
                        * C.np_sstep((1.018 - Z) / 0.016)) * front
        stubble_tex = _hash2(np.floor(X * 650.0), np.floor(Z * 650.0))
        stubble_k = stubble_zone * (0.14 + 0.10 * stubble_tex)
        c = _mix(c, (0.34, 0.26, 0.23), stubble_k)

        # Sculpted shadow under cheekbones, brow crease, nose underside, chin cleft, neck
        ed, eu, ew = CH.eye_signed_dist(X, Z)
        dp = np.maximum(ed, 0.0)
        # Subtle warm-brown deep-set orbital socket shade & crisp dark lash line!
        c = _mix(c, (0.42, 0.25, 0.19), np.exp(-(dp / 0.011) ** 2) * 0.42 * front)
        c = _mix(c, (0.07, 0.05, 0.05), np.exp(-(dp / 0.0020) ** 2) * 0.88 * front)   # crisp lash rim!
        # Eyelid crease line on upper lid
        crease = np.exp(-((ew - 0.0105) / 0.0022) ** 2) * C.np_sstep((0.019 - np.abs(eu)) / 0.004) * front
        c = _mix(c, (0.36, 0.21, 0.16), crease * 0.48)

        # Brow bone shadow + underlying painted brow root hair (so 3D sculpted brows sit seamlessly on skin)
        brow_d = CH.poly_dist_np(aX, Z, CH.BROW_PTS)
        c = _mix(c, (0.06, 0.05, 0.05), np.exp(-(brow_d / 0.0062) ** 2) * 0.82 * front)
        # Glabella vertical frown creases between brows (club_290.png!)
        frown = C.np_gauss(X, Z, 0.0, 1.093, 0.0032, 0.010) * 0.35 * front
        c = _mix(c, (0.38, 0.23, 0.17), frown)
        # Subtle forehead expression lines
        fh = (np.exp(-((Z - 1.124) / 0.0018) ** 2) + 0.7 * np.exp(-((Z - 1.136) / 0.0018) ** 2)) * C.np_sstep((0.055 - aX) / 0.02) * front
        c = _mix(c, (0.45, 0.28, 0.21), fh * 0.20)

        # Nose sides, underside & dark nostrils
        nostril = C.np_gauss2(X, Z, 0.0085, C.Z_NOSE_TIP - 0.0095, 0.0038, 0.0028) * 0.85 * front
        c = _mix(c, (0.14, 0.08, 0.07), nostril)
        under_nose = C.np_gauss(X, Z, 0.0, C.Z_NOSE_TIP - 0.013, 0.014, 0.0045) * 0.22 * front
        c = c * (1.0 - under_nose[:, None])
        # Specular highlight on nose bridge & cheekbones
        nose_hi = C.np_gauss(X, Z, 0.0, 1.046, 0.0055, 0.024) * 0.10 * front
        cheek_hi = C.np_gauss2(X, Z, 0.064, 1.046, 0.018, 0.011) * 0.09 * front
        c = c * (1.0 + (nose_hi + cheek_hi)[:, None])
        rough -= (nose_hi + cheek_hi) * 0.65

        # Cheek hollows & chin cleft shadow
        hollow_sh = C.np_gauss2(X, Z, 0.056, 1.004, 0.018, 0.020) * 0.16 * front
        cleft_sh = C.np_gauss(X, Z, 0.0, 0.940, 0.0038, 0.010) * 0.28 * front
        under_lip = C.np_gauss(X, Z, 0.0, m0 - 0.0165, 0.020, 0.0055) * 0.22 * front
        c = c * (1.0 - (hollow_sh + cleft_sh + under_lip)[:, None])

        # ICONIC GLOSSY CORAL-RED / SALMON-CRIMSON FULL LIPS (signature look from all 3 videos!)
        lu = np.clip(CH.lips_upper_field(X, Z, m0) * 1.65, 0.0, 1.0) * front
        ll = np.clip(CH.lips_lower_field(X, Z, m0) * 1.65, 0.0, 1.0) * front
        lip_mask = np.clip(lu + ll, 0.0, 1.0)
        c = _mix(c, (0.68, 0.17, 0.14), lu * 0.92)       # slightly deeper upper lip
        c = _mix(c, (0.78, 0.23, 0.18), ll * 0.94)       # vibrant coral-red full lower lip!
        # Glossy wet lower-lip specular sheen + crisp dark mouth line!
        lip_hi = C.np_gauss(X, Z, 0.0, m0 - 0.0072, 0.012, 0.0028) * ll
        c = _mix(c, (0.94, 0.48, 0.42), lip_hi * 0.42)
        rough = rough * (1.0 - lip_mask * 0.56)          # glossy lips (roughness ~ 0.20!)
        slit = np.exp(-((Z - m0) / 0.0014) ** 2) * C.np_sstep((0.032 - aX) / 0.005) * front
        c = _mix(c, (0.20, 0.05, 0.05), slit * 0.82)

        # Dark hair root shadow along hairline & subtle under-jaw shadow
        under_jaw = C.np_sstep((0.935 - Z) / 0.020) * 0.22
        c = c * (1.0 - under_jaw[:, None])

        return np.clip(c, 0.0, 1.0).astype(np.float32), np.clip(rough, 0.16, 0.85).astype(np.float32)
    return fn


# ---------------------------------------------------------------- 2. Body Skin + Dark Chest Hair 1K Paint
def _body_paint_fn(X, Y, Z):
    n = len(X)
    c = np.tile(SKIN_BASE, (n, 1))
    rough = np.full(n, 0.48, dtype=np.float64)
    aX = np.abs(X)
    front = C.np_sstep((-Y - 0.035) / 0.05)

    # Subtle skin variation & sternum/collarbone shading
    pores = _fbm2(X * 95.0 + 1.7, Z * 95.0 + 4.3, octaves=3) - 0.5
    c = c * (1.0 + pores[:, None] * 0.05)

    # Dark masculine curly chest hair across the exposed V-neck opening (club_001.png & club_290.png!)
    chest_env = (C.np_sstep((Z - 0.675) / 0.035)
                 * C.np_sstep((0.855 - Z) / 0.030)
                 * C.np_sstep((0.098 - aX) / 0.035)) * front
    # Curly dark hair wisps using warped high-frequency noise
    warp = _fbm2(X * 85.0, Z * 85.0, octaves=2) * 0.45
    hairs_a = np.sin((X * 260.0 + warp * 12.0)) * np.cos((Z * 220.0 - warp * 10.0))
    hairs_b = _fbm2(X * 210.0 + 5.2, Z * 240.0 + 1.9, octaves=3)
    hair_density = np.clip((hairs_a * 0.5 + 0.5) * 0.45 + hairs_b * 0.85 - 0.36, 0.0, 1.0)
    # Denser right down the center sternum & across inner pecs!
    center_boost = 0.55 + 0.45 * np.exp(-(X / 0.048) ** 2)
    chest_k = np.clip(chest_env * hair_density * center_boost * 1.45, 0.0, 0.90)
    c = _mix(c, (0.08, 0.06, 0.055), chest_k)
    rough = rough * (1.0 - chest_k) + 0.78 * chest_k

    # Subtle warmth on knuckles & hands (hands sit around |x| > 0.28)
    hand_m = C.np_sstep((aX - 0.26) / 0.06)
    c = _mix(c, (0.76, 0.48, 0.37), hand_m * 0.25)

    return np.clip(c, 0.0, 1.0).astype(np.float32), np.clip(rough, 0.25, 0.88).astype(np.float32)


# ---------------------------------------------------------------- 3. Detailed Eyeball 512px Texture
def make_eye_texture():
    S = 512
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float64)
    u = (xx + 0.5) / S - 0.5
    v = (yy + 0.5) / S - 0.5
    r = np.hypot(u, v)
    ang = np.arctan2(v, u)

    # Sclera (warm slightly off-white with subtle pink/shadow shading away from iris)
    c = np.tile(np.array([0.92, 0.88, 0.86]), (S, S, 1))
    vein = _fbm2(u * 24.0 + 2.1, v * 24.0 + 5.3, octaves=3)
    edge_shade = C.np_sstep((r - 0.16) / 0.26)
    c = c * (1.0 - edge_shade[..., None] * 0.18)
    c[..., 0] += edge_shade * vein * 0.06

    # Iris radius ~ 0.175 in equidistant angular UV (~32 deg cone on eyeball -> realistic ~9.5mm iris!)
    R_IRIS = 0.175
    R_PUPIL = 0.068
    in_iris = 1.0 - C.np_sstep((r - (R_IRIS - 0.010)) / 0.014)
    # Dark limbal outer ring
    limbal = np.exp(-((r - (R_IRIS - 0.008)) / 0.014) ** 2)
    # Rich dark espresso-brown iris fibers (matching club_290.png!)
    fibers = 0.5 + 0.5 * np.sin(ang * 42.0 + _fbm2(np.cos(ang) * 4.0 + r * 20.0, np.sin(ang) * 4.0 + r * 20.0, octaves=2) * 7.0)
    fibers2 = _fbm2(u * 60.0 + 8.1, v * 60.0 + 3.4, octaves=3)
    iris_col = np.zeros((S, S, 3), dtype=np.float64)
    iris_col[..., 0] = 0.14 + 0.08 * fibers + 0.05 * fibers2
    iris_col[..., 1] = 0.07 + 0.04 * fibers + 0.03 * fibers2
    iris_col[..., 2] = 0.03 + 0.015 * fibers
    coll = np.exp(-((r - 0.095) / 0.025) ** 2)
    iris_col[..., 0] += 0.07 * coll
    iris_col[..., 1] += 0.04 * coll
    top_sh = C.np_sstep((v - 0.02) / 0.12) * 0.42
    iris_col *= (1.0 - top_sh[..., None])
    iris_col *= (1.0 - limbal[..., None] * 0.78)

    c = c * (1.0 - in_iris[..., None]) + iris_col * in_iris[..., None]

    # Deep crisp black pupil
    in_pupil = 1.0 - C.np_sstep((r - (R_PUPIL - 0.006)) / 0.010)
    c = c * (1.0 - in_pupil[..., None]) + np.array([0.015, 0.012, 0.012])[None, None, :] * in_pupil[..., None]

    return _save_img("caliber_eye_albedo.png", c, os.path.join(TEX_DIR, "caliber_eye_albedo.png"), 'sRGB')


# ---------------------------------------------------------------- 4. Baroque Gold Brocade & Velvet PBR 1K Textures
def make_brocade_textures():
    """Generates seamless tileable 1K Albedo, Roughness, Metallic, and Normal maps for his baroque gold-on-burgundy brocade."""
    S = 1024
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float64)
    u = xx / S * 2.0 * math.pi
    v = yy / S * 2.0 * math.pi

    # Symmetric baroque damask / floral scroll interference field (tiles seamlessly on [0, 2pi]!)
    sx = np.abs(np.sin(u * 2.0))
    sy = np.abs(np.sin(v * 2.0))
    scroll1 = np.cos(u * 4.0) * np.cos(v * 4.0) + 0.55 * np.cos(u * 8.0 + np.sin(v * 4.0) * 1.8)
    scroll2 = np.sin(u * 4.0 + np.cos(v * 4.0) * 2.1) * np.sin(v * 4.0 + np.cos(u * 4.0) * 2.1)
    medallion = np.cos(np.hypot(np.sin(u * 2.0), np.sin(v * 2.0)) * 10.5)
    filigree = np.exp(-((scroll1 - 0.32) / 0.22) ** 2) + 0.85 * np.exp(-((scroll2 - 0.22) / 0.18) ** 2) + 0.6 * np.exp(-((medallion - 0.65) / 0.22) ** 2)
    # Fine woven thread micro-texture
    weave = 0.5 + 0.5 * np.sin(xx * 1.4) * np.sin(yy * 1.4)
    gold_mask = C.np_sstep((filigree - 0.62) / 0.28)
    gold_hi = C.np_sstep((filigree - 0.95) / 0.35)

    # Rich deep royal oxblood-crimson velvet base + radiant antique embroidered gold filigree!
    velvet_col = np.array([0.095, 0.012, 0.016]) * (0.85 + 0.25 * weave[..., None])
    gold_col = np.array([0.85, 0.62, 0.20]) * (0.85 + 0.25 * weave[..., None]) + np.array([0.16, 0.12, 0.04]) * gold_hi[..., None]

    albedo = velvet_col * (1.0 - gold_mask[..., None]) + gold_col * gold_mask[..., None]
    rough = 0.78 * (1.0 - gold_mask) + (0.26 - 0.08 * gold_hi) * gold_mask
    metal = 0.02 * (1.0 - gold_mask) + (0.86 + 0.10 * gold_hi) * gold_mask
    height = gold_mask * 0.75 + gold_hi * 0.25 + weave * 0.10
    normal = _height_to_normal(height, strength=4.2)

    im_alb = _save_img("caliber_brocade_albedo.png", albedo, os.path.join(TEX_DIR, "caliber_brocade_albedo.png"), 'sRGB')
    im_rgh = _save_img("caliber_brocade_rough.png", np.repeat(rough[..., None], 3, axis=2), os.path.join(TEX_DIR, "caliber_brocade_rough.png"), 'Non-Color')
    im_met = _save_img("caliber_brocade_metal.png", np.repeat(metal[..., None], 3, axis=2), os.path.join(TEX_DIR, "caliber_brocade_metal.png"), 'Non-Color')
    im_nrm = _save_img("caliber_brocade_normal.png", normal, os.path.join(TEX_DIR, "caliber_brocade_normal.png"), 'Non-Color')
    return im_alb, im_rgh, im_met, im_nrm


def make_velvet_textures():
    """Plush deep oxblood-burgundy velvet with subtle damask sheen & weave normal map (club_001.png!)."""
    S = 512
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float64)
    u = xx / S * 2.0 * math.pi
    v = yy / S * 2.0 * math.pi
    pile = _fbm2(xx * 0.09, yy * 0.09, octaves=4)
    subtle_damask = 0.5 + 0.5 * np.cos(u * 4.0) * np.cos(v * 4.0 + np.sin(u * 4.0))
    albedo = np.zeros((S, S, 3), dtype=np.float64)
    albedo[..., 0] = 0.115 + 0.055 * pile + 0.025 * subtle_damask
    albedo[..., 1] = 0.012 + 0.008 * pile
    albedo[..., 2] = 0.016 + 0.010 * pile
    normal = _height_to_normal(pile * 0.6 + subtle_damask * 0.25, strength=1.5)
    im_alb = _save_img("caliber_velvet_albedo.png", albedo, os.path.join(TEX_DIR, "caliber_velvet_albedo.png"), 'sRGB')
    im_nrm = _save_img("caliber_velvet_normal.png", normal, os.path.join(TEX_DIR, "caliber_velvet_normal.png"), 'Non-Color')
    return im_alb, im_nrm


def make_hair_normal():
    """Fine natural silky hair-strand micro-normal map (soft, non-plastic)."""
    S = 512
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float64)
    strands = 0.5 + 0.5 * np.sin(xx * 1.9 + _fbm2(xx * 0.06, yy * 0.02, octaves=2) * 3.0)
    fine = _fbm2(xx * 0.45, yy * 0.05, octaves=3)
    normal = _height_to_normal(strands * 0.5 + fine * 0.5, strength=0.9)
    return _save_img("caliber_hair_normal.png", normal, os.path.join(TEX_DIR, "caliber_hair_normal.png"), 'Non-Color')


# ---------------------------------------------------------------- Material Builders
def _pbr_mat(name, base_col=None, alb_img=None, rgh_img=None, met_img=None, nrm_img=None,
             rough=0.5, metal=0.0, spec=0.5, nrm_str=1.0, sheen=0.0, coat=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = spec
    if sheen > 0.0 and "Sheen Weight" in bsdf.inputs:
        bsdf.inputs["Sheen Weight"].default_value = sheen
    if coat > 0.0 and "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat
        bsdf.inputs["Coat Roughness"].default_value = 0.12

    if alb_img is not None:
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = alb_img
        nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    elif base_col is not None:
        bsdf.inputs["Base Color"].default_value = (base_col[0], base_col[1], base_col[2], 1.0)

    if rgh_img is not None:
        tr = nt.nodes.new("ShaderNodeTexImage"); tr.image = rgh_img
        nt.links.new(tr.outputs["Color"], bsdf.inputs["Roughness"])
    if met_img is not None:
        tm = nt.nodes.new("ShaderNodeTexImage"); tm.image = met_img
        nt.links.new(tm.outputs["Color"], bsdf.inputs["Metallic"])
    if nrm_img is not None:
        tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = nrm_img
        nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = nrm_str
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])

    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return m


def _set_mats(ob, mat_list):
    """Assigns material slots IN-PLACE without calling .clear(), preserving all polygon material_index values!"""
    mats = ob.data.materials
    while len(mats) < len(mat_list):
        mats.append(None)
    for i, m in enumerate(mat_list):
        mats[i] = m
    while len(mats) > len(mat_list):
        mats.pop()


def apply_all_textures(body_parts, head_parts, outfit_parts):
    """Unwraps all meshes, bakes 2K head/skin & PBR fabric maps, and assigns all materials cleanly."""
    os.makedirs(TEX_DIR, exist_ok=True)

    head = head_parts["head"]
    lid_l, lid_r = head_parts["lid_l"], head_parts["lid_r"]
    body_skin = body_parts["body_skin"]

    # 1. Head + Eyelids shared cylindrical UVs -> 2K Albedo & Roughness!
    hzs = [v.co.z for v in head.data.vertices]
    zmin_h, zmax_h = min(hzs) - 0.005, max(hzs) + 0.005
    unwrap_cyl(head, C.HEAD_CY, zmin_h, zmax_h, skip_mat=1)
    unwrap_cyl(lid_l, C.HEAD_CY, zmin_h, zmax_h)
    unwrap_cyl(lid_r, C.HEAD_CY, zmin_h, zmax_h)

    head_alb_arr, head_rgh_arr = _bake_meshes_uv(
        [head, lid_l, lid_r], _head_paint_fn(head_parts["mouth"]["row_z"]), 2048, SKIN_BASE, skip_mat=1
    )
    im_head_alb = _save_img("caliber_head_albedo.png", head_alb_arr, os.path.join(TEX_DIR, "caliber_head_albedo.png"), 'sRGB')
    im_head_rgh = _save_img("caliber_head_rough.png", np.repeat(head_rgh_arr[..., None], 3, axis=2), os.path.join(TEX_DIR, "caliber_head_rough.png"), 'Non-Color')

    # 2. Body exposed skin (neck/V-chest with chest hair + wrists/hands) -> 1K Albedo & Roughness
    bzs = [v.co.z for v in body_skin.data.vertices]
    unwrap_cyl(body_skin, 0.004, min(bzs) - 0.01, max(bzs) + 0.01)
    body_alb_arr, body_rgh_arr = _bake_meshes_uv([body_skin], _body_paint_fn, 1024, SKIN_BASE)
    im_body_alb = _save_img("caliber_body_albedo.png", body_alb_arr, os.path.join(TEX_DIR, "caliber_body_albedo.png"), 'sRGB')
    im_body_rgh = _save_img("caliber_body_rough.png", np.repeat(body_rgh_arr[..., None], 3, axis=2), os.path.join(TEX_DIR, "caliber_body_rough.png"), 'Non-Color')

    # 3. Eye, Brocade, Velvet, Hair textures
    im_eye = make_eye_texture()
    im_broc_a, im_broc_r, im_broc_m, im_broc_n = make_brocade_textures()
    im_velv_a, im_velv_n = make_velvet_textures()
    im_hair_n = make_hair_normal()

    # 4. Unwrap hair & outfit parts cleanly
    unwrap_cyl(head_parts["hair"], C.HEAD_CY, 0.90, 1.25)
    unwrap_box_planar(head_parts["brows"], scale=8.0)
    unwrap_box_planar(outfit_parts["shirt"], scale=3.5)
    unwrap_box_planar(outfit_parts["pants"], scale=3.5)
    unwrap_box_planar(outfit_parts["belt"], scale=4.0)
    unwrap_box_planar(outfit_parts["boots"], scale=4.0)
    unwrap_box_planar(outfit_parts["coat_upper"], scale=3.6)
    unwrap_coat_skirt(outfit_parts["coat_skirt"])

    # 5. Create PBR Materials (rich deep blacks, lush oxblood velvet, high-contrast gold brocade!)
    m_head_skin = _pbr_mat("MAT_Caliber_HeadSkin", alb_img=im_head_alb, rgh_img=im_head_rgh, spec=0.45)
    m_mouth_in = _pbr_mat("MAT_Caliber_MouthIn", base_col=(0.06, 0.012, 0.015), rough=0.38, spec=0.25)
    m_body_skin = _pbr_mat("MAT_Caliber_BodySkin", alb_img=im_body_alb, rgh_img=im_body_rgh, spec=0.42)
    m_eye = _pbr_mat("MAT_Caliber_Eye", alb_img=im_eye, rough=0.06, spec=0.90, coat=0.90)
    m_gums = _pbr_mat("MAT_Caliber_Gums", base_col=(0.58, 0.18, 0.20), rough=0.28, spec=0.60)
    m_teeth = _pbr_mat("MAT_Caliber_Teeth", base_col=(0.95, 0.92, 0.86), rough=0.16, spec=0.78, coat=0.45)
    m_tongue = _pbr_mat("MAT_Caliber_Tongue", base_col=(0.56, 0.16, 0.18), rough=0.30, spec=0.55)
    m_hair = _pbr_mat("MAT_Caliber_Hair", base_col=(0.008, 0.007, 0.010), nrm_img=im_hair_n, nrm_str=0.28, rough=0.46, spec=0.38)
    m_brows = _pbr_mat("MAT_Caliber_Brows", base_col=(0.008, 0.007, 0.009), rough=0.68, spec=0.22)

    m_shirt = _pbr_mat("MAT_Caliber_Shirt", base_col=(0.014, 0.013, 0.017), rough=0.74, spec=0.22)
    m_button = _pbr_mat("MAT_Caliber_Button", base_col=(0.03, 0.028, 0.035), rough=0.16, metal=0.25, spec=0.8)
    m_pants = _pbr_mat("MAT_Caliber_Pants", base_col=(0.018, 0.017, 0.022), rough=0.84, spec=0.18)
    m_leather = _pbr_mat("MAT_Caliber_Leather", base_col=(0.014, 0.013, 0.016), rough=0.24, spec=0.68, coat=0.30)
    m_sole = _pbr_mat("MAT_Caliber_Sole", base_col=(0.020, 0.019, 0.022), rough=0.76, spec=0.22)
    m_buckle = _pbr_mat("MAT_Caliber_Buckle", base_col=(0.76, 0.72, 0.64), rough=0.22, metal=0.94, spec=0.85)

    m_velvet = _pbr_mat("MAT_Caliber_Velvet", alb_img=im_velv_a, nrm_img=im_velv_n, nrm_str=0.55, rough=0.80, spec=0.25, sheen=0.0)
    m_brocade = _pbr_mat("MAT_Caliber_Brocade", alb_img=im_broc_a, rgh_img=im_broc_r, met_img=im_broc_m, nrm_img=im_broc_n, nrm_str=1.0)
    m_lining = _pbr_mat("MAT_Caliber_Lining", base_col=(0.24, 0.018, 0.024), rough=0.50, spec=0.45, sheen=0.0)
    m_gold_trim = _pbr_mat("MAT_Caliber_GoldTrim", base_col=(0.90, 0.66, 0.20), rough=0.24, metal=0.92, spec=0.85)

    # 6. Assign material slots
    _set_mats(head, [m_head_skin, m_mouth_in])
    _set_mats(lid_l, [m_head_skin])
    _set_mats(lid_r, [m_head_skin])
    _set_mats(body_skin, [m_body_skin])
    _set_mats(head_parts["eye_l"], [m_eye])
    _set_mats(head_parts["eye_r"], [m_eye])
    _set_mats(head_parts["teeth_u"], [m_gums, m_teeth])
    _set_mats(head_parts["teeth_l"], [m_gums, m_teeth])
    _set_mats(head_parts["tongue"], [m_tongue])
    _set_mats(head_parts["brows"], [m_brows])
    _set_mats(head_parts["hair"], [m_hair])

    _set_mats(outfit_parts["shirt"], [m_shirt, m_button])
    _set_mats(outfit_parts["pants"], [m_pants])
    _set_mats(outfit_parts["belt"], [m_leather, m_buckle])
    _set_mats(outfit_parts["boots"], [m_leather, m_sole])
    _set_mats(outfit_parts["coat_upper"], [m_velvet, m_brocade, m_lining, m_gold_trim])
    _set_mats(outfit_parts["coat_skirt"], [m_velvet, m_brocade, m_lining, m_gold_trim])
