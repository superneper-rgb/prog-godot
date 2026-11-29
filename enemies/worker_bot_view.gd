class_name WorkerBotView
extends CreatureView
## The worker robots on screen (enemies/worker_bot.gd): three models from tools/worker_bots/build_worker_bots.py, one batch each, posed here. Flat feet planted on the floor
## and stepping when the body has moved off them, two-bone IK to the hips; the body bobs and sways on the steps; the arms by their joints: each kind's work loop (the
## Pallet Jack's crate, the Ticket Punch's stamp and its tickets, the Bumper's shoves), the startle, the wind-ups (the eye screen goes red, the muzzle glows), the
## flinch, and the death (the eye flickers out, the knees fold, the body topples and one forearm pops off).

const PATHS: Array[String] = ["res://assets/objects/worker_pallet_jack.glb", "res://assets/objects/worker_ticket_punch.glb", "res://assets/objects/worker_bumper.glb"]
const EYE_AT: Array[Vector3] = [Vector3(0.17, 0.185, 0.27), Vector3(0.15, 0.79, 0.175), Vector3(0.0, 0.685, 0.27)]      # the eye screen, in the body joint's space
const LIE_Y: Array[float] = [0.24, 0.16, 0.3]       # where the body joint ends up, toppled
const CH_EYE := 0
const CH_MUZZLE := 1
const GREEN := 0x5cff2a
const AMBER := 0xffa01c
const RED := 0xff2a12
const STAMP_T := 1.6
const UP := Vector3(0.0, 1.0, 0.0)
const FLICK: Array[int] = [GREEN, AMBER, RED]
enum { E_CROUCH, E_PITCH, E_ROLL, E_TWIST, E_LIFT, E_FWD, E_RS, E_RR, E_RE, E_RH, E_LS, E_LR, E_LE, E_AIM, E_JAW, E_N }      # the eased pose values (ez)
const DIZZY: Array[int] = [AMBER, 0x402010]

static var _models: Array = [null, null, null]


## One leg: its joints, its lengths, and its foot (world space: planted, or swinging to its next spot).
class Leg:
	var th := 0
	var sh := 0
	var ft := 0
	var hip := Vector3.ZERO      # the hip in the body joint's space
	var la := 0.3
	var lb := 0.3
	var ank := 0.1               # the ankle pin over the sole
	var plant := Vector3.ZERO
	var yaw := 0.0
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var yaw_from := 0.0
	var step_t := -1.0
	var step_dur := 0.3
	var ready := false
	var foot := Vector3.ZERO
	var foot_yaw := 0.0
	var lift := 0.0


## Something thrown loose in world space: the dropped crate, a ticket, the limb that pops off.
class Loose:
	var j := -1
	var on := false
	var xf := Transform3D.IDENTITY
	var v := Vector3.ZERO
	var w := Vector3.ZERO
	var t := 0.0
	var rest := false
	var floor_y := 0.0
	var paper := false


static func get_model(kind: int) -> CreatureModel:
	if _models[kind] == null:
		var k := kind
		var cm := CreatureModel.build(PATHS[k], func(s: RobotGfx.SpriteSoup, m: CreatureModel) -> void: _glow(s, m, k), {}, {"worn": 6, "screen": 5, "muzzle": 2}, Callable(), 1024)
		cm.body_mat.set_shader_parameter(&"flash_tint", Vector3(0.9, 0.75, 0.55))
		cm.drop_emission("screen")      # (the eye and the muzzle shine only in the copy's colours: the glow the glb's materials carry for Blender's previews would add on top)
		cm.drop_emission("muzzle")
		_models[k] = cm
	return _models[kind]


static func _glow(s: RobotGfx.SpriteSoup, m: CreatureModel, kind: int) -> void:
	s.sprite(m.names["body"], CH_EYE, EYE_AT[kind] + Vector3(0.0, 0.0, 0.01), 1.0)
	s.sprite(m.names["muzzle"], CH_MUZZLE, Vector3(0.0, -0.01, 0.0), 1.0)


