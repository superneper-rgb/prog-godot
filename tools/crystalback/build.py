# THE CRYSTAL-BACK (the swamp's water serpent, user's pick 2026-11-30): a heavy armoured swamp gar. Long toothy snout with a bulb at its tip, a bony gill plate, brows over
# gold eyes, rows of bony scutes down its back and flanks, pink DORBATELEPHINIUM crystals grown up through the back plates, diamond scales with dark spots, an ivory belly.
# Built straight along +Y (tail at y = 0, snout tip at about y = 19.7) so it can be rigged as a chain; the review renders bend it over a curve into its rearing pose.
# Run headless: "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup --python tools/crystalback/build.py -- [out_dir] [all | none]
# ("none": only the straight model, for tools/crystalback/rig.py, which rigs and bakes it for the game: assets/swamp/crystalback/, enemies/crystalback_view.gd)
import bpy, bmesh, math, random, sys, os
from mathutils import Vector, Matrix, Euler

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1 else "F:/prog-godot-cache/crystalback"
os.makedirs(OUT, exist_ok=True)
rng = random.Random(11)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
ROOT = bpy.data.collections.new("CrystalBack")
scene.collection.children.link(ROOT)

BODY_END = 16.0      # the neck meets the skull here


def link(obj):
    ROOT.objects.link(obj)
    return obj


def _lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hexc(h):
    """an sRGB hex as Blender wants it: linear (2026-11-30: the first renders fed sRGB straight in, which washed every dark colour out to grey)"""
    return (_lin((h >> 16 & 255) / 255.0), _lin((h >> 8 & 255) / 255.0), _lin((h & 255) / 255.0), 1.0)


# ---- cross sections -------------------------------------------------------------------------------------------------------------------------------------------------------
def section(w, ht, hb, keel=0.0, e=2.4, n=28, flat_belly=0.0):
    """a ring (x, z) round the y axis: half width w, height over / under the axis, a keel along its back, `e` how square it is"""
    pts = []
    for i in range(n):
        t = math.tau * i / n
        c, s = math.cos(t), math.sin(t)
        x = w * math.copysign(abs(c) ** (2.0 / e), c)
        z = (ht if s > 0 else hb) * math.copysign(abs(s) ** (2.0 / e), s)
        if s > 0:
            z += keel * max(0.0, s) ** 10
        elif flat_belly > 0.0:
            z = max(z, -hb * (1.0 - flat_belly))
        pts.append((x, z))
    return pts


def loft(name, secs, cap0=True, cap1=True, uv=True):
    """secs: [(y, [(x, z)...])], each ring the same count. UV: u round it (0 on top), v along it."""
    bm = bmesh.new()
    rings = [[bm.verts.new((x, y, z)) for x, z in pts] for y, pts in secs]
    n = len(rings[0])
    faces = []
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            faces.append(bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n])))
    if cap0:
        bm.faces.new(list(reversed(rings[0])))
    if cap1:
        bm.faces.new(rings[-1])
    if uv:
        lay = bm.loops.layers.uv.new("UVMap")
        y0, y1 = secs[0][0], secs[-1][0]
        for f in faces:
            for lp in f.loops:
                v = lp.vert
                ang = math.atan2(v.co.x, v.co.z) / math.tau + 0.5      # 0.5 on top
                lp[lay].uv = (ang, (v.co.y - y0) / (y1 - y0))
            us = [lp[lay].uv.x for lp in f.loops]
            if max(us) - min(us) > 0.5:      # the seam under the belly
                for lp in f.loops:
                    if lp[lay].uv.x < 0.5:
                        lp[lay].uv.x += 1.0
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    return link(bpy.data.objects.new(name, me))


def lerp(a, b, t):
    return a + (b - a) * t


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


# ---- the body: thick through the shoulders, a ridge down the back for the plates, the belly a little flat ----------------------------------------------------------------------
def body_dims(y):
    u = y / BODY_END
    w = lerp(0.42, 1.0, smooth(u / 0.5)) * lerp(1.0, 0.86, smooth((u - 0.6) / 0.4))
    ht = w * 1.05
    hb = w * 0.95
    return w, ht, hb


BODY_SECS = []
for i in range(81):
    y = BODY_END * i / 80
    w, ht, hb = body_dims(y)
    BODY_SECS.append((y, section(w, ht, hb, keel=0.12 * w, e=2.2, flat_belly=0.12, n=40)))
# the neck swells into the back of the skull
w, ht, hb = body_dims(BODY_END)
body = loft("Body", BODY_SECS, cap0=True, cap1=False)

# ---- the head: upper skull (flat beneath: the mouth line), lower jaw, a long gar snout with a bulb at its tip --------------------------------------------------------------------
HEAD = [  # y, half width, height over the mouth line, under it (the lip), keel: a big flat-topped skull, a long gar snout, a bulb at its tip
    (BODY_END - 0.05, 0.88, 0.96, 0.7, 0.06),
    (16.45, 1.06, 0.98, 0.32, 0.08),
    (16.95, 1.0, 0.9, 0.14, 0.1),
    (17.45, 0.8, 0.62, 0.1, 0.1),
    (18.05, 0.6, 0.42, 0.09, 0.08),
    (18.75, 0.48, 0.33, 0.08, 0.06),
    (19.45, 0.44, 0.31, 0.08, 0.05),
    (19.95, 0.5, 0.37, 0.08, 0.04),      # the bulb
    (20.3, 0.38, 0.29, 0.07, 0.02),
    (20.48, 0.16, 0.13, 0.05, 0.0),
]
MOUTH_Z = -0.05
def resample(table, count):
    """the table's rows Catmull-Rom'd to `count` evenly spaced rows (a smooth head, not one kinked at every row)"""
    out = []
    y0, y1 = table[0][0], table[-1][0]
    for i in range(count):
        y = lerp(y0, y1, i / (count - 1))
        j = 0
        while j < len(table) - 2 and table[j + 1][0] < y:
            j += 1
        a, b = table[j], table[j + 1]
        t = (y - a[0]) / (b[0] - a[0])
        p0, p3 = table[max(0, j - 1)], table[min(len(table) - 1, j + 2)]
        row = [y]
        for c in range(1, len(a)):
            v0, v1, v2, v3 = p0[c], a[c], b[c], p3[c]
            row.append(max(0.01, 0.5 * ((2 * v1) + (-v0 + v2) * t + (2 * v0 - 5 * v1 + 4 * v2 - v3) * t * t + (-v0 + 3 * v1 - 3 * v2 + v3) * t ** 3)))
        out.append(tuple(row))
    return out


head = loft("Skull", [(y, [(x, z + MOUTH_Z) for x, z in section(w_, ht_, hb_, keel=k, e=3.4, n=48)]) for y, w_, ht_, hb_, k in resample(HEAD, 44)], cap0=False, cap1=True)
JAW = [  # y, half width, height (to the mouth line), depth under it: heavy at the back, an underslung chin with a bulb
    (16.2, 0.9, 0.12, 0.72),
    (16.7, 0.86, 0.12, 0.66),
    (17.3, 0.7, 0.1, 0.46),
    (18.0, 0.52, 0.08, 0.3),
    (18.8, 0.42, 0.07, 0.24),
    (19.5, 0.4, 0.07, 0.24),
    (20.0, 0.44, 0.07, 0.28),
    (20.35, 0.24, 0.05, 0.14),
]
JAW_HINGE = Vector((0.0, 16.35, MOUTH_Z - 0.1))
jaw = loft("Jaw", [(y, [(x, z + MOUTH_Z - 0.1) for x, z in section(w_, ht_, hb_, e=3.2, n=40)]) for y, w_, ht_, hb_ in resample(JAW, 36)], cap0=True, cap1=True)


