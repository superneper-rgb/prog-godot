# FOINT WAREHOUSE slice: builds the static art (tools/fwh/art_*.py) in Blender, previews it or bakes its light, and writes the raw result for tools/fwh/pack.py to turn into what the game loads.
# Headless only:
#   "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup --python tools/fwh/bake.py -- --zones dispatch --preview F:/prog-godot-cache/fwh/out/a.png --cam 0 25 -4 0 16 30 [--spp 64] [--fov 62] [--w 1280]
#   ... -- --zones roof,dispatch,parcel --bake dispatch --res 2048 --spp 192
import bpy, sys, os, json, math, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bkit import Art
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
TEX = "F:/prog-godot/assets/fwh/tex/"
OUT = "F:/prog-godot-cache/fwh/out/"


def arg(k, d=None, n=1):
    if k not in argv:
        return d
    i = argv.index(k)
    return argv[i + 1] if n == 1 else argv[i + 1:i + 1 + n]


def G(p):
    return (p[0], -p[2], p[1])


def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def gpu():
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    pr = bpy.context.preferences.addons["cycles"].preferences
    for t in ("OPTIX", "CUDA"):
        try:
            pr.compute_device_type = t
            pr.get_devices()
            on = False
            for d in pr.devices:
                d.use = d.type == t
                on = on or d.use
            if on:
                s.cycles.device = "GPU"
                print("cycles on", t)
                return
        except Exception as e:
            print(t, e)


_mats = {}
# what the surfaces bounce, when there is no texture to read (bake)
AVG = {}


def material(name, kind):
    k = name + "|" + kind
    if k in _mats:
        return _mats[k]
    m = bpy.data.materials.new(k)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    if kind == "glow":
        em = nt.nodes.new("ShaderNodeEmission")
        at = nt.nodes.new("ShaderNodeVertexColor")
        at.layer_name = "col"
        nt.links.new(at.outputs[0], em.inputs[0])
        lp = nt.nodes.new("ShaderNodeLightPath")      # seen by the camera, lights nothing (the lights do that)
        nt.links.new(lp.outputs["Is Camera Ray"], em.inputs[1])
        nt.links.new(em.outputs[0], out.inputs[0])
    else:
        im = nt.nodes.new("ShaderNodeTexImage")
        p = TEX + ("rubber" if name == "belt" else name) + ".png"
        if os.path.exists(p):
            im.image = bpy.data.images.load(p, check_existing=True)
        bs = nt.nodes.new("ShaderNodeBsdfPrincipled")
        bs.inputs["Roughness"].default_value = 0.62
        if kind == "sign":
            em = nt.nodes.new("ShaderNodeEmission")
            nt.links.new(im.outputs[0], em.inputs[0])
            lp = nt.nodes.new("ShaderNodeLightPath")
            nt.links.new(lp.outputs["Is Camera Ray"], em.inputs[1])
            sh = em.outputs[0]
        else:
            nt.links.new(im.outputs[0], bs.inputs["Base Color"])
            sh = bs.outputs[0]
        if kind in ("decal", "sign"):
            tr = nt.nodes.new("ShaderNodeBsdfTransparent")
            mx = nt.nodes.new("ShaderNodeMixShader")
            nt.links.new(im.outputs[1], mx.inputs[0])
            nt.links.new(tr.outputs[0], mx.inputs[1])
            nt.links.new(sh, mx.inputs[2])
            sh = mx.outputs[0]
        nt.links.new(sh, out.inputs[0])
    _mats[k] = m
    return m


def faces_of(buf):
    return [q if q[2] != q[3] else q[:3] for q in buf.quads]


