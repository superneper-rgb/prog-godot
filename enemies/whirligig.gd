class_name Whirligig
extends Robot
## THE WHIRLIGIG: the swamp's flyer, a creature like a giant maple key. A fat ribbed seed pod with an amber core and an eye in its belly, under one long veined blade wing; the whole
## thing spins round the pod like a rotor and hunts in the air. Mid-tier: a few hits kill it, the pressure comes from twos and threes of them in a mix with ground fodder.
##   HOVER  it hangs 3-6 m up (each one its own height), spinning lazily, and circles you on a ring of its own; now and then it ducks in closer for a look, then backs off.
##   SPIT   it leans at you, spins up, and spits a burst of 2-3 amber sap globs from the mouth under its eye (straight, slow enough to strafe).
##   DIVE   the tell: it climbs, its spin rises to a whine and it tips its blade over towards you; it locks on where you stand (an amber ring), then dives there blade first.
##          It always ends in the ground (or a trunk): stuck, quivering, low and open, and shots do half again as much. Then it yanks itself free and lifts back up.
##   DEATH  the spin dies and it flutters down like a falling seed, round and round, lands, and its glow goes out.
## Never attacks from off screen (Game.camera, as the grays do), never dives through a wall (the line is checked when it locks on, and the dive stops at the first solid it meets).
## Spawn options (Game.spawn_enemy o): hover (metres up, or [lo, hi]), ring (metres from you, or [lo, hi]), aggro (true: hunts from the moment it appears), leash (metres round where it
## was put; the level's `zone` wins). pt.y is the ground it hovers over. `mv`/`mt` are the attack's own phases; spin_v, lean, dive_dir and the rest are what the view (whirligig_view.gd) poses from.

const HP := 80.0                   # a rifle's 4 rounds, the Jawbreaker's 2 (1 while it is stuck), one close shotgun blast
const R_HIT := 0.75                # the shootable cylinder round the pod (the swept wing reaches 1.4 m: shots at the blur are not all hits)
const H_HIT := 0.9                 # its height; y is its foot, the pod's middle is y + HUB
const HUB := 0.45
const FLY_R := 1.05                # what it keeps clear of walls and trunks
const HOVER := Vector2(3.2, 5.6)
const RING := Vector2(7.0, 10.5)
const SPEED := 4.6
const ACCEL := 3.0
const CLIMB := 3.0                 # m/s up or down to its height
const NOTICE := 24.0
const SIGHT := 40.0
const LEASH := 30.0
const SPIN_IDLE := 6.0             # rad/s (lazy), hunting, spitting, the dive's top: the spin is how it says what it is doing
const SPIN_HUNT := 9.0
const SPIN_SPIT := 15.0
const SPIN_DIVE := 30.0
const PEEK_EVERY := Vector2(5.0, 9.0)
const PEEK_T := 1.6
const PEEK_RING := 4.8
const SPIT_WIND := 0.55
const SPIT_GAP := 0.24
const SPIT_SPEED := 15.0           # 0.6 s over 9 m: a sidestep clears it
const SPIT_DMG := 6.0
const SPIT_R := 0.28
const SPIT_LEAD := 0.3             # of where you will be when it lands
const SPIT_REC := 0.45
const SPIT_CD := Vector2(2.6, 4.2)
const SPIT_RANGE := Vector2(4.0, 24.0)
const MOUTH := 0.38                # the mouth: this far under the pod's middle
const DIVE_WIND := 1.15
const DIVE_LOCK := 0.78            # the aim locks this far into the wind-up (the ring shows from then on)
const DIVE_CLIMB := 2.4
const DIVE_SPEED := 19.0
const DIVE_MAX_T := 1.4
const DIVE_DMG := 16.0
const DIVE_PUSH := 9.0
const DIVE_HIT_R := 1.05           # the blade's reach round the pod that hurts in the dive
const DIVE_RANGE := Vector2(4.5, 15.0)
const DIVE_CD := Vector2(6.0, 9.5)
const BLADE := 0.95                # how far in front of the pod the blade edge is in the dive: it stops this far off what it hits
const STUCK_T := 1.8
const STUCK_MULT := 1.5
const LIFT_T := 0.7
const FALL_V := 1.7                # autorotating: how fast it comes down dead
const FALL_SPIN := 11.0
const CORPSE := 9.0
const DROP_V := 9.5                # DROP (levels/swamp/sw_fights.gd, 2026-11-29): a reinforcement comes down out of the canopy spinning at full whine, this fast, and is hunting when it levels off                # the corpse lies this long, then sinks (the view)
const SCREEN_MARGIN := 0.12

