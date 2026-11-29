class_name FwKit
extends RefCounted
## FOINT WAREHOUSE's building kit (levels/foint_warehouse, new 2026-11-23): the level's materials, made once at load, and the parts every section is built from: bevelled painted steel,
## I-beams, railings, catwalks, stairs, ladders, pipes, lamps with their light and painted haze, signs, and repeated cargo as MultiMesh. Static geometry goes through the shared UfBuild
## (one mesh per material per commit, and a solid box is also its World collider); a moving machine takes a builder of its own (`builder()`) so it can be posed as a node. Nothing here runs per frame.

const PAINT := preload("res://levels/foint_warehouse/fw_paint.gdshader")
const BEAM := preload("res://levels/foint_warehouse/fw_beam.gdshader")
const BELT := preload("res://levels/foint_warehouse/fw_belt.gdshader")
const LIGHT_GAIN := 2.6          # a lamp's energy below is written against a plain 1.0 work light; this is what that takes on screen
const LIGHT_FADE := 42.0         # lights fade out past this distance from the camera (rooms are walled, so nothing far needs them)

## Named light colours: sodium work lamps, cold tubes, alarm red, FOINT amber, phosphor green, the sorting floor's teal
const COLORS := {
	"warm": Color(1.0, 0.74, 0.44), "cool": Color(0.62, 0.84, 1.0), "white": Color(0.94, 0.95, 1.0), "red": Color(1.0, 0.13, 0.07),
	"amber": Color(1.0, 0.55, 0.14), "green": Color(0.3, 1.0, 0.45), "teal": Color(0.3, 0.95, 0.85), "violet": Color(0.62, 0.46, 1.0),
}

var level: Node3D
var world: World
var b: UfBuild                   # the static build; each section commits its own lot
var noise: NoiseTexture2D
var detail_n: Texture2D
var font: Font
var _shafts: Dictionary = {}     # colour name -> [verts, cols, idx] of the haze cones not yet committed
var _props: Dictionary = {}      # prop key -> [[mesh, material], ...]


func _init(p_level: Node3D, w: World) -> void:
	level = p_level
	world = w
	b = UfBuild.new(w)
	b.foot_shade = 0.55
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.035
	n.fractal_octaves = 4
	n.seed = 1907
	noise = NoiseTexture2D.new()
	noise.width = 256
	noise.height = 256
	noise.seamless = true
	noise.noise = n
	noise.generate_mipmaps = true
	detail_n = load("res://assets/third-party/polyhaven/metal_plate_02/textures/metal_plate_02_nor_gl_1k.jpg")
	font = load("res://assets/fonts/Rajdhani-Bold.ttf")
	_materials()


## A builder of its own for a moving part (same materials): build it at its rest pose, commit it under the part's node.
func builder() -> UfBuild:
	var nb := UfBuild.new(world)
	nb.mats = b.mats
	nb.foot_shade = 1.0
	return nb


# ---- materials ----------------------------------------------------------------------------------------------------------------------------------------------------------------

