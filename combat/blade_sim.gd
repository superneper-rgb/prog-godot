class_name BladeSim
extends RefCounted
## The sword's 3-hit ground combo (working id "melee_combo"): input windows, a target pick, a lunge with a magnet, a swept hit along the blade, sideways knockback, jump / run cancels.
## Logic and numbers follow R&C2's wrench combo (study notes in F:/prog-godot-cache/rac2_wrench, never in the repo); the swings and the sword are PROG's own.
## Pure simulation: Combat.update steps it before the player moves. It drives the player through P.melee_* (velocity, facing, no-jump) and publishes the whole swing
## in POSE: a body pose (chest and hip turn, crouch, lean, the feet's stance, the free hand) and the sword (hand, blade direction, edge) built on it, in actor space
## (x = his left, y up, z forward, the build's design units from its pivot: world = feet + pivot + yaw * (v * scale)). The view poses the body from the same numbers,
## and the hit test uses that same sword, so what you see is what hits.
## How the swings move (measured from the wrench clips, 2026-11-22): the body does the sweep, not the arm. The hips and chest turn up to ~220 degrees through a hit
## (the third is a full spin), he sinks into a split stance and leans into it, and the sword hand stays out in front of the right shoulder the whole time, so the
## arm never crosses the chest.

const TICK := 1.0 / 60.0
const L_REST := 1.0                     # hand to tip, plates closed (design units, as drawn)
const L_EXT := 1.45                     # hand to tip, plates thrown out at the strike
const TIP_EXTRA := 0.17                 # the hit reaches a little past the tip
const HIT_R := 0.35                     # radius of the swept hit along the blade
const SEARCH_R := 5.0                   # target pick on each hit's start: range, half-angles
const SEARCH_YAW := deg_to_rad(45.0)
const SEARCH_PITCH := deg_to_rad(45.0)
const STRIKE := 1.1                     # the magnet stops him this far outside a target's radius
const PRESS_KEEP := 10                  # ticks a press is kept while idle
const QUEUE_KEEP := 15                  # ticks a chain press is kept
const FACE_MAX := deg_to_rad(100.0)     # no hit while the blade points further than this from his facing
const ACC_UP := 37.0                    # lunge speed change (m/s^2)
const ACC_DOWN := 28.0

# The swing's channels (one column each in a Hit's keys, after the time). Angles in degrees, + = toward his left; "chest frame" = turned, leaned and rolled with the chest.
const C_BODY := 0       # chest turn from his facing
const C_HIPS := 1       # pelvis turn from his facing
const C_HAND_A := 2     # sword hand: angle round the right shoulder (chest frame, 0 = straight ahead)
const C_HAND_R := 3     #   its reach out from the shoulder (arm lengths, level in the chest frame)
const C_HAND_H := 4     #   its height from the shoulder (arm lengths, chest frame)
const C_BLADE_A := 5    # blade direction: turn (chest frame)
const C_BLADE_P := 6    #   pitch (+ = tip up)
const C_EXT := 7        # plate throw 0..1
const C_DROP := 8       # crouch: hip height lost, as a fraction of the build's hip height
const C_LEAN := 9       # chest fold forward
const C_ROLL := 10      # chest roll (+ = left shoulder up)
const C_RF := 11        # right foot: forward of his standing foot (hip heights)
const C_RS := 12        #   toward his left
const C_RU := 13        #   lift
const C_LF := 14        # left foot, same
const C_LS := 15
const C_LU := 16
const C_FREE_A := 17    # free (left) hand: angle round the left shoulder (chest frame)
const C_FREE_H := 18    #   its height (arm lengths)
const C_FEET_A := 19    # the whole stance turned about his centre (the spin steps round with it)
const NCH := 20
const ANGLES: Array[int] = [C_BODY, C_HIPS, C_HAND_A, C_BLADE_A, C_FREE_A, C_FEET_A]     # blended the short way round
const ARM := 0.62       # shoulder to wrist (design units) until the view has measured the real arm


## One hit of the combo. Window times are ticks (1/60 s) from the hit's start.
class Hit:
	var blend := 5          # nothing hits or cancels before this
	var live_a := 7         # the hit test runs from live_a to live_b
	var live_b := 19
	var buf := 11           # a press from here on chains (earlier presses are ignored, not queued)
	var next := 23          # a chained press fires the next hit from here
	var jump := 21          # jump cancels from here
	var recover := 25       # stick past 0.8 cancels into a run from here
	var idle := 35          # the swing is over
	var dmg := 25.0
	var kb := 4.0
	var base := 0.67        # lunge distance from a standstill (m)
	var cap := 4.0          # the magnet stretches the lunge up to this many times
	var lunge := PackedFloat32Array()   # [t0, t1, speed] triples (s, s, m/s): the lunge's target speed
	var dir := 1.0          # the way the edge leads: +1 the cut sweeps toward his left, -1 toward his right
	var keys: Array[PackedFloat32Array] = []    # [t (s), the NCH channels]: the pose the swing passes through (Hermite between keys)

	func _init(o: Dictionary) -> void:
		for k: String in o:
			if k == "keys":
				keys.assign(o[k])
			else:
				set(k, o[k])