var whirligig := true              # (audio/creature_audio.gd: it voices itself, enemies/whirligig_view.gd)
var plant := true                  # (fx/fx.gd: sap, never sparks and a clang)
var hover := 4.2                   # metres over what it hovers above (the DEV level's move_enemy reads it)
var ring := 8.5
var leash_r := LEASH
var aggro := false
var spin_v := SPIN_IDLE            # rad/s: the view turns the rotor at this
var vy := 0.0
var gy := 0.0                      # the floor under it
var mv := &""                      # recover's phase: "" / stuck / lift
var mt := 0.0
var orbit_t := 0.0
var peek_t := 0.0
var peek_on := 0.0
var spit_cd := 0.0
var dive_cd := 0.0
var spit_left := 0
var spit_t := 0.0
var spat := 0                      # globs spat this frame (the view kicks the pod)
var lock_on := false               # the dive's aim is locked: the ring
var lock_pt := Vector3.ZERO
var dive_dir := Vector3.FORWARD
var dive_hit := false
var climb_from := 0.0
var stuck_nrm := Vector3.UP
var stuck_dir := Vector3.DOWN    # the way the blade went in (steeper than the dive into a floor: it bites in and stands up out of it)
var lean := Vector2.ZERO           # world x / z the view tips the rotor towards (0..1 each way)
var landed := false
var fall_c := Vector2.ZERO         # the death spiral's middle, and where round it the body is
var fall_a := 0.0
var _home_x := 0.0
var _home_z := 0.0
var _ph := 0.0


func _init(w: World, p_id: int, p_x: float, p_z: float, p_y: float, o: Dictionary = {}) -> void:
	ai = AiTable.new()
	ai.r = R_HIT
	ai.h = H_HIT
	ai.walk = SPEED * 0.5
	ai.run = SPEED
	ai.accel = ACCEL
	ai.alert_delay = 0.5
	ai.flinch = 0.1
	ai.flinch_cd = 0.3
	ai.stagger = 0.6
	ai.stagger_immune = 2.0
	ai.poise_max = 60.0
	ai.poise_regen = 40.0
	var sp: Dictionary = o.get("spawn", {})
	hover = _pick(sp.get("hover"), HOVER)
	ring = _pick(sp.get("ring"), RING)
	aggro = bool(sp.get("aggro", false))
	leash_r = float(sp.get("leash", LEASH))
	_ph = randf() * TAU
	super._init(w, p_id, p_x, p_z, p_y, o)
	name = "WHIRLIGIG"
	ledge_safe = false
	bark_set = {}
	speech = false
	mute = true
	r = R_HIT
	h = H_HIT
	max = HP
	hp = HP
	_home_x = p_x
	_home_z = p_z


## a spawn option: one number, or [lo, hi] to roll between; else the default range
static func _pick(v: Variant, dflt: Vector2) -> float:
	if v is float or v is int:
		return float(v)
	if v is Array and (v as Array).size() == 2:
		return randf_range(float(v[0]), float(v[1]))
	return randf_range(dflt.x, dflt.y)


func reset(first: bool) -> void:
	super.reset(first)
	gy = hy
	y = hy + hover * 0.7 - HUB            # it starts a little low and lifts to its height
	vy = 0.0
	spin_v = SPIN_IDLE
	mv = &""
	mt = 0.0
	orbit_t = randf_range(2.0, 4.5)
	peek_t = randf_range(PEEK_EVERY.x, PEEK_EVERY.y)
	peek_on = 0.0
	spit_cd = randf_range(1.0, 2.5)
	dive_cd = randf_range(3.5, 6.0)
	spit_left = 0
	spat = 0
	lock_on = false
	dive_hit = false
	lean = Vector2.ZERO
	landed = false
	shot_cd = 1e9
	bx = x
	bz = z


## the pod's middle (the hub the rotor turns round)
func hub_y() -> float:
	return y + HUB


func hub() -> Vector3:
	return Vector3(x, y + HUB, z)


## the mouth under the eye, where the sap comes from
func mouth() -> Vector3:
	return Vector3(x, y + HUB - MOUTH, z)


# ---------------------------------------------------------------- moving

## the air round the pod is clear of walls and trunks
func _free(px: float, pz: float) -> bool:
	return not world.blocked(px, pz, y + HUB - 0.55, 1.15, FLY_R, 0.0)