func _materials() -> void:
	# photographed surfaces (Poly Haven, CC0) under the shared surface shader; no moss in a working plant (growth 0)
	b.tex("floor", "concrete_floor_worn_001", {"tile": 5.0, "tint": Color(0.86, 0.85, 0.82), "growth": 0.0, "puddles": 0.1})
	b.tex("floor_dirty", "concrete_floor_painted", {"tile": 3.4, "tint": Color(1.05, 1.02, 0.96), "growth": 0.0, "puddles": 0.12})
	b.tex("floor_clean", "concrete_floor_worn_001", {"tile": 4.0, "tint": Color(0.74, 0.74, 0.74), "growth": 0.0, "puddles": 0.08})
	b.tex("roof", "concrete_floor_worn_001", {"tile": 4.5, "tint": Color(0.55, 0.56, 0.6), "growth": 0.0, "puddles": 0.55})
	b.tex("wall", "concrete_panels", {"tile": 3.6, "tint": Color(0.72, 0.71, 0.68), "growth": 0.0})
	b.tex("clad", "box_profile_metal_sheet", {"tile": 2.6, "tint": Color(0.86, 0.8, 0.78), "growth": 0.0})
	b.tex("clad_blue", "box_profile_metal_sheet", {"tile": 2.6, "tint": Color(0.16, 0.42, 0.95), "growth": 0.0})
	b.tex("clad_grey", "corrugated_iron_02", {"tile": 2.2, "tint": Color(0.62, 0.63, 0.66), "growth": 0.0})
	# shipping containers: the grey corrugated sheet painted four ways
	b.tex("cont_red", "corrugated_iron_02", {"tile": 2.4, "tint": Color(1.35, 0.32, 0.22), "growth": 0.0})
	b.tex("cont_blue", "corrugated_iron_02", {"tile": 2.4, "tint": Color(0.3, 0.58, 1.25), "growth": 0.0})
	b.tex("cont_green", "corrugated_iron_02", {"tile": 2.4, "tint": Color(0.42, 0.95, 0.55), "growth": 0.0})
	b.tex("cont_orange", "corrugated_iron_02", {"tile": 2.4, "tint": Color(1.45, 0.72, 0.2), "growth": 0.0})
	b.tex("steel", "metal_plate_02", {"tile": 2.2, "tint": Color(0.72, 0.72, 0.74), "growth": 0.0})
	b.tex("blue", "blue_metal_plate", {"tile": 2.8, "tint": Color(0.95, 0.98, 1.0), "growth": 0.0})
	b.tex("tread", "metal_plate", {"tile": 1.3, "tint": Color(0.62, 0.62, 0.6), "growth": 0.0})
	b.tex("tread_rust", "metal_grate_rusty", {"tile": 1.6, "tint": Color(0.8, 0.78, 0.74), "growth": 0.0})
	b.tex("shutter", "painted_metal_shutter", {"tile": 2.4, "tint": Color(0.95, 0.74, 0.3), "growth": 0.0})
	b.tex("shutter_grey", "painted_metal_shutter", {"tile": 2.4, "tint": Color(0.6, 0.64, 0.7), "growth": 0.0})
	b.tex("plywood", "plywood", {"tile": 1.6, "tint": Color(0.85, 0.75, 0.6), "growth": 0.0})
	# painted steel: the worker robots' worn paint (fw_paint.gdshader)
	paint("p_yellow", Color(0.86, 0.6, 0.07))
	paint("p_orange", Color(0.86, 0.33, 0.05))
	paint("p_blue", Color(0.06, 0.2, 0.45))
	paint("p_grey", Color(0.3, 0.32, 0.34), {"wear": 0.3})
	paint("p_dark", Color(0.07, 0.075, 0.085), {"wear": 0.3, "grime": 0.2})
	paint("p_red", Color(0.52, 0.06, 0.04))
	paint("p_teal", Color(0.05, 0.3, 0.32))
	paint("p_cream", Color(0.74, 0.69, 0.56))
	paint("p_white", Color(0.8, 0.8, 0.78), {"wear": 0.25})
	paint("p_steel", Color(0.42, 0.43, 0.45), {"wear": 0.7, "scuff": 0.5, "metal_paint": 0.8, "rough": 0.38})
	paint("hazard", Color(0.9, 0.62, 0.05), {"stripes": 1.0})
	paint("hazard_red", Color(0.75, 0.08, 0.05), {"stripes": 1.0, "paint2": Color(0.86, 0.84, 0.8)})
	b.mat("rubber", Color(0.03, 0.03, 0.035), {"rough": 0.8})
	b.mat("card", Color(0.5, 0.36, 0.2), {"rough": 0.95, "scale": 0.4})
	b.mat("card_dark", Color(0.36, 0.25, 0.14), {"rough": 0.95, "scale": 0.4})
	b.mat("tape", Color(0.75, 0.68, 0.5), {"rough": 0.6, "scale": 1.0})
	b.mat("wrap", Color(0.55, 0.6, 0.62), {"rough": 0.25, "scale": 0.8})
	b.mat("black", Color(0.012, 0.012, 0.014), {"rough": 0.9})
	b.mat("cable", Color(0.02, 0.02, 0.022), {"rough": 0.4})
	b.glow("g_warm", COLORS.warm, 5.0)
	b.glow("g_cool", COLORS.cool, 5.0)
	b.glow("g_white", COLORS.white, 5.0)
	b.glow("g_red", COLORS.red, 5.0)
	b.glow("g_amber", COLORS.amber, 4.5)
	b.glow("g_green", COLORS.green, 3.5)
	b.glow("g_teal", COLORS.teal, 4.0)
	b.glow("g_screen", Color(0.35, 1.0, 0.45), 1.6)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.25, 0.34, 0.42, 0.28)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.08
	glass.metallic = 0.3
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	b.mats["glass"] = glass
	var void_m := StandardMaterial3D.new()       # the dark inside of a door alcove, a vent, a pit
	void_m.albedo_color = Color(0.006, 0.006, 0.008)
	void_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b.mats["void"] = void_m


