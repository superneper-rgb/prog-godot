class_name WorkerBot
extends Robot
## FOINT WAREHOUSE's worker robots (the user's concepts, 2026-11-23): small, slow, easy fodder that are at work until something sets them off. One class, three kinds:
##   PALLET JACK  ("worker_jack")    carries a crate between two points. Fights: walks in, single slow bolts from its gun arm, swings its cargo claw if you get close.
##   TICKET PUNCH ("worker_punch")   stamps its block hand on a desk. Fights: keeps a little distance, a three-bolt burst after a clear wind-up (its muzzle ring glows).
##   BUMPER       ("worker_bumper")  shoves along between two points, buffer fist out. Fights: crouches (eye red) and charges in a straight line to bump you; a weak shot otherwise.
## At work it ignores you until it is hurt, you come within NOTICE metres in front of it (FEEL from any side), a worker near it is hurt, or the level calls wake() (its alarm).
## Then a startle (the eye screen flicks from green to amber) and it fights. Spawn:
##   Game.spawn_enemy({x, y, z, yaw}, {"kind": "worker_jack", "no_respawn": true, "work": {"mode": "carry", "a": [x, z], "b": [x, z]}})
##   work: carry (a, b), punch (desk_y: the desk top above its feet, default DESK_Y; the stamp lands 0.27 m in front of it, 0.3 m to its right), push (a, b). No `work`: hostile from the start.
## The view is enemies/worker_bot_view.gd; the models tools/worker_bots/build_worker_bots.py.

const JACK := 0
const PUNCH := 1
const BUMPER := 2
const NOTICE := 5.0             # working, it notices you this near, in front of it
const NOTICE_ARC := 1.05        # (half the angle of "in front")
const FEEL := 1.6               # and this near from any side
const WAKE_ALLY := 9.0          # a hurt robot this near wakes a worker (the hurt one's broadcast)
const STARTLE := 0.7            # the "!" between waking and fighting
const STAGGER := 0.5
const IMMUNE := 0.7             # no second stagger this soon after one
const WORK_WALK := 1.05
const SET_T := 2.6              # Pallet Jack: putting the crate down and lifting it again at each end of its run
const TURN_T := 1.6
const PUSH_T := 1.5             # Bumper: one shove of its push rhythm
const DESK_Y := 0.6
const CH_WIND := 0.85           # Bumper's charge: the crouch, the run, the bump
const CH_SPEED := 8.0
const CH_DIST := 7.0
const CH_MIN := 2.6
const CH_MAX := 9.5
const CH_DMG := 8.0
const CH_PUSH := 7.0
const CH_CD := 3.6
const CH_REC_HIT := 0.6
const CH_REC_MISS := 1.25       # a miss leaves it dizzy for a moment: the time to shoot it
const SLUG_R := 0.17


## One kind's numbers.
class Spec:
	var name := ""
	var hp := 45.0
	var r := 0.42
	var h := 1.5
	var run := 1.9
	var turn := 5.0
	var near := 1.5             # it closes to this
	var back := 0.0             # and backs off inside this (the Ticket Punch keeps its distance)
	var shot_min := 2.5
	var shot_max := 14.0
	var shot_wind := 0.75
	var shot_n := 1
	var shot_gap := 0.0
	var shot_dmg := 4.0
	var shot_speed := 11.0      # the standard robot's bolt flies at 21
	var shot_spread := 0.0
	var shot_cd := 2.8
	var shot_rec := 0.85
	var muzzle := Vector3.ZERO  # where its bolts start, aiming: left (+x), up, forward of its feet
	var melee := &"swing"
	var m_reach := 1.9
	var m_wind := 0.6
	var m_hit := 0.14
	var m_act := 0.35
	var m_rec := 0.85
	var m_dmg := 8.0
	var poise := 22.0