## its own height: `base` + hover (never closer than 1.6 m to the floor under it, never into a ceiling)
func _alt(dt: float, want_hub: float, rate: float = CLIMB) -> void:
	var g := world.ground_height(x, z, 0.4, y + HUB + 0.3)
	if g > -INF:
		gy = g
	var want := maxf(want_hub, gy + 1.6) - HUB
	vy += (clampf((want - y) * 2.0, -rate, rate) - vy) * minf(1.0, 5.0 * dt)
	var ny := y + vy * dt
	if vy > 0.0 and world.blocked(x, z, ny + HUB - 0.3, 0.9, FLY_R * 0.6, 0.0):
		vy = 0.0
	else:
		y = maxf(gy + 0.35 - HUB, ny)      # (this low only coming out of the ground after a dive: it climbs from there)


## velocity smoothing towards (ang, speed), knockback sliding through the air, axis-separated collision
func _fly(dt: float, ang: float, speed: float, still: bool, k_acc: float = ACCEL) -> void:
	if not _free(x, z):
		_unwedge()
	var k := minf(1.0, k_acc * dt)
	vx += ((0.0 if still else sin(ang) * speed) - vx) * k
	vz += ((0.0 if still else cos(ang) * speed) - vz) * k
	var kd := exp(-3.5 * dt)
	kvx *= kd
	kvz *= kd
	var mx := (vx + kvx) * dt
	var mz := (vz + kvz) * dt
	if _free(x + mx, z):
		x += mx
	else:
		vx *= -0.3
		kvx *= -0.3
		orbit = -orbit
	if _free(x, z + mz):
		z += mz
	else:
		vz *= -0.3
		kvz *= -0.3
		orbit = -orbit
	var c := cos(yaw)
	var s := sin(yaw)
	lvz = (vx + kvx) * s + (vz + kvz) * c
	lvx = (vx + kvx) * c - (vz + kvz) * s


## 360 degree sense: range and a clear line from the pod to his chest
func _look(dt: float, P: Player, _wide: bool) -> bool:
	vis_t -= dt
	if vis_t > 0.0:
		return sees
	vis_t = 0.14 + randf() * 0.06
	var o := hub()
	var dx := P.x - o.x
	var dy := P.y + (0.8 if P.crouching else 1.15) - o.y
	var dz := P.z - o.z
	var L := sqrt(dx * dx + dy * dy + dz * dz)
	var ok := not P.dead and L <= SIGHT
	if ok and L > 0.01:
		ok = world.ray_clear(o.x, o.y, o.z, dx / L, dy / L, dz / L, L, 0.04) >= L - 0.5
	sees = ok
	return ok


## inside the game camera's view (with a margin): it never opens fire or dives from off screen
func on_screen(p: Vector3) -> bool:
	var cam := Game.camera
	if cam == null:
		return true
	var v := p - cam.global_position
	if v.length() < 3.0:
		return true
	var vp := cam.get_viewport().get_visible_rect().size
	var half_h := deg_to_rad(cam.fov) * 0.5
	var half_w := atan(tan(half_h) * (vp.x / maxf(vp.y, 1.0)))
	var lv := cam.global_transform.basis.inverse() * v      # camera space: -Z forward
	if lv.z >= 0.0:
		return false
	return absf(atan2(lv.x, -lv.z)) < half_w - SCREEN_MARGIN and absf(atan2(lv.y, -lv.z)) < half_h - SCREEN_MARGIN * 0.5


## the leash: the level's zone, or `leash_r` round where it was put
func _leash() -> Vector3:
	if zone != null:
		return Vector3(float(zone["x"]), float(zone["z"]), maxf(4.0, float(zone["leash"]) - 1.0))
	return Vector3(_home_x, _home_z, leash_r)


func _in_leash(px: float, pz: float) -> Vector2:
	var L := _leash()
	var d := U.hyp(px - L.x, pz - L.y)
	if d <= L.z or no_leash:
		return Vector2(px, pz)
	return Vector2(L.x + (px - L.x) / d * L.z, L.y + (pz - L.y) / d * L.z)


## the others of its kind: keep a disc's width apart
func _apart() -> Vector2:
	var p := Vector2.ZERO
	if E == null:
		return p
	for o in E.robots:
		if o == self or o.dead or not (o is Whirligig) or absf(o.y - y) > 2.5:
			continue
		var dx := x - o.x
		var dz := z - o.z
		var d := sqrt(dx * dx + dz * dz)
		if d < 3.6:
			var wgt := (3.6 - d) / 3.6
			if d < 0.05:
				dx = sin(num * 2.39996)
				dz = cos(num * 2.39996)
				d = 1.0
			p += Vector2(dx / d, dz / d) * wgt
	return p


## is another of its kind diving (or about to)? Only one dive at a time.
func _diving_other() -> bool:
	if E == null:
		return false
	for o in E.robots:
		if o != self and not o.dead and o is Whirligig and o.atk == &"charge" and (o.state == &"windup" or o.state == &"attack") and U.hyp(o.x - x, o.z - z) < 30.0:
			return true
	return false


