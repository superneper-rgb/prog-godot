## Shared constants, landmarks, and Blender mesh helpers for Lord Caliber.
## Blender space: right-handed, Z up, metres, facing -Y, character left = +X (exports to Godot Y up, facing +Z).
import bpy, bmesh, math, os
import numpy as np
from mathutils import Vector

CACHE_DIR = "F:/prog-godot-cache/lord_caliber"
ASSET_DIR = "F:/prog-godot/assets/lord_caliber"
COL_NAME = "COL_LordCaliber"

# ---------------------------------------------------------------- proportions (metres, Z up)
HEIGHT = 1.240
Z_SOLE = 0.000
Z_ANKLE = 0.115
Z_KNEE = 0.275
Z_CROTCH = 0.440
Z_HIP = 0.495
Z_BELT = 0.565
Z_WAIST = 0.595
Z_ARMPIT = 0.745
Z_SHOULDER = 0.832
Z_NECK_BASE = 0.880
Z_NECK_TOP = 0.945

# Head landmarks (facing -Y)
HEAD_CY = -0.006          # head center Y
Z_CHIN = 0.922
Z_MOUTH = 0.986
Z_NOSE_TIP = 1.034
Z_EYE = 1.074
Z_BROW = 1.099
Z_HAIRLINE = 1.150
Z_HEAD_TOP = 1.208

# Eyeball centers (left = +X; right = -X)
EYE_X = 0.0365
EYE_Y = -0.0890
EYE_Z = Z_EYE
EYE_R = 0.0150
EYE_L = Vector((EYE_X, EYE_Y, EYE_Z))
EYE_R_POS = Vector((-EYE_X, EYE_Y, EYE_Z))

# Jaw pivot (TMJ below ears)
JAW_PIVOT = Vector((0.0, -0.022, 1.032))
JAW_TIP = Vector((0.0, -0.106, 0.930))

# Arm rest geometry (A-pose, 38 deg out from -Z)
ARM_J = Vector((0.194, 0.008, Z_SHOULDER))
ARM_ANG = math.radians(38.0)
ARM_DIR = Vector((math.sin(ARM_ANG), 0.0, -math.cos(ARM_ANG)))
ARM_E1 = Vector((math.cos(ARM_ANG), 0.0, math.sin(ARM_ANG)))   # outward-up perpendicular in XZ
ARM_E2 = Vector((0.0, -1.0, 0.0))                               # forward (-Y)
L_UPPER = 0.175
L_FORE = 0.155
L_WRIST = L_UPPER + L_FORE     # 0.330
L_PALM = 0.068
FINGER_LEN = [0.052, 0.058, 0.054, 0.044]  # index, middle, ring, pinky
FINGER_RAD = [0.0088, 0.0092, 0.0086, 0.0076]


def ensure_col(name=COL_NAME):
    c = bpy.data.collections.get(name)
    if not c:
        c = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(c)
    return c


def drop(name):
    o = bpy.data.objects.get(name)
    if o:
        me = o.data
        bpy.data.objects.remove(o, do_unlink=True)
        if me and me.users == 0:
            if isinstance(me, bpy.types.Mesh):
                bpy.data.meshes.remove(me)
            elif isinstance(me, bpy.types.Armature):
                bpy.data.armatures.remove(me)


def clear_collection(name=COL_NAME):
    c = bpy.data.collections.get(name)
    if not c:
        return
    for o in list(c.objects):
        drop(o.name)


def obj_from_bm(bm, name, subsurf=0, col_name=COL_NAME):
    """Create a smooth-shaded mesh object from bmesh, preserving all material_index slots through Catmull-Clark subsurf."""
    drop(name)
    me = bpy.data.meshes.new(name)
    max_mat = max((f.material_index for f in bm.faces), default=0)
    for k in range(max_mat + 1):
        me.materials.append(None)
    bm.normal_update()
    bm.to_mesh(me)
    ob = bpy.data.objects.new(name, me)
    ensure_col(col_name).objects.link(ob)
    if subsurf > 0:
        md = ob.modifiers.new("ss", 'SUBSURF')
        md.levels = subsurf
        md.render_levels = subsurf
        dg = bpy.context.evaluated_depsgraph_get()
        me2 = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
        ob.modifiers.clear()
        ob.data = me2
        bpy.data.meshes.remove(me)
        me2.name = name
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def edit_bm(ob, fn):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    res = fn(bm)
    max_mat = max((f.material_index for f in bm.faces), default=0)
    while len(ob.data.materials) <= max_mat:
        ob.data.materials.append(None)
    bm.normal_update()
    bm.to_mesh(ob.data)
    bm.free()
    ob.data.update()
    return res


def sup(c, e):
    return math.copysign(abs(c) ** (2.0 / e), c)


def smooth01(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3.0 - 2.0 * t)


def np_sstep(t):
    t = np.clip(t, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def np_gauss(x, z, cx, cz, sx, sz):
    return np.exp(-(((x - cx) / sx) ** 2 + ((z - cz) / sz) ** 2))


def np_gauss2(x, z, cx, cz, sx, sz):
    return np_gauss(np.abs(x), z, cx, cz, sx, sz)


def get_coords(ob):
    n = len(ob.data.vertices)
    co = np.empty(n * 3, dtype=np.float64)
    ob.data.vertices.foreach_get("co", co)
    return co.reshape(n, 3)


def set_coords(ob, co):
    ob.data.vertices.foreach_set("co", np.asarray(co, dtype=np.float64).ravel())
    ob.data.update()


def ring_ellipse(n, cx, cy, z, rx, ry_front, ry_back, exp=2.0, z_tilt=0.0):
    """Superellipse horizontal ring in Blender space. j=0 is front (-Y), j=n/4 is left (+X), j=n/2 is back (+Y)."""
    pts = []
    for j in range(n):
        th = 2.0 * math.pi * j / n
        cs = sup(math.cos(th), exp)   # +1 at front (-Y), -1 at back (+Y)
        sn = sup(math.sin(th), exp)   # +1 at left (+X), -1 at right (-X)
        ry = ry_front if cs >= 0.0 else ry_back
        pts.append(Vector((cx + rx * sn, cy - ry * cs, z + z_tilt * cs)))
    return pts


def bridge_rings(bm, a, b, skip=()):
    n = len(a)
    out = []
    for i in range(n):
        if i in skip:
            continue
        try:
            f = bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
            f.smooth = True
            out.append(f)
        except ValueError:
            pass
    return out


def simple_mat(name, color, rough=0.5, metal=0.0, spec=0.5):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (color[0], color[1], color[2], 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = spec
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return m
