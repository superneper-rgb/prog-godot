class_name MossbackNpc
extends Node3D
## One of the swamp's tick-folk (assets/swamp/mossback_<kind>.gltf, built by tools/mossback/build_mossback.py): fist-sized, six legs, one huge wet eye, a little garden of moss on its
## back; they live on MOTHER (enemies/mossback_mother.gd) and fuss over her. A harmless character a level places and the dialogue system talks to, with the same interface as
## LampmothNpc: new(kind), add_child, place, then update(time, dt) each frame; look_at_point / look_away, set_talk, set_gaze / clear_gaze, mouth_world / head_world, excite. Of its
## own: cling() while Mother coughs (it flattens and grips; call it every frame of the shaking, it lets go a moment after the last call).
## It poses at its node's global place, so a level can parent it to a node that rides Mother's breath. The four share joint names, so one pose serves them all; `STYLE` is how
## each carries itself. No AI and nothing to hit: they are not in the enemy list.

const KINDS: Array[String] = ["matron", "whiner_a", "whiner_b", "nymph"]

## tremble: the anxious shiver. dart: how often the eye flicks somewhere else (per second). blink: seconds between blinks. lid: how far the lid hangs down (0 its rest .. 1 shut).
## shuffle: how restless the legs are. whine: how much the body pumps and the mouthparts go while it talks. bob: the breathing. hop: a bounce when excited.
const STYLE := {
	"matron": {"tremble": 0.35, "dart": 0.9, "blink": 4.5, "lid": 0.08, "shuffle": 0.5, "whine": 0.8, "bob": 0.8, "hop": 0.4},
	"whiner_a": {"tremble": 1.0, "dart": 2.2, "blink": 3.0, "lid": 0.0, "shuffle": 1.2, "whine": 1.2, "bob": 1.0, "hop": 0.7},
	"whiner_b": {"tremble": 0.7, "dart": 1.4, "blink": 3.8, "lid": 0.14, "shuffle": 0.8, "whine": 1.0, "bob": 0.9, "hop": 0.5},
	"nymph": {"tremble": 0.55, "dart": 2.8, "blink": 2.4, "lid": 0.0, "shuffle": 1.6, "whine": 1.4, "bob": 1.4, "hop": 1.2},
}
const SIDES: Array[String] = ["L", "R"]
const LID_SHUT := {"matron": 124.0, "whiner_a": 148.0, "whiner_b": 112.0, "nymph": 162.0}      # degrees the lid swings to close (the build's lid angle + 90)

static var _models: Dictionary = {}      # kind -> CreatureModel

var kind := "whiner_a"
var R: Robot
var view: CreatureView
var _talk := false
var _look := false
var _look_x := 0.0
var _look_z := 0.0
var _gaze_on := false
var _gaze := Vector3.ZERO
var _excite := 0.0
var _cling := 0.0
var _seed := 0.0
var _s := 1.0            # the kind's size (its rest pelvis height over a whiner's)
var _eye_y := 0.15       # the eye's height over the feet, in the rest pose
var _j: Dictionary = {}
var _dart := Vector2.ZERO
var _dart_at := 0.0
var _blink_at := 1.0
var _blink := -1.0       # seconds into a blink, < 0 none
var _lift_axis: Array[Vector3] = []    # per leg (L1 L2 L3 R1 R2 R3): the axis that lifts its foot (out x up)
var _rng := RandomNumberGenerator.new()


static func model_of(k: String) -> CreatureModel:
	if not _models.has(k):
		_models[k] = CreatureModel.build("res://assets/swamp/mossback_%s.gltf" % k, Callable(), {}, {}, Callable(), 1024)      # (its painted map is 1024: the batch keeps it so)
	return _models[k]


func _init(p_kind: String) -> void:
	kind = p_kind if STYLE.has(p_kind) else "whiner_a"
	name = "Tick (%s)" % kind
	R = Robot.new(Game.world, 0, 0.0, 0.0, 0.0)      # (a plain state object, as the alien NPC has: where it is, for the batch's box)
	view = CreatureView.new(R, model_of(kind))
	_j = view.model.names
	view.j_spine = _j["body"]
	view.j_muzzle = _j["mouth"]
	_seed = fposmod(float(hash(kind) % 1000) * 0.618, 1.0)
	_rng.seed = hash(kind) + 17
	_s = LampmothNpc._rest_pos(view.model, _j["pelvis"]).y / 0.06
	_eye_y = LampmothNpc._rest_pos(view.model, _j["eye"]).y
	for t: String in SIDES:
		for i in 3:
			var hip := LampmothNpc._rest_pos(view.model, _j["leg%s%d" % [t, i + 1]])
			var knee := LampmothNpc._rest_pos(view.model, _j["knee%s%d" % [t, i + 1]])
			var out := Vector3(knee.x - hip.x, 0.0, knee.z - hip.z).normalized()
			_lift_axis.append(out.cross(Vector3.UP).normalized())
	_blink_at = _rng.randf_range(0.5, 3.0)


func _ready() -> void:
	if Game.enemy_views != null:
		Game.enemy_views.add_batch(view.batch)
		Game.enemy_views.npc_views.append(view)


