class_name Snapstilt
extends Robot
## SNAPSTILT (id "snapstilt", user 2026-11-26): the swamp's fodder, a flytrap jaw on a long stem over two heron stilt roots. Packs of 4-6. Melee only, no voice lines.
##   WADE    alone it wades its pool with slow high steps (or walks its patrol beat, spawn "ax" / "az"), now and then dipping its jaw to the water.
##   SPOT    it sees you inside NOTICE metres if it faces you (FEEL from any side, or as soon as it is hurt). It rattles, and every Snapstilt within PACK of it knows too, each after a beat of its own.
##   PACK    then the shared squad brain has it (enemies/robot_squad.gd, the same for every level): most stalk a ring round you, one goes wide to your side or back, two at a time sprint in
##           from different sides. A hit makes it hop aside (Robot.hurt). Nothing here walks straight at you in a line.
##   SNAP    in reach it rears up with its jaw wide and glowing (WIND: the tell, a rattling hiss), then lunges and snaps; then its jaw is shut and its head down for REST seconds: the window.
##   DEATH   its legs buckle and it topples like a felled bird, the jaw wilting shut; the body sinks after a few seconds (snapstilt_view.gd).
## Spawn: Game.spawn_enemy({x, y, z, yaw}, {"kind": "snapstilt", "no_respawn": true}). y is the ground under it (a pool's floor in the water). Options: "ax" / "az" a beat to wade, else it wanders
## WANDER metres round where it was put; "water_y" the surface of the pool it stands in (else world.water.at(), else dry ground): only the view uses it (splashes, wet steps).
## Squad numbers: shoot_ring is the ring it stalks on (5-7 m: RobotSquad.pick_spot keeps it 5 m or more out); it never shoots (ai.s_min).

const HP := 55.0               # fodder, a little tougher since 2026-11-28 (user; it was 45): four rifle rounds, one Jawbreaker shot, two blade cuts (the basic robot has 60, a Taken 55, a maintenance spider 30)
const DMG := 15.0              # moderate (a Taken's lunge does 14, a robot's swing 22)
const BODY_R := 0.45           # the stilts are thin, but the jaw and the knot are what you shoot at
const BODY_H := 2.45           # to the top of the head (Prog is 1.8)
const REACH := 2.3             # the stem is long: it snaps from further out than a robot swings (2.15)
const WIND := 0.42             # the tell: reared up, jaw wide, the rattle
const STRIKE := 0.28
const STRIKE_HIT := 0.1        # the jaw shuts this long into the strike
const LUNGE := 6.5             # the body darts in with the head (m/s for LUNGE_T: about 0.8 m with the slide after)
const LUNGE_T := 0.13
const REST := 0.8              # jaw shut, head down: the window to punish
const WADE := 0.55             # alone in its pool
const STRUT := 1.7             # the squad's walk (shifting about on its spot)
const SPRINT := 5.2            # its run (a squad push runs RobotSquad.RUSH x this: 6.7, a little above Prog's 6.2)
const NOTICE := 16.0
const FEEL := 4.5
const PACK := 24.0             # one that sees you tells every Snapstilt this near
const WANDER := 3.5
const STALK := Vector2(5.0, 7.0)

var snapstilt := true          # audio/creature_audio.gd: its own clips (the view plays them), never the rendered bank or a robot's beeps
var plant := true              # fx/fx.gd: sap and a squelch when hit, no sparks, clang or smoking wreck
var water_y := NAN             # spawn "water_y"
var snapped := false           # the last snap connected (the view)
var wander_to := Vector2.ZERO
var wander_t := 0.0
## RISE (levels/swamp/sw_fights.gd, 2026-11-29): a reinforcement comes up out of the water or the mud where you can see it, never popping into being. While `rise` counts down it
## climbs out (the view sinks the whole plant RISE_DEPTH under and lifts it), shakes itself off and is already looking at you; it does nothing else until it is up.
const RISE_T := 1.05
const RISE_DEPTH := 2.7
var rise := 0.0


## how far under the surface the rising plant still is (the view)
func rise_sink() -> float:
	var u := clampf(rise / RISE_T, 0.0, 1.0)
	return RISE_DEPTH * u * u * (3.0 - 2.0 * u)


func _init(w: World, p_id: int, p_x: float, p_z: float, p_y: float, o: Dictionary = {}) -> void:
	ai = AiTable.new()
	ai.hp = HP
	ai.r = BODY_R
	ai.h = BODY_H
	ai.walk = STRUT
	ai.run = SPRINT
	ai.accel = 9.0
	ai.alert_delay = randf_range(0.3, 0.6)
	ai.reach = REACH
	ai.m_wind = WIND
	ai.m_act = STRIKE
	ai.m_hit = STRIKE_HIT
	ai.m_rec = REST
	ai.m_dmg = DMG
	ai.s_min = 1e9                 # no shot
	ai.s_max = 0.0
	ai.flinch = 0.18
	ai.flinch_cd = 0.25
	ai.stagger = 0.55
	ai.stagger_immune = 1.5
	ai.poise_max = 40.0
	super._init(w, p_id, p_x, p_z, p_y, o)
	name = "SNAPSTILT"
	bark_set = {}
	speech = false
	mute = true
	squad_ai = true                # (Robot sets it only for plain robots)
	shoot_ring = randf_range(STALK.x, STALK.y)
	r = BODY_R
	h = BODY_H
	max = HP
	hp = HP
	var spec: Dictionary = o.get("spawn", {})
	if spec.has("water_y"):
		water_y = float(spec["water_y"])
	if spec.has("hp"):
		max = float(spec["hp"])
		hp = max


