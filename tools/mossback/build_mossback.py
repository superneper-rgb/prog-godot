# Builds the swamp's MOSSBACK village creatures (assets/swamp/mossback_<kind>.gltf + .bin + _albedo.png): MOTHER, a colossal bog-toad asleep in the shallows who never wakes, and the
# tick-folk who live in the moss on her back (fist-sized, six legs, one huge wet eye, a little garden of moss on each back): matron, whiner_a, whiner_b, nymph.
# The Lampmoths' pipeline (tools/lampmoths/build_lampmoths.py) with the folk kit's clay (tools/folk/kit: sdf, mesher, paint, game; used, never edited): every piece is sculpted as
# signed-distance clay, painted per vertex, decimated, unwrapped and baked into one albedo map per kind, then cut back into rigid parts, each hung on a joint (an Empty whose
# js_name is "J_<joint>", which enemies/creature_model.gd and enemies/mossback_mother.gd read).
# Every shape is authored in real metres and meshed at a build scale (Scaled below): the ticks 4x up, Mother 20x down, so the kit's fixed sizes (occlusion steps, edge wear, bake
# rays) work on both as they do on a lampmoth; the baked model is scaled back to real metres before it is cut and exported. Mother also gets COL_walk: her walkable surface in the
# rest pose, a low triangle mesh of its own (the level adds it to World and moves it with her breath).
#   Headless only: "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup --python tools/mossback/build_mossback.py -- <kind|mother|ticks|all> [--clay]
# Working files (renders, sheets, the .blend) go to F:/prog-godot-cache/mossback/<kind>/.
# Blender space: metres, Z up, the figure faces -Y, its left is +X (the glTF exporter turns this into Godot's +Z forward, left +X).
import bpy, bmesh, sys, os, math, time, json
import numpy as np
from mathutils import Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "folk"))
from kit import mesher, look, sdf  # noqa: E402
from kit import paint as kpaint  # noqa: E402
from kit import game as kgame  # noqa: E402
from kit.sdf import Sphere, Ellipsoid, RoundCone, Torus, Union, Cut, Clip, Mirror, Inflate, Bump, Half, rot, v3, basis, noise3, loft  # noqa: E402

CACHE = "F:/prog-godot-cache/mossback"
ASSETS = os.path.abspath(os.path.join(HERE, "..", "..", "assets", "swamp"))
F = np.float32
smooth = kpaint.smooth


def unit(x):
    x = v3(x)
    return x / np.linalg.norm(x)


def hexc(h):
    return kpaint.srgb(int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def sym(P):
    Q = P.copy()
    Q[:, 0] = np.abs(Q[:, 0])
    return Q


class Scaled(sdf.Shape):
    """a shape authored in real metres, met at `s` build metres per metre (distances come back in build metres, so the mesher and the paint see an ordinary figure)"""
    def __init__(self, child, s):
        self.child = child
        self.s = F(s)
        lo, hi = child.bound()
        self.lo = (np.asarray(lo, F) * self.s).astype(F)
        self.hi = (np.asarray(hi, F) * self.s).astype(F)
        self.part = child.part

    def eval(self, P):
        d, pt = self.child.eval((P / self.s).astype(F))
        return (d * self.s).astype(F), pt

    def dist(self, P):
        return self.eval(P)[0]


def warts(P, cell, seed=0):
    """0..1: round warts, one in each `cell`-metre cell (its own size and place in it). Only the 2 x 2 x 2 nearest cells can reach a point (a wart is at most half a cell across)."""
    q = (P / cell).astype(F)
    i0 = np.floor(q).astype(np.int32)      # (32-bit on purpose: the mesher meets Mother's body at some 12 million points at once; the hash just wraps)
    side = np.where(q - i0 < 0.5, -1, 1).astype(np.int32)
    out = np.zeros(len(P), F)
    for bx in (0, 1):
        cx = i0[:, 0] + side[:, 0] * bx
        for by in (0, 1):
            cy = i0[:, 1] + side[:, 1] * by
            for bz in (0, 1):
                cz = i0[:, 2] + side[:, 2] * bz
                h1 = sdf._hash3(cx + seed * 131, cy, cz)
                h2 = sdf._hash3(cx + 17, cy + seed * 57 - 5, cz + 11)
                h3 = sdf._hash3(cx - 23, cy + 29, cz + seed * 91 - 7)
                h4 = sdf._hash3(cx + 41 + seed, cy + 3, cz + 59)
                dx = q[:, 0] - (cx + 0.2 + 0.6 * h1)
                dy = q[:, 1] - (cy + 0.2 + 0.6 * h2)
                dz = q[:, 2] - (cz + 0.2 + 0.6 * h3)
                r = 0.24 + 0.24 * h4
                s = np.clip(1.0 - (dx * dx + dy * dy + dz * dz) / (r * r), 0.0, 1.0)
                b = (s * s * (3.0 - 2.0 * s)) * (0.45 + 0.55 * h4)
                out = np.maximum(out, b.astype(F))
    return out


# ---- the kit's game steps, with the settings these two need -------------------------------------------------------------------------------------------------------------

def mesh_piece(shapes, name, h):
    """mesh one piece (several far-apart shapes are meshed one by one, so the grid stays small) and join them into one object"""
    obs = [mesher.build(s, "%s_%d" % (name, i), h=h) for i, s in enumerate(shapes)]
    if len(obs) == 1:
        obs[0].name = name
        return obs[0]
    bm = bmesh.new()
    for o in obs:
        bm.from_mesh(o.data)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for o in obs:
        m = o.data
        bpy.data.objects.remove(o, do_unlink=True)
        bpy.data.meshes.remove(m)
    me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool))
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def cull_hidden(ob, against, thr):
    """drop the vertices (and their faces) of a painted piece that lie deeper than thr inside `against` (another piece that never moves off it): no triangles or texture spent on them"""
    me = ob.data
    n = len(me.vertices)
    P = np.zeros(n * 3, F)
    me.vertices.foreach_get("co", P)
    d = against.eval(P.reshape(-1, 3))[0]
    kill = np.nonzero(d < -thr)[0]
    if len(kill) == 0:
        return 0
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.verts[int(i)] for i in kill], context="VERTS")
    bm.to_mesh(me)
    bm.free()
    return len(kill)


def make_low(highs, budget, name, nosym=()):
    """kgame.make_low, with the decimator's symmetry off for the lopsided pieces (Mother's ramp leg, the trees, a tick's garden)"""
    dg = bpy.context.evaluated_depsgraph_get()
    parts = []
    for i, (pn, ob) in enumerate(highs):
        cp = ob.copy()
        cp.data = ob.data.copy()
        bpy.context.scene.collection.objects.link(cp)
        mod = cp.modifiers.new("dec", "DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.ratio = min(1.0, budget[pn] / max(1, kgame._tris(cp.data)))
        mod.use_symmetry = pn not in nosym
        mod.symmetry_axis = "X"
        dg.update()
        me = bpy.data.meshes.new_from_object(cp.evaluated_get(dg))
        dm = cp.data
        bpy.data.objects.remove(cp)
        bpy.data.meshes.remove(dm)
        for a in list(me.color_attributes):
            me.color_attributes.remove(a)
        at = me.attributes.new("piece", "INT", "FACE")
        at.data.foreach_set("value", np.full(len(me.polygons), i, np.int32))
        parts.append(me)
    bm = bmesh.new()
    for me in parts:
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool))
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def bake_albedo(low, highs, pmat, path, size, ship, cage, ray):
    """the painted clay's colour baked onto the low model's UVs (the albedo only), under the folk kit's machine-wide bake lock (another builder may hold it: wait, never break it)"""
    kgame._lock()
    try:
        sc = bpy.context.scene
        try:
            kgame._gpu(sc)
            return _bake(low, highs, pmat, path, size, ship, cage, ray)
        except RuntimeError:
            sc.cycles.device = "CPU"
            return _bake(low, highs, pmat, path, size, ship, cage, ray)
    finally:
        kgame._unlock()


def _bake(low, highs, pmat, path, size, ship, cage, ray):
    m = bpy.data.materials.new("mb_bake")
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
    bpy.ops.object.bake(type="EMIT", use_selected_to_active=True, cage_extrusion=cage, max_ray_distance=ray, margin=12)
    kgame._rewire(pmat, "normal")
    if size > ship:
        img.scale(ship, ship)
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.materials.remove(m)
    return img


