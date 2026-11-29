class_name FwhForemanView
extends Node3D
## THE FOREMAN's look (FwhForeman is the simulation): the old warehouse's Foreman model (assets/objects/foreman/fw_foreman.glb) at life size, repainted in FOINT
## WAREHOUSE's colours by fwh_foreman.gdshader, posed every frame from FwhForeman.pose() the way the original's view did it (levels/warehouse/wh_views.gd, JS
## foreman-model.js): legs and arms stretched between their joints, the flywheel eye behind two lids that part as it opens, the pods tipping up for a salvo, jets for
## the ram. And its tells on the floor (JS foreman-effects.js, wh_guidance.gd): the ram's lane with its chevrons, missile rings that fill before the bolt lands, purge
## lanes that charge amber and go live blue, the press's mark, the sweep's arc, the pile driver's waves, the cargo's marks and the crates coming down; the health
## cells it sheds. 2026-11-25.

const MODEL := "res://assets/objects/foreman/fw_foreman.glb"
const EYE_AT := Vector3(0.0, 7.2, 3.7)

var fm: FwhForeman
var lv: FwhLevel
var root: Node3D
var torso: Node3D
var parts: Dictionary = {}          # "FmHand_R" -> its node
var _rest: Dictionary = {}          # beam part -> its rest scale (x and z are its thickness)
var _paints: Array[ShaderMaterial] = []
var ring_mat: StandardMaterial3D    # the lamp ring round the eye
var core_mat: StandardMaterial3D    # the eye
var eye_light: OmniLight3D
var _wheel := 0.0
var _pod := 0.0
# the tells
var _amber: StandardMaterial3D
var _hot: StandardMaterial3D
var _white: StandardMaterial3D
var _blue: StandardMaterial3D
var _steel: StandardMaterial3D
var _stamp: MeshInstance3D
var _sweep: MeshInstance3D
var _ram: MeshInstance3D
var _chev: Array[MeshInstance3D] = []
var _missiles: Array[Dictionary] = []      # {ring, fill, bolt, trail}
var _lanes: Array[MeshInstance3D] = []
var _waves: Array[MeshInstance3D] = []
var _drop_marks: Array[MeshInstance3D] = []
var _crates: Array[Node3D] = []           # the crates: falling, then lying where they landed
var _cells: Array[MeshInstance3D] = []
var _cell_mat: StandardMaterial3D


func _init(p_lv: FwhLevel, p_fm: FwhForeman) -> void:
	lv = p_lv
	fm = p_fm
	name = "ForemanView"


func build() -> void:
	root = (load(MODEL) as PackedScene).instantiate()
	root.name = "Foreman"
	add_child(root)
	var st: Array[Node] = [root]
	while not st.is_empty():
		var n: Node = st.pop_back()
		if n != root and String(n.name).begins_with("Fm"):
			parts[String(n.name)] = n
		st.append_array(n.get_children())
	torso = parts["FmTorso"]
	for k: String in parts:
		if k.begins_with("FmLeg") or k.begins_with("FmArm"):
			_rest[k] = (parts[k] as Node3D).scale
	_paint()
	eye_light = OmniLight3D.new()      # (not the level's lamp(): that cools anything warm toward the house light)
	eye_light.position = EYE_AT + Vector3(0.0, 0.0, 2.8)
	eye_light.light_color = Color(1.0, 0.3, 0.12)
	eye_light.light_energy = 2.2
	eye_light.omni_range = 12.0
	eye_light.light_specular = 0.5
	eye_light.shadow_enabled = false
	torso.add_child(eye_light)
	for s: String in ["L", "R"]:
		(parts["FmJet_" + s] as Node3D).visible = false
	_build_tells()
	update(0.0)


