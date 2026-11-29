class_name LampmothNpc
extends Node3D
## One of the swamp's lampmoths (assets/swamp/lampmoth_<kind>.gltf, built by tools/lampmoths/build_lampmoths.py): fat, furry moth-folk of the first village. A harmless character a level places and
## the dialogue system talks to: new(kind), add_child, place, then update(time, dt) each frame. It has what a talker's actor needs (look_at_point / look_away, set_talk, mouth_world), and of its own:
## set_gaze(point) / clear_gaze() to stare up at something (the glowing ship part in the tree), set_perch(true) to sit on the branch or roof `place` put it on, excite() for a happy flutter.
## The five share joint names, so one pose serves them all; `STYLE` is how each one carries itself. No AI and nothing to hit: they are not in the enemy list.

const KINDS: Array[String] = ["elder", "adult_a", "adult_b", "kid", "twitchy"]

## droop: the antennae's sag (rad, + hangs). twitch: how restless the antennae are (0..1, the twitchy one never stops). flutter: how often the wings go by themselves. breath: breathing rate.
## fidget: the hands. glance: how easily something else catches its eye. bob: the breathing bob. hop: a bounce when excited. tilt: the head's resting tilt. lean: the stoop.
const STYLE := {
	"elder": {"droop": 0.14, "twitch": 0.2, "flutter": 0.35, "breath": 0.75, "fidget": 0.35, "glance": 0.45, "bob": 0.7, "hop": 0.0, "tilt": 0.06, "lean": 0.1},
	"adult_a": {"droop": 0.04, "twitch": 0.4, "flutter": 0.7, "breath": 1.0, "fidget": 0.5, "glance": 0.8, "bob": 1.0, "hop": 0.4, "tilt": 0.0, "lean": 0.0},
	"adult_b": {"droop": 0.08, "twitch": 0.35, "flutter": 0.6, "breath": 0.9, "fidget": 0.6, "glance": 0.7, "bob": 0.9, "hop": 0.3, "tilt": -0.08, "lean": 0.02},
	"kid": {"droop": -0.04, "twitch": 0.65, "flutter": 1.2, "breath": 1.35, "fidget": 1.0, "glance": 1.4, "bob": 1.4, "hop": 1.0, "tilt": 0.12, "lean": -0.03},
	"twitchy": {"droop": -0.08, "twitch": 1.0, "flutter": 1.0, "breath": 1.7, "fidget": 1.3, "glance": 1.7, "bob": 1.1, "hop": 0.5, "tilt": 0.0, "lean": 0.05},
}
const SIDES: Array[String] = ["L", "R"]

static var _models: Dictionary = {}      # kind -> CreatureModel

var kind := "adult_a"
var R: Robot
var view: CreatureView
var _talk := false
var _look := false
var _look_x := 0.0
var _look_z := 0.0
var _gaze_on := false
var _gaze := Vector3.ZERO
var _perch := false
var _excite := 0.0
var _seed := 0.0
var _head_y := 0.9       # the head joint's height over the feet, in the rest pose
var _seat_y := 0.1       # the seat's (the bottom of the body)
var _j: Dictionary = {}


static func model_of(k: String) -> CreatureModel:
	if not _models.has(k):
		_models[k] = CreatureModel.build("res://assets/swamp/lampmoth_%s.gltf" % k, Callable(), {}, {}, Callable(), 1024)      # (its painted map is 1024: the batch keeps it so)
	return _models[k]


func _init(p_kind: String) -> void:
	kind = p_kind if STYLE.has(p_kind) else "adult_a"
	name = "Lampmoth (%s)" % kind
	R = Robot.new(Game.world, 0, 0.0, 0.0, 0.0)      # (a plain state object, as the alien NPC has: where it is, for the batch's box)
	view = CreatureView.new(R, model_of(kind))
	_j = view.model.names
	view.j_spine = _j["chest"]
	view.j_muzzle = _j["mouth"]
	_seed = fposmod(float(hash(kind) % 1000) * 0.618, 1.0)
	_head_y = _rest_pos(view.model, _j["head"]).y
	_seat_y = _rest_pos(view.model, _j["seat"]).y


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


## y: the ground it stands on, or with set_perch(true) the top of the branch or roof it sits on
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


## stare at a world point (up into the tree): the head goes back, the antennae lean to it, the jaw hangs. A talk's look_at_point wins while it lasts, then the gaze comes back.
func set_gaze(point: Vector3) -> void:
	_gaze_on = true
	_gaze = point


func clear_gaze() -> void:
	_gaze_on = false


func set_perch(on: bool) -> void:
	_perch = on


func is_perched() -> bool:
	return _perch


## a happy flutter for `sec` seconds (a crystal held up to it): wings going, antennae up, a bounce
func excite(sec: float = 1.6) -> void:
	_excite = maxf(_excite, sec)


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


