# Builds the FOINT UNIT, the game's common attack robot (user's concept sheet, 2026-12-01; replaces the old BREAKER art): assets/objects/foint_unit.glb.
#   Bone-white armour over a near-black machine, deep FOINT red accents. A big diamond screen plate on a thin stalk for a head (two eyes on it, lit in the
#   copy's state colour: green on patrol, red while it hunts), an inverted-triangle chest with the FOINT logo, upper arms held straight out to the sides
#   (the "coat hanger" silhouette) with the forearms angling down from the elbows, a box cannon for its right hand and a three-talon claw for its left,
#   long legs in boot armour and pointed sabatons.
# Rigid parts only, one joint each (Empties whose js_name is "J_<joint>", read by enemies/creature_model.gd); enemies/foint_unit_view.gd poses them.
# Paint, wear and the bake are the worker robots' (tools/worker_bots/build_worker_bots.py, imported): one 1024 atlas, its alpha the bare-metal mask.
# Materials the game reads: worn_0 (lit, the atlas), screen_0 (the screen and the eyes: the atlas times the copy's colour A), core_0 (the core lights:
# unlit in colour A), muzzle_0 (the gun's charge bars and its bore: unlit in colour B).
#
#   Headless (never inside the user's open Blender):
#     "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup --python tools/foint_unit/build_foint_unit.py -- [--preview <dir>] [--no-export]
#   --preview renders it from the concept's angles into <dir> (a temp folder, never the project).
# Game space as the worker robots: metres, y up, the robot faces +z, its left is +x. Its gun is on its RIGHT (-x), as on the sheet.
import bpy, bmesh, math, os, shutil, sys
from mathutils import Vector, Matrix

sys.dont_write_bytecode = True      # (no __pycache__ left in tools/worker_bots)
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "worker_bots"))
import build_worker_bots as wb      # noqa: E402

lin = wb.lin
Geo = wb.Geo
box = wb.box
cyl = wb.cyl
rivet = wb.rivet
hexnut = wb.hexnut
joint = wb.joint
part = wb.part
rot_x = wb.rot_x
rot_y = wb.rot_y
rot_z = wb.rot_z

OUT = "F:/prog-godot/assets/objects/foint_unit.glb"
FONT = "F:/prog-godot/assets/fonts/Rajdhani-Bold.ttf"
TILT = math.radians(30.0)            # the head plate: 30 degrees off level, rising to the back, the screen on its top-front face (foint_unit_view.gd: SCREEN_PITCH)
PLATE = rot_x(-(math.pi * 0.5 - TILT))      # plate frame (u right, v up the plate, w out of the screen) -> game
HEAD_C = Vector((0.0, 2.13, -0.02))  # the plate's centre
EYE_UV = (0.085, -0.045)             # an eye's centre on the screen (u, v); foint_unit_view.gd reads the eye joints' rest

# the paint classes this robot adds to the worker robots' (kind, linear colour, chip amount)
wb.CLASSES.update({
    "bone": ("paint", lin("bcae92"), 1.15),
    "fred": ("paint", lin("8a2420"), 1.1),
    "gunmetal": ("steel", lin("4a4440"), 1.0),
    "screen_dim": ("screen_dim", (1.0, 1.0, 1.0), 0.0),
    "eye": ("eye", (1.0, 1.0, 1.0), 0.0),
    "core": ("muzzle", (1.0, 0.18, 0.08), 0.0),
})
wb.UV_WEIGHT = {"spine": 1.45, "head": 1.4, "wr_g": 1.3, "wr_c": 1.15, "hips": 1.1, "eye_l": 0.3, "eye_r": 0.3}
GLOW = ("muzzle", "core")
_base_paint = wb._paint_tree


def _paint_tree(nt, kind, col, amt, cls, oc):
    """the screen's dark glass and the eyes; everything else is the worker robots' paint"""
    if kind not in ("screen_dim", "eye"):
        return _base_paint(nt, kind, col, amt, cls, oc)
    s = nt.sep(oc)
    scan = nt.math("ADD", 0.8, nt.math("MULTIPLY", 0.2, nt.math("SINE", nt.math("MULTIPLY", s[2], 2 * math.pi * 150.0))))
    v = nt.math("MULTIPLY", scan, 0.1 if kind == "screen_dim" else 1.0)
    c = nt.node("ShaderNodeCombineColor")
    for i in range(3):
        nt.link(v, c.inputs[i])
    return c.outputs[0], 0.0