## Repaint the old model: each mesh's imported material keeps its old name ("obc_..._289", "fmEyeLamp_298"), whose number says what it was; the part it belongs to picks
## the new colour (the mesh node names can't carry it: the glTF import makes them unique by appending digits).
func _paint() -> void:
	var cols := {
		"yellow": [Color(0.86, 0.6, 0.07), 0.2, 0.5],
		"orange": [Color(0.86, 0.33, 0.05), 0.2, 0.5],
		"graphite": [Color(0.085, 0.09, 0.1), 0.35, 0.45],
		"black": [Color(0.03, 0.03, 0.035), 0.3, 0.6],
		"steel": [Color(0.5, 0.51, 0.53), 0.8, 0.35],
		"red": [Color(0.55, 0.07, 0.04), 0.2, 0.48],
	}
	var made := {}
	var means := {}
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.035
	fn.fractal_octaves = 4
	var noise := NoiseTexture2D.new()
	noise.width = 256
	noise.height = 256
	noise.seamless = true
	noise.noise = fn
	noise.generate_mipmaps = true
	var detail: Texture2D = load("res://assets/third-party/polyhaven/metal_plate_02/textures/metal_plate_02_nor_gl_1k.jpg")
	ring_mat = _glow(Color(1.0, 0.3, 0.12), 2.2)
	core_mat = _glow(Color(0.42, 0.9, 1.0), 2.5)
	var jet := StandardMaterial3D.new()
	jet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	jet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	jet.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	jet.disable_fog = true
	jet.albedo_color = Color(1.0, 0.62, 0.25, 0.85)
	jet.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st: Array[Node] = [root]
	while not st.is_empty():
		var n: Node = st.pop_back()
		st.append_array(n.get_children())
		if not n is MeshInstance3D:
			continue
		var mi := n as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sm := mi.mesh.surface_get_material(0)
		var mname := sm.resource_name if sm != null else ""
		var key := "M" + mname.get_slice("_", mname.get_slice_count("_") - 1)
		var part := String(mi.get_parent().name)
		match key:
			"M298":
				mi.material_override = ring_mat
				continue
			"M296":
				mi.material_override = core_mat
				continue
			"M293":
				mi.material_override = _glow(Color(1.0, 0.6, 0.15), 1.6)
				continue
			"M294":
				mi.material_override = jet
				continue
		var old := mi.get_active_material(0) as StandardMaterial3D
		if old == null or old.albedo_texture == null:
			continue
		var col := "yellow"
		match key:
			"M289", "M295":
				if part.begins_with("FmFoot") or part.begins_with("FmKnee") or part.begins_with("FmElbow") or part.begins_with("FmArmL") or part.begins_with("FmLegL") or key == "M295":
					col = "graphite"
				elif part == "FmHand_R":
					col = "red"
				elif part.begins_with("FmPod"):
					col = "orange"
			"M290":
				col = "graphite"
			"M291":
				col = "black"
			"M292":
				col = "steel"
			"M112", "M297":
				col = "steel" if part == "FmHand_L" else ("orange" if part.begins_with("FmPod") else "yellow")
		var tex := old.albedo_texture
		var id := "%s|%d" % [col, tex.get_instance_id()]
		if not made.has(id):
			if not means.has(tex):
				means[tex] = _mean(tex)
			var c: Array = cols[col]
			var m := ShaderMaterial.new()
			m.shader = preload("res://levels/fwh/fwh_foreman.gdshader")
			m.set_shader_parameter(&"paint", c[0])
			m.set_shader_parameter(&"metal_paint", c[1])
			m.set_shader_parameter(&"rough", c[2])
			m.set_shader_parameter(&"plate", tex)
			m.set_shader_parameter(&"plate_mean", means[tex])
			m.set_shader_parameter(&"scuff", 0.3 if col == "steel" else 0.16)
			m.set_shader_parameter(&"foot_y", 0.0)
			m.set_shader_parameter(&"noise_tex", noise)
			m.set_shader_parameter(&"detail_n", detail)
			_paints.append(m)
			made[id] = m
		mi.material_override = made[id]


static func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c * e
	return m


static func _mean(tex: Texture2D) -> float:
	var img := tex.get_image()
	if img == null:
		return 0.5
	if img.is_compressed():
		img.decompress()
	img.resize(16, 16, Image.INTERPOLATE_BILINEAR)
	var sum := 0.0
	for j in 16:
		for i in 16:
			var c := img.get_pixel(i, j)
			sum += c.r * 0.3 + c.g * 0.59 + c.b * 0.11
	return maxf(0.02, sum / 256.0)


# ---- the tells ----------------------------------------------------------------------------------------------------------------------------------------------------------------