def game_mat(name, rough, img, glow=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes.get("Principled BSDF")
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = 0.0
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = img
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    if glow > 0.0:
        nt.links.new(t.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = glow
    return m


def make_joints(J):
    E = {}
    for nm, (p, par) in J.items():
        e = bpy.data.objects.new("J_" + nm, None)
        e.empty_display_size = 0.03
        e["js_name"] = "J_" + nm
        bpy.context.scene.collection.objects.link(e)
        if par:
            e.parent = E[par]
            e.location = tuple(v3(p) - v3(J[par][0]))
        else:
            e.location = tuple(v3(p))
        E[nm] = e
    bpy.context.view_layer.update()
    return E


def split_low(low, piece_names, E, mats, rule):
    """cut the baked low model back into rigid parts: rule(piece, face centre) -> (joint, material) for each face"""
    me = low.data
    nf = len(me.polygons)
    fp = np.zeros(nf, np.int32)
    me.attributes["piece"].data.foreach_get("value", fp)
    cen = np.zeros(nf * 3, F)
    me.polygons.foreach_get("center", cen)
    cen = cen.reshape(-1, 3)
    groups = {}
    for i in range(nf):
        groups.setdefault(rule(piece_names[fp[i]], cen[i]), []).append(i)
    out = []
    for (j, mt), faces in groups.items():
        keep = np.zeros(nf, bool)
        keep[faces] = True
        bm = bmesh.new()
        bm.from_mesh(me)
        bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if not keep[f.index]], context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        nm = bpy.data.meshes.new("mb_%s_%s" % (j, mt))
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


def import_settings(png, lossless):
    """the albedo's Godot import, written before Godot sees it. A tick's map is read by the rigid batch, which copies it into its own array: lossless, never VRAM. Mother's is an ordinary
    material's: VRAM compressed with mipmaps."""
    want = {"compress/mode": "0" if lossless else "2", "mipmaps/generate": "true", "detect_3d/compress_to": "0"}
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
        f.flush()
        os.fsync(f.fileno())


def export(objs, gl):
    os.makedirs(ASSETS, exist_ok=True)
    bpy.context.view_layer.update()
    for o in list(bpy.context.scene.objects):
        o.select_set(o in objs or o.name.startswith("J_"))
    bpy.ops.export_scene.gltf(filepath=gl, export_format="GLTF_SEPARATE", export_texture_dir="", use_selection=True, export_apply=True, export_yup=True, export_normals=True,
                              export_tangents=False, export_materials="EXPORT", export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_active_vertex_color_when_no_material=True, export_extras=True, export_cameras=False, export_lights=False, export_animations=False)
    with open(gl, encoding="utf-8") as f:
        js = json.load(f)
    js.setdefault("asset", {}).setdefault("extras", {})["built"] = time.strftime("%Y-%m-%d %H:%M:%S")      # (a rebuild that only changes the .bin must still change the .gltf)
    with open(gl, "w", encoding="utf-8") as f:
        json.dump(js, f, indent=1)
        f.flush()
        os.fsync(f.fileno())


def shoot(prefix, views, w, h):
    """render views [(name, camera, target, ortho or None, lens)] with the kit's look lights"""
    sc = bpy.context.scene
    look._engine(sc, True)
    sc.render.resolution_x = w
    sc.render.resolution_y = h
    paths = []
    for nm, loc, tgt, ortho, lens in views:
        cam = look._camera("cam_" + nm, loc, tgt, ortho=ortho, lens=lens)
        cam.data.clip_start = 0.004 if ortho is None and np.linalg.norm(v3(loc) - v3(tgt)) < 3.0 else 0.1
        cam.data.clip_end = 2000.0
        sc.camera = cam
        p = "%s_%s.png" % (prefix, nm)
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        paths.append(p)
    return paths


def surf_z(shape, x, y, top):
    """the height of a shape's top under (x, y), marched down from `top` (real metres)"""
    z = top
    for _ in range(400):
        d = float(shape.eval(np.array([[x, y, z]], F))[0][0])
        if d < 0.01:
            break
        z -= min(max(d * 0.7, 0.01), 0.5)      # (a union answers BIG outside its bounds: never trust a long step)
    return z


def grad(shape, p, e=0.02):
    p = v3(p)
    g = np.zeros(3, F)
    for i in range(3):
        dp = np.zeros(3, F)
        dp[i] = e
        g[i] = float(shape.eval(np.array([p + dp], F))[0][0]) - float(shape.eval(np.array([p - dp], F))[0][0])
    return unit(g)


def surf_ray(shape, o, d, far=60.0):
    """where a ray from o along d first meets a shape (real metres), or None"""
    o, d = v3(o), unit(d)
    t = 0.0
    for _ in range(600):
        p = o + d * t
        dd = float(shape.eval(np.array([p], F))[0][0])
        if dd < 0.01:
            return p
        t += min(max(dd * 0.7, 0.01), 0.5)
        if t > far:
            return None
    return None


# =========================================================================================================================================================================
# THE TICKS
# =========================================================================================================================================================================

TB, SCUT, HEAD, RIM, EYE, LID, MOUTH, PALP, LEG, MOSS, SPROUT, FLOWER, BUD = range(1, 14)
TBS = 4.0          # build metres per metre: a tick is sculpted at four times its size, a lampmoth's

# S: overall scale. wf / lf / hf: the body's width / length / height (how full it is). es: the eye against the head. lid: where the upper lid's edge crosses the eye's front at rest
# (degrees above straight ahead: high = wide awake, low = sulky). pupil: round or slit. iris / pup: their sizes (radians from the eye's front). legs: leg length. festoons: grooves round
# the back edge. crown: tiny flowers round the garden. garden: the moss patch's size. rim: light through the skin (the batch's wet rim, hex and %). pattern: the body's markings.
TICKS = {
    "matron": dict(S=1.3, wf=1.14, lf=1.08, hf=1.45, es=0.9, lid=34, pupil="round", iris=0.62, pup=0.22, legs=0.9, festoons=11, crown=8, garden=1.3, rim=("f4c8dc", 18), pattern="blotch",
                   pal=dict(body="8c5a70", belly="c49aa0", scut="4e2e40", orn="b0808c", head="5a3446", leg="3e2834", band="9a7480", palp="6a4452", mouth="2a1018",
                            moss="3f6e36", moss2="86b058", sprout="a8d070", bud="f0e090", iris="e09a2a", iris2="f8d880", sclera="ece0c4", lid="6a4052",
                            flowers=("f4d860", "f08cb8", "9cc8f8", "f8f4e4"))),
    "whiner_a": dict(S=1.0, wf=1.0, lf=1.0, hf=1.0, es=1.0, lid=58, pupil="round", iris=0.6, pup=0.27, legs=1.0, festoons=11, crown=0, garden=1.0, rim=("e0e8b8", 12), pattern="speckle",
                     pal=dict(body="7e865a", belly="b4b488", scut="5a3826", orn="d0bc8a", head="4a3424", leg="3a3020", band="8a7a50", palp="6a5038", mouth="261410",
                              moss="3c6a34", moss2="7aa64e", sprout="98c060", bud="e8f0a0", iris="c4dc3a", iris2="f0f8a0", sclera="ece4c8", lid="5a4430")),
    "whiner_b": dict(S=0.95, wf=0.9, lf=1.1, hf=0.94, es=1.04, lid=22, pupil="slit", iris=0.66, pup=0.0, legs=1.12, festoons=9, crown=0, garden=0.85, rim=("d0c8f8", 14), pattern="stripes",
                     pal=dict(body="5e5288", belly="9a90bc", scut="c08a3c", orn="f0c870", head="3a2c50", leg="2c2440", band="7a6aa0", palp="4a3c66", mouth="1e1028",
                              moss="36603a", moss2="6c9a52", sprout="90b868", bud="f8a0c0", iris="e04848", iris2="ffa070", sclera="e8dcd0", lid="4a3a64")),
    "nymph": dict(S=0.72, wf=1.02, lf=0.94, hf=0.92, es=1.42, lid=72, pupil="round", iris=0.7, pup=0.34, legs=0.86, festoons=0, crown=0, garden=0.6, rim=("fff0f4", 55), pattern="gut",
                  pal=dict(body="eadcd4", belly="f4ece4", scut="dcc4bc", orn="f0e0d8", head="d4bcb4", leg="d8c4bc", band="f0e4dc", palp="dcc0b8", mouth="8a5a60",
                           moss="6a9a5a", moss2="a8d080", sprout="c0e090", bud="f8f0b0", iris="9cd4f4", iris2="dcf4ff", sclera="f4f0ec", gut="a88ca0", lid="d8c0b8")),
}
# the left legs: angle in the ground plane (degrees from straight out, toward the front negative), their length against the middle one's
LEGS = ((-44.0, 0.92), (-4.0, 1.0), (40.0, 0.96))


class TL:
    """the landmarks of one tick, worked out from its spec (Blender space, real metres)"""
    def __init__(self, k, kind):
        self.k = k
        S = k["S"]
        self.S = S
        self.bz = 0.06 * S
        r = v3((0.115 * k["wf"], 0.135 * k["lf"], 0.075 * k["hf"])) * S
        self.body_r = r
        self.body_c = v3((0.0, 0.02 * S, self.bz + r[2]))
        self.top = float(self.body_c[2] + r[2])
        self.head_r = v3((0.066, 0.056, 0.058)) * S
        self.head_c = v3((0.0, self.body_c[1] - r[1] * 0.86, self.bz + 0.07 * S))
        es = k["es"]
        self.eye_r = 0.056 * S * es
        self.eye_c = self.head_c + v3((0.0, -0.032 * S, 0.012 * S + (es - 1.0) * 0.03 * S))
        self.mouth_base = v3((0.0, self.eye_c[1] + 0.1 * self.eye_r, self.eye_c[2] - self.eye_r * 0.92))
        self.mouth_tip = self.mouth_base + v3((0.0, -0.04 * S, -0.016 * S))
        self.palp_root = self.mouth_base + v3((0.022 * S, 0.004 * S, 0.004 * S))
        self.palp_tip = self.palp_root + v3((0.008 * S, -0.04 * S, -0.018 * S))
        self.legs = []
        for ang, lf in LEGS:
            a = math.radians(ang)
            dr = v3((math.cos(a), math.sin(a), 0.0))
            hip, n = self.body_pt(unit((math.cos(a), math.sin(a) * 0.8, -0.55)))
            hip = hip - n * 0.004 * S
            ln = 0.15 * S * lf * k["legs"]
            knee = hip + dr * ln * 0.36 + v3((0, 0, 0.088 * S))
            foot = hip + dr * ln
            foot[2] = 0.005 * S
            self.legs.append((hip, knee, foot, dr))
        self.flowers = []
        self.garden_c = self.body_pt(unit((0.0, 0.34, 1.0)))[0]

    def body_pt(self, d):
        d = unit(d)
        r = self.body_r
        t = 1.0 / np.sqrt(np.sum((d / r) ** 2))
        p = self.body_c + d * t
        n = unit((p - self.body_c) / (r * r))
        return p, n


def t_body(G, kind):
    """the swollen body: a full round sack with a hard shield on its front, fine stretched rings across it and the festoons' grooves round its back edge, flat underneath"""
    k = G.k
    S = G.S
    c, r = G.body_c, G.body_r
    core = Ellipsoid(c, r, part=TB)
    rear = Ellipsoid(c + v3((0, r[1] * 0.25, -r[2] * 0.12)), r * v3((1.03, 0.8, 0.86)), part=TB)
    scut = Ellipsoid(c + v3((0, -r[1] * 0.44, r[2] * 0.7)), (r[0] * 0.72, r[1] * 0.5, r[2] * 0.36), part=SCUT)
    body = Union([core, rear, scut], k=0.012 * S)
    body = Clip(body, [Half((0, 0, G.bz + 0.008 * S), (0, 0, -1))], k=0.012 * S)
    nf = k["festoons"]

    def detail(P):
        dy = P[:, 1] - c[1]
        rings = (1.0 - np.abs(np.sin(dy / (0.011 * S) * math.pi))) ** 6 * 0.35 * smooth(-0.6, 0.0, dy / r[1])
        out = rings
        if nf > 0:
            ang = np.arctan2(np.abs(P[:, 0]), dy)
            back = smooth(-0.1, 0.5, dy / r[1])
            band = np.exp(-((P[:, 2] - c[2] + 0.15 * r[2]) / (0.5 * r[2])) ** 2)
            out = out + (1.0 - np.abs(np.sin(ang * nf))) ** 8 * back * band
        return -out.astype(F)
    return Bump(Bump(body, detail, 0.003 * S), lambda P: noise3(sym(P), 0.012 * S), 0.0008 * S)


def t_moss(G, kind):
    """the little garden on its back: cushions of moss, a few sprouts with buds; the matron's ringed with tiny flowers"""
    k = G.k
    S = G.S
    g = k["garden"]
    rr = np.random.default_rng(7 + len(kind) * 5)
    kids = []
    for i in range(10):
        a = rr.uniform(0, 2 * math.pi)
        rad = math.sqrt(rr.uniform(0, 1)) * 0.42 * g
        p, n = G.body_pt(unit((math.cos(a) * rad, 0.34 + math.sin(a) * rad * 1.1, 1.0)))
        rl = 0.027 * S * g * rr.uniform(0.75, 1.2)
        kids.append(Ellipsoid(p + n * rl * 0.05, (rl, rl * 1.1, rl * 0.55), R=basis(n, (0, 1, 0)), part=MOSS))
    moss = Bump(Union(kids, k=0.008 * S), lambda P: noise3(P, 0.004 * S) * 0.6 + noise3(P, 0.0018 * S) * 0.4, 0.0022 * S)
    parts = [moss]
    for i in range(4 if kind != "nymph" else 2):
        a = rr.uniform(0, 2 * math.pi)
        rad = rr.uniform(0.05, 0.22) * g
        p, n = G.body_pt(unit((math.cos(a) * rad, 0.34 + math.sin(a) * rad, 1.0)))
        L = rr.uniform(0.028, 0.05) * S
        tip = p + unit(n * 0.8 + v3(rr.normal(0, 0.25, 3))) * L
        parts.append(RoundCone(p, tip, 0.0034 * S, 0.0026 * S, part=SPROUT))
        parts.append(Sphere(tip, 0.0062 * S, part=BUD))
    for i in range(k["crown"]):
        ph = 2 * math.pi * (i + 0.5) / k["crown"]
        p, n = G.body_pt(unit((math.cos(ph) * 0.5 * g, 0.34 + math.sin(ph) * 0.44 * g, 1.0)))
        fc = p + unit(n + v3((math.cos(ph) * 0.4, math.sin(ph) * 0.4, 0))) * 0.022 * S
        parts.append(RoundCone(p, fc, 0.0028 * S, 0.0024 * S, part=SPROUT))
        parts.append(Sphere(fc, 0.0055 * S, part=BUD))
        G.flowers.append(fc)
        B = basis(n, (math.cos(ph), math.sin(ph), 0.0))
        for q in range(5):
            pa = 2 * math.pi * q / 5 + ph
            out = B @ v3((math.cos(pa), math.sin(pa), 0.0))
            parts.append(Ellipsoid(fc + out * 0.0085 * S, (0.0062 * S, 0.0045 * S, 0.0022 * S), R=basis(n, out), part=FLOWER))
    return Union(parts, k=0.0025 * S)


def t_head(G, kind):
    """the capitulum: a small hard head at the front, widening into the body, holding the eye in a deep socket"""
    S = G.S
    hc, hr = G.head_c, G.head_r
    cap = Ellipsoid(hc, hr, part=HEAD)
    base = Ellipsoid(hc + v3((0, 0.022 * S, -0.008 * S)), hr * v3((1.18, 0.8, 0.84)), part=HEAD)
    sock = Clip(Sphere(G.eye_c, G.eye_r * 1.13, part=RIM), [Half(G.eye_c + v3((0, -1, 0)) * G.eye_r * 0.12, (0, -1, 0))], k=0.004 * S)
    head = Union([cap, base, sock], k=0.01 * S)
    return Bump(head, lambda P: noise3(sym(P), 0.006 * S), 0.0008 * S)


def t_eye(G, kind):
    return Sphere(G.eye_c, G.eye_r, part=EYE)


def lid_axis(G):
    """the upper lid's axis at rest: up and back, so its edge crosses the eye's front at the kind's lid angle"""
    phi = math.radians(G.k["lid"] + 100.0)
    return v3((0.0, -math.cos(phi), math.sin(phi)))


def t_lid(G, kind):
    """the upper lid: a thin cap over the eye's top and back (most of it hidden in the head), a soft roll at its edge; it swings down over the eye to blink"""
    S = G.S
    r = G.eye_r
    a = lid_axis(G)
    shell = Cut(Sphere(G.eye_c, r * 1.11), [Sphere(G.eye_c, r * 1.03)])
    rc = G.eye_c - a * (r * 1.07 * 0.17)
    cap = Union([Clip(shell, [Half(rc, -a)], k=0.0015 * S)], part=LID)
    lip = Torus(rc, r * 1.07 * 0.985, r * 0.07, Rm=basis(a, (1, 0, 0)), part=LID)
    return Union([cap, lip], k=0.003 * S)


def t_jaw(G, kind):
    """the mouthparts under the eye: a barbed spike and two sheaths over it"""
    S = G.S
    b, tip = G.mouth_base, G.mouth_tip
    ax = unit(tip - b)
    hyp = Bump(RoundCone(b, tip, 0.011 * S, 0.0055 * S, part=MOUTH), lambda P: np.abs(np.sin(((P - b) @ ax) / (0.004 * S) * math.pi)), 0.0012 * S)
    chel = Mirror(RoundCone(b + v3((0.009, 0.002, 0.006)) * S, tip + v3((0.008, 0.008, 0.008)) * S, 0.0075 * S, 0.005 * S, part=MOUTH))
    return Union([hyp, chel], k=0.003 * S)


def t_palps(G, kind):
    S = G.S
    club = Union([RoundCone(G.palp_root, G.palp_tip, 0.006 * S, 0.0095 * S, part=PALP), Sphere(G.palp_tip, 0.0098 * S, part=PALP)], k=0.003 * S)
    return Mirror(club)


def t_thighs(G, kind):
    S = G.S
    kids = []
    for hip, knee, foot, dr in G.legs:
        kids += [Sphere(hip, 0.016 * S, part=LEG), RoundCone(hip, knee, 0.0115 * S, 0.0095 * S, part=LEG), Sphere(knee, 0.0112 * S, part=LEG)]
    return Mirror(Union(kids, k=0.004 * S))


def t_shins(G, kind):
    S = G.S
    kids = []
    for hip, knee, foot, dr in G.legs:
        ank = foot + v3((0, 0, 0.006 * S))
        kids += [RoundCone(knee, ank, 0.0092 * S, 0.005 * S, part=LEG), RoundCone(ank, foot + dr * 0.013 * S + v3((0, 0, -0.003 * S)), 0.0042 * S, 0.0018 * S, part=LEG)]
    return Mirror(Union(kids, k=0.003 * S))


# name, shape builder, voxel (build metres), game material, texture density
T_PIECES = [
    ("body", t_body, 0.0042, "body", 1.0),
    ("moss", t_moss, 0.0022, "moss", 0.9),
    ("head", t_head, 0.0028, "body", 1.1),
    ("eye", t_eye, 0.0028, "eye", 1.4),
    ("lid", t_lid, 0.0022, "body", 1.0),
    ("jaw", t_jaw, 0.0016, "body", 0.8),
    ("palps", t_palps, 0.0016, "body", 0.8),
    ("thighs", t_thighs, 0.0022, "body", 0.7),
    ("shins", t_shins, 0.002, "body", 0.6),
]
T_BUDGET = {"body": 1700, "moss": 1000, "head": 700, "eye": 420, "lid": 300, "jaw": 180, "palps": 160, "thighs": 480, "shins": 420}


def t_painter(G, kind):
    k = G.k
    pal = {nm: hexc(h) for nm, h in k["pal"].items() if nm != "flowers"}
    flw = [hexc(h) for h in k["pal"].get("flowers", ())]
    S = G.S

    def paint(c):
        P = c.P / TBS
        N = c.N
        pt = c.part
        n = len(P)
        col = np.tile(pal["body"], (n, 1))
        rough = np.full(n, 0.6, F)
        Pa = sym(P)
        # the body: paler underneath, the shield darker and hard, the kind's markings
        m = pt == TB
        under = smooth(0.25, -0.55, N[:, 2])
        col[m] = col[m] * (1.0 - under[m, None]) + pal["belly"] * under[m, None]
        pat = k["pattern"]
        if pat == "blotch":
            b = smooth(0.15, 0.45, noise3(Pa, 0.03 * S))
            col[m] *= (1.0 - 0.28 * b[m])[:, None]
            v = 1.0 - np.abs(noise3(Pa + 2.0, 0.045 * S))
            col[m] = np.where((v[m] > 0.93)[:, None], col[m] * 0.6 + pal["orn"] * 0.4, col[m])
        elif pat == "speckle":
            sp = noise3(P, 0.006 * S) > 0.5
            col[m & sp] = col[m & sp] * 0.45 + hexc("2e2e1c") * 0.55
        elif pat == "stripes":
            st = smooth(0.55, 0.8, np.cos(Pa[:, 0] / (0.045 * S) * math.pi) * 0.5 + 0.5) * smooth(-0.1, 0.4, N[:, 2])
            col[m] = col[m] * (1.0 - 0.55 * st[m, None]) + pal["orn"] * 0.55 * st[m, None]
        elif pat == "gut":      # the nymph: see-through, its insides a soft dark shape under the skin
            q = (P - G.body_c - v3((0, 0.01 * S, 0.01 * S))) / (G.body_r * v3((0.62, 0.7, 0.8)))
            gut = smooth(1.15, 0.55, np.linalg.norm(q, axis=1) + 0.25 * noise3(P, 0.02 * S))
            col[m] = col[m] * (1.0 - 0.55 * gut[m, None]) + pal["gut"] * 0.55 * gut[m, None]
        m = pt == SCUT
        col[m] = pal["scut"]
        if pat in ("speckle", "blotch"):
            orn = noise3(Pa + 5.0, 0.012 * S) > 0.35
            col[m & orn] = col[m & orn] * 0.4 + pal["orn"] * 0.6
        rough[m] = 0.35
        for part, key in ((HEAD, "head"), (RIM, "head"), (LID, "lid"), (MOUTH, "palp"), (PALP, "palp"), (LEG, "leg"), (MOSS, "moss"), (SPROUT, "sprout"), (BUD, "bud")):
            col[pt == part] = pal[key]
        m = pt == RIM
        col[m] *= 0.8
        # the lid: a lighter roll at its edge
        m = pt == LID
        if m.any():
            a = lid_axis(G)
            e = (P[m] - G.eye_c) @ a / (G.eye_r * 1.07)
            edge = smooth(0.1, -0.15, e)
            col[m] = col[m] * (1.0 - 0.35 * edge[:, None]) + np.minimum(1.0, pal["lid"] * 1.5 + 0.05) * 0.35 * edge[:, None]
        # the mouthparts: the spike pale at its tip, the sheaths dark
        m = pt == MOUTH
        if m.any():
            t = np.clip(((P[m] - G.mouth_base) @ unit(G.mouth_tip - G.mouth_base)) / (0.04 * S), 0.0, 1.0)
            col[m] = pal["mouth"] * (1.0 - t[:, None]) + pal["palp"] * 1.3 * t[:, None]
        # the legs: banded, the joints dark
        m = pt == LEG
        if m.any():
            s = np.min(np.stack([np.linalg.norm(sym(P[m]) - hip, axis=1) for hip, _, _, _ in G.legs], 1), 1)
            band = smooth(0.2, 0.6, np.sin(s / (0.017 * S) * math.pi))
            col[m] = col[m] * (1.0 - 0.6 * band[:, None]) + pal["band"] * 0.6 * band[:, None]
        # the moss: lighter on top and at the tips
        m = pt == MOSS
        if m.any():
            v = smooth(-0.3, 0.6, noise3(P[m], 0.008 * S)) * 0.5 + np.clip(c.wear[m], 0, 1) * 0.5
            col[m] = pal["moss"] * (1.0 - v[:, None]) + pal["moss2"] * v[:, None]
            rough[m] = 0.9
        m = pt == FLOWER
        if m.any() and G.flowers:
            fi = np.argmin(np.stack([np.linalg.norm(P[m] - f, axis=1) for f in G.flowers], 1), 1)
            col[m] = np.array([flw[i % len(flw)] for i in fi], F)
        # the eye: in its own frame (it looks down -y): a big iris, the pupil, a dark ring round the iris, the white only at the edges
        m = pt == EYE
        if m.any():
            q = P[m] - G.eye_c
            u = q / np.linalg.norm(q, axis=1, keepdims=True)
            th = np.arccos(np.clip(-u[:, 1], -1.0, 1.0))
            ph = np.arctan2(u[:, 2], u[:, 0])
            ir = k["iris"]
            ce = np.tile(pal["sclera"], (int(m.sum()), 1))
            ce *= (0.55 + 0.45 * smooth(2.2, 1.0, th))[:, None]
            t = np.clip(th / ir, 0.0, 1.0)
            ic = pal["iris2"] * (1.0 - t[:, None]) + pal["iris"] * t[:, None]
            ic *= (0.82 + 0.18 * np.sin(ph * 26.0 + np.sin(ph * 7.0) * 1.5))[:, None]
            ic *= (1.0 - 0.45 * smooth(0.7, 1.0, t))[:, None]
            inside = th < ir
            ce[inside] = ic[inside]
            col[m] = ce
            rough[m] = 0.06
            # ink (crisp per pixel): the pupil filled, the ring round the iris
            arc = G.eye_r * TBS
            if k["pupil"] == "slit":
                ax = np.abs(np.arcsin(np.clip(u[:, 0], -1, 1)))
                az = np.abs(np.arcsin(np.clip(u[:, 2], -1, 1)))
                dpup = np.maximum(ax - 0.07 * (1.0 - (az / 0.55) ** 2).clip(0.15, 1.0), az - 0.55)
            else:
                dpup = th - k["pup"]
            mm = np.zeros(n, bool)
            mm[np.nonzero(m)[0]] = (u[:, 1] < 0.2)
            dist = np.full(n, 1.0, F)
            dist[m] = dpup * arc
            c.draw(mm, dist, 0.0, 1.0)
            dist2 = np.full(n, 1.0, F)
            dist2[m] = np.abs(th - ir) * arc
            c.draw(mm, dist2, 0.006 * arc, 0.75)
        col *= (0.45 + 0.55 * c.ao)[:, None]
        col *= (1.0 - 0.35 * c.cavity)[:, None]
        tip = np.clip(c.wear * 1.2, 0.0, 1.0) * (pt != EYE)
        col = col * (1.0 - 0.25 * tip[:, None]) + np.minimum(1.0, col * 1.25 + 0.04) * 0.25 * tip[:, None]
        c.col = np.clip(col, 0.0, 1.0).astype(F)
        c.rough = rough
        c.bump[:] = 0.0
    return paint


def t_joints(G):
    """the rig: name -> (position, parent). Shared by every kind (only the positions differ)."""
    S = G.S
    J = {}
    J["pelvis"] = (v3((0, G.body_c[1], G.bz)), None)
    J["body"] = (G.body_c.copy(), "pelvis")
    J["head"] = (G.head_c + v3((0, 0.03 * S, -0.01 * S)), "pelvis")
    J["eye"] = (G.eye_c.copy(), "head")
    J["lid"] = (G.eye_c.copy(), "head")
    J["jaw"] = (G.mouth_base.copy(), "head")
    J["mouth"] = (G.mouth_tip.copy(), "head")
    for s, t in ((1.0, "L"), (-1.0, "R")):
        m = v3((s, 1, 1))
        J["palp" + t] = (G.palp_root * m, "head")
        for i, (hip, knee, foot, dr) in enumerate(G.legs):
            J["leg%s%d" % (t, i + 1)] = (hip * m, "pelvis")
            J["knee%s%d" % (t, i + 1)] = (knee * m, "leg%s%d" % (t, i + 1))
    return J


def t_rule(G):
    mats = {"moss": "moss", "eye": "eye"}
    fixed = {"body": "body", "moss": "body", "head": "head", "eye": "eye", "lid": "lid", "jaw": "jaw"}

    def rule(pn, cen):
        side = "L" if cen[0] >= 0 else "R"
        q = v3((abs(cen[0]), cen[1], cen[2]))
        if pn == "palps":
            return ("palp" + side, "body")
        if pn in ("thighs", "shins"):
            mids = [(hip + knee) * 0.5 if pn == "thighs" else (knee + foot) * 0.5 for hip, knee, foot, _ in G.legs]
            i = int(np.argmin([np.linalg.norm((q - mm)[:2]) for mm in mids]))
            return (("leg" if pn == "thighs" else "knee") + side + str(i + 1), "body")
        return (fixed[pn], mats.get(pn, "body"))
    return rule


def tick_views(G, s=1.0):
    t = G.top * s
    o = 0.44 * G.S * s
    zc = t * 0.5
    return [("front", (0, -3.0 * s, zc), (0, 0, zc), o, 50.0), ("q3", (-1.6 * s, -2.4 * s, zc + 1.0 * s), (0, -0.02 * s, zc), o, 50.0),
            ("side", (3.0 * s, 0, zc), (0, 0, zc), o, 50.0), ("back", (0.6 * s, 3.0 * s, zc + 1.2 * s), (0, 0, zc), o, 50.0),
            ("top", (0, -0.25 * s, 3.0 * s), (0, 0, 0), o, 50.0),
            ("face", (-0.16 * G.S * s, -0.62 * G.S * s, (G.eye_c[2] + 0.05 * G.S) * s), (0, (G.eye_c[1] + 0.02) * s, G.eye_c[2] * s), None, 60.0)]


def build_tick(kind, clay):
    t0 = time.time()
    look.reset()
    G = TL(TICKS[kind], kind)
    out = os.path.join(CACHE, kind)
    os.makedirs(out, exist_ok=True)
    pmat = kpaint.material("M_mb_paint_" + kind)
    pieces = [(nm, Scaled(fn(G, kind), TBS), h, mt, dens) for nm, fn, h, mt, dens in T_PIECES]
    world = Union([p[1] for p in pieces])
    painter = t_painter(G, kind)
    highs = []
    for nm, shape, h, _, _ in pieces:
        t = time.time()
        ob = mesh_piece([shape], "%s_%s" % (kind, nm), h)
        kpaint.paint(ob, shape, world, painter, pmat)
        highs.append(ob)
        print("PIECE %s %s: %d faces, %.1f s" % (kind, nm, len(ob.data.polygons), time.time() - t), flush=True)
    cull_hidden(highs[1], pieces[0][1], 0.004)      # (the garden's undersides, in the body)
    if clay:
        paths = shoot(os.path.join(out, "clay"), tick_views(G, TBS), 700, 620)
        look.sheet(paths, os.path.join(out, "sheet_clay.png"), h=620)
        print("SHEET", os.path.join(out, "sheet_clay.png"), "%.1f s" % (time.time() - t0), flush=True)
        return
    names = [p[0] for p in pieces]
    low = make_low(list(zip(names, highs)), T_BUDGET, "mb_low_" + kind, nosym=("moss",))
    kgame.unwrap(low, names, {p[0]: p[4] for p in pieces})
    png = os.path.join(ASSETS, "mossback_%s_albedo.png" % kind)
    import_settings(png, True)
    img = bake_albedo(low, highs, pmat, png, 2048, 1024, 0.006, 0.025)
    tris = kgame._tris(low.data)
    print("GAME %s low %d tris, baked, %.1f s" % (kind, tris, time.time() - t0), flush=True)
    low.data.transform(Matrix.Scale(1.0 / TBS, 4))
    for h in highs:
        bpy.data.objects.remove(h, do_unlink=True)
    rim, pct = TICKS[kind]["rim"]
    mats = {"body": game_mat("wet_%s_%d_0_0" % (rim, pct), 0.55, img), "eye": game_mat("wet_%s_30_0_0" % rim, 0.06, img), "moss": game_mat("moss_0_0", 0.9, img)}
    J = t_joints(G)
    E = make_joints(J)
    parts = split_low(low, names, E, mats, t_rule(G))
    bpy.data.objects.remove(low, do_unlink=True)
    gl = os.path.join(ASSETS, "mossback_%s.gltf" % kind)
    export(parts, gl)
    import_settings(png, True)
    info = {"kind": kind, "tris": tris, "parts": len(parts), "joints": len(J), "top": round(G.top, 4), "eye_top": round(float(G.eye_c[2] + G.eye_r), 4),
            "length": round(float(G.body_c[1] + G.body_r[1] * 1.05 - (G.eye_c[1] - G.eye_r)), 4), "mouth": [round(float(x), 4) for x in G.mouth_tip]}
    print("EXPORT", gl, json.dumps(info), flush=True)
    paths = shoot(os.path.join(out, "game"), tick_views(G), 700, 620)
    look.sheet(paths, os.path.join(out, "sheet_game.png"), h=620)
    print("SHEET", os.path.join(out, "sheet_game.png"), "%.1f s" % (time.time() - t0), flush=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "mossback_%s.blend" % kind))