func _exit_tree() -> void:
	if Game.enemy_views != null:
		Game.enemy_views.npc_views.erase(view)
	view.dispose()


## y: the ground (Mother's back) it stands on, in its parent's space
func place(x: float, y: float, z: float, yaw: float = 0.0) -> void:
	position = Vector3(x, y, z)
	rotation = Vector3(0.0, yaw, 0.0)
	R.yaw = yaw
	_sync_r()


func _sync_r() -> void:
	var g := global_position if is_inside_tree() else position
	R.x = g.x
	R.y = g.y
	R.z = g.z


func set_talk(v: bool) -> void:
	_talk = v


func look_at_point(x: float, z: float) -> void:
	_look = true
	_look_x = x
	_look_z = z


func look_away() -> void:
	_look = false


## stare at a world point (Mother's face, the thing in her throat): the eye locks on it, the head follows a little. A talk's look_at_point wins while it lasts.
func set_gaze(point: Vector3) -> void:
	_gaze_on = true
	_gaze = point


func clear_gaze() -> void:
	_gaze_on = false


## a happy wriggle for `sec` seconds (a crystal held up to it): it bounces, the legs drum, the eye goes wide
func excite(sec: float = 1.6) -> void:
	_excite = maxf(_excite, sec)


## Mother is coughing: flatten and grip. Lasts a moment past the last call, so a level can call it every frame the ground shakes.
func cling() -> void:
	_cling = 0.6


func is_clinging() -> bool:
	return _cling > 0.0


func mouth_world() -> Vector3:
	return view.pose.world[_j["mouth"]].origin


func head_world() -> Vector3:
	return view.pose.world[_j["eye"]].origin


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


