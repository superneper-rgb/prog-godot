class_name RaceCar
extends RefCounted
## One Overcurrent racing craft (levels/sky_sphere/): a rigid body held off the deck by four hover pads on springs, so it rides the road's
## shape, lands a jump and takes a knock, with an arcade driving model on top. The stick asks for a turn rate that the grip at that speed can
## just hold, so full stick is always the tightest line there is and never a spin; the nose follows without overshooting; a slide is brought
## back by itself. A drift (the e-brake held into a turn) swings the nose inside and turns TIGHTER than grip does, steered both ways with the
## stick, and pays a short kick when it is let go. Walls push back with an impulse at the corner that hit them. A wreck is the same body with
## no grip, tumbling. Pure simulation: sky_race.gd draws it and leans the model.
## History: 2026-11-18 a body with a slip-angle curve at each pad replaced a track-locked ride (user: "feels way too much like its on an
## automatic track ... handle like a proper car not some floaty shit"). 2026-11-21 that grip model was replaced by this one (user: "the
## handling feels terrible"): measured on a flat deck it overshot its turn rate by up to 76% on turn-in, scrubbed 295 km/h down to 210 at full
## lock, and its drift turned wider (66-76 m) than grip (40-45 m) with almost no say from the stick.
## Units: metres, seconds, mass 1 (a force is an acceleration). Frame: basis columns x left, y up, z forward (as CityCars.CarModel). pos is the
## centre of mass; the model's root sits RIDE below it.

const G := 24.0                 # heavier than Earth: jumps land and the car sits down hard (as vehicles.gd's 26)
const RIDE := 0.45              # centre of mass above the pads' plane
const PAD_REST := 0.66          # suspension length: pad to deck at full extension
const SPRING := 36.0            # per pad (whole car: ~1.9 Hz)
const SPRING_SAG := G / (SPRING * 4.0)
const DAMP := 3.4               # per pad (about 0.6 of critical)
const BUMP_AT := 0.42           # compression where the bump stop starts
const BUMP := 420.0
const ANTI_ROLL := 26.0         # per unit of left-right compression difference, per axle
const MIN_GAP := 0.1            # nothing gets a pad closer than this to the deck
const MU := 2.05                # grip: the sideways pull the deck can give is MU * (G + DOWNFORCE * v^2). (The user asked for arcade grip, 2026-11-18)
const DOWNFORCE := 0.0052       # per (m/s)^2: the deck pulls a fast craft down (more grip at speed)
const MAG_GRIP := 1.5           # a magnetic deck holds harder still
const STAGGER_GRIP := 0.42      # grip left for a moment after being slammed
const TURN_USE := 0.92          # full stick asks for this share of the grip: the tightest line, with a little left to hold it
const TURN_LOW := 1.9           # rad/s: the most it turns, at low speed
const TURN_RADIUS := 5.0        # m: the tightest circle at a crawl
const YAW_IN := 0.075           # s: how fast the nose takes up a turn ...
const YAW_OUT := 0.1            # ... and lets it go (a little slower: weight)
const GRIP_T := 0.055           # s: how fast the travel is brought round to the nose. In a steady turn the nose sits turn rate * GRIP_T inside the line (4 degrees)
const SLIDE_FROM := 0.17        # rad of nose against travel where a slide starts being caught ...
const SLIDE_FULL := 0.5         # ... and where the craft is fully loose: the nose is turned back to the way it is going
const RECOVER := 9.0            # rad/s per rad
const EXIT_SWING := 13.0        # rad/s per rad: the nose coming back onto the line out of a drift
const CORNER_DRAG := 2.6        # m/s^2 lost at full lock (a share of it at less): a line through a bend is worth taking
const COAST := 6.0              # m/s^2 off the throttle, plus COAST_V * v^2: lifting is a tool
const COAST_V := 0.0006
const DRIFT_FROM := 18.0        # m/s: slower than this there is no drift
const DRIFT_END := 14.0
const DRIFT_TURN := 0.95        # the drift's turn rate as a share of full-stick grip turning, stick centred ...
const DRIFT_TURN_IN := 0.45     # ... more with the stick into it (1.40: tighter than grip can) ...
const DRIFT_TURN_OUT := 0.6     # ... and less against it (0.35: a long wide slide)
const DRIFT_ANGLE := 0.34       # rad the nose sits inside the line, stick centred ...
const DRIFT_ANGLE_IN := 0.2     # ... more into it ...
const DRIFT_ANGLE_OUT := 0.12   # ... less against it
const DRIFT_HOLD := 8.0         # rad/s per rad the nose is driven to that angle
const DRIFT_DRAG := 3.0         # m/s^2 a tight drift costs (about 7% of top speed)
const V_TOP := 82.0             # 295 km/h
const V_BOOST := 110.0          # 396 km/h
const ACCEL := 24.0             # m/s^2 off the line, falling in a straight line to nothing at the top speed: 100 km/h in 1.4 s, 80% in 5.5 s,
                                # 95% in 10 s. (Was 27 on a 1.7 power curve, 95% in 6 s. User, 2026-11-22: "sped up how normal cars do going
                                # faster the longer you press the pedal up to their limit".)