# =========================================================================================================================================================================
# MOTHER
# =========================================================================================================================================================================

SKIN, MMOSS, BARK, GLOW, STEM, THROAT, MLID, TONGUE, FERN, BEARD = range(1, 11)
MBS = 0.05         # build metres per metre: she is sculpted at a twentieth of her size, about a lampmoth's
MZ0 = 1.6          # authored with the waterline at z = 0 and her belly flat at -1.6; the export puts the belly at the origin (the level stands her on the pool's floor)
M_HC = v3((0.0, -9.6, 3.1))
M_HR = v3((7.0, 5.4, 2.5))
M_MZ = 2.25                                                     # the lip line's height in the middle
M_RM = 40.0                                                     # its curve across the face: the corners rise, a sleeping smile
M_BULGE = v3((4.0, -10.2, 4.5))                                 # the left eye's bulge, shut
M_BULGER = v3((2.12, 2.24, 1.55))
M_CAV = (v3((0.0, -9.3, M_MZ + 0.05)), v3((5.4, 4.6, 0.72)))    # the roof of the mouth
M_CAV2 = (v3((0.0, -9.0, M_MZ - 0.15)), v3((5.2, 4.3, 0.78)))   # its floor
M_SLIT_N = unit((0.0, 0.16, 1.0))                               # the shut eye's slit: the plane the upper lid ends on
M_SLIT_C = M_BULGE + v3((0.0, 0.0, -0.12))
M_NOSTRIL = v3((1.25, -14.9, 3.75))
M_SAC = (v3((0.0, -11.0, 0.35)), v3((5.8, 4.6, 1.95)))