func update(time: float, dt: float) -> void:
	dt = minf(0.05, maxf(0.0, dt))
	_sync_r()
	var st: Dictionary = STYLE[kind]
	var pose := view.pose
	var t := time + _seed * 40.0
	var S := _s
	_excite = maxf(0.0, _excite - dt)
	_cling = maxf(0.0, _cling - dt)
	var tw: float = st["tremble"]
	var talk := view._qq(&"talk", 1.0 if _talk else 0.0, 6.0, dt)
	var cl := view._qq(&"cl", 1.0 if _cling > 0.0 else 0.0, 9.0 if _cling > 0.0 else 2.5, dt)
	var exc := view._qq(&"exc", 1.0 if _excite > 0.0 else 0.0, 6.0, dt)
	var br := sin(t * 2.1 * float(st["bob"]))
	var whine: float = st["whine"]
	var beat := absf(sin(t * 13.0)) * (0.5 + 0.5 * sin(t * 4.1))      # the mouthparts going, in bursts
	# where it wants to look: yaw off the body's facing, pitch up from level (it is tiny: everything worth looking at is up)
	var g := global_transform if is_inside_tree() else transform
	var yaw_b := atan2(g.basis.z.x, g.basis.z.z)
	var ey := g.origin.y + _eye_y * (1.0 - 0.3 * cl)
	var yaw_t := 0.0
	var pitch_t := 0.15
	var rate := 4.0
	var locked := false
	if _look:
		var py := (Game.player.y + 1.4) if Game.player != null else ey + 1.4
		yaw_t = U.wrap_angle(atan2(_look_x - g.origin.x, _look_z - g.origin.z) - yaw_b)
		pitch_t = atan2(py - ey, maxf(0.3, U.hyp(_look_x - g.origin.x, _look_z - g.origin.z)))
		rate = 7.0
		locked = true
	elif _gaze_on:
		yaw_t = U.wrap_angle(atan2(_gaze.x - g.origin.x, _gaze.z - g.origin.z) - yaw_b)
		pitch_t = atan2(_gaze.y - ey, maxf(0.3, U.hyp(_gaze.x - g.origin.x, _gaze.z - g.origin.z)))
		rate = 3.0
		locked = true
	# the eye darts: a new place every so often (snapped to, as eyes do), smaller while it is looking at something
	if t >= _dart_at:
		var spread := 0.25 if locked else 0.8
		_dart = Vector2(_rng.randf_range(-1.0, 1.0) * spread, _rng.randf_range(-0.6, 0.8) * spread * 0.6)
		if locked and _rng.randf() < 0.5:
			_dart = Vector2.ZERO
		_dart_at = t + _rng.randf_range(0.25, 1.6) / float(st["dart"])
	var turn_t := clampf(yaw_t, -0.45, 0.45) if locked else sin(t * 0.21) * 0.12
	var turn := view._qq(&"turn", turn_t, 2.2, dt)
	var hy := view._qq(&"hy", clampf((yaw_t - turn) * 0.6, -0.5, 0.5), rate, dt)
	var hp := view._qq(&"hp", clampf(pitch_t * 0.45, -0.25, 0.45) * (1.0 - cl), rate * 0.8, dt)
	var ex := view._qq(&"ex", clampf(yaw_t - turn - hy, -0.55, 0.55) + _dart.x, 22.0, dt)
	var ep := view._qq(&"ep", clampf(pitch_t - hp, -0.4, 0.6) * 0.8 + _dart.y, 22.0, dt)
	# the body: an anxious shiver all the time, a breathing pump, a whine-pump while it talks; down flat when it clings; a bounce when happy
	var shiver := (sin(t * 37.0) * 0.6 + sin(t * 53.0 + 1.3) * 0.4) * tw * (1.0 + 1.5 * cl)
	var hop := absf(sin(t * 9.0)) * 0.03 * S * float(st["hop"]) * exc * (1.0 - cl)
	var p := pose.model.rest[_j["pelvis"]].origin
	p.y += br * 0.002 * S - cl * 0.032 * S + hop + shiver * 0.0006 * S
	pose.pos[_j["pelvis"]] = p
	pose.rot[_j["pelvis"]] = Basis(Vector3.UP, turn) * Basis.from_euler(Vector3(shiver * 0.012 + sin(t * 0.7) * 0.02 - cl * 0.06, 0.0, shiver * 0.016 + sin(t * 0.53) * 0.025))
	var pump := talk * whine * (0.5 + 0.5 * sin(t * 6.5)) * 0.05
	var sw := 1.0 + br * 0.02 + pump + exc * 0.03 * sin(t * 12.0)
	pose.scl[_j["body"]] = Vector3(sw * (1.0 + cl * 0.06), (1.0 + br * 0.012 + pump * 0.6) * (1.0 - cl * 0.12), sw * (1.0 + cl * 0.04))
	pose.euler(_j["head"], -hp + talk * 0.08 * sin(t * 5.3) + cl * 0.1, hy, sin(t * 0.43) * 0.06 + talk * 0.05 * sin(t * 3.1) + shiver * 0.02)
	pose.euler(_j["eye"], -ep, ex, 0.0)
	# the lid: blinks (sometimes twice), hangs a little lower while it whines, shut tight while it clings, high when happy
	if _blink < 0.0 and t >= _blink_at:
		_blink = 0.0
		_blink_at = t + _rng.randf_range(0.6, 1.4) * float(st["blink"])
		if _rng.randf() < 0.25:
			_blink_at = t + 0.32
	var bl := 0.0
	if _blink >= 0.0:
		_blink += dt
		bl = sin(clampf(_blink / 0.17, 0.0, 1.0) * PI)
		if _blink >= 0.17:
			_blink = -1.0
	var lid := clampf(float(st["lid"]) + talk * 0.08 * (0.5 + 0.5 * sin(t * 2.3)) - exc * 0.1, -0.1, 1.0)
	lid = maxf(lid, bl)
	lid = view._qq(&"lid", maxf(lid, cl * 0.9), 30.0, dt)
	pose.euler(_j["lid"], deg_to_rad(float(LID_SHUT[kind])) * lid, 0.0, 0.0)
	# the mouthparts: twitch now and then; chatter while it talks
	var tick := _pulse(t, 1.3, 0.5, 0.18, _seed + 2.0)
	pose.euler(_j["jaw"], 0.05 + talk * beat * 0.45 * whine + tick * 0.2 + exc * 0.15 * absf(sin(t * 15.0)), 0.0, 0.0)
	var k := 0
	for sd: float in [1.0, -1.0]:
		var tag: String = SIDES[k]
		var tw2 := _pulse(t * (1.0 + 0.5 * k), 0.9, 0.55, 0.14, _seed + sd * 3.1)
		var chat := talk * sin(t * 17.0 + sd * 1.4) * 0.35 * whine
		pose.euler(_j["palp" + tag], chat + tw2 * 0.35 - exc * 0.3 * absf(sin(t * 11.0 + sd)), sd * (0.1 + tw2 * 0.25 + talk * 0.15 * sin(t * 7.0)), sd * talk * 0.2 * sin(t * 9.0 + sd))
		# the legs: they never stand quite still (one lifts, sets down, the next); they drum when happy; they splay flat and grip when Mother coughs
		for i in 3:
			var li := k * 3 + i
			var ax := _lift_axis[li]
			var ph := t * (1.6 + float(st["shuffle"]) * 1.4) + float(li) * 1.7 + _seed * 9.0
			var step := maxf(0.0, sin(ph)) * _pulse(t, 2.6 / float(st["shuffle"]), 0.85, 1.6, _seed + float(li)) * (1.0 - cl)
			var drum := maxf(0.0, sin(t * 16.0 + float(li) * 2.1)) * exc * (1.0 - cl)
			var lift := step * 0.32 + drum * 0.4 + absf(turn - turn_t) * 0.6 * maxf(0.0, sin(ph * 2.0))
			var swing := sin(ph) * 0.1 * step + (turn_t - turn) * 0.4
			var leg := "leg%s%d" % [tag, i + 1]
			pose.rot[_j[leg]] = Basis(Vector3.UP, swing) * Basis(ax, lift - cl * 0.5 + shiver * 0.01)
			pose.rot[_j["knee%s%d" % [tag, i + 1]]] = Basis(ax, -lift * 0.5 + cl * 0.75)
		k += 1
	pose.compose(g)
	view.upload()
	var d := view.batch.data
	d[view.row * view.batch.stride + 43] = -1.0      # (no health bar: nothing here can be hurt)
