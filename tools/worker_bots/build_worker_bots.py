# Builds the three warehouse worker robots of FOINT WAREHOUSE (user's concepts, F:/prog-godot-cache/worker_bots/concept_*.png, approved 2026-11-23):
#   PALLET JACK   assets/objects/worker_pallet_jack.glb    mustard body, a steel pallet-jack mast on its back, a cargo claw and a gun arm
#   TICKET PUNCH  assets/objects/worker_ticket_punch.glb   teal coffin slab, a ticket slot for a mouth, a stamp hand and a gun arm with an orange ring
#   BUMPER        assets/objects/worker_bumper.glb         red bell with a cap brim, a cream bumper ring, a buffer fist and a gun arm
# Rigid parts only: every mesh hangs on one joint (an Empty whose custom property js_name is "J_<joint>", which enemies/creature_model.gd reads), so any number of them is a
# handful of draws (enemies/worker_bot_view.gd poses the joints). The worn paint is baked into one 1024 map per robot: paint colour, chipped edges to bare steel, rust round the
# chips, grime in the hollows, from the real edges (Cycles bevel and AO in the bake). The map's alpha is the bare-metal mask (1 = paint, 0.25 = bare steel; never under 0.25,
# because Godot's "fix alpha border" import step repaints near-transparent pixels): the game's batch shader (kind 6) turns it into metalness and roughness per pixel.
# Materials the game reads: worn_0 (lit, the map), screen_0 (the CRT eye: the map's scanlines times the copy's colour A), muzzle_0 (unlit in the copy's colour B).
#
#   Headless (never inside the user's open Blender: a bad export froze it once):
#     "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup --python tools/worker_bots/build_worker_bots.py -- [--only jack|punch|bumper] [--preview <dir>] [--no-export]
#   --preview renders each robot from the concept's angle (and a back view) into <dir> (a temp folder, never the project).
# Written in the game's space: metres, y up, the robot faces +z, its left is +x. Blender's is (x, -z, y), converted when a mesh is made.
import bpy, bmesh, math, os, sys, random
import numpy as np
from mathutils import Vector, Matrix

ROOT = "F:/prog-godot/assets/objects/"
SCRATCH = "F:/prog-godot-cache/tmp/worker_bots"      # the baked maps on their way into the glbs (scratch, never the project)
MAP = 1024
TAU = math.pi * 2


def lin(hexs):
    c = [int(hexs[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(((v + 0.055) / 1.055) ** 2.4 if v > 0.04045 else v / 12.92 for v in c)


def G(p):
    return Vector((p[0], -p[2], p[1]))


# ---- the paint classes: what the bake paints on a face ----------------------------------------------------------------------------------------------------------------
# kind: paint (a coat over steel, chipped at the edges), steel (bare worn steel, rust on its edges), dark (holes, the slot, the bore), screen (the CRT), wood, paper, muzzle (glow)
CLASSES = {
    "yellow": ("paint", lin("c28d26"), 1.0),
    "orange": ("paint", lin("d9622a"), 1.1),
    "teal": ("paint", lin("2c6e70"), 1.0),
    "teal_stripe": ("paint", lin("2c6e70"), 1.0),      # the white diagonal stripe is painted over it
    "cream": ("paint", lin("d3c8a6"), 1.15),
    "red": ("paint", lin("9e2f26"), 1.35),
    "steel": ("steel", lin("a29c95"), 1.0),
    "steel_dark": ("steel", lin("7d7872"), 1.0),
    "dark": ("dark", lin("0c0b0a"), 0.0),
    "screen": ("screen", (1.0, 1.0, 1.0), 0.0),
    "wood": ("wood", lin("8a6a44"), 0.0),
    "paper": ("paper", lin("e2dbc2"), 0.0),
    "muzzle": ("muzzle", (1.0, 0.35, 0.05), 0.0),
}

J = {}         # joint name -> (Empty, game-space position)
UV_WEIGHT = {"body": 1.75, "hand_r": 1.35, "jaw": 1.2, "crate": 0.75, "ticket0": 0.5, "ticket1": 0.5, "ticket2": 0.5}      # texel density against the rest
PARTS = []     # mesh objects


def joint(name, pos, parent=None):
    e = bpy.data.objects.new("J_" + name, None)
    e.empty_display_size = 0.03
    e["js_name"] = "J_" + name
    bpy.context.scene.collection.objects.link(e)
    pw = J[parent][1] if parent else (0.0, 0.0, 0.0)
    if parent:
        e.parent = J[parent][0]
    e.location = G((pos[0] - pw[0], pos[1] - pw[1], pos[2] - pw[2]))
    J[name] = (e, tuple(pos))
    return e


# ---- geometry, in game space ------------------------------------------------------------------------------------------------------------------------------------------

class Geo:
    """One part's geometry in game space: a bmesh, and the paint class of every face (by material index)."""

    def __init__(self):
        self.bm = bmesh.new()
        self.cls = []
        self.tiny = self.bm.faces.layers.int.new("tiny")      # nuts, rivets, pins: they share a small patch of the map (see unwrap)
        self.tiny_now = False

    def ci(self, cls):
        if cls not in self.cls:
            self.cls.append(cls)
        return self.cls.index(cls)

    def take(self, src, cls, smooth=True):
        """append bmesh `src` (game space) with paint class `cls`"""
        mi = self.ci(cls)
        vm = {}
        for v in src.verts:
            vm[v] = self.bm.verts.new(v.co)
        for f in src.faces:
            try:
                nf = self.bm.faces.new([vm[v] for v in f.verts])
            except ValueError:
                continue
            nf.material_index = mi
            nf.smooth = smooth
            nf[self.tiny] = 1 if self.tiny_now else 0
        src.free()


def _bevel(bm, off, segs=2, min_angle=0.5):
    if off <= 0.0:
        return
    bm.edges.ensure_lookup_table()
    es = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > min_angle]
    if es:
        bmesh.ops.bevel(bm, geom=es, offset=off, offset_type="OFFSET", segments=segs, profile=0.5, affect="EDGES", clamp_overlap=True)


def _place(bm, rot, at):
    m = Matrix.Translation(Vector(at)) @ (rot.to_4x4() if rot is not None else Matrix.Identity(4))
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)


def rot_x(a):
    return Matrix.Rotation(a, 3, "X")


def rot_y(a):
    return Matrix.Rotation(a, 3, "Y")


def rot_z(a):
    return Matrix.Rotation(a, 3, "Z")


def box(g, c, h, cls, bevel=0.012, segs=1, rot=None, top=None, smooth=True):
    """a box at c with half extents h; top = (sx, sz): the top face's size against the bottom's"""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2.0)
    for v in bm.verts:
        x, y, z = v.co
        if top and y > 0:
            x *= top[0]
            z *= top[1]
        v.co = Vector((x * h[0], y * h[1], z * h[2]))
    _bevel(bm, bevel, segs)
    _place(bm, rot, c)
    g.take(bm, cls, smooth)


def cyl(g, a, b, r, cls, sides=14, bevel=0.006, r2=None, caps=True, segs=1):
    """a cylinder (or a cone, r2) from a to b"""
    a = Vector(a)
    b = Vector(b)
    d = b - a
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=caps, cap_tris=False, segments=sides, radius1=r, radius2=r if r2 is None else r2, depth=d.length)
    _bevel(bm, bevel, segs, 0.7)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    _place(bm, q.to_matrix(), (a + b) * 0.5)
    g.take(bm, cls)


def hexnut(g, c, axis, r, t, cls="steel"):
    """a hex nut / bolt head: r across corners, t thick, along `axis` from c outward"""
    c = Vector(c)
    ax = Vector(axis).normalized()
    g.tiny_now = True
    cyl(g, c, c + ax * t, r, cls, sides=6, bevel=min(0.003, r * 0.2), segs=1)
    g.tiny_now = False


def rivet(g, c, axis, r, cls="steel"):
    c = Vector(c)
    ax = Vector(axis).normalized()
    g.tiny_now = True
    cyl(g, c - ax * 0.004, c + ax * r * 0.55, r, cls, sides=8, bevel=r * 0.4, segs=1)
    g.tiny_now = False