def head_w(y, table, col=1):
    for a, b in zip(table, table[1:]):
        if a[0] <= y <= b[0]:
            t = (y - a[0]) / (b[0] - a[0])
            return lerp(a[col], b[col], t)
    return table[-1][col]


# ---- sculpting: strokes that push the surface in or out along its normals with a soft falloff (balls, and lines between two points) ------------------------------------------
from mathutils import noise as mnoise


def _seg_d(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length


def sculpt(o, strokes, mirror=True):
    """strokes: ("ball", centre, radius, amount) / ("line", a, b, radius, amount); mirror: each stroke off the centre line is done on both sides"""
    me = o.data
    me.update()
    co = [v.co.copy() for v in me.vertices]
    nr = [v.normal.copy() for v in me.vertices]
    full = []
    for st in strokes:
        full.append(st)
        if mirror:
            pts = [q for q in st[1:] if isinstance(q, Vector)]
            if any(abs(q.x) > 1e-4 for q in pts):
                full.append(tuple(Vector((-q.x, q.y, q.z)) if isinstance(q, Vector) else q for q in st))
    for i in range(len(co)):
        p = co[i]
        d = 0.0
        for st in full:
            if st[0] == "ball":
                dist, r, amt = (p - st[1]).length, st[2], st[3]
            else:
                dist, r, amt = _seg_d(p, st[1], st[2]), st[3], st[4]
            if dist < r:
                f = 1.0 - (dist / r) ** 2
                d += amt * f * f
        if d != 0.0:
            me.vertices[i].co = p + nr[i] * d
    me.update()


def V(x, y, z):
    return Vector((x, y, z))


M = MOUTH_Z
EYE_C = V(0.84, 17.15, M + 0.55)      # (mirrored for the left)
sculpt(head, [
    ("ball", EYE_C, 0.38, -0.17),                                     # the sockets
    ("line", V(0.48, 16.72, M + 0.9), V(0.88, 17.58, M + 0.74), 0.22, 0.2),      # the brows, heavy over the sockets
    ("line", V(0.5, 16.35, M + 0.98), V(0.5, 16.75, M + 0.92), 0.2, 0.1),
    ("line", V(1.0, 16.4, M + 0.3), V(0.86, 17.5, M + 0.22), 0.18, 0.13),        # cheekbones
    ("line", V(0.92, 16.95, M + 0.36), V(0.72, 17.6, M + 0.3), 0.11, -0.07),     # the hollow under the eye
    ("ball", V(0.86, 16.32, M + 0.62), 0.44, 0.12),                   # the jaw muscle behind the eye
    ("line", V(0.0, 16.1, M + 1.03), V(0.0, 17.35, M + 0.68), 0.14, 0.1),       # a crest down the middle of the skull ...
    ("line", V(0.3, 16.3, M + 0.96), V(0.2, 17.65, M + 0.6), 0.15, -0.08),       # ... with a channel either side
    ("line", V(0.0, 17.5, M + 0.6), V(0.0, 19.85, M + 0.36), 0.1, 0.06),       # a ridge down the snout
    ("line", V(0.3, 17.6, M + 0.44), V(0.3, 19.6, M + 0.22), 0.09, -0.05),       # grooves along its sides
    ("ball", V(0.2, 20.02, M + 0.33), 0.09, -0.09),                   # nostrils
    ("ball", V(0.0, 20.05, M + 0.34), 0.24, 0.04),                    # the bulb a little fuller
])
# the upper lip: a rim along the mouth line, following the snout's width
lip = []
yy = 16.75
while yy < 20.3:
    w_ = head_w(yy, HEAD)
    w2 = head_w(yy + 0.3, HEAD)
    lip.append(("line", V(w_ * 0.97, yy, M - head_w(yy, HEAD, 3) * 0.6), V(w2 * 0.97, yy + 0.3, M - head_w(yy + 0.3, HEAD, 3) * 0.6), 0.07, 0.03))
    yy += 0.3
sculpt(head, lip)
sculpt(jaw, [
    ("ball", V(0.85, 16.55, M - 0.45), 0.45, 0.07),                   # the jaw muscle
    ("ball", V(0.0, 20.05, M - 0.36), 0.26, 0.05),                    # the chin's bulb
    ("line", V(0.62, 17.2, M - 0.38), V(0.4, 19.6, M - 0.27), 0.07, -0.03),      # a groove along the jaw
    ("line", V(0.0, 16.4, M - 0.8), V(0.0, 19.8, M - 0.38), 0.1, 0.03),          # a keel under the chin
])
# the body: a groove down each flank (the lateral line), a slow rhythm of muscle and a little unevenness
me = body.data
for v in me.vertices:
    w_, ht_, hb_ = body_dims(v.co.y)
    p = v.co
    rad = Vector((p.x, 0.0, p.z))
    if rad.length < 1e-4:
        continue
    out = rad.normalized()
    d = 0.0
    if abs(p.x) > 0.6 * w_ and abs(p.z) < 0.1 * w_ + 0.04:
        d -= 0.03 * (1.0 - abs(p.z) / (0.1 * w_ + 0.04)) ** 2
    d += 0.022 * math.sin(p.y * 4.2) * max(0.0, out.z)
    d += 0.035 * mnoise.noise(Vector((p.x * 0.9, p.y * 0.7, p.z * 0.9)))
    v.co = p + out * d
me.update()


def grad(stops, t):
    """colour along a list of (t, hex)"""
    for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
        if t <= t1:
            f = (t - t0) / max(t1 - t0, 1e-6)
            a_, b_ = hexc(c0), hexc(c1)
            return tuple(lerp(a_[i], b_[i], max(0.0, min(1.0, f))) for i in range(4))
    return hexc(stops[-1][1])


# ---- shapes for the details ------------------------------------------------------------------------------------------------------------------------------------------------
def mesh_obj(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    return link(bpy.data.objects.new(name, me))


def add_plate(bm, at, fwd, up, length, width, thick, point=0.35, ridge=0.25, cup=0.0):
    """a bony scute: a shield shape (pointed toward -fwd, the way the body runs back), bevelled, a ridge down its middle. at: its root on the skin"""
    side = fwd.cross(up).normalized()
    outline = []
    for i in range(7):
        t = i / 6.0
        x = math.sin(t * math.pi) * width * (1.0 - 0.25 * t)
        outline.append((x, lerp(length * 0.5, -length * 0.5, t)))
    pts2 = outline + [(-x, y) for x, y in reversed(outline[1:-1])]
    pts2[6] = (0.0, -length * 0.5 - length * point)      # the point
    top, bot = [], []
    for x, y in pts2:
        rz = ridge * thick * (1.0 - abs(x) / max(width, 1e-4))
        p = at + side * x + fwd * y - up * (cup * ((x / max(width, 1e-4)) ** 2 + (y / max(length, 1e-4)) ** 2))
        top.append(bm.verts.new(p + up * (thick + rz)))
        bot.append(bm.verts.new(p - up * thick * 0.6))
    c = bm.verts.new(at + up * (thick * (1.0 + ridge)) + fwd * (-length * 0.05))
    n = len(top)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((c, top[i], top[j]))
        bm.faces.new((top[i], bot[i], bot[j], top[j]))
    bm.faces.new(list(reversed(bot)))


CRYS_C = [(0.0, 0x2a0218), (0.25, 0x8a0a58), (0.7, 0xe0208e), (1.0, 0xff8ae0)]


def add_crystal(bm, base, axis, length, radius, sides=6):
    cl = bm.verts.layers.float_color.get("Col") or bm.verts.layers.float_color.new("Col")
    axis = axis.normalized()
    ref = Vector((0, 0, 1)) if abs(axis.z) < 0.9 else Vector((1, 0, 0))
    a = axis.cross(ref).normalized()
    b = axis.cross(a)
    tw = rng.uniform(0, math.tau)
    ring0, ring1 = [], []
    for i in range(sides):
        t = tw + math.tau * i / sides
        d = a * math.cos(t) + b * math.sin(t)
        ring0.append(bm.verts.new(base + d * radius * 0.85 - axis * 0.15))
        ring1.append(bm.verts.new(base + d * radius + axis * length * 0.72))
    tip = bm.verts.new(base + axis * length)
    for v in ring0:
        v[cl] = grad(CRYS_C, 0.0)
    for v in ring1:
        v[cl] = grad(CRYS_C, 0.72)
    tip[cl] = grad(CRYS_C, 1.0)
    for i in range(sides):
        j = (i + 1) % sides
        bm.faces.new((ring0[i], ring0[j], ring1[j], ring1[i]))
        bm.faces.new((ring1[i], ring1[j], tip))
    bm.faces.new(list(reversed(ring0)))


def add_cluster(bm, base, lean_back, size, n):
    """one big crystal, satellites leaning out from it, small shards at its foot"""
    add_crystal(bm, base, Vector((rng.uniform(-0.12, 0.12), -lean_back, 1.0)), size, size * 0.15)
    for c in range(n):
        sd_ = 1 if c % 2 == 0 else -1
        off = Vector((sd_ * rng.uniform(0.08, 0.22), rng.uniform(-0.2, 0.2), -0.02))
        ax = Vector((sd_ * rng.uniform(0.35, 0.9), -lean_back + rng.uniform(-0.25, 0.25), 1.0))
        L = size * rng.uniform(0.4, 0.75)
        add_crystal(bm, base + off, ax, L, L * rng.uniform(0.14, 0.19))
    for c in range(rng.randint(2, 4)):
        a_ = rng.uniform(0, math.tau)
        off = Vector((math.cos(a_) * 0.3, math.sin(a_) * 0.3, -0.04))
        L = size * rng.uniform(0.12, 0.22)
        add_crystal(bm, base + off, Vector((math.cos(a_), math.sin(a_), 1.2)), L, L * 0.22)


def add_cone(bm, base, axis, length, radius, sides=6, bend=None):
    axis = axis.normalized()
    ref = Vector((0, 0, 1)) if abs(axis.z) < 0.9 else Vector((1, 0, 0))
    a = axis.cross(ref).normalized()
    b = axis.cross(a)
    ring = [bm.verts.new(base + (a * math.cos(math.tau * i / sides) + b * math.sin(math.tau * i / sides)) * radius) for i in range(sides)]
    tipp = base + axis * length + (bend if bend is not None else Vector())
    tip = bm.verts.new(tipp)
    for i in range(sides):
        bm.faces.new((ring[i], ring[(i + 1) % sides], tip))
    bm.faces.new(list(reversed(ring)))


# ---- the plates down its back and flanks, the crystals through them -----------------------------------------------------------------------------------------------------------
UP, FWD = Vector((0, 0, 1)), Vector((0, 1, 0))
plates = bmesh.new()
crystals = bmesh.new()
y = 2.2
k = 0
while y < BODY_END - 0.1:
    w, ht, hb = body_dims(y)
    s = lerp(0.55, 1.0, smooth(y / 9.0)) * lerp(1.0, 0.75, smooth((y - 12.0) / 4.0))
    # the big dorsal scute
    top_z = ht + 0.12 * w
    tilt = Matrix.Rotation(math.radians(14), 3, 'X')      # lifted at the back edge, like roof tiles
    up = tilt @ UP
    fw = tilt @ FWD
    jit = rng.uniform(0.9, 1.1)
    fwj = Matrix.Rotation(rng.uniform(-0.06, 0.06), 3, up) @ fw
    add_plate(plates, Vector((0, y, top_z - 0.04)), fwj, up, 1.0 * s * jit, 0.46 * s * jit, 0.09 * s, point=0.3, ridge=1.0, cup=0.03)
    # two rows down each flank, smaller, offset half a step
    for sd in (-1, 1):
        for ang, sc in ((52, 0.72), (92, 0.55)):
            a = math.radians(ang)
            p = Vector((sd * w * math.sin(a), y - 0.28 * s, ht * math.cos(a) if ang < 90 else -hb * 0.08))
            nrm = Vector((sd * math.sin(a), 0, math.cos(a))).normalized()
            fw2 = (FWD - nrm * FWD.dot(nrm)).normalized()
            fw2 = (Matrix.Rotation(math.radians(10), 3, fw2.cross(nrm)) @ fw2)
            jit = rng.uniform(0.85, 1.12)
            add_plate(plates, p, fw2, nrm, 0.6 * s * sc / 0.72 * jit, 0.26 * s * sc / 0.72 * jit, 0.05 * s, point=0.25, ridge=0.6, cup=0.02)
    # the crystals: a cluster through every other gap from the middle up, biggest over the shoulders
    if y > 6.5 and k % 2 == 1:
        g = smooth((y - 6.5) / 5.0) * lerp(1.0, 0.7, smooth((y - 14.0) / 2.0))
        base = Vector((rng.uniform(-0.08, 0.08), y - 0.35 * s, top_z + 0.02))
        add_cluster(crystals, base, 0.45, (0.55 + 1.35 * g) * rng.uniform(0.75, 1.15), rng.randint(2, 4))
    y += 0.62 * s
    k += 1
# the belly: wide ivory bands across it, like a snake's, overlapping down its length
y = 0.6
while y < BODY_END - 0.25:
    w, ht, hb = body_dims(y)
    st = 0.34 * lerp(0.7, 1.0, smooth(y / 8.0))
    ring_a, ring_b = [], []
    for j in range(9):
        a = math.radians(lerp(-62, 62, j / 8.0))
        for yy, ring, lift in ((y, ring_a, 0.0), (y + st * 1.25, ring_b, 0.035)):
            ww, hh_, hbb = body_dims(yy)
            r = 1.0 + lift
            ring.append(plates.verts.new((math.sin(a) * ww * 1.03 * r, yy, -hbb * 0.88 * math.cos(a) * r - 0.035 - lift)))
    for j in range(8):
        plates.faces.new((ring_a[j], ring_a[j + 1], ring_b[j + 1], ring_b[j]))
    y += st
plates_obj = mesh_obj("Plates", plates)
# the crest: the biggest cluster, over the shoulders behind the skull
w, ht, hb = body_dims(15.2)
add_cluster(crystals, Vector((0, 15.2, ht + 0.05)), 0.6, 2.4, 6)
add_cluster(crystals, Vector((0.25, 14.55, ht + 0.02)), 0.5, 1.4, 3)
crystals_obj = mesh_obj("Crystals", crystals)

# ---- the head's details --------------------------------------------------------------------------------------------------------------------------------------------------
def col_layer(bm):
    return bm.verts.layers.float_color.get("Col") or bm.verts.layers.float_color.new("Col")


def grad(stops, t):
    """colour along a list of (t, hex)"""
    for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
        if t <= t1:
            f = (t - t0) / max(t1 - t0, 1e-6)
            a_, b_ = hexc(c0), hexc(c1)
            return tuple(lerp(a_[i], b_[i], max(0.0, min(1.0, f))) for i in range(4))
    return hexc(stops[-1][1])


def add_tube(bm, cl, path, radii, sides, cols, flat=1.0, flat_axis=None, ridges=0, ridge_amp=0.0, cap=True):
    """a tube along `path` (points), radius per point, colour stops along it; flattened across flat_axis; ridged rings (horns)"""
    n = len(path)
    rings = []
    prev_side = None
    for i in range(n):
        t = (path[min(n - 1, i + 1)] - path[max(0, i - 1)]).normalized()
        if flat_axis is not None:
            ref = flat_axis
        elif prev_side is not None:
            ref = prev_side
        else:
            ref = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))
        side = (ref - t * ref.dot(t)).normalized()
        prev_side = side
        up = t.cross(side)
        u = i / (n - 1)
        r = radii[i] * (1.0 + (ridge_amp * max(0.0, math.sin(u * ridges * math.tau)) ** 2 if ridges else 0.0))
        ring = []
        for k_ in range(sides):
            ang = math.tau * k_ / sides
            v = bm.verts.new(path[i] + side * math.cos(ang) * r * flat + up * math.sin(ang) * r)
            v[cl] = grad(cols, u)
            ring.append(v)
        rings.append(ring)
    for ra, rb in zip(rings, rings[1:]):
        for k_ in range(sides):
            bm.faces.new((ra[k_], ra[(k_ + 1) % sides], rb[(k_ + 1) % sides], rb[k_]))
    if cap:
        bm.faces.new(list(reversed(rings[0])))


