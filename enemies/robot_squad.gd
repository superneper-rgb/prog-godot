class_name RobotSquad
extends RefCounted
## How the game's attack robots fight together (user, 2026-11-24: "all the robots line up in a line chasing after you which creates no challenge"). Every robot that runs the shared brain (Robot.squad_ai)
## uses this, in every level. Nobody walks straight at him any more: whoever is in the fight has a job, and the jobs change hands.
##
##   gun    a spot of its own on a ring round him, with a clear line and if it can something low to stand behind; shoots from it, then goes to another spot
##   flank  wide round to his side or his back, then it pushes
##   push   a few at a time and from different sides: runs in, swings, falls back to a gun's spot, and somebody else's turn comes
##
## The robot does the moving (Robot._squad_move); here is only who does what, and where a gun's spot is. Pure simulation, like the robots.

const THINK := 0.2                 # seconds between two looks at who does what
const RUSH := 1.28                 # a push runs this much faster than a walk to a spot
const PUSH_T := 6.5                # a push that has not reached him by then falls back
const FLANK_T := 7.0
const FLANK_A := 2.15              # how far round from where he looks a flank ends (radians)
const OFFS: Array[float] = [0.0, 0.4, -0.4, 0.8, -0.8, 1.25, -1.25, 1.75, -1.75, 2.4, -2.4]      # a gun's spot: this far round from where it stands now

var list: Array[Robot] = []        # who is in the fight
var _t := 0.0
var _gap := 0.0                    # until the next push may start
var pushing := 0                   # who pushes now, and how many may
var push_max := 0
var _picks := 0                    # spots still to be looked for this frame (each costs a few dozen queries)


func clear() -> void:
	list.clear()
	_gap = 0.0


func update(en: Enemies, dt: float, P: Player) -> void:
	_picks = 2
	_gap -= dt
	_t -= dt
	if _t > 0.0 or P == null:
		return
	_t = THINK
	list.clear()
	for r in en.robots:
		if r.squad_ai and not r.dead and not r.gone and r.known != null and r.hostile and r.state != &"search" and r.entry == null and not r.pursue_hook.is_valid():
			list.append(r)
	var n := list.size()
	if n == 0:
		return
	push_max = n if n <= 2 else clampi(roundi(float(n) * 0.36), 2, 1 + Config.ai_melee_slots)
	var flank_max := 0 if n < 4 else (1 if n < 8 else 2)
	pushing = 0
	var flanking := 0
	for r in list:
		r.job_time += THINK
		r.rest_t = maxf(0.0, r.rest_t - THINK)
		match r.job:
			&"push":
				if n > 2 and r.squad_bias != &"push" and (r.job_time > PUSH_T or (r.swung and r.state == &"pursue")):
					r.take_job(&"gun")
					r.rest_t = randf_range(2.2, 4.2)
				else:
					pushing += 1
			&"flank":
				if r.job_time > FLANK_T:
					r.take_job(&"gun")
				else:
					flanking += 1
			&"gun":
				if r.squad_bias == &"push" or (n <= 2 and r.squad_bias != &"gun"):      # the last two come for him
					r.take_job(&"push")
					pushing += 1
			_:
				r.take_job(&"push" if r.squad_bias == &"push" else &"gun")
	if pushing < push_max and _gap <= 0.0:
		var who := _next_push(P)
		if who != null:
			who.take_job(&"push")
			_gap = randf_range(0.45, 1.25)
	if flanking < flank_max:
		var who := _next_flank(P)
		if who != null:
			var look := _look_yaw(P)
			var rel := U.wrap_angle(atan2(who.x - P.x, who.z - P.z) - look)
			who.take_job(&"flank")
			who.flank_a = look + (FLANK_A if rel >= 0.0 else -FLANK_A)


static func _look_yaw(P: Player) -> float:
	return Game.rig.yaw if Game.rig != null and P == Game.player else P.yaw


## Whose turn it is to push: near, rested, and not on the side somebody is already coming from.
func _next_push(P: Player) -> Robot:
	var best: Robot = null
	var score := INF
	for r in list:
		if r.job != &"gun" or r.state != &"pursue" or r.rest_t > 0.0 or r.squad_bias == &"gun" or r.seen_t > 4.0:
			continue
		var s := U.hyp(r.x - P.x, r.z - P.z) - r.job_time * 0.7
		var a := atan2(r.x - P.x, r.z - P.z)
		for o in list:
			if o != r and o.job == &"push":
				s += 7.0 * maxf(0.0, 1.0 - absf(U.wrap_angle(atan2(o.x - P.x, o.z - P.z) - a)) / 0.9)
		if s < score:
			score = s
			best = r
	return best


