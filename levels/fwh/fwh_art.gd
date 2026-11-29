class_name FwhArt
extends RefCounted
## FOINT WAREHOUSE (slice): the baked art. Loads a zone's meshes (assets/fwh/<zone>.bin) and lightmap (assets/fwh/<zone>_lm.png), both made by tools/fwh, into one mesh under the level, makes its
## materials once, and afterwards only turns the alarm's light up and down and hides the zones that cannot be seen.

const DIR := "res://assets/fwh/"
const LM := preload("res://levels/fwh/fwh_lm.gdshader")
const VX := preload("res://levels/fwh/fwh_vx.gdshader")
const DECAL := preload("res://levels/fwh/fwh_decal.gdshader")
const GLOW := preload("res://levels/fwh/fwh_glow.gdshader")
const SIGN := preload("res://levels/fwh/fwh_sign.gdshader")
const LIT := preload("res://levels/fwh/fwh_lit.gdshader")
const GLOW_GAIN := 0.5      # lamp glass bright enough to bloom and still its own colour
## how much of the room each surface throws back
const GLOSS := {"floor_plate": 0.3, "floor_concrete": 0.22, "wall_lower": 0.14, "wall_upper": 0.1, "wall_violet": 0.16, "wall_green": 0.18, "wall_blue": 0.2, "wall_dock": 0.16, "cont_red": 0.22, "cont_teal": 0.22, "cont_cream": 0.2, "cont_orange": 0.22, "trim": 0.22, "hull_yellow": 0.26, "hull_teal": 0.26, "hull_cream": 0.22,
	"hull_red": 0.26, "hull_orange": 0.26, "hull_slate": 0.2, "cast": 0.26, "steel": 0.7, "roof": 0.55, "grate": 0.3, "rubber": 0.12, "pod_cream": 0.24, "pod_teal": 0.28, "pod_red": 0.28}

class Zone:
	var node: MeshInstance3D
	var mats: Array[ShaderMaterial] = []     # the lit ones
	var glows: Array[ShaderMaterial] = []
	var alarm := -1.0
	var paints: Dictionary = {}              # texture name -> its lit materials

var level: Node3D
var zones: Dictionary = {}      # name -> Zone
var props: Dictionary = {}      # zone -> its small props (FwhProps)
var models: Dictionary = {}     # name -> ArrayMesh: what moves (assets/fwh/dyn.bin)
var _lit: Dictionary = {}       # texture name -> its lit material, shared by every model


func _init(p_level: Node3D) -> void:
	level = p_level


static func exists(zone: String) -> bool:
	return FileAccess.file_exists(DIR + zone + ".bin")


