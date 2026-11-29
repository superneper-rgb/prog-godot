class_name BowlfishNpc
extends Node3D
## One of the swamp's Bowlfish (assets/swamp/bowlfish_<kind>.gltf, built by tools/bowlfish/build_bowlfish.py): squat swamp fish of the second village who walk on land with their head in a
## glass bowl of murky swamp water. A harmless character a level places and the dialogue system talks to, with the same interface as LampmothNpc: new(kind), add_child, place, then
## update(time, dt) each frame; look_at_point / look_away, set_talk, mouth_world / head_world, set_gaze / clear_gaze, excite(). Of its own: set_bathing(true) to sit in the bath up to
## the chest (place it on the bath's floor), top_up() to bend to a pool, scoop and pour into the bowl's spout, set_warm(0..1) for the water warmed and lit by a crystal (after the trade).
## The body is in the creature batch like every NPC; the glass and its water are a MeshInstance3D of their own on the bowl joint (enemies/bowlfish_glass.gdshader), one shared material
## per kind made at load, the per-copy state (slosh, bubbles, warmth) in instance uniforms. No AI and nothing to hit: they are not in the enemy list.

const KINDS: Array[String] = ["chief", "bather", "fisher", "kid"]

## breath: breathing rate. lean: the stoop (rad). fidget: the fins. glance: how easily something catches its eye. turn: how far the fish drifts round inside its bowl when idle.
## bob: the breathing bob. hop: a bounce when excited. jitter: twitchiness. tilt: the resting head tilt. sway: the weight shifts. gulp: the mouth's slow breathing.
## level: the water line over the vessel's centre (x its half height). density: the murk. silt: specks. murk / deep: the water's colours (sRGB). crack: cracked glass.
const STYLE := {
	"chief": {"breath": 0.7, "lean": 0.2, "fidget": 0.3, "glance": 0.45, "turn": 0.5, "bob": 0.7, "hop": 0.0, "jitter": 0.0, "tilt": 0.05, "sway": 0.5, "gulp": 0.7,
		"level": 0.55, "density": 7.5, "silt": 1.4, "murk": Color(0.2, 0.32, 0.08), "deep": Color(0.07, 0.12, 0.03), "crack": 1.0},
	"bather": {"breath": 0.8, "lean": -0.04, "fidget": 0.35, "glance": 0.5, "turn": 0.35, "bob": 0.9, "hop": 0.3, "jitter": 0.0, "tilt": -0.1, "sway": 0.6, "gulp": 1.0,
		"level": 0.6, "density": 4.0, "silt": 0.5, "murk": Color(0.3, 0.32, 0.18), "deep": Color(0.14, 0.15, 0.07), "crack": 0.0},
	"fisher": {"breath": 1.25, "lean": 0.06, "fidget": 1.0, "glance": 1.5, "turn": 0.9, "bob": 1.0, "hop": 0.5, "jitter": 1.0, "tilt": 0.08, "sway": 1.0, "gulp": 1.4,
		"level": 0.5, "density": 5.0, "silt": 1.0, "murk": Color(0.22, 0.27, 0.13), "deep": Color(0.09, 0.11, 0.05), "crack": 0.0},
	"kid": {"breath": 1.6, "lean": -0.05, "fidget": 1.4, "glance": 1.8, "turn": 1.3, "bob": 1.5, "hop": 1.0, "jitter": 0.6, "tilt": 0.14, "sway": 1.4, "gulp": 1.8,
		"level": 0.5, "density": 5.0, "silt": 0.8, "murk": Color(0.27, 0.3, 0.14), "deep": Color(0.12, 0.14, 0.06), "crack": 0.0},
}
const CRACK_DIR := Vector3(0.55, 0.7, 0.45)      # the chief's first tar patch, in the vessel's Godot space (tools/bowlfish/build_bowlfish.py KINDS chief patches[0], (x, z, -y))
const SIDES: Array[String] = ["L", "R"]
const TOP_UP := 3.6                               # seconds a top-up takes
const GLASS_SHADER := preload("res://enemies/bowlfish_glass.gdshader")


## What the glass of one kind needs, made once per kind: its mesh in the bowl joint's space, its material, and the vessel's box.
class Glass:
	var mesh: ArrayMesh
	var mat: ShaderMaterial
	var centre := Vector3.ZERO
	var radii := Vector3.ONE