const ACCEL_BOOST := 30.0
const BOOST_KICK := 5.0         # m/s given at once when a boost lights: the shove in the back
const OVER_DECAY := 1.7         # 1/s: speed over the top speed is shed this fast once the boost is out (it used to linger ~5 s: "boosts that last that long")
const DIVE_SPEED := 46.0        # m/s more top speed per unit of nose-down: a dive is fast
const BRAKE := 58.0
const V_REVERSE := 16.0
const MAG_MIN := 16.0           # slower than this a magnetic deck lets go
const HANDBRAKE := 16.0         # m/s^2 the e-brake takes off when it is not drifting
const WALL_E := 0.06            # walls barely bounce: a glancing hit slides you along them
const WALL_MU := 0.12
const WALL_REACH := 6.0         # a wall stops a craft up to this high over the deck (an invisible barrier over the drawn one: boosted off The Drop, craft sailed over a corner's wall)
const WALL_ALIGN := 6.0         # yaw a wall contact gives toward running along it (rad/s per unit of nose-into-wall)
const INERTIA := Vector3(1.55, 1.55, 0.8)    # about x (pitch), y (yaw), z (roll)
const HIT_INERTIA := Vector3(1.55, 6.0, 0.8) # the same, for a knock from a wall or another craft: far heavier in yaw, so contact shoves a craft
                                             # sideways and wobbles it without whipping it round (a 3 m/s nudge in the pack gave 7 rad/s of spin
                                             # and a spin-out into the wall, traced 2026-11-21)


class Controls:
	var throttle := 0.0
	var brake := 0.0
	var steer := 0.0          # -1..1, + left
	var drift := false
	var boost := false
	var aftertouch := Vector2.ZERO    # a wreck being steered (x: + left, y: + forward)


## What happened to this car in a step, for the race to score and show.
class Hit:
	var kind := 0             # WALL, CAR, FLOOR
	var speed := 0.0          # closing speed along the normal
	var at := Vector3.ZERO
	var normal := Vector3.UP
	var other: RaceCar = null

const WALL := 0
const CAR := 1
const FLOOR := 2

# tuning per craft (sky_race.gd sets these)
var mass := 1.0
var top := V_TOP
var accel := ACCEL
var grip := 1.0
var half := Vector3(1.0, 0.6, 1.95)     # the body's half extents for walls and other craft
var pads: Array[Vector3] = []

# state
var pos := Vector3.ZERO
var basis := Basis.IDENTITY
var vel := Vector3.ZERO
var spin := Vector3.ZERO
var held := true                   # on the grid: does not move
var path := SkyCourse.MAIN
var index := 0
var road := Transform3D.IDENTITY   # the road frame at index
var local := Vector3.ZERO          # pos in that frame
var on_road := true                # within the deck's width (or close above it)
var grounded := false
var pads_down := 0
var air := 0.0                     # seconds with no pad down
var last_air := 0.0                # how long the last flight was (read on landing)
var compress: Array[float] = [0.0, 0.0, 0.0, 0.0]
var steer := 0.0                   # the stick as the craft has taken it up, -1..1 (for the view)
var slip := 0.0                    # the body's slip angle, rad (+ the velocity points left of the nose)
var turn := 0.0                    # yaw rate about the deck's normal, rad/s, + left
var lat_g := 0.0                   # sideways pull this step, m/s^2, + left (the view leans the model by it)
var long_g := 0.0                  # forward pull this step, m/s^2
var sliding := 0.0                 # 0..1: how far past its grip it is (sound, sparks)
var kicked := 0.0                  # m/s a boost just shoved it by (consumed by the race)
var speed := 0.0                   # along the nose
var drifting := false
var drift_dir := 0.0
var drift_charge := 0.0            # seconds of good slide this drift
var turbo := 0.0                   # seconds of boost owed (only the harpoon's slingshot now; pads, mini-turbos, the rocket start and tricks fill the tank instead)
var boosting := false              # burning the meter (the race decides)
var boost_amt := 0.0               # 0..1, how much boost is in the engine right now
var stagger := 0.0                 # seconds of lost grip after being slammed
var wrecked := false
var mag := false
var hits: Array[Hit] = []
var scrape := 0.0                  # wall contact this step, for sparks and sound
var landed := 0.0                  # vertical speed of the last hard landing, consumed by the race
var mini := 0                      # a mini-turbo tier just fired (consumed by the race)