# ---------------------------------------------------------------- hits

func hurt(amount: float, from: Variant, kb: float, pt: Variant, kill: bool) -> void:
	if mv == &"stuck" and not kill:      # stuck in the ground with its core open: half again
		var extra := amount * (STUCK_MULT - 1.0)
		hp -= extra
		amount += extra
		if hp <= 0.0:
			kill = true
			dead = true
	if mv == &"stuck":
		immune_t = maxf(immune_t, 0.2)      # (no stagger out of the ground)
	super.hurt(amount, from, kb, pt, kill)
	if mv == &"stuck":
		kvx = 0.0
		kvz = 0.0


func _die() -> void:
	super._die()
	respawn_t = 1e9
	corpse_t = CORPSE + 3.0
	landed = false
	lock_on = false
	mv = &""
	vy = minf(vy, 0.0)
	fall_c = Vector2(x, z)
	fall_a = randf() * TAU
	spin_v = maxf(spin_v, FALL_SPIN * 0.6)


# ---------------------------------------------------------------- the frame

var dropping := false              # DROP: on its way down out of the canopy


func update(dt: float, en: Enemies, P: Player) -> void:
	E = en
	state_t += dt
	mt += dt
	t += dt
	flash = maxf(0.0, flash - dt * 5.0)
	wob = maxf(0.0, wob - dt * 2.5)
	flinch_t = maxf(0.0, flinch_t - dt)
	flinch_cd = maxf(0.0, flinch_cd - dt)
	immune_t = maxf(0.0, immune_t - dt)
	bcast_cd = maxf(0.0, bcast_cd - dt)
	ally_cd = maxf(0.0, ally_cd - dt)
	bark_cd = maxf(0.0, bark_cd - dt)
	spit_cd = maxf(0.0, spit_cd - dt)
	dive_cd = maxf(0.0, dive_cd - dt)
	poise = maxf(0.0, poise - ai.poise_regen * dt)
	shot_cd = 1e9
	spat = 0
	if state != &"windup" and state != &"attack":      # (a stagger out of the wind-up drops the dive's aim)
		lock_on = false
	if state == &"dead":
		_dead_step(dt)
		bx = x
		bz = z
		return
	if dropping and state != &"dead":
		spin_v = AnimKit.damp(spin_v, SPIN_DIVE, 4.0, dt)
		_fly(dt, 0.0, 0.0, true)
		var want := maxf(gy, P.y) + hover
		_alt(dt, want, DROP_V)
		_face(dt, atan2(P.x - x, P.z - z), 3.0)
		bx = x
		bz = z
		if y + HUB < want + 1.2:
			dropping = false
			aggro = true
		return
	if Config.ai_freeze != 0 or dev_passive:
		spin_v = AnimKit.damp(spin_v, SPIN_IDLE, 3.0, dt)
		_fly(dt, 0.0, 0.0, true)
		_alt(dt, hy + hover)
		bx = x
		bz = z
		return
	var dx := P.x - x
	var dz := P.z - z
	var dist := sqrt(dx * dx + dz * dz)
	var hostile_now := state != &"idle" and state != &"return"
	if P.dead and hostile_now and state != &"search" and state != &"stagger":
		slot = &""
		lock_on = false
		mv = &""
		set_(&"search")
	if aggro and not P.dead and (state == &"idle" or state == &"return"):      # it came for a fight
		_know(P.x, P.z)
		seen_t = 0.0
		alert_why = "spawn"
		set_(&"alert")
	var need_look := hostile_now and state != &"stagger"
	var saw := need_look and not P.dead and _look(dt, P, true)
	if not need_look:
		sees = false
	if saw:
		_know(P.x, P.z)
		seen_t = 0.0
	else:
		seen_t += dt
	var face := atan2(dx, dz)
	match state:
		&"idle":
			spin_v = AnimKit.damp(spin_v, SPIN_IDLE, 2.0, dt)
			lean = lean.lerp(Vector2.ZERO, minf(1.0, dt * 2.0))
			if dist < maxf(Config.ai_notice_range, NOTICE) and not P.dead and _look(dt, P, true):
				alert_why = "sight"
				_know(P.x, P.z)
				set_(&"alert")
			else:      # a lazy drift round where it was put
				var a := t * 0.35 + _ph
				var tx := hx + sin(a) * 1.4
				var tz := hz + cos(a) * 1.4
				_fly(dt, atan2(tx - x, tz - z), minf(1.2, U.hyp(tx - x, tz - z) * 1.5), false)
				_face(dt, yaw + 0.3, 0.8)
			_alt(dt, hy + hover + sin(t * 1.3 + _ph) * 0.2)
		&"alert":      # it perks up: a hop, a lean at you, the spin quickens
			spin_v = AnimKit.damp(spin_v, SPIN_HUNT + 3.0, 6.0, dt)
			_fly(dt, 0.0, 0.0, true)
			_face(dt, face, 8.0)
			lean = lean.lerp(Vector2(dx, dz).normalized() * 0.5 if dist > 0.1 else Vector2.ZERO, minf(1.0, dt * 6.0))
			_alt(dt, maxf(gy, P.y) + hover + 0.7, 5.0)
			if state_t >= ai.alert_delay:
				set_(&"pursue")
		&"pursue":
			_hunt(dt, P, dx, dz, dist, saw)
		&"windup":
			if atk == &"charge":
				_dive_wind(dt, P, dx, dz, dist)
			else:
				_spit_wind(dt, P, dx, dz, dist)
		&"attack":
			if atk == &"charge":
				_dive(dt, P)
			else:
				_spit_burst(dt, P, dx, dz, dist)
		&"recover":
			_recover(dt, P, dx, dz, dist)
		&"stagger":      # a heavy hit knocks it tumbling: it sags and its spin stalls, then it rights itself
			spin_v = AnimKit.damp(spin_v, 3.0, 8.0, dt)
			_fly(dt, 0.0, 0.0, true, 1.0)
			_alt(dt, hub_y() - 0.6, 2.0)
			if state_t >= ai.stagger:
				hit_heavy = false
				immune_t = ai.stagger_immune
				set_(&"pursue" if known != null else &"search")
		&"search":
			spin_v = AnimKit.damp(spin_v, SPIN_HUNT, 2.0, dt)
			if saw and not P.dead:
				set_(&"pursue")
			else:
				var k := known
				if k != null and U.hyp(k.x - x, k.z - z) > 2.0 and state_t < 4.0:
					var at := _in_leash(k.x, k.z)
					_fly(dt, _steer(at.x, at.y), SPEED * 0.6, false)
					_face(dt, atan2(vx, vz), 4.0)
				else:
					_fly(dt, 0.0, 0.0, true)
					_face(dt, yaw + sin(state_t * 1.4) * 0.9, 3.0)
				if state_t >= Config.ai_search_time:
					known = null
					set_(&"return")
			_alt(dt, maxf(gy, P.y if not P.dead else gy) + hover)
		&"return":
			spin_v = AnimKit.damp(spin_v, SPIN_IDLE, 2.0, dt)
			var d := U.hyp(hx - x, hz - z)
			if d < 1.0:
				_fly(dt, 0.0, 0.0, true)
				set_(&"idle")
			else:
				_fly(dt, _steer(hx, hz), SPEED * 0.6, false)
				_face(dt, atan2(vx, vz), 4.0)
			_alt(dt, hy + hover)
	bx = x
	bz = z