## What the view reads: the swing pose and how much of it to show.
class Pose:
	var on := false         # the sword is in hand and its sim is running
	var weight := 0.0       # 0 = the view's own carry hold (and the body's own animation), 1 = the swing pose
	var ch := PackedFloat32Array()    # the body channels (C_*), already blended between hits
	var hand := Vector3.ZERO
	var dir := Vector3(0.0, 0.0, 1.0)     # along the blade
	var edge := Vector3(0.0, -1.0, 0.0)   # the way the cutting edge faces
	var ext := 0.0          # plate throw: 0 closed, 1 fully out
	var stage := 0
	var t := 0.0
	var k := 1.0            # body size (1 = Prog)
	# the body the swing is built on (design units, actor space, standing), measured by the view off the real skeleton; the build's guess until then
	var body_ok := false
	var body_id := ""
	var sh_r := Vector3(-0.37, 0.45, 0.0)
	var sh_l := Vector3(0.37, 0.45, 0.0)
	var pel := Vector3(0.0, -0.13, 0.0)
	var arm := ARM

	func _init() -> void:
		ch.resize(NCH)


static var POSE := Pose.new()

# Hit 1: coiled hard to the right with the sword wrapped behind the back, he unwinds through ~220 degrees and the blade sweeps the whole way round, across the
# front at chest height, out to his left. Right foot back, left forward, sunk low. Hit 2: the backhand. The right foot steps through to the front, the body
# swings back round to the right and the blade comes across from behind his left. Hit 3: he gathers low on the right with the sword trailing, steps in and spins a
# full turn to his right, the blade dragging behind until it whips across the front at the end of the spin. (Windows: the R&C2 wrench combo's.)
#                           t      body  hips  handA handR handH bladeA bladeP ext  drop  lean roll   RF    RS   RU    LF    LS   LU   freeA freeH feet
static var HITS: Array[Hit] = [
	Hit.new({"blend": 5, "live_a": 7, "live_b": 19, "buf": 11, "next": 23, "jump": 21, "recover": 25, "idle": 35, "dmg": 50.0, "kb": 2.5, "base": 0.67, "cap": 4.0,
		"lunge": PackedFloat32Array([0.0, 0.11, 4.4]), "dir": 1.0, "keys": [
		PackedFloat32Array([0.083, -85.0, -70.0, -110.0, 0.80, -0.10, 150.0, 20.0, 0.0, 0.26, 15.0, 0.0, -0.50, 0.08, 0.0, 0.30, 0.08, 0.0, 95.0, -0.20, 0.0]),
		PackedFloat32Array([0.117, -30.0, -40.0, -95.0, 0.85, 0.00, 190.0, 0.0, 0.2, 0.28, 20.0, 8.0, -0.52, 0.08, 0.0, 0.27, 0.08, 0.0, 90.0, -0.25, 0.0]),
		PackedFloat32Array([0.150, 30.0, 5.0, -60.0, 0.90, 0.15, 220.0, -12.0, 0.6, 0.29, 26.0, 14.0, -0.52, 0.08, 0.0, 0.24, 0.08, 0.0, 92.0, -0.30, 0.0]),
		PackedFloat32Array([0.183, 65.0, 15.0, -15.0, 0.92, 0.30, 270.0, 0.0, 1.0, 0.27, 36.0, 24.0, -0.52, 0.08, 0.0, 0.20, 0.08, 0.0, 100.0, -0.40, 0.0]),
		PackedFloat32Array([0.216, 85.0, 25.0, 5.0, 0.86, 0.25, 295.0, 10.0, 1.0, 0.25, 34.0, 28.0, -0.50, 0.08, 0.0, 0.16, 0.08, 0.0, 104.0, -0.36, 0.0]),
		PackedFloat32Array([0.250, 100.0, 35.0, 15.0, 0.86, 0.15, 320.0, 18.0, 0.7, 0.24, 30.0, 28.0, -0.50, 0.08, 0.0, 0.12, 0.08, 0.0, 104.0, -0.28, 0.0]),
		PackedFloat32Array([0.300, 115.0, 48.0, 14.0, 0.90, 0.00, 360.0, 20.0, 0.3, 0.22, 24.0, 26.0, -0.50, 0.08, 0.0, 0.08, 0.08, 0.0, 104.0, -0.30, 0.0]),
		PackedFloat32Array([0.380, 128.0, 60.0, 12.0, 0.90, -0.12, 400.0, 10.0, 0.0, 0.20, 20.0, 25.0, -0.48, 0.08, 0.0, 0.05, 0.08, 0.0, 108.0, -0.40, 0.0]),
		PackedFloat32Array([0.450, 132.0, 64.0, 10.0, 0.90, -0.20, 415.0, 0.0, 0.0, 0.19, 20.0, 24.0, -0.48, 0.08, 0.0, 0.04, 0.08, 0.0, 110.0, -0.45, 0.0])]}),
	Hit.new({"blend": 7, "live_a": 9, "live_b": 19, "buf": 7, "next": 17, "jump": 19, "recover": 23, "idle": 33, "dmg": 50.0, "kb": 2.5, "base": 0.76, "cap": 4.0,
		"lunge": PackedFloat32Array([0.0, 0.05, 5.7, 0.05, 0.1, 4.5, 0.1, 0.15, 3.0]), "dir": -1.0, "keys": [
		PackedFloat32Array([0.117, 65.0, 37.0, 30.0, 0.88, -0.10, 110.0, -25.0, 0.25, 0.06, 32.0, 10.0, 0.50, 0.10, 0.0, -0.42, -0.04, 0.06, 112.0, -0.34, 0.0]),
		PackedFloat32Array([0.150, 26.0, 20.0, 20.0, 0.80, 0.22, 110.0, -25.0, 0.45, 0.12, 36.0, 3.0, 0.48, 0.10, 0.0, -0.43, 0.00, 0.06, 102.0, -0.46, 0.0]),
		PackedFloat32Array([0.184, -15.0, 3.0, -12.0, 0.70, 0.38, 95.0, 0.0, 0.85, 0.18, 38.0, -12.0, 0.40, 0.03, 0.0, -0.45, 0.04, 0.06, 92.0, -0.52, 0.0]),
		PackedFloat32Array([0.217, -54.0, -14.0, -45.0, 0.80, 0.22, 85.0, 15.0, 1.0, 0.23, 32.0, -22.0, 0.32, 0.00, 0.0, -0.46, 0.08, 0.06, 93.0, -0.38, 0.0]),
		PackedFloat32Array([0.250, -86.0, -34.0, -58.0, 0.88, -0.03, 72.0, 20.0, 1.0, 0.26, 24.0, -22.0, 0.27, 0.00, 0.0, -0.45, 0.08, 0.06, 95.0, -0.08, 0.0]),
		PackedFloat32Array([0.284, -105.0, -46.0, -60.0, 0.90, -0.20, 56.0, 20.0, 0.75, 0.28, 17.0, -20.0, 0.24, 0.00, 0.0, -0.38, 0.07, 0.06, 97.0, 0.12, 0.0]),
		PackedFloat32Array([0.317, -110.0, -49.0, -60.0, 0.90, -0.24, 39.0, 20.0, 0.45, 0.29, 15.0, -20.0, 0.22, 0.00, 0.0, -0.36, 0.06, 0.06, 97.0, 0.18, 0.0]),
		PackedFloat32Array([0.384, -116.0, -52.0, -60.0, 0.90, -0.22, 5.0, 18.0, 0.1, 0.30, 14.0, -20.0, 0.22, 0.00, 0.0, -0.36, 0.06, 0.06, 99.0, 0.24, 0.0]),
		PackedFloat32Array([0.450, -117.0, -52.0, -59.0, 0.90, -0.18, -26.0, 15.0, 0.0, 0.30, 15.0, -20.0, 0.23, 0.00, 0.0, -0.38, 0.06, 0.06, 100.0, 0.26, 0.0])]}),
	Hit.new({"blend": 7, "live_a": 27, "live_b": 35, "buf": 35, "next": 53, "jump": 41, "recover": 45, "idle": 55, "dmg": 100.0, "kb": 9.0, "base": 1.66, "cap": 1.9,
		"lunge": PackedFloat32Array([0.3, 0.58, 3.7]), "dir": -1.0, "keys": [
		PackedFloat32Array([0.117, -101.0, -59.0, -74.0, 0.88, -0.30, -64.0, -3.0, 0.0, 0.20, 18.0, -18.0, 0.10, 0.00, 0.0, -0.36, 0.04, 0.06, 86.0, 0.05, 0.0]),
		PackedFloat32Array([0.150, -96.0, -74.0, -91.0, 0.86, -0.36, -83.0, -10.0, 0.0, 0.11, 19.0, -14.0, 0.06, 0.08, 0.0, -0.30, 0.04, 0.12, 74.0, -0.04, 0.0]),
		PackedFloat32Array([0.184, -92.0, -86.0, -101.0, 0.84, -0.42, -94.0, -12.0, 0.0, 0.06, 18.0, -12.0, 0.06, 0.10, 0.0, -0.18, 0.04, 0.12, 63.0, -0.09, 0.0]),
		PackedFloat32Array([0.217, -87.0, -89.0, -98.0, 0.76, -0.50, -92.0, -5.0, 0.0, 0.06, 18.0, -10.0, 0.04, 0.10, 0.0, 0.00, 0.04, 0.08, 54.0, -0.09, 0.0]),
		PackedFloat32Array([0.250, -84.0, -88.0, -84.0, 0.68, -0.55, -84.0, 2.0, 0.0, 0.10, 19.0, -10.0, 0.02, 0.10, 0.0, 0.10, 0.04, 0.00, 46.0, -0.08, -10.0]),
		PackedFloat32Array([0.284, -94.0, -103.0, -66.0, 0.68, -0.50, -62.0, 12.0, 0.05, 0.13, 19.0, -11.0, 0.02, 0.10, 0.06, 0.10, 0.04, 0.00, 46.0, -0.07, -45.0]),
		PackedFloat32Array([0.317, -119.0, -140.0, -44.0, 0.76, -0.35, -21.0, 20.0, 0.1, 0.14, 18.0, -13.0, 0.02, 0.10, 0.08, 0.10, 0.04, 0.00, 58.0, -0.07, -95.0]),
		PackedFloat32Array([0.350, -149.0, -185.0, -22.0, 0.80, -0.10, 39.0, 20.0, 0.15, 0.15, 18.0, -15.0, 0.02, 0.10, 0.08, 0.10, 0.04, 0.00, 76.0, -0.15, -150.0]),
		PackedFloat32Array([0.384, -185.0, -234.0, 4.0, 0.78, 0.05, 85.0, 5.0, 0.2, 0.16, 18.0, -15.0, 0.02, 0.10, 0.04, 0.10, 0.04, 0.00, 90.0, -0.34, -205.0]),
		PackedFloat32Array([0.417, -229.0, -279.0, 29.0, 0.72, 0.07, 110.0, -6.0, 0.25, 0.16, 18.0, -14.0, 0.02, 0.10, 0.0, 0.10, 0.04, 0.04, 96.0, -0.46, -255.0]),
		PackedFloat32Array([0.450, -299.0, -314.0, 32.0, 0.72, 0.10, 122.0, -5.0, 0.4, 0.17, 17.0, -15.0, 0.02, 0.10, 0.0, 0.10, 0.04, 0.06, 96.0, -0.35, -300.0]),
		PackedFloat32Array([0.484, -380.0, -343.0, 15.0, 0.79, 0.02, 112.0, 8.0, 0.6, 0.17, 14.0, -16.0, 0.02, 0.10, 0.0, 0.05, 0.04, 0.04, 77.0, -0.16, -335.0]),
		PackedFloat32Array([0.517, -446.0, -364.0, 0.0, 0.72, -0.18, 99.0, 16.0, 1.0, 0.17, 10.0, -16.0, 0.05, 0.05, 0.0, -0.15, 0.04, 0.00, 58.0, -0.05, -355.0]),
		PackedFloat32Array([0.550, -473.0, -372.0, -35.0, 0.50, -0.50, 53.0, 20.0, 0.9, 0.17, 10.0, -16.0, 0.08, 0.02, 0.0, -0.35, 0.04, 0.00, 40.0, -0.30, -360.0]),
		PackedFloat32Array([0.584, -476.0, -372.0, -70.0, 0.34, -0.60, 25.0, 22.0, 0.6, 0.17, 12.0, -16.0, 0.10, 0.00, 0.0, -0.45, 0.04, 0.00, 30.0, -0.45, -360.0]),
		PackedFloat32Array([0.750, -484.0, -373.0, -75.0, 0.32, -0.60, 20.0, 30.0, 0.2, 0.17, 12.0, -16.0, 0.10, 0.00, 0.0, -0.48, 0.04, 0.00, 35.0, -0.50, -360.0])]}),
]