def curve_pts(root, d, L, bend_dir, bend, steps):
    d = d.normalized()
    return [root + d * L * (i / steps) + bend_dir * bend * L * (i / steps) ** 2 for i in range(steps + 1)]


HORN = [(0.0, 0x141117), (0.45, 0x3a3440), (0.8, 0x8a8278), (1.0, 0xd8d0c2)]
TOOTH_C = [(0.0, 0x3a1a22), (0.16, 0x8a7a68), (0.5, 0xcfc6b2), (1.0, 0xf2ede2)]
hd = bmesh.new()
hcl = col_layer(hd)
gills = bmesh.new()                                     # (the crown plates: on the skull)
gfl = {-1: bmesh.new(), 1: bmesh.new()}                 # the gill flaps, one per side (they flare) ...
gsp = {-1: bmesh.new(), 1: bmesh.new()}                 # ... and the spines off them
for sd in (-1, 1):
    # horns: a long ridged one swept back off each brow, a shorter one under it, a spur off the cheek
    for root, d, L, r, bd, bn, rg in ((V(sd * 0.6, 16.55, M + 0.98), V(sd * 0.32, -1.0, 0.55), 1.65, 0.17, V(0, 0, 1), 0.28, 6),
                                      (V(sd * 0.86, 16.25, M + 0.72), V(sd * 0.62, -1.0, 0.18), 0.9, 0.1, V(sd * 0.2, 0, 1), 0.2, 4),
                                      (V(sd * 1.04, 16.62, M + 0.28), V(sd * 1.0, -0.7, -0.15), 0.45, 0.07, V(0, -1, 0), 0.25, 0)):
        pts = curve_pts(root, d, L, bd, bn, 16)
        add_tube(hd, hcl, pts, [r * (1.0 - i / 16) ** 0.85 + 0.006 for i in range(17)], 10, HORN, ridges=rg, ridge_amp=0.09)
    # the gill flaps: two cupped bony shields behind the jaw, layered, a fan of spines off the back edge of the big one
    for gi, (gy, gz, gs) in enumerate(((16.32, M - 0.14, 1.0), (16.02, M + 0.26, 0.78))):
        gp = V(sd * (1.0 - 0.06 * gi), gy, gz)
        nrm = V(sd, -0.35, 0.05).normalized()
        add_plate(gfl[sd], gp, V(0, 1, 0.1 + 0.25 * gi).normalized(), nrm, 1.15 * gs, 0.58 * gs, 0.07, point=0.15, ridge=0.5, cup=0.12)
    for k_ in range(5):
        a_ = math.radians(lerp(-55, 40, k_ / 4))
        root = V(sd * 1.08, 15.85, M - 0.1 + 0.3 * math.sin(a_))
        d = V(sd * 0.55, -1.0, math.sin(a_) * 0.9)
        pts = curve_pts(root, d, 0.55 + 0.25 * math.cos(a_), V(sd, 0, 0), 0.15, 8)
        add_tube(gsp[sd], col_layer(gsp[sd]), pts, [0.045 * (1.0 - i / 8) + 0.004 for i in range(9)], 6, HORN)
