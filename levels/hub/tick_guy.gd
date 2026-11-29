class_name TickGuy
extends Node3D
## The stuttering man on the hub street (user, 2026-11-28): a plain guy built from primitives in code, with a tic. He asks for help in a normal voice, sticks on "truh-try-truh-truh-"
## like a skipping record, and on the cutoff his head snaps over to one side, his face goes dead and his jaw drops slack; then, mouth frozen open, an old-radio voice says the last line
## out of him. When the talk ends he hangs there a moment, shudders and snaps back as if nothing happened. A Dialogue actor (core/dialogue.gd): the hub updates him with its talkers.
## Voice: tools/tick_voice/build.mjs (assets/sfx/tick_guy/).

const ID := "tick_guy"
const AT := Vector3(-7.0, 0.15, 4.0)      # on the club-side pavement, between CLUB 9 and the Armchair General
const YAW := PI / 2.0                      # facing the street, like his neighbours
const CUT_A := 5.136                       # tick_a.wav's length: the stutter cuts off dead here and the head snaps (tools/tick_voice/build.mjs prints it)
const STUTTER_FROM := 3.62                 # where the skipping starts in tick_a.wav: the jaw chatters from here
const NECK_Y := 1.5

enum St { IDLE, PLEA, SNAPPED, RECOVER }

var st := St.IDLE
var _t := 0.0                    # time in the state
var _talk := false
var _look := false
var _look_x := 0.0
var _look_z := 0.0
var _hy := 0.0                   # head yaw, eased
var _jaw := 0.0
var _roll := 0.0                 # the snap: the head's roll (sideways) and its overshoot
var _roll_v := 0.0
var _limp := 0.0                 # 0 alive .. 1 the dead face
var _blink := 0.0
var _next_blink := 2.0

var _neck: Node3D
var _head: Node3D
var _jaw_p: Node3D
var _lids: Array[MeshInstance3D] = []
var _pupils: Array[MeshInstance3D] = []
var _brows: Array[MeshInstance3D] = []
var _arms: Array[Node3D] = []
var _torso: Node3D
var _mouth_pt: Node3D


static func lines() -> Array:
	return [
		{"text": "Hey man... can you help me? I'm tryin' to- truh- try- truh- truh- truh-truh-truh-tr", "clip": "res://assets/sfx/tick_guy/tick_a.wav", "act": &"plea", "after": 0.6},
		{"text": "I hate spoonfaced schleedknackers.", "clip": "res://assets/sfx/tick_guy/tick_b.wav", "act": &"radio", "gain": 1.5},
	]