func setup(scale: Vector3) -> void:
	half = Vector3(0.98, 0.6, 1.9) * scale
	var px := 0.86 * scale.x
	var pz := 1.32 * scale.z
	pads = [Vector3(px, -RIDE, pz), Vector3(-px, -RIDE, pz), Vector3(px, -RIDE, -pz), Vector3(-px, -RIDE, -pz)]


## Put the car on the road at a frame, `lift` above the pads' resting height, moving forward at `v`.
func place(course: SkyCourse, p: int, i: int, across: float, v: float) -> void:
	path = p
	index = i
	road = course.frame(p, i)
	basis = road.basis
	pos = road * Vector3(across, PAD_REST - SPRING_SAG + RIDE, 0.0)
	vel = road.basis.z * v
	spin = Vector3.ZERO
	wrecked = false
	drifting = false
	drift_charge = 0.0
	stagger = 0.0
	air = 0.0
	turbo = 0.0
	boost_amt = 0.0
	turn = 0.0
	sliding = 0.0
	kicked = 0.0
	_path_turn = 0.0
	_boost_lit = false
	local = Vector3(across, 0.0, 0.0)
	on_road = true


## Where the visible model's root goes.
func model_transform() -> Transform3D:
	return Transform3D(basis, pos - basis.y * RIDE)


func point_velocity(p: Vector3) -> Vector3:
	return vel + spin.cross(p - pos)


func _apply(force: Vector3, at: Vector3, dt: float) -> void:
	vel += force * dt
	_torque((at - pos).cross(force), dt)


func _torque(t: Vector3, dt: float) -> void:
	var l := basis.transposed() * t
	spin += basis * Vector3(l.x / INERTIA.x, l.y / INERTIA.y, l.z / INERTIA.z) * dt


## An instantaneous push at a point (for walls and other craft): velocity change through the body's inverse mass and inertia.
func impulse(j: Vector3, at: Vector3) -> void:
	vel += j / mass
	var l := basis.transposed() * (at - pos).cross(j)
	spin += basis * Vector3(l.x / HIT_INERTIA.x, l.y / HIT_INERTIA.y, l.z / HIT_INERTIA.z) / mass


## How much a unit push along n at a point moves that point (1 / effective mass).
func give(at: Vector3, n: Vector3) -> float:
	var r := at - pos
	var l := basis.transposed() * r.cross(n)
	var w := basis * Vector3(l.x / HIT_INERTIA.x, l.y / HIT_INERTIA.y, l.z / HIT_INERTIA.z)
	return (1.0 + w.cross(r).dot(n)) / mass


# ------------------------------------------------------------------- step ----

func step(dt: float, c: Controls, course: SkyCourse) -> void:
	hits.clear()
	scrape = 0.0
	if held:
		return
	_track(course)
	stagger = maxf(0.0, stagger - dt)
	turbo = maxf(0.0, turbo - dt)
	var want := 1.0 if (turbo > 0.0 or boosting) and not wrecked else 0.0
	if want > 0.0 and not _boost_lit and boost_amt < 0.35:
		# a boost lighting: shoved in the back at once, the rest of it is the engine pulling to a higher top speed
		vel += basis.z * BOOST_KICK
		kicked = BOOST_KICK
	_boost_lit = want > 0.0
	boost_amt = move_toward(boost_amt, want, dt * (9.0 if want > 0.0 else 3.2))      # (out in 0.3 s; was 0.6)
	if wrecked:
		_wreck_step(dt, c, course)
	else:
		_drive_step(dt, c, course)
	_walls(course, dt)
	pos += vel * dt
	var w := spin.length()
	if w > 0.00001:
		basis = Basis(spin / w, w * dt) * basis
	basis = basis.orthonormalized()