var stage := 0              # 0 idle, 1..3 the hit playing
var t := 0.0                # seconds since this hit started
var queued := false
var q_age := 99.0
var press_age := 99.0
var lock: Target = null     # picked on a hit's start, kept for the rest of the combo
var mag_f := 1.0            # lunge scale from the magnet
var lunge_v := 0.0          # forward lunge speed (m/s)
var yaw := 0.0
var yaw_w := 0.0            # facing spring's turn rate (rad per tick)
var goal_yaw := 0.0
var acc := 0.0              # tick accumulator (the spring and the lunge run at 60 Hz, as in the source)
var k := 1.0                # the build's scale (design units -> metres)
var piv := 0.95             # its pivot above the feet (design units)
var hip := 0.86             # its hip height (design units)
var sh := Vector3(-0.37, 0.45, 0.0)     # this frame's right shoulder (design units, actor space): where the hit test's segment starts
var body := Pose.new()      # the standing body the swing is built on (the player's: POSE, measured by the view)
var ch := PackedFloat32Array()          # this frame's channels
var from_ch := PackedFloat32Array()     # where the last hit left them (a chained hit blends from there)
var hit_ids := {}           # targets this swing already hit (each once per swing)
var clanked := false
var prev_a := Vector3.ZERO  # last frame's blade segment (world), for the swept test
var prev_b := Vector3.ZERO
var prev_ok := false
var from_ok := false        # a chained hit blends from where the last one left off
var from_w := 0.0
var step_r := 0.0           # how far each foot travels on the blend into this hit (hip heights): it lifts for the step
var step_l := 0.0
var main := true            # only the player's own combat publishes POSE (an AI clone's sim keeps to itself)