def mesh_obj(name, buf, mat):
    me = bpy.data.meshes.new(name)
    me.from_pydata([G(p) for p in buf.p], [], faces_of(buf))
    uvl = me.uv_layers.new(name="UVMap")
    li = np.empty(len(me.loops), np.int32)
    me.loops.foreach_get("vertex_index", li)
    uv = np.array(buf.uv, np.float32)[li]
    uv[:, 1] = 1.0 - uv[:, 1]
    uvl.data.foreach_set("uv", uv.ravel())
    col = np.ones((len(me.loops), 4), np.float32)
    col[:, :3] = np.array(buf.col, np.float32)[li]
    ca = me.color_attributes.new("col", "FLOAT_COLOR", "CORNER")
    ca.data.foreach_set("color", col.ravel())
    ns = np.array(buf.n, np.float32)[li]
    ns = np.stack([ns[:, 0], -ns[:, 2], ns[:, 1]], 1)
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.normals_split_custom_set([tuple(v) for v in ns])
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def add_lights(A, layer):
    obs = []
    for i, l in enumerate(A.lights):
        if l["layer"] != layer:
            continue
        k = l["kind"]
        ld = bpy.data.lights.new("L%d" % i, {"disk": "AREA", "rect": "AREA", "point": "POINT", "spot": "SPOT", "sun": "SUN"}[k])
        ld.color = l["color"]
        ld.energy = l["power"]
        if k == "disk":
            ld.shape = "DISK"
            ld.size = l["size"]
        elif k == "rect":
            ld.shape = "RECTANGLE"
            ld.size = l["size"]
            ld.size_y = l["size2"] or l["size"]
        elif k == "sun":
            ld.angle = 0.06
        elif k == "spot":
            ld.spot_size = math.radians(l["spot"] or 60.0)
            ld.spot_blend = 0.6
            ld.shadow_soft_size = l["size"]
        else:
            ld.shadow_soft_size = l["size"]
        ob = bpy.data.objects.new("L%d" % i, ld)
        ob.location = G(l["at"])
        d = Vector(G(l["dir"])).normalized()
        z = -d
        # a rect's `size2` (its long side) runs level where it can
        up = Vector((0, 0, 1)) if abs(z.z) < 0.95 else Vector((0, 1, 0))
        x = up.cross(z).normalized()
        y = z.cross(x)
        if k == "rect" and abs(z.z) > 0.95:
            x, y = Vector((0, 1, 0)), Vector((0, 1, 0)).cross(z) * -1
            if l.get("along") == "x":
                x, y = Vector((1, 0, 0)), z.cross(Vector((1, 0, 0)))
            y = z.cross(x)
        M = Matrix((x, y, z)).transposed()
        ob.rotation_euler = M.to_euler()
        bpy.context.scene.collection.objects.link(ob)
        obs.append(ob)
    return obs


def world(col, k):
    w = bpy.data.worlds.new("W")
    bpy.context.scene.world = w
    w.use_nodes = True
    b = w.node_tree.nodes["Background"]
    b.inputs[0].default_value = (*col, 1)
    b.inputs[1].default_value = k


def build(zones):
    A = Art()
    layout = json.load(open("F:/prog-godot-cache/fwh/layout.json"))
    import importlib
    for z in zones:
        if z == "shaft":              # (built with Freight)
            continue
        m = importlib.import_module("art_" + z)
        m.build(A, layout)
    n = sum(len(b.quads) for b in A.bufs.values())
    print("quads", n, "lights", len(A.lights))
    return A


def preview(A, path):
    gpu()
    s = bpy.context.scene
    world((0.02, 0.025, 0.06), 0.6)
    for (zone, mat, kind), b in A.bufs.items():
        mesh_obj("%s_%s_%s" % (zone, mat, kind), b, material(mat, kind))
    add_lights(A, "base")
    cams = argv[argv.index("--cam") + 1:argv.index("--cam") + 7]
    sets = [[float(v) for v in cams]]
    s.cycles.samples = int(arg("--spp", "48"))
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 4
    s.cycles.diffuse_bounces = 3
    s.cycles.sample_clamp_indirect = 4.0
    s.view_settings.view_transform = "AgX" if arg("--agx") else "Filmic"
    s.view_settings.exposure = float(arg("--exp", "0.0"))
    s.render.resolution_x = int(arg("--w", "1280"))
    s.render.resolution_y = int(s.render.resolution_x * 9 / 16)
    cd = bpy.data.cameras.new("C")
    cd.angle = math.radians(float(arg("--fov", "84")))
    cd.clip_end = 600
    co = bpy.data.objects.new("C", cd)
    s.collection.objects.link(co)
    s.camera = co
    paths = path.split(",")
    allc = argv[argv.index("--cam") + 1:]
    k = 0
    for i, p in enumerate(paths):
        c = [float(v) for v in allc[i * 6:i * 6 + 6]]
        co.location = G(c[:3])
        d = Vector(G(c[3:])) - Vector(G(c[:3]))
        co.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
        s.render.filepath = p
        t = time.time()
        bpy.ops.render.render(write_still=True)
        print("rendered", p, round(time.time() - t, 1))


