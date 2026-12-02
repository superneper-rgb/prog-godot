# THE CRYSTAL-BACK for the game (2026-11-30): takes the straight model build.py saved, rigs it, bakes its look and writes it to assets/swamp/crystalback/.
#   rig     one flat skeleton (no bone has a parent; enemies/crystalback_view.gd poses every bone in model space each frame): 20 spine bones down the body 0.8 m apart, the
#           head, the jaw (on its hinge), each eye (it looks about), each upper and lower lid (on the eye's centre: they blink), each gill flap with its spines (they flare and
#           breathe). The body is weighted along its length between the two nearest spine bones; plates, crystals and fins ride rigidly on the spine where they sit.
#   bake    the skin (body, skull and jaw) to colour and normal maps; everything else to its vertex colours (its colour with the occlusion in it, roughness in alpha). The
#           crystals keep their colour, with how far along the body they sit in alpha (the light runs up them); the eyes keep their iris coordinates (the shader draws the iris).
#   export  crystalback.glb (five meshes: Body, Head, Parts, Crystals, Eyes, and the skeleton) and its maps, crystalback_body.png / _body_n.png / _head.png / _head_n.png.
# Run headless after build.py "none":
#   "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup --python tools/crystalback/rig.py -- F:/prog-godot-cache/crystalback F:/prog-godot/assets/swamp/crystalback
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix

ARGS = sys.argv[sys.argv.index("--") + 1:]
CACHE, OUT = ARGS[0], ARGS[1]
QUICK = "quick" in ARGS            # small maps, few samples (a look at the rig, not the ship)
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=os.path.join(CACHE, "crystalback_straight.blend"))
scene = bpy.context.scene
dg = bpy.context.evaluated_depsgraph_get()

# (as build.py has them)
BODY_END = 16.0
M = -0.05
EYE_C = Vector((0.84, 17.15, M + 0.55))
JAW_HINGE = Vector((0.0, 16.35, M - 0.1))


def G(v):
    """a Blender point in the game's axes (y up, the snout toward -z)"""
    return (round(v.x, 4), round(v.z, 4), round(-v.y, 4))


# ---- the modifiers made real --------------------------------------------------------------------------------------------------------------------------------------------
meshes = [o for o in scene.objects if o.type == "MESH"]
for o in meshes:
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    o.modifiers.clear()
    o.data = me
OBJ = {o.name: o for o in meshes}
print("parts:", sorted(OBJ))

# ---- the skeleton --------------------------------------------------------------------------------------------------------------------------------------------------------------
SPINE = [(f"spine{i:02d}", 0.8 * i) for i in range(20)]       # 0 .. 15.2
KNOTS = SPINE + [("head", BODY_END)]
PIV = {"head": Vector((0, BODY_END, 0)), "jaw": JAW_HINGE.copy()}
for n, s in SPINE:
    PIV[n] = Vector((0, s, 0))
AXES = {}
for sd, sn in ((-1, "L"), (1, "R")):
    c0 = Vector((sd * EYE_C.x, EYE_C.y, EYE_C.z))
    nrm = Vector((sd * 0.75, 0.0, 0.66)).normalized()
    centre = c0 - nrm * 0.075
    g = (nrm + Vector((0, 0.5, 0))).normalized()
    b_ = (Vector((0, 0, 1)) - g * g.z).normalized()
    a_ = b_.cross(g)
    if a_.y < 0:
        a_ = -a_
    PIV["eye_" + sn] = centre
    PIV["lidup_" + sn] = centre
    PIV["lidlo_" + sn] = centre
    PIV["gill_" + sn] = Vector((sd * 0.95, 16.85, M + 0.05))
    AXES["gaze_" + sn] = g
    AXES["lid_" + sn] = a_
ad = bpy.data.armatures.new("CrystalbackRig")
arm = bpy.data.objects.new("CrystalbackRig", ad)
scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for n, p in PIV.items():
    b = ad.edit_bones.new(n)
    b.head = p
    b.tail = p + Vector((0, 0.3, 0))
bpy.ops.object.mode_set(mode="OBJECT")


def tent(y):
    """the two spine knots either side of y, weighted by nearness"""
    if y <= KNOTS[0][1]:
        return [(KNOTS[0][0], 1.0)]
    for (n0, s0), (n1, s1) in zip(KNOTS, KNOTS[1:]):
        if y <= s1:
            f = (y - s0) / (s1 - s0)
            return [(n0, 1.0 - f), (n1, f)]
    return [(KNOTS[-1][0], 1.0)]