def m_core():
    """her mass, smooth: a squat body spread on the water, the back flattened into a broad plateau (the village), a hump behind it, shoulder blades, a thick neck, folded haunches"""
    main = Clip(Ellipsoid((0, 2.0, 1.8), (9.5, 12.0, 7.0)), [Half((0, 0, 8.1), (0, 0, 1))], k=2.0)
    belly = Ellipsoid((0, 2.0, 0.3), (10.8, 12.8, 3.6))
    hump = Ellipsoid((0, 9.0, 6.3), (6.2, 5.8, 3.3))
    blades = Mirror(Ellipsoid((6.0, -4.8, 4.8), (3.6, 4.8, 2.9)))
    neck = Ellipsoid((0, -6.2, 3.7), (6.8, 4.2, 3.0))
    thigh = Ellipsoid((8.8, 8.6, 2.6), (3.8, 6.2, 3.6), R=rot(rz=-14))
    shin = Ellipsoid((10.8, 3.4, 0.5), (2.4, 5.4, 1.7), R=rot(rz=10))
    foot = Ellipsoid((11.6, -1.6, -0.4), (2.2, 3.2, 0.9), R=rot(rz=20))
    toes = [RoundCone((11.6, -1.6, -0.3), (11.6 + 3.2 * math.sin(math.radians(a)), -1.6 - 3.2 * math.cos(math.radians(a)), -0.25), 0.6, 0.45) for a in (-10, 20, 48)]
    legs = Mirror(Union([thigh, shin, foot] + toes, k=1.0))
    body = Union([main, belly, hump, blades, neck, legs], k=1.8, part=SKIN)
    return Clip(body, [Half((0, 0, -1.6), (0, 0, -1))], k=0.3)