var W: WorkerBot
var kind := 0
var j_body := 0
var j_uarm_l := 0
var j_farm_l := 0
var j_uarm_r := 0
var j_farm_r := 0
var j_hand_r := 0
var j_jaw := -1
var j_crate := -1
var legs: Array[Leg] = []
var body_rest := Vector3.ZERO
var desc: Dictionary = {}            # joint -> its descendants, parents first (a popped limb carries them)
var react := AnimKit.Reaction.new(170.0, 0.32)
var prev_flash := 0.0
var prev_shots := 0
var kick := 0.0
var last_pos := Vector3.ZERO
var vel := Vector3.ZERO
var fall := Vector2.ZERO             # the topple: pitch and roll it falls to
var crate := Loose.new()
var pop := Loose.new()
var tickets: Array[Loose] = []
var stamp_k := -1                    # the stamp cycle last counted
var muzzle_glow := 0.0
var t_ := 0.0
var ez := PackedFloat32Array()      # the eased pose values, by E_*
var eased := false                  # (the first frame takes the targets as they are)
var _off := PackedFloat32Array([0.0, 0.0])
var _homes := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])


func _init(p_r: WorkerBot) -> void:
	W = p_r
	kind = p_r.kind_id
	super._init(p_r, get_model(kind))
	var n: Dictionary = model.names
	j_body = n["body"]
	j_uarm_l = n["uarm_l"]
	j_farm_l = n["farm_l"]
	j_uarm_r = n["uarm_r"]
	j_farm_r = n["farm_r"]
	j_hand_r = n["hand_r"]
	j_muzzle = n["muzzle"]
	j_spine = j_body
	j_el_l = j_farm_l
	j_jaw = n.get("jaw", -1)
	j_crate = n.get("crate", -1)
	body_rest = model.rest[j_body].origin
	for t in ["l", "r"]:
		var L := Leg.new()
		L.th = n["thigh_" + t]
		L.sh = n["shin_" + t]
		L.ft = n["foot_" + t]
		var hp: Vector3 = model.rest[L.th].origin
		var kp: Vector3 = model.rest[L.sh].origin
		var ap: Vector3 = model.rest[L.ft].origin
		L.hip = hp - body_rest
		L.la = hp.y - kp.y
		L.lb = kp.y - ap.y
		L.ank = ap.y
		legs.append(L)
	for i in 3:
		var key := "ticket%d" % i
		if n.has(key):
			var tk := Loose.new()
			tk.j = n[key]
			tk.paper = true
			tickets.append(tk)
	crate.j = j_crate
	for j in model.parent.size():
		var p := model.parent[j]
		while p >= 0:
			if not desc.has(p):
				desc[p] = []
			(desc[p] as Array).append(j)
			p = model.parent[p]
	last_pos = Vector3(R.x, R.y, R.z)
	t_ = fmod(R.id * 0.61, 5.0)
	ez.resize(E_N)
	var d := batch.data
	var o := row * batch.stride
	d[o + 12 + CH_EYE] = 0.3
	d[o + 12 + CH_MUZZLE] = 0.3


func spine_world() -> Vector3:
	return pose.world[j_body] * Vector3(0.0, 0.3, 0.0)


func sprite_world(_i: int) -> Vector3:
	return pose.world[j_body] * Vector3(0.0, 0.55 if kind != 0 else 0.3, -0.05)


## One eased pose value: toward v by k (k = 1 takes it).
func _ez(i: int, v: float, k: float) -> float:
	var c := ez[i] + (v - ez[i]) * k
	ez[i] = c
	return c


## JS quaternion.setFromUnitVectors(DOWN, v): a bone that hangs down at rest, turned to point along v
static func _from_down(v: Vector3) -> Basis:
	if v.dot(Vector3.DOWN) < -0.99999:
		return Basis(Vector3.RIGHT, PI)
	return Basis(Quaternion(Vector3.DOWN, v))


## A level-flat basis that looks along yaw (the root's).
static func _yaw(a: float) -> Basis:
	return Basis(UP, a)


