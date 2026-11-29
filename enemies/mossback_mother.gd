class_name MossbackMother
extends Node3D
## MOTHER (assets/swamp/mossback_mother.gltf, built by tools/mossback/build_mossback.py): a colossal bog-toad, some thirty metres of her, asleep belly-down in the shallows. She never
## wakes and never opens her eyes. The tick-folk's village is on her back; her left front leg lies out on the bank and is the way up. A level makes her (new(), add_child, place) and
## calls update(time, dt) each frame. She breathes (a slow rise and fall of her whole body, a snore at the top of it) and now and then coughs in her sleep; cough(true) is the big
## one that throws the thing lodged in her throat out of her mouth (`hacked` fires at that moment).
## Her walkable outside is the model's COL_walk mesh: walk_tris() gives it in world space in the rest pose, for World.add_mesh; the level moves that solid up and down by breath_y(),
## which is exactly how far her whole body is raised right now (the model rides the same value, so feet and skin agree). shake() is how hard the ground under you is heaving (0..1).

signal hacked

const PATH := "res://assets/swamp/mossback_mother.gltf"
const BREATH := 6.2         # seconds a breath
const RISE := 0.2           # metres up and down
const SMALL_LEN := 2.6      # seconds a small cough takes
const BIG_LEN := 5.4        # ...and the big one
const HACK_AT := 3.5        # when in the big one the throat lets go

var model: Node3D
var _j: Dictionary = {}              # joint name -> its Node3D
var _rest: Dictionary = {}           # joint name -> its rest transform
var _walk_local := PackedVector3Array()
var _by := 0.0
var _shake := 0.0
var _snore := 0.0
var _cough_t := -1.0                 # seconds into the cough going on, < 0 none
var _big := false
var _hacked := false
var _next_small := 25.0
var _cured := false
var _last_t := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	name = "Mother"
	_rng.seed = 4242
	var ps: PackedScene = load(PATH)
	model = ps.instantiate()
	add_child(model)
	var stack: Array[Node] = [model]
	var col: MeshInstance3D = null
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var x: Dictionary = n.get_meta("extras", {})
		var js := String(x.get("js_name", ""))
		if n is Node3D and js.begins_with("J_"):
			_j[js.substr(2)] = n
			_rest[js.substr(2)] = (n as Node3D).transform
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if String(mi.name).begins_with("COL_walk"):
				col = mi
			else:
				_look(mi)
	if col != null:
		var xf := _to_model(col)
		var f: PackedVector3Array = col.mesh.get_faces()
		_walk_local.resize(f.size())
		for i in f.size():
			_walk_local[i] = xf * f[i]
		col.get_parent().remove_child(col)
		col.free()
	else:
		push_warning("mossback_mother: no COL_walk in the model")
	_next_small = _rng.randf_range(18.0, 35.0)