## circling on its ring, choosing its moment
func _hunt(dt: float, P: Player, dx: float, dz: float, dist: float, saw: bool) -> void:
	if known == null:
		set_(&"search")
		return
	if not saw and seen_t > Config.ai_lose_time + 3.0:
		set_(&"search")
		scan_t = 0.0
		return
	var L := _leash()
	if not no_leash and U.hyp(P.x - L.x, P.z - L.y) > L.z + 18.0:      # he has left its ground far behind
		known = null
		set_(&"return")
		return
	spin_v = AnimKit.damp(spin_v, SPIN_HUNT, 3.0, dt)
	if saw and not P.dead and on_screen(hub()):
		if dive_cd <= 0.0 and dist >= DIVE_RANGE.x and dist <= DIVE_RANGE.y and P.y < hub_y() + 1.0 and not _diving_other() and CreatureGameplay.can_attack(self, &"charge"):
			_begin(&"charge", dist)
			return
		if spit_cd <= 0.0 and dist >= SPIT_RANGE.x and dist <= SPIT_RANGE.y and randf() < dt * 3.0 and CreatureGameplay.can_attack(self, &"shot"):
			_begin(&"shot", dist)
			return
	# the ring: it circles, flips its way round now and then, and every so often ducks in close for a look
	orbit_t -= dt
	if orbit_t <= 0.0:
		orbit = -orbit
		orbit_t = randf_range(2.5, 5.0)
	peek_t -= dt
	if peek_t <= 0.0:
		peek_t = randf_range(PEEK_EVERY.x, PEEK_EVERY.y)
		peek_on = PEEK_T
	peek_on = maxf(0.0, peek_on - dt)
	var kx := known.x
	var kz := known.z
	var rr := ring + 1.2 * sin(t * 0.37 + _ph)
	if peek_on > 0.0:
		rr = lerpf(rr, PEEK_RING, AnimKit.smooth(minf(1.0, (PEEK_T - peek_on) / 0.5)) * AnimKit.smooth(minf(1.0, peek_on / 0.5)))
	var a := atan2(x - kx, z - kz) + orbit * 0.55
	var to := _in_leash(kx + sin(a) * rr, kz + cos(a) * rr) + _apart() * 2.5
	var td := U.hyp(to.x - x, to.y - z)
	_fly(dt, _steer(to.x, to.y), minf(SPEED, td * 1.6 + 0.8), false)
	_face(dt, atan2(dx, dz) if saw else atan2(vx, vz), 5.0)
	var vl := Vector2(vx, vz) / SPEED
	lean = lean.lerp(vl * 0.5 + Vector2(dx, dz) / maxf(dist, 0.1) * 0.3, minf(1.0, dt * 3.0))      # into its moves, and tipped a little at you
	_alt(dt, maxf(gy, P.y) + hover + sin(t * 1.1 + _ph) * 0.25 - (0.8 if peek_on > 0.0 else 0.0))