static func sm(x: float) -> float:
	return 0.0 if x <= 0.0 else (1.0 if x >= 1.0 else x * x * (3.0 - 2.0 * x))


func _init() -> void:
	ch.resize(NCH)
	from_ch.resize(NCH)


func reset() -> void:
	stage = 0
	t = 0.0
	queued = false
	press_age = 99.0
	lock = null
	lunge_v = 0.0
	yaw_w = 0.0
	hit_ids.clear()
	prev_ok = false
	from_ok = false
	if main:
		POSE.on = false
		POSE.weight = 0.0
		POSE.ext = 0.0
		POSE.stage = 0


## pressed: fire or melee went down this frame. cam_yaw turns the stick into a world direction.
func step(dt: float, c: Combat, P: Player, w: Weapons.Def, build: Builds.Build, inp: Inp.InputView, cam_yaw: float, pressed: bool) -> void:
	main = c.input_view == null
	P.blade_armed = w != null and w.special == "blade"
	var on := P.blade_armed and not P.dead and P.mode == &"normal" and not P.power_aim
	if not on:
		if stage != 0 or (main and POSE.on):
			reset()
		_release(P)
		return
	if build != null and build.scale > 0.0:
		k = build.scale
		piv = build.pivot
		hip = build.hip
		if main and POSE.body_ok and POSE.body_id == build.id:
			body = POSE
		elif body == POSE or body.body_id != build.id:
			body = Pose.new()            # (the build's guess: the view measures the real body on its first frame)
			body.body_id = build.id
			body.sh_r = Vector3(-0.37, build.muz_y / k - piv, 0.0)
			body.sh_l = Vector3(0.37, body.sh_r.y, 0.0)
			body.pel = Vector3(0.0, build.hip - piv - 0.04, 0.0)
	press_age += dt
	q_age += dt
	if pressed:
		press_age = 0.0
		if stage > 0 and t >= HITS[stage - 1].buf * TICK:
			queued = true
			q_age = 0.0
	if stage > 0 and not P.grounded:            # jumped out (only allowed past the jump frame) or ran off an edge
		_end(P)
	if stage == 0:
		if press_age <= PRESS_KEEP * TICK and P.grounded and not P.slamming and not P.slam_req:
			_start(1, c, P, inp, cam_yaw)
	else:
		var h := HITS[stage - 1]
		if queued and q_age <= QUEUE_KEEP * TICK and t >= h.next * TICK:
			_start(stage % 3 + 1, c, P, inp, cam_yaw)
		elif t >= h.recover * TICK and inp.move.mag > 0.8:
			_end(P)                              # pushing the stick late in a swing runs out of it
		elif t >= h.idle * TICK:
			_end(P)
	if stage == 0:
		_release(P)
		if main:
			POSE.on = true
			POSE.weight = move_toward(POSE.weight, 0.0, dt / 0.12)
			POSE.ext = move_toward(POSE.ext, 0.0, dt / 0.12)
			POSE.k = k
		return
	t += dt
	var h := HITS[stage - 1]
	acc += dt
	while acc >= TICK:
		acc -= TICK
		_tick(c, P, h)
	P.melee_on = true
	P.melee_yaw = yaw
	P.melee_vx = sin(yaw) * lunge_v
	P.melee_vz = cos(yaw) * lunge_v
	P.melee_no_jump = t < h.jump * TICK
	P.sprinting = false
	_publish(dt, c, P, h)