func _track(course: SkyCourse) -> void:
	index = course.locate(path, index, pos, 4, 10)
	local = course.q_local
	var p := course.paths[path]
	# a branch's two junctions: whichever deck the car is over takes it
	var other := course.junction(path, index)
	var to := course.q_path
	var side := course.junction_side()
	var past_edge := local.x > p.wl[index] - 0.25 if side > 0.0 else local.x < -p.wr[index] + 0.25
	if other >= 0 and past_edge:
		var j := course.locate(to, other, pos, 12, 12)
		var l2 := course.q_local
		if course.on_deck(to, j, l2) and absf(l2.y) < 3.0:
			path = to
			index = j
			local = l2
	elif path != SkyCourse.MAIN and index >= p.size() - 1 and local.z > 0.5:
		# off the end of the taper: back to the main road
		var br := course.branch_of(path)
		path = SkyCourse.MAIN
		index = course.locate(SkyCourse.MAIN, course.paths[SkyCourse.MAIN].wrap(br.merge_i + br.taper_n), pos, 10, 10)
		local = course.q_local
	road = _smooth_road(course)
	on_road = course.on_deck(path, index, local) and local.y > -2.5


## The road frame at the craft itself, blended between the samples either side: one sample's frame steps every 1.6 m, and through a loop
## those steps were felt as jags.
func _smooth_road(course: SkyCourse) -> Transform3D:
	var p := course.paths[path]
	var a := p.frames[index]
	var j := p.wrap(index + (1 if local.z >= 0.0 else -1))
	if j == index:
		return a
	var b := p.frames[j]
	var t := clampf(absf(local.z) / maxf(a.origin.distance_to(b.origin), 0.01), 0.0, 1.0)
	return a.interpolate_with(b, t)


## The deck under a point: on this car's road, or across the seam on the other one at a junction. Fills _sp_path, _sp_i, _sp_local.
func _support(course: SkyCourse, wp: Vector3) -> bool:
	_sp_path = path
	_sp_i = course.locate(path, index, wp, 3, 3)
	_sp_local = course.q_local
	if course.on_deck(path, _sp_i, _sp_local):
		return true
	var other := course.junction(path, index)
	if other < 0:
		return false
	var to := course.q_path
	var j := course.locate(to, other, wp, 12, 12)
	if course.on_deck(to, j, course.q_local):
		_sp_path = to
		_sp_i = j
		_sp_local = course.q_local
		return true
	return false

var _sp_path := 0
var _sp_i := 0
var _sp_local := Vector3.ZERO