func update(dt: float, _now: float, fx: Variant) -> void:
	dt = clampf(dt, 0.0, 0.05)
	t_ += dt
	var root := Transform3D(_yaw(R.yaw), Vector3(R.x, R.y, R.z))
	var inv := root.affine_inverse()
	var pos := Vector3(R.x, R.y, R.z)
	var v_now := (pos - last_pos) / dt if dt > 0.0 else Vector3.ZERO
	if v_now.length() > 14.0:      # a warp, not a walk
		v_now = Vector3.ZERO
		for L in legs:
			L.ready = false
	last_pos = pos
	vel = vel.lerp(Vector3(v_now.x, 0.0, v_now.z), 1.0 - exp(-12.0 * dt))
	var spd := vel.length()
	var st := R.state
	var u := R.a_u
	var working := W.working
	# ---- reactions ----
	if R.flash > prev_flash + 0.3 and not R.dead:
		var lh := inv.basis * Vector3(R.hit_x, 0.0, R.hit_z)
		react.hit(lh.x, lh.z, clampf(R.last_dmg / 18.0, 0.3, 1.1))
		if kind == WorkerBot.PUNCH and randf() < 0.5:
			_throw_ticket(root)
	prev_flash = R.flash
	react.step(dt)
	if W.shots != prev_shots:
		kick = 1.0
		muzzle_glow = 1.4
		prev_shots = W.shots
	kick = maxf(0.0, kick - dt * 7.0)
	# ---- what the body does (targets, eased below) ----
	var crouch := 0.035
	var pitch := clampf(R.lvz * 0.045, -0.12, 0.12)
	var roll := 0.0
	var twist := 0.0
	var lift := 0.0
	var fwd := 0.0
	# arms: shoulder pitch / roll, elbow pitch, hand pitch (right); shoulder pitch / roll, elbow (gun)
	var rs := -0.2
	var rr := 0.0
	var re := -0.3
	var rh := 0.3
	var ls := -0.2
	var lr := 0.0
	var le := -1.0
	var aim := 0.0
	var aim_k := 0.0
	var jaw_open := 0.0
	var eye := AMBER
	var ei := 1.0
	var eye_glow := 0.45
	var rate := 12.0
	if R.dead:
		_dead_pose(dt, inv, fx)
		return
	if pop.on:      # (back from the dead: a respawn)
		pop.on = false
		pop.rest = false
		fall = Vector2.ZERO
	if not W.dropped and crate.on:
		crate.on = false
		crate.rest = false
	if working:
		eye = GREEN
		eye_glow = 0.3
		match W.work_mode:
			&"carry":
				var hold := 1.0
				if W.work_phase == &"set":      # down to the floor, let go, take hold, up again
					var s_ := W.work_t / WorkerBot.SET_T
					hold = 1.0 - AnimKit.hold(s_, 0.3, 0.72, 0.28, 0.25)
					jaw_open = AnimKit.hold(s_, 0.38, 0.62, 0.06, 0.06)
					crouch += 0.05 * (1.0 - hold)
					pitch += 0.12 * (1.0 - hold)
				rs = lerpf(-0.02, -0.9, hold)
				re = lerpf(-0.02, -0.5, hold)
				rh = lerpf(0.04, 1.4, hold)
				rr = -0.06
				ls = -0.1
				le = -0.6
			&"punch":
				var sp := _stamp_pose(dt, root, fx)
				rs = sp.x
				re = sp.y
				rh = sp.z
				rate = 30.0
				ls = -0.1
				le = -0.9
				twist = -0.06
			&"push":
				var cyc := fmod(W.work_t, WorkerBot.PUSH_T) / WorkerBot.PUSH_T
				var thrust := AnimKit.pulse(cyc, 0.14, 0.12)
				rs = -1.38 - 0.16 * thrust
				re = -0.18 + 0.18 * thrust
				rh = 0.05
				rr = 0.08
				pitch += 0.08 + 0.14 * thrust
				fwd = 0.03 * thrust
				ls = -0.15
				le = -1.0
				rate = 18.0
	else:
		# the fight: the tool arm held ready, the gun arm forward and down
		match kind:
			WorkerBot.JACK:
				rs = -0.35
				rr = -0.12
				re = -0.35
				rh = 0.45
			WorkerBot.PUNCH:
				rs = -0.5
				rr = -0.05
				re = -0.6
				rh = 0.7
			_:
				rs = -0.65
				rr = -0.1
				re = -0.5
				rh = 0.2
		ls = -0.25
		le = -1.0
		if st == &"alert":      # the startle: a jolt, arms flung out, the eye flicking between its colours
			var b := AnimKit.pulse(R.state_t, 0.12, 0.14)
			lift += 0.06 * b
			pitch -= 0.18 * b
			rr -= 0.5 * b
			lr += 0.5 * b
			eye = FLICK[int(R.state_t * 18.0) % 3] if R.state_t < 0.5 else AMBER
			ei = 1.3
			eye_glow = 0.8
			rate = 20.0
		elif st == &"stagger":
			var k := 1.0 - clampf(R.state_t / WorkerBot.STAGGER, 0.0, 1.0)
			pitch -= 0.3 * k
			rr -= 0.6 * k
			lr += 0.6 * k
			rs -= 0.3 * k
			ls -= 0.3 * k
			eye = AMBER if int(R.state_t * 20.0) % 2 == 0 else 0x301808
			rate = 16.0
		elif st == &"windup" or st == &"attack" or st == &"recover":
			eye = RED if st != &"recover" else AMBER
			ei = 1.4 if st != &"recover" else 1.0
			eye_glow = 0.9 if st != &"recover" else 0.5
			var atk := R.atk
			if atk == &"shot":
				aim_k = AnimKit.smooth(u) if st == &"windup" else (1.0 if st == &"attack" else 1.0 - AnimKit.smooth(u))
				var P: Player = Game.player
				if P != null:
					var m := pose.world[j_muzzle].origin
					aim = clampf(atan2(P.y + 1.0 - m.y, maxf(0.5, U.hyp(P.x - m.x, P.z - m.z))), -0.5, 0.6)
				crouch += 0.02 * aim_k
				if st == &"windup":
					muzzle_glow = maxf(muzzle_glow, 0.15 + 1.1 * u)
				rate = 16.0
			elif atk == &"charge":
				var c := AnimKit.smooth(u) if st == &"windup" else (1.0 if st == &"attack" else 1.0 - AnimKit.smooth(u))
				crouch += 0.09 * c
				pitch += 0.22 * c + (0.15 if st == &"attack" else 0.0)
				rs = lerpf(rs, -1.45, c)
				re = lerpf(re, -0.05, c)
				ls = lerpf(ls, -0.6, c)
				if st == &"windup":      # it paws and shivers before it goes
					twist = sin(R.state_t * 40.0) * 0.03 * c
				if st == &"recover" and W.ch_missed:      # dizzy after a miss
					roll = sin(R.state_t * 9.0) * 0.12 * (1.0 - u)
					eye = DIZZY[int(R.state_t * 10.0) % 2]
				rate = 18.0
			else:
				var wu := AnimKit.smooth(u) if st == &"windup" else 1.0
				var sk := AnimKit.snap(clampf(R.state_t / 0.16, 0.0, 1.0)) if st == &"attack" else (1.0 - AnimKit.smooth(u) if st == &"recover" else 0.0)
				match kind:
					WorkerBot.JACK:      # the claw swings up and out, then across the front
						rs = lerpf(rs, -0.95, wu) + (-0.45) * sk
						rr = lerpf(rr, -0.85, wu) + 1.25 * sk
						re = lerpf(re, -0.2, wu)
						rh = lerpf(rh, 0.3, wu)
						twist = -0.3 * wu * (1.0 - sk) + 0.42 * sk
					WorkerBot.PUNCH:     # the stamp goes up high and slams down forward
						rs = lerpf(rs, -2.55, wu) + 1.45 * sk
						re = lerpf(re, -0.25, wu) - 0.45 * sk
						rh = lerpf(rh, 0.5, wu)
						pitch += -0.1 * wu * (1.0 - sk) + 0.18 * sk
					_:                   # the buffer cocks back and drives forward
						rs = lerpf(rs, -0.15, wu) - 1.4 * sk
						re = lerpf(re, -1.25, wu) + 1.2 * sk
						pitch += -0.06 * wu * (1.0 - sk) + 0.2 * sk
						fwd = 0.05 * sk
				rate = 24.0
	if R.flash > 0.0:
		ei = maxf(ei, 1.0 + R.flash * 0.4)
	# ---- ease them ----
	var ek := 1.0 - exp(-rate * dt) if eased else 1.0      # (one easing factor for the lot: indexed, no dictionary per value)
	eased = true
	crouch = _ez(E_CROUCH, crouch, ek)
	pitch = _ez(E_PITCH, pitch, ek) + react.pitch.x
	roll = _ez(E_ROLL, roll, ek) + react.roll.x
	twist = _ez(E_TWIST, twist, ek)
	lift = _ez(E_LIFT, lift, ek)
	fwd = _ez(E_FWD, fwd, ek)
	rs = _ez(E_RS, rs, ek)
	rr = _ez(E_RR, rr, ek)
	re = _ez(E_RE, re, ek)
	rh = _ez(E_RH, rh, ek)
	ls = _ez(E_LS, ls, ek)
	lr = _ez(E_LR, lr, ek)
	le = _ez(E_LE, le, ek)
	aim_k = _ez(E_AIM, aim_k, 1.0 - exp(-14.0 * dt))
	jaw_open = _ez(E_JAW, jaw_open, 1.0 - exp(-20.0 * dt))
	# ---- the feet, then the body over them ----
	var bob := _step_feet(dt, root, inv, spd, fx)
	var lean_side := (legs[0].lift - legs[1].lift) * 0.04
	var bp := body_rest + Vector3(0.0, -crouch * (legs[0].la + legs[0].lb) + bob + lift, fwd)
	var bb := Basis.from_euler(Vector3(pitch, twist, roll + lean_side), EULER_ORDER_YXZ)
	pose.pos[j_body] = bp
	pose.rot[j_body] = bb
	for L in legs:
		var A := bp + bb * L.hip
		var F := inv * L.foot + Vector3(0.0, L.ank, 0.0)
		var toe := -0.35 * L.lift * (1.0 if R.lvz >= 0.0 else -1.0)
		_ik(L, A, F, Vector3(L.hip.x * 0.15, 0.0, 1.0), _yaw(U.wrap_angle(L.foot_yaw - R.yaw)) * Basis(Vector3.RIGHT, toe))
	# ---- the arms ----
	pose.euler(j_uarm_r, rs, 0.0, rr)
	pose.euler(j_farm_r, re, 0.0, 0.0)
	pose.euler(j_hand_r, rh, 0.0, 0.0)
	var gun_s := lerpf(ls, -0.35, aim_k)
	var gun_e := lerpf(le, -PI * 0.5 - aim + 0.35, aim_k) - 0.4 * kick      # (the recoil throws the muzzle up)
	pose.euler(j_uarm_l, gun_s, 0.0, lr + 0.06 * sin(t_ * 1.3) * (1.0 - aim_k))
	pose.euler(j_farm_l, gun_e, 0.0, 0.0)
	if j_jaw >= 0:
		pose.pos[j_jaw] = model.rest[j_jaw].origin + Vector3(0.0, -0.05 * jaw_open, 0.0)
	pose.compose(root)
	_crate_tick(dt, root, fx)
	_tickets_tick(dt)
	# ---- the row: flash, the eye, the muzzle, the glows, the bar ----
	muzzle_glow = maxf(0.0, muzzle_glow - dt * 2.5) if not (st == &"windup" and R.atk == &"shot") else muzzle_glow
	_colours(eye, ei, eye_glow)
	update_bar(dt, W.spec.h + 0.2, 0.75)
	upload()