func _begin(kind: StringName, _dist: float) -> void:
	atk = kind
	shot_done = false
	slot = &""
	a_u = 0.0
	mv = &""
	mt = 0.0
	lock_on = false
	dive_hit = false
	climb_from = hub_y()
	set_(&"windup")
	CreatureGameplay.claim_attack(self)
	E.push({"t": "robot_atk", "id": id, "kind": "slam" if kind == &"charge" else "sauce", "ph": "windup", "x": x, "y": y, "z": z})


# ---------------------------------------------------------------- the spit

func _spit_wind(dt: float, P: Player, dx: float, dz: float, dist: float) -> void:
	var u := minf(1.0, state_t / SPIT_WIND)
	a_u = u
	spin_v = AnimKit.damp(spin_v, SPIN_SPIT, 5.0, dt)
	_fly(dt, atan2(x - P.x, z - P.z) + orbit * PI * 0.5, SPEED * 0.3, false)      # it slows on its ring
	_face(dt, atan2(dx, dz), 8.0)
	lean = lean.lerp((Vector2(dx, dz) / maxf(dist, 0.1)) * (0.35 + 0.45 * u), minf(1.0, dt * 6.0))
	_alt(dt, maxf(gy, P.y) + hover)
	if u >= 1.0:
		spit_left = 2 if randf() < 0.45 else 3
		spit_t = 0.0
		set_(&"attack")
		E.push({"t": "robot_atk", "id": id, "kind": "sauce", "ph": "go", "x": x, "y": y, "z": z})


func _spit_burst(dt: float, P: Player, dx: float, dz: float, dist: float) -> void:
	spin_v = AnimKit.damp(spin_v, SPIN_SPIT, 5.0, dt)
	_fly(dt, 0.0, 0.0, true)
	_face(dt, atan2(dx, dz), 8.0)
	lean = lean.lerp((Vector2(dx, dz) / maxf(dist, 0.1)) * 0.8, minf(1.0, dt * 6.0))
	_alt(dt, maxf(gy, P.y) + hover)
	spit_t -= dt
	if spit_left > 0 and spit_t <= 0.0:
		spit_t = SPIT_GAP
		spit_left -= 1
		_spit(P)
	if spit_left <= 0 and spit_t <= 0.0:
		spit_cd = randf_range(SPIT_CD.x, SPIT_CD.y)
		set_(&"recover")


func _spit(P: Player) -> void:
	var o := mouth()
	var d := Vector3(P.x - o.x, P.y + 1.0 - o.y, P.z - o.z)
	d += Vector3(P.vx, 0.0, P.vz) * (SPIT_LEAD * d.length() / SPIT_SPEED)
	d += Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * d.length() * 0.035
	d = d.normalized()
	spat += 1
	E.fire(self, o.x + d.x * 0.25, o.y + d.y * 0.25, o.z + d.z * 0.25, d.x, d.y, d.z, {"kind": "sap", "speed": SPIT_SPEED, "dmg": SPIT_DMG, "r": SPIT_R})


# ---------------------------------------------------------------- the dive

