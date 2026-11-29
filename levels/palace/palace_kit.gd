class_name PalaceKit
extends RefCounted
## The FOINT Pervert Palace site's parts kit (levels/palace): the meshes its steel, scaffold and lights are made of, the materials, and Batch, a MultiMesh per part and material, so a
## thousand beams or tubes are one draw. Everything here is made at level load (CLAUDE.md: no materials mid-play).

const PH := "res://assets/third-party/polyhaven/%s/textures/%s_%s_1k.jpg"
const FONT := "res://assets/fonts/Rajdhani-Bold.ttf"
const FONT_WIDE := "res://assets/fonts/Orbitron-Variable.ttf"


## One part, many copies: transforms collected, then one MultiMeshInstance3D
class Batch:
	var mesh: Mesh
	var mat: Material
	var xfs: Array[Transform3D] = []
	var shadows := true

	func _init(m: Mesh, mt: Material, sh: bool = true) -> void:
		mesh = m
		mat = mt
		shadows = sh

	func add(xf: Transform3D) -> void:
		xfs.append(xf)

	func commit(parent: Node3D, nm: String) -> MultiMeshInstance3D:
		if xfs.is_empty():
			return null
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = xfs.size()
		for i in xfs.size():
			mm.set_instance_transform(i, xfs[i])
		var mi := MultiMeshInstance3D.new()
		mi.name = nm
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		xfs.clear()
		return mi


## Many parts, one mesh per material: each added mesh is copied in under its transform (SurfaceTool.append_from), so a yard of props built from primitives is a handful of draws. For
## things that never move and need no per-copy shading (a Batch keeps each copy's transform; this does not).
class Merge:
	var _st := {}            # material key -> SurfaceTool
	var _mats := {}          # material key -> Material
	var shadows := true

	func mat(key: String, m: Material) -> void:
		_mats[key] = m

	func add(key: String, mesh: Mesh, xf: Transform3D, surface: int = 0) -> void:
		var st: SurfaceTool = _st.get(key)
		if st == null:
			st = SurfaceTool.new()
			_st[key] = st
		st.append_from(mesh, surface, xf)

	func commit(parent: Node3D, nm: String, range_end: float = 0.0) -> void:
		for key: String in _st:
			var st: SurfaceTool = _st[key]
			var mi := MeshInstance3D.new()
			mi.name = nm + "_" + key
			mi.mesh = st.commit()
			mi.material_override = _mats.get(key)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if range_end > 0.0:
				mi.visibility_range_end = range_end
				mi.visibility_range_end_margin = 8.0
			parent.add_child(mi)
		_st.clear()


## Cables, hoses and ropes: each a smooth tube through its points (Catmull-Rom), all of one material in one mesh
class Rope:
	var _st := SurfaceTool.new()
	var _any := false

	func _init() -> void:
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func add(pts: PackedVector3Array, r: float, sides: int = 5, per_m: float = 3.0) -> void:
		if pts.size() < 2:
			return
		var path := PackedVector3Array()
		for i in pts.size() - 1:
			var p0 := pts[maxi(i - 1, 0)]
			var p1 := pts[i]
			var p2 := pts[i + 1]
			var p3 := pts[mini(i + 2, pts.size() - 1)]
			var n := maxi(1, int(p1.distance_to(p2) * per_m))
			for k in n:
				var t := float(k) / n
				path.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))
		path.append(pts[pts.size() - 1])
		var prev := PackedVector3Array()
		var vlen := 0.0
		for i in path.size():
			var d := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
			var ref := Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT
			var s := d.cross(ref).normalized()
			var u := s.cross(d)
			if i > 0:
				vlen += path[i].distance_to(path[i - 1])
			var ring := PackedVector3Array()
			for k in sides + 1:
				var a := TAU * k / sides
				ring.append(path[i] + (s * cos(a) + u * sin(a)) * r)
			if i > 0:
				for k in sides:
					var n0 := (prev[k] - path[i - 1]).normalized()
					var n1 := (prev[k + 1] - path[i - 1]).normalized()
					var n2 := (ring[k + 1] - path[i]).normalized()
					var n3 := (ring[k] - path[i]).normalized()
					var v0 := Vector2(float(k) / sides, vlen - path[i].distance_to(path[i - 1]))
					var v1 := Vector2(float(k + 1) / sides, v0.y)
					var v2 := Vector2(float(k + 1) / sides, vlen)
					var v3 := Vector2(float(k) / sides, vlen)
					for q: Array in [[prev[k], n0, v0], [ring[k + 1], n2, v2], [prev[k + 1], n1, v1], [prev[k], n0, v0], [ring[k], n3, v3], [ring[k + 1], n2, v2]]:
						_st.set_normal(q[1])
						_st.set_uv(q[2])
						_st.add_vertex(q[0])
			prev = ring
		_any = true

	func commit(parent: Node3D, nm: String, m: Material, shadows: bool = false) -> MeshInstance3D:
		if not _any:
			return null
		var mi := MeshInstance3D.new()
		mi.name = nm
		mi.mesh = _st.commit()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		return mi