def m_roll(P):
    return noise3(P, 3.6) * 0.6


def m_body():
    """her skin: big warts over the back and flanks (smaller on the haunches, none in the wet at the waterline), the back rolling gently, folds where the neck meets the head"""
    def skin(P):
        z = P[:, 2]
        up = smooth(-0.4, 2.6, z)
        w = warts(P, 1.6, 1) + warts(P, 0.8, 2) * 0.45
        fold = (1.0 - np.abs(np.sin((P[:, 1] + 0.9 * noise3(P, 1.6)) * math.pi / 1.5))) ** 5 * (0.5 + 0.5 * smooth(-0.3, 0.4, noise3(P + 5.0, 2.5))) * smooth(-3.6, -5.4, P[:, 1]) * smooth(-9.8, -7.6, P[:, 1]) * smooth(1.5, 3.5, z)
        return (w * up - 0.9 * fold).astype(F)
    return Bump(Bump(m_core(), m_roll, 0.36), skin, 0.34)


def m_moss_region():
    top = Bump(Half((0, 0, 4.9), (0, 0, -1)), lambda P: noise3(P, 2.4) * 0.75 + noise3(P + 7.0, 0.9) * 0.25, 1.5)
    front = Bump(Half((0, -5.6, 0), (0, -1, 0)), lambda P: noise3(P + 3.0, 1.8), 1.2)
    return [top, front]


def m_moss():
    """the moss blanket over her back and hump, ragged at its edges, dripping down the flanks; her biggest warts poke through it"""
    cap = Bump(Bump(Inflate(m_core(), 0.3, part=MMOSS), m_roll, 0.36), lambda P: noise3(P, 1.5) * 0.6 + noise3(P + 2.0, 0.5) * 0.4, 0.15)
    return Clip(cap, m_moss_region(), k=0.3)


CUSHIONS = [(-5.2, -1.5, 1.2), (5.6, 1.5, 1.1), (-5.6, 4.0, 1.3), (5.2, 6.5, 1.0), (-1.5, 8.0, 1.5), (2.5, 9.0, 1.0), (-2.4, 12.0, 1.4), (6.2, 10.0, 1.2), (-7.0, 8.5, 1.0), (0.8, 14.0, 1.1)]
# trees: base (x, y) on her back, trunk [(dx, dy, dz, r)] from the base, branches, roots (angle in degrees, length scale), the points moss beards hang from
TREES = [
    dict(base=(2.6, 10.4), size=1.0,
         trunk=[(0, 0, -0.8, 1.15), (0.15, 0.3, 1.0, 0.95), (0.6, 1.0, 3.2, 0.78), (1.5, 1.8, 5.4, 0.62), (2.9, 2.1, 7.0, 0.48), (4.2, 1.7, 8.0, 0.34), (5.0, 1.2, 8.4, 0.2)],
         branches=[[(0.6, 1.0, 3.4, 0.42), (-1.1, 2.3, 4.8, 0.3), (-2.5, 3.2, 6.3, 0.2), (-3.2, 3.4, 7.2, 0.12)],
                   [(1.5, 1.8, 5.5, 0.34), (3.4, 3.8, 6.4, 0.24), (4.8, 5.0, 6.6, 0.14)],
                   [(2.9, 2.1, 7.1, 0.28), (2.3, 0.4, 8.6, 0.18), (2.0, -0.6, 9.3, 0.11)],
                   [(-1.1, 2.3, 4.9, 0.2), (-1.6, 0.8, 5.8, 0.13)]],
         roots=[(200, 1.0), (250, 1.1), (300, 0.9), (30, 1.0), (110, 0.8)],
         beards=[(-2.5, 3.2, 6.3), (3.4, 3.8, 6.4), (4.2, 1.7, 8.0), (2.3, 0.4, 8.6), (-1.6, 0.8, 5.8)]),
    dict(base=(-3.8, 9.0), size=0.8,
         trunk=[(0, 0, -0.6, 0.8), (-0.3, 0.3, 1.4, 0.64), (-1.4, 1.1, 3.0, 0.5), (-1.7, 2.5, 4.4, 0.38), (-1.0, 3.7, 5.4, 0.27), (-0.2, 4.1, 6.0, 0.16)],
         branches=[[(-1.4, 1.1, 3.2, 0.26), (-3.4, 0.4, 4.2, 0.18), (-4.9, 0.0, 4.4, 0.11)], [(-1.7, 2.5, 4.5, 0.2), (-3.0, 3.6, 5.2, 0.13)]],
         roots=[(170, 0.8), (230, 0.8), (20, 0.7), (80, 0.7)],
         beards=[(-3.4, 0.4, 4.2), (-4.9, 0.0, 4.4), (-3.0, 3.6, 5.2)]),
    dict(base=(-7.0, 0.6), size=0.65,
         trunk=[(0, 0, -0.5, 0.62), (-0.9, -0.1, 1.3, 0.5), (-2.6, -0.4, 2.6, 0.38), (-4.2, -0.9, 3.3, 0.26), (-5.3, -1.2, 3.5, 0.16)],
         branches=[[(-2.6, -0.4, 2.7, 0.18), (-2.9, -1.6, 3.8, 0.12)]],
         roots=[(60, 0.6), (300, 0.6), (0, 0.7)],
         beards=[(-4.2, -0.9, 3.3), (-5.3, -1.2, 3.5)]),
]
FERNS = [(-4.8, 0.2), (4.9, -1.8), (-3.0, 6.0), (3.6, 7.0), (-6.4, 6.2), (0.2, 10.2), (6.8, 4.0), (-1.0, 14.6), (4.2, 12.6), (-6.2, -3.4)]
MUSHROOMS = [(3.9, 8.9), (-2.6, 7.6), (-6.0, 1.9), (5.9, 3.2), (-5.0, -2.6), (1.0, 12.8), (-7.6, 6.6), (6.6, 8.6), (-0.8, 9.8)]


def m_surface():
    return Union([m_body(), m_moss()])


def bark_fn(P):
    return noise3(P * v3((1.0, 1.0, 0.22)), 0.2) * 0.7 + noise3(P, 0.6) * 0.3