func reset(first: bool) -> void:
	super.reset(first)
	snapped = false
	wander_to = Vector2(hx, hz)
	wander_t = 0.0


## It knows where you are. spread: it saw you itself and tells the pack (the ones it tells do not tell again).
func wake(spread: bool) -> void:
	if dead or not (state == &"idle" or state == &"return" or state == &"search"):
		return
	var P := E.P if E != null else null
	if P != null:
		_know(P.x, P.z)
		seen_t = 0.0
	alert_why = "sight" if spread else "pack"
	set_(&"alert")
	if not spread:
		state_t = -randf_range(0.1, 0.6)      # each after a beat of its own, so a pack does not start as one
		return
	for o: Robot in E.robots:      # (only its own pack, 2026-12-01: in the swamp one site's alarm woke the next site's guards, and that site woke the next)
		if o is Snapstilt and o != self and not o.dead and U.hyp(o.x - x, o.z - z) < PACK and absf(o.y - y) < 5.0 and _same_zone(o):
			(o as Snapstilt).wake(false)


## the same level zone (a swamp site), or no zones at all
func _same_zone(o: Robot) -> bool:
	if zone == null or o.zone == null:
		return zone == null and o.zone == null
	return is_equal_approx(float(zone["x"]), float(o.zone["x"])) and is_equal_approx(float(zone["z"]), float(o.zone["z"]))


func update(dt: float, en: Enemies, P: Player) -> void:
	E = en
	if rise > 0.0 and not dead:
		rise = maxf(0.0, rise - dt)
		vx = 0.0
		vz = 0.0
		if P != null:
			_face(dt, atan2(P.x - x, P.z - z), 6.0)
		if rise > 0.0:
			bx = x
			bz = z
			return
		if P != null and not P.dead:      # up: it knows where you are
			_know(P.x, P.z)
			seen_t = 0.0
			alert_why = "called"
			set_(&"alert")
	if not dead and P != null and not P.dead and state == &"idle" and Config.ai_freeze == 0 and not dev_passive:
		var d := U.hyp(P.x - x, P.z - z)
		if absf(P.y - y) < 4.0 and (d < FEEL or (d < NOTICE and _look(dt, P, false))):
			wake(true)
	super.update(dt, en, P)


## Alone: wades its beat if it has one, else to a new spot near home now and then.
func _patrol(dt: float) -> void:
	if pause > 0.0:
		pause -= dt
		_go(dt, 0.0, 0.0, true)
		scan_t += dt
		return
	var to := patrol[wp] if patrol.size() >= 2 else wander_to
	wander_t += dt
	if U.hyp(to.x - x, to.y - z) < 0.45 or wander_t > 9.0:      # (WADE is under _go's stuck check: a spot it cannot reach is given up on a timer)
		wander_t = 0.0
		pause = randf_range(1.6, 4.5)
		if patrol.size() >= 2:
			wp = 1 - wp
		else:
			for k in 6:
				var a := randf() * TAU
				var rr := randf_range(1.2, WANDER)
				var c := Vector2(hx + sin(a) * rr, hz + cos(a) * rr)
				if not world.blocked(c.x, c.y, y, ai.h, ai.r, ai.step) and absf(world.ground_height(c.x, c.y, ai.r, y + ai.step) - y) < 0.5:
					wander_to = c
					break
		return
	_go(dt, _steer(to.x, to.y), WADE, false)
	_face(dt, atan2(vx, vz), 2.6)


## The snap: the body darts in behind the head, the jaw shuts once at STRIKE_HIT.
func _attack(dt: float, P: Player, dx: float, dz: float, dist: float) -> void:
	if atk != &"melee":
		super._attack(dt, P, dx, dz, dist)
		return
	a_u = minf(1.0, state_t / ai.m_act)
	var room := dist - (BODY_R + Config.radius + 0.4)      # the head does the reaching: the body stops short of him (it used to end up inside him)
	if state_t <= dt * 1.5 and room > 0.0:      # the first frame of the strike: away it goes, no ramp
		vx = sin(yaw) * LUNGE
		vz = cos(yaw) * LUNGE
	var f := LUNGE if state_t < LUNGE_T and room > 0.0 else 0.0
	if room <= 0.0:
		vx = 0.0
		vz = 0.0
	_go(dt, yaw, f, f == 0.0)
	if not hit_done and state_t >= ai.m_hit:
		hit_done = true
		var fc := absf(U.wrap_angle(atan2(dx, dz) - yaw))
		var dy := P.y - y
		var ok := not P.dead and dist <= ai.reach + Config.radius and fc < 0.8 and dy > -0.9 and dy < 1.7      # (it snaps at the chest: a low jump does not clear it, a full one does)
		if ok:
			var dd := dist if dist > 0.01 else 1.0
			var L := maxf(0.01, dist - 0.2)
			ok = world.ray_clear(x, y + 1.3, z, dx / dd, 0.0, dz / dd, L, 0.05) >= L - 0.05
		snapped = ok
		E.push({"t": "robot_atk", "id": id, "kind": "melee", "ph": "hit" if ok else "miss", "x": x + sin(yaw) * 1.7, "y": y + 1.3, "z": z + cos(yaw) * 1.7})
		if ok:
			E.c.hurt_player(P, DMG, x, z, "melee")
	if state_t >= ai.m_act:
		set_(&"recover")


func _die() -> void:
	super._die()
	corpse_t = 9.0
	snapped = false