def pin(g, c, axis, r, ln, cls="steel", disc=0.0):
    """a joint pin through a joint along `axis` (unit): the pin, a round side plate on each end if `disc`, and a hex nut on each end"""
    c = Vector(c)
    ax = Vector(axis).normalized()
    g.tiny_now = disc <= 0.0
    cyl(g, c - ax * ln * 0.5, c + ax * ln * 0.5, r, cls, sides=12, bevel=0.004)
    g.tiny_now = False
    e = ln * 0.5
    if disc > 0.0:
        for sg in (1, -1):
            cyl(g, c + ax * sg * (e - 0.016), c + ax * sg * e, disc, cls, sides=16, bevel=0.004)
    hexnut(g, c + ax * e, ax, r * 1.05, r * 0.55)
    hexnut(g, c - ax * e, -ax, r * 1.05, r * 0.55)


def rings(g, rs, cls, caps=(True, True), smooth=True, recalc=True):
    """a closed surface through rings of points (each ring a list of game-space points, the same count); caps close the first and last ring"""
    bm = bmesh.new()
    vv = [[bm.verts.new(Vector(p)) for p in ring] for ring in rs]
    n = len(rs[0])
    for i in range(len(rs) - 1):
        for k in range(n):
            k2 = (k + 1) % n
            try:
                bm.faces.new([vv[i][k], vv[i][k2], vv[i + 1][k2], vv[i + 1][k]])
            except ValueError:
                pass
    if caps[0]:
        bm.faces.new(list(reversed(vv[0])))
    if caps[-1]:
        bm.faces.new(vv[-1])
    if caps[0] and caps[-1] and recalc:      # (an open surface keeps its winding: a lathe profile walked counter-clockwise in (r, y) faces out)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    g.take(bm, cls, smooth)


def lathe(g, prof, cls, sides=28, c=(0, 0, 0), warp=None, caps=(True, True)):
    """revolve a profile [(radius, y)] round the y axis through c (walk it counter-clockwise in (r, y): up the outside, down the inside); warp(x, y, z, i, a) -> (x, y, z) bends it"""
    rs = []
    for i, (r, y) in enumerate(prof):
        ring = []
        for k in range(sides):
            a = TAU * k / sides
            p = (c[0] + math.sin(a) * r, c[1] + y, c[2] + math.cos(a) * r)
            if warp:
                p = warp(p[0], p[1], p[2], i, a)
            ring.append(p)
        rs.append(ring)
    rings(g, rs, cls, caps, recalc=False)


def arc_sweep(g, prof, cls, a0, a1, steps, warp=None):
    """a closed profile [(radius, y)] swept round the y axis from angle a0 to a1 (0 = +z, the front), ends closed; warp(x, y, z, i, a)"""
    rs = []
    for k in range(steps + 1):
        a = a0 + (a1 - a0) * k / steps
        ring = []
        for i, (r, y) in enumerate(prof):
            p = (math.sin(a) * r, y, math.cos(a) * r)
            if warp:
                p = warp(p[0], p[1], p[2], i, a)
            ring.append(p)
        rs.append(ring)
    rings(g, rs, cls)


def offset_poly(pts, d):
    """a convex polygon (2D, counter-clockwise) moved in by d"""
    out = []
    n = len(pts)
    for i in range(n):
        p0 = Vector(pts[i - 1])
        p1 = Vector(pts[i])
        p2 = Vector(pts[(i + 1) % n])
        d1 = (p1 - p0).normalized()
        d2 = (p2 - p1).normalized()
        n1 = Vector((-d1.y, d1.x))
        n2 = Vector((-d2.y, d2.x))
        m = (n1 + n2)
        k = d / max(0.2, 1.0 + n1.dot(n2))
        out.append(p1 + m * k)
    return out


def slab(g, outline, layers, cls, warp=None):
    """a slab whose front outline (x, y, counter-clockwise seen from the front) is stacked along z: layers [(z, inset)]; back to front"""
    rs = []
    for z, ins in layers:
        o = offset_poly(outline, ins) if ins > 0 else [Vector(p) for p in outline]
        ring = [(p.x, p.y, z) for p in o]
        if warp:
            ring = [warp(*p) for p in ring]
        rs.append(ring)
    rings(g, rs, cls)