func _drive_step(dt: float, c: Controls, course: SkyCourse) -> void:
	var up := basis.y
	var p := course.paths[path]
	var flat_v := vel - up * vel.dot(up)
	speed = vel.dot(basis.z)
	var v_abs := flat_v.length()
	mag = p.mag[index] != 0 and on_road and v_abs > MAG_MIN and (grounded or air < 0.25)
	var glued := mag and absf(local.y) < 4.0
	var gravity := -road.basis.y * G if mag else Vector3.DOWN * G
	if mag and p.mag[index] == 2:
		# a rail (the Launch's dive): held to the deck like a loop, but the drop still pulls the craft along it
		gravity += (Vector3.DOWN - road.basis.y * Vector3.DOWN.dot(road.basis.y)) * G
	vel += gravity * dt
	# --- the pads: springs and dampers hold the body off the deck and square to it
	pads_down = 0
	var normal_sum := Vector3.ZERO
	if glued:
		# on a loop or the roll the craft rides the deck at its own height (_glue below): every pad is down
		for k in 4:
			compress[k] = SPRING_SAG
		pads_down = 4
		normal_sum = road.basis.y * 4.0
	else:
		var gaps: Array[float] = [INF, INF, INF, INF]
		for k in 4:
			var wp := pos + basis * pads[k]
			compress[k] = 0.0
			if not _support(course, wp):
				continue
			var lp := _sp_local
			var n: Vector3 = course.paths[_sp_path].frames[_sp_i].basis.y
			var facing := up.dot(n)
			if facing < 0.35 or lp.y < -0.9:
				continue
			var d := lp.y / facing
			var cmp := PAD_REST - d
			if cmp <= 0.0:
				continue
			compress[k] = cmp
			gaps[k] = d
			_pad_n[k] = n
		for k in 4:
			if gaps[k] == INF:
				continue
			var cmp: float = compress[k]
			var wp := pos + basis * pads[k]
			var n: Vector3 = _pad_n[k]
			var d: float = gaps[k]
			var vn := point_velocity(wp).dot(n)
			var f := SPRING * cmp - DAMP * vn
			if cmp > BUMP_AT:
				f += BUMP * (cmp - BUMP_AT)
			# the anti-roll bar: the pad across the axle pulls this one toward its own compression
			f += ANTI_ROLL * (cmp - maxf(0.0, compress[k ^ 1]))
			f = maxf(0.0, f)
			if d < MIN_GAP:
				# bottomed out: no further in, and the push into the deck is gone
				pos += n * ((MIN_GAP - d) * 0.9)
				if vn < 0.0:
					impulse(n * (-vn / give(wp, n)), wp)
					if -vn > landed:
						landed = -vn
			_apply(n * f, wp, dt)
			pads_down += 1
			normal_sum += n
	grounded = pads_down >= 2
	if pads_down == 0:
		air += dt
	else:
		if air > 0.3:
			last_air = air
		air = 0.0
	var n_deck := normal_sum.normalized() if pads_down > 0 else up
	if pads_down > 0 and not glued:
		var plane_v := vel - n_deck * vel.dot(n_deck)
		vel -= n_deck * (DOWNFORCE * plane_v.length_squared() * dt)
	# --- the controls
	var steer_in := clampf(c.steer, -1.0, 1.0)
	steer = move_toward(steer, steer_in, dt * 10.0)
	lat_g = 0.0
	long_g = 0.0
	sliding = move_toward(sliding, 0.0, dt * 4.0)
	_wall_t = maxf(0.0, _wall_t - dt)
	_exit_t = maxf(0.0, _exit_t - dt)
	if grounded:
		_ground(dt, c, n_deck, steer_in, glued)
	else:
		_fly(dt, steer_in)
	if glued:
		_glue(dt)
		_glue_t += dt
	else:
		_glue_t = 0.0


## The grip the deck can give right now, m/s^2 sideways, at a speed.
func grip_at(v: float) -> float:
	return MU * grip * (MAG_GRIP if mag else 1.0) * (STAGGER_GRIP if stagger > 0.0 else 1.0) * (G + DOWNFORCE * v * v)


## The turn rate full stick gives at a speed, rad/s (the AI steers by it).
func turn_at(v: float) -> float:
	return minf(minf(TURN_LOW, v / TURN_RADIUS), TURN_USE * grip_at(v) / maxf(v, 6.0))