static var _models: Dictionary = {}      # kind -> CreatureModel
static var _glasses: Dictionary = {}     # kind -> Glass

var kind := "fisher"
var R: Robot
var view: CreatureView
var glass: Glass
var bowl_mi: MeshInstance3D
var light: OmniLight3D
var _talk := false
var _look := false
var _look_x := 0.0
var _look_z := 0.0
var _gaze_on := false
var _gaze := Vector3.ZERO
var _bath := false
var _excite := 0.0
var _topup := -1.0        # seconds into a top-up, < 0 none
var _warm := 0.0
var _warm_shown := -1.0
var _seed := 0.0
var _head_y := 0.9
var _seat_y := 0.1
var _drain := 0.0         # how far the water has sunk since the last top-up (x its half height)
var _sl := Vector2.ZERO   # the slosh: the surface's extra tilt and its rate
var _sl_v := Vector2.ZERO
var _last_c := Vector3.INF
var _last_v := Vector3.ZERO
var _j: Dictionary = {}


static func model_of(k: String) -> CreatureModel:
	if not _models.has(k):
		var path := "res://assets/swamp/bowlfish_%s.gltf" % k
		var ps: PackedScene = load(path)
		var root: Node3D = ps.instantiate()
		var cm_glass := _take_glass(k, root)
		var cm := CreatureModel.build_from(root, path, Callable(), {}, {}, Callable(), 1024)      # (its painted map is 1024: the batch keeps it so)
		_models[k] = cm
		var st: Dictionary = STYLE[k]
		var m := ShaderMaterial.new()
		m.shader = GLASS_SHADER
		m.set_shader_parameter(&"v_centre", cm_glass.centre)
		m.set_shader_parameter(&"v_radii", cm_glass.radii)
		m.set_shader_parameter(&"murk", st["murk"])
		m.set_shader_parameter(&"murk_deep", st["deep"])
		m.set_shader_parameter(&"density", st["density"])
		m.set_shader_parameter(&"silt", st["silt"])
		m.set_shader_parameter(&"crack", st["crack"])
		m.set_shader_parameter(&"crack_dir", CRACK_DIR)
		m.set_shader_parameter(&"crystal_at", (cm.rest[cm.names["crystal"]] as Transform3D).origin)
		cm_glass.mat = m
		_glasses[k] = cm_glass
	return _models[k]


## Take the glass (the mesh named bf_glass under J_bowl) out of the model before the batch is made, in the bowl joint's space.
static func _take_glass(k: String, root: Node3D) -> Glass:
	var g := Glass.new()
	var mi := root.find_child("bf_glass*", true, false) as MeshInstance3D
	if mi == null or mi.mesh == null:
		push_error("bowlfish %s: no bf_glass mesh" % k)
		g.mesh = ArrayMesh.new()
		return g
	var bowl: Node3D = null
	var q: Node = mi.get_parent()
	while q != null and q != root:
		var x: Dictionary = q.get_meta("extras", {})
		if String(x.get("js_name", "")) == "J_bowl":
			bowl = q as Node3D
			break
		q = q.get_parent()
	var to_joint := _world_of(mi, root)
	if bowl != null:
		to_joint = _world_of(bowl, root).affine_inverse() * to_joint
	var a: Array = mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var nb := to_joint.basis.inverse().transposed()
	for i in v.size():
		v[i] = to_joint * v[i]
	for i in nr.size():
		nr[i] = (nb * nr[i]).normalized()
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
	g.mesh = ArrayMesh.new()
	g.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var box := g.mesh.get_aabb()
	g.centre = box.get_center()
	g.radii = box.size * 0.5
	mi.get_parent().remove_child(mi)
	mi.free()
	return g