wb._paint_tree = _paint_tree


# ---- shapes ----------------------------------------------------------------------------------------------------------------------------------------------------------

def extrude(g, outline, layers, cls, axis="z", warp=None, smooth=True):
    """a convex outline (2D, counter-clockwise) stacked along an axis: layers [(depth, inset)], back to front.
    axis z: outline (x, y) seen from the front; x: outline (z, y) seen from the robot's left; y: outline (x, z) seen from above"""
    rs = []
    for d, ins in layers:
        o = wb.offset_poly(outline, ins) if ins > 0 else [Vector(p) for p in outline]
        ring = []
        for p in o:
            if axis == "z":
                q = (p.x, p.y, d)
            elif axis == "x":
                q = (d, p.y, p.x)
            else:
                q = (p.x, d, p.y)
            ring.append(warp(*q) if warp else q)
        rs.append(ring)
    wb.rings(g, rs, cls, smooth=smooth)


def mirror_x(pts, s):
    """an outline for side s (+1 the robot's left): mirrored and turned back to counter-clockwise for the right"""
    if s > 0:
        return pts
    return [(-x, y) for x, y in reversed(pts)]


def tube(g, path, r, cls, sides=8):
    """a round hose along a polyline"""
    P = [Vector(p) for p in path]
    rs = []
    ref = Vector((0.0, 0.0, 1.0))
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        if abs(t.dot(ref)) > 0.9:
            ref = Vector((1.0, 0.0, 0.0))
        a = t.cross(ref).normalized()
        b = t.cross(a).normalized()
        rs.append([p + (a * math.cos(k / sides * wb.TAU) + b * math.sin(k / sides * wb.TAU)) * r for k in range(sides)])
    wb.rings(g, rs, cls)


def talon(g, base, length, curl, side, w0, d0, bend=1.25, cls="bone"):
    """a curved blade from `base`: it hangs down (-y) and curls towards `curl` (a unit vector in the x/z plane), flat across `side`, tapering to a point"""
    c = Vector(curl).normalized()
    y = Vector((0.0, 1.0, 0.0))
    sv = Vector(side).normalized()
    r = length / bend
    rs = []
    n = 9
    for i in range(n + 1):
        t = i / n
        a = bend * t
        p = Vector(base) + (-y * math.sin(a) + c * (1.0 - math.cos(a))) * r
        nn = (y * math.sin(a) + c * math.cos(a)).normalized()      # towards the inside of the curl
        k = max(0.04, (1.0 - t) ** 0.85)
        d = d0 * k
        w = w0 * k
        rs.append([p + nn * d * 0.55, p + sv * w, p - nn * d, p - sv * w])
    wb.rings(g, rs, cls)