def sweep(g, path, w, d, cls, side=(0, 0, 1)):
    """a square tube w (in the path's plane) by d (along `side`) along a polyline"""
    sv = Vector(side).normalized()
    rs = []
    P = [Vector(p) for p in path]
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        nrm = t.cross(sv).normalized()
        rs.append([p + nrm * sx * w * 0.5 + sv * sz * d * 0.5 for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    rings(g, rs, cls)


def quad(g, c, hx, hy, normal, cls, up=(0, 1, 0)):
    """a flat rectangle facing `normal`"""
    n = Vector(normal).normalized()
    u = Vector(up)
    x = u.cross(n).normalized()
    y = n.cross(x).normalized()
    c = Vector(c)
    bm = bmesh.new()
    vs = [bm.verts.new(c + x * sx * hx + y * sy * hy) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    f = bm.faces.new(vs)
    f.normal_update()
    if f.normal.dot(n) < 0:
        f.normal_flip()
    g.take(bm, cls, False)


def part(jname, g, name=None):
    """the mesh of `g` on joint `jname`: vertices made relative to the joint and turned into Blender's space"""
    jo, jp = J[jname]
    off = Vector(jp)
    for v in g.bm.verts:
        v.co = G(v.co - off)
    me = bpy.data.meshes.new(name or ("%s_%d" % (jname, len(PARTS))))
    g.bm.to_mesh(me)
    g.bm.free()
    me.set_sharp_from_angle(angle=math.radians(38))
    for c in g.cls:
        me.materials.append(bake_mat(c))
    ob = bpy.data.objects.new(me.name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.parent = jo
    ob["cls"] = ",".join(g.cls)
    ob["uvw"] = UV_WEIGHT.get(jname, 1.0) * (0.6 if "screen" in g.cls else 1.0)
    PARTS.append(ob)
    return ob


# ---- the bake materials: procedural paint, wear, rust and grime, emitted so the bake takes the colour as it is --------------------------------------------------------------

BAKE_IMG = {}
BAKE_MATS = {}
MASK_PASS = [False]


class NT:
    def __init__(self, mat):
        self.t = mat.node_tree
        for n in list(self.t.nodes):
            self.t.nodes.remove(n)

    def node(self, kind, **kw):
        n = self.t.nodes.new(kind)
        for k, v in kw.items():
            setattr(n, k, v)
        return n

    def link(self, a, b):
        self.t.links.new(a, b)

    def _in(self, sock, v):
        if isinstance(v, (int, float)):
            sock.default_value = v
        elif isinstance(v, tuple):
            sock.default_value = v if len(v) == 4 or len(sock.default_value) == 3 else (*v, 1.0)
        else:
            self.link(v, sock)

    def math(self, op, a, b=0.0, clamp=False):
        n = self.node("ShaderNodeMath", operation=op, use_clamp=clamp)
        self._in(n.inputs[0], a)
        self._in(n.inputs[1], b)
        return n.outputs[0]

    def mr(self, v, a, b, c=0.0, d=1.0, smooth=True):
        n = self.node("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP" if smooth else "LINEAR", clamp=True)
        self._in(n.inputs[0], v)
        n.inputs[1].default_value = a
        n.inputs[2].default_value = b
        n.inputs[3].default_value = c
        n.inputs[4].default_value = d
        return n.outputs[0]

    def mix(self, fac, a, b, blend="MIX"):
        n = self.node("ShaderNodeMix", data_type="RGBA", blend_type=blend, clamp_factor=True)
        self._in(n.inputs[0], fac)
        self._in([s for s in n.inputs if s.name == "A" and s.type == "RGBA"][0], a)
        self._in([s for s in n.inputs if s.name == "B" and s.type == "RGBA"][0], b)
        return [s for s in n.outputs if s.type == "RGBA"][0]

    def rgb(self, c):
        n = self.node("ShaderNodeRGB")
        n.outputs[0].default_value = (*c, 1.0)
        return n.outputs[0]

    def noise(self, vec, scale, detail=6.0, rough=0.6, distort=0.0):
        n = self.node("ShaderNodeTexNoise", noise_dimensions="3D")
        self._in(n.inputs["Vector"], vec)
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = rough
        n.inputs["Distortion"].default_value = distort
        return n.outputs["Fac"]

    def sep(self, vec):
        n = self.node("ShaderNodeSeparateXYZ")
        self.link(vec, n.inputs[0])
        return n.outputs


def _paint_tree(nt, kind, col, amt, cls, oc):
    """the colour and the bare-metal mask of a face of this class. oc: object-space coordinates (Blender axes: x, -z_game, y_game)."""
    geo = nt.node("ShaderNodeNewGeometry")

    def edge_at(radius, lo, hi):
        bev = nt.node("ShaderNodeBevel", samples=12)
        bev.inputs["Radius"].default_value = radius
        dot = nt.node("ShaderNodeVectorMath", operation="DOT_PRODUCT")
        nt.link(bev.outputs["Normal"], dot.inputs[0])
        nt.link(geo.outputs["Normal"], dot.inputs[1])
        return nt.mr(nt.math("SUBTRACT", 1.0, dot.outputs["Value"]), lo, hi)
    ao = nt.node("ShaderNodeAmbientOcclusion", samples=16, only_local=True)
    ao.inputs["Distance"].default_value = 0.05
    open_ = nt.mr(ao.outputs["AO"], 0.72, 0.97)                    # 1 out in the open, 0 in a hollow
    cav = nt.math("SUBTRACT", 1.0, nt.mr(ao.outputs["AO"], 0.4, 0.97))
    edge = nt.math("MULTIPLY", edge_at(0.012, 0.004, 0.05), open_)          # the very edge
    wide = nt.math("MULTIPLY", edge_at(0.04, 0.003, 0.05), open_)           # a band in from it
    n1 = nt.noise(oc, 6.0, 8.0, 0.62, 0.4)
    n2 = nt.noise(oc, 34.0, 4.0, 0.55)
    n3 = nt.noise(oc, 1.8, 3.0, 0.5)
    n4 = nt.noise(oc, 16.0, 6.0, 0.7, 0.8)
    up = nt.sep(geo.outputs["Normal"])[2]                         # world z (up in Blender): the undersides are darker and dirtier
    under = nt.mr(up, -0.2, -0.9)
    # scratches: the edges of long thin Voronoi cells (short straight streaks), only where a second noise allows
    stretch = nt.node("ShaderNodeMapping")
    nt.link(oc, stretch.inputs["Vector"])
    stretch.inputs["Scale"].default_value = (45.0, 45.0, 3.0)
    stretch.inputs["Rotation"].default_value = (0.5, 0.3, 0.8)
    vor = nt.node("ShaderNodeTexVoronoi", feature="DISTANCE_TO_EDGE", voronoi_dimensions="3D")
    nt.link(stretch.outputs[0], vor.inputs["Vector"])
    vor.inputs["Scale"].default_value = 1.0
    scratch = nt.mr(vor.outputs["Distance"], 0.03, 0.0)
    scratch = nt.math("MULTIPLY", scratch, nt.mr(nt.noise(oc, 3.0, 2.0, 0.5), 0.56, 0.66))
    if kind == "paint":
        # chips: along the edges and in from them, broken up by noise; scattered ones in the open faces; a rust halo round each
        field = nt.math("ADD", nt.math("MULTIPLY", edge, 0.4 * amt), nt.math("MULTIPLY", wide, 0.3 * amt))
        field = nt.math("ADD", field, nt.math("MULTIPLY", nt.math("SUBTRACT", n1, 0.5), 2.6))
        field = nt.math("ADD", field, nt.math("MULTIPLY", nt.math("SUBTRACT", n4, 0.5), 1.4))
        speck = nt.math("MULTIPLY", nt.mr(n2, 0.64, 0.68), nt.mr(n1, 0.5 - 0.06 * amt, 0.58))
        field = nt.math("ADD", field, nt.math("MULTIPLY", speck, 0.75 * amt))
        field = nt.math("ADD", field, 0.12)
        chip = nt.mr(field, 0.62, 0.65)
        halo = nt.math("SUBTRACT", nt.mr(field, 0.5, 0.64), chip, True)
        tone = nt.math("ADD", 0.84, nt.math("MULTIPLY", nt.math("SUBTRACT", n3, 0.5), 0.55))
        tone = nt.math("SUBTRACT", tone, nt.math("MULTIPLY", nt.mr(n4, 0.4, 0.7), 0.1))
        paint = nt.mix(tone, (0.0, 0.0, 0.0), nt.rgb(col))
        if cls == "teal_stripe":
            # the white stripe: a diagonal band across the upper left of the front (object space: x across, y = -z_game, z = up from the joint)
            sx = nt.sep(oc)
            u = nt.math("SUBTRACT", sx[2], nt.math("MULTIPLY", sx[0], 0.9))      # (lines of equal u rise to the right at about 42 degrees, as in the concept)
            band = nt.math("MULTIPLY", nt.mr(u, 0.81, 0.82), nt.mr(u, 0.895, 0.885))
            band = nt.math("MULTIPLY", band, nt.mr(sx[0], 0.0, -0.03))
            band = nt.math("MULTIPLY", band, nt.mr(sx[1], -0.04, -0.09))      # the front only
            paint = nt.mix(band, paint, nt.mix(tone, (0.0, 0.0, 0.0), lin("d8d4c6")))
        # the very edge rubbed pale, light scratches across the faces; the chips dark steel with a ring of rust
        paint = nt.mix(nt.math("MULTIPLY", edge, 0.18), paint, (0.9, 0.85, 0.72), "SCREEN")
        paint = nt.mix(nt.math("MULTIPLY", scratch, 0.18), paint, (0.7, 0.66, 0.58), "SCREEN")
        steel = nt.mix(n2, lin("6a655e"), lin("a8a29a"))
        steel = nt.mix(nt.math("MULTIPLY", edge, 0.5), steel, lin("c8c2ba"))
        rust = nt.mix(n1, lin("40190a"), lin("94461a"))
        # rust creeping along the edges even where the paint holds, and round every chip
        c = nt.mix(nt.math("MULTIPLY", edge, nt.mr(n4, 0.38, 0.62, 0.0, 0.55)), paint, rust)
        c = nt.mix(nt.math("MULTIPLY", halo, 0.9), c, rust)
        c = nt.mix(chip, c, steel)
        grime = nt.math("ADD", nt.math("MULTIPLY", cav, 0.6), nt.math("MULTIPLY", under, 0.3))
        grime = nt.math("ADD", grime, nt.math("MULTIPLY", nt.mr(n3, 0.48, 0.72), 0.32))
        c = nt.mix(nt.math("MINIMUM", grime, 0.85), c, lin("1c140d"))
        streak = nt.math("MULTIPLY", nt.mr(nt.noise(oc, 5.0, 2.0, 0.4), 0.55, 0.75), nt.math("MULTIPLY", cav, 0.7))
        c = nt.mix(streak, c, lin("4a2510"))
        mask = chip
    elif kind == "steel":
        # dark worked steel, rust creeping in from the hollows and along some edges, the very edges rubbed bright
        base = nt.mix(n3, (col[0] * 0.7, col[1] * 0.7, col[2] * 0.7), (col[0] * 1.2, col[1] * 1.15, col[2] * 1.1))
        base = nt.mix(nt.mr(n2, 0.35, 0.65), base, (col[0] * 1.15, col[1] * 1.12, col[2] * 1.1))
        rustf = nt.math("ADD", nt.math("MULTIPLY", wide, 0.45), nt.math("MULTIPLY", cav, 0.8))
        rustf = nt.math("ADD", rustf, nt.math("MULTIPLY", nt.math("SUBTRACT", n1, 0.5), 1.5))
        rustm = nt.mr(rustf, 0.62, 0.8)
        rust = nt.mix(n2, lin("5e2c12"), lin("a5521f"))
        c = nt.mix(nt.math("MULTIPLY", rustm, 0.85), base, rust)
        c = nt.mix(nt.math("MULTIPLY", scratch, 0.35), c, lin("8c867e"))
        bright = nt.math("MULTIPLY", edge, nt.mr(n4, 0.3, 0.5))
        c = nt.mix(bright, c, lin("d0c9c0"))
        c = nt.mix(nt.math("MULTIPLY", cav, 0.75), c, lin("15110e"))
        mask = nt.math("SUBTRACT", 1.0, nt.math("MULTIPLY", rustm, 0.8), True)
    elif kind == "wood":
        st = nt.node("ShaderNodeMapping")
        nt.link(oc, st.inputs["Vector"])
        st.inputs["Scale"].default_value = (2.0, 2.0, 40.0)
        gr = nt.noise(st.outputs[0], 3.0, 6.0, 0.6, 1.5)
        c = nt.mix(nt.mr(gr, 0.35, 0.65), (col[0] * 0.6, col[1] * 0.55, col[2] * 0.5), col)
        c = nt.mix(nt.math("MULTIPLY", cav, 0.9), c, lin("1a120a"))
        c = nt.mix(nt.math("MULTIPLY", edge, 0.5), c, (col[0] * 1.3, col[1] * 1.25, col[2] * 1.2))
        mask = 0.0
    elif kind == "paper":
        sx = nt.sep(oc)
        lines = nt.node("ShaderNodeTexWave", wave_type="BANDS", bands_direction="Z")
        nt.link(oc, lines.inputs["Vector"])
        lines.inputs["Scale"].default_value = 9.0
        ink = nt.mr(lines.outputs["Fac"], 0.78, 0.82)
        c = nt.mix(nt.math("MULTIPLY", ink, 0.7), col, lin("3a3430"))
        c = nt.mix(nt.math("MULTIPLY", n1, 0.3), c, lin("a89a78"))
        mask = 0.0
    elif kind == "screen":
        gen = nt.node("ShaderNodeTexCoord").outputs["Generated"]
        s = nt.sep(gen)
        dx = nt.math("ABSOLUTE", nt.math("SUBTRACT", s[0], 0.5))
        dz = nt.math("ABSOLUTE", nt.math("SUBTRACT", s[2], 0.5))
        rr = nt.math("MAXIMUM", nt.math("POWER", dx, 3.0), nt.math("POWER", dz, 3.0))
        vign = nt.mr(rr, 0.0, 0.125, 1.0, 0.35)                  # bright in the middle, dim in the corners of the tube
        scan = nt.math("ADD", 0.78, nt.math("MULTIPLY", 0.22, nt.math("SINE", nt.math("MULTIPLY", s[2], 2 * math.pi * 14.0))))
        v = nt.math("MULTIPLY", vign, scan)
        hot = nt.mr(nt.math("ADD", nt.math("POWER", nt.math("SUBTRACT", s[0], 0.36), 2.0), nt.math("POWER", nt.math("SUBTRACT", s[2], 0.66), 2.0)), 0.0, 0.03, 0.35, 0.0)
        v = nt.math("ADD", v, hot)
        c = nt.node("ShaderNodeCombineColor")
        for i in range(3):
            nt.link(v, c.inputs[i])
        c = c.outputs[0]
        mask = 0.0
    else:      # dark
        c = nt.mix(nt.math("MULTIPLY", n2, 0.5), col, (col[0] * 2.0, col[1] * 2.0, col[2] * 2.0))
        mask = 0.0
    return c, mask


def bake_mat(cls):
    if cls in BAKE_MATS:
        return BAKE_MATS[cls]
    kind, col, amt = CLASSES[cls]
    m = bpy.data.materials.new("bake_" + cls)
    m.use_nodes = True
    m.use_backface_culling = True
    nt = NT(m)
    out = nt.node("ShaderNodeOutputMaterial")
    oc = nt.node("ShaderNodeTexCoord").outputs["Object"]
    if kind == "muzzle":
        em = nt.node("ShaderNodeEmission")
        em.inputs["Color"].default_value = (*col, 1.0)
        nt.link(em.outputs[0], out.inputs["Surface"])
    else:
        c, mask = _paint_tree(nt, kind, col, amt, cls, oc)
        e_col = nt.node("ShaderNodeEmission", name="e_col")
        nt._in(e_col.inputs["Color"], c)
        e_mask = nt.node("ShaderNodeEmission", name="e_mask")
        if isinstance(mask, float):
            e_mask.inputs["Color"].default_value = (mask, mask, mask, 1.0)
        else:
            cm = nt.node("ShaderNodeCombineColor")
            for i in range(3):
                nt.link(mask, cm.inputs[i])
            nt.link(cm.outputs[0], e_mask.inputs["Color"])
        nt.link(e_col.outputs[0], out.inputs["Surface"])
        img = nt.node("ShaderNodeTexImage", name="bake_target")
        nt.t.nodes.active = img
    BAKE_MATS[cls] = m
    return m


# ---- shared limbs ---------------------------------------------------------------------------------------------------------------------------------------------------------

def leg(s, hip, knee_y, ankle_y, bar, foot, cls_leg="steel", knee_guard=None, shin_guard=None, heel_tab=False):
    """a two-segment leg on side s (+1 left, -1 right): flat bars with a pin at the hip, the knee and the ankle; a flat foot.
    hip (x, y, z); bar (w, d); foot (half w, half h, half l, z offset of its centre from the ankle)"""
    t = "l" if s > 0 else "r"
    x, hy, z = hip
    joint("thigh_" + t, (x, hy, z))
    joint("shin_" + t, (x, knee_y, z))
    joint("foot_" + t, (x, ankle_y, z))
    bw, bd = bar
    g = Geo()
    box(g, (x, (hy + knee_y) * 0.5, z), (bw * 0.5, (hy - knee_y) * 0.5 + bw * 0.4, bd * 0.5), cls_leg, bevel=min(bw, bd) * 0.22)
    pin(g, (x, hy, z), (1, 0, 0), bd * 0.3, bw + 0.05, disc=bd * 0.5)
    pin(g, (x, knee_y, z), (1, 0, 0), bd * 0.28, bw + 0.05, disc=bd * 0.55)
    if knee_guard:
        box(g, (x, knee_y + 0.045, z + bd * 0.5 + 0.012), (bw * 0.65, 0.05, 0.014), knee_guard, bevel=0.008)
    part("thigh_" + t, g)
    g = Geo()
    box(g, (x, (knee_y + ankle_y) * 0.5, z), (bw * 0.45, (knee_y - ankle_y) * 0.5 + bw * 0.3, bd * 0.45), cls_leg, bevel=min(bw, bd) * 0.2)
    if shin_guard:
        sg_y0, sg_y1 = shin_guard[1]
        box(g, (x, (sg_y0 + sg_y1) * 0.5, z), (bw * 0.62, (sg_y1 - sg_y0) * 0.5, bd * 0.62), shin_guard[0], bevel=0.01)
    part("shin_" + t, g)
    fw, fh, fl, fz = foot
    g = Geo()
    box(g, (x, fh, z + fz), (fw, fh, fl), "steel", bevel=0.016, top=(0.92, 0.9))
    box(g, (x, fh * 2 + 0.012, z + fz + fl * 0.82), (fw * 0.8, 0.012, fl * 0.15), "steel", bevel=0.006)      # the toe plate
    for sx in (-1, 1):      # the ankle bracket: two cheeks the shin's pin runs through
        box(g, (x + sx * (bw * 0.5 + 0.012), ankle_y * 0.75 + fh * 0.5, z), (0.008, ankle_y * 0.5, bd * 0.6), "steel", bevel=0.004)
        for k in (-1, 1):
            rivet(g, (x + sx * fw * 0.92, fh * 1.6, z + fz + k * fl * 0.6), (sx, 0.4, 0), 0.008)
    pin(g, (x, ankle_y, z), (1, 0, 0), bd * 0.28, bw + 0.06, disc=bd * 0.42)
    if heel_tab:
        box(g, (x, fh * 2 + 0.045, z + fz - fl + 0.01), (fw * 0.85, 0.05, 0.008), "steel", bevel=0.004)
    part("foot_" + t, g)


def gun_arm(sh, el, wr, r_bar, barrel_r, cls_upper="steel", ring=False, flat_bar=False):
    """the left arm (+x): a shoulder pin, an upper arm, the elbow, and a forearm that is a short gun barrel hanging down (-y) from the elbow; the muzzle at its end"""
    joint("uarm_l", sh, "body")
    joint("farm_l", el, "uarm_l")
    joint("muzzle", (wr[0], wr[1] - 0.005, wr[2]), "farm_l")
    g = Geo()
    if flat_bar:
        box(g, ((sh[0] + el[0]) * 0.5, (sh[1] + el[1]) * 0.5, sh[2]), (r_bar * 0.75, (sh[1] - el[1]) * 0.5 + 0.02, r_bar), cls_upper, bevel=0.008)
    else:
        cyl(g, sh, el, r_bar, cls_upper, sides=14)
        cyl(g, (sh[0], sh[1] - 0.02, sh[2]), (sh[0], sh[1] - 0.07, sh[2]), r_bar * 1.18, "steel", sides=14, bevel=0.004)      # a collar
    pin(g, sh, (1, 0, 0), r_bar * 0.8, 0.09)
    part("uarm_l", g)
    g = Geo()
    ex, ey, ez = el
    pin(g, el, (1, 0, 0), barrel_r * 0.85, barrel_r * 2.2 + 0.03)
    box(g, (ex, ey - 0.02, ez), (barrel_r * 1.15, 0.045, barrel_r * 1.15), "steel", bevel=0.01)       # the elbow block
    top = ey - 0.06
    w = wr[1]
    cyl(g, (ex, top, ez), (ex, top - 0.045, ez), barrel_r * 1.3, "steel", sides=16, bevel=0.005)      # the breech
    cyl(g, (ex, top - 0.045, ez), (ex, w + 0.06, ez), barrel_r, "steel", sides=16, bevel=0.003)
    cyl(g, (ex, w + 0.075, ez), (ex, w + 0.04, ez), barrel_r * 1.22, "steel", sides=16, bevel=0.004)   # a ring band
    ri = barrel_r * 0.78
    ro = barrel_r * 1.38
    # the muzzle: a thick ring with a real bore in it, dark inside
    lathe(g, [(ri, w + 0.04), (ri, w), (ro - 0.004, w), (ro, w + 0.004), (ro, w + 0.036), (ro - 0.004, w + 0.04)], "steel", 18, c=(ex, 0.0, ez), caps=(False, False))
    lathe(g, [(0.0, w + 0.038), (ri, w + 0.038)], "dark", 14, c=(ex, 0.0, ez), caps=(False, False))
    part("farm_l", g)
    g = Geo()
    if ring:      # the orange ring round the bore's lip (glows on the wind-up)
        lathe(g, [(ri * 1.02, w - 0.0015), (ro * 0.86, w - 0.0015)], "muzzle", 18, c=(ex, 0.0, ez), caps=(False, False))
    lathe(g, [(0.0, w + 0.03), (ri * 0.7, w + 0.03)], "muzzle", 12, c=(ex, 0.0, ez), caps=(False, False))      # the light down the bore
    part("farm_l", g, "farm_l_glow")


# ---- PALLET JACK -----------------------------------------------------------------------------------------------------------------------------------------------------------

def build_jack():
    joint("body", (0.0, 0.8, 0.0))
    g = Geo()
    # the yoke: a top slab and two cheeks, an arch between them
    box(g, (0.0, 0.965, 0.0), (0.3, 0.085, 0.2), "yellow", bevel=0.03, top=(0.97, 0.94))
    for sx in (-1, 1):
        box(g, (sx * 0.215, 0.81, 0.015), (0.085, 0.09, 0.18), "yellow", bevel=0.022)
    box(g, (0.0, 0.84, -0.13), (0.14, 0.065, 0.05), "steel_dark", bevel=0.012)           # the back plate under the arch
    cyl(g, (-0.15, 0.79, -0.04), (0.15, 0.79, -0.04), 0.03, "steel", sides=14)              # the cross tube
    for sx in (-1, 1):
        for sz in (-1, 1):
            hexnut(g, (sx * 0.24, 1.048, sz * 0.145), (0, 1, 0), 0.016, 0.01)
        hexnut(g, (sx * 0.30, 0.81, 0.1), (sx, 0, 0), 0.014, 0.008)
    box(g, (0.0, 1.052, 0.06), (0.17, 0.006, 0.06), "steel_dark", bevel=0.003)             # a hatch on the top
    # the eye: a raised housing on the front left (+x) corner
    box(g, (0.17, 0.985, 0.212), (0.095, 0.06, 0.035), "yellow", bevel=0.014)
    box(g, (0.17, 0.985, 0.244), (0.07, 0.044, 0.006), "steel_dark", bevel=0.003)
    # the claw's shoulder: a hex cap on the right (-x) side, and the gun's pin bracket on the left
    cyl(g, (-0.29, 0.93, 0.02), (-0.345, 0.93, 0.02), 0.075, "yellow", sides=6, bevel=0.01)
    hexnut(g, (-0.345, 0.93, 0.02), (-1, 0, 0), 0.03, 0.016)
    box(g, (0.31, 0.9, 0.0), (0.025, 0.055, 0.05), "steel", bevel=0.008)
    gs = Geo()
    quad(gs, (0.17, 0.985, 0.2505), 0.062, 0.038, (0, 0, 1), "screen")
    part("body", gs, "body_screen")
    # the mast: a square tube frame up the back, leaning back a little
    tilt = rot_x(-0.12)
    base = Vector((0.0, 1.0, -0.17))

    def M(p):
        return tilt @ (Vector(p) - base) + base
    path = [(-0.235, 0.98, -0.17), (-0.235, 1.41, -0.17)]
    for k in range(1, 7):
        a = k / 7 * math.pi * 0.5
        path.append((-0.175 - 0.06 * math.cos(a), 1.41 + 0.06 * math.sin(a), -0.17))
    path += [(-0.175, 1.47, -0.17), (0.175, 1.47, -0.17)]
    for k in range(1, 7):
        a = k / 7 * math.pi * 0.5
        path.append((0.175 + 0.06 * math.sin(a), 1.41 + 0.06 * math.cos(a), -0.17))
    path += [(0.235, 1.41, -0.17), (0.235, 0.98, -0.17)]
    sweep(g, [M(p) for p in path], 0.048, 0.044, "steel")
    gi = Geo()
    for xb in (-0.08, 0.08):
        box(gi, (xb, 1.235, -0.17), (0.018, 0.235, 0.016), "steel", bevel=0.006)
    box(gi, (0.0, 1.075, -0.17), (0.235, 0.02, 0.022), "steel", bevel=0.007)
    for xb in (-0.235, 0.235):
        box(gi, (xb, 1.06, -0.17), (0.035, 0.035, 0.035), "steel", bevel=0.008)      # sockets where it stands in the body
    for v in gi.bm.verts:
        v.co = M(v.co)
    g.take(gi.bm, "steel")
    part("body", g, "body")
    # legs
    for s in (1, -1):
        leg(s, (s * 0.165, 0.72, 0.0), 0.42, 0.115, (0.052, 0.07), (0.088, 0.036, 0.18, 0.06))
    # the claw arm (-x)
    sh = (-0.37, 0.93, 0.02)
    el = (-0.395, 0.79, 0.02)
    wr = (-0.4, 0.71, 0.02)
    joint("uarm_r", sh, "body")
    joint("farm_r", el, "uarm_r")
    joint("hand_r", wr, "farm_r")
    joint("jaw", (-0.4, 0.41, 0.02), "hand_r")
    joint("crate", (-0.4, 0.31, 0.02), "hand_r")
    g = Geo()
    cyl(g, sh, el, 0.042, "steel", sides=14)
    cyl(g, (sh[0], sh[1] - 0.015, sh[2]), (sh[0], sh[1] - 0.06, sh[2]), 0.05, "steel", sides=14, bevel=0.004)
    part("uarm_r", g)
    g = Geo()
    box(g, (el[0], el[1], el[2]), (0.045, 0.04, 0.045), "steel", bevel=0.012)
    pin(g, el, (1, 0, 0), 0.03, 0.12)
    cyl(g, (el[0], el[1] - 0.02, el[2]), (wr[0], wr[1] + 0.01, wr[2]), 0.036, "steel", sides=14)
    part("farm_r", g)
    g = Geo()
    cx = wr[0]
    box(g, (cx, 0.54, 0.02), (0.125, 0.13, 0.125), "orange", bevel=0.026)
    box(g, (cx, 0.685, 0.02), (0.11, 0.03, 0.11), "orange", bevel=0.018, top=(0.85, 0.85))   # the lid the arm goes into
    for sx in (-1, 1):
        box(g, (cx + sx * 0.03, 0.725, 0.02), (0.012, 0.03, 0.04), "steel", bevel=0.005)    # the clevis
    pin(g, (cx, 0.72, 0.02), (1, 0, 0), 0.02, 0.1)
    for sz in (-1, 1):
        for sy in (0.46, 0.6):
            rivet(g, (cx + 0.125, sy, 0.02 + sz * 0.09), (1, 0, 0), 0.01)
            rivet(g, (cx - 0.125, sy, 0.02 + sz * 0.09), (-1, 0, 0), 0.01)
    box(g, (cx, 0.535, 0.15), (0.085, 0.085, 0.006), "orange", bevel=0.005)               # a panel on its face
    part("hand_r", g)
    g = Geo()
    box(g, (cx, 0.37, 0.02), (0.135, 0.042, 0.14), "steel", bevel=0.016)                  # the jaw: a steel block under the claw
    for sz in (-1, 1):
        box(g, (cx, 0.322, 0.02 + sz * 0.11), (0.115, 0.012, 0.016), "steel_dark", bevel=0.004)
    part("jaw", g)
    # the crate it carries at work: slats of wood round a steel frame
    g = Geo()
    c0 = Vector((cx, 0.15, 0.02))
    h = 0.15
    for k in range(4):
        y = c0.y - h + 0.016 + k * 0.075
        for sz in (-1, 1):
            box(g, (c0.x, y + 0.02, c0.z + sz * (h - 0.01)), (h - 0.012, 0.032, 0.01), "wood", bevel=0.004)
        for sx in (-1, 1):
            box(g, (c0.x + sx * (h - 0.01), y + 0.02, c0.z), (0.01, 0.032, h - 0.012), "wood", bevel=0.004)
    box(g, (c0.x, c0.y, c0.z), (h - 0.02, h - 0.01, h - 0.02), "dark", bevel=0.0)
    box(g, (c0.x, c0.y + h - 0.012, c0.z), (h - 0.012, 0.01, h - 0.012), "wood", bevel=0.004)
    for sx in (-1, 1):
        for sz in (-1, 1):
            box(g, (c0.x + sx * (h - 0.004), c0.y, c0.z + sz * (h - 0.004)), (0.016, h + 0.004, 0.016), "steel", bevel=0.004)
    part("crate", g)
    gun_arm((0.355, 0.9, 0.0), (0.37, 0.75, 0.0), (0.37, 0.48, 0.0), 0.038, 0.038)


# ---- TICKET PUNCH ---------------------------------------------------------------------------------------------------------------------------------------------------------

def build_punch():
    joint("body", (0.0, 0.6, 0.0))
    # the coffin: narrow at the foot, widest a third of the way down, the top left corner cut off in a long slope, the right side nearly straight up to the eye
    outline = [(-0.1, 0.42), (0.1, 0.42), (0.245, 1.02), (0.215, 1.45), (-0.1, 1.45), (-0.25, 1.13)]
    g = Geo()
    slab(g, outline, [(-0.135, 0.018), (-0.12, 0.0), (0.07, 0.0), (0.14, 0.075)], "teal_stripe")      # (wide front chamfers, as the concept's facets)      # (the bake paints the white stripe across its upper left)
    # the face plate: cream, riveted, the ticket slot across it
    box(g, (0.05, 1.07, 0.143), (0.112, 0.16, 0.008), "cream", bevel=0.006)
    for sx in (-1, 1):
        for sy in (-1, 1):
            rivet(g, (0.05 + sx * 0.088, 1.07 + sy * 0.135, 0.151), (0, 0, 1), 0.012)
    box(g, (0.05, 1.09, 0.153), (0.08, 0.026, 0.009), "steel", bevel=0.005)
    box(g, (0.05, 1.09, 0.158), (0.066, 0.01, 0.008), "dark", bevel=0.0)
    # the eye box on the top left (+x) corner
    box(g, (0.15, 1.39, 0.095), (0.07, 0.065, 0.06), "teal", bevel=0.014)
    box(g, (0.15, 1.39, 0.153), (0.056, 0.051, 0.006), "steel_dark", bevel=0.003)
    # shoulders: brackets and pins at the sides; the hips' brackets low on the sides
    for sx in (-1, 1):
        box(g, (sx * 0.235, 0.98, -0.01), (0.022, 0.05, 0.05), "steel", bevel=0.008)
        box(g, (sx * 0.125, 0.6, -0.02), (0.028, 0.04, 0.045), "steel", bevel=0.007)
    for sy in (0.6, 0.78):
        for sx in (-1, 1):
            rivet(g, (sx * (0.09 + (sy - 0.42) * 0.2), sy, 0.135), (sx * 0.3, 0, 1), 0.009)
    part("body", g, "body")
    g = Geo()
    quad(g, (0.15, 1.39, 0.1595), 0.048, 0.044, (0, 0, 1), "screen")
    part("body", g, "body_screen")
    # the tickets that fly out of the slot (hidden until the view throws one)
    for i in range(3):
        joint("ticket%d" % i, (0.05, 1.09, 0.16), "body")
        g = Geo()
        box(g, (0.05, 1.09, 0.16 + 0.055), (0.045, 0.0015, 0.055), "paper", bevel=0.0, smooth=False)
        part("ticket%d" % i, g)
    for s in (1, -1):
        leg(s, (s * 0.155, 0.6, -0.02), 0.355, 0.075, (0.032, 0.04), (0.045, 0.022, 0.085, 0.03), heel_tab=True)
    # the stamp arm (-x): the hand is a big steel block with the stamp under it, hanging to the knee
    sh = (-0.275, 0.98, -0.01)
    el = (-0.29, 0.765, -0.01)
    wr = (-0.295, 0.685, -0.01)
    joint("uarm_r", sh, "body")
    joint("farm_r", el, "uarm_r")
    joint("hand_r", wr, "farm_r")
    g = Geo()
    box(g, ((sh[0] + el[0]) * 0.5, (sh[1] + el[1]) * 0.5, sh[2]), (0.02, (sh[1] - el[1]) * 0.5 + 0.025, 0.027), "steel", bevel=0.007)
    pin(g, sh, (1, 0, 0), 0.016, 0.08, disc=0.03)
    part("uarm_r", g)
    g = Geo()
    pin(g, el, (1, 0, 0), 0.015, 0.075, disc=0.028)
    box(g, (el[0], (el[1] + wr[1]) * 0.5, el[2]), (0.018, (el[1] - wr[1]) * 0.5 + 0.02, 0.024), "steel", bevel=0.006)
    part("farm_r", g)
    g = Geo()
    hx, hz = wr[0], wr[2]
    box(g, (hx, 0.66, hz), (0.03, 0.022, 0.04), "steel_dark", bevel=0.006)
    box(g, (hx, 0.535, hz), (0.085, 0.11, 0.075), "steel", bevel=0.018)       # the stamp block
    box(g, (hx, 0.415, hz), (0.07, 0.012, 0.062), "steel_dark", bevel=0.005)
    box(g, (hx, 0.36, hz), (0.058, 0.045, 0.052), "steel", bevel=0.012)        # the stamp's face
    box(g, (hx, 0.313, hz), (0.052, 0.003, 0.046), "dark", bevel=0.0)
    for sz in (-1, 1):
        rivet(g, (hx - 0.085, 0.58, hz + sz * 0.048), (-1, 0, 0), 0.009)
        rivet(g, (hx + 0.085, 0.58, hz + sz * 0.048), (1, 0, 0), 0.009)
    part("hand_r", g)
    gun_arm((0.275, 0.98, -0.01), (0.29, 0.73, -0.01), (0.295, 0.475, -0.01), 0.022, 0.03, flat_bar=True, ring=True)


# ---- BUMPER -----------------------------------------------------------------------------------------------------------------------------------------------------------------

DENTS = [((-0.19, 0.98, 0.17), 0.085, 0.024), ((0.11, 1.14, 0.17), 0.055, 0.012), ((0.25, 0.9, -0.06), 0.07, 0.014), ((-0.13, 0.86, -0.23), 0.08, 0.016), ((0.06, 0.82, 0.26), 0.05, 0.009)]
DOME = [(0.71, 0.272), (0.78, 0.27), (0.86, 0.262), (0.94, 0.25), (1.02, 0.232), (1.09, 0.21), (1.15, 0.183), (1.2, 0.152), (1.24, 0.118), (1.27, 0.08), (1.29, 0.045), (1.298, 0.015), (1.3, 0.0)]


def _dome_r(y):
    for i in range(len(DOME) - 1):
        if DOME[i][0] <= y <= DOME[i + 1][0]:
            u = (y - DOME[i][0]) / (DOME[i + 1][0] - DOME[i][0])
            return DOME[i][1] + (DOME[i + 1][1] - DOME[i][1]) * u
    return DOME[-1][1] if y > DOME[-1][0] else DOME[0][1]


def _lean(y):
    u = max(0.0, (y - 0.71) / 0.59)
    return 0.055 * u * u


def build_bumper():
    joint("body", (0.0, 0.4, 0.0))
    g = Geo()

    def dent(x, y, z, i, a):
        z += _lean(y)
        p = Vector((x, y, z))
        for c, rd, dd in DENTS:
            d2 = (p - Vector(c)).length_squared
            k = math.exp(-d2 / (rd * rd)) * dd
            if k > 1e-5:
                rad = Vector((x, 0.0, z - _lean(y))).normalized() if abs(x) + abs(z) > 1e-6 else Vector((0, 1, 0))
                p -= rad * k
        return (p.x, p.y, p.z)
    ys = [0.705, 0.75, 0.8, 0.86, 0.92, 0.98, 1.03, 1.08, 1.12, 1.16, 1.195, 1.225, 1.25, 1.27, 1.285, 1.295]
    lathe(g, [(_dome_r(y), y) for y in ys], "red", 40, warp=dent, caps=(False, True))
    # the cap's brim over the eye: a visor out from the dome's front, drooping a little at its tips
    r0 = _dome_r(1.175)

    def brim(x, y, z, i, a):
        out = max(0.0, (Vector((x, 0.0, z)).length - r0))
        return (x, y - 0.18 * out - 0.02 * abs(math.sin(a)), z + _lean(1.175))
    arc_sweep(g, [(r0 - 0.04, 1.19), (r0 + 0.085, 1.176), (r0 + 0.1, 1.165), (r0 + 0.092, 1.152), (r0 - 0.04, 1.162)], "red", -0.95, 0.95, 16, warp=brim)
    # the bumper ring, the skirt and its rivets
    lathe(g, [(0.27, 0.545), (0.305, 0.545), (0.337, 0.565), (0.35, 0.63), (0.337, 0.695), (0.305, 0.715), (0.27, 0.715)], "cream", 40, caps=(False, False))
    lathe(g, [(0.205, 0.4), (0.232, 0.404), (0.278, 0.49), (0.295, 0.55), (0.26, 0.55)], "steel", 32, caps=(True, False))
    for k in range(14):
        a = TAU * (k + 0.5) / 14
        n = Vector((math.sin(a), -0.33, math.cos(a)))
        rivet(g, (math.sin(a) * 0.273, 0.48, math.cos(a) * 0.273), n, 0.012)
    # the eye under the brim, and the shoulders: a red housing on the right (-x), a steel bracket on the left
    ez = _dome_r(1.09) + _lean(1.09)
    box(g, (0.0, 1.085, ez - 0.012), (0.062, 0.062, 0.03), "steel_dark", bevel=0.01)
    box(g, (-0.285, 0.86, 0.0), (0.075, 0.068, 0.078), "red", bevel=0.02)
    hexnut(g, (-0.36, 0.86, 0.0), (-1, 0, 0), 0.03, 0.014)
    box(g, (0.29, 0.86, 0.0), (0.055, 0.042, 0.04), "steel", bevel=0.01)
    for sx in (-1, 1):
        box(g, (sx * 0.12, 0.405, 0.0), (0.04, 0.02, 0.05), "steel", bevel=0.006)
    part("body", g, "body")
    g = Geo()
    quad(g, (0.0, 1.085, ez + 0.019), 0.048, 0.048, (0, 0, 1), "screen")
    part("body", g, "body_screen")
    for s in (1, -1):
        leg(s, (s * 0.12, 0.4, 0.0), 0.235, 0.07, (0.045, 0.05), (0.058, 0.032, 0.1, 0.03), knee_guard="red", shin_guard=("red", (0.09, 0.16)))
    # the buffer arm (-x)
    sh = (-0.38, 0.86, 0.0)
    el = (-0.4, 0.68, 0.0)
    wr = (-0.405, 0.56, 0.0)
    joint("uarm_r", sh, "body")
    joint("farm_r", el, "uarm_r")
    joint("hand_r", wr, "farm_r")
    g = Geo()
    cyl(g, sh, el, 0.034, "steel", sides=14)
    part("uarm_r", g)
    g = Geo()
    box(g, el, (0.042, 0.035, 0.042), "steel", bevel=0.012)
    pin(g, el, (1, 0, 0), 0.02, 0.11, disc=0.036)
    box(g, (el[0], 0.6, 0.0), (0.06, 0.06, 0.065), "red", bevel=0.016)
    part("farm_r", g)
    g = Geo()
    cyl(g, (wr[0], 0.55, 0.0), (wr[0], 0.515, 0.0), 0.08, "steel", sides=20, bevel=0.006)
    lathe(g, [(0.0, 0.376), (0.1, 0.378), (0.125, 0.39), (0.135, 0.42), (0.135, 0.47), (0.127, 0.502), (0.1, 0.515), (0.0, 0.516)], "cream", 28, c=(wr[0], 0.0, 0.0), caps=(False, False))
    part("hand_r", g)
    gun_arm((0.36, 0.86, 0.0), (0.385, 0.68, 0.0), (0.39, 0.45, 0.0), 0.024, 0.034, flat_bar=True)


ROBOTS = {
    "jack": ("worker_pallet_jack", build_jack),
    "punch": ("worker_ticket_punch", build_punch),
    "bumper": ("worker_bumper", build_bumper),
}


# ---- unwrap, bake, the game materials --------------------------------------------------------------------------------------------------------------------------------------

def _select(objs):
    bpy.context.view_layer.update()
    for o in bpy.context.scene.objects:
        o.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]


def _select_faces(objs, tiny):
    """in edit mode: select the faces whose tiny flag is `tiny`"""
    for o in objs:
        bm = bmesh.from_edit_mesh(o.data)
        lay = bm.faces.layers.int.get("tiny")
        for f in bm.faces:
            f.select = (f[lay] if lay is not None else 0) == (1 if tiny else 0)
        bmesh.update_edit_mesh(o.data)


def unwrap(objs):
    """One atlas for the robot. The big parts are packed into all but a thin strip on the right (the body weighted up); every nut, rivet and pin shares one small
    patch of worn steel in the top right corner (they overlap there: at their size nobody can tell, and a hundred tiny islands with margins ate half the map)"""
    _select(objs)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_mode(type="FACE")
    bpy.context.scene.tool_settings.use_uv_select_sync = False
    bpy.ops.mesh.select_all(action="DESELECT")
    _select_faces(objs, False)
    bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0.004, area_weight=0.0, correct_aspect=True, scale_to_bounds=False)
    for o in objs:
        bm = bmesh.from_edit_mesh(o.data)
        lay = bm.faces.layers.int.get("tiny")
        uvl = bm.loops.layers.uv.verify()
        k = float(o.get("uvw", 1.0))
        for f in bm.faces:
            if f[lay] == 0:
                for lp in f.loops:
                    lp[uvl].uv = lp[uvl].uv * k
        bmesh.update_edit_mesh(o.data)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, margin=0.0035, scale=True)
    for o in objs:
        bm = bmesh.from_edit_mesh(o.data)
        lay = bm.faces.layers.int.get("tiny")
        uvl = bm.loops.layers.uv.verify()
        for f in bm.faces:
            if f[lay] == 0:
                for lp in f.loops:
                    lp[uvl].uv = Vector((lp[uvl].uv.x * 0.94, lp[uvl].uv.y))
            else:
                n = f.normal
                ref = Vector((0, 0, 1)) if abs(n.z) < 0.9 else Vector((1, 0, 0))
                u = n.cross(ref).normalized()
                v = n.cross(u).normalized()
                c = f.calc_center_median()
                for lp in f.loops:
                    d = lp.vert.co - c
                    lp[uvl].uv = Vector((0.972 + max(-0.024, min(0.024, d.dot(u) * 1.1)), 0.972 + max(-0.024, min(0.024, d.dot(v) * 1.1))))
        bmesh.update_edit_mesh(o.data)
    bpy.ops.object.mode_set(mode="OBJECT")


def bake(name, objs):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 32
    sc.render.bake.margin = 10
    sc.render.bake.margin_type = "EXTEND"
    imgs = {}
    for pas, cs in (("col", "sRGB"), ("mask", "Non-Color")):
        img = bpy.data.images.new("%s_%s" % (name, pas), MAP, MAP, alpha=False)
        img.colorspace_settings.name = cs
        for m in BAKE_MATS.values():
            nt = m.node_tree
            t = nt.nodes.get("bake_target")
            if t is None:
                continue
            t.image = img
            nt.nodes.active = t
            out = [n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"][0]
            nt.links.new(nt.nodes["e_col" if pas == "col" else "e_mask"].outputs[0], out.inputs["Surface"])
        _select(objs)
        bpy.ops.object.bake(type="EMIT", margin=10, use_clear=True)
        imgs[pas] = img
    a = np.array(imgs["col"].pixels[:], dtype=np.float32).reshape(MAP, MAP, 4)
    m = np.array(imgs["mask"].pixels[:], dtype=np.float32).reshape(MAP, MAP, 4)[..., 0]
    a[..., 3] = 1.0 - 0.75 * np.clip(m, 0.0, 1.0)
    out = bpy.data.images.new(name, MAP, MAP, alpha=True)
    out.pixels.foreach_set(a.ravel())
    return out


def game_materials(atlas):
    """worn_0 / screen_0 / muzzle_0, the names the game reads. preview=True: the shading the game gives them (for the renders); False: plain values for the glTF."""
    mats = {}
    w = bpy.data.materials.new("worn_0")
    w.use_nodes = True
    w.use_backface_culling = True
    nt = w.node_tree
    b = nt.nodes["Principled BSDF"]
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = atlas
    t.name = "atlas"
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Metallic"].default_value = 0.35      # (the metalness of bare steel: the game scales it by the map's mask, 0 on the paint. Low: worn satin steel keeps a grey body in any light)
    b.inputs["Roughness"].default_value = 0.62
    mats["worn"] = w
    s = bpy.data.materials.new("screen_0")
    s.use_nodes = True
    s.use_backface_culling = True
    nt = s.node_tree
    b = nt.nodes["Principled BSDF"]
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = atlas
    t.name = "atlas"
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.3
    b.inputs["Emission Color"].default_value = (0.35, 1.0, 0.2, 1.0)
    b.inputs["Emission Strength"].default_value = 0.0      # (the game lights it in the copy's colour A; preview_shading turns it on for the renders)
    mats["screen"] = s
    mz = bpy.data.materials.new("muzzle_0")
    mz.use_nodes = True
    mz.use_backface_culling = True
    b = mz.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.0, 0.0, 0.0, 1.0)
    b.inputs["Emission Color"].default_value = (1.0, 0.35, 0.05, 1.0)
    b.inputs["Emission Strength"].default_value = 0.0      # (the game lights it in the copy's colour B)
    mats["muzzle"] = mz
    return mats


def preview_shading(mats, on):
    """the game's shading in Blender for the renders (kind 6: metal where the map's alpha says bare steel; the screen lit by its own scanlines)"""
    mats["muzzle"].node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 1.0 if on else 0.0
    if not on:
        mats["screen"].node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.0
    for key in ("worn", "screen"):
        nt = mats[key].node_tree
        b = nt.nodes["Principled BSDF"]
        t = nt.nodes["atlas"]
        for l in list(nt.links):
            if l.to_node == b and l.to_socket.name in ("Metallic", "Roughness", "Emission Color"):
                nt.links.remove(l)
        for n in list(nt.nodes):
            if n.name.startswith("pv_"):
                nt.nodes.remove(n)
        if not on:
            continue
        if key == "worn":
            inv = nt.nodes.new("ShaderNodeMath")
            inv.name = "pv_m"
            inv.operation = "MULTIPLY_ADD"
            inv.use_clamp = True
            nt.links.new(t.outputs["Alpha"], inv.inputs[0])
            inv.inputs[1].default_value = -1.3333
            inv.inputs[2].default_value = 1.3333
            met = nt.nodes.new("ShaderNodeMath")
            met.name = "pv_met"
            met.operation = "MULTIPLY"
            nt.links.new(inv.outputs[0], met.inputs[0])
            met.inputs[1].default_value = 0.35
            nt.links.new(met.outputs[0], b.inputs["Metallic"])
            ro = nt.nodes.new("ShaderNodeMath")
            ro.name = "pv_ro"
            ro.operation = "MULTIPLY_ADD"
            nt.links.new(inv.outputs[0], ro.inputs[0])
            ro.inputs[1].default_value = -0.17
            ro.inputs[2].default_value = 0.62
            nt.links.new(ro.outputs[0], b.inputs["Roughness"])
        else:
            mx = nt.nodes.new("ShaderNodeMix")
            mx.name = "pv_e"
            mx.data_type = "RGBA"
            mx.blend_type = "MULTIPLY"
            mx.inputs[0].default_value = 1.0
            nt.links.new(t.outputs["Color"], [s for s in mx.inputs if s.name == "A" and s.type == "RGBA"][0])
            [s for s in mx.inputs if s.name == "B" and s.type == "RGBA"][0].default_value = (0.35, 1.0, 0.2, 1.0)
            nt.links.new([s for s in mx.outputs if s.type == "RGBA"][0], b.inputs["Emission Color"])
            b.inputs["Emission Strength"].default_value = 1.4


def assign_game_materials(objs, mats):
    for o in objs:
        cls = o["cls"].split(",")
        me = o.data
        for i, c in enumerate(cls):
            me.materials[i] = mats["screen"] if c == "screen" else (mats["muzzle"] if c == "muzzle" else mats["worn"])


def export(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=False, use_active_scene=True, export_apply=True, export_yup=True, export_normals=True,
                              export_tangents=False, export_materials="EXPORT", export_vertex_color="NONE", export_extras=True, export_cameras=False, export_lights=False,
                              export_animations=False, export_image_format="AUTO")
    return path


def render_preview(path, view, look=(0.0, 0.72, 0.0), res=(700, 900), lens=55):
    sc = bpy.context.scene
    cam = bpy.data.objects.get("PvCam")
    if cam is None:
        cam = bpy.data.objects.new("PvCam", bpy.data.cameras.new("PvCam"))
        sc.collection.objects.link(cam)
        for nm, pos, e, col, size in (("PvKey", (-2.2, 3.0, 2.6), 300.0, (1.0, 0.96, 0.9), 2.0), ("PvFill", (2.6, 1.4, 2.2), 90.0, (0.85, 0.9, 1.0), 3.0),
                                      ("PvRim", (0.5, 2.6, -2.8), 300.0, (1.0, 0.95, 0.9), 1.5)):
            l = bpy.data.objects.new(nm, bpy.data.lights.new(nm, "AREA"))
            l.data.energy = e
            l.data.color = col
            l.data.size = size
            l.location = G(pos)
            d = G((0, 0.8, 0)) - l.location
            l.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
            sc.collection.objects.link(l)
        floor = bpy.data.meshes.new("PvFloor")
        bm = bmesh.new()
        bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=6.0)
        bm.to_mesh(floor)
        bm.free()
        fo = bpy.data.objects.new("PvFloor", floor)
        fm = bpy.data.materials.new("PvFloorMat")
        fm.use_nodes = True
        fm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.3, 0.26, 0.24, 1.0)
        fm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.8
        floor.materials.append(fm)
        sc.collection.objects.link(fo)
        w = bpy.data.worlds.new("PvWorld")
        w.use_nodes = True
        w.node_tree.nodes["Background"].inputs[0].default_value = (0.32, 0.28, 0.26, 1.0)
        w.node_tree.nodes["Background"].inputs[1].default_value = 0.45
        sc.world = w
    cam.data.lens = lens
    cam.location = G(view)
    d = G(look) - cam.location
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 48
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.render.filepath = path
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "Standard"
    bpy.ops.render.render(write_still=True)
    return path