## env: the room's panorama for the sheen. gain: its baked light, up or down.
func load_zone(zone: String, env: Texture2D, gain: float = 1.0, env_gain: float = 1.0) -> bool:
	var f := FileAccess.open(DIR + zone + ".bin", FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "FWH2":
		push_error("FwhArt: no " + zone)
		return false
	var head: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	var base := f.get_position()
	var z := Zone.new()
	var mesh := ArrayMesh.new()
	var lm: Texture2D = load(DIR + zone + "_lm.png")
	for s: Dictionary in head.surf:
		var kind: String = s.kind
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _bytes(f, base, s.pos).to_vector3_array()
		arr[Mesh.ARRAY_NORMAL] = _bytes(f, base, s.nor).to_vector3_array()
		arr[Mesh.ARRAY_TEX_UV] = _bytes(f, base, s.uv).to_vector2_array()
		arr[Mesh.ARRAY_TEX_UV2] = _bytes(f, base, s.uv2).to_vector2_array()
		arr[Mesh.ARRAY_COLOR] = _bytes(f, base, s.col).to_color_array()
		arr[Mesh.ARRAY_INDEX] = _bytes(f, base, s.idx).to_int32_array()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var m := ShaderMaterial.new()
		match kind:
			"lm":
				m.shader = LM
				m.set_shader_parameter(&"lm", lm)
			"vx":
				m.shader = VX
			"decal":
				m.shader = DECAL
			"sign":
				m.shader = SIGN
			_:
				m.shader = GLOW
				m.set_shader_parameter(&"gain", GLOW_GAIN)
		if kind != "glow":
			m.set_shader_parameter(&"tex", load("%stex/%s.png" % [DIR, "rubber" if s.mat == "belt" else s.mat]))
		if s.mat == "belt":
			m.set_shader_parameter(&"scroll", 1.0)
		if kind == "lm" or kind == "vx" or kind == "decal":
			m.set_shader_parameter(&"env", env)
			m.set_shader_parameter(&"env_gain", env_gain)
			m.set_shader_parameter(&"gloss", 0.08 if kind == "decal" else float(GLOSS.get(s.mat, 0.2)))
			m.set_shader_parameter(&"gain", gain)
			z.mats.append(m)
			if kind != "decal":
				if not z.paints.has(s.mat):
					z.paints[s.mat] = []
				(z.paints[s.mat] as Array).append(m)
		else:
			z.glows.append(m)
		if kind == "decal":
			m.render_priority = 1
		elif kind == "sign":
			m.render_priority = 2
		mesh.surface_set_material(mesh.get_surface_count() - 1, m)
	z.node = MeshInstance3D.new()
	z.node.name = "Art_" + zone
	z.node.mesh = mesh
	z.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(z.node)
	zones[zone] = z
	return true


## What moves: every model as one mesh, its surfaces sharing a lit material per texture.
func load_models() -> void:
	var f := FileAccess.open(DIR + "dyn.bin", FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "FWH2":
		push_error("FwhArt: no models")
		return
	var head: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	var base := f.get_position()
	for s: Dictionary in head.surf:
		var mesh: ArrayMesh = models.get(s.model)
		if mesh == null:
			mesh = ArrayMesh.new()
			models[s.model] = mesh
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _bytes(f, base, s.pos).to_vector3_array()
		arr[Mesh.ARRAY_NORMAL] = _bytes(f, base, s.nor).to_vector3_array()
		arr[Mesh.ARRAY_TEX_UV] = _bytes(f, base, s.uv).to_vector2_array()
		arr[Mesh.ARRAY_TEX_UV2] = _bytes(f, base, s.uv2).to_vector2_array()
		arr[Mesh.ARRAY_COLOR] = _bytes(f, base, s.col).to_color_array()
		arr[Mesh.ARRAY_INDEX] = _bytes(f, base, s.idx).to_int32_array()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _model_mat(s.kind, s.mat))


func _model_mat(kind: String, tex: String) -> ShaderMaterial:
	var key := kind + tex
	if _lit.has(key):
		return _lit[key]
	var m := ShaderMaterial.new()
	match kind:
		"glow":
			m.shader = GLOW
			m.set_shader_parameter(&"gain", GLOW_GAIN)
		"decal":
			m.shader = preload("res://levels/fwh/fwh_lit_decal.gdshader")
			m.set_shader_parameter(&"tex", load("%stex/%s.png" % [DIR, tex]))
			m.render_priority = 1
		_:
			m.shader = LIT
			m.set_shader_parameter(&"tex", load("%stex/%s.png" % [DIR, tex]))
			m.set_shader_parameter(&"gloss", float(GLOSS.get(tex, 0.2)))
	_lit[key] = m
	return m


## A room in other colours, at once: paints: {texture name: colour} for what stands in it and, under `moving`, for what moves; light: what its baked light leans to, and how far.
func recolour(zone: String, paints: Dictionary, light: Color, light_k: float, moving: Node) -> void:
	var z: Zone = zones.get(zone)
	if z == null:
		return
	for m in z.mats:
		m.set_shader_parameter(&"light_to", light)
		m.set_shader_parameter(&"light_k", light_k)
	for m in z.glows:
		m.set_shader_parameter(&"accent_k", 1.0)
	for tex: String in paints:
		for m: ShaderMaterial in z.paints.get(tex, []):
			m.set_shader_parameter(&"paint", paints[tex])
			m.set_shader_parameter(&"paint_k", 1.0)
	var made := {}
	var of := func(m: ShaderMaterial) -> ShaderMaterial:
		var key: Variant = _lit.find_key(m) if m != null else null
		if key == null or m.shader != LIT:
			return null
		for tex: String in paints:
			if String(key).ends_with(tex):
				if not made.has(tex):
					var q: ShaderMaterial = m.duplicate()
					q.set_shader_parameter(&"paint", paints[tex])
					q.set_shader_parameter(&"paint_k", 1.0)
					made[tex] = q
				return made[tex]
		return null
	for mi: MeshInstance3D in moving.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var q: ShaderMaterial = of.call(mi.mesh.surface_get_material(i) as ShaderMaterial)
				if q != null:
					mi.set_surface_override_material(i, q)
	for mm: MultiMeshInstance3D in moving.find_children("*", "MultiMeshInstance3D", true, false):
		if mm.multimesh == null or not (mm.multimesh.mesh is ArrayMesh):
			continue
		var mesh: ArrayMesh = mm.multimesh.mesh.duplicate()
		for i in mesh.get_surface_count():
			var q: ShaderMaterial = of.call(mesh.surface_get_material(i) as ShaderMaterial)
			if q != null:
				mesh.surface_set_material(i, q)
		mm.multimesh.mesh = mesh


## One copy of a model, under `parent`.
func model(nm: String, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = models.get(nm)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Many copies of a model in one draw per surface; the caller moves them.
func many(nm: String, n: int, parent: Node3D) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = models[nm]
	mm.instance_count = n
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "many_" + nm
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-160, -60, -120), Vector3(380, 130, 340))
	parent.add_child(mmi)
	return mm


static func _bytes(f: FileAccess, base: int, at: Array) -> PackedByteArray:
	f.seek(base + int(at[0]))
	return f.get_buffer(int(at[1]))


## The alarm's light in a zone, 0..1 (its pulse is the caller's), and how far the ordinary light drops meanwhile.
func set_alarm(zone: String, k: float, gain: float) -> void:
	var z: Zone = zones.get(zone)
	if z == null or absf(z.alarm - k) < 0.01:
		return
	z.alarm = k
	for m in z.mats:
		m.set_shader_parameter(&"alarm", k)
		m.set_shader_parameter(&"gain", gain)


func show_zone(zone: String, on: bool) -> void:
	if props.has(zone):
		(props[zone] as Node3D).visible = on
	var z: Zone = zones.get(zone)
	if z != null and z.node.visible != on:
		z.node.visible = on