## The Ticket Punch at its desk: the stamp lifts, hangs, slams down (a thunk, now and then a ticket out of the slot), rests. Returns the arm's pitches (shoulder, elbow, hand).
func _stamp_pose(_dt: float, root: Transform3D, fx: Variant) -> Vector3:
	var cyc := W.work_t / STAMP_T
	var k := int(floor(cyc))
	var c := cyc - float(k)
	var h := 0.0      # how far above the desk the stamp's face is
	if c < 0.45:
		h = AnimKit.in_out_sine(c / 0.45) * 0.26
	elif c < 0.7:
		h = 0.26 + 0.01 * sin(c * 60.0)
	elif c < 0.8:
		h = 0.26 * (1.0 - AnimKit.in_cubic((c - 0.7) / 0.1))
	else:
		h = 0.0
	if k != stamp_k and c >= 0.8:
		stamp_k = k
		if fx != null:
			fx.robot_step(self, 1.5)
			fx.dust(root * Vector3(-0.3, W.desk_y + 0.02, 0.27), 2, 0.25)
		if k % 3 == 1:
			_throw_ticket(root)
	# two-bone IK in the arm's plane (y, z of the body), the hand kept upright: the wrist goes above the stamp's landing point
	var sh: Vector3 = model.rest[j_uarm_r].origin
	var el: Vector3 = model.rest[j_farm_r].origin
	var wr: Vector3 = model.rest[j_hand_r].origin
	var l1 := el.length()
	var l2 := wr.length()
	var hand_len := 0.375
	var tgt := Vector2(W.desk_y + h + hand_len + 0.02 - body_rest.y - sh.y, 0.27 - sh.z)      # (y, z) from the shoulder (+0.02: the body's crouch)
	var D := clampf(tgt.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.002)
	var th_t := atan2(-tgt.y, -tgt.x)       # the pitch that points a hanging bone at the target
	var cb := clampf((l1 * l1 + D * D - l2 * l2) / (2.0 * l1 * D), -1.0, 1.0)
	var s_ := th_t + acos(cb)
	var ex := Vector2(-cos(s_) * l1, -sin(s_) * l1)
	var dv := tgt.normalized() * D - ex
	var e_ := atan2(-dv.y, -dv.x) - s_
	return Vector3(s_, e_, -(s_ + e_))