## the tell: it climbs and backs off a little, spins up (the whine), tips its blade over towards you; the aim locks and the ring shows; then it goes
func _dive_wind(dt: float, P: Player, dx: float, dz: float, dist: float) -> void:
	var u := minf(1.0, state_t / DIVE_WIND)
	a_u = u
	spin_v = lerpf(SPIN_HUNT, SPIN_DIVE, pow(u, 1.4))
	var back := atan2(x - P.x, z - P.z)
	_fly(dt, back, 1.4 * (1.0 - u), u > 0.85)
	_face(dt, atan2(dx, dz), 6.0)
	var top := climb_from + DIVE_CLIMB
	_alt(dt, lerpf(climb_from, top, AnimKit.smooth(u)), 4.5)
	lean = lean.lerp(Vector2(dx, dz) / maxf(dist, 0.1), minf(1.0, dt * 4.0))
	if u >= DIVE_LOCK and not lock_on:
		var g := world.ground_height(P.x, P.z, 0.3, P.y + 0.3)
		lock_pt = Vector3(P.x, g if g > -INF and g > P.y - 1.5 else P.y, P.z)
		var o := hub()
		var aim := lock_pt + Vector3(0.0, 0.5, 0.0) - o
		var L := aim.length()
		var clear := L > 0.5 and world.ray_clear(o.x, o.y, o.z, aim.x / L, aim.y / L, aim.z / L, L, 0.04) >= L - 0.3
		if not clear or not on_screen(o) or P.dead:      # no clean line to where he stands: it gives it up
			dive_cd = 2.0
			atk = &""
			set_(&"recover")
			mv = &""
			mt = 0.0
			return
		lock_on = true
		E.push({"t": "robot_atk", "id": id, "kind": "slam", "ph": "lock", "x": lock_pt.x, "y": lock_pt.y, "z": lock_pt.z})
	if u >= 1.0:
		var o := hub()
		dive_dir = (lock_pt + Vector3(0.0, 0.5, 0.0) - o).normalized()
		dive_hit = false
		vx = 0.0
		vz = 0.0
		kvx = 0.0
		kvz = 0.0
		set_(&"attack")
		E.push({"t": "robot_atk", "id": id, "kind": "slam", "ph": "go", "x": x, "y": y, "z": z})


## down the line, blade first, until it meets the ground or a solid; anything in the way of the blade is hurt (once, and only with a clear line to it)
func _dive(dt: float, P: Player) -> void:
	spin_v = SPIN_DIVE
	lean = Vector2(dive_dir.x, dive_dir.z)
	var sp := lerpf(9.0, DIVE_SPEED, AnimKit.smooth(minf(1.0, state_t / 0.22)))
	var left := sp * dt
	while left > 0.0:
		var st := minf(0.3, left)
		left -= st
		var o := hub()
		var hit := world.ray_hit(o, dive_dir, st + BLADE)
		if not hit.is_empty():
			_blade(P)
			_stick(hit.position, hit.normal)
			return
		x += dive_dir.x * st
		z += dive_dir.z * st
		y += dive_dir.y * st
		_blade(P)
	if state_t >= DIVE_MAX_T or y < -60.0:      # nothing to meet (over a void): it pulls out
		lock_on = false
		dive_cd = randf_range(DIVE_CD.x, DIVE_CD.y)
		set_(&"recover")
		mv = &"lift"
		mt = 0.0


func _blade(P: Player) -> void:
	if dive_hit or P.dead:
		return
	var o := hub()
	var top := P.y + P.h - 0.2
	var cy := clampf(o.y, P.y + 0.3, top)
	var d := Vector3(P.x - o.x, cy - o.y, P.z - o.z)
	if d.length() > DIVE_HIT_R + Config.radius * 0.5:
		return
	var L := d.length()
	if L > 0.05 and world.ray_clear(o.x, o.y, o.z, d.x / L, d.y / L, d.z / L, L, 0.02) < L - 0.05:
		return
	dive_hit = true
	if E.c.hurt_player(P, DIVE_DMG, x, z, "melee"):
		var fl := Vector2(dive_dir.x, dive_dir.z)
		fl = fl.normalized() if fl.length() > 0.05 else Vector2(P.x - x, P.z - z).normalized()
		P.ix += fl.x * DIVE_PUSH
		P.iz += fl.y * DIVE_PUSH
		P.vy = maxf(P.vy, 4.0)
		P.grounded = false
		P.mode = &"normal"
		P.ledge = null
	E.push({"t": "robot_atk", "id": id, "kind": "melee", "ph": "hit", "x": P.x, "y": P.y + 1.0, "z": P.z})