static func spec_of(kind: int) -> Spec:
	var s := Spec.new()
	match kind:
		JACK:
			s.name = "PALLET JACK"
			s.hp = 45.0
			s.r = 0.45
			s.h = 1.5
			s.run = 1.9
			s.turn = 4.5
			s.near = 1.4
			s.shot_min = 2.5
			s.shot_max = 14.0
			s.shot_wind = 0.75
			s.shot_dmg = 4.0
			s.shot_speed = 11.0
			s.shot_cd = 2.6
			s.shot_rec = 0.8
			s.muzzle = Vector3(0.37, 0.76, 0.34)
			s.melee = &"swing"
			s.m_reach = 1.9
			s.m_wind = 0.6
			s.m_hit = 0.14
			s.m_act = 0.38
			s.m_rec = 0.85
			s.m_dmg = 8.0
			s.poise = 22.0
		PUNCH:
			s.name = "TICKET PUNCH"
			s.hp = 30.0
			s.r = 0.36
			s.h = 1.45
			s.run = 1.7
			s.turn = 5.0
			s.near = 6.5
			s.back = 4.5
			s.shot_min = 2.5
			s.shot_max = 16.0
			s.shot_wind = 0.95
			s.shot_n = 3
			s.shot_gap = 0.17
			s.shot_dmg = 3.0
			s.shot_speed = 12.5
			s.shot_spread = 0.05
			s.shot_cd = 3.4
			s.shot_rec = 1.0
			s.muzzle = Vector3(0.29, 0.745, 0.35)
			s.melee = &"stamp"
			s.m_reach = 1.6
			s.m_wind = 0.5
			s.m_hit = 0.12
			s.m_act = 0.32
			s.m_rec = 0.8
			s.m_dmg = 6.0
			s.poise = 14.0
		_:
			s.name = "BUMPER"
			s.hp = 60.0
			s.r = 0.45
			s.h = 1.3
			s.run = 2.1
			s.turn = 4.0
			s.near = 4.5
			s.shot_min = 4.0
			s.shot_max = 13.0
			s.shot_wind = 0.6
			s.shot_dmg = 3.0
			s.shot_speed = 10.0
			s.shot_cd = 3.8
			s.shot_rec = 0.8
			s.muzzle = Vector3(0.385, 0.69, 0.31)
			s.melee = &"shove"
			s.m_reach = 1.7
			s.m_wind = 0.45
			s.m_hit = 0.1
			s.m_act = 0.3
			s.m_rec = 0.8
			s.m_dmg = 6.0
			s.poise = 30.0
	return s


var worker_bot := true          # (RobotAudio: small robots, higher voices)
var kind_id := JACK
var spec: Spec
var working := false
var work_mode := &""            # carry / punch / push ("" = none)
var work_a := Vector2.ZERO
var work_b := Vector2.ZERO
var work_leg := 1               # walking to b (1) or back to a (0)
var work_phase := &"walk"       # walk / set (the Pallet Jack's put-down-and-lift) / turn
var work_t := 0.0               # time in the phase; the stamp and shove loops run on it
var work_yaw := NAN             # the Ticket Punch faces its desk: the yaw it was spawned with (taken on its first tick: Game.spawn_enemy sets the yaw after the constructor)
var desk_y := DESK_Y
var carrying := false           # the Pallet Jack has its crate in the claw
var dropped := false            # it let go of the crate when it woke (the view drops it where it was)
var startle := 0.0              # this one's share of the startle (a group woken on one frame does not move as one)
var burst_left := 0
var burst_t := 0.0
var shots := 0                  # bolts fired so far (the view kicks the gun arm on each)
var charge_cd := 1.5
var ch_d := 0.0
var ch_hit := false
var ch_missed := false
var _work_spec: Dictionary = {}


func _init(w: World, p_id: int, p_x: float, p_z: float, p_y: float, o: Dictionary = {}) -> void:
	var sp: Dictionary = o.get("spawn", {})
	match String(sp.get("kind", "worker_jack")):
		"worker_punch":
			kind_id = PUNCH
		"worker_bumper":
			kind_id = BUMPER
		_:
			kind_id = JACK
	spec = spec_of(kind_id)
	ai = AiTable.new()
	ai.hp = spec.hp
	ai.r = spec.r
	ai.h = spec.h
	ai.step = 0.35
	ai.walk = WORK_WALK
	ai.run = spec.run
	ai.accel = 8.0
	ai.alert_delay = STARTLE
	ai.reach = spec.m_reach
	ai.flinch = 0.25
	ai.flinch_cd = 0.25
	ai.stagger = STAGGER
	ai.stagger_immune = IMMUNE
	ai.poise_max = spec.poise
	ai.poise_regen = 12.0
	super._init(w, p_id, p_x, p_z, p_y, o)
	name = spec.name
	mute = true
	r = spec.r
	h = spec.h
	max = spec.hp
	hp = spec.hp
	voice = 1.25 + randf() * 0.2
	var wk: Variant = sp.get("work")
	_work_spec = wk if wk is Dictionary else {}
	_start_work()