def m_tree(spec, U):
    """one old tree growing out of her: a gnarled trunk, crooked branches, roots crawling over her skin"""
    bx, by = spec["base"]
    sz = spec["size"]
    z0 = surf_z(U, bx, by, 25.0)
    base = v3((bx, by, z0))
    kids = [loft([(base + v3(p[:3]), p[3]) for p in spec["trunk"]], part=BARK, k=0.25)]
    for br in spec["branches"]:
        kids.append(loft([(base + v3(p[:3]), p[3]) for p in br], part=BARK, k=0.15))
    for ang, ln in spec["roots"]:
        a = math.radians(ang)
        d = v3((math.cos(a), math.sin(a), 0.0))
        pts = [(base + v3((0, 0, 0.3)), 0.62 * sz)]
        for f, r in ((1.2, 0.42), (2.6, 0.28), (4.0, 0.15)):
            q = base + d * f * ln * sz * 1.4
            pts.append((v3((q[0], q[1], surf_z(U, q[0], q[1], 25.0) - 0.1)), r * sz))
        kids.append(loft(pts, part=BARK, k=0.2))
    return Bump(Union(kids, k=0.22), bark_fn, 0.06), z0


def m_trees():
    U = m_surface()
    out = []
    tops = []
    for spec in TREES:
        t, z0 = m_tree(spec, U)
        out.append(t)
        tops.append(z0)
    return out, tops


def m_flora(tree_z):
    """moss plants: cushions on her back, fern tufts, beards of hanging moss off the branches, the mushrooms' stems (their caps glow: m_glow)"""
    U = m_surface()
    rr = np.random.default_rng(31)
    cush, flora = [], []
    for x, y, r in CUSHIONS:
        z = surf_z(U, x, y, 25.0)
        c = v3((x, y, z - 0.2 * r))
        cush.append(Bump(Ellipsoid(c, (r, r * 1.15, r * 0.55), R=rot(rz=float(rr.uniform(0, 180))), part=MMOSS), lambda P: noise3(P, 0.5) * 0.6 + noise3(P, 0.2) * 0.4, 0.07))
    for x, y in FERNS:
        z = surf_z(U, x, y, 25.0)
        base = v3((x, y, z - 0.1))
        bl = []
        nb = 6
        for i in range(nb):
            a = 2 * math.pi * (i + rr.uniform(-0.2, 0.2)) / nb
            L = rr.uniform(0.9, 1.5)
            d1 = unit((math.cos(a) * 0.55, math.sin(a) * 0.55, 1.0))
            d2 = unit((math.cos(a) * 1.4, math.sin(a) * 1.4, 0.3))
            m1 = base + d1 * L * 0.55
            bl.append(RoundCone(base, m1, 0.11, 0.08, part=FERN))
            bl.append(RoundCone(m1, m1 + d2 * L * 0.5, 0.08, 0.035, part=FERN))
        flora.append(Bump(Union(bl, k=0.08), lambda P: noise3(P, 0.15), 0.015))
    for spec, z0 in zip(TREES, tree_z):
        bx, by = spec["base"]
        for ax, ay, az in spec["beards"]:
            a = v3((bx + ax, by + ay, z0 + az))
            st = []
            for i in range(3):
                s = a + v3((rr.uniform(-0.35, 0.35), rr.uniform(-0.35, 0.35), -0.05))
                L = rr.uniform(1.2, 2.6)
                j = v3((rr.uniform(-0.25, 0.25), rr.uniform(-0.25, 0.25), 0.0))
                st.append(loft([(s, 0.17), (s + j - v3((0, 0, L * 0.5)), 0.12), (s + j * 1.6 - v3((0, 0, L)), 0.05)], part=BEARD, k=0.1))
            flora.append(Bump(Union(st, k=0.12), lambda P: noise3(P, 0.12), 0.03))
    caps = []
    for x, y in MUSHROOMS:
        stems = []
        for i in range(int(rr.integers(3, 7))):
            px = x + rr.uniform(-0.9, 0.9)
            py = y + rr.uniform(-0.9, 0.9)
            z = surf_z(U, px, py, 25.0)
            h = rr.uniform(0.25, 0.75)
            rc = rr.uniform(0.18, 0.42) * (0.6 + h)
            lean = v3((rr.uniform(-0.25, 0.25), rr.uniform(-0.25, 0.25), 1.0))
            top = v3((px, py, z - 0.12)) + unit(lean) * (h + 0.12)
            stems.append(RoundCone(v3((px, py, z - 0.15)), top, 0.075, 0.055, part=STEM))
            cap = Cut(Ellipsoid(top, (rc, rc, rc * 0.45), R=basis(unit(lean), (1, 0, 0)), part=GLOW), [Ellipsoid(top - unit(lean) * rc * 0.22, (rc * 0.82, rc * 0.82, rc * 0.28), R=basis(unit(lean), (1, 0, 0)))], k=0.04)
            caps.append(cap)
        flora.append(Union(stems, k=0.04))
    return cush, flora, caps


def m_blisters():
    """glowing blisters on her flanks and haunches, below the moss"""
    U = m_surface()
    rr = np.random.default_rng(57)
    out = []
    tries = 0
    while len(out) < 18 and tries < 200:
        tries += 1
        az = rr.uniform(-math.pi, math.pi)
        z = rr.uniform(0.8, 4.2)
        d = v3((math.sin(az), math.cos(az), 0.0))
        o = v3((0, 2.0, z)) + d * 30.0
        p = surf_ray(U, o, -d)
        if p is None or p[1] < -7.0 or (p[0] > 4.5 and p[1] < -2.0):      # (not on the neck, nor where the ramp leg leaves the shoulder)
            continue
        n = grad(U, p)
        if n[2] > 0.75:
            continue
        r = rr.uniform(0.18, 0.36)
        out.append(Sphere(p - n * r * 0.35, r, part=GLOW))
    return out


def m_skull(jaw=False):
    sk = Ellipsoid(M_HC, M_HR)
    if not jaw:
        snout = Ellipsoid((0, -12.4, 3.0), (5.0, 2.9, 2.0))
        bulge = Mirror(Ellipsoid(M_BULGE, M_BULGER))
        crest = Mirror(RoundCone((2.1, -12.8, 4.55), (2.7, -7.4, 5.35), 0.55, 0.42))
        paro = Mirror(Ellipsoid((4.3, -6.9, 5.6), (1.7, 2.9, 1.15), R=rot(rz=-16)))
        cheek = Mirror(Ellipsoid((5.8, -8.4, 2.8), (1.8, 3.2, 1.7)))
        kids = [sk, snout, bulge, crest, paro, cheek]
    else:
        chin = Ellipsoid((0, -12.0, 1.5), (4.8, 2.8, 1.3))
        jowl = Mirror(Ellipsoid((5.4, -8.2, 1.9), (1.9, 3.4, 1.4)))
        kids = [Ellipsoid(M_HC + v3((0, 0.1, -0.05)), M_HR * v3((0.99, 1.0, 1.0))), chin, jowl]
    return Union(kids, k=0.9, part=SKIN)


def m_lip(grow=0.0):
    return Ellipsoid((0, -9.6, M_MZ + M_RM), (M_RM + grow, 80.0, M_RM + grow))


def m_head():
    """the head above the lip: wide, flat, resting on its throat; the shut eyes' bulges, the crests between them, the glands behind, nostrils on the snout, the roof of the mouth"""
    sk = Bump(m_skull(False), lambda P: (warts(P, 0.75, 3) * smooth(2.6, 4.2, P[:, 2]) + noise3(P, 1.5) * 0.25).astype(F), 0.2)
    up = Clip(sk, [m_lip()], k=0.14)
    up = Cut(up, [Ellipsoid(*M_CAV)], k=0.25)
    return Cut(up, [Mirror(Sphere(M_NOSTRIL, 0.3))], k=0.12)


def m_jaw():
    sk = Bump(m_skull(True), lambda P: (warts(P, 0.6, 5) * 0.4 * smooth(0.8, 1.8, P[:, 2]) + noise3(P, 1.2) * 0.2).astype(F), 0.15)
    lo = Cut(sk, [m_lip(0.08)], k=0.1)
    lo = Cut(lo, [Ellipsoid(*M_CAV2)], k=0.25)
    tongue = Ellipsoid((0, -8.6, M_MZ - 0.7), (3.0, 3.6, 0.5), part=TONGUE)
    return Union([lo, tongue], k=0.2)


def m_lids():
    """the heavy upper lids, shut for good: thick domes over the eye bulges ending on the slit, a fat roll at the edge, folded in wrinkles"""
    dome = Clip(Ellipsoid(M_BULGE, M_BULGER + 0.24, part=MLID), [Half(M_SLIT_C, -M_SLIT_N)], k=0.35)
    folds = lambda P: (np.abs(np.sin((((P - M_SLIT_C) @ M_SLIT_N) + 0.12 * noise3(P, 0.7)) / 0.42 * math.pi)) * 0.5 + noise3(P, 0.5) * 0.5).astype(F)
    return Mirror(Bump(dome, folds, 0.07))


def m_throat():
    """the pale throat sac her chin rests on, a pillow on the water: stretch lines from the chin"""
    sac = Clip(Ellipsoid(M_SAC[0], M_SAC[1], part=THROAT), [Half((0, 0, -1.6), (0, 0, -1))], k=0.2)
    st = lambda P: ((1.0 - np.abs(np.sin(np.arctan2(P[:, 0], P[:, 1] + 11.0) * 9.0))) ** 8 * -1.0 + noise3(P, 0.9) * 0.3).astype(F)
    return Bump(sac, st, 0.06)


def limb(ctrl, step=0.7, k=0.55, part=SKIN):
    """a flattened tube: ellipsoids along the control points [(x, y, crest z, half width, half height)], each with its top on the crest (so a leg can be a walkway)"""
    pts = []
    for i in range(len(ctrl) - 1):
        a, b = np.array(ctrl[i], np.float64), np.array(ctrl[i + 1], np.float64)
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        n = max(1, int(math.ceil(L / step)))
        for j in range(n):
            pts.append(a + (b - a) * j / n)
    pts.append(np.array(ctrl[-1], np.float64))
    cen = [v3((p[0], p[1], p[2] - p[4])) for p in pts]
    kids = []
    for i, p in enumerate(pts):
        tg = cen[min(i + 1, len(pts) - 1)] - cen[max(i - 1, 0)]
        kids.append(Ellipsoid(cen[i], (p[3], p[4], step * 1.35), R=basis(tg, (0, 0, 1)), part=part))
    return Union(kids, k=k)