def text(g, s, height, centre, right, up, out, cls, depth=0.004, bold=0.0):
    """letters in the project's own font (Rajdhani Bold, OFL) as geometry: `height` the capitals' height, centred on `centre`, in the plane of `right` / `up`, raised along `out`"""
    cu = bpy.data.curves.new("txt", "FONT")
    cu.body = s
    cu.font = bpy.data.fonts.load(FONT, check_existing=True)
    cu.size = 1.0
    cu.resolution_u = 3
    cu.extrude = 0.5
    cu.offset = bold
    ob = bpy.data.objects.new("txt", cu)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.update()
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    bm = bmesh.new()
    bm.from_mesh(ev.to_mesh())
    ev.to_mesh_clear()
    bpy.data.objects.remove(ob, do_unlink=True)
    lo = Vector((min(v.co.x for v in bm.verts), min(v.co.y for v in bm.verts)))
    hi = Vector((max(v.co.x for v in bm.verts), max(v.co.y for v in bm.verts)))
    k = height / (hi.y - lo.y)
    mid = (lo + hi) * 0.5
    R = Vector(right).normalized()
    U = Vector(up).normalized()
    O = Vector(out).normalized()
    for v in bm.verts:
        x, y, z = v.co
        v.co = Vector(centre) + R * ((x - mid.x) * k) + U * ((y - mid.y) * k) + O * (z * depth / 0.5 * 0.5 + depth * 0.5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    g.take(bm, cls, False)
    return (hi.x - lo.x) * k


def plate_pt(u, v, w):
    return HEAD_C + PLATE @ Vector((u, v, w))


# ---- the robot -------------------------------------------------------------------------------------------------------------------------------------------------------

def build_hips():
    joint("hips", (0.0, 1.0, 0.0))
    g = Geo()
    box(g, (0.0, 1.03, -0.01), (0.15, 0.085, 0.11), "gunmetal", bevel=0.02)
    cyl(g, (-0.27, 0.98, 0.0), (0.27, 0.98, 0.0), 0.042, "gunmetal", sides=12)
    for s in (1, -1):
        cyl(g, (s * 0.2, 0.98, 0.0), (s * 0.27, 0.98, 0.0), 0.072, "gunmetal", sides=14, bevel=0.008)
        hexnut(g, (s * 0.27, 0.98, 0.0), (s, 0, 0), 0.03, 0.014)
        box(g, (s * 0.165, 1.04, 0.035), (0.028, 0.085, 0.1), "bone", bevel=0.012, rot=rot_z(s * 0.28))       # the hip plates either side
    # the core: a housing on the front of the pelvis, three lights in a dark slot; a bone guard under it
    box(g, (0.0, 1.1, 0.1), (0.078, 0.068, 0.04), "gunmetal", bevel=0.012)
    box(g, (0.0, 1.1, 0.136), (0.056, 0.054, 0.006), "dark", bevel=0.002)
    extrude(g, [(-0.045, 0.93), (0.045, 0.93), (0.075, 1.03), (-0.075, 1.03)], [(0.02, 0.0), (0.105, 0.0), (0.125, 0.012)], "bone")
    part("hips", g)
    gl = Geo()
    for k in (-1, 0, 1):
        box(gl, (0.0, 1.1 + k * 0.03, 0.142), (0.043, 0.009, 0.005), "core", bevel=0.002)
    part("hips", gl, "hips_core")
    joint("m_core", (0.0, 1.1, 0.16), "hips")


def build_spine():
    joint("spine", (0.0, 1.12, 0.0), "hips")
    g = Geo()
    # the waist: a stack of discs, two rams up its back
    for y0, y1, r in ((1.11, 1.17, 0.088), (1.17, 1.19, 0.07), (1.19, 1.25, 0.09), (1.25, 1.27, 0.072), (1.27, 1.34, 0.095)):
        cyl(g, (0.0, y0, -0.01), (0.0, y1, -0.01), r, "gunmetal", sides=14, bevel=0.006)
    for s in (1, -1):
        cyl(g, (s * 0.085, 1.13, -0.07), (s * 0.11, 1.38, -0.06), 0.017, "steel", sides=8)
    # the chest's dark frame, wider at the top, ribbed on its sides
    box(g, (0.0, 1.57, -0.03), (0.22, 0.23, 0.13), "gunmetal", bevel=0.025, top=(1.25, 1.0))
    for k in range(3):
        for s in (1, -1):
            box(g, (s * 0.25, 1.46 + k * 0.09, -0.03), (0.02, 0.018, 0.11), "dark", bevel=0.004)
    # the bone shell: an inverted triangle across the front, a bar over the top from shoulder to shoulder
    chest = [(-0.035, 1.36), (0.035, 1.36), (0.36, 1.73), (0.37, 1.8), (-0.37, 1.8), (-0.36, 1.73)]
    extrude(g, chest, [(-0.07, 0.02), (-0.05, 0.0), (0.13, 0.0), (0.165, 0.028)], "bone")
    box(g, (0.0, 1.81, -0.04), (0.33, 0.035, 0.105), "bone", bevel=0.014)
    for x, y in ((-0.3, 1.77), (0.3, 1.77), (0.0, 1.405)):
        rivet(g, (x, y, 0.166), (0, 0, 1), 0.011)
    # FOINT and its three slashes, a red triangle down at the point
    w = text(g, "FOINT", 0.066, (-0.03, 1.695, 0.165), (1, 0, 0), (0, 1, 0), (0, 0, 1), "dark", depth=0.004, bold=0.012)
    x0 = -0.03 + w * 0.5 + 0.022
    for k in range(3):
        y = 1.672 + k * 0.022
        extrude(g, [(x0, y), (x0 + 0.05, y), (x0 + 0.058, y + 0.013), (x0 + 0.008, y + 0.013)], [(0.163, 0.0), (0.169, 0.0)], "fred", smooth=False)
    extrude(g, [(0.0, 1.405), (0.095, 1.58), (-0.095, 1.58)], [(0.163, 0.0), (0.169, 0.0)], "fred", smooth=False)
    # the shoulder sockets at the chest's top corners, the collar round the neck
    for s in (1, -1):
        cyl(g, (s * 0.3, 1.76, 0.0), (s * 0.41, 1.76, 0.0), 0.058, "gunmetal", sides=14, bevel=0.006)
    cyl(g, (0.0, 1.82, -0.03), (0.0, 1.86, -0.03), 0.08, "gunmetal", sides=16, bevel=0.008)
    # the back: a dark pack with a column of core lights down it, hoses to the waist
    box(g, (0.0, 1.53, -0.19), (0.14, 0.22, 0.06), "gunmetal", bevel=0.018)
    box(g, (0.0, 1.53, -0.25), (0.05, 0.18, 0.006), "dark", bevel=0.002)
    for s in (1, -1):
        tube(g, [(s * 0.2, 1.44, -0.12), (s * 0.19, 1.34, -0.13), (s * 0.13, 1.24, -0.1), (s * 0.09, 1.18, -0.07)], 0.022, "dark", 8)
        tube(g, [(s * 0.24, 1.66, 0.05), (s * 0.3, 1.6, 0.07), (s * 0.31, 1.5, 0.04), (s * 0.22, 1.42, 0.02)], 0.02, "dark", 8)
    part("spine", g)
    gl = Geo()
    for k in range(5):
        box(gl, (0.0, 1.4 + k * 0.065, -0.255), (0.035, 0.012, 0.004), "core", bevel=0.002)
    for s in (1, -1):
        box(gl, (s * 0.225, 1.555, 0.105), (0.022, 0.03, 0.006), "core", bevel=0.003)
    part("spine", gl, "spine_core")
    joint("m_back", (0.0, 1.53, -0.27), "spine")


def build_head():
    joint("neck", (0.0, 1.8, -0.03), "spine")
    g = Geo()
    cyl(g, (0.0, 1.8, -0.03), (0.0, 2.0, -0.03), 0.04, "gunmetal", sides=12)
    for y in (1.85, 1.9, 1.95):
        cyl(g, (0.0, y - 0.012, -0.03), (0.0, y + 0.012, -0.03), 0.054, "gunmetal", sides=12, bevel=0.005)
    for s in (1, -1):
        tube(g, [(s * 0.052, 1.82, -0.05), (s * 0.06, 1.9, -0.06), (s * 0.045, 1.99, -0.05)], 0.011, "dark", 6)
    part("neck", g)
    joint("head", (0.0, 2.0, -0.03), "neck")
    g = Geo()
    box(g, (0.0, 2.035, -0.03), (0.06, 0.04, 0.065), "gunmetal", bevel=0.012)
    cyl(g, (-0.075, 2.03, -0.03), (0.075, 2.03, -0.03), 0.022, "steel", sides=10)
    # the plate: a diamond (a square stood on its corner), a thick bone rim round a recessed screen
    R = 0.42
    Ri = 0.27
    gp = Geo()
    extrude(gp, [(0.0, -R), (R, 0.0), (0.0, R), (-R, 0.0)], [(-0.038, 0.02), (-0.028, 0.0), (0.012, 0.0)], "bone")
    corners = [(0.0, -1.0), (1.0, 0.0), (0.0, 1.0), (-1.0, 0.0)]
    for i in range(4):
        a = corners[i]
        b = corners[(i + 1) % 4]
        extrude(gp, [(a[0] * R, a[1] * R), (b[0] * R, b[1] * R), (b[0] * Ri, b[1] * Ri), (a[0] * Ri, a[1] * Ri)], [(0.01, 0.0), (0.04, 0.0), (0.048, 0.008)], "bone")
    for u, v in ((0.0, -0.37), (0.37, 0.0), (0.0, 0.37), (-0.37, 0.0)):
        gp.tiny_now = True
        cyl(gp, (u, v, 0.046), (u, v, 0.056), 0.014, "steel", sides=8, bevel=0.004)
        gp.tiny_now = False
    gs = Geo()
    extrude(gs, [(0.0, -Ri), (Ri, 0.0), (0.0, Ri), (-Ri, 0.0)], [(0.011, 0.0), (0.014, 0.0)], "screen_dim", smooth=False)
    for gg in (gp, gs):
        for v in gg.bm.verts:
            v.co = plate_pt(*v.co)
    part("head", g)
    part("head", gp, "head_plate")
    part("head", gs, "head_screen")
    joint("m_screen", tuple(plate_pt(0.0, 0.0, 0.02)), "head")
    # the eyes: one joint each (foint_unit_view.gd narrows and slants them in the plate's plane)
    for t, s in (("l", 1), ("r", -1)):
        c = plate_pt(s * EYE_UV[0], EYE_UV[1], 0.016)
        joint("eye_" + t, tuple(c), "head")
        ge = Geo()
        extrude(ge, [(-0.052, -0.022), (0.052, -0.022), (0.052, 0.022), (-0.052, 0.022)], [(0.0, 0.0), (0.003, 0.0)], "eye", smooth=False)
        for v in ge.bm.verts:
            v.co = plate_pt(s * EYE_UV[0] + v.co.x, EYE_UV[1] + v.co.y, 0.016 + v.co.z)
        part("eye_" + t, ge)


def build_arm(s):
    """s = -1 the gun arm (the robot's right), +1 the claw arm (its left)"""
    k = "g" if s < 0 else "c"
    sh = (s * 0.36, 1.76, 0.0)
    el = (s * 0.7, 1.75, 0.0)
    wr = (s * 0.56, 1.3, 0.0)
    joint("sh_" + k, sh, "spine")
    joint("el_" + k, el, "sh_" + k)
    joint("wr_" + k, wr, "el_" + k)
    # the upper arm: a bone beam straight out to the side, its outer end cut to a corner
    g = Geo()
    beam = mirror_x([(0.32, 1.715), (0.66, 1.715), (0.765, 1.78), (0.725, 1.85), (0.32, 1.85)], s)
    extrude(g, beam, [(-0.068, 0.012), (-0.054, 0.0), (0.054, 0.0), (0.068, 0.012)], "bone")
    cyl(g, (sh[0], sh[1], -0.075), (sh[0], sh[1], 0.075), 0.05, "gunmetal", sides=14, bevel=0.006)
    for z in (-0.078, 0.078):
        hexnut(g, (sh[0], sh[1], z), (0, 0, 1 if z > 0 else -1), 0.024, 0.01)
    for x in (0.45, 0.6):
        rivet(g, (s * x, 1.85, 0.03), (0, 1, 0), 0.009)
        rivet(g, (s * x, 1.85, -0.03), (0, 1, 0), 0.009)
    box(g, (s * 0.52, 1.715, 0.0), (0.12, 0.012, 0.035), "gunmetal", bevel=0.006)        # the ram under the beam
    part("sh_" + k, g)
    # the forearm: a bone strut angling down and in from the elbow to the wrist, a red plate on its outside, a ram on its inside
    g = Geo()
    cyl(g, (el[0], el[1], -0.07), (el[0], el[1], 0.07), 0.052, "gunmetal", sides=14, bevel=0.006)
    for z in (-0.073, 0.073):
        hexnut(g, (el[0], el[1], z), (0, 0, 1 if z > 0 else -1), 0.022, 0.01)
    d = Vector(wr) - Vector(el)
    ang = math.atan2(d.x, -d.y)
    mid = (Vector(el) + Vector(wr)) * 0.5
    box(g, tuple(mid), (0.048, d.length * 0.5 - 0.02, 0.058), "bone", bevel=0.014, rot=rot_z(ang), top=(1.12, 1.08))
    out = Vector((math.cos(ang), math.sin(ang), 0.0)) * s
    box(g, tuple(mid + out * 0.05 + Vector((0.0, 0.03, 0.0))), (0.006, d.length * 0.3, 0.042), "fred", bevel=0.003, rot=rot_z(ang))
    cyl(g, tuple(Vector(el) - out * 0.045 + Vector((0, -0.06, 0.0))), tuple(Vector(wr) - out * 0.03 + Vector((0, 0.08, 0.0))), 0.014, "steel", sides=8)
    cyl(g, (wr[0], wr[1], -0.05), (wr[0], wr[1], 0.05), 0.042, "gunmetal", sides=12, bevel=0.005)
    part("el_" + k, g)
    if s < 0:
        build_gun(wr)
    else:
        build_claw(wr)


def build_gun(wr):
    """the box cannon: the hand itself, hanging down from the wrist (muzzle down at rest; the view aims it)"""
    x = wr[0]
    g = Geo()
    box(g, (x, 1.265, 0.0), (0.05, 0.035, 0.055), "gunmetal", bevel=0.008)
    box(g, (x, 1.16, 0.0), (0.115, 0.08, 0.13), "bone", bevel=0.018)                   # the housing at the wrist
    box(g, (x, 0.93, 0.0), (0.105, 0.16, 0.118), "bone", bevel=0.016)                  # the body
    box(g, (x + 0.09, 0.98, 0.0), (0.035, 0.15, 0.075), "gunmetal", bevel=0.01)          # the dark block on its inside
    for sx in (1, -1):
        box(g, (x + sx * 0.106, 0.93, 0.0), (0.006, 0.085, 0.07), "dark", bevel=0.002)    # the windows of the charge bars
    box(g, (x, 1.02, 0.12), (0.07, 0.05, 0.004), "fred", bevel=0.002)
    box(g, (x, 1.2, 0.132), (0.035, 0.045, 0.008), "steel", bevel=0.003)                 # a rail
    # the barrel: a square tube with a thick lip and a real bore
    box(g, (x, 0.72, 0.0), (0.072, 0.06, 0.075), "gunmetal", bevel=0.012)
    box(g, (x, 0.635, 0.0), (0.082, 0.032, 0.085), "gunmetal", bevel=0.012)
    box(g, (x, 0.601, 0.0), (0.05, 0.002, 0.052), "dark", bevel=0.0)
    for sy in (1.12, 0.82):
        for sz in (-1, 1):
            rivet(g, (x - 0.116, sy, sz * 0.085), (-1, 0, 0), 0.01)
    part("wr_g", g)
    gl = Geo()
    for sx in (1, -1):
        for kk in range(5):
            box(gl, (x + sx * 0.11, 0.87 + kk * 0.03, 0.0), (0.004, 0.008, 0.058), "muzzle", bevel=0.0)
    box(gl, (x, 0.5975, 0.0), (0.038, 0.0015, 0.04), "muzzle", bevel=0.0)
    part("wr_g", gl, "wr_g_glow")
    joint("muzzle", (x, 0.58, 0.0), "wr_g")


def build_claw(wr):
    x = wr[0]
    g = Geo()
    box(g, (x, 1.2, 0.0), (0.082, 0.095, 0.088), "bone", bevel=0.016, top=(0.9, 0.9))
    box(g, (x + 0.084, 1.2, 0.0), (0.005, 0.065, 0.055), "fred", bevel=0.002)
    box(g, (x, 1.09, 0.0), (0.07, 0.032, 0.1), "gunmetal", bevel=0.01)
    part("wr_c", g)
    # three talons along the front-back, curling in towards the body; a thumb on the inside curling out against them
    for i, z in enumerate((-0.068, 0.0, 0.068)):
        base = (x + 0.008, 1.07, z)
        joint("tal_%d" % i, base, "wr_c")
        gt = Geo()
        cyl(gt, (base[0], base[1], z - 0.03), (base[0], base[1], z + 0.03), 0.032, "gunmetal", sides=10, bevel=0.004)
        talon(gt, (base[0], base[1] - 0.012, z), 0.38 - abs(z) * 0.6, (-1.0, 0.0, z * 1.6), (0.0, 0.0, 1.0), 0.026, 0.07)
        part("tal_%d" % i, gt)
    base = (x - 0.062, 1.09, 0.03)
    joint("tal_t", base, "wr_c")
    gt = Geo()
    cyl(gt, (base[0], base[1], 0.005), (base[0], base[1], 0.055), 0.028, "gunmetal", sides=10, bevel=0.004)
    talon(gt, (base[0], base[1] - 0.012, 0.03), 0.24, (1.0, 0.0, 0.25), (0.0, 0.0, 1.0), 0.022, 0.055)
    part("tal_t", gt)


def build_leg(s):
    t = "l" if s > 0 else "r"
    hip = Vector((s * 0.17, 0.98, 0.0))
    knee = Vector((s * 0.2, 0.64, 0.02))
    ank = Vector((s * 0.23, 0.16, 0.0))
    joint("th_" + t, tuple(hip), "hips")
    joint("kn_" + t, tuple(knee), "th_" + t)
    joint("ft_" + t, tuple(ank), "kn_" + t)
    # thigh: a dark ram frame, a bone plate on its front
    g = Geo()
    d = knee - hip
    a = math.atan2(d.x, -d.y)
    m = (hip + knee) * 0.5
    box(g, tuple(m), (0.05, d.length * 0.5, 0.058), "gunmetal", bevel=0.012, rot=rot_z(a))
    cyl(g, tuple(hip + Vector((0, -0.03, -0.065))), tuple(knee + Vector((0, 0.06, -0.06))), 0.016, "steel", sides=8)
    box(g, tuple(m + Vector((s * 0.012, 0.03, 0.058))), (0.046, 0.115, 0.024), "bone", bevel=0.01, rot=rot_z(a) @ rot_x(-0.08), top=(1.15, 1.0))
    box(g, tuple(m + Vector((s * 0.055, 0.0, 0.0))), (0.012, 0.1, 0.045), "bone", bevel=0.006, rot=rot_z(a))
    part("th_" + t, g)
    # shin: the knee block and a boot of bone armour flaring down to the ankle, a red plate on its front, a raised F on it
    g = Geo()
    cyl(g, (knee.x - 0.075, knee.y, knee.z), (knee.x + 0.075, knee.y, knee.z), 0.052, "gunmetal", sides=12, bevel=0.006)
    box(g, (knee.x, knee.y + 0.015, 0.09), (0.085, 0.085, 0.065), "bone", bevel=0.018, rot=rot_x(0.22), top=(0.7, 0.62))
    cx = s * 0.215
    shin = [(-0.12, 0.17), (0.14, 0.17), (0.16, 0.29), (0.09, 0.6), (-0.07, 0.6), (-0.11, 0.42)]

    def flare(x, y, z):
        f = 1.28 - 0.4 * min(1.0, max(0.0, (y - 0.17) / 0.43))
        return (cx + (x - cx) * f, y, z)
    extrude(g, shin, [(cx - 0.078, 0.014), (cx - 0.064, 0.0), (cx + 0.064, 0.0), (cx + 0.078, 0.014)], "bone", axis="x", warp=flare)
    e0 = Vector((0.152, 0.32))
    e1 = Vector((0.108, 0.53))
    nrm = Vector((e1.y - e0.y, -(e1.x - e0.x))).normalized()
    if nrm.x < 0:
        nrm = -nrm
    inner = (cx - s * 0.062, cx + s * 0.004)
    lo_x, hi_x = min(inner), max(inner)
    extrude(g, [tuple(e0), tuple(e0 + nrm * 0.008), tuple(e1 + nrm * 0.008), tuple(e1)], [(lo_x, 0.0), (hi_x, 0.0)], "fred", axis="x", smooth=False)
    up = Vector((0.0, e1.y - e0.y, e1.x - e0.x)).normalized()
    outv = Vector((0.0, nrm.y, nrm.x))
    fc = Vector(((lo_x + hi_x) * 0.5, (e0.y + e1.y) * 0.5, (e0.x + e1.x) * 0.5)) + outv * 0.008
    text(g, "F", 0.07, tuple(fc), (1, 0, 0), tuple(up), tuple(outv), "bone", depth=0.003, bold=0.02)
    rivet(g, (cx + s * 0.065, 0.5, 0.0), (s, 0, 0), 0.01)
    part("kn_" + t, g)
    # foot: a long pointed sabaton, toe turned a little out
    g = Geo()
    cyl(g, (ank.x - 0.065, ank.y, 0.0), (ank.x + 0.065, ank.y, 0.0), 0.045, "gunmetal", sides=12, bevel=0.005)
    turn = rot_y(s * 0.22)

    def warp(x, y, z):
        f = 1.0 - 0.72 * min(1.0, max(0.0, (z - 0.04) / 0.34))
        p = Vector((x * f, y, z))
        p = turn @ p
        return (p.x + ank.x, p.y, p.z)
    sab = [(-0.16, 0.0), (0.5, 0.0), (0.07, 0.17), (-0.09, 0.17), (-0.16, 0.08)]
    extrude(g, sab, [(-0.105, 0.012), (-0.092, 0.0), (0.092, 0.0), (0.105, 0.012)], "bone", axis="x", warp=warp)
    spur = [(-0.27, 0.0), (-0.12, 0.0), (-0.12, 0.09)]
    extrude(g, spur, [(-0.045, 0.0), (-0.035, 0.0), (0.035, 0.0), (0.045, 0.0)], "bone", axis="x", warp=warp)
    sole = [(-0.155, -0.002), (0.44, -0.002), (0.37, 0.025), (-0.15, 0.025)]
    extrude(g, sole, [(-0.098, 0.0), (0.098, 0.0)], "gunmetal", axis="x", warp=warp)
    part("ft_" + t, g)


def build():
    build_hips()
    build_spine()
    build_head()
    build_arm(-1)
    build_arm(1)
    build_leg(1)
    build_leg(-1)


# ---- materials, preview, export ----------------------------------------------------------------------------------------------------------------------------------------

def game_materials(atlas):
    mats = wb.game_materials(atlas)
    c = bpy.data.materials.new("core_0")
    c.use_nodes = True
    c.use_backface_culling = True
    b = c.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.0, 0.0, 0.0, 1.0)
    b.inputs["Emission Color"].default_value = (1.0, 0.12, 0.05, 1.0)
    b.inputs["Emission Strength"].default_value = 0.0      # (the game lights it in the copy's colour A)
    mats["core"] = c
    return mats