## The feet: each stays where it was put down until the body has moved off it, then steps (one at a time) to where the body is going. Returns the body's bob.
func _step_feet(dt: float, root: Transform3D, _inv: Transform3D, spd: float, fx: Variant) -> float:
	var charging := R.state == &"attack" and R.atk == &"charge"
	var dur := 0.13 if charging else clampf(0.34 - spd * 0.04, 0.17, 0.34)
	var thresh := 0.06 + spd * 0.12
	var lift_h := clampf(0.04 + spd * 0.025, 0.04, 0.11)
	var bob := 0.0
	var off := _off
	var homes := _homes
	off[0] = 0.0
	off[1] = 0.0
	for i in 2:
		var L := legs[i]
		var home := root * Vector3(L.hip.x * 1.05, 0.0, L.hip.z) + vel * dur * 0.6
		home.y = R.y
		homes[i] = home
		if not L.ready:
			L.plant = home
			L.yaw = R.yaw
			L.foot = home
			L.foot_yaw = R.yaw
			L.step_t = -1.0
			L.ready = true
		if L.step_t >= 0.0:
			L.step_t += dt
			var k := clampf(L.step_t / L.step_dur, 0.0, 1.0)
			L.to = L.to.lerp(home, 1.0 - exp(-10.0 * dt))
			var e := AnimKit.in_out_sine(k)
			L.foot = L.from.lerp(L.to, e)
			L.foot.y = R.y + sin(k * PI) * lift_h
			L.foot_yaw = lerp_angle(L.yaw_from, R.yaw, e)
			L.lift = sin(k * PI)
			bob += sin(k * PI) * 0.022
			if k >= 1.0:
				L.step_t = -1.0
				L.plant = L.to
				L.plant.y = R.y
				L.yaw = R.yaw
				L.foot = L.plant
				L.lift = 0.0
				if fx != null and spd > 0.3:
					fx.robot_step(self, spd)
		else:
			L.plant.y = R.y
			L.foot = L.plant
			L.foot_yaw = L.yaw
			L.lift = 0.0
			off[i] = maxf(Vector2(L.plant.x - home.x, L.plant.z - home.z).length() / thresh, absf(U.wrap_angle(L.yaw - R.yaw)) / 0.55)
	if legs[0].step_t < 0.0 and legs[1].step_t < 0.0:
		var i := 0 if off[0] >= off[1] else 1
		if off[i] > 1.0:
			var L := legs[i]
			L.step_t = 0.0
			L.step_dur = dur
			L.from = L.plant
			L.to = homes[i]
			L.yaw_from = L.yaw
	return bob