## A painted steel material. o: {stripes, paint2, wear, scuff, rough, metal_paint, grime}
func paint(tag: String, color: Color, o: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PAINT
	m.set_shader_parameter(&"paint", color)
	m.set_shader_parameter(&"paint2", o.get("paint2", Color(0.035, 0.035, 0.04)))
	m.set_shader_parameter(&"stripes", o.get("stripes", 0.0))
	m.set_shader_parameter(&"wear", o.get("wear", 0.32))
	m.set_shader_parameter(&"scuff", o.get("scuff", 0.12))
	m.set_shader_parameter(&"rough", o.get("rough", 0.48))
	m.set_shader_parameter(&"metal_paint", o.get("metal_paint", 0.15))
	m.set_shader_parameter(&"grime", o.get("grime", 0.35))
	m.set_shader_parameter(&"noise_tex", noise)
	m.set_shader_parameter(&"detail_n", detail_n)
	b.mats[tag] = m
	return m


## A conveyor belt's rubber running at `speed` m/s (UV.y along the belt in metres). One material per speed.
func belt_mat(speed: float, width: float) -> ShaderMaterial:
	var key := "belt_%0.2f_%0.2f" % [speed, width]
	if b.mats.has(key):
		return b.mats[key]
	var m := ShaderMaterial.new()
	m.shader = BELT
	m.set_shader_parameter(&"speed", speed)
	m.set_shader_parameter(&"width", width)
	m.set_shader_parameter(&"noise_tex", noise)
	b.mats[key] = m
	return m


# ---- faces and boxes -------------------------------------------------------------------------------------------------------------------------------------------------------

## One flat face, any winding: `out` says which way it faces. UVs are metres in world space (floors x/z, walls along and down), the way UfBuild lays its own,
## so textures run on across neighbouring parts. wet: 1 marks a bevel (fw_paint wears it to the metal).
func face(bd: UfBuild, tag: String, p: Array[Vector3], out: Vector3, wet: float = 0.0, sh: float = 1.0) -> void:
	var ax := absf(out.x)
	var ay := absf(out.y)
	var az := absf(out.z)
	var uv: Array[Vector2] = []
	for q: Vector3 in p:
		if ay >= ax and ay >= az:
			uv.append(Vector2(q.x, q.z))
		elif ax >= az:
			uv.append(Vector2(q.z, -q.y))
		else:
			uv.append(Vector2(q.x, -q.y))
	var n := (p[2] - p[0]).cross(p[1] - p[0])
	if n.dot(out) >= 0.0:
		bd.quad_uv(tag, p[0], p[1], p[2], p[3], uv[0], uv[1], uv[2], uv[3], sh, wet)
	else:
		bd.quad_uv(tag, p[0], p[3], p[2], p[1], uv[0], uv[3], uv[2], uv[1], sh, wet)


## A bevelled box at any angle, drawn only: xf places its centre and turns it, h is its half size, e the chamfer (0: square edges). The chamfers catch the light and wear.
func obbox(tag: String, xf: Transform3D, h: Vector3, e: float = 0.04, bd: UfBuild = null, sh: float = 1.0, under: bool = true) -> void:
	var B := bd if bd != null else b
	e = clampf(e, 0.0, minf(h.x, minf(h.y, h.z)) * 0.45)
	var hi := h - Vector3(e, e, e)
	var bas := xf.basis
	for ax in 3:
		var o1 := (ax + 1) % 3
		var o2 := (ax + 2) % 3
		for s: float in [-1.0, 1.0]:
			if not under and ax == 1 and s < 0.0:
				continue
			var pts: Array[Vector3] = []
			for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var v := Vector3.ZERO
				v[ax] = s * h[ax]
				v[o1] = k.x * hi[o1]
				v[o2] = k.y * hi[o2]
				pts.append(xf * v)
			var out := Vector3.ZERO
			out[ax] = s
			face(B, tag, pts, bas * out, 0.0, sh * (0.7 if (ax == 1 and s < 0.0) else 1.0))
	if e <= 0.002:
		return
	for ax in 3:
		var o1 := (ax + 1) % 3
		var o2 := (ax + 2) % 3
		for s1: float in [-1.0, 1.0]:
			for s2: float in [-1.0, 1.0]:
				var pts: Array[Vector3] = []
				for k: Array in [[-1.0, 0], [1.0, 0], [1.0, 1], [-1.0, 1]]:
					var v := Vector3.ZERO
					v[ax] = float(k[0]) * hi[ax]
					v[o1] = s1 * (h[o1] if int(k[1]) == 0 else hi[o1])
					v[o2] = s2 * (hi[o2] if int(k[1]) == 0 else h[o2])
					pts.append(xf * v)
				var out := Vector3.ZERO
				out[o1] = s1
				out[o2] = s2
				face(B, tag, pts, bas * out, 1.0, sh)
	for s0: float in [-1.0, 1.0]:
		for s1: float in [-1.0, 1.0]:
			for s2: float in [-1.0, 1.0]:
				var c0 := xf * Vector3(s0 * h.x, s1 * hi.y, s2 * hi.z)
				var c1 := xf * Vector3(s0 * hi.x, s1 * h.y, s2 * hi.z)
				var c2 := xf * Vector3(s0 * hi.x, s1 * hi.y, s2 * h.z)
				var tri: Array[Vector3] = [c0, c1, c2, c2]
				face(B, tag, tri, bas * Vector3(s0, s1, s2), 1.0, sh)


## An axis-aligned bevelled box x0..x1, y0..y1, z0..z1; solid: also its World collider (tagged `ctag`).
func bbox(tag: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, e: float = 0.04, solid: bool = true, bd: UfBuild = null, ctag: String = "") -> World.Solid:
	obbox(tag, Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)), Vector3((x1 - x0) * 0.5, (y1 - y0) * 0.5, (z1 - z0) * 0.5), e, bd)
	if not solid:
		return null
	return world.add({"kind": "box", "cx": (x0 + x1) * 0.5, "cz": (z0 + z1) * 0.5, "hx": (x1 - x0) * 0.5, "hz": (z1 - z0) * 0.5, "bottom": y0, "top": y1, "tag": ctag if ctag != "" else tag})


## A collider only (no picture): x0..x1, y0..y1, z0..z1.
func solid(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, tag: String = "wall") -> World.Solid:
	return world.add({"kind": "box", "cx": (x0 + x1) * 0.5, "cz": (z0 + z1) * 0.5, "hx": (x1 - x0) * 0.5, "hz": (z1 - z0) * 0.5, "bottom": y0, "top": y1, "tag": tag})


## A thin collider along a line on the ground plan (a railing, a parapet): from p to q, `half` thick each side, bottom..top.
func line_solid(p: Vector3, q: Vector3, bottom: float, top: float, half: float = 0.06) -> World.Solid:
	var d := Vector2(q.x - p.x, q.z - p.z)
	var L := d.length()
	return world.add({"kind": "box", "cx": (p.x + q.x) * 0.5, "cz": (p.z + q.z) * 0.5, "hx": half, "hz": L * 0.5, "yaw": atan2(d.x, d.y), "bottom": bottom, "top": top, "tag": "rail"})