## Back to its job (spawn, and a respawn), or straight into the fight if it has none.
func _start_work() -> void:
	dropped = false
	carrying = false
	work_t = 0.0
	work_phase = &"walk"
	work_leg = 1
	work_mode = StringName(String(_work_spec.get("mode", "")))
	working = work_mode != &""
	if not working:
		state = &"pursue"
		return
	desk_y = float(_work_spec.get("desk_y", DESK_Y))
	var a: Array = _work_spec.get("a", [hx, hz])
	var b: Array = _work_spec.get("b", a)
	work_a = Vector2(float(a[0]), float(a[1]))
	work_b = Vector2(float(b[0]), float(b[1]))
	carrying = work_mode == &"carry" and kind_id == JACK
	if work_mode == &"punch":
		work_t = randf() * 1.6      # (desks of them do not all stamp together)
	state = &"idle"


func reset(first: bool) -> void:
	super.reset(first)
	charge_cd = 1.5
	burst_left = 0
	if not first:
		_start_work()


## The alarm (or anything else that sets it off): it stops work, startles and fights.
func wake() -> void:
	if dead or not working:
		return
	working = false
	if carrying:
		carrying = false
		dropped = true
	slot = &""
	startle = randf() * 0.3
	shot_cd = 0.4 + randf() * 1.2
	if E != null:
		set_(&"alert")
	else:
		state = &"alert"
		state_t = 0.0


func hurt(amount: float, from: Variant, kb: float, pt: Variant, kill: bool) -> void:
	if working:
		wake()
	super.hurt(amount, from, kb * 1.3, pt, kill)      # (light: a hit shoves it further than a full-size robot)


func on_ally(src: Robot, pos: Player) -> void:
	if working:
		if U.hyp(src.x - x, src.z - z) < WAKE_ALLY and absf(src.y - y) < 3.0:
			wake()
		return
	super.on_ally(src, pos)


func _free(px: float, pz: float) -> bool:
	return not world.blocked(px, pz, y, ai.h, ai.r, ai.step)


# ---------------------------------------------------------------- the frame
func update(dt: float, en: Enemies, P: Player) -> void:
	E = en
	t += dt
	state_t += dt
	work_t += dt
	flash = maxf(0.0, flash - dt * 6.0)
	wob = maxf(0.0, wob - dt * 2.5)
	flinch_t = maxf(0.0, flinch_t - dt)
	flinch_cd = maxf(0.0, flinch_cd - dt)
	immune_t = maxf(0.0, immune_t - dt)
	bcast_cd = maxf(0.0, bcast_cd - dt)
	ally_cd = maxf(0.0, ally_cd - dt)
	shot_cd = maxf(0.0, shot_cd - dt)
	charge_cd = maxf(0.0, charge_cd - dt)
	poise = maxf(0.0, poise - ai.poise_regen * dt)
	if dead:
		dead_t += dt
		respawn_t -= dt
		slot = &""
		vx = 0.0
		vz = 0.0
		_go(dt, 0.0, 0.0, true)
		if respawn_t <= 0.0 and not no_respawn and U.hyp(P.x - hx, P.z - hz) > 8.0:
			_respawn()
		return
	if Config.ai_freeze != 0 or dev_passive:
		_go(dt, 0.0, 0.0, true)
		return
	if working:
		_work(dt, P)
		return
	if P.dead:      # it stands down where it is (not frozen mid-swing)
		slot = &""
		if state != &"pursue":
			set_(&"pursue")
		_go(dt, 0.0, 0.0, true)
		return
	var dx := P.x - x
	var dz := P.z - z
	var d := sqrt(dx * dx + dz * dz)
	_know(P.x, P.z)
	seen_t = 0.0
	match state:
		&"alert":
			_go(dt, 0.0, 0.0, true)
			if state_t > 0.22 + startle:
				_face(dt, atan2(dx, dz), spec.turn)
			if state_t >= STARTLE + startle:
				set_(&"pursue")
		&"stagger":
			_go(dt, 0.0, 0.0, true)
			if state_t >= STAGGER:
				hit_heavy = false
				immune_t = IMMUNE
				slot = &""
				set_(&"pursue")
		&"windup":
			_windup(dt, P, dx, dz, d)
		&"attack":
			_strike(dt, P, dx, dz, d)
		&"recover":
			_go(dt, 0.0, 0.0, true)
			var rec := spec.shot_rec if atk == &"shot" else (spec.m_rec if atk != &"charge" else (CH_REC_MISS if ch_missed else CH_REC_HIT))
			a_u = minf(1.0, state_t / rec)
			if atk != &"charge" or state_t > 0.35:
				_face(dt, atan2(dx, dz), spec.turn * 0.5)
			if state_t >= rec:
				slot = &""
				set_(&"pursue")
		_:
			_fight(dt, P, dx, dz, d)
	last_x = x
	last_z = z