# the crown: two big plates between the horns
for yy, ww in ((16.25, 0.4), (16.75, 0.34)):
    hh = head_w(yy, HEAD, 2) + M
    add_plate(gills, V(0, yy, hh + 0.02), V(0, 1, -0.12).normalized(), UP, 0.62 * ww / 0.36, ww, 0.07, point=0.25, ridge=1.0, cup=0.05)
head_plates = mesh_obj("HeadPlates", hd)
gill_obj = mesh_obj("Gills", gills)
gill_flaps = [mesh_obj("GillFlap_" + "LR"[(sd + 1) // 2], gfl[sd]) for sd in (-1, 1)]
gill_spines = [mesh_obj("GillSpines_" + "LR"[(sd + 1) // 2], gsp[sd]) for sd in (-1, 1)]

# ---- the eyes: an eyeball sunk in each socket, a heavy hooded upper lid slanting down toward the snout (a scowl), a thin lower lid. Each eyeball carries its own
# iris coordinates (EyeUV: across and up the eye as it looks; the back of the ball at 2, 2) so its material draws the iris and the slit
eye_bm = {-1: bmesh.new(), 1: bmesh.new()}
lid_bm = {}
euv_lists = {-1: [], 1: []}
ER = 0.175
for sd in (-1, 1):
    eyes = eye_bm[sd]
    euv_list = euv_lists[sd]
    c0 = V(sd * EYE_C.x, EYE_C.y, EYE_C.z)
    nrm = V(sd * 0.75, 0.0, 0.66).normalized()
    centre = c0 - nrm * 0.075
    g = (nrm + V(0, 0.5, 0)).normalized()                   # where it looks: out and a little forward
    b_ = (V(0, 0, 1) - g * g.z).normalized()                # up across the eye
    a_ = b_.cross(g)                                        # across it ...
    if a_.y < 0:
        a_ = -a_                                            # ... toward the snout on both sides
    res = bmesh.ops.create_uvsphere(eyes, u_segments=24, v_segments=16, radius=ER, matrix=Matrix.Translation(centre))
    for v in res["verts"]:
        l = v.co - centre
        if l.dot(g) < 0.0:
            euv_list.append((v, (2.0, 2.0)))
        else:
            euv_list.append((v, (l.dot(a_) / ER, l.dot(b_) / ER)))

    def on_ball(x, y, rr):
        z = math.sqrt(max(0.0, 1.0 - x * x - y * y))
        return centre + (a_ * x + b_ * y + g * z) * rr

    for upper in (True, False):
        lids = lid_bm[(sd, upper)] = bmesh.new()
        lcl = col_layer(lids)
        if upper:
            edge = lambda x: 0.4 - 0.5 * x
        else:
            edge = lambda x: -0.62 + 0.12 * x
        cols = 15
        grid = []
        rim = []
        for i in range(cols):
            x = lerp(-0.97, 0.97, i / (cols - 1))
            lim = math.sqrt(max(0.0, 1.0 - x * x)) * 0.995
            y0 = min(edge(x), lim) if upper else max(edge(x), -lim)
            y1 = lim if upper else -lim
            row = []
            for j in range(5):
                y = lerp(y0, y1, j / 4)
                vv = lids.verts.new(on_ball(x, y, ER * 1.05))
                vv[lcl] = hexc(0x16111c)
                row.append(vv)
            grid.append(row)
            rim.append(on_ball(x, y0, ER * 1.06))
        for i in range(cols - 1):
            for j in range(4):
                q = (grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1])
                lids.faces.new(q)
        add_tube(lids, lcl, rim, [(0.032 if upper else 0.02) * math.sin(math.pi * i / (cols - 1)) ** 0.6 + 0.008 for i in range(cols)], 8, [(0.0, 0x2a2232), (1.0, 0x2a2232)], cap=False)
eye_objs = []
for sd in (-1, 1):
    eye_bm[sd].verts.index_update()
    vmap = {}
    for v, uvv in euv_lists[sd]:
        vmap[v.index] = uvv
    eo = mesh_obj("Eye_" + "LR"[(sd + 1) // 2], eye_bm[sd])
    euv = eo.data.uv_layers.new(name="EyeUV")
    for lp in eo.data.loops:
        euv.data[lp.index].uv = vmap.get(lp.vertex_index, (2.0, 2.0))
    eye_objs.append(eo)
lid_objs = [mesh_obj("Lid" + ("Up" if up_ else "Lo") + "_" + "LR"[(sd + 1) // 2], lid_bm[(sd, up_)]) for sd in (-1, 1) for up_ in (True, False)]
bpy.context.view_layer.update()
for o_ in eye_objs + lid_objs:
    for p_ in o_.data.polygons:
        p_.use_smooth = True
# (the lid patches face outward whichever way round they were made)
for o_ in lid_objs:
    bm_ = bmesh.new()
    bm_.from_mesh(o_.data)
    bmesh.ops.recalc_face_normals(bm_, faces=bm_.faces)
    bm_.to_mesh(o_.data)
    bm_.free()

# ---- the teeth: curved needles set in dark gums, big at the front, every third one a fang, the rows interlocking; great fangs each way at the bulb -------------------------------
teeth = bmesh.new()
tcl = col_layer(teeth)
teeth_lo = bmesh.new()
tcl_lo = col_layer(teeth_lo)
gum = bmesh.new()
gcl = col_layer(gum)
gum_lo = bmesh.new()
gcl_lo = col_layer(gum_lo)
JAW_R = Matrix.Translation(JAW_HINGE) @ Matrix.Rotation(-math.radians(16), 4, 'X') @ Matrix.Translation(-JAW_HINGE)


def add_tooth(root, d, L, r, xf=None):
    pts = curve_pts(root, d, L, V(0, -1, 0), 0.35, 6)
    if xf is not None:
        pts = [xf @ q for q in pts]
    tb, tc = (teeth, tcl) if xf is None else (teeth_lo, tcl_lo)
    add_tube(tb, tc, pts, [r * (1.0 - i / 6) ** 0.8 + 0.004 for i in range(7)], 7, TOOTH_C, flat=0.7, flat_axis=V(0, 1, 0))


for sd in (-1, 1):
    up_row, lo_row = [], []
    y = 16.85
    i = 0
    while y < 20.15:
        front = smooth((y - 16.85) / 3.0)
        size = lerp(0.13, 0.24, front) * (1.65 if i % 3 == 1 else 1.0) * rng.uniform(0.85, 1.12)
        wu = head_w(y, HEAD) * 0.93
        ru = V(sd * wu, y, M - head_w(y, HEAD, 3) * 0.75)
        add_tooth(ru, V(sd * rng.uniform(0.1, 0.25), rng.uniform(-0.05, 0.1), -1.0), size, 0.05 * size / 0.15 + 0.012)
        up_row.append(ru + V(-sd * 0.05, 0, 0.03))
        yl = y + 0.1
        wl = head_w(yl, JAW) * 0.9
        rl = V(sd * wl, yl, M - 0.1 + head_w(yl, JAW, 2) * 0.5)
        sz2 = lerp(0.12, 0.22, front) * (1.55 if i % 3 == 0 else 1.0) * rng.uniform(0.85, 1.12)
        add_tooth(rl, V(sd * rng.uniform(0.1, 0.25), rng.uniform(-0.05, 0.1), 1.0), sz2, 0.05 * sz2 / 0.15 + 0.012, JAW_R)
        lo_row.append(JAW_R @ (rl + V(-sd * 0.05, 0, -0.03)))
        y += rng.uniform(0.15, 0.2)
        i += 1
    # the great fangs: the upper ones down outside the chin, the lower ones up outside the snout
    add_tooth(V(sd * 0.47, 19.92, M - 0.06), V(sd * 0.3, 0.12, -1.0), 0.62, 0.075)
    add_tooth(V(sd * 0.4, 19.7, M - 0.04), V(sd * 0.35, 0.15, 1.0), 0.6, 0.07, JAW_R)
    for row, gb, gc in ((up_row, gum, gcl), (lo_row, gum_lo, gcl_lo)):
        add_tube(gb, gc, row, [0.055] * len(row), 8, [(0.0, 0x3a0f1e), (1.0, 0x4a1426)], cap=False)
teeth_obj = mesh_obj("Teeth", teeth)
teeth_lo_obj = mesh_obj("TeethLo", teeth_lo)
gum_obj = mesh_obj("Gums", gum)
gum_lo_obj = mesh_obj("GumsLo", gum_lo)
for o_ in (teeth_obj, gum_obj, teeth_lo_obj, gum_lo_obj):
    for p_ in o_.data.polygons:
        p_.use_smooth = True

# ---- fins: a pair of spined pectoral fans low on the body (they break the water as it rises), and a small spined crest behind the skull ---------------------------------------
fins = bmesh.new()


def add_fan(bm, root, fwd, out, up, spines, length, spread):
    """a fan of spines with webbing between them, opening out from root"""
    tips = []
    for i in range(spines):
        t = i / (spines - 1)
        d = (out * math.cos((t - 0.5) * spread) + fwd * -math.sin((t - 0.2) * spread * 0.6)).normalized()
        L = length * (1.0 - 0.45 * t)
        tips.append(root + d * L + up * (0.15 * math.sin(t * math.pi)))
    r = bm.verts.new(root)
    tv = [bm.verts.new(p) for p in tips]
    mid = [bm.verts.new(root.lerp(p, 0.78) + up * 0.04 - (p - root).normalized().cross(up) * 0.0) for p in tips]
    for i in range(spines - 1):
        bm.faces.new((r, mid[i], mid[i + 1]))
        bm.faces.new((mid[i], tv[i], mid[i + 1]))
    for p in tips:
        add_cone(bm, root, p - root, (p - root).length * 1.06, 0.03, 4)


for sd in (-1, 1):
    w, ht, hb = body_dims(6.2)
    add_fan(fins, Vector((sd * w * 0.9, 6.2, -hb * 0.35)), Vector((0, 1, 0)), Vector((sd, -0.6, -0.35)).normalized(), Vector((0, 0, 1)), 6, 1.5, 1.3)
fins_obj = mesh_obj("Fins", fins)

# ---- materials -------------------------------------------------------------------------------------------------------------------------------------------------------------
def principled(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    return m, nt, nt.nodes["Principled BSDF"]


def skin_mat(name="Skin", vk=1.0, scales=1.0):
    """diamond scales (each outlined darker), dark spots down the flanks, a black-plum back to an ashen belly; vk: the scales' density along it"""
    m, nt, bs = principled(name)
    N, L = nt.nodes, nt.links
    uv = N.new("ShaderNodeUVMap")
    sep = N.new("ShaderNodeSeparateXYZ")
    L.new(uv.outputs[0], sep.inputs[0])
    # diamond grid: rotate (u * circumference-ish, v * length) by 45 degrees, take a brick pattern
    mp = N.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (3.6, 11.0 * vk, 1.0)
    mp.inputs["Rotation"].default_value = (0, 0, math.radians(45))
    L.new(uv.outputs[0], mp.inputs[0])
    br = N.new("ShaderNodeTexBrick")
    br.offset = 0.5
    br.inputs["Scale"].default_value = 6.0
    br.inputs["Mortar Size"].default_value = 0.035
    br.inputs["Mortar Smooth"].default_value = 0.6
    br.inputs["Brick Width"].default_value = 0.5
    br.inputs["Row Height"].default_value = 0.5
    br.inputs["Color1"].default_value = (1, 1, 1, 1)
    br.inputs["Color2"].default_value = (0.86, 0.86, 0.86, 1)
    mo = lerp(0.88, 0.3, scales)
    br.inputs["Mortar"].default_value = (mo, mo, mo, 1)
    L.new(mp.outputs[0], br.inputs["Vector"])
    # back to belly: u is 0.5 on top, 0 / 1 under the belly
    top = N.new("ShaderNodeMath")
    top.operation = "SUBTRACT"
    top.inputs[1].default_value = 0.5
    L.new(sep.outputs[0], top.inputs[0])
    ab = N.new("ShaderNodeMath")
    ab.operation = "ABSOLUTE"
    L.new(top.outputs[0], ab.inputs[0])          # 0 on top .. 0.5 under the belly
    ramp = N.new("ShaderNodeValToRGB")
    cr = ramp.color_ramp
    cr.elements[0].position = 0.0
    cr.elements[0].color = hexc(0x050407)
    cr.elements[1].position = 0.18
    cr.elements[1].color = hexc(0x0d0a12)
    e = cr.elements.new(0.32)
    e.color = hexc(0x1c1524)
    e = cr.elements.new(0.4)
    e.color = hexc(0x302838)
    e = cr.elements.new(0.46)
    e.color = hexc(0x5a5260)
    L.new(ab.outputs[0], ramp.inputs[0])
    # spots: dark round blotches on the back and flanks only
    vo = N.new("ShaderNodeTexVoronoi")
    vo.feature = "F1"
    vo.inputs["Scale"].default_value = 9.0
    vo.inputs["Randomness"].default_value = 0.9
    mp2 = N.new("ShaderNodeMapping")
    mp2.inputs["Scale"].default_value = (3.2, 16.0, 1.0)
    L.new(uv.outputs[0], mp2.inputs[0])
    L.new(mp2.outputs[0], vo.inputs["Vector"])
    spot = N.new("ShaderNodeMapRange")
    spot.inputs["From Min"].default_value = 0.16
    spot.inputs["From Max"].default_value = 0.22
    spot.inputs["To Min"].default_value = 0.35
    spot.inputs["To Max"].default_value = 1.0
    L.new(vo.outputs["Distance"], spot.inputs[0])
    keep = N.new("ShaderNodeMapRange")           # no spots under the belly
    keep.inputs["From Min"].default_value = 0.26
    keep.inputs["From Max"].default_value = 0.36
    keep.inputs["To Min"].default_value = 0.0
    keep.inputs["To Max"].default_value = 1.0
    L.new(ab.outputs[0], keep.inputs[0])
    sm = N.new("ShaderNodeMath")
    sm.operation = "MAXIMUM"
    L.new(spot.outputs[0], sm.inputs[0])
    L.new(keep.outputs[0], sm.inputs[1])
    m1 = N.new("ShaderNodeMix")
    m1.data_type = "RGBA"
    m1.blend_type = "MULTIPLY"
    m1.inputs["Factor"].default_value = 1.0
    L.new(ramp.outputs[0], m1.inputs[6])
    L.new(br.outputs["Color"], m1.inputs[7])
    m2 = N.new("ShaderNodeMix")
    m2.data_type = "RGBA"
    m2.blend_type = "MULTIPLY"
    m2.inputs["Factor"].default_value = 1.0
    L.new(m1.outputs[2], m2.inputs[6])
    gray = N.new("ShaderNodeCombineColor")
    L.new(sm.outputs[0], gray.inputs[0])
    L.new(sm.outputs[0], gray.inputs[1])
    L.new(sm.outputs[0], gray.inputs[2])
    L.new(gray.outputs[0], m2.inputs[7])
    ao_mul(nt, m2.outputs[2], bs.inputs["Base Color"], 0.4)
    bs.inputs["Roughness"].default_value = 0.42
    bs.inputs["Specular IOR Level"].default_value = 0.55
    bs.inputs["Coat Weight"].default_value = 0.1
    bs.inputs["Coat Tint"].default_value = hexc(0xb090e0)
    bump = N.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.5 * scales + 0.06
    L.new(br.outputs["Fac"], bump.inputs["Height"])
    L.new(bump.outputs[0], bs.inputs["Normal"])
    return m


def ao_mul(nt, col_socket, out_socket, dist=0.35):
    """crevices darker: the colour times ambient occlusion"""
    N, L = nt.nodes, nt.links
    ao = N.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = dist
    mx = N.new("ShaderNodeMix")
    mx.data_type = "RGBA"
    mx.blend_type = "MULTIPLY"
    mx.inputs["Factor"].default_value = 0.85
    L.new(col_socket, mx.inputs[6])
    L.new(ao.outputs["AO"], mx.inputs[7])
    L.new(mx.outputs[2], out_socket)


def attr_mat(name, rough, emit_k=0.0, coat=0.0):
    """colour from the mesh's Col attribute (horns, teeth, gums, lids, crystals)"""
    m, nt, bs = principled(name)
    N, L = nt.nodes, nt.links
    ca = N.new("ShaderNodeVertexColor")
    ca.layer_name = "Col"
    ao_mul(nt, ca.outputs["Color"], bs.inputs["Base Color"], 0.2)
    bs.inputs["Roughness"].default_value = rough
    bs.inputs["Coat Weight"].default_value = coat
    if emit_k > 0.0:
        L.new(ca.outputs["Color"], bs.inputs["Emission Color"])
        bs.inputs["Emission Strength"].default_value = emit_k
    return m


def eye_mat():
    """the iris drawn from EyeUV: a vertical slit, a hot sulphur-gold middle going to ember at the edge, a dark ring round it, a dark eyeball, wet"""
    m, nt, bs = principled("Eye")
    N, L = nt.nodes, nt.links
    uv = N.new("ShaderNodeUVMap")
    uv.uv_map = "EyeUV"
    sp = N.new("ShaderNodeSeparateXYZ")
    L.new(uv.outputs[0], sp.inputs[0])
    ln = N.new("ShaderNodeVectorMath")
    ln.operation = "LENGTH"
    L.new(uv.outputs[0], ln.inputs[0])
    ramp = N.new("ShaderNodeValToRGB")
    cr = ramp.color_ramp
    cr.elements[0].position = 0.0
    cr.elements[0].color = hexc(0xfff2a0)
    cr.elements[1].position = 0.74
    cr.elements[1].color = hexc(0x0c0606)
    for pos, c in ((0.3, 0xf2b81e), (0.55, 0xa8480a), (0.66, 0x3a0e04)):
        e = cr.elements.new(pos)
        e.color = hexc(c)
    L.new(ln.outputs["Value"], ramp.inputs[0])
    # streaks round the iris
    ang = N.new("ShaderNodeMath")
    ang.operation = "ARCTAN2"
    L.new(sp.outputs[1], ang.inputs[0])
    L.new(sp.outputs[0], ang.inputs[1])
    st = N.new("ShaderNodeMath")
    st.operation = "SINE"
    mul = N.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = 23.0
    L.new(ang.outputs[0], mul.inputs[0])
    L.new(mul.outputs[0], st.inputs[0])
    sk = N.new("ShaderNodeMapRange")
    sk.inputs["From Min"].default_value = -1.0
    sk.inputs["To Min"].default_value = 0.72
    sk.inputs["To Max"].default_value = 1.0
    L.new(st.outputs[0], sk.inputs[0])
    m1 = N.new("ShaderNodeMix")
    m1.data_type = "RGBA"
    m1.blend_type = "MULTIPLY"
    m1.inputs["Factor"].default_value = 1.0
    L.new(ramp.outputs[0], m1.inputs[6])
    comb = N.new("ShaderNodeCombineColor")
    for k in range(3):
        L.new(sk.outputs[0], comb.inputs[k])
    L.new(comb.outputs[0], m1.inputs[7])
    # the slit: |x| under a width that narrows to nothing at the top and bottom of the iris
    ax = N.new("ShaderNodeMath")
    ax.operation = "ABSOLUTE"
    L.new(sp.outputs[0], ax.inputs[0])
    yy = N.new("ShaderNodeMath")
    yy.operation = "MULTIPLY"
    L.new(sp.outputs[1], yy.inputs[0])
    L.new(sp.outputs[1], yy.inputs[1])
    w = N.new("ShaderNodeMapRange")              # y^2 0 -> 0.44 wide .. 0.5 -> 0
    w.inputs["From Min"].default_value = 0.0
    w.inputs["From Max"].default_value = 0.46
    w.inputs["To Min"].default_value = 0.13
    w.inputs["To Max"].default_value = 0.0
    L.new(yy.outputs[0], w.inputs[0])
    sl = N.new("ShaderNodeMath")
    sl.operation = "LESS_THAN"
    L.new(ax.outputs[0], sl.inputs[0])
    L.new(w.outputs[0], sl.inputs[1])
    m2 = N.new("ShaderNodeMix")
    m2.data_type = "RGBA"
    L.new(sl.outputs[0], m2.inputs["Factor"])
    L.new(m1.outputs[2], m2.inputs[6])
    m2.inputs[7].default_value = hexc(0x020102)
    L.new(m2.outputs[2], bs.inputs["Base Color"])
    L.new(m2.outputs[2], bs.inputs["Emission Color"])
    bs.inputs["Emission Strength"].default_value = 1.6
    bs.inputs["Roughness"].default_value = 0.04
    bs.inputs["Coat Weight"].default_value = 1.0
    bs.inputs["Coat Roughness"].default_value = 0.02
    return m


def flat_mat(name, col, rough=0.6, emit=None, strength=0.0, metal=0.0):
    m, nt, bs = principled(name)
    bs.inputs["Base Color"].default_value = hexc(col)
    bs.inputs["Roughness"].default_value = rough
    bs.inputs["Metallic"].default_value = metal
    if emit is not None:
        bs.inputs["Emission Color"].default_value = hexc(emit)
        bs.inputs["Emission Strength"].default_value = strength
    return m


def bone_mat():
    """the plates: old stained bone, darker toward their edges and in blotches"""
    m, nt, bs = principled("Bone")
    N, L = nt.nodes, nt.links
    lw = N.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.5
    nz = N.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 3.0
    mix = N.new("ShaderNodeMath")
    mix.operation = "MULTIPLY_ADD"
    L.new(lw.outputs["Facing"], mix.inputs[0])
    mix.inputs[1].default_value = 0.7
    L.new(nz.outputs["Fac"], mix.inputs[2])
    ramp = N.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.45
    ramp.color_ramp.elements[0].color = hexc(0x8a8490)
    ramp.color_ramp.elements[1].position = 1.0
    ramp.color_ramp.elements[1].color = hexc(0x1a171e)
    L.new(mix.outputs[0], ramp.inputs[0])
    ao_mul(nt, ramp.outputs[0], bs.inputs["Base Color"], 0.3)
    bs.inputs["Roughness"].default_value = 0.55
    return m


def crystal_mat():
    m, nt, bs = principled("Crystal")
    N, L = nt.nodes, nt.links
    ca = N.new("ShaderNodeVertexColor")
    ca.layer_name = "Col"
    L.new(ca.outputs["Color"], bs.inputs["Base Color"])
    L.new(ca.outputs["Color"], bs.inputs["Emission Color"])
    bs.inputs["Roughness"].default_value = 0.1
    bs.inputs["Coat Weight"].default_value = 0.8
    lw = N.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.4
    mr = N.new("ShaderNodeMapRange")
    mr.inputs["To Min"].default_value = 2.6
    mr.inputs["To Max"].default_value = 0.9
    L.new(lw.outputs["Facing"], mr.inputs[0])
    L.new(mr.outputs[0], bs.inputs["Emission Strength"])
    return m


SKIN = skin_mat()
HEADSKIN = skin_mat("HeadSkin", 1.0, 0.15)
BONE = bone_mat()
CRYS = crystal_mat()
HORNM = attr_mat("Horn", 0.45)
TOOTHM = attr_mat("Tooth", 0.3, coat=0.4)
GUM = attr_mat("Gum", 0.25, coat=0.6)
LID = attr_mat("Lid", 0.55, coat=0.0)
EYE = eye_mat()
FIN = flat_mat("Fin", 0x120c16, 0.35)
MOUTH = flat_mat("Mouth", 0x1c070e, 0.45)
for o, mt in ([(body, SKIN), (head, HEADSKIN), (jaw, HEADSKIN), (plates_obj, BONE), (head_plates, HORNM), (gill_obj, BONE), (crystals_obj, CRYS), (teeth_obj, TOOTHM),
               (teeth_lo_obj, TOOTHM), (gum_obj, GUM), (gum_lo_obj, GUM), (fins_obj, FIN)] + [(o_, BONE) for o_ in gill_flaps] + [(o_, HORNM) for o_ in gill_spines]
              + [(o_, EYE) for o_ in eye_objs] + [(o_, LID) for o_ in lid_objs]):
    o.data.materials.append(mt)
# the inside of the mouth: the palate and the floor of the jaw, dark and wet
for o, sign in ((head, -1.0), (jaw, 1.0)):
    o.data.materials.append(MOUTH)
    for p_ in o.data.polygons:
        if p_.normal.z * sign > 0.75 and abs(p_.center.x) < head_w(p_.center.y, HEAD) * 0.85 and p_.center.y > 16.5:
            p_.material_index = 1
for o in [plates_obj, gill_obj, crystals_obj, fins_obj] + gill_flaps:
    for p in o.data.polygons:
        p.use_smooth = True
    bv = o.modifiers.new("Bevel", "BEVEL")
    bv.width = 0.018 if o is crystals_obj else 0.03
    bv.segments = 2
    bv.limit_method = "ANGLE"
    bv.harden_normals = True
for o in (body, head, jaw):
    sub = o.modifiers.new("Sub", "SUBSURF")
    sub.levels = 1
    sub.render_levels = 2
for o in [head_plates, teeth_obj, gum_obj, teeth_lo_obj, gum_lo_obj] + gill_spines + lid_objs + eye_objs:
    sub = o.modifiers.new("Sub", "SUBSURF")
    sub.levels = 1
    sub.render_levels = 1

# the jaw hangs open a little for the pose
jaw_open = math.radians(16)
jaw.data.transform(Matrix.Translation(JAW_HINGE) @ Matrix.Rotation(-jaw_open, 4, 'X') @ Matrix.Translation(-JAW_HINGE))
PARTS = [body, head, jaw, plates_obj, head_plates, gill_obj, crystals_obj, teeth_obj, teeth_lo_obj, gum_obj, gum_lo_obj, fins_obj] + gill_flaps + gill_spines + eye_objs + lid_objs
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "crystalback_straight.blend"))
if "none" in sys.argv[sys.argv.index("--") + 2:] if "--" in sys.argv else False:
    print("BUILD DONE (straight only)")
    sys.exit(0)

# ---- the rearing pose: everything bent along one path (the tail under the water, the neck up, the head over and pointing down at you). Our own bend, not a Curve modifier:
# it keeps the back facing away from the bend (the modifier twisted it side-on)
PP = [(-6.5, -4.0), (-2.6, -2.4), (-0.3, 0.2), (0.4, 3.4), (1.4, 5.9), (2.9, 6.5), (4.0, 6.2)]      # (y, z)


def _cr(p0, p1, p2, p3, t):
    return tuple(0.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t ** 3) for a, b, c, d in zip(p0, p1, p2, p3))


SAMP = []
for i in range(len(PP) - 1):
    for k in range(60):
        SAMP.append(_cr(PP[max(0, i - 1)], PP[i], PP[i + 1], PP[min(len(PP) - 1, i + 2)], k / 60))
SAMP.append(PP[-1])
ACC = [0.0]
for a_, b_ in zip(SAMP, SAMP[1:]):
    ACC.append(ACC[-1] + math.dist(a_, b_))
SC = BODY_END / ACC[-1]
SAMP = [(y_ * SC, z_ * SC) for y_, z_ in SAMP]
ACC = [a_ * SC for a_ in ACC]


def path_at(s_):
    if s_ >= ACC[-1]:
        t = Vector((0, SAMP[-1][0] - SAMP[-2][0], SAMP[-1][1] - SAMP[-2][1])).normalized()
        return Vector((0, SAMP[-1][0], SAMP[-1][1])) + t * (s_ - ACC[-1]), t
    if s_ <= 0:
        t = Vector((0, SAMP[1][0] - SAMP[0][0], SAMP[1][1] - SAMP[0][1])).normalized()
        return Vector((0, SAMP[0][0], SAMP[0][1])) + t * s_, t
    lo, hi = 0, len(ACC) - 1
    while hi - lo > 1:
        m_ = (lo + hi) // 2
        if ACC[m_] <= s_:
            lo = m_
        else:
            hi = m_
    f = (s_ - ACC[lo]) / max(ACC[hi] - ACC[lo], 1e-6)
    p = Vector((0, lerp(SAMP[lo][0], SAMP[hi][0], f), lerp(SAMP[lo][1], SAMP[hi][1], f)))
    t = Vector((0, SAMP[hi][0] - SAMP[lo][0], SAMP[hi][1] - SAMP[lo][1])).normalized()
    return p, t


def bend(o):
    me = o.data
    X = Vector((1, 0, 0))
    for v in me.vertices:
        p, t = path_at(v.co.y)
        n = X.cross(t)
        v.co = p + X * v.co.x + n * v.co.z
    me.update()


for o in PARTS:
    bend(o)
SHOULDER, _ = path_at(14.5)

# ---- the look of the review: the swamp at night, black water, the moon behind and to one side, the crystals lighting the head -----------------------------------------------
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = 1280
scene.render.resolution_y = 1280
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "AgX - Punchy"
world = bpy.data.worlds.new("Night")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.02, 0.02, 0.035, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
scene.world = world
wm = bpy.data.materials.new("Water")
wm.use_nodes = True
wb = wm.node_tree.nodes["Principled BSDF"]
wb.inputs["Base Color"].default_value = (0.004, 0.006, 0.008, 1)
wb.inputs["Roughness"].default_value = 0.08
bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, 0))
water = bpy.context.active_object
water.data.materials.append(wm)
sun = bpy.data.lights.new("Moon", "SUN")
sun.energy = 3.2
sun.color = (0.6, 0.62, 0.9)
so = link(bpy.data.objects.new("Moon", sun))
so.rotation_euler = Euler((math.radians(55), 0, math.radians(150)))
rim = bpy.data.lights.new("Rim", "AREA")
rim.energy = 6000
rim.size = 8
rim.color = (0.55, 0.6, 1.0)
ro = link(bpy.data.objects.new("Rim", rim))
ro.location = (-6, 12, 12)
ro.rotation_euler = Euler((math.radians(-50), math.radians(-25), 0))
fill = bpy.data.lights.new("Fill", "AREA")
fill.energy = 1500
fill.size = 10
fill.color = (0.55, 0.5, 0.8)
fo = link(bpy.data.objects.new("Fill", fill))
fo.location = (10, -4, 6)
fo.rotation_euler = Euler((math.radians(70), 0, math.radians(110)))
glow = bpy.data.lights.new("CrystalGlow", "POINT")
glow.energy = 900
glow.color = (1.0, 0.3, 0.75)
glow.shadow_soft_size = 1.5
go = link(bpy.data.objects.new("CrystalGlow", glow))
go.location = SHOULDER + Vector((0, -1.8, 1.2))

cam_d = bpy.data.cameras.new("Cam")
cam_d.lens = 50
cam = link(bpy.data.objects.new("Cam", cam_d))
scene.camera = cam
target = SHOULDER + Vector((0, 0.6, -1.6))


def shoot(name, pos, look=None, lens=50):
    cam.location = pos
    d = (look or target) - Vector(pos)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    cam_d.lens = lens
    scene.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)


views = sys.argv[sys.argv.index("--") + 2:] if "--" in sys.argv else []
shoot("v_threequarter", (14.0, 15.0, 6.0))
if "all" in views:
    shoot("v_side", (19.0, 2.0, 4.5))
    shoot("v_front", (0.5, 20.0, 4.0))
    shoot("v_back", (-9.0, -12.0, 8.0))
    HP, HT = path_at(18.2)
    shoot("v_head", HP + Vector((3.4, 0.6, 1.2)), HP + Vector((0, -0.3, 0.1)), 45)
    shoot("v_head2", HP + Vector((2.2, 3.4, 0.4)), HP + Vector((0, -0.6, 0.0)), 45)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "crystalback_pose.blend"))
print("BUILD DONE")