## A downloaded model's meshes as parts, each with its transform inside the model and its own material per surface: [{name, mesh, xf}]. For copying a model into a Batch or a Merge
## rather than instancing its scene once per copy.
static func model_parts(path: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var sc := load(path) as PackedScene
	if sc == null:
		push_error("PalaceKit: no model " + path)
		return out
	var n: Node3D = sc.instantiate()
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var xf := Transform3D()
		var q: Node = mi
		while q != n and q != null:
			xf = (q as Node3D).transform * xf
			q = q.get_parent()
		out.append({"name": String(mi.name), "mesh": mi.mesh, "xf": xf})
	n.free()
	return out


## A heap (sand, gravel, spoil) as a mesh: rings round a centre, its profile a soft cone lumped by noise, UVs in metres (x, z) for a triplanar-free ground material. Returns [mesh, tris]
## (the triangles, world-placed at `at`, for World.add_mesh so the heap can be walked over).
static func mound(at: Vector3, r: float, h: float, seed: int, stretch: Vector2 = Vector2.ONE) -> Array:
	var fn := FastNoiseLite.new()
	fn.seed = seed
	fn.frequency = 0.9
	fn.fractal_octaves = 3
	var rings := 9
	var sides := 22
	var pts: Array[PackedVector3Array] = []
	for i in rings + 1:
		var ring := PackedVector3Array()
		var u := float(i) / rings
		for k in sides:
			var a := TAU * k / sides
			var dir := Vector2(cos(a) * stretch.x, sin(a) * stretch.y)
			var rr := r * u * (1.0 + 0.16 * fn.get_noise_2d(cos(a) * 2.0, sin(a) * 2.0))
			var y := h * pow(1.0 - u * u, 1.15) * (1.0 + 0.12 * fn.get_noise_2d(dir.x * rr, dir.y * rr) * u)
			ring.append(Vector3(dir.x * rr, maxf(y, 0.0) if i < rings else -0.02, dir.y * rr))
		pts.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := PackedVector3Array()
	for i in rings:
		for k in sides:
			var k2 := (k + 1) % sides
			var quad: Array[Vector3] = [pts[i][k], pts[i][k2], pts[i + 1][k2], pts[i + 1][k]]
			for idx: int in [0, 2, 1, 0, 3, 2]:
				var p: Vector3 = quad[idx]
				st.set_uv(Vector2(p.x + at.x, p.z + at.z))
				st.set_color(Color(1, 1, 1, 1))
				st.add_vertex(p)
				tris.append(p + at)
	st.index()      # (so a Merge takes it alongside the indexed primitive meshes)
	st.generate_normals()
	st.generate_tangents()
	return [st.commit(), tris]


## A member from a to b: a unit part along its own +Y (length 1, centred) stretched between two points, its section scaled by w (local X) and d (local Z). For a member that is
## not upright, local X points up (so an I-beam's flanges are top and bottom); roll turns the section about the member.
static func span(a: Vector3, b: Vector3, w: float = 1.0, d: float = 1.0, roll: float = 0.0) -> Transform3D:
	var y := b - a
	var L := y.length()
	if L < 1e-5:
		return Transform3D(Basis().scaled(Vector3.ZERO), a)
	var yn := y / L
	var ref := Vector3.UP if absf(yn.y) < 0.95 else Vector3.FORWARD
	var z := ref.cross(yn).normalized()
	var x := yn.cross(z)
	var bs := Basis(x, yn, z)
	if roll != 0.0:
		bs = bs * Basis(Vector3.UP, roll)
	return Transform3D(bs.scaled_local(Vector3(w, L, d)), (a + b) * 0.5)


## An I-beam (wide-flange) section along +Y, length 1, centred: its depth h along local X (flanges at +-X), its width w along Z. Laid with span() its flanges are top and bottom.
static func ibeam_mesh(h: float = 0.36, w: float = 0.2, tf: float = 0.022, tw: float = 0.014) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# three boxes: the two flanges and the web (in local X = depth of the section, Z = width)
	var parts: Array[AABB] = [AABB(Vector3(-h * 0.5, -0.5, -w * 0.5), Vector3(tf, 1.0, w)), AABB(Vector3(h * 0.5 - tf, -0.5, -w * 0.5), Vector3(tf, 1.0, w)),
		AABB(Vector3(-h * 0.5 + tf, -0.5, -tw * 0.5), Vector3(h - 2.0 * tf, 1.0, tw))]
	for bx: AABB in parts:
		_box_into(st, bx)
	st.generate_tangents()
	return st.commit()


static func _box_into(st: SurfaceTool, bx: AABB) -> void:
	var p0 := bx.position
	var p1 := bx.end
	var faces := [
		[Vector3(1, 0, 0), [Vector3(p1.x, p0.y, p0.z), Vector3(p1.x, p1.y, p0.z), Vector3(p1.x, p1.y, p1.z), Vector3(p1.x, p0.y, p1.z)]],
		[Vector3(-1, 0, 0), [Vector3(p0.x, p0.y, p1.z), Vector3(p0.x, p1.y, p1.z), Vector3(p0.x, p1.y, p0.z), Vector3(p0.x, p0.y, p0.z)]],
		[Vector3(0, 0, 1), [Vector3(p1.x, p0.y, p1.z), Vector3(p1.x, p1.y, p1.z), Vector3(p0.x, p1.y, p1.z), Vector3(p0.x, p0.y, p1.z)]],
		[Vector3(0, 0, -1), [Vector3(p0.x, p0.y, p0.z), Vector3(p0.x, p1.y, p0.z), Vector3(p1.x, p1.y, p0.z), Vector3(p1.x, p0.y, p0.z)]],
		[Vector3(0, 1, 0), [Vector3(p0.x, p1.y, p0.z), Vector3(p0.x, p1.y, p1.z), Vector3(p1.x, p1.y, p1.z), Vector3(p1.x, p1.y, p0.z)]],
		[Vector3(0, -1, 0), [Vector3(p0.x, p0.y, p1.z), Vector3(p0.x, p0.y, p0.z), Vector3(p1.x, p0.y, p0.z), Vector3(p1.x, p0.y, p1.z)]],
	]
	for f: Array in faces:
		var n: Vector3 = f[0]
		var q: Array = f[1]
		var uv := [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_uv(uv[k])
			st.add_vertex(q[k])


## A seamless stain noise (soft blotches at a few sizes) for shaders to read in world space
static func noise_tex(seed: int, freq: float, size: int = 512) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = 5
	n.fractal_gain = 0.55
	n.seed = seed
	var t := NoiseTexture2D.new()
	t.width = size
	t.height = size
	t.seamless = true
	t.noise = n
	t.generate_mipmaps = true
	return t


static func box_mesh() -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3.ONE
	return m


## A tube along +Y, length 1, radius 1 (scale the section by the radius)
static func tube_mesh(sides: int = 8) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 1.0
	m.bottom_radius = 1.0
	m.height = 1.0
	m.radial_segments = sides
	m.rings = 1
	return m


static func ball_mesh(r: float = 1.0) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 8
	m.rings = 4
	return m


# ---------------------------------------------------------------------------------------------- materials

## A photographed Poly Haven set on a lit material, laid in world space (no part needs UVs). o: {tile (metres), tint, rough, metal, normal}
static func ph(set_name: String, o: Dictionary = {}) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var diff := PH % [set_name, set_name, "diff"]
	if ResourceLoader.exists(diff):
		m.albedo_texture = load(diff)
	m.albedo_color = o.get("tint", Color.WHITE)
	var nor := PH % [set_name, set_name, "nor_gl"]
	if ResourceLoader.exists(nor):
		m.normal_enabled = true
		m.normal_texture = load(nor)
		m.normal_scale = float(o.get("normal", 1.0))
	var arm := PH % [set_name, set_name, "arm"]
	var rough := PH % [set_name, set_name, "rough"]
	if ResourceLoader.exists(arm):
		m.roughness_texture = load(arm)
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic_texture = load(arm)
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	elif ResourceLoader.exists(rough):
		m.roughness_texture = load(rough)
	m.roughness = float(o.get("rough", 1.0))
	m.metallic = float(o.get("metal", 0.0))
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	var s := 1.0 / float(o.get("tile", 2.0))
	m.uv1_scale = Vector3(s, s, s)
	m.uv1_triplanar_sharpness = 4.0
	return m


## One photographed texture (not a Poly Haven set) on a lit material, laid in world space
static func ph_single(path: String, tint: Color, tile: float, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(path)
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = metal
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / tile
	return m


static func plain(c: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


static func glow(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c * 0.2
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.roughness = 0.6
	return m


## Red and white hazard stripes (the crane's jib tip, the hoist gate), drawn into a small texture at load
static func stripes(a: Color, b: Color, rough: float = 0.5) -> StandardMaterial3D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			img.set_pixel(x, y, a if ((x + y) / 16) % 2 == 0 else b)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = rough
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(1.6, 1.6, 1.6)
	return m


## A flat sign: lettering on a board, unshaded so it reads at night (lit signage), or shaded (painted on)
static func sign_text(parent: Node3D, text: String, at: Transform3D, size: int, color: Color, lit: bool, wide: bool = false, outline: Color = Color(0, 0, 0, 0)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load(FONT_WIDE if wide else FONT)
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = color
	l.shaded = not lit
	l.double_sided = false
	l.no_depth_test = false
	l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	if outline.a > 0.0:
		l.outline_size = 8
		l.outline_modulate = outline
	else:
		l.outline_size = 0
	l.transform = at
	parent.add_child(l)
	return l