# ---------------------------------------------------------------- at work
func _work(dt: float, P: Player) -> void:
	if is_nan(work_yaw):
		work_yaw = yaw
	if _notice(dt, P):
		wake()
		return
	match work_mode:
		&"carry", &"push":
			_shuttle(dt)
		_:
			_go(dt, 0.0, 0.0, true)
			_face(dt, work_yaw, 4.0)


## Back and forth between a and b: walk, (the Pallet Jack sets its crate down and lifts it again), turn, walk.
func _shuttle(dt: float) -> void:
	var to := work_b if work_leg == 1 else work_a
	match work_phase:
		&"walk":
			var d := U.hyp(to.x - x, to.y - z)
			if d < 0.35 or stuck_n >= 3 or work_a.distance_to(work_b) < 0.3:
				stuck_n = 0
				work_t = 0.0
				work_phase = &"set" if work_mode == &"carry" else &"turn"
				_go(dt, 0.0, 0.0, true)
				return
			var speed := WORK_WALK
			if work_mode == &"push":      # the shove rhythm: a lunge, then a slow follow-through
				var u := fmod(work_t, PUSH_T) / PUSH_T
				speed = WORK_WALK * (0.45 + 1.4 * AnimKit.pulse(u, 0.14, 0.12))
			var head := atan2(to.x - x, to.y - z)      # (straight down its run: the level lays the run clear, and a blocked one is caught by the stuck count above)
			_go(dt, head, speed, false)
			_face(dt, head, 3.5)
		&"set":
			_go(dt, 0.0, 0.0, true)
			if work_t >= SET_T:
				work_t = 0.0
				work_phase = &"turn"
		_:      # turn: round to face the other end
			_go(dt, 0.0, 0.0, true)
			var nxt := work_a if work_leg == 1 else work_b
			var ang := atan2(nxt.x - x, nxt.y - z)
			_face(dt, ang, 3.0)
			if work_t >= TURN_T or (work_t > 0.5 and absf(U.wrap_angle(ang - yaw)) < 0.08):
				work_leg = 1 - work_leg
				work_t = 0.0
				work_phase = &"walk"


## Does it see you? In front of it within NOTICE, or within FEEL from any side, and a clear line from its eye to you.
func _notice(dt: float, P: Player) -> bool:
	if P.dead or absf(P.y - y) > 1.8:
		return false
	var dx := P.x - x
	var dz := P.z - z
	var d := sqrt(dx * dx + dz * dz)
	if d > NOTICE:
		return false
	if d > FEEL and absf(U.wrap_angle(atan2(dx, dz) - yaw)) > NOTICE_ARC:
		return false
	return _sees(dt, P)