## On the deck: steering, grip, the drift, the engine and the brakes, all in the deck's own plane.
func _ground(dt: float, c: Controls, n: Vector3, steer_in: float, glued: bool) -> void:
	var f := basis.z - n * basis.z.dot(n)
	if f.length_squared() < 0.0001:
		return
	f = f.normalized()
	var left := n.cross(f)
	var v_long := vel.dot(f)
	var v_lat := vel.dot(left)
	var v := sqrt(v_long * v_long + v_lat * v_lat)
	slip = atan2(v_lat, absf(v_long)) if v > 3.0 else 0.0
	var hold := float(pads_down) * 0.25
	var a_max := grip_at(v) * hold
	var w := spin.dot(n)
	# --- the drift: the e-brake held into a turn at speed
	if not drifting and c.drift and v_long > DRIFT_FROM and (absf(steer_in) > 0.15 or absf(w) > 0.3):
		drifting = true
		drift_dir = signf(steer_in) if absf(steer_in) > 0.15 else signf(w)
		drift_charge = 0.0
		_drift_out = 0.0
		if not glued:
			vel += n * 2.4      # the hop
	if drifting:
		_drift_out = _drift_out + dt if steer_in * drift_dir < -0.7 else 0.0
		if not c.drift or v_long < DRIFT_END or _drift_out > 0.5:
			_end_drift(true)
	# --- the engine and the brakes
	var vmax := lerpf(top, V_BOOST * top / V_TOP, boost_amt)
	var throttle := 1.0 if boost_amt > 0.5 and c.brake < 0.3 else clampf(c.throttle, 0.0, 1.0)      # (a boost holds the throttle open, unless the brakes are on)
	var reversing := c.brake > 0.5 and v_long < 2.0 and c.throttle < 0.1
	var braking := 0.0 if reversing else clampf(c.brake, 0.0, 1.0)
	var handbrake := c.drift and not drifting and absf(v_long) > 3.0
	var a_long := 0.0
	if reversing:
		a_long = -12.0 * (1.0 - clampf(-v_long / V_REVERSE, 0.0, 1.0))
	elif v_long >= -1.0 or braking < 0.1:
		a_long = (accel + ACCEL_BOOST * boost_amt) * (1.0 - clampf(v_long / vmax, 0.0, 1.0)) * throttle
	var slow := BRAKE * braking + (HANDBRAKE if handbrake else 0.0)
	if throttle < 0.05 and not reversing:
		slow += COAST + COAST_V * v * v
	# speed over the top (a boost just ended): shed fast, so a boost is a hit and not a long glide. A dive is allowed its speed.
	var over := v_long - (vmax + DIVE_SPEED * maxf(0.0, -basis.z.y))
	if over > 0.0:
		slow += over * OVER_DECAY
	if absf(v_long) > 0.01:
		a_long -= signf(v_long) * minf(slow, absf(v_long) / dt)
	var a_lat := 0.0
	var yaw_want := 0.0
	var tau := YAW_IN
	if drifting:
		# the way it is going swings round at the drift's own rate (stick in: tighter than grip can turn; stick out: a long wide slide), the
		# turn itself costs no speed, and the engine pushes it the way it is going, not the way it points
		var tight := steer_in * drift_dir
		var rate := DRIFT_TURN + (DRIFT_TURN_IN if tight >= 0.0 else DRIFT_TURN_OUT) * tight
		var w_path := drift_dir * rate * minf(TURN_LOW * 1.1, TURN_USE * a_max / maxf(v, 6.0))
		var plane_v := f * v_long + left * v_lat
		vel -= plane_v
		plane_v = plane_v.rotated(n, w_path * dt)
		var along := a_long - DRIFT_DRAG * (0.55 + 0.45 * maxf(tight, 0.0))
		var v_new := maxf(0.0, v + along * dt)
		plane_v = plane_v.normalized() * v_new
		vel += plane_v
		lat_g = w_path * v
		long_g = along
		# the nose: held inside the line at the angle the stick asks for
		var want_angle := drift_dir * (DRIFT_ANGLE + DRIFT_ANGLE_IN * maxf(tight, 0.0) + DRIFT_ANGLE_OUT * minf(tight, 0.0))
		yaw_want = w_path + (want_angle + slip) * DRIFT_HOLD      # (-slip is how far the nose is inside the line)
		tau = 0.07
		sliding = maxf(sliding, 0.75)
		if absf(slip) > 0.15:
			drift_charge += dt * (1.0 + 0.6 * maxf(0.0, tight))
	else:
		yaw_want = steer_in * turn_at(v) * (1.0 if v_long > -1.0 else -1.0) * hold
		if handbrake:
			a_max *= 0.6
		# a slide (knocked sideways, out of a drift, too hot into a bend): the craft is loose, and its nose is turned back to the way it is going
		var loose := smoothstep(SLIDE_FROM, SLIDE_FULL, absf(slip))
		yaw_want = lerpf(yaw_want, _path_turn + slip * RECOVER, loose)
		var pull := 1.0 - 0.7 * loose
		if _exit_t > 0.0:
			# just out of a drift: the craft carries on the way it was going and its nose swings back onto that line; the grip only takes
			# hold again once it is there (pulled at once, the line hooked another 13-19 degrees inward on the way out)
			if absf(slip) < 0.07:
				_exit_t = 0.0
			else:
				yaw_want = slip * EXIT_SWING
				pull = 0.12
		if v > 2.0 and v_long > 0.0:
			# going forward: the way it is going is swung toward the nose as fast as the grip allows. The pull is square to the travel, so
			# the turn itself costs no speed (pulling square to the nose instead scrubbed 18% off at full lock); CORNER_DRAG is the whole cost
			var w_ask := -slip / GRIP_T
			var w_max := a_max / v
			var w_v := clampf(w_ask, -w_max, w_max) * pull
			sliding = maxf(sliding, maxf(loose, clampf((absf(w_ask) - w_max) / maxf(w_max, 0.01), 0.0, 1.0)))
			a_long -= CORNER_DRAG * pow(minf(absf(w_v) / maxf(w_max, 0.01), 1.0), 2.0)
			var plane_v := f * v_long + left * v_lat
			vel -= plane_v
			vel += plane_v.rotated(n, w_v * dt).normalized() * maxf(0.0, v + a_long * dt)
			lat_g = w_v * v
			_path_turn = w_v
		else:
			# at a crawl or backwards: plain pushes
			a_lat = clampf(-v_lat / GRIP_T, -a_max, a_max)
			vel += (f * a_long + left * a_lat) * dt
			lat_g = a_lat
			_path_turn = 0.0
		long_g = a_long
		tau = YAW_IN if absf(yaw_want) > absf(w) and yaw_want * w >= 0.0 else YAW_OUT
		tau *= lerpf(1.0, 1.15, smoothstep(40.0, 85.0, v))      # steadier at speed
	if stagger > 0.0:
		tau *= 2.2
	elif _wall_t > 0.0:
		tau *= 2.5
	w += (yaw_want - w) * (1.0 - exp(-dt / tau))
	turn = w
	# the body's other spins (pitch and roll off the springs) settle; the yaw is the controller's
	var rest := spin - n * spin.dot(n)
	spin = rest * exp(-0.8 * dt) + n * w