func _release(P: Player) -> void:
	P.melee_on = false
	P.melee_no_jump = false
	P.melee_vx = 0.0
	P.melee_vz = 0.0


func _start(s: int, c: Combat, P: Player, inp: Inp.InputView, cam_yaw: float) -> void:
	var h := HITS[s - 1]
	if stage == 0:
		yaw = P.yaw
		yaw_w = 0.0
		lunge_v = clampf(P.vx * sin(P.yaw) + P.vz * cos(P.yaw), 0.0, Config.run_speed)    # swinging out of a run keeps some of it
		lock = null
		acc = 0.0
	from_ok = stage != 0 or (main and POSE.weight > 0.05)
	from_w = POSE.weight if main else (1.0 if stage != 0 else 0.0)
	if from_ok:
		from_ch = ch.duplicate()
		var k0 := h.keys[0]
		for j: int in ANGLES:                    # the short way round: after the spin he is a whole turn on
			from_ch[j] += 360.0 * roundf((k0[j + 1] - from_ch[j]) / 360.0)
		step_r = Vector2(k0[C_RF + 1] - from_ch[C_RF], k0[C_RS + 1] - from_ch[C_RS]).length()
		step_l = Vector2(k0[C_LF + 1] - from_ch[C_LF], k0[C_LS + 1] - from_ch[C_LS]).length()
	stage = s
	t = 0.0
	queued = false
	hit_ids.clear()
	clanked = false
	prev_ok = false
	# where he means to swing: the stick if it is pushed, else the way he faces
	var m := inp.move
	var aim := yaw
	if m.mag > 0.5:
		var sy := sin(cam_yaw)
		var cy := cos(cam_yaw)
		aim = atan2(sy * m.y - cy * m.x, cy * m.y + sy * m.x)
	if lock != null and (not AutoAim.eligible(lock) or U.hyp(lock.x - P.x, lock.z - P.z) > SEARCH_R + 2.0):
		lock = null
	if lock == null:
		lock = _pick(c, P, aim)
	goal_yaw = aim
	mag_f = 1.0
	if lock != null:
		goal_yaw = atan2(lock.x - P.x, lock.z - P.z)
		var gap := U.hyp(lock.x - P.x, lock.z - P.z) - lock.r - STRIKE * k
		mag_f = clampf(gap / (h.base * k), 0.0, h.cap)
	c.events.append({"t": "blade_swing", "stage": s, "x": P.x, "y": P.y + 1.2, "z": P.z})