func _init() -> void:
	name = "Tick guy (NPC)"
	position = AT
	rotation.y = YAW
	var skin := _mat(Color(0.74, 0.62, 0.55), 0.8)
	var coat := _mat(Color(0.2, 0.17, 0.25), 0.9)
	var pants := _mat(Color(0.08, 0.075, 0.1), 0.9)
	var shoe := _mat(Color(0.05, 0.045, 0.05), 0.6)
	var white := _mat(Color(0.9, 0.88, 0.84), 0.4)
	var dark := _mat(Color(0.04, 0.02, 0.03), 1.0)
	var hair := _mat(Color(0.12, 0.08, 0.06), 0.95)
	var lip := _mat(Color(0.55, 0.36, 0.36), 0.8)
	# legs and shoes
	for s: float in [-1.0, 1.0]:
		_box(self, Vector3(0.15, 0.82, 0.17), Vector3(0.11 * s, 0.41, 0.0), pants)
		_box(self, Vector3(0.16, 0.09, 0.27), Vector3(0.11 * s, 0.045, 0.05), shoe)
	# torso: a slouched jacket
	_torso = Node3D.new()
	_torso.position = Vector3(0, 0.82, 0)
	add_child(_torso)
	_box(_torso, Vector3(0.44, 0.6, 0.25), Vector3(0, 0.32, 0), coat)
	_box(_torso, Vector3(0.12, 0.2, 0.02), Vector3(0, 0.52, 0.13), _mat(Color(0.3, 0.27, 0.33), 0.9))      # the shirt in the jacket's V
	# arms on shoulder pivots, hanging
	for s: float in [-1.0, 1.0]:
		var sh := Node3D.new()
		sh.position = Vector3(0.27 * s, 0.58, 0)
		_torso.add_child(sh)
		_box(sh, Vector3(0.12, 0.62, 0.13), Vector3(0, -0.3, 0), coat)
		_box(sh, Vector3(0.1, 0.12, 0.11), Vector3(0, -0.66, 0.01), skin)
		_arms.append(sh)
	# neck and head
	_neck = Node3D.new()
	_neck.position = Vector3(0, NECK_Y, 0)
	add_child(_neck)
	_box(_neck, Vector3(0.11, 0.12, 0.11), Vector3(0, 0.02, 0), skin)
	_head = Node3D.new()
	_head.position = Vector3(0, 0.08, 0)
	_neck.add_child(_head)
	_box(_head, Vector3(0.25, 0.2, 0.26), Vector3(0, 0.16, 0), skin)            # skull and upper face
	_box(_head, Vector3(0.27, 0.07, 0.28), Vector3(0, 0.28, -0.01), hair)       # a flat crop of hair
	_box(_head, Vector3(0.05, 0.06, 0.05), Vector3(0, 0.13, 0.145), skin)       # nose
	_box(_head, Vector3(0.11, 0.022, 0.02), Vector3(0, 0.07, 0.132), lip)       # upper lip
	_box(_head, Vector3(0.17, 0.08, 0.15), Vector3(0, 0.02, 0.04), dark)        # the mouth's inside, behind the jaw
	for s: float in [-1.0, 1.0]:
		_box(_head, Vector3(0.04, 0.07, 0.05), Vector3(0.135 * s, 0.15, 0.0), skin)      # ears
		_box(_head, Vector3(0.065, 0.045, 0.02), Vector3(0.06 * s, 0.185, 0.128), white)
		_pupils.append(_box(_head, Vector3(0.026, 0.03, 0.01), Vector3(0.06 * s, 0.185, 0.14), dark))
		_lids.append(_box(_head, Vector3(0.072, 0.05, 0.03), Vector3(0.06 * s, 0.21, 0.13), skin))
		_brows.append(_box(_head, Vector3(0.07, 0.016, 0.02), Vector3(0.06 * s, 0.225, 0.135), hair))
	_jaw_p = Node3D.new()
	_jaw_p.position = Vector3(0, 0.07, -0.02)      # the jaw hinges back under the ears
	_head.add_child(_jaw_p)
	_box(_jaw_p, Vector3(0.21, 0.09, 0.22), Vector3(0, -0.045, 0.03), skin)
	_box(_jaw_p, Vector3(0.1, 0.02, 0.02), Vector3(0, -0.012, 0.142), lip)      # lower lip
	_mouth_pt = Node3D.new()
	_mouth_pt.position = Vector3(0, 0.06, 0.15)
	_head.add_child(_mouth_pt)


static func _mat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