## A transform whose local Z runs from p to q (the middle of the segment), local Y as near to `up` as it can.
static func along(p: Vector3, q: Vector3, up: Vector3 = Vector3.UP) -> Transform3D:
	var z := (q - p).normalized()
	var u := up if absf(z.dot(up)) < 0.95 else (Vector3.RIGHT if absf(z.x) < 0.9 else Vector3.FORWARD)
	var y := (u - z * u.dot(z)).normalized()
	var x := y.cross(z)
	return Transform3D(Basis(x, y, z), (p + q) * 0.5)


## A bar from p to q: square section `w` x `d` (d along `up`), bevelled.
func bar(tag: String, p: Vector3, q: Vector3, w: float, d: float = -1.0, up: Vector3 = Vector3.UP, bd: UfBuild = null, e: float = 0.012) -> void:
	var xf := along(p, q, up)
	obbox(tag, xf, Vector3(w * 0.5, (d if d > 0.0 else w) * 0.5, p.distance_to(q) * 0.5), e, bd)


## A round tube from p to q.
func tube(tag: String, p: Vector3, q: Vector3, r: float, n: int = 10, bd: UfBuild = null, caps: bool = true) -> void:
	var B := bd if bd != null else b
	B.ocyl(tag, along(p, q), r, p.distance_to(q) * 0.5, n, caps, 1.0, 0.0)


## A steel I-beam from p to q: depth d along `up`, flanges w wide.
func ibeam(tag: String, p: Vector3, q: Vector3, d: float = 0.4, w: float = 0.26, up: Vector3 = Vector3.UP, bd: UfBuild = null) -> void:
	var xf := along(p, q, up)
	var L := p.distance_to(q) * 0.5
	var tf := 0.04
	var y := xf.basis.y
	obbox(tag, Transform3D(xf.basis, xf.origin + y * (d * 0.5 - tf * 0.5)), Vector3(w * 0.5, tf * 0.5, L), 0.01, bd)
	obbox(tag, Transform3D(xf.basis, xf.origin - y * (d * 0.5 - tf * 0.5)), Vector3(w * 0.5, tf * 0.5, L), 0.01, bd)
	obbox(tag, xf, Vector3(0.022, d * 0.5 - tf, L), 0.0, bd)


## A pipe run through points, r its radius, with a collar at every joint and at the ends.
func pipe(points: Array[Vector3], r: float, tag: String = "p_grey", collar: String = "p_dark", bd: UfBuild = null) -> void:
	for i in points.size() - 1:
		tube(tag, points[i], points[i + 1], r, 12, bd, false)
	for i in points.size():
		var p := points[i]
		var dir := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		tube(collar, p - dir * 0.08, p + dir * 0.08, r * 1.28, 12, bd)


# ---- railings, catwalks, stairs, ladders ----------------------------------------------------------------------------------------------------------------------------------

## A safety railing from p to q standing on the surface at p.y: posts, top and knee rails, toe plate. solid: a collider the player cannot step over.
func rail(p: Vector3, q: Vector3, tag: String = "p_yellow", solid_: bool = true, bd: UfBuild = null) -> void:
	var L := p.distance_to(q)
	var n := maxi(1, ceili(L / 1.7))
	var dir := (q - p) / L
	for i in n + 1:
		var c := p + dir * (L * float(i) / float(n))
		bar(tag, c, c + Vector3(0.0, 1.08, 0.0), 0.06, 0.06, Vector3.FORWARD, bd)
	bar(tag, p + Vector3(0.0, 1.06, 0.0), q + Vector3(0.0, 1.06, 0.0), 0.06, 0.06, Vector3.UP, bd)
	bar(tag, p + Vector3(0.0, 0.56, 0.0), q + Vector3(0.0, 0.56, 0.0), 0.04, 0.04, Vector3.UP, bd)
	bar("p_dark", p + Vector3(0.0, 0.06, 0.0), q + Vector3(0.0, 0.06, 0.0), 0.012, 0.12, Vector3.UP, bd, 0.0)
	if solid_:
		line_solid(p, q, p.y, p.y + 1.12)