## Two-bone IK: the thigh from the hip A, the shin to the ankle F, the knee bent toward `pole`; the foot turned by `foot`.
func _ik(L: Leg, A: Vector3, F: Vector3, pole: Vector3, foot: Basis) -> void:
	var nv := F - A
	var D := nv.length()
	if D < 0.02:
		nv = Vector3.DOWN
		D = 0.02
	D = minf(D, L.la + L.lb - 0.001)
	var nn := nv.normalized()
	var xk := (L.la * L.la - L.lb * L.lb + D * D) / (2.0 * D)
	var hk := sqrt(maxf(0.0, L.la * L.la - xk * xk))
	var i2 := pole - nn * pole.dot(nn)
	if i2.length_squared() < 1e-6:
		i2 = Vector3(0.0, 0.0, 1.0)
	i2 = i2.normalized()
	var K := A + nn * xk + i2 * hk
	var ank := A + nn * D
	pose.pos[L.th] = A
	pose.rot[L.th] = _from_down((K - A).normalized())
	pose.pos[L.sh] = K
	pose.rot[L.sh] = _from_down((ank - K).normalized())
	pose.pos[L.ft] = ank
	pose.rot[L.ft] = foot


## Dead: the eye flickers out, the knees go, the body topples the way the last hit pushed it; one forearm pops off.
func _dead_pose(dt: float, inv: Transform3D, fx: Variant) -> void:
	var D := R.dead_t
	var root := Transform3D(_yaw(R.yaw), Vector3(R.x, R.y, R.z))
	if fall == Vector2.ZERO:
		var lh := inv.basis * Vector3(R.hit_x, 0.0, R.hit_z)
		var back := lh.z < 0.1
		fall = Vector2(-1.45 if back else 1.3, clampf(-lh.x * 0.6, -0.5, 0.5) + (randf() - 0.5) * 0.3)
	var k1 := AnimKit.smooth(D / 0.4)
	var k2 := AnimKit.in_cubic(clampf((D - 0.1) / 0.55, 0.0, 1.0))
	var bounce := sin((D - 0.65) * 16.0) * 0.06 * exp(-(D - 0.65) * 5.0) if D > 0.65 else 0.0
	var ly: float = LIE_Y[kind]
	var bp := body_rest + Vector3(0.0, lerpf(-0.06 * k1, ly - body_rest.y, k2) + absf(bounce) * 0.5, -0.18 * k2 * signf(fall.x))
	var bb := Basis.from_euler(Vector3(fall.x * k2 + bounce, 0.0, fall.y * k2), EULER_ORDER_YXZ)
	pose.pos[j_body] = bp
	pose.rot[j_body] = bb
	for L in legs:
		if not L.ready:
			L.foot = root * Vector3(L.hip.x, 0.0, L.hip.z)
			L.ready = true
		L.foot.y = R.y
		L.lift = 0.0
		var A := bp + bb * L.hip
		_ik(L, A, inv * L.foot + Vector3(0.0, L.ank, 0.0), Vector3(L.hip.x * 0.3, 0.0, 1.0), _yaw(U.wrap_angle(L.foot_yaw - R.yaw)))
	var flop := AnimKit.smooth((D - 0.2) / 0.5)
	pose.euler(j_uarm_r, lerpf(-0.3, 0.4 * signf(-fall.x), flop), 0.0, -0.5 * flop)
	pose.euler(j_farm_r, lerpf(-0.3, -0.1, flop), 0.0, 0.0)
	pose.euler(j_uarm_l, lerpf(-0.25, 0.3 * signf(-fall.x), flop), 0.0, 0.6 * flop)
	pose.euler(j_farm_l, lerpf(-1.0, -0.3, flop), 0.0, 0.0)
	pose.compose(root)
	if not pop.on and D > 0.05:
		pop.on = true
		pop.j = j_farm_l if R.id % 2 == 0 else j_farm_r
		pop.xf = pose.world[pop.j]
		var side := root.basis * Vector3(1.0 if pop.j == j_farm_l else -1.0, 0.0, 0.0)
		pop.v = side * (1.6 + randf()) + UP * (2.8 + randf()) + Vector3(R.hit_x, 0.0, R.hit_z) * 1.2
		pop.w = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized() * (7.0 + randf() * 5.0)
		pop.floor_y = R.y
		if fx != null:
			fx.sparks(pop.xf.origin, 14, 4.0)
	if pop.on:
		_loose_tick(pop, dt, 0.06)
		pose.world[pop.j] = pop.xf
		_carry_desc(pop.j)
	_crate_tick(dt, root, fx)
	_tickets_tick(dt)
	var flick := D < 0.45 and int(D * 22.0) % 3 != 0
	_colours(GREEN if flick else 0x000000, 1.2 if flick else 0.0, 0.5 if flick else 0.0)
	muzzle_glow = 0.0
	var d := batch.data
	var o := row * batch.stride
	d[o + 43] = -1.0
	upload()