func _end(P: Player) -> void:
	stage = 0
	t = 0.0
	queued = false
	lock = null
	lunge_v = 0.0
	prev_ok = false
	_release(P)


## the nearest enemy in a 5 m, +-45 degree wedge around `aim`, weighted by how far off the wedge's centre it is
func _pick(c: Combat, P: Player, aim: float) -> Target:
	var best: Target = null
	var best_s := INF
	var eye := P.y + 1.2 * k
	for T: Target in c.targets:
		if not AutoAim.eligible(T):
			continue
		var dx := T.x - P.x
		var dz := T.z - P.z
		var d := U.hyp(dx, dz)
		if d > SEARCH_R + T.r:
			continue
		var off := absf(U.wrap_angle(atan2(dx, dz) - aim))
		if off > SEARCH_YAW or absf(atan2(T.y + T.h * 0.5 - eye, maxf(d, 0.01))) > SEARCH_PITCH:
			continue
		var sc := d * (1.0 + off)
		if sc < best_s:
			best_s = sc
			best = T
	return best


## 60 Hz: the facing spring (turns hard onto the lock, never overshoots) and the lunge (accel-limited, stops at a ledge and at striking distance)
func _tick(c: Combat, P: Player, h: Hit) -> void:
	if lock != null and not lock.dead:
		goal_yaw = atan2(lock.x - P.x, lock.z - P.z)
	var err := U.wrap_angle(goal_yaw - yaw)
	var lim := minf(absf(err), 0.282)
	yaw_w = clampf(yaw_w + 0.05 * err - 0.2 * yaw_w, -lim, lim)
	yaw = U.wrap_angle(yaw + yaw_w)
	if lock != null and not lock.dead and t <= h.lunge[0] + 4.0 * TICK:
		# (PROG: the magnet keeps measuring until the lunge starts, not only on the hit's first frame as in the source: the spin's lunge starts late, and by then the
		# backhand's knockback has carried the target further off)
		mag_f = clampf((U.hyp(lock.x - P.x, lock.z - P.z) - lock.r - STRIKE * k) / (h.base * k), 0.0, h.cap)
	var want := 0.0
	var tt := t
	for i in range(0, h.lunge.size(), 3):
		if tt >= h.lunge[i] and tt < h.lunge[i + 1]:
			want = h.lunge[i + 2]
	want *= mag_f * k                            # (a smaller body steps shorter)
	if lock != null and not lock.dead and U.hyp(lock.x - P.x, lock.z - P.z) - lock.r <= STRIKE * k * 0.9:
		want = 0.0                                   # already in reach: plant
	var f := maxf(1.0, mag_f)
	lunge_v += clampf(want - lunge_v, -ACC_DOWN * f * TICK, ACC_UP * f * TICK)
	if lunge_v > 0.01:
		var ahead := lunge_v * 3.7 * TICK + 0.3
		var gx := P.x + sin(yaw) * ahead
		var gz := P.z + cos(yaw) * ahead
		var gy := c.world.ground_height(gx, gz, 0.25, P.y + 0.6)
		if not is_finite(gy) or gy < P.y - 1.0:
			lunge_v = 0.0                            # no floor ahead: stop at the edge