## A catwalk deck x0..x1 / z0..z1 with its top at `top`: tread plate on a steel channel frame, cross beams under it. o: {rails: "nsew" (the sides that get a railing; n = +z),
## legs: y the legs reach down to (none if absent), thick, tag (deck surface), frame (paint)}
func deck(x0: float, x1: float, z0: float, z1: float, top: float, o: Dictionary = {}) -> World.Solid:
	var thick: float = o.get("thick", 0.22)
	var frame: String = o.get("frame", "p_dark")
	var surf: String = o.get("tag", "tread")
	b.box(surf, x0 + 0.04, x1 - 0.04, top - 0.05, top, z0 + 0.04, z1 - 0.04, false)
	var s := solid(x0, x1, top - thick, top, z0, z1, "deck")
	# the frame: channels round the edge, cross beams every 1.5 m underneath
	bbox(frame, x0, x1, top - thick, top - 0.03, z0, z0 + 0.08, 0.012, false)
	bbox(frame, x0, x1, top - thick, top - 0.03, z1 - 0.08, z1, 0.012, false)
	bbox(frame, x0, x0 + 0.08, top - thick, top - 0.03, z0, z1, 0.012, false)
	bbox(frame, x1 - 0.08, x1, top - thick, top - 0.03, z0, z1, 0.012, false)
	var long_x := (x1 - x0) >= (z1 - z0)
	var span := (x1 - x0) if long_x else (z1 - z0)
	var nb := maxi(1, floori(span / 1.5))
	for i in nb + 1:
		var t := float(i) / float(nb)
		if long_x:
			var x := lerpf(x0 + 0.1, x1 - 0.1, t)
			bbox(frame, x - 0.04, x + 0.04, top - thick - 0.06, top - 0.05, z0 + 0.08, z1 - 0.08, 0.01, false)
		else:
			var z := lerpf(z0 + 0.1, z1 - 0.1, t)
			bbox(frame, x0 + 0.08, x1 - 0.08, top - thick - 0.06, top - 0.05, z - 0.04, z + 0.04, 0.01, false)
	var rails: String = o.get("rails", "")
	var rt: String = o.get("rail_tag", "p_yellow")
	if "n" in rails:
		rail(Vector3(x0 + 0.05, top, z1 - 0.05), Vector3(x1 - 0.05, top, z1 - 0.05), rt)
	if "s" in rails:
		rail(Vector3(x0 + 0.05, top, z0 + 0.05), Vector3(x1 - 0.05, top, z0 + 0.05), rt)
	if "e" in rails:
		rail(Vector3(x1 - 0.05, top, z0 + 0.05), Vector3(x1 - 0.05, top, z1 - 0.05), rt)
	if "w" in rails:
		rail(Vector3(x0 + 0.05, top, z0 + 0.05), Vector3(x0 + 0.05, top, z1 - 0.05), rt)
	if o.has("legs"):
		var ly: float = o.legs
		for c: Vector2 in [Vector2(x0 + 0.15, z0 + 0.15), Vector2(x1 - 0.15, z0 + 0.15), Vector2(x1 - 0.15, z1 - 0.15), Vector2(x0 + 0.15, z1 - 0.15)]:
			bbox(frame, c.x - 0.09, c.x + 0.09, ly, top - thick, c.y - 0.09, c.y + 0.09, 0.015, true, null, "leg")
	return s


## A flight of steel stairs climbing from (x, y0) to (y1) along `dir` ("+z", "-z", "+x", "-x"), w wide, starting at `foot` (the bottom step's outer edge centre).
## Steps are drawn; the collider is one ramp (smooth to walk). rails: both sides.
func stairs(foot: Vector3, dir: String, w: float, y1: float, rails: bool = true, tag: String = "p_dark") -> World.Solid:
	var rise := y1 - foot.y
	var steps := maxi(2, roundi(rise / 0.2))
	var run := rise / 0.75            # a 37 degree flight
	var d := Vector3(0, 0, 1) if dir == "+z" else (Vector3(0, 0, -1) if dir == "-z" else (Vector3(1, 0, 0) if dir == "+x" else Vector3(-1, 0, 0)))
	var side := Vector3(d.z, 0.0, -d.x)
	var tread_d := run / float(steps)
	for i in steps:
		var c := foot + d * (tread_d * (float(i) + 0.5)) + Vector3(0.0, rise * float(i + 1) / float(steps), 0.0)
		var xf := Transform3D(Basis(side, Vector3.UP, d), c - Vector3(0.0, 0.03, 0.0))
		obbox("tread", xf, Vector3(w * 0.5 - 0.06, 0.03, tread_d * 0.5 + 0.01), 0.0)
		obbox("hazard", Transform3D(xf.basis, c + d * (tread_d * 0.5 - 0.03) - Vector3(0.0, 0.03, 0.0)), Vector3(w * 0.5 - 0.06, 0.032, 0.03), 0.0)
	var top := foot + d * run + Vector3(0.0, rise, 0.0)
	for s: float in [-1.0, 1.0]:
		var o := side * (w * 0.5 - 0.03) * s
		bar(tag, foot + o + Vector3(0.0, 0.1, 0.0), top + o + Vector3(0.0, 0.0, 0.0), 0.06, 0.3, Vector3.UP, null, 0.01)
		if rails:
			rail(foot + o * 1.02 + Vector3(0.0, 0.15, 0.0) + d * 0.1, top + o * 1.02, "p_yellow", false)
			line_solid(foot + o + d * 0.3, top + o, foot.y, y1 + 1.1)
	var mid := foot + d * (run * 0.5)
	var yaw := atan2(d.x, d.z)
	# World's ramp rises toward its local +z: give it the stair's own frame
	return world.add({"kind": "ramp", "cx": mid.x, "cz": mid.z, "hx": w * 0.5, "hz": run * 0.5, "yaw": yaw, "bottom": foot.y - 0.3, "top": y1, "top_low": foot.y, "tag": "stairs"})


## A climbable ladder (the shared kit's): foot at the bottom rung face, f the way the climber faces, top the lip.
func ladder(foot: Vector3, f: Vector3, top: float) -> World.Ladder:
	return LadderKit.make(level, world, foot, f, top, null, 0.3, Color(0.55, 0.42, 0.12))


# ---- light --------------------------------------------------------------------------------------------------------------------------------------------------------------------

## A real light, shadowless, fading out with distance from the camera.
func light(at: Vector3, color: Variant, energy: float, reach: float, parent: Node3D = null) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = COLORS[color] if color is String else color
	l.light_energy = energy * LIGHT_GAIN
	l.omni_range = reach
	l.omni_attenuation = 1.25
	l.light_specular = 0.55
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = LIGHT_FADE
	l.distance_fade_length = 14.0
	(parent if parent != null else level).add_child(l)
	return l