def fingers(palm, fwd, angs, lens, crest, k=0.35):
    out = []
    for a, L in zip(angs, lens):
        a = math.radians(a)
        d = v3((fwd[0] * math.cos(a) - fwd[1] * math.sin(a), fwd[0] * math.sin(a) + fwd[1] * math.cos(a), 0.0))
        b = palm + d * 1.5
        m = b + d * L * 0.55
        t = b + d * L
        c0, c1, c2 = crest
        out.append(limb([(b[0], b[1], c0, 0.62, 0.48), (m[0], m[1], c1, 0.56, 0.46), (t[0], t[1], c2, 0.5, 0.4)], step=0.5, k=0.3))
        out.append(Ellipsoid((t[0] + d[0] * 0.25, t[1] + d[1] * 0.25, c2 - 0.42), (0.64, 0.64, 0.42)))
    return Union(out, k=k, part=SKIN)


def m_arm_l():
    """her left front leg, the way up: lying out forward onto the bank, its crest a broad walkway from the splayed fingers up the forearm, over the elbow, up the upper arm onto her shoulder"""
    up = limb([(6.4, -4.6, 7.65, 3.1, 2.7), (8.4, -6.6, 6.75, 3.0, 2.4), (10.4, -8.7, 5.65, 2.8, 2.1), (12.4, -10.9, 4.45, 2.6, 1.8), (13.9, -12.9, 3.45, 2.5, 1.65),
               (14.6, -15.2, 2.65, 2.25, 1.4), (15.3, -17.7, 1.9, 2.05, 1.15), (15.9, -20.2, 1.25, 1.9, 1.0)])
    elbow = Ellipsoid((15.0, -12.2, 2.5), (1.6, 1.7, 1.25))
    palm = Ellipsoid((16.2, -22.6, 0.15), (2.7, 2.5, 0.75))
    fing = fingers(v3((16.2, -22.6, 0)), unit((0.6, -2.5, 0)), (-46, -15, 14, 42), (2.5, 3.1, 3.0, 2.3), (0.8, 0.92, 0.57))
    arm = Union([up, elbow, palm, fing], k=0.6, part=SKIN)
    return Bump(arm, lambda P: (warts(P, 0.9, 4) * 0.6 + noise3(P, 1.0) * 0.25).astype(F), 0.14)


def m_arm_r():
    """her right front leg, tucked under her chin, its fingers curled into the water"""
    up = limb([(-6.4, -4.6, 7.0, 3.0, 2.6), (-8.8, -6.2, 5.4, 2.8, 2.2), (-10.8, -8.0, 3.6, 2.4, 1.8), (-10.9, -10.4, 2.2, 2.0, 1.3), (-10.2, -12.6, 1.2, 1.8, 1.0)])
    palm = Ellipsoid((-9.4, -14.2, 0.0), (2.4, 2.2, 0.7))
    fing = fingers(v3((-9.4, -14.2, 0)), unit((0.303, -0.953, 0)), (-30, -5, 20, 42), (1.8, 2.2, 2.1, 1.6), (0.5, 0.45, 0.05))
    arm = Union([up, palm, fing], k=0.6, part=SKIN)
    return Bump(arm, lambda P: (warts(P, 0.9, 6) * 0.6 + noise3(P, 1.0) * 0.25).astype(F), 0.14)


def m_painter():
    pal = {nm: hexc(h) for nm, h in dict(
        skin="4f5a35", violet="4c4452", mud="5e4b35", spot="262b1c", belly="a8a37c", wet="2a3022", stripe="8c8c5e", mouth="3a1418", tongue="8a5560",
        throat="b4ae88", vein="a08890", lid="5a4e3c", lidedge="8c7a5c", moss="31522c", moss2="5f8a45", mossy="6e7a38", fleck="86d8c0",
        bark="4e463e", lichen="7c8a6c", glow="8ff6e0", glow2="c8a8ff", stem="a8b8a8", fern="3e6a3a", fern2="7aa050", beard="6a7458").items()}

    def paint(c):
        P = c.P / MBS
        N = c.N
        pt = c.part
        n = len(P)
        col = np.tile(pal["skin"], (n, 1))
        z = P[:, 2]
        skin = np.isin(pt, (SKIN, MLID, THROAT, TONGUE))
        # the skin: mottled olive, bruise violet and mud, small dark spots; pale and soft low down, dark and wet at the waterline; a pale stripe down the middle of her head
        m1 = smooth(0.25, 0.6, noise3(P, 3.2)) * 0.7
        m2 = smooth(0.25, 0.55, noise3(P + 9.0, 1.7))
        sp = smooth(0.5, 0.62, noise3(P + 3.0, 0.55))
        base = pal["skin"] * (1.0 - m1[:, None]) + pal["violet"] * m1[:, None]
        base = base * (1.0 - 0.6 * m2[:, None]) + pal["mud"] * 0.6 * m2[:, None]
        base = base * (1.0 - 0.75 * sp[:, None]) + pal["spot"] * 0.75 * sp[:, None]
        low = smooth(2.4, 0.2, z) * smooth(0.3, -0.5, N[:, 2] - 0.4)
        base = base * (1.0 - 0.7 * low[:, None]) + pal["belly"] * 0.7 * low[:, None]
        wet = np.exp(-((z - 0.15) / 0.45) ** 2)
        base = base * (1.0 - 0.55 * wet[:, None]) + pal["wet"] * 0.55 * wet[:, None]
        head = (P[:, 1] < -6.0) & (N[:, 2] > 0.3)
        stripe = smooth(0.5, 0.2, np.abs(P[:, 0])) * head * smooth(2.8, 3.8, z)
        base = base * (1.0 - 0.7 * stripe[:, None]) + pal["stripe"] * 0.7 * stripe[:, None]
        col[skin] = base[skin]
        # the shut eyes: the lids and the skin round them a lid colour, a pale roll at the lid's edge, the slit drawn
        q = (sym(P) - M_BULGE) / (M_BULGER + 0.6)
        near = (np.linalg.norm(q, axis=1) < 1.0) & np.isin(pt, (SKIN, MLID))
        col[near] = col[near] * 0.4 + pal["lid"] * 0.6
        sl = (sym(P) - M_SLIT_C) @ M_SLIT_N
        m = pt == MLID
        edge = smooth(0.55, 0.1, sl) * m
        col = col * (1.0 - 0.45 * edge[:, None]) + pal["lidedge"] * 0.45 * edge[:, None]
        c.draw(near & (np.abs(sl) < 0.5), np.abs(sl) * MBS, 0.05 * MBS, 0.85)
        # the mouth: the roof and floor dark red, the tongue; the lip line inked all round
        for cc, rr in (M_CAV, M_CAV2):
            inm = (np.linalg.norm((P - cc) / (rr * 1.18 + 0.1), axis=1) < 1.0) & (pt == SKIN)
            col[inm] = pal["mouth"]
        col[pt == TONGUE] = pal["tongue"]
        zl = M_MZ + (M_RM - np.sqrt(M_RM * M_RM - np.minimum(P[:, 0] ** 2, M_RM * M_RM * 0.99)))
        hq = np.linalg.norm((P - M_HC) / M_HR, axis=1)
        lip = (pt == SKIN) & (P[:, 1] < -4.0) & (hq > 0.8)
        c.draw(lip, np.abs(z - zl) * MBS, 0.07 * MBS, 0.9)
        nos = np.linalg.norm(sym(P) - M_NOSTRIL, axis=1) < 0.42
        col[nos] *= 0.25
        # the throat: pale, a blush near the chin, fine veins
        m = pt == THROAT
        if m.any():
            v = (1.0 - np.abs(noise3(P[m], 1.1))) ** 10
            th = np.tile(pal["throat"], (int(m.sum()), 1))
            th = th * (1.0 - 0.6 * v[:, None]) + pal["vein"] * 0.6 * v[:, None]
            col[m] = th * (1.0 - 0.4 * wet[m, None]) + pal["wet"] * 0.4 * wet[m, None]
        # the moss: dark under its lumps, lighter on top, yellow-green patches, pale glow flecks
        m = np.isin(pt, (MMOSS,))
        if m.any():
            v = np.clip(c.wear[m], 0, 1) * 0.6 + smooth(-0.2, 0.6, noise3(P[m], 0.35)) * 0.4
            mc = pal["moss"] * (1.0 - v[:, None]) + pal["moss2"] * v[:, None]
            yp = smooth(0.3, 0.6, noise3(P[m] + 4.0, 2.0))
            mc = mc * (1.0 - 0.6 * yp[:, None]) + pal["mossy"] * 0.6 * yp[:, None]
            fl = noise3(P[m] + 1.0, 0.16) > 0.8
            mc[fl] = pal["fleck"]
            col[m] = mc
        m = pt == FERN
        col[m] = pal["fern"] * (1.0 - c.wear[m, None]) + pal["fern2"] * c.wear[m, None]
        m = pt == BEARD
        col[m] = pal["beard"] * (0.8 + 0.4 * smooth(-0.5, 0.5, noise3(P[m], 0.15)))[:, None]
        # bark: grey-brown, lichen in patches, moss on the tops of the boughs
        m = pt == BARK
        if m.any():
            b = np.tile(pal["bark"], (int(m.sum()), 1)) * (0.8 + 0.3 * bark_fn(P[m]))[:, None]
            li = smooth(0.35, 0.55, noise3(P[m] + 6.0, 0.9))
            b = b * (1.0 - 0.7 * li[:, None]) + pal["lichen"] * 0.7 * li[:, None]
            tp = smooth(0.55, 0.85, N[m, 2])
            col[m] = b * (1.0 - 0.8 * tp[:, None]) + pal["moss"] * 0.8 * tp[:, None]
        # the glowing caps and blisters (their material glows by this colour): mint, a few violet; the gills under a cap the brightest
        m = pt == GLOW
        if m.any():
            vi = smooth(0.15, 0.35, noise3(P[m], 6.0))
            g = pal["glow"] * (1.0 - vi[:, None]) + pal["glow2"] * vi[:, None]
            g *= (0.75 + 0.25 * smooth(-0.6, 0.4, -N[m, 2]))[:, None]
            col[m] = g
        col[pt == STEM] = pal["stem"]
        lit = pt != GLOW
        col[lit] *= (0.42 + 0.58 * c.ao[lit])[:, None]
        col[lit] *= (1.0 - 0.35 * c.cavity[lit])[:, None]
        tip = np.clip(c.wear * 1.3, 0.0, 1.0) * skin
        col = col * (1.0 - 0.4 * tip[:, None]) + np.minimum(1.0, col * 1.45 + 0.03) * 0.4 * tip[:, None]
        c.col = np.clip(col, 0.0, 1.0).astype(F)
        c.rough[:] = 0.7
        c.bump[:] = 0.0
    return paint