## Who goes round: the one most to the side of where he looks already.
func _next_flank(P: Player) -> Robot:
	var best: Robot = null
	var score := 0.3
	var look := _look_yaw(P)
	for r in list:
		if r.job != &"gun" or r.state != &"pursue" or r.squad_bias != &"" or r.job_time < 0.8 or absf(r.y - P.y) > 1.6:
			continue
		var d := U.hyp(r.x - P.x, r.z - P.z)
		if d < 4.0 or d > 24.0:
			continue
		var rel := absf(U.wrap_angle(atan2(r.x - P.x, r.z - P.z) - look))
		if rel > FLANK_A - 0.4:      # (it is there)
			continue
		var s := rel + r.job_time * 0.05
		if s > score:
			score = s
			best = r
	return best


## May this frame still look for a spot?
func may_pick() -> bool:
	if _picks <= 0:
		return false
	_picks -= 1
	return true


## A gun's spot, into r.spot: on its own ring round where it thinks he is. Its own side first; not where another one stands or is going, not where it just was; somewhere it can see him from, best of all over
## something low. False: there is none.
func pick_spot(r: Robot, P: Player) -> bool:
	var W := r.world
	var kx := r.known.x
	var kz := r.known.z
	var a0 := atan2(r.x - kx, r.z - kz)
	var best := INF
	var bx := 0.0
	var by := 0.0
	var bz := 0.0
	for k in OFFS.size():
		var off := OFFS[k] * r.side
		var a := a0 + off
		var rad := clampf(r.shoot_ring + randf_range(-1.4, 1.4), 5.0, 13.0)
		var px := kx + sin(a) * rad
		var pz := kz + cos(a) * rad
		var cost := absf(off) * 1.05 + U.hyp(px - r.x, pz - r.z) * 0.05
		for o in list:
			if o == r:
				continue
			var ox := o.spot_x if o.has_spot else o.x
			var oz := o.spot_z if o.has_spot else o.z
			var da := absf(U.wrap_angle(atan2(ox - kx, oz - kz) - a))
			if da < 0.65:
				cost += 1.5 * (1.0 - da / 0.65)
			if U.hyp(ox - px, oz - pz) < 2.4:
				cost += 1.8
		if r.has_spot and U.hyp(r.spot_x - px, r.spot_z - pz) < 2.6:
			cost += 2.0
		if cost >= best:
			continue
		var own := r.y if absf(r.y - P.y) < 2.5 or r.num % 3 == 0 else P.y      # a storey apart: one in three stays up (or down) there and shoots, the others come to his floor
		var g := W.ground_height(px, pz, 0.4, own + 1.0)
		if not (g > -INF) or absf(g - own) > 1.6:      # no floor there: the other one's?
			var oth := P.y if own == r.y else r.y
			g = W.ground_height(px, pz, 0.4, oth + 1.0)
			if not (g > -INF) or absf(g - oth) > 1.6:
				continue
		if W.blocked(px, pz, g, r.h, r.r + 0.2, r.ai.step):
			continue
		var ddx := kx - px
		var ddy := P.y + 1.1 - (g + 1.6)
		var ddz := kz - pz
		var L := maxf(0.1, sqrt(ddx * ddx + ddy * ddy + ddz * ddz))
		if W.ray_clear(px, g + 1.6, pz, ddx / L, ddy / L, ddz / L, L, 0.04) < L - 0.5:
			cost += 3.0
		elif W.ray_clear(px, g + 0.6, pz, ddx / L, 0.0, ddz / L, 2.2, 0.04) < 2.0:      # something low in front of it
			cost -= 0.9
		if cost < best:
			best = cost
			bx = px
			by = g
			bz = pz
	if best == INF:
		return false
	r.has_spot = true
	r.spot_x = bx
	r.spot_y = by
	r.spot_z = bz
	r.spot_t = 0.0
	r.spot_stay = randf_range(3.0, 5.5)
	return true