## the model's materials: the glowing caps and blisters glow by their own baked colour and cast no shadow
func _look(mi: MeshInstance3D) -> void:
	for s in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(s) as StandardMaterial3D
		if m == null:
			continue
		if m.resource_name.begins_with("mb_glow"):
			m.emission_enabled = true
			m.emission_texture = m.albedo_texture
			m.albedo_color = Color(0.45, 0.5, 0.5)      # (2026-11-28: the baked caps are near white and blew out to flat plates at night: darker, tinted, a softer glow)
			m.emission = Color(0.5, 0.9, 0.8)
			m.emission_energy_multiplier = 0.6
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _to_model(n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var q: Node = n
	while q != null and q != model:
		if q is Node3D:
			t = (q as Node3D).transform * t
		q = q.get_parent()
	return t


## y: the floor she lies on (her belly's bottom); yaw: where her head points (0 = +Z)
func place(x: float, y: float, z: float, yaw: float = 0.0) -> void:
	position = Vector3(x, y, z)
	rotation = Vector3(0.0, yaw, 0.0)


func _placing() -> Transform3D:
	return global_transform if is_inside_tree() else transform


## her walkable outside (back, flanks, the leg ramp, her head and throat), world space, rest pose: three points per triangle
func walk_tris() -> PackedVector3Array:
	var xf := _placing()
	var out := PackedVector3Array()
	out.resize(_walk_local.size())
	for i in _walk_local.size():
		out[i] = xf * _walk_local[i]
	return out


## how far her whole body is raised right now (metres): move the walk solid and everything standing on her by this
func breath_y() -> float:
	return _by


## how hard she is heaving (0..1): camera shake, the ticks clinging
func shake() -> float:
	return _shake


## how loud the snore is right now (0..1), for a sound a level may give it
func snore() -> float:
	return _snore


func is_coughing() -> bool:
	return _cough_t >= 0.0


## after the cure: no more coughs by herself, a slower, easier sleep
func set_cured(on: bool) -> void:
	_cured = on


## a heave in her sleep: the head comes up, the jaw drops, the throat pumps, the whole body shudders. big: the one that throws the lodged thing out (`hacked`).
func cough(big: bool = false) -> void:
	if _cough_t >= 0.0 and (_big or not big):
		return
	_cough_t = 0.0
	_big = big
	_hacked = false


func mouth_world() -> Vector3:
	return _world_of(_j["mouth"]).origin


func _world_of(n: Node3D) -> Transform3D:
	if n.is_inside_tree():
		return n.global_transform
	return _placing() * model.transform * _to_model(n)


static func _bump(u: float) -> float:
	return sin(clampf(u, 0.0, 1.0) * PI)


func update(time: float, dt: float) -> void:
	dt = minf(0.05, maxf(0.0, dt))
	_last_t = time
	var ph := time * TAU / (BREATH * (1.25 if _cured else 1.0))
	var b := sin(ph + 0.35 * sin(ph))      # in slowly, out a little quicker
	_snore = pow(maxf(0.0, sin(ph - 0.5)), 3.0) * (0.6 if _cured else 1.0)
	var rumble := sin(time * 71.0) * 0.6 + sin(time * 43.0 + 1.0) * 0.4
	# the coughs: small ones by themselves now and then; the big one when asked
	if _cough_t < 0.0 and not _cured:
		_next_small -= dt
		if _next_small <= 0.0:
			cough(false)
			_next_small = _rng.randf_range(25.0, 55.0)
	var lift := 0.0          # the head up (rad)
	var jaw := 0.0           # the jaw down (rad)
	var sac := 0.0           # the throat swollen (+) or squeezed (-)
	var draw := 0.0          # an extra lift of the whole body while she draws breath for it (m)
	var heave := 0.0         # the shudder
	var squeeze := 0.0       # the lids screwed tight
	if _cough_t >= 0.0:
		_cough_t += dt
		var c := _cough_t
		if not _big:
			var inhale := clampf(c / 0.75, 0.0, 1.0)
			var h := _bump((c - 0.7) / 0.6)
			var after := _bump((c - 1.45) / 0.35) * 0.35 + _bump((c - 1.9) / 0.3) * 0.2
			lift = -0.03 * inhale * (1.0 - h) + 0.13 * h + 0.04 * after
			jaw = 0.12 * h + 0.03 * after
			sac = 0.16 * inhale * (1.0 - smoothstep(0.7, 0.9, c)) - 0.14 * h
			draw = 0.08 * inhale * (1.0 - smoothstep(0.7, 1.0, c))
			heave = 0.42 * h + 0.18 * after
			squeeze = maxf(h, after)
			if c >= SMALL_LEN:
				_cough_t = -1.0
		else:
			var inhale := clampf(c / 1.4, 0.0, 1.0)
			var h1 := _bump((c - 1.5) / 0.5)
			var h2 := _bump((c - 2.3) / 0.55)
			var h3 := _bump((c - 3.05) / 0.9)
			var held := 1.0 - smoothstep(1.4, 1.6, c)
			lift = -0.06 * inhale * held + 0.1 * h1 + 0.17 * h2 + 0.34 * h3
			jaw = 0.1 * h1 + 0.18 * h2 + 0.46 * h3
			sac = 0.42 * inhale * held - 0.18 * h1 - 0.24 * h2 - 0.34 * h3 + 0.2 * smoothstep(1.4, 1.5, c) * (1.0 - smoothstep(1.5, 3.4, c))
			draw = 0.22 * inhale * held + 0.1 * (h1 + h2) * 0.5
			heave = maxf(maxf(0.45 * h1, 0.65 * h2), 1.0 * h3) + 0.12 * _bump((c - 4.0) / 0.6)
			squeeze = maxf(maxf(h1, h2), h3) + inhale * held * 0.4
			if not _hacked and c >= HACK_AT:
				_hacked = true
				hacked.emit()
			if c >= BIG_LEN:
				_cough_t = -1.0
	var calm := 1.0 - minf(1.0, heave * 2.0)
	_by = RISE * b * (0.85 if _cured else 1.0) + draw
	_shake = clampf(heave + _snore * 0.04 * calm, 0.0, 1.0)
	var jit := Vector3(sin(time * 23.0), sin(time * 29.0 + 2.0), sin(time * 19.0 + 4.0)) * heave
	# the whole of her rides the breath; the body swells a little sideways with it and shudders in a cough
	_pose_joint(&"root", Basis.IDENTITY, Vector3(0.0, _by, 0.0), Vector3.ONE)
	var sw := 1.0 + b * 0.012
	_pose_joint(&"body", Basis.from_euler(Vector3(jit.x * 0.004, 0.0, jit.z * 0.005)), Vector3.ZERO, Vector3(sw, 1.0, sw))
	# the head: settles on the inhale, snores (a tremor through the jaw and the throat), comes up in a cough
	var head_up := lift + b * 0.006 + jit.y * 0.012
	_pose_joint(&"head", Basis(Vector3.RIGHT, -head_up), Vector3(0.0, rumble * _snore * 0.008, 0.0), Vector3.ONE)
	_pose_joint(&"jaw", Basis(Vector3.RIGHT, jaw + 0.004 + rumble * _snore * 0.006 + jit.x * 0.02 * jaw), Vector3.ZERO, Vector3.ONE)
	var ss := 1.0 + b * 0.05 + _snore * 0.04 * (0.5 + 0.5 * rumble) + sac
	_pose_joint(&"throat", Basis.IDENTITY, Vector3.ZERO, Vector3(1.0 + (ss - 1.0) * 0.6, ss, 1.0 + (ss - 1.0) * 0.8))
	# the lids: shut for good; they flicker in a dream now and then, screw tight in a cough
	var dream := _pulse(time, 13.0, 0.6, 2.0)
	var fl := dream * sin(time * 31.0) * 0.012
	for side: StringName in [&"lid_L", &"lid_R"]:
		_pose_joint(side, Basis(Vector3.RIGHT, fl + squeeze * 0.05), Vector3(0.0, -squeeze * 0.06, 0.0), Vector3.ONE)
	# her right hand twitches in the dream (the left one is the way up: it never moves)
	_pose_joint(&"arm_R", Basis(Vector3.UP, dream * sin(time * 2.0) * 0.008), Vector3.ZERO, Vector3.ONE)


static func _pulse(t: float, period: float, share: float, len_: float) -> float:
	var i := floorf(t / period)
	var h := fposmod(sin(i * 12.9898 + 3.7) * 43758.5453, 1.0)
	if h > share:
		return 0.0
	var at := fposmod(h * 7.31, 1.0) * maxf(0.0, period - len_)
	var u := (t - i * period - at) / len_
	if u <= 0.0 or u >= 1.0:
		return 0.0
	return sin(u * PI)


func _pose_joint(joint: StringName, rot_: Basis, off: Vector3, scl: Vector3) -> void:
	var n: Node3D = _j.get(String(joint))
	if n == null:
		return
	var r: Transform3D = _rest[String(joint)]
	n.transform = Transform3D(r.basis * rot_ * Basis.from_scale(scl), r.origin + off)