static func _box(parent: Node3D, size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	b.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.position = at
	parent.add_child(mi)
	return mi


# ---------------------------------------------------------------- Dialogue actor

func on_line(L: Dictionary) -> void:
	var act: StringName = L.get("act", &"")
	if act == &"plea":
		_go(St.PLEA)
	elif act == &"radio" and st != St.SNAPPED:      # (the plea was skipped before its cutoff: the snap happens now)
		_snap()


func set_talk(v: bool) -> void:
	_talk = v


func look_at_point(x: float, z: float) -> void:
	_look = true
	_look_x = x
	_look_z = z


func look_away() -> void:
	_look = false
	if st == St.SNAPPED:
		_go(St.RECOVER)
	elif st == St.PLEA:      # (walked out of the talk mid-plea)
		_go(St.IDLE)


func mouth_world() -> Vector3:
	return _mouth_pt.global_position


func _go(s: St) -> void:
	st = s
	_t = 0.0


func _snap() -> void:
	_go(St.SNAPPED)
	_roll_v = 14.0      # a hard flick over, which overshoots and settles
	_jaw = 0.32


# ---------------------------------------------------------------- the frame

func update(time: float, dt: float) -> void:
	dt = clampf(dt, 0.0, 0.05)
	_t += dt
	if st == St.PLEA and _t >= CUT_A:
		_snap()
	if st == St.RECOVER and _t > 1.4:
		_go(St.IDLE)
	var snapped := st == St.SNAPPED or (st == St.RECOVER and _t < 0.9)
	var shudder := st == St.RECOVER and _t >= 0.9      # coming back: a shake of the head, then the face again
	# head: toward the player when talking, a slow look around otherwise; a tremor that grows through the stutter
	var ty := sin(time * 0.35) * 0.3
	if _look:
		ty = clampf(wrapf(atan2(_look_x - position.x, _look_z - position.z) - YAW, -PI, PI), -0.9, 0.9)
	var tremor := 0.0
	if st == St.PLEA and _t > STUTTER_FROM:
		tremor = clampf((_t - STUTTER_FROM) / (CUT_A - STUTTER_FROM), 0.0, 1.0)
	if shudder:
		tremor = 1.0 - (_t - 0.9) / 0.5
	_hy += (ty - _hy) * (1.0 - exp(-6.0 * dt))
	# the snap's roll: a stiff spring to 0.78 rad over (more and the dead face lies flat and can't be read), or back to upright
	var target := 0.78 if snapped else 0.0
	var k := 260.0 if snapped else 90.0
	_roll_v += ((target - _roll) * k - _roll_v * (14.0 if snapped else 16.0)) * dt
	_roll += _roll_v * dt
	_limp = move_toward(_limp, 1.0 if snapped else 0.0, dt * (12.0 if snapped else 3.0))
	var jit := tremor * 0.05 * sin(time * 61.0)
	_head.rotation = Vector3(-0.12 * _limp + jit * 0.6, _hy, _roll + jit)      # (chin up a little: the slack jaw hangs open at the camera)
	_neck.rotation = Vector3(0.0, 0.0, _roll * 0.2)
	# jaw: talking flaps, a chatter through the stutter, slack and still once snapped (it does not move for the radio line)
	var open := 0.02
	if snapped:
		open = 0.42
	elif st == St.PLEA and _t > STUTTER_FROM:
		open = 0.05 + 0.2 * absf(sin(_t * 17.0 + _t * _t * 2.0))
	elif _talk:
		open = 0.08 + 0.2 * absf(sin(time * 13.0))
	_jaw += (open - _jaw) * (1.0 - exp(-(9.0 if snapped else 28.0) * dt))
	_jaw_p.rotation.x = _jaw
	# eyes: blinks while alive; dead and half-lidded, pupils rolled apart, once snapped
	_next_blink -= dt
	if _next_blink <= 0.0 and _limp < 0.1:
		_blink = 0.13
		_next_blink = 1.8 + randf() * 3.2
	if st == St.PLEA and tremor > 0.6:
		_blink = maxf(_blink, 0.05)      # flutters at the end of the stutter
	_blink = maxf(0.0, _blink - dt)
	var bl := sin((1.0 - _blink / 0.13) * PI) if _blink > 0.0 else 0.0
	var lid := maxf(bl, 0.55 * _limp)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_lids[i].position.y = 0.235 - 0.05 * lid
		_lids[i].scale.y = 0.4 + 0.6 * lid
		_pupils[i].position = Vector3(0.06 * s + 0.012 * s * _limp, 0.185 + 0.008 * _limp * (1.0 if i == 0 else -0.6), 0.14)
		_brows[i].position.y = 0.225 + 0.012 * tremor - 0.01 * _limp
		_brows[i].rotation.z = s * (-0.25 * tremor)
	# body: breathing; the arms go dead too
	var br := sin(time * 2.1)
	_torso.rotation = Vector3(0.05 + 0.08 * _limp, 0.0, -0.06 * _limp + jit * 0.3)
	_torso.scale = Vector3(1.0 + 0.01 * br, 1.0 + 0.015 * br, 1.0)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var talkhand := 0.25 * sin(time * 3.0 + s) if (_talk and st == St.PLEA and _t < STUTTER_FROM) else 0.0
		_arms[i].rotation = Vector3(-0.1 - talkhand * (1.0 - _limp), 0.0, s * (0.08 - 0.06 * _limp) + 0.04 * sin(time * 1.1 + s))