static func _world_of(n: Node3D, root: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var q: Node = n
	while q != null and q != root:
		if q is Node3D:
			t = (q as Node3D).transform * t
		q = q.get_parent()
	return t


func _init(p_kind: String) -> void:
	kind = p_kind if STYLE.has(p_kind) else "fisher"
	name = "Bowlfish (%s)" % kind
	R = Robot.new(Game.world, 0, 0.0, 0.0, 0.0)      # (a plain state object, as the other NPCs have: where it is, for the batch's box)
	view = CreatureView.new(R, model_of(kind))
	glass = _glasses[kind]
	_j = view.model.names
	view.j_spine = _j["chest"]
	view.j_muzzle = _j["mouth"]
	_seed = fposmod(float(hash(kind) % 1000) * 0.618, 1.0)
	_head_y = _rest_pos(view.model, _j["head"]).y
	_seat_y = _rest_pos(view.model, _j["seat"]).y
	bowl_mi = MeshInstance3D.new()
	bowl_mi.name = "Bowl"
	bowl_mi.mesh = glass.mesh
	bowl_mi.material_override = glass.mat
	bowl_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bowl_mi.top_level = true
	add_child(bowl_mi)
	light = OmniLight3D.new()      # (the warm water's light: made now, shown only once the water is warm)
	light.name = "Warm"
	light.light_color = Color(1.0, 0.55, 0.45)
	light.omni_range = 1.8
	light.shadow_enabled = false
	light.visible = false
	light.top_level = true
	add_child(light)


## a joint's place in the model's rest pose (its parents' rests composed)
static func _rest_pos(m: CreatureModel, j: int) -> Vector3:
	var t: Transform3D = m.rest[j]
	var p := m.parent[j]
	while p >= 0:
		t = m.rest[p] * t
		p = m.parent[p]
	return t.origin


func _ready() -> void:
	if Game.enemy_views != null:
		Game.enemy_views.add_batch(view.batch)
		Game.enemy_views.npc_views.append(view)


func _exit_tree() -> void:
	if Game.enemy_views != null:
		Game.enemy_views.npc_views.erase(view)
	view.dispose()


## y: the ground it stands on, or with set_bathing(true) the floor of the bath it sits in
func place(x: float, y: float, z: float, yaw: float = 0.0) -> void:
	R.x = x
	R.y = y
	R.z = z
	R.yaw = yaw
	position = Vector3(x, y, z)


func set_talk(v: bool) -> void:
	_talk = v


func look_at_point(x: float, z: float) -> void:
	_look = true
	_look_x = x
	_look_z = z


func look_away() -> void:
	_look = false


## stare at a world point (the bath, a crystal, the pool). A talk's look_at_point wins while it lasts, then the gaze comes back.
func set_gaze(point: Vector3) -> void:
	_gaze_on = true
	_gaze = point


func clear_gaze() -> void:
	_gaze_on = false


## sit in the bath, up to the chest: legs out in front, fins resting out on the rim, leaning back
func set_bathing(on: bool) -> void:
	_bath = on


func is_bathing() -> bool:
	return _bath


## a happy wiggle for `sec` seconds (a crystal held up to it): tail going, fins flapping, a bounce, a stream of bubbles
func excite(sec: float = 1.6) -> void:
	_excite = maxf(_excite, sec)


## a short one-off: it bends to the pool in front of it, scoops with both fins, straightens and pours into the reed spout in its collar; the water level comes back up
func top_up() -> void:
	if _topup < 0.0:
		_topup = 0.0


func is_topping_up() -> bool:
	return _topup >= 0.0


## 0: the water cold and murky .. 1: warm, lit amber-pink from inside by the crystal now sitting in the bowl (the village calls this after the trade)
func set_warm(k: float) -> void:
	_warm = clampf(k, 0.0, 1.0)


func mouth_world() -> Vector3:
	return view.pose.world[_j["mouth"]].origin


func head_world() -> Vector3:
	return view.pose.world[_j["head"]].origin


## 0..1: a short smooth bump in some of the slots of length `period` (which ones and where in the slot, by hash), `share` of them
static func _pulse(t: float, period: float, share: float, len_: float, s: float) -> float:
	var i := floorf(t / period)
	var h := fposmod(sin(i * 12.9898 + s * 78.233) * 43758.5453, 1.0)
	if h > share:
		return 0.0
	var at := fposmod(h * 7.31, 1.0) * maxf(0.0, period - len_)
	var u := (t - i * period - at) / len_
	if u <= 0.0 or u >= 1.0:
		return 0.0
	return sin(u * PI)


static func _hash(i: float, s: float) -> float:
	return fposmod(sin(i * 12.9898 + s * 78.233) * 43758.5453, 1.0)


## 0..1 rising from a to b (smooth)
static func _ramp(t: float, a: float, b: float) -> float:
	var u := clampf((t - a) / (b - a), 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


func update(time: float, dt: float) -> void:
	dt = minf(0.05, maxf(0.0, dt))
	var st: Dictionary = STYLE[kind]
	var pose := view.pose
	var t := time + _seed * 40.0
	var jit: float = st["jitter"]
	_excite = maxf(0.0, _excite - dt)
	var br := sin(t * 1.3 * float(st["breath"]))
	var talk := view._qq(&"talk", 1.0 if _talk else 0.0, 5.0, dt)
	var gaze := view._qq(&"gaze", 1.0 if (_gaze_on and not _look) else 0.0, 1.5, dt)
	var sit := view._qq(&"sit", 1.0 if _bath else 0.0, 2.5, dt)
	var exc := view._qq(&"exc", 1.0 if _excite > 0.0 else 0.0, 6.0, dt)
	var beat := absf(sin(t * 10.5)) * (0.55 + 0.45 * sin(t * 3.3))      # the jaw going, in bursts
	# the top-up: bend (0..0.8), scoop (0.8..1.4), straighten with the water held up to the spout (1.4..2.2), pour (2.2..3.0), back (3.0..3.6)
	var bend := 0.0
	var scoop := 0.0
	var lift := 0.0
	var pour := 0.0
	if _topup >= 0.0:
		_topup += dt
		var u := _topup
		bend = _ramp(u, 0.0, 0.8) * (1.0 - _ramp(u, 1.4, 2.1))
		scoop = _ramp(u, 0.8, 1.3) * (1.0 - _ramp(u, 2.9, 3.4))
		lift = _ramp(u, 1.5, 2.2) * (1.0 - _ramp(u, 3.0, 3.6))
		pour = _ramp(u, 2.2, 2.4) * (1.0 - _ramp(u, 2.8, 3.0))
		if u > 2.2 and u < 3.0:
			_drain = maxf(0.0, _drain - dt * 0.12)
		if u >= TOP_UP:
			_topup = -1.0
	else:
		_drain = minf(0.12, _drain + dt * 0.0012)      # (the water slowly sinks: a top-up now and then fills it again)
	# where the head wants to point: yaw off the body's facing, pitch up from level
	var hy_w := R.y + _head_y - sit * _seat_y
	var yaw_t := 0.0
	var pitch_t := 0.0
	var rate := 3.0
	if _look:
		var py := (Game.player.y + 1.5) if Game.player != null else hy_w + 0.6
		yaw_t = U.wrap_angle(atan2(_look_x - R.x, _look_z - R.z) - R.yaw)
		pitch_t = atan2(py - hy_w, maxf(0.4, U.hyp(_look_x - R.x, _look_z - R.z))) * 0.7
		rate = 4.0 + 3.0 * jit
	elif _gaze_on:
		yaw_t = U.wrap_angle(atan2(_gaze.x - R.x, _gaze.z - R.z) - R.yaw)
		pitch_t = clampf(atan2(_gaze.y - hy_w, maxf(0.3, U.hyp(_gaze.x - R.x, _gaze.z - R.z))) * 0.7, -0.5, 0.7)
		rate = 2.0
	else:      # idle: it looks about now and then, and the fish drifts slowly round inside its bowl
		var per := 5.0 / float(st["glance"])
		var gi := floorf(t / per)
		if _hash(gi, _seed + 1.0) > 0.4:
			yaw_t = (_hash(gi, _seed + 2.0) - 0.5) * 1.6
			pitch_t = (_hash(gi, _seed + 4.0) - 0.45) * 0.4
		yaw_t += sin(t * 0.21 + _seed * 6.0) * 0.45 * float(st["turn"])
		rate = 1.2 + 4.0 * jit
	if jit > 0.0:      # the twitchy ones snap their eyes about
		yaw_t += _pulse(t * 1.7, 1.6, 0.5 * jit, 0.25, _seed + 7.0) * (_hash(floorf(t * 1.7 / 1.6), _seed) - 0.5) * 1.2
	yaw_t = clampf(yaw_t, -1.3, 1.3)
	pitch_t = clampf(pitch_t, -0.5, 0.8)
	var hy := view._qq(&"hy", yaw_t, rate, dt)
	var hp := view._qq(&"hp", pitch_t, rate * 0.8, dt)
	# the body: breathes, bobs, shifts its weight; bends right over for a top-up; sits back in the bath
	var lean: float = st["lean"]
	var hop := absf(sin(t * 8.0)) * 0.04 * float(st["hop"]) * exc * (1.0 - sit)
	var shift := sin(t * 0.55 * float(st["sway"]) + _seed * 3.0)
	var p := pose.model.rest[_j["pelvis"]].origin
	p.y += br * 0.006 * float(st["bob"]) - sit * _seat_y + hop - bend * 0.03
	p.x += shift * 0.012 * float(st["sway"]) * (1.0 - sit)
	pose.pos[_j["pelvis"]] = p
	var pel_x := bend * 0.25 - sit * 0.3
	pose.euler(_j["pelvis"], pel_x, hy * 0.06, shift * 0.04 * (1.0 - sit))
	pose.euler(_j["spine"], lean * (1.0 - sit) + bend * 0.28 + br * 0.012 + sit * 0.06, hy * 0.1, -shift * 0.03 * (1.0 - sit))
	pose.scl[_j["belly"]] = Vector3(1.0 + br * 0.025, 1.0 - br * 0.01, 1.0 + br * 0.025)
	pose.euler(_j["chest"], talk * 0.05 * sin(t * 2.7) + bend * 0.14 + lean * 0.4 * (1.0 - sit) - hp * 0.08, hy * 0.12, 0.0)
	var tilt := float(st["tilt"]) + sin(t * 0.33) * 0.04 + _pulse(t, 6.0, 0.4 * float(st["glance"]), 2.0, _seed + 5.0) * 0.18
	pose.euler(_j["neck"], -hp * 0.3 - lean * 0.6 * (1.0 - sit) + sit * 0.1 + talk * 0.03 * sin(t * 4.1), hy * 0.3, tilt * 0.35)
	# the fish inside turns further than its bowl
	var gulp := maxf(0.0, sin(t * 1.5 * float(st["gulp"]))) ** 2.0
	pose.euler(_j["head"], -hp * 0.55 + talk * 0.06 * sin(t * 4.1 + 1.0) + bend * 0.2, hy * 0.62, tilt * 0.5)
	pose.euler(_j["jaw"], 0.03 + gulp * 0.1 + talk * beat * 0.38 + exc * 0.2 + gaze * 0.05, 0.0, 0.0)
	# the barbels: drifting in the water, swinging behind the head's turns
	var dyaw := view._qq(&"dyaw", hy, 2.0, dt) - hy
	var k := 0
	for sd: float in [1.0, -1.0]:
		var tag: String = SIDES[k]
		var drift := sin(t * 0.9 + sd * 1.7) * 0.08 + sin(t * 2.1 + sd) * 0.03 * (1.0 + jit)
		pose.euler(_j["barb" + tag + "0"], drift * 0.6 + talk * beat * 0.12, dyaw * 0.6 + drift * 0.4, sd * drift * 0.5)
		pose.euler(_j["barb" + tag + "1"], drift + talk * beat * 0.1, dyaw * 0.8 + drift * 0.6, sd * drift * 0.8)
		k += 1
	# the tail: a slow sway; a wag when happy; flat on the bath floor when sitting
	var wag := sin(t * 1.1) * 0.12 + sin(t * 9.0) * 0.35 * exc + sin(t * 3.0) * 0.06 * jit
	pose.euler(_j["tail"], -sit * 0.25 - bend * 0.2, wag, 0.0)
	# fins and legs
	k = 0
	for sd: float in [1.0, -1.0]:
		var tag: String = SIDES[k]
		var fid: float = st["fidget"]
		var gest := talk * (0.45 * (0.5 + 0.5 * sin(t * 2.1)) if k == 0 else 0.15 * (0.5 + 0.5 * sin(t * 1.6 + 1.0)))
		var flap := sin(t * 2.6 * (0.6 + 0.5 * fid) + sd * 1.3) * 0.08 * fid + sin(t * 14.0 + sd) * 0.35 * exc
		var reach := bend * 0.9 - lift * 1.9
		var arm_x := -gest + reach - pour * 0.15 + br * 0.02
		var arm_z := sd * (0.08 + flap + gest * 0.3 + exc * 0.5 + sit * 0.95 - lift * 0.55)
		pose.euler(_j["arm" + tag], arm_x, -sd * lift * 0.4, arm_z)
		var cup := scoop * 0.9
		pose.euler(_j["hand" + tag], -gest * 0.8 - cup * 0.6 + sin(t * 3.1 * (0.6 + 0.4 * fid) + sd) * 0.06 * fid - sit * 0.4, sd * (cup * 0.8 + pour * 0.5) + sin(t * 2.3 + sd) * 0.1 * fid, -sd * (cup * 0.3 + sit * 0.5))
		# the legs: a weight shift; straight out in front in the bath; bent to keep the feet down while it bends over
		var step := shift * sd * 0.04 * (1.0 - sit) + sin(t * 1.9 + sd) * 0.03 * jit * (1.0 - sit)
		pose.euler(_j["leg" + tag], -pel_x * (1.0 - sit) - 1.25 * sit + step + sin(t * 0.7 + sd) * 0.06 * sit, 0.0, sd * 0.1 * sit)
		pose.euler(_j["foot" + tag], 0.45 * sit - step * 0.5 + sin(t * 1.3 + sd) * 0.15 * sit, 0.0, 0.0)
		k += 1
	# the crystal in the bowl: there only once the water is warm
	pose.scl[_j["crystal"]] = Vector3.ONE if _warm > 0.001 else Vector3.ZERO
	pose.euler(_j["crystal"], 0.0, t * 0.4, 0.0)
	pose.compose(Transform3D(Basis(Vector3.UP, R.yaw), Vector3(R.x, R.y, R.z)))
	view.upload()
	var d := view.batch.data
	var o := view.row * view.batch.stride
	d[o + 43] = -1.0      # (no health bar: nothing here can be hurt)
	d[o + 8] = 0.32 + _warm * 0.35      # (glow A: the fish's head lit by its own faintly glowing water, more once it is warm)
	_glass_update(t, dt, talk, beat, exc, pour)


## The glass follows the bowl joint; its water stays level in the world, lags behind the bowl's moves and sloshes when the fish talks or pours.
func _glass_update(t: float, dt: float, talk: float, beat: float, exc: float, pour: float) -> void:
	var bw: Transform3D = view.pose.world[_j["bowl"]]
	bw = bw.orthonormalized()
	bowl_mi.global_transform = bw
	var st: Dictionary = STYLE[kind]
	var c := bw * glass.centre
	if _last_c == Vector3.INF or dt <= 0.0:
		_last_c = c
	var v := (c - _last_c) / maxf(dt, 1e-3)
	var acc := (v - _last_v) / maxf(dt, 1e-3) if dt > 0.0 else Vector3.ZERO
	_last_c = c
	_last_v = v
	acc = acc.limit_length(25.0)
	# the surface's normal in the bowl's space: the world's up seen from the tilted bowl, plus the lag (the water piles up against where the bowl is going)
	var up_l := bw.basis.inverse() * Vector3.UP
	var acc_l := bw.basis.inverse() * acc
	var kick := Vector2(sin(t * 5.3), cos(t * 4.7)) * talk * beat * 0.9 + Vector2(sin(t * 13.0), cos(t * 11.0)) * exc * 1.2 + Vector2(0.0, 1.0) * pour * 0.6
	var target := Vector2(acc_l.x, acc_l.z) / 9.8
	_sl_v += ((target - _sl) * 60.0 - _sl_v * 4.5 + kick * 6.0) * dt
	_sl += _sl_v * dt
	_sl = _sl.limit_length(0.5)
	var sx := up_l.x / maxf(0.2, up_l.y) + _sl.x
	var sz := up_l.z / maxf(0.2, up_l.y) + _sl.y
	var lev := (float(st["level"]) - _drain) * glass.radii.y
	var rip := clampf(_sl_v.length() * 0.004 + talk * 0.0025 + exc * 0.003 + pour * 0.004, 0.0, 0.009)
	bowl_mi.set_instance_shader_parameter(&"slosh", Vector4(sx, sz, lev, rip))
	var m := bw.affine_inverse() * mouth_world()
	var nb := clampf(talk * (0.35 + 0.65 * beat) + exc * 0.9 + pour + 0.12 * _pulse(t, 7.0, 0.7, 1.5, _seed + 11.0), 0.0, 1.0)
	bowl_mi.set_instance_shader_parameter(&"bubbles", Vector4(m.x, m.y, m.z, nb))
	if absf(_warm - _warm_shown) > 0.001:
		_warm_shown = _warm
		bowl_mi.set_instance_shader_parameter(&"warm", _warm)
		light.visible = _warm > 0.001
		light.light_energy = 0.9 * _warm
	if light.visible:
		light.global_position = view.pose.world[_j["crystal"]].origin