## Out of a drift: the mini-turbo it earned, if it was let go and not knocked out of it.
func _end_drift(pay: bool) -> void:
	drifting = false
	_exit_t = 0.4
	if pay:
		if drift_charge >= 2.6:
			mini = 3
		elif drift_charge >= 1.5:
			mini = 2
		elif drift_charge >= 0.7:
			mini = 1
		# (a tier used to fire a turbo here; since 2026-11-22 the race pays it into the boost tank instead: user, "the nonstop random
		# boosting ... is really annoying")
	drift_charge = 0.0


## In the air: settle toward the road's tilt so a landing lands, and the stick turns it a little.
func _fly(dt: float, steer_in: float) -> void:
	var up := basis.y
	var target_up := road.basis.y if absf(local.y) < 60.0 else Vector3.UP
	_torque(up.cross(target_up) * 9.0, dt)
	var tumble := spin - up * spin.dot(up)
	spin -= tumble * (2.2 * dt)
	spin += up * (steer_in * 2.2 * dt)
	spin -= up * (spin.dot(up) * 1.5 * dt)
	turn = spin.dot(up)
	vel -= vel * (vel.length() * 0.00034 * dt)
	var flat := vel - up * vel.dot(up)
	slip = atan2(flat.dot(basis.x), absf(flat.dot(basis.z))) if flat.length() > 3.0 else 0.0
	if drifting and air > 0.5:
		_end_drift(false)


## Glued to a loop or the barrel roll (user, 2026-11-18: "I should be glued to the spiral"): held at riding height on the deck's smoothed
## surface, square to it, with nothing moving it off the deck, and its speed kept as the deck curves. Steering, grip and walls still
## work as anywhere else: the deck holds the craft, it does not drive it. (Before this the springs and a tilt lock did it, and at boost
## speed in a loop they let the craft fly off or sink through.)
func _glue(dt: float) -> void:
	var n := road.basis.y
	var ride := PAD_REST - SPRING_SAG + RIDE
	var h := (pos - road.origin).dot(n)
	# eased on over the first tenth of a second, then held exactly: chasing the surface, the craft lagged a fast twist and caught up in jerks
	var hold := 1.0 if _glue_t > 0.12 else minf(1.0, 40.0 * dt)
	pos += n * ((ride - h) * hold)
	var v := vel.length()
	var along := vel - n * vel.dot(n)
	if along.length_squared() > 0.01:
		vel = along.normalized() * v
	var f := basis.z - n * basis.z.dot(n)
	if f.length_squared() > 0.01:
		f = f.normalized()
		basis = basis.slerp(Basis(n.cross(f), n, f), 1.0 if _glue_t > 0.12 else minf(1.0, 30.0 * dt)).orthonormalized()
	spin = n * spin.dot(n)