def clear_scene():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.cameras, bpy.data.lights, bpy.data.worlds):
        for d in list(coll):
            if d.users == 0:
                coll.remove(d)
    J.clear()
    PARTS.clear()
    BAKE_MATS.clear()


def run(only=None, preview_dir=None, do_export=True):
    out = {}
    for key, (fname, fn) in ROBOTS.items():
        if only and key != only:
            continue
        clear_scene()
        fn()
        objs = [o for o in PARTS if "muzzle" not in o["cls"].split(",") or len(o["cls"].split(",")) > 1]
        unwrap(objs)
        atlas = bake(fname, objs)
        mats = game_materials(atlas)
        assign_game_materials(PARTS, mats)
        tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in PARTS)
        if preview_dir:
            os.makedirs(preview_dir, exist_ok=True)
            preview_shading(mats, True)
            png = os.path.join(preview_dir, fname + "_atlas.png")
            atlas.filepath_raw = png
            atlas.file_format = "PNG"
            atlas.save()
            render_preview(os.path.join(preview_dir, fname + "_front.png"), (-1.25, 1.15, 2.6))
            render_preview(os.path.join(preview_dir, fname + "_back.png"), (1.6, 1.3, -2.2))
            preview_shading(mats, False)
            for n in ("PvCam", "PvKey", "PvFill", "PvRim", "PvFloor"):
                o = bpy.data.objects.get(n)
                if o is not None:
                    bpy.data.objects.remove(o, do_unlink=True)
        if do_export:      # (the exporter reads the map from a file: a generated image with no file behind it is silently left out)
            os.makedirs(SCRATCH, exist_ok=True)
            atlas.filepath_raw = os.path.join(SCRATCH, fname + ".png")
            atlas.file_format = "PNG"
            atlas.save()
            export(ROOT + fname + ".glb")
        out[key] = {"parts": len(PARTS), "joints": len(J), "tris": tris}
        print("worker_bots:", key, out[key], flush=True)
    return out


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = argv[argv.index("--only") + 1] if "--only" in argv else None
    pdir = argv[argv.index("--preview") + 1] if "--preview" in argv else None
    run(only, pdir, "--no-export" not in argv)