## A cone of lit haze from `top` straight down (or along `dir`), r0 at the lamp, r1 at its far end, `length` long. Gathered per colour; drawn at commit.
func shaft(top: Vector3, length: float, r0: float, r1: float, color: String, dir: Vector3 = Vector3.DOWN) -> void:
	if not _shafts.has(color):
		_shafts[color] = [PackedVector3Array(), PackedColorArray(), PackedInt32Array(), PackedVector3Array()]
	var buf: Array = _shafts[color]
	var verts: PackedVector3Array = buf[0]
	var cols: PackedColorArray = buf[1]
	var idx: PackedInt32Array = buf[2]
	var nors: PackedVector3Array = buf[3]
	var xf := along(top, top + dir * length)
	var n := 14
	var base := verts.size()
	for i in n + 1:
		var a := TAU * float(i) / float(n)
		var ca := cos(a)
		var sa := sin(a)
		verts.append(xf * Vector3(ca * r0, sa * r0, -length * 0.5))
		verts.append(xf * Vector3(ca * r1, sa * r1, length * 0.5))
		var nr := xf.basis * Vector3(ca, sa, 0.0)
		nors.append(nr)
		nors.append(nr)
		cols.append(Color(1, 1, 1, 1.0))
		cols.append(Color(1, 1, 1, 0.0))
	for i in n:
		var k := base + i * 2
		idx.append_array([k, k + 1, k + 3, k, k + 3, k + 2])
	buf[0] = verts
	buf[1] = cols
	buf[2] = idx
	buf[3] = nors


func _commit_shafts(parent: Node3D) -> void:
	for color: String in _shafts:
		var buf: Array = _shafts[color]
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = buf[0]
		arr[Mesh.ARRAY_COLOR] = buf[1]
		arr[Mesh.ARRAY_INDEX] = buf[2]
		arr[Mesh.ARRAY_NORMAL] = buf[3]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var m := ShaderMaterial.new()
		m.shader = BEAM
		m.set_shader_parameter(&"color", COLORS[color])
		m.set_shader_parameter(&"strength", 0.05 if color == "warm" else 0.045)
		m.set_shader_parameter(&"noise_tex", noise)
		var mi := MeshInstance3D.new()
		mi.name = "haze_" + color
		mi.mesh = mesh
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
	_shafts.clear()


## A work lamp: kind "bay" (a high-bay pendant hanging on a rod from `hang_y`), "tube" (a fluorescent bar), "cage" (a caged bulkhead on a wall, facing `face`), "flood" (a floodlight).
## o: {hang (the ceiling y for a bay), light: false (fixture only), energy, reach, shaft: length of its haze (0 none), face: Vector3, yaw}
func lamp(kind: String, at: Vector3, color: String, o: Dictionary = {}, bd: UfBuild = null) -> OmniLight3D:
	var g := "g_" + color
	var B := bd if bd != null else b
	match kind:
		"bay":
			var hang: float = o.get("hang", at.y + 1.5)
			tube("p_dark", at + Vector3(0, 0.3, 0), Vector3(at.x, hang, at.z), 0.025, 6, bd)
			B.ocyl("p_grey", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3(0, 0.18, 0)), 0.42, 0.12, 14, true, 1.0, 0.0, 0.22)
			B.ocyl("p_dark", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3(0, 0.36, 0)), 0.12, 0.07, 10, true, 1.0, 0.0)
			B.ocyl(g, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3(0, 0.035, 0)), 0.36, 0.02, 14, true)
		"tube":
			var yaw: float = o.get("yaw", 0.0)
			var xf := Transform3D(Basis(Vector3.UP, yaw), at)
			obbox("p_white", xf.translated_local(Vector3(0, 0.07, 0)), Vector3(0.16, 0.05, 0.8), 0.02, bd)
			obbox(g, xf, Vector3(0.07, 0.025, 0.74), 0.0, bd)
			if o.has("hang"):
				for s: float in [-0.6, 0.6]:
					var p := xf * Vector3(0, 0.12, s)
					tube("cable", p, Vector3(p.x, float(o.hang), p.z), 0.008, 4, bd)
		"cage":
			var f: Vector3 = o.get("face", Vector3.FORWARD)
			var xf := Transform3D(Basis.looking_at(-f, Vector3.UP), at)
			obbox("p_dark", xf.translated_local(Vector3(0, 0, -0.08)), Vector3(0.16, 0.2, 0.06), 0.015, bd)
			obbox(g, xf.translated_local(Vector3(0, 0, 0.02)), Vector3(0.1, 0.14, 0.06), 0.03, bd)
			for k: float in [-0.08, 0.0, 0.08]:
				bar("p_dark", xf * Vector3(k, -0.16, 0.09), xf * Vector3(k, 0.16, 0.09), 0.012, -1.0, Vector3.UP, bd, 0.0)
		"flood":
			var f: Vector3 = o.get("face", Vector3.DOWN)
			var xf := Transform3D(Basis.looking_at(f, Vector3.UP if absf(f.y) < 0.9 else Vector3.FORWARD), at)
			obbox("p_dark", xf.translated_local(Vector3(0, 0, 0.1)), Vector3(0.32, 0.24, 0.14), 0.03, bd)
			obbox(g, xf.translated_local(Vector3(0, 0, -0.04)), Vector3(0.27, 0.19, 0.02), 0.0, bd)
	if o.get("shaft", 0.0) > 0.0:
		var dir: Vector3 = o.get("face", Vector3.DOWN) if kind == "flood" else Vector3.DOWN
		shaft(at - Vector3(0, 0.02, 0), float(o.shaft), float(o.get("r0", 0.35)), float(o.get("r1", 2.6)), color, dir)
	if o.get("light", true):
		if kind == "bay":
			spot(at - Vector3(0, 0.1, 0), Vector3.DOWN, color, float(o.get("energy", 1.0)), float(o.get("reach", 14.0)), float(o.get("angle", 52.0)))
			return light(at - Vector3(0, 1.2, 0), color, float(o.get("energy", 1.0)) * 0.25, 7.0)
		var lp := at
		return light(lp, color, float(o.get("energy", 1.0)), float(o.get("reach", 14.0)))
	return null