## A loose part falling, bouncing and settling on the floor (floor_y + its half height `rad`).
func _loose_tick(p: Loose, dt: float, rad: float) -> void:
	p.t += dt
	if p.rest:
		return
	if p.paper:      # a ticket: it floats and flutters
		p.v.y -= 3.2 * dt
		p.v.x *= exp(-2.2 * dt)
		p.v.z *= exp(-2.2 * dt)
		p.v.y = maxf(p.v.y, -1.1)
	else:
		p.v.y -= 9.8 * dt
	p.xf.origin += p.v * dt
	if p.w.length_squared() > 1e-6:
		p.xf.basis = Basis(p.w.normalized(), p.w.length() * dt) * p.xf.basis
	if p.xf.origin.y < p.floor_y + rad:
		p.xf.origin.y = p.floor_y + rad
		if p.paper or p.v.length() < 0.8:
			p.rest = true
			var f := p.xf.basis.z
			var a := atan2(f.x, f.z)
			if p.paper:
				p.xf.basis = Basis(UP, a)
			else:      # it settles flat on whichever side is nearest down
				var b := p.xf.basis.orthonormalized()
				var best := b
				var bd := -2.0
				for ax: Vector3 in [b.x, -b.x, b.y, -b.y, b.z, -b.z]:
					var dd := ax.normalized().dot(Vector3.DOWN)
					if dd > bd:
						bd = dd
						best = Basis(Quaternion(ax.normalized(), Vector3.DOWN)) * b
				p.xf.basis = best
		else:
			p.v.y = -p.v.y * 0.32
			p.v.x *= 0.55
			p.v.z *= 0.55
			p.w *= 0.5