## Hermite through the hit's keys (tangents from the neighbours, flat at the ends): the NCH channels at time tt
static func _curve(h: Hit, tt: float, out: PackedFloat32Array) -> void:
	var ks := h.keys
	var n := ks.size()
	if tt <= ks[0][0]:
		for j in NCH:
			out[j] = ks[0][j + 1]
		return
	if tt >= ks[n - 1][0]:
		for j in NCH:
			out[j] = ks[n - 1][j + 1]
		return
	var i := 0
	while i < n - 2 and tt > ks[i + 1][0]:
		i += 1
	var t0: float = ks[i][0]
	var t1: float = ks[i + 1][0]
	var dt := t1 - t0
	var u := (tt - t0) / dt
	var u2 := u * u
	var u3 := u2 * u
	var h00 := 2.0 * u3 - 3.0 * u2 + 1.0
	var h10 := u3 - 2.0 * u2 + u
	var h01 := -2.0 * u3 + 3.0 * u2
	var h11 := u3 - u2
	for j in NCH:
		var p0: float = ks[i][j + 1]
		var p1: float = ks[i + 1][j + 1]
		var m0 := 0.0 if i == 0 else (p1 - float(ks[i - 1][j + 1])) / (t1 - float(ks[i - 1][0]))
		var m1 := 0.0 if i + 2 >= n else (float(ks[i + 2][j + 1]) - p0) / (float(ks[i + 2][0]) - t0)
		out[j] = h00 * p0 + h10 * dt * m0 + h01 * p1 + h11 * dt * m1


## the chest's turn, fold and roll (actor space): the frame the hands and the blade are keyed in
static func chest_basis(c: PackedFloat32Array) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(c[C_BODY])) * Basis(Vector3.RIGHT, deg_to_rad(c[C_LEAN])) * Basis(Vector3.BACK, deg_to_rad(c[C_ROLL]))


## a point keyed round a shoulder in the chest frame: angle (deg), reach and height (arm lengths), kept inside the arm's reach
static func arm_point(a_deg: float, r: float, h: float) -> Vector3:
	var a := deg_to_rad(a_deg)
	var v := Vector3(sin(a) * r, h, cos(a) * r)
	return v.limit_length(0.95)