func update(time: float, dt: float) -> void:
	dt = minf(0.05, maxf(0.0, dt))
	var st: Dictionary = STYLE[kind]
	var pose := view.pose
	var t := time + _seed * 40.0
	var tw: float = st["twitch"]
	_excite = maxf(0.0, _excite - dt)
	var br := sin(t * 1.3 * float(st["breath"]))
	var talk := view._qq(&"talk", 1.0 if _talk else 0.0, 5.0, dt)
	var gaze := view._qq(&"gaze", 1.0 if (_gaze_on and not _look) else 0.0, 1.5, dt)
	var sit := view._qq(&"sit", 1.0 if _perch else 0.0, 3.0, dt)
	var exc := view._qq(&"exc", 1.0 if _excite > 0.0 else 0.0, 6.0, dt)
	var beat := absf(sin(t * 10.5)) * (0.55 + 0.45 * sin(t * 3.3))      # the jaw going, in bursts
	# where the head wants to point: yaw off the body's facing, pitch up from level
	var hy_w := R.y + _head_y - sit * _seat_y
	var yaw_t := 0.0
	var pitch_t := 0.0
	var rate := 3.0
	if _look:
		var py := (Game.player.y + 1.5) if Game.player != null else hy_w + 0.6
		yaw_t = U.wrap_angle(atan2(_look_x - R.x, _look_z - R.z) - R.yaw)
		pitch_t = atan2(py - hy_w, maxf(0.4, U.hyp(_look_x - R.x, _look_z - R.z))) * 0.8
		rate = 5.0
	elif _gaze_on:
		yaw_t = U.wrap_angle(atan2(_gaze.x - R.x, _gaze.z - R.z) - R.yaw)
		pitch_t = minf(0.8, atan2(_gaze.y - hy_w, maxf(0.3, U.hyp(_gaze.x - R.x, _gaze.z - R.z))) * 0.75)      # (the huge eyes do the rest of the looking up: tipped all the way back, the face is lost)
		rate = 2.0
		var gl := _pulse(t, 9.0 / float(st["glance"]), 0.5, 1.4, _seed + 3.0)      # ...and now and then something else catches its eye, for a moment
		if gl > 0.0:
			var gi := floorf(t / (9.0 / float(st["glance"])))
			yaw_t += (_hash(gi, _seed) - 0.5) * 2.2 * minf(1.0, gl * 3.0)
			pitch_t *= 1.0 - minf(1.0, gl * 3.0) * 0.8
			rate = 6.0
	else:      # idle: it looks about, easily distracted
		var per := 4.5 / float(st["glance"])
		var gi := floorf(t / per)
		var h := _hash(gi, _seed + 1.0)
		if h > 0.35:
			yaw_t = (_hash(gi, _seed + 2.0) - 0.5) * 1.8
			pitch_t = (_hash(gi, _seed + 4.0) - 0.4) * 0.5
		rate = 1.5 + 3.0 * tw
	yaw_t = clampf(yaw_t, -1.25, 1.25)
	pitch_t = clampf(pitch_t, -0.45, 1.05)
	var hy := view._qq(&"hy", yaw_t, rate, dt)
	var hp := view._qq(&"hp", pitch_t, rate * 0.8, dt)
	var up := maxf(0.0, hp)
	# the body: breathes (the belly swells), bobs, sways; sits down on its bottom when perched; leans back to look up
	var lean: float = st["lean"]
	var hop := absf(sin(t * 7.0)) * 0.035 * float(st["hop"]) * exc * (1.0 - sit)
	var p := pose.model.rest[_j["pelvis"]].origin
	p.y += br * 0.006 * float(st["bob"]) - sit * _seat_y + hop
	pose.pos[_j["pelvis"]] = p
	pose.euler(_j["pelvis"], -sit * 0.08, hy * 0.08, sin(t * 0.5) * (0.02 + 0.03 * gaze))
	pose.euler(_j["spine"], lean * (1.0 - gaze) - up * 0.16 + br * 0.01, hy * 0.12, sin(t * 0.43 + 1.0) * 0.02)
	pose.scl[_j["belly"]] = Vector3(1.0 + br * 0.02, 1.0 - br * 0.008, 1.0 + br * 0.02)
	pose.euler(_j["chest"], talk * 0.05 * sin(t * 2.9) - up * 0.12 + lean * 0.5 * (1.0 - gaze), hy * 0.15, 0.0)
	var tilt := float(st["tilt"]) + sin(t * 0.37) * 0.05 + gaze * sin(t * 0.31) * 0.1 + _pulse(t, 6.0, 0.4 * float(st["glance"]), 2.0, _seed + 5.0) * 0.22
	pose.euler(_j["neck"], -hp * 0.35, hy * 0.3, tilt * 0.4)
	pose.euler(_j["head"], -hp * 0.5 + talk * 0.07 * sin(t * 4.1 + 1.0) + lean * 0.3, hy * 0.42, tilt * 0.6)
	pose.euler(_j["jaw"], 0.02 + talk * beat * 0.34 + gaze * 0.1 + exc * 0.15, 0.0, 0.0)
	# the antennae: their sag, a sway, now and then a flick (all the time, for the twitchy one); they prick up and lean to whatever it is staring at or talking to
	var perk := clampf(talk * 0.6 + gaze * 0.7 + exc * 0.8, 0.0, 1.2)
	var droop: float = float(st["droop"]) * (1.0 - 0.6 * minf(1.0, perk))
	var k := 0
	for sd: float in [1.0, -1.0]:
		var tag: String = SIDES[k]
		var flick := _pulse(t * (1.0 + 2.5 * tw), 2.6, 0.35 + 0.6 * tw, 0.35, _seed + sd * 1.7) * (0.25 + 0.3 * tw)
		var shiver := sin(t * 17.0 + sd * 2.0) * 0.06 * tw * tw
		var sway := sin(t * 0.9 + sd * 1.3) * 0.05 + sin(t * 2.3 + sd) * 0.02 * tw
		var fx := perk * 0.22 + flick * 0.5 + shiver
		pose.euler(_j["ant" + tag + "0"], fx * 0.6 + sway * 0.5, 0.0, sd * (-droop * 0.5 + perk * 0.12 + sway))
		pose.euler(_j["ant" + tag + "1"], fx * 0.5 + flick * 0.3, sd * shiver, sd * (-droop * 0.7 + perk * 0.08 - flick * 0.4))
		pose.euler(_j["ant" + tag + "2"], fx * 0.4 - flick * 0.3, 0.0, sd * (-droop * 0.8 + shiver * 2.0 - flick * 0.3))
		k += 1
	# the wings: folded, breathing with the body; a flutter now and then, while it talks, and when it is happy
	var burst := _pulse(t, 7.0 / float(st["flutter"]), 0.6, 0.9, _seed + 9.0)
	var fl := clampf(maxf(burst, maxf(talk * 0.45 * (0.5 + 0.5 * sin(t * 1.7)), exc)) + gaze * 0.06, 0.0, 1.0)
	fl = view._qq(&"fl", fl, 8.0, dt)
	k = 0
	for sd: float in [1.0, -1.0]:
		var tag: String = SIDES[k]
		var flap := sin(t * 21.0 + sd * 0.3) * 0.5 + 0.5
		var flap2 := sin(t * 21.0 - 0.8 + sd * 0.3) * 0.5 + 0.5
		var o1 := fl * (0.15 + 0.4 * flap) + br * 0.015
		var o2 := fl * (0.12 + 0.35 * flap2) + br * 0.012
		pose.euler(_j["wing" + tag], -o1 * 0.15, -sd * o1 * 0.9, sd * o1 * 0.55)
		pose.euler(_j["wing2" + tag], -o2 * 0.1, -sd * o2 * 0.8, sd * o2 * 0.6)
		# the arms: hang soft; the left talks; in wonder both come up to the chest; perched they rest at the sides
		var wave := talk * (0.35 * (0.5 + 0.5 * sin(t * 2.2)) if k == 0 else 0.1 * sin(t * 1.8))
		var awe := gaze * (0.45 + 0.05 * sin(t * 0.8 + sd))
		pose.euler(_j["arm" + tag], -wave - awe + br * 0.02 - exc * 0.6 * (0.5 + 0.5 * sin(t * 9.0 + sd)), 0.0, sd * (0.06 + sit * 0.22 + wave * 0.3 + exc * 0.4 + br * 0.01))
		var fid: float = st["fidget"]      # the hands fidget with each other
		pose.euler(_j["hand" + tag], -wave * 1.1 - awe * 1.3 + sin(t * 0.8 + sd) * 0.03 + sin(t * 3.1 * (0.6 + 0.4 * fid) + sd) * 0.06 * fid, sin(t * 2.3 + sd) * 0.15 * fid, 0.0)
		# the legs: a little weight shift standing; perched they stick out over the edge and swing
		var swing := sin(t * 1.4 + (0.0 if k == 0 else PI)) * 0.22 * sit
		pose.euler(_j["leg" + tag], -0.95 * sit + swing + sin(t * 0.6) * 0.02 * (1.0 - sit), 0.0, sd * (0.14 * sit))      # (down and forward: straight out, the short legs vanish into the belly)
		pose.euler(_j["foot" + tag], 0.35 * sit - swing * 0.5, 0.0, 0.0)
		k += 1
	pose.compose(Transform3D(Basis(Vector3.UP, R.yaw), Vector3(R.x, R.y, R.z)))
	view.upload()
	var d := view.batch.data
	d[view.row * view.batch.stride + 43] = -1.0      # (no health bar: nothing here can be hurt)