# joints (real metres, authored space): name -> (position, parent)
M_JOINTS = {
    "root": ((0.0, 0.0, -1.6), None),
    "body": ((0.0, 2.0, -1.6), "root"),
    "head": ((0.0, -5.6, 3.4), "root"),
    "jaw": ((0.0, -5.9, 2.0), "head"),
    "lid_L": (tuple(M_BULGE), "head"),
    "lid_R": ((-M_BULGE[0], M_BULGE[1], M_BULGE[2]), "head"),
    "mouth": ((0.0, -8.6, 2.3), "head"),
    "throat": ((0.0, -11.0, -1.6), "root"),
    "arm_L": ((6.4, -4.6, 4.9), "root"),
    "arm_R": ((-6.4, -4.6, 4.4), "root"),
}
# name, voxel (build metres), game material, texture density, joint
M_PIECES = [
    ("body", 0.0042, "skin", 1.0, "body"), ("moss", 0.0036, "moss", 0.8, "body"), ("cushions", 0.0024, "moss", 0.7, "body"), ("flora", 0.0013, "moss", 0.7, "body"),
    ("glow", 0.0013, "glow", 0.6, "body"), ("trees", 0.0022, "bark", 0.8, "body"), ("head", 0.003, "skin", 1.5, "head"), ("lids", 0.0022, "skin", 1.4, "lid"),
    ("jaw", 0.003, "skin", 1.1, "jaw"), ("throat", 0.0034, "skin", 0.9, "throat"), ("arm_L", 0.0034, "skin", 1.0, "arm_L"), ("arm_R", 0.0034, "skin", 0.8, "arm_R"),
]
M_BUDGET = {"body": 8500, "moss": 6000, "cushions": 1400, "flora": 3800, "glow": 2000, "trees": 4600, "head": 5000, "lids": 900, "jaw": 2000, "throat": 1500, "arm_L": 3200, "arm_R": 2000}
M_WALK = {"body": 1500, "moss": 1500, "cushions": 220, "head": 450, "throat": 140, "arm_L": 800, "arm_R": 260}
# each piece's hidden faces are dropped against these (pieces that never move off it)
M_CULL = {"body": ("moss", "arm_L", "arm_R"), "moss": ("body",), "cushions": ("body", "moss"), "trees": ("body", "moss"), "flora": ("body", "moss", "trees"),
          "glow": ("body", "moss", "trees", "cushions"), "arm_L": ("body",), "arm_R": ("body",)}


def walk_mesh(highs, name):
    """COL_walk: her walkable outside in the rest pose, a low triangle mesh (each listed piece decimated hard, joined); nothing under the water, nothing facing down"""
    dg = bpy.context.evaluated_depsgraph_get()
    bm = bmesh.new()
    for pn, tri in M_WALK.items():
        ob = highs[pn]
        cp = ob.copy()
        cp.data = ob.data.copy()
        bpy.context.scene.collection.objects.link(cp)
        mod = cp.modifiers.new("dec", "DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.ratio = min(1.0, tri / max(1, kgame._tris(cp.data)))
        dg.update()
        me = bpy.data.meshes.new_from_object(cp.evaluated_get(dg))
        dm = cp.data
        bpy.data.objects.remove(cp)
        bpy.data.meshes.remove(dm)
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.normal_update()
    s = 1.0 / MBS
    drop = [f for f in bm.faces if f.normal.z < -0.35 or max(v.co.z for v in f.verts) * s < -0.6]
    bmesh.ops.delete(bm, geom=drop, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for a in list(me.color_attributes):
        me.color_attributes.remove(a)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def mother_views(real=True):
    s = 1.0 if real else MBS
    z = MZ0 if real else 0.0

    def V(nm, loc, tgt, lens):
        return (nm, tuple(v3(loc) * s + v3((0, 0, z * s))), tuple(v3(tgt) * s + v3((0, 0, z * s))), None, lens)
    return [V("q3", (44, -50, 22), (3, -5, 3), 32.0), V("front", (0, -62, 9), (0, -3, 3), 34.0), V("side", (64, -2, 10), (0, -3, 3), 32.0),
            V("back", (-34, 54, 26), (0, 2, 4), 32.0), V("top", (0, -8, 75), (0, -4, 0), 30.0), V("deck", (2, 9, 10.5), (5, -12, 5), 22.0),
            V("ramp", (21, -33, 2.5), (9, -6, 6), 26.0), V("head", (-16, -26, 8), (0, -10, 3), 36.0)]


def build_mother(clay):
    t0 = time.time()
    look.reset()
    out = os.path.join(CACHE, "mother")
    os.makedirs(out, exist_ok=True)
    pmat = kpaint.material("M_mb_paint_mother")
    print("MOTHER placing trees and plants...", flush=True)
    trees, tree_z = m_trees()
    cush, flora, caps = m_flora(tree_z)
    glow = caps + m_blisters()
    print("MOTHER %d trees, %d cushions, %d plants, %d glows, %.1f s" % (len(trees), len(cush), len(flora), len(glow), time.time() - t0), flush=True)
    real = {"body": [m_body()], "moss": [m_moss()], "cushions": cush, "flora": flora, "glow": glow, "trees": trees, "head": [m_head()], "lids": [m_lids()], "jaw": [m_jaw()],
            "throat": [m_throat()], "arm_L": [m_arm_l()], "arm_R": [m_arm_r()]}
    shapes = {nm: [Scaled(s, MBS) for s in ss] for nm, ss in real.items()}
    whole = {nm: (ss[0] if len(ss) == 1 else Union(ss)) for nm, ss in shapes.items()}
    world = Union(list(whole.values()))
    painter = m_painter()
    highs = {}
    for nm, h, _, _, _ in M_PIECES:
        t = time.time()
        ob = mesh_piece(shapes[nm], "mother_" + nm, h)
        kpaint.paint(ob, whole[nm], world, painter, pmat)
        highs[nm] = ob
        print("PIECE mother %s: %d faces, %.1f s" % (nm, len(ob.data.polygons), time.time() - t), flush=True)
    for nm, against in M_CULL.items():
        k = cull_hidden(highs[nm], Union([whole[a] for a in against]), 0.004)
        print("CULL %s: %d hidden vertices" % (nm, k), flush=True)
    if clay:
        paths = shoot(os.path.join(out, "clay"), mother_views(False), 960, 600)
        look.sheet(paths[:4], os.path.join(out, "sheet_clay.png"), h=600)
        look.sheet(paths[4:], os.path.join(out, "sheet_clay2.png"), h=600)
        print("SHEET", os.path.join(out, "sheet_clay.png"), "%.1f s" % (time.time() - t0), flush=True)
        return
    col = walk_mesh(highs, "COL_walk")
    names = [p[0] for p in M_PIECES]
    low = make_low([(nm, highs[nm]) for nm in names], M_BUDGET, "mb_low_mother", nosym=("trees", "flora", "glow", "cushions", "arm_L", "arm_R", "moss", "body"))
    kgame.unwrap(low, names, {p[0]: p[3] for p in M_PIECES})
    png = os.path.join(ASSETS, "mossback_mother_albedo.png")
    import_settings(png, False)
    img = bake_albedo(low, list(highs.values()), pmat, png, 4096, 2048, 0.012, 0.06)
    tris = kgame._tris(low.data)
    print("GAME mother low %d tris, baked, %.1f s" % (tris, time.time() - t0), flush=True)
    to_real = Matrix.Translation((0.0, 0.0, MZ0)) @ Matrix.Scale(1.0 / MBS, 4)
    low.data.transform(to_real)
    col.data.transform(to_real)
    for h in highs.values():
        bpy.data.objects.remove(h, do_unlink=True)
    mats = {"skin": game_mat("mb_skin", 0.62, img), "moss": game_mat("mb_moss", 0.95, img), "bark": game_mat("mb_bark", 0.9, img), "glow": game_mat("mb_glow", 0.5, img, glow=1.3)}
    J = {nm: (v3(p) + v3((0, 0, MZ0)), par) for nm, (p, par) in M_JOINTS.items()}
    E = make_joints(J)
    rule_of = {p[0]: (p[4], p[2]) for p in M_PIECES}

    def rule(pn, cen):
        j, mt = rule_of[pn]
        if j == "lid":
            j = "lid_L" if cen[0] >= 0 else "lid_R"
        return (j, mt)
    parts = split_low(low, names, E, mats, rule)
    bpy.data.objects.remove(low, do_unlink=True)
    gl = os.path.join(ASSETS, "mossback_mother.gltf")
    export(parts + [col], gl)
    import_settings(png, False)
    ct = len(col.data.polygons)
    vs = np.zeros(len(col.data.vertices) * 3, F)
    col.data.vertices.foreach_get("co", vs)
    vs = vs.reshape(-1, 3)
    info = {"tris": tris, "parts": len(parts), "walk_tris": ct, "bounds_min": [round(float(x), 2) for x in vs.min(0)], "bounds_max": [round(float(x), 2) for x in vs.max(0)]}
    print("EXPORT", gl, json.dumps(info), flush=True)
    col.hide_render = True
    paths = shoot(os.path.join(out, "game"), mother_views(True), 960, 600)
    look.sheet(paths[:4], os.path.join(out, "sheet_game.png"), h=600)
    look.sheet(paths[4:], os.path.join(out, "sheet_game2.png"), h=600)
    print("SHEET", os.path.join(out, "sheet_game.png"), "%.1f s" % (time.time() - t0), flush=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "mossback_mother.blend"))


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    which = argv[0] if argv else "all"
    clay = "--clay" in argv
    kinds = {"all": ["mother"] + list(TICKS), "ticks": list(TICKS)}.get(which, which.split(","))
    for kind in kinds:
        if kind == "mother":
            build_mother(clay)
        else:
            build_tick(kind, clay)


main()