# ---------------------------------------------------------------------------------------------------- the bake
def pack_rects(rects, size, dens, pad=2):
    """Shelf packing of w x h metre rectangles at dens pixels per metre. Returns [(x, y, w, h, turned)] in pixels or None."""
    items = []
    for i, (w, h) in enumerate(rects):
        pw, ph = max(2, int(math.ceil(w * dens))), max(2, int(math.ceil(h * dens)))
        turn = ph > pw
        if turn:
            pw, ph = ph, pw
        items.append((ph, pw, i, turn))
    items.sort(key=lambda t: (-t[0], -t[1]))
    out = [None] * len(rects)
    x = y = row = 0
    for (ph, pw, i, turn) in items:
        if pw + pad * 2 > size:
            return None
        if x + pw + pad * 2 > size:
            x, y, row = 0, y + row, 0
        if y + ph + pad * 2 > size:
            return None
        out[i] = (x + pad, y + pad, pw, ph, turn)
        x += pw + pad * 2
        row = max(row, ph + pad * 2)
    return out


def bake(A, zone, res, spp):
    gpu()
    s = bpy.context.scene
    s.cycles.samples = spp
    s.cycles.max_bounces = 6
    s.cycles.diffuse_bounces = 4
    s.cycles.use_denoising = False
    s.cycles.sample_clamp_indirect = 3.0
    s.render.bake.margin = 3
    s.render.bake.use_clear = True
    world((0.02, 0.025, 0.06), 0.5 if zone in ("roof", "dispatch") else 0.12)
    avg = json.load(open(OUT + "avg.json")) if os.path.exists(OUT + "avg.json") else {}
    # ---- what throws shadows and bounces: everything solid
    for (z, mat, kind), b in A.bufs.items():
        if kind not in ("lm", "vx"):
            continue
        m = bpy.data.materials.new("occ_" + mat)
        m.use_nodes = True
        bs = m.node_tree.nodes["Principled BSDF"]
        c = avg.get("rubber" if mat == "belt" else mat, [0.25, 0.25, 0.25])
        bs.inputs["Base Color"].default_value = (*c, 1)
        bs.inputs["Roughness"].default_value = 0.9
        try:
            bs.inputs["Specular IOR Level"].default_value = 0.0
        except KeyError:
            pass
        me = bpy.data.meshes.new("occ")
        me.from_pydata([G(p) for p in b.p], [], faces_of(b))
        me.materials.append(m)
        ob = bpy.data.objects.new("occ_%s_%s" % (z, mat), me)
        s.collection.objects.link(ob)
    white = bpy.data.materials.new("bake")
    white.use_nodes = True
    white.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.8, 0.8, 0.8, 1)
    img = bpy.data.images.new("LM", res, res, alpha=False, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    tn = white.node_tree.nodes.new("ShaderNodeTexImage")
    tn.image = img
    white.node_tree.nodes.active = tn
    bmats = white
    # ---- the lightmap's rectangles
    keys = [k for k in A.bufs if k[0] == zone and k[2] == "lm"]
    rects, owner = [], []
    for k in keys:
        for q, r in enumerate(A.bufs[k].rects):
            rects.append(r)
            owner.append((k, q))
    lo, hi = 1.0, 120.0
    best = None
    for _ in range(24):
        mid = (lo + hi) / 2
        p = pack_rects(rects, res, mid)
        if p is None:
            hi = mid
        else:
            lo, best = mid, p
    dens = lo
    print(zone, "lightmap", res, "px, %.1f px/m, %d faces" % (dens, len(rects)))
    uv2 = {k: [None] * len(A.bufs[k].p) for k in keys}
    V, Fc, UV = [], [], []
    for (k, q), (px, py, pw, ph, turn) in zip(owner, best):
        b = A.bufs[k]
        ids = b.quads[q]
        u0, v0, u1, v1 = (px + 0.5) / res, (py + 0.5) / res, (px + pw - 0.5) / res, (py + ph - 0.5) / res
        c = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
        if turn:
            c = [(u0, v0), (u0, v1), (u1, v1), (u1, v0)]
        base = len(V)
        for j, i in enumerate(ids):
            uv2[k][i] = c[j]
            p, n = b.p[i], b.n[i]
            V.append(G((p[0] + n[0] * 0.012, p[1] + n[1] * 0.012, p[2] + n[2] * 0.012)))
            UV.append(c[j])
        Fc.append((base, base + 1, base + 2, base + 3))

    def hide_from_rays(ob):
        ob.visible_diffuse = ob.visible_glossy = ob.visible_transmission = ob.visible_shadow = ob.visible_volume_scatter = False

    me = bpy.data.meshes.new("lm")
    me.from_pydata(V, [], Fc)
    ul = me.uv_layers.new(name="LM")
    li = np.empty(len(me.loops), np.int32)
    me.loops.foreach_get("vertex_index", li)
    ul.data.foreach_set("uv", np.array(UV, np.float32)[li].ravel())
    me.materials.append(white)
    lmo = bpy.data.objects.new("bake_lm", me)
    s.collection.objects.link(lmo)
    hide_from_rays(lmo)
    # ---- the vertex-lit faces, each pulled in a little from its edges and off its surface, so no corner is sampled inside a neighbour
    vkeys = [k for k in A.bufs if k[0] == zone and k[2] in ("vx", "decal")]
    PV, PF, PN = [], [], []
    where = []
    for k in vkeys:
        b = A.bufs[k]
        P = np.array(b.p, np.float64)
        N = np.array(b.n, np.float64)
        for q in b.quads:
            ids = list(q) if q[2] != q[3] else list(q[:3])
            c = P[ids].mean(0)
            base = len(PV)
            for i in ids:
                p = P[i] * 0.9 + c * 0.1 + N[i] * 0.025
                PV.append(G(p))
                where.append((k, i))
            PF.append(tuple(range(base, base + len(ids))))
    vo = None
    if PV:
        me = bpy.data.meshes.new("vx")
        me.from_pydata(PV, [], PF)
        ns = [G(A.bufs[k].n[i]) for (k, i) in where]
        li = np.empty(len(me.loops), np.int32)
        me.loops.foreach_get("vertex_index", li)
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        me.normals_split_custom_set([ns[i] for i in li])
        ca = me.color_attributes.new("bake", "FLOAT_COLOR", "CORNER")
        me.color_attributes.active_color = ca
        me.materials.append(white)
        vo = bpy.data.objects.new("bake_vx", me)
        s.collection.objects.link(vo)
        hide_from_rays(vo)
    print("vertex-lit corners", len(PV))
    res_out = {}
    for layer in ("base", "alarm"):
        lights = add_lights(A, layer)
        if layer == "alarm":
            s.world.node_tree.nodes["Background"].inputs[1].default_value = 0.0
        if not lights and layer == "alarm":
            break
        bpy.ops.object.select_all(action="DESELECT")
        t = time.time()
        lmo.select_set(True)
        bpy.context.view_layer.objects.active = lmo
        bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, uv_layer="LM", margin=3, use_clear=True, target="IMAGE_TEXTURES")
        a = np.empty(res * res * 4, np.float32)
        img.pixels.foreach_get(a)
        np.save(OUT + "%s_lm_%s.npy" % (zone, layer), a.reshape(res, res, 4)[..., :3].astype(np.float16))
        print(layer, "lightmap", round(time.time() - t, 1), "s")
        lmo.select_set(False)
        if vo is not None:
            t = time.time()
            vo.select_set(True)
            bpy.context.view_layer.objects.active = vo
            bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, target="VERTEX_COLORS")
            c = np.empty(len(vo.data.loops) * 4, np.float32)
            vo.data.color_attributes["bake"].data.foreach_get("color", c)
            c = c.reshape(-1, 4)[:, :3]
            li = np.empty(len(vo.data.loops), np.int32)
            vo.data.loops.foreach_get("vertex_index", li)
            pv = np.zeros((len(PV), 3), np.float32)
            pv[li] = c
            res_out[layer] = pv
            print(layer, "vertices", round(time.time() - t, 1), "s")
            vo.select_set(False)
        for o in lights:
            bpy.data.objects.remove(o)
    # ---- write it all
    surf = []
    blobs = []

    def put(a):
        blobs.append(a.tobytes())
        return len(blobs) - 1
    for k in [k for k in A.bufs if k[0] == zone]:
        b = A.bufs[k]
        n = len(b.p)
        d = {"mat": k[1], "kind": k[2], "n": n, "pos": put(np.array(b.p, np.float32)), "nor": put(np.array(b.n, np.float32)), "uv": put(np.array(b.uv, np.float32)),
             "edge": put(np.array(b.edge, np.float32)), "col": put(np.array(b.col, np.float32)), "quads": put(np.array(b.quads, np.int32))}
        if k[2] == "lm":
            d["uv2"] = put(np.array([u if u is not None else (0, 0) for u in uv2[k]], np.float32))
        surf.append((k, d))
    base_at = {}
    for idx, (k, i) in enumerate(where):
        base_at.setdefault(k, []).append((i, idx))
    for k, d in surf:
        if k in base_at:
            lit = np.zeros((d["n"], 3), np.float32)
            al = np.zeros((d["n"], 3), np.float32)
            ii = np.array(base_at[k], np.int64)
            lit[ii[:, 0]] = res_out["base"][ii[:, 1]]
            if "alarm" in res_out:
                al[ii[:, 0]] = res_out["alarm"][ii[:, 1]]
            d["lit"] = put(lit)
            d["alarm"] = put(al)
    import pickle
    pickle.dump({"zone": zone, "res": res, "surf": [d for _, d in surf], "blobs": blobs}, open(OUT + zone + ".pkl", "wb"))
    print("wrote", zone)