## A line of sight from its eye to your chest, asked at most every 0.15 s.
func _sees(dt: float, P: Player) -> bool:
	vis_t -= dt
	if vis_t > 0.0:
		return sees
	vis_t = 0.15 + randf() * 0.05
	var oy := y + spec.h - 0.2
	var dx := P.x - x
	var dy := P.y + 1.0 - oy
	var dz := P.z - z
	var L := sqrt(dx * dx + dy * dy + dz * dz)
	if L < 0.01:
		sees = true
		return true
	sees = world.ray_clear(x, oy, z, dx / L, dy / L, dz / L, L, 0.04) >= L - 0.5
	return sees


# ---------------------------------------------------------------- the fight
func _fight(dt: float, P: Player, dx: float, dz: float, d: float) -> void:
	if state != &"pursue":
		set_(&"pursue")
	var same := absf(P.y - y) < 1.6
	var err := _face_err(P.x, P.z)
	var saw := _sees(dt, P)
	if same and d < spec.m_reach and err < 0.6 and E.slot_free(&"melee", self):
		_begin_w(spec.melee)
		return
	if kind_id == BUMPER and saw and same and charge_cd <= 0.0 and d > CH_MIN and d < CH_MAX and err < 0.3 and _lane_clear(dx, dz, d) and E.slot_free(&"melee", self):
		_begin_w(&"charge")
		return
	if saw and shot_cd <= 0.0 and d > spec.shot_min and d < spec.shot_max and err < 0.4 and E.slot_free(&"shot", self):
		_begin_w(&"shot")
		return
	var ang := _steer(P.x, P.z)
	var speed := spec.run
	var still := false
	if spec.back > 0.0 and d < spec.back:           # too close: it backs away, still watching you
		ang = _steer(x - dx, z - dz)
		speed = spec.run * 0.85
	elif d < spec.near:
		if spec.back > 0.0:                         # in its band: it sidles round you
			var a := atan2(x - P.x, z - P.z) + orbit * 0.6
			ang = _steer(P.x + sin(a) * d, P.z + cos(a) * d)
			speed = spec.run * 0.45
		else:
			still = true
	_go(dt, ang, speed, still)
	_face(dt, atan2(dx, dz), spec.turn)


func _lane_clear(dx: float, dz: float, d: float) -> bool:
	if d < 0.01:
		return true
	return world.ray_clear(x, y + 0.5, z, dx / d, 0.0, dz / d, d, 0.04) >= d - 0.3


func _begin_w(kind: StringName) -> void:
	atk = kind
	hit_done = false
	shot_done = false
	slot = &"shot" if kind == &"shot" else &"melee"
	a_u = 0.0
	set_(&"windup")
	if kind == &"shot":
		shot_cd = spec.shot_cd + randf() * 1.0
		burst_left = spec.shot_n
		burst_t = 0.0
	elif kind == &"charge":
		ch_d = 0.0
		ch_hit = false
		ch_missed = false
	E.push({"t": "robot_atk", "id": id, "kind": "slam" if kind == &"charge" else String(kind), "ph": "windup", "x": x, "y": y, "z": z})


func _wind_of(kind: StringName) -> float:
	if kind == &"shot":
		return spec.shot_wind
	if kind == &"charge":
		return CH_WIND
	return spec.m_wind


func _windup(dt: float, _P: Player, dx: float, dz: float, _d: float) -> void:
	_go(dt, 0.0, 0.0, true)
	var u := minf(1.0, state_t / _wind_of(atk))
	a_u = u
	if u < 0.75:      # it tracks you, then locks: the telegraphed attack can be dodged
		_face(dt, atan2(dx, dz), spec.turn * (0.7 if atk == &"charge" else 1.0))
	if u >= 1.0:
		set_(&"attack")
		E.push({"t": "robot_atk", "id": id, "kind": "melee" if atk != &"shot" else "shot", "ph": "go", "x": x, "y": y, "z": z})