func _stick(at: Vector3, n: Vector3) -> void:
	stuck_nrm = n
	var d := dive_dir
	if n.y > 0.6:      # into a floor: the blade stands at 50 degrees or steeper, the pod up out of the mud
		var hl := Vector2(d.x, d.z).length()
		var hn := Vector2(d.x, d.z) / hl if hl > 0.01 else Vector2(sin(yaw), cos(yaw))
		var pitch := maxf(atan2(-d.y, maxf(hl, 1e-3)), 0.9)
		d = Vector3(hn.x * cos(pitch), -sin(pitch), hn.y * cos(pitch))
	stuck_dir = d
	var o := at - d * BLADE
	if world.point_solid(o.x, o.y, o.z):      # (no room: where the dive itself stopped)
		o = at - dive_dir * BLADE
		stuck_dir = dive_dir
	x = o.x
	z = o.z
	y = o.y - HUB
	lock_on = false
	vx = 0.0
	vz = 0.0
	vy = 0.0
	kvx = 0.0
	kvz = 0.0
	spin_v = 0.0
	set_(&"recover")
	mv = &"stuck"
	mt = 0.0
	dive_cd = randf_range(DIVE_CD.x, DIVE_CD.y)
	E.push({"t": "robot_atk", "id": id, "kind": "slam", "ph": "miss", "x": at.x, "y": at.y, "z": at.z})


func _recover(dt: float, P: Player, dx: float, dz: float, dist: float) -> void:
	match mv:
		&"stuck":      # the window: low, still, open
			spin_v = 0.0
			lean = Vector2(stuck_dir.x, stuck_dir.z)
			immune_t = maxf(immune_t, 0.1)
			if mt >= STUCK_T:
				mv = &"lift"
				mt = 0.0
				vy = 2.5
		&"lift":       # it yanks itself free, backs off the way it came and climbs back to its height
			spin_v = lerpf(2.0, SPIN_HUNT + 3.0, AnimKit.smooth(minf(1.0, mt / LIFT_T)))
			var back := Vector2(stuck_nrm.x - stuck_dir.x, stuck_nrm.z - stuck_dir.z)
			var ang := atan2(back.x, back.y) if back.length() > 0.1 else atan2(x - P.x, z - P.z)
			_fly(dt, ang, 2.5, false, 6.0)
			_face(dt, atan2(dx, dz), 4.0)
			lean = lean.lerp(Vector2.ZERO, minf(1.0, dt * 4.0))
			_alt(dt, maxf(gy, P.y) + hover, 4.0)
			if mt >= LIFT_T:
				mv = &""
				slot = &""
				atk = &""
				set_(&"pursue" if known != null else &"search")
		_:
			var dur := SPIT_REC
			spin_v = AnimKit.damp(spin_v, SPIN_HUNT, 4.0, dt)
			_fly(dt, atan2(x - P.x, z - P.z) + orbit * PI * 0.5, SPEED * 0.5, false)
			_face(dt, atan2(dx, dz), 5.0)
			lean = lean.lerp(Vector2(dx, dz) / maxf(dist, 0.1) * 0.2, minf(1.0, dt * 3.0))
			_alt(dt, maxf(gy, P.y) + hover)
			if state_t >= dur:
				slot = &""
				atk = &""
				set_(&"pursue" if known != null and seen_t < Config.ai_lose_time else &"search")


# ---------------------------------------------------------------- dying: the falling seed

func _dead_step(dt: float) -> void:
	dead_t += dt
	respawn_t -= dt
	lvx = 0.0
	lvz = 0.0
	if landed:
		spin_v = AnimKit.damp(spin_v, 0.0, 6.0, dt)
		# a corpse on a moving or vanished floor falls on (as the drone's wreck does)
		var g2 := world.ground_height(x, z, 0.3, y + HUB + 0.3)
		if y > -59.0 and (g2 if g2 > -INF else -60.0) < y + HUB - 0.6:
			landed = false
		return
	# autorotation: the spin holds the fall to a flutter, and the body spirals round a centre that drifts with the hit that killed it
	spin_v = AnimKit.damp(spin_v, FALL_SPIN, 2.0, dt)
	vy = AnimKit.damp(vy, -FALL_V, 3.0, dt)
	var kd := exp(-1.5 * dt)
	kvx *= kd
	kvz *= kd
	var nc := fall_c + Vector2(kvx, kvz) * dt
	fall_a += dt * 3.2
	var rad := 0.45 * minf(1.0, dead_t / 0.4)
	var nx := nc.x + sin(fall_a) * rad
	var nz := nc.y + cos(fall_a) * rad
	if _free(nx, nz) or not _free(x, z):
		fall_c = nc
		x = nx
		z = nz
	else:
		kvx = 0.0
		kvz = 0.0
	y += vy * dt
	var g := world.ground_height(x, z, 0.3, y + HUB + 0.4)
	var floor_y := g if g > -INF else -60.0
	if y + HUB - 0.27 <= floor_y or y < -60.0:
		y = maxf(floor_y, -60.0) + 0.27 - HUB
		gy = floor_y
		landed = true
		vy = 0.0