def assign(objs, mats):
    for o in objs:
        cls = o["cls"].split(",")
        for i, c in enumerate(cls):
            o.data.materials[i] = mats["screen"] if c in ("screen_dim", "eye") else (mats["muzzle"] if c == "muzzle" else (mats["core"] if c == "core" else mats["worn"]))


def preview(mats, on, red=True):
    wb.preview_shading(mats, on)
    col = (1.0, 0.1, 0.05, 1.0) if red else (0.2, 1.0, 0.35, 1.0)
    mats["core"].node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = col
    mats["core"].node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 3.0 if on else 0.0
    if on:
        nt = mats["screen"].node_tree
        mx = nt.nodes.get("pv_e")
        if mx is not None:
            [s for s in mx.inputs if s.name == "B" and s.type == "RGBA"][0].default_value = col
        nt.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 4.0
        mats["muzzle"].node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 2.0


def run(preview_dir=None, do_export=True):
    wb.clear_scene()
    build()
    objs = [o for o in wb.PARTS if not all(c in GLOW for c in o["cls"].split(","))]
    wb.unwrap(objs)
    atlas = wb.bake("foint_unit", objs)
    mats = game_materials(atlas)
    assign(wb.PARTS, mats)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in wb.PARTS)
    # the atlas is saved once, where the exporter reads it (a second save to another path finds no image data: Blender reloads it from the new path)
    os.makedirs(wb.SCRATCH, exist_ok=True)
    atlas.filepath_raw = os.path.join(wb.SCRATCH, "foint_unit.png")
    atlas.file_format = "PNG"
    atlas.save()
    if preview_dir:
        os.makedirs(preview_dir, exist_ok=True)
        shutil.copyfile(os.path.join(wb.SCRATCH, "foint_unit.png"), os.path.join(preview_dir, "foint_unit_atlas.png"))
        preview(mats, True)
        look = (0.0, 1.2, 0.0)
        wb.render_preview(os.path.join(preview_dir, "fu_front.png"), (0.0, 1.35, 4.6), look, (700, 900), 45)
        wb.render_preview(os.path.join(preview_dir, "fu_q3.png"), (-2.6, 1.7, 3.6), look, (700, 900), 45)
        wb.render_preview(os.path.join(preview_dir, "fu_side.png"), (4.6, 1.35, 0.0), look, (700, 900), 45)
        wb.render_preview(os.path.join(preview_dir, "fu_back.png"), (1.4, 1.6, -4.3), look, (700, 900), 45)
        wb.render_preview(os.path.join(preview_dir, "fu_head.png"), (-0.5, 2.5, 1.3), (0.0, 2.05, 0.0), (800, 600), 50)
        wb.render_preview(os.path.join(preview_dir, "fu_hands.png"), (0.0, 1.1, 2.0), (0.0, 1.05, 0.0), (1000, 600), 40)
        preview(mats, False)
        for n in ("PvCam", "PvKey", "PvFill", "PvRim", "PvFloor"):
            o = bpy.data.objects.get(n)
            if o is not None:
                bpy.data.objects.remove(o, do_unlink=True)
    if do_export:
        wb.export(OUT)
    print("foint_unit:", {"parts": len(wb.PARTS), "joints": len(wb.J), "tris": tris}, flush=True)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    pdir = argv[argv.index("--preview") + 1] if "--preview" in argv else None
    run(pdir, "--no-export" not in argv)