## A shadowless spot from `at` along `dir`: a lamp's pool on the floor under it.
func spot(at: Vector3, dir: Vector3, color: Variant, energy: float, reach: float, angle: float = 50.0, parent: Node3D = null) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.position = at
	l.basis = Basis.looking_at(dir, Vector3.FORWARD if absf(dir.y) > 0.9 else Vector3.UP)
	l.light_color = COLORS[color] if color is String else color
	l.light_energy = energy * LIGHT_GAIN * 2.2
	l.spot_range = reach
	l.spot_angle = angle
	l.spot_angle_attenuation = 0.9
	l.spot_attenuation = 0.6
	l.light_specular = 0.6
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = LIGHT_FADE
	l.distance_fade_length = 14.0
	(parent if parent != null else level).add_child(l)
	return l


## A painted sign: white or coloured letters on a board. size: letter height in metres. board: the board's colour tag ("" for letters only). glow: letters lit.
func sign(text: String, at: Vector3, yaw: float, size: float, color: Color = Color(0.92, 0.9, 0.84), board: String = "p_dark", glow: bool = false, parent: Node3D = null) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = 96
	l.pixel_size = size / 70.0
	l.modulate = color
	l.outline_size = 0
	l.shaded = not glow
	l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	l.position = at + Vector3(sin(yaw), 0.0, cos(yaw)) * 0.03
	l.rotation.y = yaw
	(parent if parent != null else level).add_child(l)
	if board != "":
		var w := size * 0.62 * float(text.length()) + size * 0.8
		obbox(board, Transform3D(Basis(Vector3.UP, yaw), at - Vector3(sin(yaw), 0.0, cos(yaw)) * 0.02), Vector3(w * 0.5, size * 0.85, 0.025), 0.01)
	return l


# ---- repeated props ------------------------------------------------------------------------------------------------------------------------------------------------------------