func _publish(dt: float, c: Combat, P: Player, h: Hit) -> void:
	_curve(h, t, ch)
	var bt := h.blend * TICK
	var wgt := 1.0
	if from_ok and t < bt:
		var u := sm(t / bt)
		for j in NCH:
			var to := ch[j]
			ch[j] = lerpf(from_ch[j], to, u)
		# a foot that has far to go on the blend steps (lifts) instead of sliding
		var bump := 4.0 * u * (1.0 - u)
		ch[C_RU] += bump * minf(0.12, 0.25 * step_r)
		ch[C_LU] += bump * minf(0.12, 0.25 * step_l)
		wgt = lerpf(from_w, 1.0, u)
	elif not from_ok:
		wgt = sm(t / bt)
	var rt := h.recover * TICK
	if t > rt:
		wgt *= 1.0 - sm((t - rt) / ((h.idle - h.recover) * TICK))
	# the sword on the body: the chest turns about the pelvis, the hand hangs off the right shoulder, the blade is keyed in the chest frame
	var Rc := chest_basis(ch)
	var pel := body.pel + Vector3(0.0, -ch[C_DROP] * hip, 0.0)
	sh = pel + Rc * (body.sh_r - body.pel)
	var hand := sh + Rc * (arm_point(ch[C_HAND_A], ch[C_HAND_R], ch[C_HAND_H]) * body.arm)
	var ba := deg_to_rad(ch[C_BLADE_A])
	var bp := deg_to_rad(ch[C_BLADE_P])
	var dir := Rc * Vector3(sin(ba) * cos(bp), sin(bp), cos(ba) * cos(bp))
	var edge := Rc * (Vector3(cos(ba), 0.0, -sin(ba)) * h.dir)      # (the blade's sweep direction: the edge leads the cut)
	edge = (edge - dir * edge.dot(dir)).normalized()
	var ext := clampf(ch[C_EXT], 0.0, 1.0)
	if main:
		var V := POSE
		V.on = true
		V.weight = wgt
		V.ch = ch.duplicate()
		V.hand = hand
		V.dir = dir
		V.edge = edge
		V.ext = ext
		V.stage = stage
		V.t = t
		V.k = k
	# ---- the hit: the blade from the shoulder to just past the tip, swept from last frame's segment ----
	var ti := t / TICK
	if ti < h.live_a or ti > h.live_b or t < bt:
		prev_ok = false
		return
	var bas := Basis(Vector3.UP, yaw)
	var o := Vector3(P.x, P.y + piv * k, P.z)
	var A := o + bas * (sh * k)
	var Bt := o + bas * ((hand + dir * lerpf(L_REST, L_EXT, ext)) * k + dir * TIP_EXTRA)
	var wd := bas * dir
	var face_ok := absf(U.wrap_angle(atan2(wd.x, wd.z) - yaw)) <= FACE_MAX
	var we := bas * edge
	var el := U.hyp(we.x, we.z)
	var ex := we.x / el if el > 0.01 else sin(yaw)
	var ez := we.z / el if el > 0.01 else cos(yaw)
	if face_ok:
		var n := 4 if prev_ok else 0
		for T: Target in c.targets:
			if T.dead or T.npc or hit_ids.has(T):
				continue
			var lo := Vector3(T.x, T.y, T.z)
			var hi := Vector3(T.x, T.y + T.h, T.z)
			for s in n + 1:
				var f := 1.0 if n == 0 else float(s) / float(n)
				var sa := prev_a.lerp(A, f) if prev_ok else A
				var sb := prev_b.lerp(Bt, f) if prev_ok else Bt
				var cp := seg_seg(sa, sb, lo, hi)
				if cp[0].distance_to(cp[1]) < T.r + HIT_R:
					hit_ids[T] = true
					var from := {"x": T.x - ex, "z": T.z - ez}        # knockback along the swing, not away from him
					c.damage(T, h.dmg, from, h.kb, {"x": cp[0].x, "y": cp[0].y, "z": cp[0].z, "kind": "target", "nx": -ex, "ny": 0.0, "nz": -ez}, true)
					c.events.append({"t": "blade_hit", "stage": stage, "x": cp[0].x, "y": cp[0].y, "z": cp[0].z, "ux": ex, "uz": ez, "kill": T.dead})
					break
		# a wall in the way: one clank and sparks per swing (the blade still goes through: no bounce)
		if not clanked and ti >= h.live_a + 4:
			var seg := Bt - A
			var sl := seg.length()
			if sl > 0.1:
				var sd := seg / sl
				var free := c.world.ray_clear(A.x, A.y, A.z, sd.x, sd.y, sd.z, sl, 0.01)
				if free < sl - 0.05:
					clanked = true
					var p := A + sd * free
					c.events.append({"t": "blade_clank", "x": p.x, "y": p.y, "z": p.z, "nx": -sd.x, "ny": -sd.y, "nz": -sd.z})
	prev_a = A
	prev_b = Bt
	prev_ok = true


## closest points between segments p1-q1 and p2-q2: [on the first, on the second]
static func seg_seg(p1: Vector3, q1: Vector3, p2: Vector3, q2: Vector3) -> PackedVector3Array:
	var d1 := q1 - p1
	var d2 := q2 - p2
	var r := p1 - p2
	var a := d1.dot(d1)
	var e := d2.dot(d2)
	var f := d2.dot(r)
	var s := 0.0
	var tt := 0.0
	if a <= 1e-8 and e <= 1e-8:
		return PackedVector3Array([p1, p2])
	if a <= 1e-8:
		tt = clampf(f / e, 0.0, 1.0)
	else:
		var cc := d1.dot(r)
		if e <= 1e-8:
			s = clampf(-cc / a, 0.0, 1.0)
		else:
			var b := d1.dot(d2)
			var den := a * e - b * b
			s = clampf((b * f - cc * e) / den, 0.0, 1.0) if den > 1e-8 else 0.0
			tt = (b * s + f) / e
			if tt < 0.0:
				tt = 0.0
				s = clampf(-cc / a, 0.0, 1.0)
			elif tt > 1.0:
				tt = 1.0
				s = clampf((b - cc) / a, 0.0, 1.0)
	return PackedVector3Array([p1 + d1 * s, p2 + d2 * tt])