def groups(o, names):
    return {n: (o.vertex_groups.get(n) or o.vertex_groups.new(name=n)) for n in names}


def weigh_rigid(o, bone):
    vg = groups(o, [bone])[bone]
    vg.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")


def islands(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.verts.ensure_lookup_table()
    seen = set()
    out = []
    for v in bm.verts:
        if v.index in seen:
            continue
        stack = [v]
        seen.add(v.index)
        isl = []
        while stack:
            u = stack.pop()
            isl.append(u.index)
            for e in u.link_edges:
                w = e.other_vert(u)
                if w.index not in seen:
                    seen.add(w.index)
                    stack.append(w)
        out.append(isl)
    bm.free()
    return out


def weigh_along(o, per_island, anchor="mid"):
    vg = groups(o, [n for n, _ in KNOTS])
    vs = o.data.vertices
    if not per_island:
        for v in vs:
            for n, w in tent(v.co.y):
                vg[n].add([v.index], w, "REPLACE")
        return []
    anchors = []
    for isl in islands(o):
        if anchor == "root":      # (a crystal rides where it grows out of the back, not where its tip leans)
            y = min((vs[i] for i in isl), key=lambda v: v.co.z).co.y
        else:
            y = sum(vs[i].co.y for i in isl) / len(isl)
        anchors.append((isl, y))
        for n, w in tent(y):
            vg[n].add(isl, w, "REPLACE")
    return anchors


weigh_along(OBJ["Body"], False)
weigh_along(OBJ["Plates"], True)
weigh_along(OBJ["Fins"], True)
crys_anchor = weigh_along(OBJ["Crystals"], True, "root")
for n in ("Skull", "HeadPlates", "Gills", "Teeth", "Gums"):
    weigh_rigid(OBJ[n], "head")
for n in ("Jaw", "TeethLo", "GumsLo"):
    weigh_rigid(OBJ[n], "jaw")
for sn in "LR":
    weigh_rigid(OBJ["GillFlap_" + sn], "gill_" + sn)
    weigh_rigid(OBJ["GillSpines_" + sn], "gill_" + sn)
    weigh_rigid(OBJ["Eye_" + sn], "eye_" + sn)
    weigh_rigid(OBJ["LidUp_" + sn], "lidup_" + sn)
    weigh_rigid(OBJ["LidLo_" + sn], "lidlo_" + sn)

# ---- the bake -------------------------------------------------------------------------------------------------------------------------------------------------------------
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 8 if QUICK else 48
scene.render.bake.margin = 8
TEX = 512 if QUICK else 1024


def only(objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]


def bake_into(objs, img, kind):
    """every material on objs writes into img through its active image node"""
    for o in objs:
        for ms in o.material_slots:
            nt = ms.material.node_tree
            node = nt.nodes.get("BakeTarget") or nt.nodes.new("ShaderNodeTexImage")
            node.name = "BakeTarget"
            node.image = img
            nt.nodes.active = node
    only(objs)
    if kind == "COLOR":
        bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"}, target="IMAGE_TEXTURES", use_clear=True)
    else:
        bpy.ops.object.bake(type="NORMAL", normal_space="TANGENT", target="IMAGE_TEXTURES", use_clear=True)


def pin_uv(o):
    """the procedural skin reads the loft's own UV by name, so the bake layout can be another map"""
    for ms in o.material_slots:
        for nd in ms.material.node_tree.nodes:
            if nd.type == "UV_MAP" and nd.uv_map == "":
                nd.uv_map = "UVMap"


body, skull, jaw = OBJ["Body"], OBJ["Skull"], OBJ["Jaw"]
for o in (body, skull, jaw):
    pin_uv(o)
    if "BakeUV" not in o.data.uv_layers:
        o.data.uv_layers.new(name="BakeUV")
    src = o.data.uv_layers["UVMap"].data
    dst = o.data.uv_layers["BakeUV"].data
    for i in range(len(src)):
        u, v = src[i].uv
        if o is skull:
            u = u * 0.5
        elif o is jaw:
            u = 0.5 + u * 0.5
        dst[i].uv = (u, v)
    o.data.uv_layers.active = o.data.uv_layers["BakeUV"]
MAPS = {}
for key, objs, w, h in (("body", [body], TEX, TEX * 2), ("head", [skull, jaw], TEX * 2, TEX)):
    for kind in ("COLOR", "NORMAL"):
        nm = f"crystalback_{key}" + ("" if kind == "COLOR" else "_n")
        img = bpy.data.images.new(nm, w, h, alpha=False, float_buffer=False, is_data=(kind == "NORMAL"))
        if kind == "NORMAL":
            img.colorspace_settings.name = "Non-Color"
        bake_into(objs, img, kind)
        img.filepath_raw = os.path.join(OUT, nm + ".png")
        img.file_format = "PNG"
        img.save()
        MAPS[nm] = img
        print("baked", nm)

# everything else: its colour into a vertex colour (occlusion and all); roughness in alpha
ROUGH = {"Plates": 0.55, "Gills": 0.55, "HeadPlates": 0.45, "Teeth": 0.3, "TeethLo": 0.3, "Gums": 0.25, "GumsLo": 0.25, "Fins": 0.35}
for sn in "LR":
    ROUGH.update({"GillFlap_" + sn: 0.55, "GillSpines_" + sn: 0.45, "LidUp_" + sn: 0.55, "LidLo_" + sn: 0.55})
vparts = [OBJ[n] for n in ROUGH]
for o in vparts:
    a = o.data.color_attributes.get("Bake") or o.data.color_attributes.new("Bake", "FLOAT_COLOR", "POINT")
    o.data.color_attributes.active_color = a
    o.data.attributes.active_color = a
    o.data.attributes.render_color_index = o.data.attributes.active_color_index
only(vparts)
bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"}, target="VERTEX_COLORS", use_clear=True)
for o in vparts:
    a = o.data.color_attributes["Bake"]
    r = ROUGH[o.name]
    for d in a.data:
        c = d.color
        d.color = (c[0], c[1], c[2], r)
print("baked parts")
# the crystals: how far along it each one grows, in alpha
cr = OBJ["Crystals"]
col = cr.data.color_attributes["Col"]
for isl, y in crys_anchor:
    for i in isl:
        c = col.data[i].color
        col.data[i].color = (c[0], c[1], c[2], y / BODY_END)
cr.data.color_attributes.active_color = col
cr.data.attributes.render_color_index = cr.data.attributes.active_color_index

# ---- one mesh per material, on the skeleton, and out ---------------------------------------------------------------------------------------------------------------------
def join(name, objs):
    only(objs)
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = name
    o.data.name = name
    return o


def one_mat(o, name):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    for p in o.data.polygons:
        p.material_index = 0
    while len(o.data.materials) > 0:
        o.data.materials.pop()
    o.data.materials.append(m)


head = join("Head", [skull, jaw])
head.data.uv_layers.remove(head.data.uv_layers["UVMap"])
body.data.uv_layers.remove(body.data.uv_layers["UVMap"])
body.name = body.data.name = "Body"
parts = join("Parts", vparts)
for nm in [a.name for a in parts.data.color_attributes if a.name != "Bake"]:
    parts.data.color_attributes.remove(parts.data.color_attributes[nm])
parts.data.color_attributes.active_color = parts.data.color_attributes["Bake"]
parts.data.attributes.render_color_index = parts.data.attributes.active_color_index
for uv in list(parts.data.uv_layers):
    parts.data.uv_layers.remove(uv)
cr.name = cr.data.name = "Crystals"
for uv in list(cr.data.uv_layers):
    cr.data.uv_layers.remove(uv)
eyes = join("Eyes", [OBJ["Eye_L"], OBJ["Eye_R"]])
for o, mn in ((body, "Skin"), (head, "HeadSkin"), (parts, "Parts"), (cr, "Crystal"), (eyes, "Eye")):
    one_mat(o, mn)
    o.parent = arm
    am = o.modifiers.new("Rig", "ARMATURE")
    am.object = arm
    print(o.name, "verts", len(o.data.vertices), "tris", sum(len(p.vertices) - 2 for p in o.data.polygons))
for o in list(scene.objects):
    if o.type not in ("MESH", "ARMATURE"):
        bpy.data.objects.remove(o)
only([arm, body, head, parts, cr, eyes])
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "crystalback.glb"), export_format="GLB", use_selection=True, export_apply=False, export_skins=True,
                          export_animations=False, export_tangents=True, export_normals=True, export_texcoords=True, export_materials="PLACEHOLDER",
                          export_vertex_color="ACTIVE", export_yup=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(CACHE, "crystalback_rig.blend"))
# the pivots and axes the view needs, in the game's axes
for n in ("head", "jaw", "eye_L", "eye_R", "gill_L", "gill_R"):
    print("PIV", n, G(PIV[n]))
for n, a in AXES.items():
    print("AXIS", n, (round(a.x, 4), round(a.z, 4), round(-a.y, 4)))
print("RIG DONE")