## A popped part carries the joints under it.
func _carry_desc(j: int) -> void:
	if not desc.has(j):
		return
	for c: int in desc[j]:
		var p := model.parent[c]
		pose.world[c] = pose.world[p] * Transform3D(pose.rot[c].scaled_local(pose.scl[c]), pose.pos[c])


static func _hidden() -> Transform3D:
	return Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)


## The Pallet Jack's crate: in the claw it hangs level under the jaw; dropped, it falls where it was and stays on the floor; otherwise it is not there.
func _crate_tick(dt: float, root: Transform3D, fx: Variant) -> void:
	if j_crate < 0:
		return
	if W.carrying and not R.dead:
		pose.world[j_crate] = Transform3D(root.basis, pose.world[j_hand_r] * model.rest[j_crate].origin)
		return
	if W.dropped:
		if not crate.on:
			crate.on = true
			crate.xf = Transform3D(root.basis, pose.world[j_hand_r] * model.rest[j_crate].origin + Vector3(0.0, -0.15, 0.0))
			crate.v = Vector3(randf() - 0.5, 0.6, randf() - 0.5) * 0.8
			crate.w = Vector3(randf() - 0.5, 0.0, randf() - 0.5) * 2.0
			var gy := Game.world.ground_height(crate.xf.origin.x, crate.xf.origin.z, 0.2, crate.xf.origin.y + 0.3) if Game.world != null else -INF
			crate.floor_y = gy if gy > -INF else R.y
		var was := crate.rest
		_loose_tick(crate, dt, 0.15)
		if crate.rest and not was and fx != null:
			fx.dust(crate.xf.origin + Vector3(0.0, -0.12, 0.0), 6, 0.6)
			fx.robot_step(self, 3.0)
		pose.world[j_crate] = Transform3D(crate.xf.basis, crate.xf.origin + crate.xf.basis * Vector3(0.0, 0.15, 0.0))
		return
	pose.world[j_crate] = _hidden()


## A ticket out of the slot: it shoots out, flutters down, lies on the floor a while.
func _throw_ticket(root: Transform3D) -> void:
	if tickets.is_empty():
		return
	var tk := tickets[0]
	for c in tickets:
		if not c.on:
			tk = c
			break
		if c.t > tk.t:
			tk = c
	tk.on = true
	tk.rest = false
	tk.t = 0.0
	var bw := pose.world[j_body]
	tk.xf = Transform3D(bw.basis.orthonormalized(), bw * model.rest[tk.j].origin) if bw.basis.determinant() > 0.0 else root
	tk.v = root.basis * Vector3((randf() - 0.5) * 0.8, 1.3 + randf() * 0.6, 1.2 + randf() * 0.6)
	tk.w = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 9.0
	tk.floor_y = R.y


func _tickets_tick(dt: float) -> void:
	for tk in tickets:
		if not tk.on:
			pose.world[tk.j] = _hidden()
			continue
		_loose_tick(tk, dt, 0.004)
		if tk.rest and tk.t > 6.0:
			tk.on = false
			pose.world[tk.j] = _hidden()
			continue
		pose.world[tk.j] = tk.xf


## The row's colours: the eye screen (colour A, kind 5 in the batch shader), its glow sprite, the muzzle (colour B and its sprite), the hit flash.
func _colours(eye: int, ei: float, eye_glow: float) -> void:
	var d := batch.data
	var o := row * batch.stride
	d[o] = R.flash * 0.55
	_col(d, o + 4, eye)
	d[o + 7] = ei
	var c := RigidBatch.lin(eye)
	d[o + 16] = c.r
	d[o + 17] = c.g
	d[o + 18] = c.b
	d[o + 19] = eye_glow * (0.5 if eye == GREEN else 0.8)
	d[o + 12 + CH_EYE] = 0.32 if kind != WorkerBot.PUNCH else 0.26
	var base := 0.16 if kind == WorkerBot.PUNCH else 0.02      # the Ticket Punch's ring glows a little even at rest
	var g := maxf(base, muzzle_glow)
	var m := RigidBatch.lin(0xff6a18)
	d[o + 8] = m.r * g * 2.2
	d[o + 9] = m.g * g * 2.2
	d[o + 10] = m.b * g * 2.2
	d[o + 20] = m.r
	d[o + 21] = m.g
	d[o + 22] = m.b
	d[o + 23] = clampf(muzzle_glow - 0.1, 0.0, 1.0) * 0.9
	d[o + 12 + CH_MUZZLE] = 0.22 + 0.2 * clampf(muzzle_glow, 0.0, 1.4)