## Many copies of one prop: `make(bd: UfBuild)` builds it once at the origin (its foot at y 0); each transform places a copy. One MultiMesh per material.
func props(key: String, make: Callable, xforms: Array[Transform3D], parent: Node3D = null) -> void:
	if xforms.is_empty():
		return
	if not _props.has(key):
		var bd := builder()
		make.call(bd)
		var tmp := Node3D.new()
		bd.commit(tmp)
		var parts: Array = []
		for c: Node in tmp.get_children():
			var mi := c as MeshInstance3D
			parts.append([mi.mesh, mi.material_override])
		tmp.free()
		_props[key] = parts
	for part: Array in _props[key]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = part[0]
		mm.instance_count = xforms.size()
		for i in xforms.size():
			mm.set_instance_transform(i, xforms[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "props_" + key
		mmi.multimesh = mm
		mmi.material_override = part[1]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(parent if parent != null else level).add_child(mmi)


# ---- halls --------------------------------------------------------------------------------------------------------------------------------------------------------------------

## A factory hall x0..x1 / z0..z1, floor top at y0, ceiling underside at y1: floor slab, walls (concrete to `dado`, cladding above), steel columns every `bay` m along the walls
## with roof trusses spanning between them, a corrugated ceiling. Walls leave the openings asked for. o: {bay, dado, wall (tag), clad (tag), floor (tag), ceil (tag), thick,
## open: [{side: "n"|"s"|"e"|"w", c: centre along the wall (x for n/s, z for e/w), w, h, y: bottom (default y0)}], no_floor, no_ceiling, sides: which walls to build (default "nsew"),
## truss: "x" or "z" (the way trusses span; default across the short side)}
func hall(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, o: Dictionary = {}) -> void:
	var thick: float = o.get("thick", 0.6)
	var dado: float = y0 + float(o.get("dado", 4.5))
	var wt: String = o.get("wall", "wall")
	var ct: String = o.get("clad", "clad")
	var bay: float = o.get("bay", 8.0)
	var opens: Array = o.get("open", [])
	var sides: String = o.get("sides", "nsew")
	if not o.get("no_floor", false):
		b.box(String(o.get("floor", "floor")), x0, x1, y0 - 0.6, y0, z0, z1)
	if not o.get("no_ceiling", false):
		b.box(String(o.get("ceil", "clad_grey")), x0 - thick, x1 + thick, y1, y1 + 0.6, z0 - thick, z1 + thick)
	for side: String in ["n", "s", "e", "w"]:
		if not side in sides:
			continue
		var along_x := side == "n" or side == "s"
		var a0 := x0 - thick if along_x else z0
		var a1 := x1 + thick if along_x else z1
		var cut: Array = []
		for op: Dictionary in opens:
			if String(op.side) == side:
				var c: float = op.c
				var w: float = op.w
				cut.append([c - w * 0.5, c + w * 0.5, float(op.get("y", y0)), float(op.get("y", y0)) + float(op.h)])
		cut.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
		var pos := a0
		for c: Array in cut + [[a1, a1, y1, y1]]:
			var c0: float = c[0]
			var c1: float = c[1]
			if c0 > pos + 0.01:
				_wall_piece(side, x0, x1, z0, z1, thick, pos, c0, y0, y1, dado, wt, ct)
			if c1 > c0:
				if float(c[2]) > y0 + 0.01:
					_wall_piece(side, x0, x1, z0, z1, thick, c0, c1, y0, float(c[2]), dado, wt, ct)
				_wall_piece(side, x0, x1, z0, z1, thick, c0, c1, float(c[3]), y1, dado, wt, ct)
			pos = maxf(pos, c1)
		# columns on the inner face, every `bay` metres, not inside an opening
		var a := (x0 if along_x else z0) + bay
		while a < (x1 if along_x else z1) - 1.0:
			var clear := true
			for c: Array in cut:
				if a > float(c[0]) - 0.8 and a < float(c[1]) + 0.8:
					clear = false
			if clear:
				var p: Vector3
				var inward: Vector3
				match side:
					"n":
						p = Vector3(a, y0, z1 - 0.2)
						inward = Vector3.BACK * -1.0
					"s":
						p = Vector3(a, y0, z0 + 0.2)
						inward = Vector3.BACK
					"e":
						p = Vector3(x1 - 0.2, y0, a)
						inward = Vector3.LEFT
					_:
						p = Vector3(x0 + 0.2, y0, a)
						inward = Vector3.RIGHT
				ibeam("p_blue", p, Vector3(p.x, y1, p.z), 0.42, 0.32, inward)
				bbox("p_dark", p.x - 0.3, p.x + 0.3, y0, y0 + 0.5, p.z - 0.3, p.z + 0.3, 0.04, false)
			a += bay
	# roof trusses across the short side at each bay line
	var span_x: bool = String(o.get("truss", "x" if (x1 - x0) <= (z1 - z0) else "z")) == "x"
	var depth: float = o.get("truss_depth", minf(2.4, (y1 - y0) * 0.18))
	var a2 := (z0 if span_x else x0) + bay
	while a2 < (z1 if span_x else x1) - 1.0:
		var p0 := Vector3(x0, y1, a2) if span_x else Vector3(a2, y1, z0)
		var p1 := Vector3(x1, y1, a2) if span_x else Vector3(a2, y1, z1)
		truss(p0 - Vector3(0, 0.05, 0), p1 - Vector3(0, 0.05, 0), depth)
		a2 += bay


## One wall piece of a hall along `side`, from a0 to a1 along it and y0 to y1 up: concrete below the dado line (an absolute height), cladding above.
func _wall_piece(side: String, x0: float, x1: float, z0: float, z1: float, t: float, a0: float, a1: float, y0: float, y1: float, dado_y: float, wt: String, ct: String) -> void:
	var yd := clampf(dado_y, y0, y1)
	var bands: Array = []
	if yd > y0 + 0.01:
		bands.append([y0, yd, wt])
	if y1 > yd + 0.01:
		bands.append([yd, y1, ct])
	for bd: Array in bands:
		var ya: float = bd[0]
		var yb: float = bd[1]
		var tag: String = bd[2]
		match side:
			"n":
				b.box(tag, a0, a1, ya, yb, z1, z1 + t)
			"s":
				b.box(tag, a0, a1, ya, yb, z0 - t, z0)
			"e":
				b.box(tag, x1, x1 + t, ya, yb, a0, a1)
			_:
				b.box(tag, x0 - t, x0, ya, yb, a0, a1)


## A steel roof truss hanging under the ceiling from p0 to p1 (both at the ceiling underside): top and bottom chords and diagonals, painted steel.
func truss(p0: Vector3, p1: Vector3, depth: float) -> void:
	var L := p0.distance_to(p1)
	var dir := (p1 - p0) / L
	var dn := Vector3(0, -depth, 0)
	ibeam("p_grey", p0, p1, 0.26, 0.2)
	ibeam("p_grey", p0 + dn, p1 + dn, 0.26, 0.2)
	var n := maxi(2, roundi(L / 2.6))
	for i in n:
		var a := p0 + dir * (L * float(i) / float(n))
		var c := p0 + dir * (L * float(i + 1) / float(n))
		bar("p_grey", a + dn + Vector3(0, 0.1, 0), a - Vector3(0, 0.1, 0), 0.09, 0.09, dir, null, 0.0)
		if i % 2 == 0:
			bar("p_grey", a + dn + Vector3(0, 0.1, 0), c - Vector3(0, 0.1, 0), 0.08, 0.08, Vector3.UP, null, 0.0)
		else:
			bar("p_grey", a - Vector3(0, 0.1, 0), c + dn + Vector3(0, 0.1, 0), 0.08, 0.08, Vector3.UP, null, 0.0)


# ---- commit ---------------------------------------------------------------------------------------------------------------------------------------------------------------------

## Everything built so far becomes meshes under `parent` (a section's node): one per material, plus the haze.
func commit(parent: Node3D, part: String = "") -> void:
	b.commit(parent, part)
	_commit_shafts(parent)