def bake_dyn(A, spp):
    """What moves: every model shaded by itself alone, under an even white sky (its own hollows and undersides), into its vertices. Models stand 80 m apart so none shades another."""
    gpu()
    s = bpy.context.scene
    s.cycles.samples = spp
    s.cycles.max_bounces = 3
    s.cycles.use_denoising = False
    world((1, 1, 1), 1.0)
    names = sorted({k[0] for k in A.bufs if k[0].startswith("dyn:")})
    at = {n: i * 80.0 for i, n in enumerate(names)}
    m = bpy.data.materials.new("occ")
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.35, 0.35, 0.35, 1)
    white = bpy.data.materials.new("bake")
    white.use_nodes = True
    PV, PF, PN, where = [], [], [], []
    for k, b in A.bufs.items():
        if k[0] not in at:
            continue
        o = at[k[0]]
        if k[2] == "vx":
            me = bpy.data.meshes.new("occ")
            me.from_pydata([G((p[0] + o, p[1], p[2])) for p in b.p], [], faces_of(b))
            me.materials.append(m)
            s.collection.objects.link(bpy.data.objects.new("occ", me))
        if k[2] not in ("vx", "decal"):
            continue
        P = np.array(b.p, np.float64)
        N = np.array(b.n, np.float64)
        for q in b.quads:
            ids = list(q) if q[2] != q[3] else list(q[:3])
            c = P[ids].mean(0)
            base = len(PV)
            for i in ids:
                pp = P[i] * 0.9 + c * 0.1 + N[i] * 0.02
                PV.append(G((pp[0] + o, pp[1], pp[2])))
                PN.append(G(N[i]))
                where.append((k, i))
            PF.append(tuple(range(base, base + len(ids))))
    me = bpy.data.meshes.new("vx")
    me.from_pydata(PV, [], PF)
    li = np.empty(len(me.loops), np.int32)
    me.loops.foreach_get("vertex_index", li)
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.normals_split_custom_set([PN[i] for i in li])
    ca = me.color_attributes.new("bake", "FLOAT_COLOR", "CORNER")
    me.color_attributes.active_color = ca
    me.materials.append(white)
    vo = bpy.data.objects.new("bake_vx", me)
    s.collection.objects.link(vo)
    vo.visible_diffuse = vo.visible_glossy = vo.visible_transmission = vo.visible_shadow = vo.visible_volume_scatter = False
    bpy.ops.object.select_all(action="DESELECT")
    vo.select_set(True)
    bpy.context.view_layer.objects.active = vo
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, target="VERTEX_COLORS")
    c = np.empty(len(me.loops) * 4, np.float32)
    me.color_attributes["bake"].data.foreach_get("color", c)
    c = c.reshape(-1, 4)[:, :3]
    pv = np.zeros((len(PV), 3), np.float32)
    pv[li] = c
    surf, blobs = [], []

    def put(a):
        blobs.append(a.tobytes())
        return len(blobs) - 1
    byk = {}
    for idx, (k, i) in enumerate(where):
        byk.setdefault(k, []).append((i, idx))
    for k, b in A.bufs.items():
        if k[0] not in at:
            continue
        n = len(b.p)
        d = {"model": k[0][4:], "mat": k[1], "kind": k[2], "n": n, "pos": put(np.array(b.p, np.float32)), "nor": put(np.array(b.n, np.float32)), "uv": put(np.array(b.uv, np.float32)),
             "edge": put(np.array(b.edge, np.float32)), "col": put(np.array(b.col, np.float32)), "quads": put(np.array(b.quads, np.int32))}
        if k in byk:
            lit = np.zeros((n, 3), np.float32)
            ii = np.array(byk[k], np.int64)
            lit[ii[:, 0]] = pv[ii[:, 1]]
            d["lit"] = put(lit)
            d["alarm"] = put(np.zeros((n, 3), np.float32))
        surf.append(d)
    import pickle
    pickle.dump({"zone": "dyn", "res": 0, "surf": surf, "blobs": blobs}, open(OUT + "dyn.pkl", "wb"))
    print("wrote dyn", len(names), "models", len(PV), "corners")