var _glue_t := 0.0
var _path_turn := 0.0              # how fast the way it is going is turning, rad/s
var _drift_out := 0.0              # seconds the stick has been held hard against the drift
var _wall_t := 0.0                 # a moment after a wall, the nose is freer to be turned along it
var _exit_t := 0.0                 # a moment after a drift, while the nose comes back to the way it is going
var _boost_lit := false
var _pad_n: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]


func _wreck_step(dt: float, c: Controls, course: SkyCourse) -> void:
	vel += Vector3.DOWN * G * dt
	speed = vel.length()
	drifting = false
	grounded = false
	# aftertouch: the wreck can be leaned on a little
	if c.aftertouch != Vector2.ZERO:
		var f := road.basis.x * c.aftertouch.x + road.basis.z * c.aftertouch.y
		vel += f * (14.0 * dt)
	# the body's eight corners against the deck: bounce, scrape and tumble
	var p := course.paths[path]
	for k in 8:
		var corner := Vector3(half.x * (1.0 if k & 1 else -1.0), half.y * (0.8 if k & 2 else -0.8), half.z * (1.0 if k & 4 else -1.0))
		var wp := pos + basis * corner
		var i := course.locate(path, index, wp, 3, 4)
		var lp := course.q_local
		if not course.on_deck(path, i, lp) or lp.y > 0.0 or lp.y < -1.6:
			continue
		var n: Vector3 = p.frames[i].basis.y
		pos += n * (-lp.y * 0.8)
		var pv := point_velocity(wp)
		var vn := pv.dot(n)
		if vn < 0.0:
			var j := -(1.0 + 0.28) * vn / give(wp, n)
			var tv := pv - n * vn
			var tl := tv.length()
			var jt := Vector3.ZERO
			if tl > 0.001:
				jt = -tv / tl * minf(0.55 * j, tl / give(wp, tv / tl))
			impulse(n * j + jt, wp)
			if -vn > 6.0:
				var h := Hit.new()
				h.kind = FLOOR
				h.speed = -vn
				h.at = wp
				h.normal = n
				hits.append(h)
	spin *= exp(-0.35 * dt)


## The walls: each corner of the body against the wall on its side, if there is one there and it is under the corner.
func _walls(course: SkyCourse, dt: float) -> void:
	var p := course.paths[path]
	for k in 4:
		var corner := Vector3(half.x * (1.0 if k & 1 else -1.0), -0.15, half.z * (1.0 if k & 2 else -1.0))
		var wp := pos + basis * corner
		var i := course.locate(path, index, wp, 3, 3)
		var lp := course.q_local
		if p.deck[i] == 0 or lp.y > WALL_REACH or lp.y < -1.4:
			continue
		var side := 1.0 if lp.x > 0.0 else -1.0
		var walled := (p.wall_l[i] if side > 0.0 else p.wall_r[i]) == 1
		if not walled:
			continue
		var face := (p.wl[i] if side > 0.0 else p.wr[i]) - 0.3
		var depth := absf(lp.x) - face
		if depth <= 0.0 or depth > 3.0:
			continue
		var n: Vector3 = p.frames[i].basis.x * -side
		pos += n * depth
		var pv := point_velocity(wp)
		var vn := pv.dot(n)
		var tv := pv - n * vn
		var tl := tv.length()
		scrape = maxf(scrape, maxf(0.0, -vn) + tl * 0.05)
		if vn >= 0.0:
			continue
		# pushed back at the height of the centre of mass: a wall turns the craft and slows it, but cannot roll it over
		var at := wp + basis.y * 0.15
		var j := -(1.0 + WALL_E) * vn / give(at, n)
		var jt := Vector3.ZERO
		if tl > 0.001:
			jt = -tv / tl * minf(WALL_MU * j, tl / give(at, tv / tl) * 0.5)
		impulse(n * j + jt, at)
		var into_wall := -basis.z.dot(n)
		if into_wall > 0.0 and not wrecked:
			var along := (basis.z - n * basis.z.dot(n)).normalized()
			spin += basis.y * (signf(basis.z.cross(along).dot(basis.y)) * minf(into_wall * WALL_ALIGN, 2.5))
			_wall_t = 0.15
		if -vn > 4.0:
			var h := Hit.new()
			h.kind = WALL
			h.speed = -vn
			h.at = wp
			h.normal = n
			hits.append(h)
		if drifting and -vn > 8.0:
			_end_drift(false)