func _strike(dt: float, P: Player, dx: float, dz: float, d: float) -> void:
	if atk == &"shot":
		_go(dt, 0.0, 0.0, true)
		burst_t -= dt
		while burst_left > 0 and burst_t <= 0.0:
			_fire_slug(P)
			burst_left -= 1
			burst_t += spec.shot_gap
		if burst_left <= 0 and state_t >= 0.15:
			set_(&"recover")
		return
	if atk == &"charge":
		_charge(dt, P)
		return
	# a melee blow (claw swing, stamp, buffer shove): a short lunge, the hit once at m_hit
	_go(dt, yaw, 2.6 if state_t < 0.15 else 0.0, state_t >= 0.15)
	if not hit_done and state_t >= spec.m_hit:
		hit_done = true
		var s := sin(yaw)
		var c := cos(yaw)
		var reach := spec.m_reach + Config.radius
		var fc := absf(U.wrap_angle(atan2(dx, dz) - yaw))
		var ok := not P.dead and d <= reach and fc < 0.9 and absf(P.y - y) < 1.4
		if ok and d > 0.05:
			var L := maxf(0.01, d - 0.2)
			ok = world.ray_clear(x, y + 0.8, z, dx / d, 0.0, dz / d, L, 0.05) >= L - 0.05
		E.push({"t": "robot_atk", "id": id, "kind": "melee", "ph": "hit" if ok else "miss", "x": x + s * 0.9, "y": y + 0.8, "z": z + c * 0.9})
		if ok:
			E.c.hurt_player(P, spec.m_dmg, x, z, "melee")
	if state_t >= spec.m_act:
		set_(&"recover")


## Bumper: a straight run along where it faced when the wind-up locked; walls and ledges stop it; it hits you once and shoves you away.
func _charge(dt: float, P: Player) -> void:
	var s := sin(yaw)
	var c := cos(yaw)
	var step := CH_SPEED * dt
	var nx := x + s * step
	var nz := z + c * step
	var ground := world.ground_height(nx + s * 0.5, nz + c * 0.5, ai.r * 0.6, y + 0.5)
	var stop := ch_d >= CH_DIST or not _free(nx, nz) or ground < y - 0.6
	if not stop:
		x = nx
		z = nz
		ch_d += step
		vx = s * CH_SPEED
		vz = c * CH_SPEED
		lvz = CH_SPEED
		lvx = 0.0
		if ground > -INF:
			y = ground
	if not ch_hit and not P.dead and U.hyp(P.x - x, P.z - z) < ai.r + Config.radius + 0.3 and absf(P.y - y) < 1.4:
		ch_hit = true
		stop = true
		if E.c.hurt_player(P, CH_DMG, x, z, "melee"):
			P.ix += s * CH_PUSH
			P.iz += c * CH_PUSH
			P.vy = maxf(P.vy, 4.0)
			P.grounded = false
			P.mode = &"normal"
			P.ledge = null
		E.push({"t": "robot_atk", "id": id, "kind": "melee", "ph": "hit", "x": x + s * 0.7, "y": y + 0.7, "z": z + c * 0.7})
	if stop:
		if not ch_hit:
			ch_missed = true
			E.push({"t": "robot_atk", "id": id, "kind": "melee", "ph": "miss", "x": x + s * 0.5, "y": y, "z": z + c * 0.5})
		charge_cd = CH_CD + randf() * 1.0
		vx = 0.0
		vz = 0.0
		lvz = 0.0
		set_(&"recover")


## One slow slug from the gun arm's muzzle at your chest (a burst spreads a little).
func _fire_slug(P: Player) -> void:
	var s := sin(yaw)
	var c := cos(yaw)
	var m := spec.muzzle
	var ox := x + c * m.x + s * m.z
	var oz := z - s * m.x + c * m.z
	var oy := y + m.y
	var ddx := P.x - ox
	var ddy := P.y + 1.0 - oy
	var ddz := P.z - oz
	var L := sqrt(ddx * ddx + ddy * ddy + ddz * ddz)
	if L < 0.01:
		L = 1.0
	var dir := Vector3(ddx / L, ddy / L, ddz / L)
	if spec.shot_spread > 0.0:
		dir = dir.rotated(Vector3.UP, (randf() - 0.5) * 2.0 * spec.shot_spread)
		dir.y += (randf() - 0.5) * spec.shot_spread
		dir = dir.normalized()
	shots += 1
	E.fire(self, ox, oy, oz, dir.x, dir.y, dir.z, {"kind": "slug", "speed": spec.shot_speed, "dmg": spec.shot_dmg, "r": SLUG_R})