static func _unlit(c: Color, a: float, add: bool = true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.disable_fog = true
	m.albedo_color = Color(c.r, c.g, c.b, a)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	return m


func _mi(mesh: Mesh, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


## A flat ring r0..r1 on the floor (r0 0: a disc), n sides
static func _ring(r0: float, r1: float, n: int = 40) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a0 := TAU * float(i) / float(n)
		var a1 := TAU * float(i + 1) / float(n)
		var p := [Vector3(cos(a0) * r0, 0, sin(a0) * r0), Vector3(cos(a0) * r1, 0, sin(a0) * r1), Vector3(cos(a1) * r1, 0, sin(a1) * r1), Vector3(cos(a1) * r0, 0, sin(a1) * r0)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p[k])
	return st.commit()


## An upright band of radius 1, h high: the pile driver's wave (scaled out by its radius)
static func _band(h: float, n: int = 64) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a0 := TAU * float(i) / float(n)
		var a1 := TAU * float(i + 1) / float(n)
		var p := [Vector3(cos(a0), 0, sin(a0)), Vector3(cos(a0), h, sin(a0)), Vector3(cos(a1), h, sin(a1)), Vector3(cos(a1), 0, sin(a1))]
		var uv := [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uv[k])
			st.set_normal(Vector3(p[k].x, 0, p[k].z))
			st.add_vertex(p[k])
	return st.commit()


## A half annulus in front (+z) out to r: the sweep's reach
static func _sector(r0: float, r1: float, a0: float, a1: float, n: int = 32) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var b0 := lerpf(a0, a1, float(i) / float(n))
		var b1 := lerpf(a0, a1, float(i + 1) / float(n))
		var p := [Vector3(sin(b0) * r0, 0, cos(b0) * r0), Vector3(sin(b0) * r1, 0, cos(b0) * r1), Vector3(sin(b1) * r1, 0, cos(b1) * r1), Vector3(sin(b1) * r0, 0, cos(b1) * r0)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p[k])
	return st.commit()


func _build_tells() -> void:
	_amber = _unlit(Color(1.0, 0.71, 0.18), 0.55)
	_hot = _unlit(Color(1.0, 0.28, 0.16), 0.7)
	_white = _unlit(Color(1.0, 0.93, 0.71), 0.9)
	_blue = _unlit(Color(0.09, 0.48, 0.86), 0.13)
	_steel = StandardMaterial3D.new()
	_steel.albedo_color = Color(0.2, 0.29, 0.34)
	_steel.metallic = 0.6
	_steel.roughness = 0.4
	_stamp = _mi(_ring(2.25, 2.6), _hot)
	var fill := _mi(_ring(0.0, 2.25), _unlit(Color(1.0, 0.28, 0.16), 0.2))
	fill.name = "stamp_fill"
	_stamp.add_child(fill)
	fill.visible = true
	# the sweep: the fork's reach round its front, from its fork side across to its press side (boss space)
	_sweep = _mi(_sector(3.4, 10.4, -PI * 0.62, PI * 0.38), _unlit(Color(1.0, 0.28, 0.16), 0.22))
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	_ram = _mi(plane, _amber)
	var bx := BoxMesh.new()
	for _i in 6:
		_chev.append(_mi(bx, _white))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.32
	cone.height = 1.6
	var trail := CylinderMesh.new()
	trail.top_radius = 0.24
	trail.bottom_radius = 0.05
	trail.height = 3.0
	var mring := _ring(2.1, 2.35)
	var mfill := _ring(0.0, 2.1)
	for _i in 6:
		var bolt := _mi(cone, _steel)
		bolt.rotation.z = PI
		_missiles.append({"ring": _mi(mring, _amber), "fill": _mi(mfill, _hot), "bolt": bolt, "trail": _mi(trail, _white)})
	for _i in 2:
		var lm := ShaderMaterial.new()
		lm.shader = preload("res://levels/fwh/fwh_purge.gdshader")
		_lanes.append(_mi(plane, lm))
	var wave_m := _unlit(Color(1.0, 0.62, 0.2), 0.6)
	var band := _band(0.9)
	for _i in 2:
		var w := _mi(band, wave_m)
		var floor_r := _mi(_ring(0.96, 1.0, 64), _hot)
		w.add_child(floor_r)
		floor_r.visible = true
		_waves.append(w)
	var sq := _square_frame(2.0, 0.22)
	for _i in 3:
		var m := _mi(sq, _hot)
		var f := _mi(_square(2.0), _unlit(Color(1.0, 0.28, 0.16), 0.16))
		m.add_child(f)
		f.visible = true
		_drop_marks.append(m)
		var c := lv.art.model("fm_cargo", self)
		c.visible = false
		_crates.append(c)
	_cell_mat = StandardMaterial3D.new()
	_cell_mat.albedo_color = Color(0.1, 0.4, 0.15)
	_cell_mat.emission_enabled = true
	_cell_mat.emission = Color(0.3, 1.0, 0.45)
	_cell_mat.emission_energy_multiplier = 1.6
	var cb := BoxMesh.new()
	cb.size = Vector3(0.55, 0.55, 0.55)
	for _i in 8:
		_cells.append(_mi(cb, _cell_mat))


static func _square(h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in [Vector3(-h, 0, -h), Vector3(h, 0, -h), Vector3(h, 0, h), Vector3(-h, 0, -h), Vector3(h, 0, h), Vector3(-h, 0, h)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(p)
	return st.commit()


static func _square_frame(h: float, w: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := h - w
	for q: Array in [[-h, h, -h, -g], [-h, h, g, h], [-h, -g, -g, g], [g, h, -g, g]]:
		var x0: float = q[0]
		var x1: float = q[1]
		var z0: float = q[2]
		var z1: float = q[3]
		for p: Vector3 in [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	return st.commit()


## A small quad in each of its tells' materials at `at`, for the level's load-time warm-up (the first draw of a material mid-fight would hitch); the caller frees them.
func warm_meshes(parent: Node3D, at: Vector3) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var mats: Array[Material] = [_lanes[0].material_override, _amber, _hot, _white, _steel, _cell_mat, _waves[0].material_override, _sweep.material_override, ring_mat, core_mat]
	var q := QuadMesh.new()
	q.size = Vector2(0.2, 0.2)
	for i in mats.size():
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mats[i]
		mi.position = at + Vector3(float(i) * 0.25, 0.0, 0.0)
		parent.add_child(mi)
		out.append(mi)
	return out


# ---- every frame --------------------------------------------------------------------------------------------------------------------------------------------------------------

func update(dt: float) -> void:
	_pose(dt)
	_tells()
	_events()


func _pose(dt: float) -> void:
	var f := fm.fall()
	var p := fm.pose()
	root.position = Vector3(fm.x, -f * 3.4, fm.z)
	root.rotation = Vector3(0.0, fm.yaw, 0.0)
	torso.position = Vector3(0.0, p.bob, 0.0)
	torso.rotation = Vector3(p.lean + f * 0.38, 0.0, 0.0)
	var fight := fm.mode == "fight"
	var ram_on := fight and fm.move == "ram" and fm.mt >= FwhForeman.RAM_WARN
	_pod = move_toward(_pod, -0.45 if fight and fm.move == "salvo" else 0.0, dt * 2.2) if dt > 0.0 else 0.0
	for s: String in ["L", "R"]:
		var side := 1.0 if s == "R" else -1.0
		(parts["FmPod_" + s] as Node3D).rotation.x = _pod
		(parts["FmShoulder_" + s] as Node3D).rotation.z = side * (0.12 + float(fm.phase - 1) * 0.1)
		(parts["FmJet_" + s] as Node3D).visible = ram_on
	# the eye: the flywheel turns (faster while it is open), the lids part, the core lights
	_wheel += dt * (maxf(0.0, 1.0 - fm.mt / 3.2) if fm.mode == "dying" else (0.0 if fm.dead else (4.0 if fm.exposed else float(fm.phase))))
	(parts["FmWheel"] as Node3D).rotation.z = _wheel
	var ap := fm.core_aperture()
	(parts["FmPupil"] as Node3D).rotation.z = -_wheel
	(parts["FmPupil"] as Node3D).visible = ap > 0.2
	(parts["FmCore"] as Node3D).visible = ap > 0.05
	(parts["FmLid_L"] as Node3D).position = Vector3(0.0, 7.2 - ap * 1.9, 4.35)
	(parts["FmLid_R"] as Node3D).position = Vector3(0.0, 7.2 + ap * 1.9, 4.35)
	var ring: Color
	if fm.dead:
		ring = Color(0.08, 0.03, 0.02)
	elif fm.exposed:
		ring = Color(0.33, 0.93, 1.0)
	elif fm.move == "recover" and fight:
		ring = Color(1.0, 0.82, 0.36)
	else:
		ring = Color(1.0, 0.35, 0.22)
	if fm.mode == "dying":
		ring = ring.lerp(Color(0.08, 0.03, 0.02), fm.fall())
	ring_mat.albedo_color = ring.lerp(Color(1.0, 1.0, 1.0), fm.flash * 0.5) * 1.6
	core_mat.albedo_color = Color(0.42, 0.9, 1.0).lerp(Color(1.0, 0.4, 0.2), fm.flash) * ((3.0 if fm.exposed else 0.6) + fm.flash * 2.0)
	eye_light.light_color = ring.lerp(Color(1.0, 0.95, 0.85), 0.5 if fm.exposed else 0.0)
	eye_light.light_energy = 0.0 if fm.dead else (0.5 + ap * 1.8) * 2.2 * (1.0 - fm.fall())
	for m in _paints:
		m.set_shader_parameter(&"flash", fm.flash * 0.5)
	# the legs: feet where the walk planted them, the knee bent forward between hip and ankle
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var sk := "L" if i == 0 else "R"
		var ft := fm.feet[i]
		var lpos := fm.lp(ft.p)
		lpos.y = ft.p.y + f * 3.4       # (the root sinks as it dies; the feet stay on the ground)
		var foot: Node3D = parts["FmFoot_" + sk]
		foot.position = lpos
		foot.rotation.y = ft.yaw - fm.yaw
		var a := Vector3(side * 2.1, 4.6 + p.bob, 0.0)
		var c := Vector3(lpos.x, lpos.y + 1.0, lpos.z)
		var b := (a + c) * 0.5 + Vector3(0.0, 0.25, 1.4)
		_beam("FmLegU_" + sk, a, b)
		_beam("FmLegL_" + sk, b, c)
		(parts["FmKnee_" + sk] as Node3D).position = b
		_beam("FmLegH_" + sk, a + Vector3(side * 0.65, 0.0, 0.0), c + Vector3(side * 0.65, 0.0, 0.0))
	# the arms, from shoulders that move with the torso
	var tx := torso.transform
	for side: float in [-1.0, 1.0]:
		var sk := "R" if side > 0.0 else "L"
		var J := _arm_joints(side, tx * Vector3(side * 4.7, 8.1, 0.0), p.press if side > 0.0 else p.fork)
		_beam("FmArmU_" + sk, J[0], J[1])
		_beam("FmArmL_" + sk, J[1], J[2])
		(parts["FmElbow_" + sk] as Node3D).position = J[1]
		_beam("FmArmR_" + sk, J[1] + Vector3(side * 0.45, 0.0, 0.0), J[2] + Vector3(side * 0.45, 0.0, 0.0))
		var h: Node3D = parts["FmHand_" + sk]
		h.position = J[2]
		h.rotation = Vector3(p.cannon_pitch, p.cannon_yaw, 0.0) if side < 0.0 else Vector3.ZERO


## A beam part (a unit box down its Y) stretched from a to b, its thickness kept
func _beam(nm: String, a: Vector3, b: Vector3) -> void:
	var node: Node3D = parts[nm]
	var d := b - a
	var len_ := maxf(0.001, d.length())
	var sc: Vector3 = _rest[nm]
	sc.y = len_
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP, d / len_)).scaled_local(sc), (a + b) * 0.5)


## JS armJoints: shoulder, elbow, hand in boss space. The chassis is a keep-out volume: the press hand is pushed clear of it and its elbow lifted and brought forward until
## neither limb crosses it; the fork arm has fixed 5.3 m links with its elbow bent away from the body.
static func _inside(p: Vector3) -> bool:
	return absf(p.x) < 3.6 and p.z > -3.2 and p.z < 5.4 and p.y > 3.8 and p.y < 10.6


static func _seg_hits(a: Vector3, b: Vector3) -> bool:
	for i in 17:
		if _inside(a.lerp(b, float(i) / 16.0)):
			return true
	return false


static func _arm_joints(side: float, a: Vector3, hand: Vector3) -> Array[Vector3]:
	var c := hand
	if (side > 0.0 or c.y > 3.8) and c.y < 10.5 and absf(c.x) < 5.0 and c.z > -4.6 and c.z < 6.4:
		var dx := 5.0 - absf(c.x)
		var dz := 6.4 - c.z
		if dx <= dz:
			c.x = (signf(c.x) if c.x != 0.0 else side) * 5.0
		else:
			c.z = 6.4
	if side < 0.0:
		var d := c - a
		var ln := maxf(0.01, d.length())
		var u := d / ln
		var pv := Vector3(-1.0 + u.x * u.x, u.x * u.y, u.x * u.z)
		pv = pv.normalized() if pv.length() > 0.001 else Vector3.LEFT
		var bend := sqrt(maxf(0.0, 5.3 * 5.3 - ln * ln / 4.0))
		return [a, (a + c) * 0.5 + pv * bend, c]
	var b := (a + c) * 0.5 + Vector3(side * 1.1, 1.4, 0.0)
	for _k in 30:
		if not (_seg_hits(a, b) or _seg_hits(b, c)):
			break
		b.x = side * maxf(5.2, side * b.x)
		b.z += 0.8
		b.y += 0.45
	return [a, b, c]


func _tells() -> void:
	var fight := fm.mode == "fight"
	var mv := fm.move if fight else ""
	var t := fm.mt
	var pulse := 0.5 + 0.5 * sin(fm.time * 12.0)
	_amber.albedo_color.a = 0.32 + 0.15 * sin(fm.time * 12.0)
	_hot.albedo_color.a = 0.48 + 0.15 * sin(fm.time * 22.0)
	# the press's mark
	_stamp.visible = mv == "stamp" and t < FwhForeman.STAMP_WARN and not fm.marks.is_empty()
	if _stamp.visible:
		_stamp.position = fm.marks[0] + Vector3(0.0, 0.05, 0.0)
		_stamp.scale = Vector3.ONE * (0.7 + 0.3 * clampf(t / FwhForeman.STAMP_WARN, 0.0, 1.0))
	# the sweep's arc: amber while it winds up, hot while the fork goes round
	_sweep.visible = mv == "sweep" and t < FwhForeman.SWEEP_WARN + FwhForeman.SWEEP_DUR
	if _sweep.visible:
		_sweep.position = Vector3(fm.x, 0.05, fm.z)
		_sweep.rotation.y = fm.yaw
		var sm := _sweep.material_override as StandardMaterial3D
		sm.albedo_color = Color(1.0, 0.28, 0.16, 0.45 + 0.2 * pulse) if t >= FwhForeman.SWEEP_WARN else Color(1.0, 0.5, 0.12, 0.18 + 0.3 * clampf(t / FwhForeman.SWEEP_WARN, 0.0, 1.0) * (0.6 + 0.4 * pulse))
	# the ram's lane and its chevrons
	var r := fm.ram
	var show_ram := mv == "ram" and r != null
	_ram.visible = show_ram
	for c in _chev:
		c.visible = show_ram
	if show_ram:
		var d := r.to - r.from
		var ln := d.length()
		var yw := atan2(d.x, d.y)
		var rad := FwhForeman.RAM_R
		_ram.transform = Transform3D(Basis(Vector3.UP, yw).scaled_local(Vector3(rad * 2.0, 1.0, ln + rad * 2.0)), Vector3((r.from.x + r.to.x) * 0.5, 0.06, (r.from.y + r.to.y) * 0.5))
		_ram.material_override = _amber if t < FwhForeman.RAM_WARN else _hot
		for i in _chev.size():
			var k := (float(i) + 1.0) / 7.0
			var flow := fposmod(k + fm.time * 0.8, 1.0) if t < FwhForeman.RAM_WARN else k
			_chev[i].transform = Transform3D(Basis(Vector3.UP, yw).scaled_local(Vector3(3.0, 0.06, 0.15)), Vector3(r.from.x + d.x * flow, 0.09, r.from.y + d.y * flow))
	# missiles: a ring where each lands, filling as it comes; the bolt falls out of the sky on it
	for i in _missiles.size():
		var m: Dictionary = _missiles[i]
		var q: FwhForeman.Missile = fm.missiles[i] if i < fm.missiles.size() else null
		var show := mv == "salvo" and q != null and not q.hit
		for k: String in m:
			(m[k] as Node3D).visible = show
		if show:
			var u := clampf(q.age / FwhForeman.SALVO_WARN, 0.0, 1.0)
			(m.ring as Node3D).position = q.at + Vector3(0.0, 0.05, 0.0)
			(m.fill as Node3D).position = q.at + Vector3(0.0, 0.04, 0.0)
			(m.fill as Node3D).scale = Vector3(maxf(u, 0.01), 1.0, maxf(u, 0.01))
			var y := q.at.y + 0.8 + 22.0 * (1.0 - u * u * u)
			(m.bolt as Node3D).position = Vector3(q.at.x, y, q.at.z)
			(m.trail as Node3D).position = Vector3(q.at.x, y + 2.3, q.at.z)
	# purge lanes: charging amber, then live
	for i in _lanes.size():
		var fl := _lanes[i]
		var q: FwhForeman.Lane = fm.grid[i] if mv == "purge" and i < fm.grid.size() else null
		fl.visible = q != null
		if q != null:
			var live := t >= FwhForeman.PURGE_WARN
			var charge := clampf(t / FwhForeman.PURGE_WARN, 0.0, 1.0)
			fl.position = Vector3(q.c.x, 0.05, q.c.z)
			fl.scale = Vector3(q.hx * 2.0, 1.0, q.hz * 2.0)
			var lm := fl.material_override as ShaderMaterial
			lm.set_shader_parameter(&"live", 1.0 if live else 0.0)
			lm.set_shader_parameter(&"charge", charge)
			lm.set_shader_parameter(&"size", Vector2(q.hx * 2.0, q.hz * 2.0))
			# the crackle: sparks thrown up at random points of a live lane
			if live and Game.fx != null and randf() < 0.5:
				Game.fx.sparks(Vector3(q.c.x + randf_range(-q.hx, q.hx), 0.1, q.c.z + randf_range(-q.hz, q.hz)), 3, 3.0)
	# the pile driver's waves: a low wall of light going out
	for i in _waves.size():
		var w := _waves[i]
		var q: FwhForeman.Wave = fm.waves[i] if i < fm.waves.size() else null
		w.visible = q != null and fight and q.r < FwhForeman.POUND_MAX
		if w.visible:
			w.position = q.at + Vector3(0.0, 0.02, 0.0)
			w.scale = Vector3(maxf(0.05, q.r), 1.0, maxf(0.05, q.r))
	# the cargo: its marks and the crates coming down, then lying there while they last
	for i in 3:
		var m := _drop_marks[i]
		var cr := _crates[i]
		var has := mv == "drop" and i < fm.marks.size() and t < FwhForeman.DROP_WARN
		m.visible = has
		if has:
			var at := fm.marks[i]
			m.position = at + Vector3(0.0, 0.05, 0.0)
			var u := clampf((t - (FwhForeman.DROP_WARN - 0.55)) / 0.55, 0.0, 1.0)
			cr.visible = u > 0.0
			cr.position = Vector3(at.x, 15.0 * (1.0 - u * u), at.z)
			cr.rotation = Vector3(0.0, float(i) * 0.7, 0.0)
		elif i < fm.cargo.size():
			cr.visible = true
			cr.position = fm.cargo[i].at
			cr.rotation = Vector3(0.0, float(i) * 0.7, 0.0)
		else:
			cr.visible = false
	# health cells
	for i in _cells.size():
		var c := _cells[i]
		var q: FwhForeman.Cell = fm.cells[i] if i < fm.cells.size() else null
		c.visible = q != null
		if q != null:
			var u := clampf(q.t / 0.8, 0.0, 1.0)
			c.position = q.from.lerp(q.p, u) + Vector3(0.0, sin(u * PI) * 3.0 + (0.15 * sin(q.t * 3.0) if u >= 1.0 else 0.0), 0.0)
			c.rotation.y = q.t * 2.0


## What happened this frame: dust under a footfall, a crate landing, the rivet gun's flash.
func _events() -> void:
	if Game.fx == null:
		fm.events.clear()
		return
	for e: Dictionary in fm.events:
		var at: Vector3 = e.at
		match String(e.t):
			"step":
				Game.fx.dust(at + Vector3(0.0, 0.1, 0.0), 7, 2.2)
			"land":
				Game.fx.dust(at + Vector3(0.0, 0.2, 0.0), 14, 4.0)
				Game.fx.sparks(at + Vector3(0.0, 0.4, 0.0), 10, 5.0)
			"cargo_gone":
				Game.fx.dust(at + Vector3(0.0, 0.6, 0.0), 10, 2.0)
			"skid", "fallen":
				Game.fx.dust(at + Vector3(0.0, 0.1, 0.0), 16, 4.0)
			"muzzle":
				Game.fx.sparks(at, 8, 6.0)
			"launch":
				Game.fx.dust(at, 4, 1.0)
			"cell":
				Game.fx.sparks(at, 10, 3.0)
	fm.events.clear()