def panorama(A, zone, at, path, spp):
    """The room from its middle as a 512 x 256 panorama: what its shiny surfaces reflect."""
    gpu()
    s = bpy.context.scene
    world((0.02, 0.025, 0.06), 0.6)
    for (z, mat, kind), b in A.bufs.items():
        if z.startswith("dyn:"):
            continue
        mesh_obj("%s_%s_%s" % (z, mat, kind), b, material(mat, kind))
    add_lights(A, "base")
    s.cycles.samples = spp
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 4
    s.view_settings.view_transform = "Standard"
    s.render.resolution_x, s.render.resolution_y = 512, 256
    s.render.image_settings.file_format = "OPEN_EXR"
    cd = bpy.data.cameras.new("C")
    cd.type = "PANO"
    cd.panorama_type = "EQUIRECTANGULAR"
    co = bpy.data.objects.new("C", cd)
    s.collection.objects.link(co)
    s.camera = co
    co.location = G(at)
    co.rotation_euler = (math.radians(90), 0, math.radians(180))       # looking along the game's +z
    s.render.filepath = path
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(path)
    px = np.array(im.pixels[:], np.float32).reshape(im.size[1], im.size[0], 4)[::-1, :, :3]
    np.save(path.replace(".exr", ".npy"), px)
    print("wrote panorama", path, "mean", round(float(px.mean()), 3))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    clean()
    A = build(arg("--zones", "dispatch").split(","))
    if arg("--preview"):
        preview(A, arg("--preview"))
    if arg("--bake") == "dyn":
        bake_dyn(A, int(arg("--spp", "128")))
    elif arg("--bake"):
        bake(A, arg("--bake"), int(arg("--res", "2048")), int(arg("--spp", "128")))
    if arg("--pano"):
        c = [float(v) for v in arg("--at", None, 3)]
        panorama(A, "", c, arg("--pano"), int(arg("--spp", "64")))
