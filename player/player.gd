class_name Player
extends RefCounted
## The player's movement simulation, ported statement for statement from the three.js game's Player class (index.html player.js):
## same sub-steps, same numbers, same order, so the feel carries over. Pure simulation: no nodes. The view reads this every frame.

## In a crawlspace: crouch held, no jumping or aiming (JS crawl.js btn).
class CrawlInput:
	var src: Variant = null
	var crouch := Inp.Btn.new()
	var off := Inp.Btn.new()
	var move: Inp.Stick:
		get:
			return src.move
	func _init() -> void:
		crouch.held = true
	func btn(n: StringName) -> Inp.Btn:
		if n == &"crouch":
			return crouch
		if n == &"jump" or n == &"ads":
			return off
		return src.btn(n)

## Rooted by a move (JS levels/kame-lab/level.js rootBtn): no walking, jumping, crouching, sprinting, strafing or attacking.
class RootedInput:
	var src: Variant = null
	var off := Inp.Btn.new()
	var still := Inp.Stick.new()
	var move: Inp.Stick:
		get:
			return still
	func btn(n: StringName) -> Inp.Btn:
		if n == &"jump" or n == &"crouch" or n == &"sprint" or n == &"strafe" or n == &"attack":
			return off
		return src.btn(n)

const SUBSTEP := 1.0 / 90.0
const WALL_DIRS: Array[Vector2] = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]

## Config.wall_jump (2026-11-22, new, not from the JS): airborne against a kickable wall (World.kickable), he slides down it slowly; jump kicks him off up and away. Two facing walls make a chimney.
class WallSlide:
	var nx := 0.0   # into the wall
	var nz := 0.0
	var t := 0.0
	var lost := 0.0
	var away := 0.0   # the stick pulled off the wall this long

class WallRun:
	var nx := 0.0   # into the wall
	var nz := 0.0
	var tx := 0.0   # run direction
	var tz := 0.0
	var sp := 0.0
	var t := 0.0
	var lost := 0.0
	var side := 1.0

class Pole:
	var p: Dictionary
	var th := 0.0
	var w := 0.0
	var along := 0.0
	var sgn := 1.0
	var lc := 1.0
	var ox := 0.0
	var oy := 0.0
	var oz := 0.0
	var ovx := 0.0
	var ovy := 0.0
	var ovz := 0.0

class Ledge:
	var t := 0.0     # the lip's height (JS L.T)
	var fx := 0.0
	var fz := 0.0
	var x0 := 0.0
	var z0 := 0.0
	var y0 := 0.0
	var fwd := -1.0  # how far along f the pull-up carries him (-1: radius + 0.15, a lip right at the wall)
	var ref := -INF  # the top's height under his hands when last looked at (_ledge_follow: a lip that moves carries him); -INF: not followed (a ladder's head)
	var rev := false  # played backwards: over the edge from the top and down onto `then` (a ladder)
	var then: World.Ladder = null

## JS P.factoryInteraction: a level's workstation pose (office operator, warehouse workstations)
class FactoryInteraction:
	var weight := 0.0
	var settle_vx := 0.0
	var settle_vz := 0.0
	var target := Vector3.ZERO
	var active := false

var world: World
var x := 0.0
var y := 0.0
var z := 0.0
var yaw := 0.0
var vx := 0.0
var vy := 0.0
var vz := 0.0
var grounded := true
var crouching := false
var strafing := false
var sprinting := false
var pad_sprint := false
var h := 1.8
var coyote_t := 0.0
var buffer_t := 0.0
var land_t := 0.0
var air_jump := false
var jumping := false
var wall_run: WallRun = null
var wall_cd := 0.0
var wall_slide: WallSlide = null
var wall_lock := 0.0          # just kicked off a wall: the stick does not steer this long, so the kick carries
var kick_n := Vector2.ZERO    # the wall last kicked off (into it) and its plane: that wall can't be caught again until he lands or catches another
var kick_p := INF
var pole: Pole = null
var pole_cd := 0.0
var jet_on := false
var jetting := false
var jet_fuel := 0.0
var gliding := false          # the cap glide (Config.glide_speed > 0: THE DOZING HILLS)
var glide_yaw := 0.0          # the way the glide is carrying him: the stick turns this slowly, the body follows and banks
var glide_v := 0.0            # its speed along the ground now: what he took off with, easing to Config.glide_speed
var glide_w := 0.0            # how fast the heading is turning (rad/s, + = to his left): the animator's bank
var glide_t := 0.0            # since the propeller caught him (the sag at the start)
var hovered := false          # this airtime's one hover is spent
var hover_t := 0.0            # since the hover's lift began (the animator's flutter)
var flip := -1.0             # -1 idle, else 0..1 progress of an aerial flip
var flip_type := &"front"     # front (double jump) | back | side_l | side_r (strafe jumps)
var flip_len := 0.62
var mode := &"normal"         # normal | hang | pull | pole | swim | ladder
var mode_t := 0.0
var ledge: Ledge = null
var swim_s: Variant = null    # surface height under you (null = none)
var swim_bob := 0.0
var swim_ph := 0.0
var swim_ring := 0.0
var splash_k := 0.0
var under := false            # swimming under the water (2026-11-29: _under_step)
var under_t := 0.0
var air := 1.0                # breath left, 1 = full (Config.breath seconds of it)
var drown_t := 0.0
var drown_hit := 0.0          # drowning damage waiting for Game to deal it (Combat owns hurting him)
var gasp := 0.0               # how hard he gasped breaking the surface (0..1: how short of air he was)
var swim_pitch := 0.0         # the body's pitch along its swim, + nose down (the animator lies him along it)
var kick_t := 9.0             # since the last kick under water
var wade := 0.0               # depth of the water he stands in (0: dry or not walking)
var cam_pitch := 0.0          # the camera's pitch, + looking down (Game sets it before update: under water he swims where it looks)
var ladder: World.Ladder = null
var lad_ph := 0.0             # rung cycle: one cycle = two rungs (left hand, right hand); runs backwards going down
var lad_v := 0.0              # climbing speed, + up
var lad_slide := false        # sliding down the rails (sprint held going down)
var lad_cd := 0.0             # just let go of one: no grabbing another yet
var ledge_cd := 0.0           # just let go of a ledge: no catching it again yet
var hang_v := 0.0             # shimmy speed along the ledge, + to his right
var hang_ph := 0.0            # shimmy cycle (hand over hand)
var hang_away := 0.0          # how long the stick has been held away from the wall while hanging
var hop_cd := 0.0
var last_jump := &""          # jump | high | double | coyote | wall | jet | pole | ladder | back | side_l | side_r
var land_impact := 0.0
var land_dur := 0.44
var slamming := false
var slam_drop := false
var slam_t := 0.0
var slam_u := 0.0
var slam_req := false
var slam_cd := 0.0
var slam_hit: Variant = null  # Vector3 where a hammer fist landed, consumed by combat
var events: Array[StringName] = []
var ads := false
var aiming := false
var punching := false
var punch_face: Variant = null  # yaw the body turns to while punching, or null
var punch_stage := 0
var punch_u := 0.0
var blade_armed := false        # the sword is in hand (combat/blade_sim.gd): no ADS
var melee_on := false           # a sword swing is playing: it sets the velocity and facing below, the stick does not steer
var melee_vx := 0.0
var melee_vz := 0.0
var melee_yaw := 0.0
var melee_no_jump := false      # too early in the swing to jump out of it
var recoil := 0.0
var ix := 0.0                 # impulse (a knockback), decays
var iz := 0.0
var slow_t := 0.0
var slow_mul := 1.0
var stun_t := 0.0
var armed := false
var weapon_idx := -1
var aim_pitch := 0.0
var aim_yaw := 0.0
var long_j := false
var long_spd := 0.0
var ldx := 0.0
var ldz := 0.0
var leap_cd := 0.0
var scoped := false
var scope_fov := 0.0
var rl_on := false            # reload state, written by combat, read by the animator
var rl_kind := ""
var rl_dur := 0.0
var rl_u := 0.0
var rl_ph := ""
var rl_pu := 0.0
var rl_n := -1
var rl_empty := false
var rooted := false            # a move holds him where he stands (KAME LAB)
var _rooted_inp := RootedInput.new()
var crouch_hide := false      # a level or cutscene hides the equipped gun
var crawl_contains := Callable()    # levels/_kit/crawl.gd: func(player) -> bool, the volume of its crawlspaces
var crawl_active := false
var _crawl_inp := CrawlInput.new()
var factory_interaction: FactoryInteraction = null   # a machine being worked by hand (the animator reaches for it)

var god := false              # the console's god mode: Combat.hurt_player ignores every hit
var is_ai_clone := false      # this state belongs to an AI ally (it wears no suit, its events say so)
var clone_id := 0

# survive reset() (falling out of the world must not heal)
var max_hp := 100.0
var hp := 100.0
var dead := false
var dead_t := 0.0
var invuln := 0.0
var regen_t := 0.0
var fall_dir := -1.0
var max_mana := 100.0
var mana := 100.0
var mana_t := 0.0
var power_aim := false
var lock_on := false        # Combat's hip-fire auto-aim holds an enemy (set each frame before the player moves)
var lock_yaw := 0.0         # heading to it: while shooting he faces it instead of the camera
var shield := 0.0
var shield_max := -1.0
var shield_t := 0.0
var shield_delay := 8.0
var shield_rate := 10.0
var shield_col := ""
var shield_hex := 0
var shield_rech := false


func _init(w: World) -> void:
	world = w
	if w != null:      # (no world: a posed figure for the Animator, like the JS menu scene's plain object)
		reset()


func respawn() -> void:
	reset()
	hp = max_hp
	dead = false
	dead_t = 0.0
	invuln = 2.5
	regen_t = 0.0
	mana = max_mana
	power_aim = false
	shield = maxf(0.0, shield_max)
	shield_t = 0.0
	shield_rech = false


func reset() -> void:
	var s := world.spawn
	x = s.x
	y = s.y
	z = s.z
	yaw = s.yaw
	lock_on = false
	vx = 0.0
	vz = 0.0
	vy = 0.0
	grounded = true
	crouching = false
	strafing = false
	sprinting = false
	pad_sprint = false
	h = Config.height
	coyote_t = 0.0
	buffer_t = 0.0
	land_t = 0.0
	air_jump = false
	jumping = false
	wall_run = null
	wall_cd = 0.0
	wall_slide = null
	wall_lock = 0.0
	kick_p = INF
	pole = null
	pole_cd = 0.0
	jet_on = false
	jetting = false
	jet_fuel = 0.0
	gliding = false
	glide_v = 0.0
	glide_w = 0.0
	glide_t = 0.0
	hovered = false
	flip = -1.0
	flip_type = &"front"
	flip_len = Config.flip_dur
	mode = &"normal"
	mode_t = 0.0
	ledge = null
	swim_s = null
	under = false
	air = 1.0
	drown_hit = 0.0
	swim_bob = 0.0
	swim_ph = 0.0
	swim_ring = 0.0
	splash_k = 0.0
	ladder = null
	lad_ph = 0.0
	lad_v = 0.0
	lad_slide = false
	lad_cd = 0.0
	ledge_cd = 0.0
	hang_v = 0.0
	hang_ph = 0.0
	hang_away = 0.0
	hop_cd = 0.0
	last_jump = &""
	land_impact = 0.0
	land_dur = 0.44
	slamming = false
	slam_drop = false
	slam_t = 0.0
	slam_u = 0.0
	slam_req = false
	slam_cd = 0.0
	slam_hit = null
	events = []
	ads = false
	aiming = false
	punching = false
	punch_face = null
	punch_stage = 0
	punch_u = 0.0
	blade_armed = false
	melee_on = false
	melee_vx = 0.0
	melee_vz = 0.0
	melee_no_jump = false
	recoil = 0.0
	ix = 0.0
	iz = 0.0
	slow_t = 0.0
	slow_mul = 1.0
	stun_t = 0.0
	armed = false
	weapon_idx = -1
	aim_pitch = 0.0
	aim_yaw = 0.0


## how far through the pull-up he is, 0..1 (0 while hanging; runs backwards when climbing over the edge down onto a ladder)
func pull_u() -> float:
	if mode != &"pull":
		return 0.0
	var u := clampf(mode_t / Config.pull_time, 0.0, 1.0)
	return 1.0 - u if ledge != null and ledge.rev else u


func speed() -> float:
	return sqrt(vx * vx + vz * vz)


## Advance one frame: split into sub-steps of at most 1/90 s; edges (pressed / released) only on the first. dead_input: JS DEAD_INPUT (dead, stunned: no stick, no buttons).
func update(dt: float, cam_yaw: float, dead_input: bool = false) -> void:
	dt = minf(dt, 0.05)
	var n := maxi(1, ceili(dt / SUBSTEP))
	var sd := dt / n
	for i in n:
		var inp: Variant = Inp.dead if dead_input else (Inp.full if i == 0 else Inp.sub)
		if rooted:
			_rooted_inp.src = inp
			inp = _rooted_inp
		step(sd, inp, cam_yaw)


## The same frame for an AI clone: its virtual controls instead of the player's (JS state.update(dt, input, heading)).
func update_with(dt: float, inp: Variant, sub: Variant, cam_yaw: float) -> void:
	dt = minf(dt, 0.05)
	var n := maxi(1, ceili(dt / SUBSTEP))
	var sd := dt / n
	for i in n:
		step(sd, inp if i == 0 else sub, cam_yaw)


## falling and about to land: a press now is a buffered ground jump, not a double jump
func _near_ground() -> bool:
	if vy >= 0.0:
		return false
	var g := world.ground_height(x, z, Config.radius, y)
	return g > -INF and g > y - 0.7


func can_stand() -> bool:
	return not world.blocked(x, z, y, Config.height, Config.radius, Config.step_up)


func step(dt: float, inp: Variant, cam_yaw: float) -> void:
	if mode != &"swim":
		under = false
		air = minf(1.0, air + dt / Config.breath_back)
	wade = 0.0      # how deep the water is round his legs, standing in it (2026-11-29: the drag below, and fx/underwater.gd's rings and splashes)
	if mode == &"normal" and world.water != null:
		var ws: Variant = world.water.call(&"at", x, z)
		if ws != null and float(ws) > y:
			wade = float(ws) - y
	if crawl_contains.is_valid():      # JS levels/_kit/crawl.js P.step
		crawl_active = crawl_contains.call(self) and grounded and not dead
		if crawl_active:
			buffer_t = 0.0
			crouch_hide = true
			_crawl_inp.src = inp
			inp = _crawl_inp
		else:
			crouch_hide = false
	var C := Config
	var W := world
	var b_jump: Inp.Btn = inp.btn(&"jump")
	var b_crouch: Inp.Btn = inp.btn(&"crouch")
	var b_sprint: Inp.Btn = inp.btn(&"sprint")
	var b_ads: Inp.Btn = inp.btn(&"ads")
	var b_strafe: Inp.Btn = inp.btn(&"strafe")
	var b_l3: Inp.Btn = inp.btn(&"l3")
	slow_t = maxf(0.0, slow_t - dt)
	stun_t = maxf(0.0, stun_t - dt)
	buffer_t = maxf(0.0, buffer_t - dt)
	coyote_t = maxf(0.0, coyote_t - dt)
	wall_cd = maxf(0.0, wall_cd - dt)
	pole_cd = maxf(0.0, pole_cd - dt)
	land_t = maxf(0.0, land_t - dt)
	slam_cd = maxf(0.0, slam_cd - dt)
	lad_cd = maxf(0.0, lad_cd - dt)
	ledge_cd = maxf(0.0, ledge_cd - dt)
	if b_jump.pressed:
		buffer_t = C.jump_buffer
	ads = b_ads.held and armed and mode == &"normal" and not power_aim and not blade_armed     # power mode: the gun is lowered, no ADS / scope (nor with the sword)
	strafing = b_strafe.held and not ads

	if mode != &"normal":
		slamming = false
		jet_on = false
		jetting = false
		gliding = false
		glide_w = 0.0
		wall_run = null
		wall_slide = null
		wall_lock = 0.0
		if mode == &"swim":
			_swim_step(dt, inp, cam_yaw)
		elif mode == &"ladder":
			_ladder_step(dt, inp)
		elif mode == &"pole":
			_pole_step(dt, inp, cam_yaw)
		else:
			_ledge_step(dt, inp, cam_yaw)
		return

	# ---- crouch (hold). Can't stand up under a low ceiling. ----
	if b_crouch.held and grounded:
		crouching = true
	elif crouching and (not b_crouch.held or not grounded) and can_stand():
		crouching = false
	h = C.crouch_height if crouching else C.height

	# ---- sprint: Shift holds it on keyboard; L3 toggles on pad. Both stop for strafe, crouch and ADS. ----
	if pad_sprint and not sprinting and not b_sprint.held:
		pad_sprint = false    # external cancel (reload, weapon swap, slam)
	var m: Inp.Stick = inp.move
	if b_l3.pressed:
		if pad_sprint:
			pad_sprint = false
		elif m.mag > 0.3 and not strafing and not crouching:
			pad_sprint = true
	var sprint_blocked := m.mag < 0.2 or strafing or crouching or punching or ads or melee_on
	if sprint_blocked:
		pad_sprint = false
	sprinting = not sprint_blocked and (pad_sprint or b_sprint.held)

	# ---- desired horizontal velocity (camera relative) ----
	var sy := sin(cam_yaw)
	var cy := cos(cam_yaw)
	var dx := sy * m.y + (-cy) * m.x
	var dz := cy * m.y + sy * m.x
	var mag := m.mag
	var drag_k := 1.0 - C.wade_drag * smoothstep(0.15, 1.15, wade) if grounded else 1.0      # wading: the deeper, the slower (knee deep a little, chest deep a lot)
	var spd := drag_k * C.run_speed * (C.strafe_speed_mult if strafing else 1.0) * (C.crouch_speed_mult if crouching else 1.0) * (C.sprint_speed_mult if sprinting else 1.0) * (0.5 if punching else 1.0) * (slow_mul if slow_t > 0.0 else 1.0) * (C.ads_speed_mult if ads else 1.0)
	var tx := dx * spd
	var tz := dz * spd
	var t_mag := sqrt(tx * tx + tz * tz)

	leap_cd = maxf(0.0, leap_cd - dt)
	# ---- wall run: airborne, fast, pushing into a wall => run along it (timed); A kicks off and refunds the air jump ----
	if C.wall_run > 0:
		_wall_run_step(dt, dx, dz, mag, b_crouch)
	# ---- wall jump: slide down a kickable wall, A kicks off it ----
	wall_lock = maxf(0.0, wall_lock - dt)
	if C.wall_jump > 0:
		_wall_slide_step(dt, dx, dz, mag, b_crouch)
	# ---- jumping ----
	var can_ground := grounded or coyote_t > 0.0
	if wall_slide != null and buffer_t > 0.0 and not ads:
		_wall_kick()
	elif wall_run != null and b_jump.pressed:
		var w := wall_run
		var run := maxf(w.sp, C.run_speed) * 0.75
		vx = w.tx * run - w.nx * C.wall_kick
		vz = w.tz * run - w.nz * C.wall_kick
		vy = C.jump_vel * 1.25
		wall_run = null
		wall_cd = 0.35
		air_jump = true
		jumping = true
		buffer_t = 0.0
		flip = -1.0
		last_jump = &"wall"
		events.append(&"wall_kick")
		yaw = atan2(vx, vz)
	elif buffer_t > 0.0 and can_ground and not melee_no_jump:
		# crouch + jump: standing still = straight-up high jump; moving = low, long, fast gap leap
		var cr_j := crouching and grounded and not ads
		var mov := m.mag > 0.2 or sqrt(vx * vx + vz * vz) > 0.6
		var leap := cr_j and mov and leap_cd <= 0.0
		var high := cr_j and not mov
		vy = C.jump_vel * (1.15 if leap else (C.high_jump_mult if high else 1.0))
		last_jump = &"high" if high else (&"jump" if grounded else &"coyote")
		if leap:
			leap_cd = 99.0
		long_j = leap
		long_spd = C.run_speed * 1.5
		if leap:
			var lx := dx
			var lz := dz
			if sqrt(lx * lx + lz * lz) < 0.05:
				lx = sin(yaw)
				lz = cos(yaw)
			var dl := sqrt(lx * lx + lz * lz)
			if dl == 0.0:
				dl = 1.0
			vx = lx / dl * long_spd
			vz = lz / dl * long_spd
			ldx = lx / dl
			ldz = lz / dl
		# strafe jumps: sideways 360 flips left / right, backflip when pushing back (facing stays locked)
		var aerial := &""
		if (strafing or aiming) and not high and not ads and m.mag > 0.4:     # strafing OR hip-firing
			var back := -m.y
			var side := absf(m.x)
			if back > 0.5 and back >= side:
				aerial = &"back"
			elif side > 0.5 and side > m.y:
				aerial = &"side_l" if m.x < 0.0 else &"side_r"
		grounded = false
		coyote_t = 0.0
		buffer_t = 0.0
		jumping = true
		air_jump = not high     # the crouch high jump is a committed jump: no double jump
		flip = -1.0
		land_t = 0.0
		if aerial != &"":
			flip = 0.0
			flip_type = aerial
			flip_len = C.aerial_flip_dur
			jumping = false
			air_jump = false
			last_jump = aerial
		events.append(last_jump)
		if crouching and can_stand():
			crouching = false
		h = C.crouch_height if crouching else C.height
	elif b_jump.pressed and not ads and not slamming and not grounded and air_jump and coyote_t <= 0.0 and not _near_ground() and C.jet_fuel > 0.0:
		# jetpack equipped: the second tap lights it instead of the double jump (one tank per airtime, refilled only by landing)
		air_jump = false
		jet_on = true
		jetting = true
		jet_fuel = C.jet_fuel
		jumping = false
		flip = -1.0
		buffer_t = 0.0
		vy = maxf(vy, C.jet_boost)
		last_jump = &"jet"
		events.append(&"jet")
	elif b_jump.pressed and not ads and not slamming and not grounded and air_jump and coyote_t <= 0.0 and not _near_ground() and not _kick_wall_near():
		vy = C.jump_vel * C.double_jump_mult
		air_jump = false
		jumping = true
		flip = 0.0
		flip_type = &"front"
		flip_len = C.flip_dur
		buffer_t = 0.0
		last_jump = &"double"
		events.append(&"double")
	# ---- jetpack burn: hold A while fuel lasts; letting go saves what is left until you land ----
	if jet_on:
		jetting = not grounded and not slamming and b_jump.held and jet_fuel > 0.0
		if jetting:
			jet_fuel = maxf(0.0, jet_fuel - dt)
			vy = minf(vy + C.jet_accel * dt, maxf(vy, C.jet_max_rise))
		if grounded:
			jet_on = false
	else:
		jetting = false
	# ---- the cap glide (Config.glide_speed > 0): falling after the double jump with A held (or pressed again), the propeller holds him up; it lasts until he lands.
	# A fresh press while gliding is the hover, once per airtime: a short lift at the end of a long glide. Crouch lets go.
	# (2026-11-30, the user: "a good bit of weight to it similar to when you glide with clank in ratchet and clank". It catches him with the speed and the heading he had,
	# instead of putting him on a set speed at once: glide_yaw, glide_v, the horizontal and vertical parts below.) ----
	hover_t += dt
	if C.glide_speed > 0.0 and not grounded and not slamming and not jetting and wall_run == null and wall_slide == null:
		if gliding:
			if b_jump.pressed and not hovered:
				hovered = true
				hover_t = 0.0
				vy = maxf(vy, C.hover_vel)
				events.append(&"hover")
			elif b_crouch.pressed:
				gliding = false
				events.append(&"glide_end")
		elif not air_jump and vy < 0.0 and (b_jump.held or b_jump.pressed) and last_jump != &"high" and not _near_ground():
			gliding = true
			jumping = false
			var hv0 := sqrt(vx * vx + vz * vz)
			glide_yaw = atan2(vx, vz) if hv0 > 0.5 else yaw
			glide_v = clampf(hv0, C.glide_min, C.glide_speed * 1.25)
			glide_w = 0.0
			glide_t = 0.0
			events.append(&"glide")
	elif gliding:
		gliding = false
		events.append(&"glide_end")
	if grounded:
		hovered = false
	if not gliding:
		glide_w = 0.0
	# variable height: let go of A early => cut the rise
	if jumping and not b_jump.held and not long_j and vy > C.jump_cut_vel:
		vy = C.jump_cut_vel
		jumping = false
	if vy <= 0.0:
		jumping = false
	if flip >= 0.0:
		flip += dt / flip_len
		if flip >= 1.0:
			flip = -1.0

	# ---- hammer fist (melee during a double jump): hang with raised hands, then dive and smash the ground ----
	if slam_req:
		slam_req = false
		if not grounded and last_jump == &"double" and not slamming and slam_cd <= 0.0:
			slamming = true
			slam_t = 0.0
			slam_drop = false
			jumping = false
			sprinting = false
			if flip >= 0.0:
				flip_len = 0.16     # finish the flip quickly and come upright
			vx *= 0.3
			vz *= 0.3
			events.append(&"slam_start")
	if slamming:
		slam_t += dt
		slam_u = minf(1.0, slam_t / C.slam_windup)
		if slam_t < C.slam_windup:
			vy = 0.9
		else:
			if not slam_drop:
				slam_drop = true
				events.append(&"slam_drop")
			vy = -C.slam_speed

	# ---- horizontal velocity ----
	var vm := sqrt(vx * vx + vz * vz)
	var rate: float
	if grounded:
		if t_mag < 0.01 or t_mag < vm - 0.6:
			rate = C.ground_decel * (C.strafe_accel_mult if strafing else 1.0)
		else:
			var cosv := (vx * tx + vz * tz) / (vm * t_mag) if vm > 0.1 else 1.0
			rate = C.ground_accel * (1.0 + (1.0 - cosv) * C.turn_boost) * (1.0 + (C.start_boost - 1.0) * clampf(1.0 - vm / 2.0, 0.0, 1.0)) * (C.strafe_accel_mult if strafing else 1.0)
	elif t_mag < 0.01:
		rate = C.air_drag
	else:
		var cos_a := (vx * tx + vz * tz) / (vm * t_mag) if vm > 0.1 else 1.0
		rate = C.air_accel * (1.0 + (1.0 - cos_a) * C.air_turn_boost)
	if grounded and long_j:
		long_j = false
		leap_cd = 1.0
	var ttx := tx
	var ttz := tz
	if wall_run != null:
		var w := wall_run
		ttx = w.tx * w.sp + w.nx * 1.5
		ttz = w.tz * w.sp + w.nz * 1.5
		rate = 45.0
	if wall_slide != null:
		ttx = wall_slide.nx * 1.5      # pressed lightly into the wall
		ttz = wall_slide.nz * 1.5
		rate = 40.0
	elif wall_lock > 0.0:
		ttx = vx                       # the kick carries: no steering yet
		ttz = vz
	if not grounded and long_j:
		rate = 7.0
		if t_mag < 0.01:
			ttx = vx
			ttz = vz
		else:
			var dl := sqrt(dx * dx + dz * dz)
			if dl == 0.0:
				dl = 1.0
			ttx = dx / dl * long_spd
			ttz = dz / dl * long_spd
	elif not grounded and last_jump == &"high":
		ttx = tx * 0.15
		ttz = tz * 0.15
		rate = 30.0
	if jetting:
		rate *= C.jet_air
	if gliding:
		# The glide carries him on along its heading and never stops in the air. With weight (2026-11-30; it used to pull the velocity straight at stick x glide_speed):
		# the stick turns the HEADING, at glide_turn at most, and the turn itself eases in and out (glide_w, which the animator banks him by); the speed is the one he
		# took off with, easing to glide_speed; pulling back against the heading flares it down while he comes round.
		var tw := 0.0
		var cruise := C.glide_speed
		if mag > 0.15:
			var err := U.wrap_angle(atan2(dx, dz) - glide_yaw)
			if absf(err) > 2.7 and absf(glide_w) > 0.2:      # straight back: keep coming round the way he already is
				err = absf(err) * signf(glide_w)
			tw = clampf(err * 2.2, -1.0, 1.0) * C.glide_turn * minf(1.0, mag * 1.4)
			cruise *= 1.0 - C.glide_flare * clampf(-cos(err), 0.0, 1.0) * minf(1.0, mag * 1.4)
		glide_w = U.damp(glide_w, tw, C.glide_bank_k, dt)
		glide_yaw = U.wrap_angle(glide_yaw + glide_w * dt)
		glide_v = move_toward(glide_v, cruise, (C.glide_accel if glide_v < cruise else C.glide_brake) * dt)
		ttx = sin(glide_yaw) * glide_v
		ttz = cos(glide_yaw) * glide_v
		rate = 400.0
	var ex := ttx - vx
	var ez := ttz - vz
	var el := sqrt(ex * ex + ez * ez)
	var maxd := rate * dt
	if el <= maxd:
		vx = ttx
		vz = ttz
	else:
		vx += ex / el * maxd
		vz += ez / el * maxd
	if melee_on and grounded:                    # a sword swing: its lunge is the whole ground speed (BladeSim)
		vx = melee_vx
		vz = melee_vz

	# ---- facing ----
	if wall_run != null:
		yaw = U.damp_angle(yaw, atan2(wall_run.tx, wall_run.tz), 22.0, dt)
	elif wall_slide != null:
		yaw = U.damp_angle(yaw, atan2(-wall_slide.nx, -wall_slide.nz), 18.0, dt)     # back to the wall, looking where the kick goes
	elif wall_lock > 0.0:
		pass
	elif melee_on:
		yaw = melee_yaw                          # (BladeSim turns him with its own spring)
	elif punch_face != null:
		yaw = U.damp_angle(yaw, float(punch_face), 34.0, dt)
	elif strafing or aiming:
		var face := lock_yaw if (aiming and lock_on) else cam_yaw                       # an auto-aim lock turns him to the enemy he is shooting
		yaw = U.damp_angle(yaw, face, 48.0 if aiming else C.strafe_turn_k, dt)    # shooting from the hip squares him up to the camera
	elif gliding:
		yaw = U.damp_angle(yaw, glide_yaw, 12.0, dt)      # he faces the way the glide carries him, not the stick (the stick only turns the glide)
	elif mag > 0.12:
		var ht := atan2(dx, dz)
		var hd := absf(U.wrap_angle(ht - yaw))    # bigger heading error => faster turn, so pivots stay crisp
		yaw = U.damp_angle(yaw, ht, (C.turn_k if grounded else C.air_turn_k) * (1.0 + C.turn_snap * hd / PI), dt)

	# ---- horizontal move, axis separated ----
	var r := C.radius
	ix *= exp(-9.0 * dt)
	iz *= exp(-9.0 * dt)
	var nx := x + (vx + ix) * dt
	var bumped := false
	if not W.blocked(nx, z, y, h, r, C.step_up):
		x = nx
	else:
		vx = 0.0
		bumped = true
	var nz := z + (vz + iz) * dt
	if not W.blocked(x, nz, y, h, r, C.step_up):
		z = nz
	else:
		vz = 0.0
		bumped = true
	if bumped and W.blocked(x, z, y, h, r, C.step_up):
		_unwedge(dt)
	if bumped and gliding:
		glide_v = move_toward(glide_v, C.glide_min, 30.0 * dt)      # a wall takes the glide's speed; it builds again once he is clear

	# ---- a ladder: walk or jump into one, or walk back over the edge at its head ----
	if lad_cd <= 0.0 and not slamming and not is_ai_clone and not W.ladders.is_empty() and _try_ladder(dx, dz, mag):
		return

	# ---- vertical ----
	var prev_y := y
	if grounded:
		var g := W.ground_height(x, z, r, y + C.step_up)
		if g > -INF and g >= y - C.step_down:
			y = g
			vy = 0.0
		else:
			grounded = false
			coyote_t = C.coyote
			air_jump = true
			jumping = false
	if not grounded:
		var gr := (0.0 if wall_run != null else (C.gravity_up * 0.6 if jetting else (C.gravity_up if vy > 0.0 else C.gravity_down))) * (C.apex_grav if (not slamming and absf(vy) < C.apex_vel) else 1.0)
		var v_new := maxf(-C.max_fall, vy - gr * dt)
		if gliding:
			# The cap holds him: gravity no longer pulls, a fall is taken up (at glide_catch, a moment, not at once) and becomes a steady, firm sink. As the propeller
			# catches him it has not bitten yet, so he sags under that sink for a moment (glide_sag, dying away over glide_bite) and then settles (2026-11-30; it
			# used to go straight to the sink). A hover's lift falls away gently, as before.
			glide_t += dt
			if vy > 0.0:
				v_new = vy - gr * 0.45 * dt
			else:
				var sink := C.glide_fall + C.glide_sag * exp(-glide_t / C.glide_bite)
				v_new = lerpf(vy, -sink, 1.0 - exp(-C.glide_catch * dt))
		if wall_slide != null and v_new < -C.wall_slide_speed:      # the hands and boot drag on the wall: a slow slide, caught quickly
			v_new = lerpf(v_new, -C.wall_slide_speed, 1.0 - exp(-14.0 * dt))
		var dy := (vy + v_new) * 0.5 * dt
		vy = v_new
		var head_old := y + h
		y += dy
		if dy > 0.0:
			var cb := W.ceiling(x, z, r, head_old, y + h)
			if not is_nan(cb):
				y = cb - h - 1e-3
				vy = minf(vy, 0.0)
				jumping = false
		else:
			var g2 := W.ground_height(x, z, r, maxf(prev_y, y + C.step_up))
			if g2 > -INF and y <= g2:
				land_impact = -vy
				y = g2
				vy = 0.0
				grounded = true
				flip = -1.0
				air_jump = false
				jumping = false
				wall_run = null
				wall_slide = null
				wall_lock = 0.0
				kick_p = INF
				if not slamming:      # heavy landings bleed speed
					var ld := 1.0 - C.land_drag * clampf((land_impact - 10.0) / 12.0, 0.0, 1.0)
					vx *= ld
					vz *= ld
				land_dur = C.land_dur * (0.8 + 0.5 * clampf(land_impact / 20.0, 0.0, 1.0))
				land_t = land_dur
				if slamming:
					slamming = false
					slam_drop = false
					slam_cd = 0.5
					land_impact = 30.0
					land_dur = 0.62
					land_t = 0.62
					slam_hit = Vector3(x, y, z)
					events.append(&"slam_land")
				events.append(&"land")
		if not grounded and not slamming:
			_try_ledge(dx, dz, mag)
	if C.pole_swing > 0 and not grounded and pole_cd <= 0.0 and not W.poles.is_empty():
		_try_pole()
	if W.water != null and mode == &"normal":
		var s: Variant = W.water.call(&"at", x, z)
		# (2026-11-28: walking down a bank into a pool he stayed grounded and walked on along the bottom under the water. Now past chest deep he swims; 1.25 sits under
		# the swim's own stand-up line, s - 1.1, so he does not flick between the two)
		# (2026-11-29: in the air it took only 0.25 under the surface, wherever he was: a jump in waist-deep water turned into a swim the moment he left the floor and again
		# on the way down. Now in the air the water has to be deep enough to swim in, as for walking in: its floor past the same 1.25)
		if s != null and y < float(s) - (1.25 if grounded else 0.25):
			var deep_enough := grounded
			if not grounded:
				var fl := W.ground_height(x, z, Config.radius, y + 0.05)
				deep_enough = fl == -INF or fl < float(s) - 1.25
			if deep_enough:
				_enter_water(float(s))
	if y < W.fall_reset_y:
		reset()


## Not in the port: he is inside something's side. Stepping slowly off a ledge, the ground lets go of him a little before the ledge's side stops counting as touching him, so he came down beside it wedged, every step
## blocked until he jumped. Now he is eased out to the nearest free spot.
func _unwedge(dt: float) -> void:
	for d: float in [0.03, 0.06, 0.1, 0.16, 0.24, 0.34, 0.46]:
		for k in 16:
			var a := TAU * float(k) / 16.0
			if not world.blocked(x + cos(a) * d, z + sin(a) * d, y, h, Config.radius, Config.step_up):
				var m := minf(d, 3.0 * dt)
				x += cos(a) * m
				z += sin(a) * m
				return


# ---------------- swimming (world.water: at(x, z) -> surface height | null, level, ladders: [{ x, z, fx, fz, top }]) ----------------
func _enter_water(s: float) -> void:
	var C := Config
	var k := clampf(-vy / 26.0, 0.0, 1.0)
	mode = &"swim"
	mode_t = 0.0
	flip = -1.0
	jumping = false
	air_jump = false
	long_j = false
	slamming = false
	slam_drop = false
	crouching = false
	h = C.height
	land_t = 0.0
	punching = false
	vy *= 0.55      # the water takes most of a fall at once
	vx *= 0.5
	vz *= 0.5
	swim_s = s
	splash_k = 0.2 + 0.8 * k
	swim_ring = 0.0
	events.append(&"splash")


## Swimming into a bank whose floor rises under you (2026-11-28, the swamp: you got stuck at every pool's edge). A swimmer only steps 5 cm, so a sloped floor coming up
## to meet the body stopped him short of where it is shallow enough to stand. Now a floor up to a step higher is climbed like a ramp, the body riding up on it until
## the ground test below stands him up. A wall or a quay is still a wall: only a floor that fits under a normal step is taken.
func _wade_up(px: float, pz: float, H: float, r: float) -> bool:
	var st := Config.step_up
	if world.blocked(px, pz, y, H, r, st):
		return false
	var g := world.ground_height(px, pz, r, y + st + 0.02)
	if g > -INF and g > y:
		y = g
		vy = maxf(vy, 0.0)
	return true


## in the water: stroke along the surface (camera relative, like running), bob on the swells, sink in and come back up after a plunge; swim into a ladder to climb out.
## UNDERWATER (2026-11-29, the user: "upgrade the swimming ... I also would like to add the ability to go underwater"). Camera-directed, the way modern swimmers do it (The Last of Us
## Part II, Horizon, Uncharted): under the water the stick swims along the camera, so looking down and pushing forward dives; jump rises and crouch sinks straight up and down;
## sprint is a kick, a surge you glide out of (with a short cooldown, so it has a rhythm); a slight buoyancy drifts you up when you stop. From the surface crouch duck-dives,
## and so does swimming forward while looking steeply down. Come up near the top, heading up, and you break the surface (a gasp if you were short of air).
## Air lasts Config.breath seconds and comes back at the surface; past it he drowns slowly (drown_hit: Game turns it into damage). Nothing on the HUD says so: bubbles, the
## picture darkening and pulsing (fx/underwater.gd) and his strain say it.
func _swim_step(dt: float, inp: Variant, cam_yaw: float) -> void:
	var C := Config
	var W := world
	var m: Inp.Stick = inp.move
	var r := C.radius
	var H := 1.6 if not under else 1.0      # the body's height in the water (low enough to pass under a pier deck; under water he lies along his stroke)
	mode_t += dt
	var sv: Variant = W.water.call(&"at", x, z) if W.water != null else null
	if sv == null:
		mode = &"normal"
		grounded = false
		swim_s = null
		under = false
		return    # carried off the edge of the water: fall as normal
	var s: float = sv
	swim_s = s
	var lvl: Variant = W.water.get(&"level")
	swim_bob = s - (float(lvl) if lvl != null else s)
	var rest := s - C.swim_float
	var deep := rest - y     # deep > 0: under the floating depth (just after a plunge)
	var sy := sin(cam_yaw)
	var cy := cos(cam_yaw)
	var dx := sy * m.y - cy * m.x
	var dz := cy * m.y + sy * m.x
	var mag := m.mag
	var b_l3: Inp.Btn = inp.btn(&"l3")
	var b_sprint: Inp.Btn = inp.btn(&"sprint")
	var b_jump: Inp.Btn = inp.btn(&"jump")
	var b_crouch: Inp.Btn = inp.btn(&"crouch")
	if b_l3.pressed:
		pad_sprint = not pad_sprint and mag > 0.3
	if mag < 0.2:
		pad_sprint = false
	sprinting = mag > 0.3 and (pad_sprint or b_sprint.held)
	kick_t += dt
	var floor_y := W.ground_height(x, z, r, y + 0.3)
	var room := s - (floor_y if floor_y > -INF else s - 50.0)      # how deep the water is here
	# ---- going under: crouch, or swimming forward with the camera pitched well down, where it is deep enough ----
	if not under and room > C.dive_room and mode_t > 0.25:
		var steep := cam_pitch > 0.75 and m.y > 0.5
		if b_crouch.pressed or steep:
			under = true
			under_t = 0.0
			vy = minf(vy, -C.dive_v)
			swim_pitch = 0.9
			events.append(&"dive")
	if under:
		_under_step(dt, inp, cam_yaw, s, room, floor_y, b_jump, b_crouch, b_sprint)
		return
	air = minf(1.0, air + dt / C.breath_back)
	# ---- horizontal: a slow push up to stroke speed, a long glide when you stop ----
	var sp := (C.swim_sprint if sprinting else C.swim_speed) * (0.45 if deep > 0.5 else 1.0) * (slow_mul if slow_t > 0.0 else 1.0)
	var tx := dx * sp
	var tz := dz * sp
	var tm := sqrt(tx * tx + tz * tz)
	var vm := sqrt(vx * vx + vz * vz)
	var rate := C.swim_accel if (tm > 0.01 and tm >= vm - 0.3) else C.swim_drag
	var ex := tx - vx
	var ez := tz - vz
	var el := sqrt(ex * ex + ez * ez)
	var md := rate * dt
	if el <= md:
		vx = tx
		vz = tz
	else:
		vx += ex / el * md
		vz += ez / el * md
	if mag > 0.12:
		yaw = U.damp_angle(yaw, atan2(dx, dz), C.swim_turn_k, dt)
	swim_pitch = U.damp(swim_pitch, 0.0, 4.0, dt)
	_swim_move(dt, H, r)
	# ---- vertical: buoyancy holds the body at its floating depth on the moving surface; a plunge sinks in and comes back up through the drag; a hop kicks you half out ----
	var above := y - rest
	hop_cd = maxf(0.0, hop_cd - dt)
	# a hop only from the floating depth and only once the last one has settled: mashing jump cannot stack kicks and carry you out of the water
	if b_jump.pressed and deep < 0.3 and above <= 0.02 and hop_cd <= 0.0 and mode_t > 0.3:
		vy = C.swim_hop
		hop_cd = 0.5
		events.append(&"swim_hop")
	# (2026-11-29: a softer spring than before, 38 -> 22, with the swell's own rise and fall: the body settles into the water instead of snapping to it)
	var a := -C.gravity_down * 0.7 if above > 0.02 else clampf(-above * 22.0, -14.0, 16.0) - vy * (2.1 if deep > 0.4 else 5.0)
	var head_old := y + H
	vy += a * dt
	y += vy * dt
	if vy > 0.0:
		var cb := W.ceiling(x, z, r, head_old, y + H)
		if not is_nan(cb):
			y = cb - H - 1e-3
			vy = minf(vy, 0.0)
	y = maxf(y, s - 7.0)
	var g := W.ground_height(x, z, r, y + 0.3)     # a bottom you touch (shallows): stand up if the water is only chest deep there
	if g > -INF and y <= g:
		y = g
		vy = maxf(0.0, vy)
		if g > s - 1.1:
			_stand_up()
			return
	# ---- the stroke cycle (the animator draws it, the FX and sound follow its beats) ----
	var spd := sqrt(vx * vx + vz * vz)
	var p0 := swim_ph
	swim_ph = fmod(swim_ph + dt * (0.3 + spd * 0.13 if spd > 0.4 else 0.4), 1.0)
	swim_ring += dt
	if spd > 0.6 and floori(swim_ph * 2.0) != floori(p0 * 2.0):
		swim_ring = 0.0
		events.append(&"stroke")
	elif spd <= 0.6 and swim_ring > 1.4 and deep < 0.3:
		swim_ring = 0.0
		events.append(&"tread")
	# ---- a ladder in front of you, and you swimming at it: grab on ----
	# (the quay ladders are World ladders now, 2026-11-22: the same ones you can climb down into the water from the quay)
	if deep < 0.8 and mag > 0.3 and lad_cd <= 0.0 and not W.ladders.is_empty():
		var dl := sqrt(dx * dx + dz * dz)
		if dl == 0.0:
			dl = 1.0
		for L in W.ladders_near(x, z, y, 1.2):
			var p := L.at(y + 1.0)
			var ox: float = x - p.x
			var oz: float = z - p.y
			var out: float = -(ox * L.fx + oz * L.fz)
			var side: float = absf(ox * L.fz - oz * L.fx)
			if out < 0.0 or out > 1.15 or side > L.half + 0.45 or y > L.top:
				continue
			if (dx * L.fx + dz * L.fz) / dl < 0.45:
				continue
			_mount_ladder(L)
			return


## out of the water onto your feet (the shallows)
func _stand_up() -> void:
	mode = &"normal"
	grounded = true
	swim_s = null
	under = false
	land_impact = 0.0
	events.append(&"land")


## horizontal moves in the water: axis by axis, climbing a bank's floor like a ramp (_wade_up)
func _swim_move(dt: float, H: float, r: float) -> void:
	var W := world
	ix *= exp(-9.0 * dt)
	iz *= exp(-9.0 * dt)
	var nx := x + (vx + ix) * dt
	if not W.blocked(nx, z, y, H, r, 0.05) or _wade_up(nx, z, H, r):
		x = nx
	else:
		vx = 0.0
	var nz := z + (vz + iz) * dt
	if not W.blocked(x, nz, y, H, r, 0.05) or _wade_up(x, nz, H, r):
		z = nz
	else:
		vz = 0.0


## under the water: see _swim_step's note
func _under_step(dt: float, inp: Variant, cam_yaw: float, s: float, room: float, _floor_y: float, b_jump: Inp.Btn, b_crouch: Inp.Btn, b_sprint: Inp.Btn) -> void:
	var C := Config
	var W := world
	var m: Inp.Stick = inp.move
	var r := C.radius
	var H := 1.0
	under_t += dt
	# ---- breath ----
	air = maxf(0.0, air - dt / C.breath)
	if air <= 0.0:
		drown_t += dt
		if drown_t >= 1.0:
			drown_t = 0.0
			drown_hit += C.drown_dmg
	else:
		drown_t = 0.0
	# ---- where the stick points: along the camera, its pitch included (a small dead band round level, so a forward swim stays level) ----
	var pe := cam_pitch - 0.12
	pe = signf(pe) * maxf(0.0, absf(pe) - 0.12) * 1.2
	pe = clampf(pe, -1.35, 1.35)
	var cp := cos(pe)
	var fwd := Vector3(sin(cam_yaw) * cp, -sin(pe), cos(cam_yaw) * cp)
	var rgt := Vector3(-cos(cam_yaw), 0.0, sin(cam_yaw))
	var want := fwd * m.y + rgt * m.x
	if want.length() > 1.0:
		want = want.normalized()
	var sp := (C.under_sprint if b_sprint.held and m.mag > 0.3 else C.under_speed) * (slow_mul if slow_t > 0.0 else 1.0)
	var tv := want * sp
	var lift := (1.0 if b_jump.held else 0.0) - (1.0 if b_crouch.held else 0.0)
	tv.y += lift * C.under_rise
	if m.mag < 0.15 and lift == 0.0:
		tv.y += C.under_buoy      # left alone, he drifts up
	# ---- the kick: a surge along where he is heading, then the glide ----
	if b_sprint.pressed and kick_t >= C.kick_cd:
		kick_t = 0.0
		var kd := Vector3(vx, vy, vz)
		if kd.length() < 0.5:
			kd = fwd if m.mag < 0.15 else want
		kd = kd.normalized()
		vx += kd.x * C.kick_v
		vy += kd.y * C.kick_v
		vz += kd.z * C.kick_v
		events.append(&"kick")
	# water: velocity eases toward what you ask for, quickly when you push, slowly when you let go (a long glide)
	var v := Vector3(vx, vy, vz)
	var k := C.under_accel if tv.length() > 0.1 else C.under_drag
	if kick_t < 0.35:
		k = C.under_drag      # (a kick's surge is not eaten at once)
	v = v.lerp(tv, 1.0 - exp(-k * dt))
	vx = v.x
	vy = v.y
	vz = v.z
	# ---- facing and pitch: the body lies along its heading ----
	var hs := sqrt(vx * vx + vz * vz)
	if hs > 0.35:
		yaw = U.damp_angle(yaw, atan2(vx, vz), C.swim_turn_k * 0.8, dt)
	var want_pitch := atan2(-vy, maxf(hs, 0.6)) if (hs > 0.3 or absf(vy) > 0.4) else 0.15
	swim_pitch = U.damp(swim_pitch, clampf(want_pitch, -1.25, 1.25), 3.0, dt)
	_swim_move(dt, H, r)
	# ---- up and down: the floor stops you (you can push off it), anything overhead too, and the surface takes you back ----
	var head_old := y + H
	y += vy * dt
	if vy > 0.0:
		var cb := W.ceiling(x, z, r, head_old, y + H)
		if not is_nan(cb):
			y = cb - H - 1e-3
			vy = minf(vy, 0.0)
	var g := W.ground_height(x, z, r, y + 0.3)
	if g > -INF and y <= g:
		y = g
		vy = maxf(0.0, vy)
		if g > s - 1.1 and under_t > 0.4:      # come up into the shallows: on your feet
			_stand_up()
			return
	# breaking the surface: near the top and not heading down
	if y > s - C.swim_float - 0.2 and vy > -0.3 and under_t > 0.5:
		under = false
		vy = minf(vy, 2.5)
		swim_pitch = minf(swim_pitch, 0.2)
		gasp = 1.0 - air
		events.append(&"surface")
		return
	if room < C.dive_room * 0.6 and y > s - C.swim_float - 0.6:      # (shallower than a dive needs: up you come)
		under = false
		events.append(&"surface")
		return
	# ---- the stroke cycle under water: a slow breaststroke, a beat with every kick ----
	var spd := v.length()
	var p0 := swim_ph
	swim_ph = fmod(swim_ph + dt * (0.22 + spd * 0.12 if spd > 0.3 else 0.18), 1.0)
	if spd > 0.5 and floori(swim_ph * 2.0) != floori(p0 * 2.0):
		events.append(&"under_stroke")


## Mount a ladder: from the front (walking, jumping or swimming into it) he takes hold where he is; from its head (top) the pull-up plays backwards, over the edge and down onto the rungs.
func _mount_ladder(L: World.Ladder, from_top: bool = false) -> void:
	var C := Config
	mode_t = 0.0
	lad_v = 0.0
	lad_slide = false
	hang_v = 0.0
	vx = 0.0
	vz = 0.0
	vy = 0.0
	sprinting = false
	pad_sprint = false
	crouching = false
	h = C.height
	flip = -1.0
	jumping = false
	long_j = false
	air_jump = false
	land_t = 0.0
	swim_s = null
	grounded = false
	if from_top:
		var foot := L.top - C.hang_drop
		var p := L.at(foot + 1.0)
		var sx := p.x - L.fx * (C.radius + 0.12)
		var sz := p.y - L.fz * (C.radius + 0.12)
		var e := Ledge.new()
		e.t = y
		e.fx = L.fx
		e.fz = L.fz
		e.fwd = maxf(0.0, (x - sx) * L.fx + (z - sz) * L.fz)
		var side := (x - sx) * -L.fz + (z - sz) * L.fx       # keep where he stood across it for now; the ladder step centres him
		e.x0 = sx - L.fz * side
		e.z0 = sz + L.fx * side
		e.y0 = foot
		e.rev = true
		e.then = L
		ledge = e
		ladder = null
		mode = &"pull"
		events.append(&"ladder_grab")
		return
	mode = &"ladder"
	ladder = L
	y = maxf(y, L.bottom)
	events.append(&"ladder_grab")


## Walking, jumping or falling into a ladder's rungs, or walking back over the edge at its head: take hold. True when he did.
func _try_ladder(dx: float, dz: float, mag: float) -> bool:
	if mag < 0.3:
		return false
	var C := Config
	var dl := sqrt(dx * dx + dz * dz)
	if dl < 1e-4:
		return false
	var ux := dx / dl
	var uz := dz / dl
	for L in world.ladders_near(x, z, y, 1.5):
		var p := L.at(y + 1.0)
		var ox := x - p.x
		var oz := z - p.y
		var out := -(ox * L.fx + oz * L.fz)          # in front of the rung face, on the climber's side
		var side := absf(ox * L.fz - oz * L.fx)
		if side > L.half + 0.3:
			continue
		var toward := ux * L.fx + uz * L.fz
		var foot_top := L.top - C.hang_drop
		if out > -0.05 and out < C.radius + 0.55 and toward > 0.55 and y >= L.bottom - 0.4 and y <= foot_top - 0.15 and (grounded or vy < 6.0):
			_mount_ladder(L)
			return true
		if grounded and absf(y - L.top) < 0.35 and out < 0.0 and out > -(C.radius + 0.9) and toward < -0.55:
			var q := L.at(foot_top + 1.0)
			if world.blocked(q.x - L.fx * (C.radius + 0.12), q.y - L.fz * (C.radius + 0.12), foot_top, C.height, C.radius, 0.05):
				continue      # something built over it since (a deck, a lid): no room to hang on its top rungs
			_mount_ladder(L, true)
			return true
	return false


## Off a ladder or a ledge into the air (a jump or a drop): no grabbing it again straight away.
func _let_go() -> void:
	mode = &"normal"
	mode_t = 0.0
	ladder = null
	ledge = null
	grounded = false
	coyote_t = 0.0
	jumping = false
	air_jump = false
	lad_v = 0.0
	lad_slide = false
	hang_v = 0.0
	lad_cd = 0.4
	ledge_cd = 0.45


## On a ladder: the stick climbs (up = up, whatever the camera does), sprint going down slides the rails; at the top the ledge pull-up takes him over
## the lip, at the foot he steps off onto the ground or sinks into the water. Jump kicks off backwards, crouch lets go.
func _ladder_step(dt: float, inp: Variant) -> void:
	var C := Config
	var W := world
	var L := ladder
	mode_t += dt
	var b_jump: Inp.Btn = inp.btn(&"jump")
	var b_crouch: Inp.Btn = inp.btn(&"crouch")
	var b_sprint: Inp.Btn = inp.btn(&"sprint")
	var m: Inp.Stick = inp.move
	if b_jump.pressed and mode_t > 0.15:
		_let_go()
		yaw = atan2(-L.fx, -L.fz)
		vx = -L.fx * 3.6
		vz = -L.fz * 3.6
		vy = C.jump_vel * C.ledge_hop
		jumping = true
		air_jump = true           # a kick off the ladder can still double jump
		last_jump = &"ladder"
		events.append(&"ladder_off")
		return
	if b_crouch.pressed and mode_t > 0.15:
		_let_go()
		events.append(&"ladder_off")
		return
	var p := L.at(y + 1.0)
	var sx := p.x - L.fx * (C.radius + 0.12)
	var sz := p.y - L.fz * (C.radius + 0.12)
	var k := 1.0 - exp(-14.0 * dt)
	x += (sx - x) * k
	z += (sz - z) * k
	yaw = U.damp_angle(yaw, atan2(L.fx, L.fz), 16.0, dt)
	if mode_t < 0.18:
		return    # the grab
	const RUNG := 0.3
	var want := m.y if absf(m.y) > 0.2 else 0.0
	lad_slide = want < -0.2 and b_sprint.held
	var tv := 0.0
	if lad_slide:
		tv = -C.ladder_slide
	elif want > 0.0:
		tv = C.ladder_up * minf(1.0, want * 1.2) * (0.55 + 0.45 * absf(sin(lad_ph * TAU)))    # a pull per rung: quick, then a breath
	elif want < 0.0:
		tv = C.ladder_down * maxf(-1.0, want * 1.2)
	lad_v += (tv - lad_v) * (1.0 - exp(-(30.0 if absf(tv) > absf(lad_v) else 18.0) * dt))
	var ph0 := lad_ph
	var dy := lad_v * dt
	if dy > 0.0:
		var cb := W.ceiling(x, z, C.radius, y + C.height, y + C.height + dy)
		if not is_nan(cb):
			dy = maxf(0.0, cb - C.height - 1e-3 - y)
			lad_v = 0.0
	y += dy
	if not lad_slide:
		lad_ph += dy / (2.0 * RUNG)
	if not lad_slide and floori(lad_ph * 2.0) != floori(ph0 * 2.0):
		events.append(&"rung")
	# the head: hands on the lip, and pushing on up takes him over it (when there is somewhere to stand)
	var foot_top := L.top - C.hang_drop
	if y >= foot_top:
		y = foot_top
		lad_v = 0.0
		if want > 0.2:
			var lip := _lip_ahead(sx, sz, L.fx, L.fz, L.top)
			if lip >= 0.0:
				var T := W.surface_in(sx + L.fx * (lip + 0.05), sz + L.fz * (lip + 0.05), L.top - 0.3, L.top + 0.3)
				var ex := sx + L.fx * (lip + 0.25)
				var ez := sz + L.fz * (lip + 0.25)
				if T > -INF and not W.blocked(ex, ez, T, C.height, C.radius, 0.05):
					x = sx
					z = sz
					yaw = atan2(L.fx, L.fz)
					var e := Ledge.new()
					e.t = T
					e.fx = L.fx
					e.fz = L.fz
					e.x0 = sx
					e.z0 = sz
					e.y0 = y
					e.fwd = lip + 0.25
					ledge = e
					ladder = null
					mode = &"pull"
					mode_t = 0.0
					events.append(&"ledge")
		return
	if lad_v >= 0.0:
		return
	# the foot: onto the ground, into the water, or (a ladder that stops short) pushing on down lets go
	var g := W.ground_height(x, z, C.radius * 0.6, y + 0.3)
	if g > -INF and y <= g + 0.02:
		y = g
		mode = &"normal"
		mode_t = 0.0
		ladder = null
		grounded = true
		lad_v = 0.0
		land_impact = 9.0 if lad_slide else 4.0
		lad_slide = false
		lad_cd = 0.4
		land_dur = C.land_dur * 0.6
		land_t = land_dur
		events.append(&"land")
		return
	if W.water != null:
		var s: Variant = W.water.call(&"at", x, z)
		if s != null and y < float(s) - C.swim_float:
			mode = &"normal"
			ladder = null
			lad_cd = 0.6
			vy = lad_v * 0.5
			lad_v = 0.0
			lad_slide = false
			_enter_water(float(s))
			return
	if y <= L.bottom:
		y = L.bottom
		if want < -0.2:
			_let_go()
			events.append(&"ladder_off")


## from (sx, sz) along f: the distance to the first point whose top is the lip T (to within 0.25 m), -1 if there is none within 1.6 m
func _lip_ahead(sx: float, sz: float, fx: float, fz: float, T: float) -> float:
	var s := 0.0
	while s <= 1.6:
		if world.surface_in(sx + fx * s, sz + fz * s, T - 0.25, T + 0.25) > -INF:
			return s
		s += 0.05
	return -1.0


# ---------------- wall run ----------------
## a wall touching the body: [dx, dz] points into it (axis-aligned walls only); the one best matching the preferred direction
func _wall_probe(px: float, pz: float) -> Variant:
	var r := Config.radius
	var best: Variant = null
	var bd := -9.0
	for wd in WALL_DIRS:
		if not world.blocked(x + wd.x * 0.14, z + wd.y * 0.14, y, h, r, 0.05):
			continue
		var d := wd.x * px + wd.y * pz
		if d > bd:
			bd = d
			best = [wd.x, wd.y, d]
	return best


# ---------------- wall jump (Config.wall_jump; World.kickable says which walls) ----------------
## a kickable wall he may catch: not the one he just kicked off (same facing, same plane) until he lands or catches another
func _can_catch(nx: float, nz: float) -> bool:
	if kick_p != INF and nx * kick_n.x + nz * kick_n.y > 0.9 and absf((x * nx + z * nz) - kick_p) < 0.8:
		return false
	return world.kickable(Vector3(x + nx * (Config.radius + 0.3), y + h * 0.5, z + nz * (Config.radius + 0.3)))


func _wall_slide_step(_dt: float, dx: float, dz: float, mag: float, b_crouch: Inp.Btn) -> void:
	var C := Config
	var s := wall_slide
	if s != null:
		s.t += _dt
		var hit := world.blocked(x + s.nx * 0.14, z + s.nz * 0.14, y, h, C.radius, 0.05)
		s.lost = 0.0 if hit else s.lost + _dt
		var into := dx * s.nx + dz * s.nz
		s.away = s.away + _dt if (mag > 0.3 and into < -0.5) else 0.0
		if grounded or slamming or s.lost > 0.1 or s.away > 0.2 or b_crouch.pressed:
			wall_slide = null     # let go: pulled away, slid off its end, or crouch drops him
		return
	if grounded or slamming or jetting or wall_run != null or vy > 6.0:
		return
	var g := world.ground_height(x, z, C.radius, y)
	if g > -INF and g > y - 1.1:
		return        # nearly on the floor: a bump, not a wall to slide
	var px := dx if mag > 0.3 else vx
	var pz := dz if mag > 0.3 else vz
	var pl := sqrt(px * px + pz * pz)
	if pl < 0.3:
		return
	var hit2: Variant = _wall_probe(px / pl, pz / pl)
	if hit2 == null or float(hit2[2]) < 0.5:
		return        # only a wall he is pushing into or flying at, not one he grazes
	var hnx: float = hit2[0]
	var hnz: float = hit2[1]
	if not _can_catch(hnx, hnz):
		return
	var ns := WallSlide.new()
	ns.nx = hnx
	ns.nz = hnz
	wall_slide = ns
	wall_lock = 0.0
	jumping = false
	long_j = false
	flip = -1.0
	events.append(&"wall_slide")


func _wall_kick() -> void:
	var C := Config
	var s := wall_slide
	vx = -s.nx * C.wall_jump_out
	vz = -s.nz * C.wall_jump_out
	vy = C.jump_vel * C.wall_jump_up
	kick_n = Vector2(s.nx, s.nz)
	kick_p = x * s.nx + z * s.nz
	wall_slide = null
	wall_lock = C.wall_jump_lock
	air_jump = true          # the double jump comes back with every kick
	jumping = false          # a fixed kick: letting go of A does not cut it
	buffer_t = 0.0
	flip = -1.0
	long_j = false
	last_jump = &"wall"
	events.append(&"wall_kick")
	yaw = atan2(vx, vz)


## flying at a kickable wall and about to touch it: a press now is a buffered kick, not the double jump
func _kick_wall_near() -> bool:
	if Config.wall_jump <= 0:
		return false
	var sp := sqrt(vx * vx + vz * vz)
	if sp < 1.0:
		return false
	var look := clampf(sp * Config.jump_buffer, 0.25, 1.2)
	for wd in WALL_DIRS:
		if (wd.x * vx + wd.y * vz) / sp < 0.5:
			continue
		if world.blocked(x + wd.x * look, z + wd.y * look, y, h, Config.radius, 0.05) and _can_catch(wd.x, wd.y):
			return true
	return false


func _wall_run_step(dt: float, dx: float, dz: float, mag: float, b_crouch: Inp.Btn) -> void:
	var C := Config
	var W := world
	var w := wall_run
	if w != null:
		w.t += dt
		var hit := W.blocked(x + w.nx * 0.14, z + w.nz * 0.14, y, h, C.radius, 0.05)
		w.lost = 0.0 if hit else w.lost + dt      # a seam in the geometry must not drop the run: it needs to stay lost for a moment
		if w.lost > 0.12 or grounded or w.t > C.wall_run_time or b_crouch.held or slamming:
			wall_run = null
			wall_cd = 0.45
			return
		var arc := 2.4 - w.t * 3.3
		var k := 1.0 - exp(-(30.0 if w.t < 0.25 else 40.0) * dt)
		vy += (arc - vy) * k       # a small rise, then a slow sink: an arc, never a free climb
		return
	if grounded or wall_cd > 0.0 or slamming or jetting or ads or mag < 0.3 or vy < -26.0:
		return
	var sp := sqrt(vx * vx + vz * vz)
	if sp < C.wall_run_min:
		return
	var g := W.ground_height(x, z, C.radius, y)
	if g > -INF and g > y - 0.9:
		return
	var dl := sqrt(dx * dx + dz * dz)
	if dl == 0.0:
		dl = 1.0
	var hit2: Variant = _wall_probe(dx / dl, dz / dl)
	if hit2 == null or float(hit2[2]) < 0.2:
		return
	var hnx: float = hit2[0]
	var hnz: float = hit2[1]
	var t1x := -hnz
	var t1z := hnx
	var along := vx * t1x + vz * t1z + (dx * t1x + dz * t1z) * 3.0
	if absf(along) < 1.5:
		return     # head-on: nothing to run along
	var sg := 1.0 if along > 0.0 else -1.0
	var fx := sin(yaw)
	var fz := cos(yaw)
	var nw := WallRun.new()
	nw.nx = hnx
	nw.nz = hnz
	nw.tx = t1x * sg
	nw.tz = t1z * sg
	nw.sp = minf(C.wall_run_speed, maxf(sp, C.run_speed * 1.1))
	nw.t = 0.0
	nw.lost = 0.0
	var side_s := U.signf0(hnx * fz - hnz * fx)
	nw.side = side_s if side_s != 0.0 else 1.0
	wall_run = nw
	jumping = false
	flip = -1.0
	events.append(&"wall_run")


# ---------------- pole swing ----------------
## hands (head height) touching a pole of world.poles { x, y, z, axis: "x" | "z", half, r } while airborne: grab it
func _try_pole() -> void:
	var C := Config
	var hy := y + h
	for p: Dictionary in world.poles:
		var ax_x: bool = p.axis == "x"
		var al: float = x - p.x if ax_x else z - p.z
		var pp: float = z - p.z if ax_x else x - p.x
		if absf(al) > p.half or absf(pp) > 0.55 or p.y - hy < -0.4 or p.y - hy > 0.6:
			continue
		var lc := C.pole_com
		var vs := vz if ax_x else vx
		var th0 := asin(clampf(pp / lc, -0.8, 0.8))
		var sgn := 1.0 if (vs if absf(vs) > 0.4 else pp) >= 0.0 else -1.0
		# the entry speed becomes swing speed along the arc's tangent (horizontal and vertical parts), so a fast approach is a fast swing
		var P := Pole.new()
		P.p = p
		P.th = th0
		P.w = clampf((vs * cos(th0) + vy * sin(th0)) / lc, -7.0, 7.0)
		P.along = al
		P.sgn = sgn
		P.lc = lc
		pole = P
		mode = &"pole"
		mode_t = 0.0
		flip = -1.0
		jumping = false
		jet_on = false
		jetting = false
		wall_run = null
		crouching = false
		h = C.height
		var v0x := vx
		var v0y := vy
		var v0z := vz
		vx = 0.0
		vz = 0.0
		vy = 0.0
		air_jump = false
		events.append(&"pole")
		var bx := x
		var by := y
		var bz := z
		_pole_place()
		# where the body was before the grab, and how fast it was moving beyond the arc's own speed: a critically damped spring eases it onto the arc (no pop, no dead stop)
		var ts := P.lc * P.w * cos(P.th)
		var ty := P.lc * P.w * sin(P.th)
		P.ox = bx - x
		P.oy = by - y
		P.oz = bz - z
		P.ovx = v0x - (0.0 if ax_x else ts)
		P.ovy = v0y - ty
		P.ovz = v0z - (ts if ax_x else 0.0)
		x = bx
		y = by
		z = bz
		return


## the body's centre of mass on the swing arc (the hands are on the pole); the feet reference sits 0.9 m under it
func _pole_place() -> void:
	var P := pole
	var p := P.p
	var s := P.lc * sin(P.th)
	var up := -P.lc * cos(P.th) - 0.9
	if p.axis == "x":
		x = float(p.x) + P.along
		z = float(p.z) + s
	else:
		z = float(p.z) + P.along
		x = float(p.x) + s
	y = float(p.y) + up
	x += P.ox
	y += P.oy
	z += P.oz


func _pole_step(dt: float, inp: Variant, cam_yaw: float) -> void:
	var C := Config
	var P := pole
	var p := P.p
	var W := world
	var m: Inp.Stick = inp.move
	var b_jump: Inp.Btn = inp.btn(&"jump")
	var b_crouch: Inp.Btn = inp.btn(&"crouch")
	mode_t += dt
	var sy := sin(cam_yaw)
	var cy := cos(cam_yaw)
	var dx := sy * m.y - cy * m.x
	var dz := cy * m.y + sy * m.x
	var ax_x: bool = p.axis == "x"
	var ps := dz if ax_x else dx
	var pa := dx if ax_x else dz
	if b_jump.pressed or b_crouch.pressed:     # let go
		var kick := b_jump.pressed
		var k := C.pole_launch if kick else 1.0
		var vsw := P.lc * P.w * cos(P.th) * k
		var vyw := P.lc * P.w * sin(P.th) * k
		if ax_x:
			vz = vsw
			vx = pa * C.pole_shimmy
		else:
			vx = vsw
			vz = pa * C.pole_shimmy
		vy = minf(14.0, vyw + (C.pole_kick if kick else 0.0))
		mode = &"normal"
		pole = null
		pole_cd = 0.5
		air_jump = kick
		jumping = false
		grounded = false
		last_jump = &"pole"
		events.append(&"pole_release")
		return
	# grab settle: critically damped spring on the offset
	var ks := 10.0
	var a1 := ks * ks * dt
	var a2 := 2.0 * ks * dt
	P.ovx -= a1 * P.ox + a2 * P.ovx
	P.ovy -= a1 * P.oy + a2 * P.ovy
	P.ovz -= a1 * P.oz + a2 * P.ovz
	P.ox += P.ovx * dt
	P.oy += P.ovy * dt
	P.oz += P.ovz * dt
	# pump: pushing with the swing adds energy, pushing against it only brakes
	var pump := C.pole_accel * ps if (ps * P.w > 0.0 or absf(P.w) < 0.5) else C.pole_accel * 0.45 * ps
	var g := 24.0
	var a := -(g / P.lc) * sin(P.th) + pump - 0.18 * P.w    # pendulum + pump - drag
	P.w += a * dt
	P.th += P.w * dt
	if absf(P.th) > 2.4:
		P.th = U.signf0(P.th) * 2.4
		P.w *= -0.3 if absf(P.th) > 2.39 else 1.0
	P.along = clampf(P.along + pa * C.pole_shimmy * dt, -float(p.half), float(p.half))
	var ox := x
	var oy := y
	var oz := z
	_pole_place()
	if W.blocked(x, z, y + 0.9, 0.8, 0.3, 0.05) and not (absf(P.ox) + absf(P.oy) + absf(P.oz) > 0.05):     # bumped something: bounce back
		x = ox
		y = oy
		z = oz
		P.th -= P.w * dt
		P.w *= -0.4
	if absf(P.w) > 0.5:
		P.sgn = 1.0 if P.w > 0.0 else -1.0
	var face := (0.0 if ax_x else PI / 2.0) + (PI if P.sgn < 0.0 else 0.0)
	yaw = U.damp_angle(yaw, face, 12.0, dt)


# ---------------- ledge grab ----------------
## Falling (or near the top of a jump) and pushing at a ledge: catch it. He squares up to the wall it tops (any angle, not only the way he was going) and hangs.
func _try_ledge(dx: float, dz: float, mag: float) -> void:
	var C := Config
	var W := world
	if vy > 5.0 or mag < 0.3 or ledge_cd > 0.0:
		return
	var fx := sin(yaw)
	var fz := cos(yaw)
	var dl := sqrt(dx * dx + dz * dz)
	if dl == 0.0:
		dl = 1.0
	if (dx * fx + dz * fz) / dl < 0.4:
		return      # must be pushing toward the ledge
	var r := C.radius
	var lo := y + C.ledge_min
	var hi := y + C.ledge_max
	var p0x := x + fx * (r + 0.08)
	var p0z := z + fz * (r + 0.08)
	var p1x := x + fx * (r + 0.30)
	var p1z := z + fz * (r + 0.30)
	var p2x := x + fx * (r + 0.80)
	var p2z := z + fz * (r + 0.80)
	var t0 := W.surface_in(p0x, p0z, lo, hi)
	var t1 := W.surface_in(p1x, p1z, lo, hi)
	if t1 == -INF or t0 == -INF or absf(t0 - t1) > 0.25:
		return
	var T := t1
	if absf(W.surface_in(p2x, p2z, T - 0.2, T + 0.2) - T) > 0.2:
		return    # flat top beyond the lip
	if W.blocked(p2x, p2z, T, C.height, r, 0.05):
		return    # room to stand
	# square up to the wall under the lip (2026-11-22: he used to hang the way he happened to be facing, so shimmying ran into or off an angled wall)
	var hit := W.ray_hit(Vector3(x, T - 0.25, z), Vector3(fx, 0.0, fz), r + 0.9)
	if not hit.is_empty():
		var n: Vector3 = hit.normal
		var nl := Vector2(n.x, n.z).length()
		if absf(n.y) < 0.5 and nl > 0.1 and (-n.x * fx - n.z * fz) / nl > 0.6:
			fx = -n.x / nl
			fz = -n.z / nl
	# grab
	mode = &"hang"
	mode_t = 0.0
	flip = -1.0
	crouching = false
	h = C.height
	vx = 0.0
	vz = 0.0
	vy = 0.0
	jumping = false
	hang_v = 0.0
	hang_away = 0.0
	yaw = atan2(fx, fz)
	y = T - C.hang_drop
	var s := 0.0
	while s < 0.5 and not W.blocked(x + fx * 0.02, z + fz * 0.02, y, C.height, r, C.step_up):
		x += fx * 0.02
		z += fz * 0.02
		s += 0.02
	var e := Ledge.new()
	e.t = T
	e.fx = fx
	e.fz = fz
	e.x0 = x
	e.z0 = z
	e.y0 = y
	e.ref = W.surface_in(x + fx * (r + 0.3), z + fz * (r + 0.3), T - 0.3, T + 0.3)
	ledge = e
	events.append(&"ledge")


## A lip that moves up and down under his hands (a platform driven by Solid.set_span: THE DOZING HILLS' breathing knolls) carries him with it, hanging, shimmying and
## through the pull-up, which then ends standing on it (2026-11-30: he stayed at the height he caught it at while the knoll moved). The top is looked up again each
## step where his hands are; a lip that has not moved gives the same height back, so nothing changes on a static ledge. False: the top is gone, he has let go.
func _ledge_follow() -> bool:
	var L := ledge
	if L.rev or L.ref == -INF:
		return true
	var d := Config.radius + 0.3
	var now := world.surface_in(L.x0 + L.fx * d, L.z0 + L.fz * d, L.ref - 0.6, L.ref + 0.6)
	if now == -INF:
		if mode == &"hang":
			_let_go()
			events.append(&"ledge_drop")
			return false
		return true
	var dy := now - L.ref
	if dy != 0.0:
		L.ref = now
		L.t += dy
		L.y0 += dy
		if mode == &"hang":
			y += dy
	return true


## Hanging: after the catch, push at the wall or press jump to pull up; push along it to shimmy hand over hand; crouch (or hold the stick away) to drop,
## jump while pulling away to kick off backwards. (2026-11-22: was a catch and an automatic pull-up 0.22 s later, with no control. AI clones still do that.)
## The pull-up itself, and played backwards from a ladder's head down onto its rungs.
func _ledge_step(dt: float, inp: Variant, cam_yaw: float) -> void:
	var C := Config
	var L := ledge
	mode_t += dt
	if not _ledge_follow():
		return
	if mode == &"hang":
		if mode_t < C.hang_time:
			return      # the catch
		if is_ai_clone:
			_start_pull()
			return
		var m: Inp.Stick = inp.move
		var sy := sin(cam_yaw)
		var cy := cos(cam_yaw)
		var dx := sy * m.y + (-cy) * m.x
		var dz := cy * m.y + sy * m.x
		var toward := dx * L.fx + dz * L.fz
		var side := dx * -L.fz + dz * L.fx          # + = his right
		var b_jump: Inp.Btn = inp.btn(&"jump")
		if b_jump.pressed:
			if toward < -0.5:
				_ledge_kick()
			else:
				_start_pull()
			return
		hang_away = hang_away + dt if toward < -0.6 else 0.0
		if inp.btn(&"crouch").pressed or hang_away > 0.3:
			_let_go()
			x -= L.fx * 0.06
			z -= L.fz * 0.06
			events.append(&"ledge_drop")
			return
		if toward > 0.6 and absf(side) < toward:
			_start_pull()
			return
		var tv := clampf(side * 1.25, -1.0, 1.0) * C.shimmy_speed if absf(side) > 0.3 else 0.0
		hang_v += (tv - hang_v) * (1.0 - exp(-12.0 * dt))
		if absf(hang_v) > 0.02:
			_shimmy(hang_v * dt)
		return
	var t := clampf(mode_t / C.pull_time, 0.0, 1.0)
	if L.rev:
		t = 1.0 - t
		yaw = U.damp_angle(yaw, atan2(L.fx, L.fz), 18.0, dt)
	var up := U.ease_in_out(clampf(t / 0.65, 0.0, 1.0))
	var fw := U.ease_in_out(clampf((t - 0.45) / 0.55, 0.0, 1.0))
	var dist := L.fwd if L.fwd >= 0.0 else C.radius + 0.15
	y = lerpf(L.y0, L.t, up)
	x = L.x0 + L.fx * dist * fw
	z = L.z0 + L.fz * dist * fw
	if mode_t < C.pull_time:
		return
	if L.rev:      # down onto the ladder's rungs
		mode = &"ladder"
		mode_t = 0.2
		ladder = L.then
		ledge = null
		lad_v = 0.0
		y = L.y0
		yaw = atan2(L.fx, L.fz)
		return
	mode = &"normal"
	mode_t = 0.0
	grounded = true
	vy = 0.0
	vx = 0.0
	vz = 0.0
	y = L.t
	air_jump = false
	land_t = 0.1
	ledge = null
	events.append(&"pullup")


## from the hang: up and over, when there is room to stand on top
func _start_pull() -> void:
	var C := Config
	var L := ledge
	var d := C.radius + 0.15
	if world.blocked(L.x0 + L.fx * d, L.z0 + L.fz * d, L.t, C.height, C.radius, 0.05):
		return
	mode = &"pull"
	mode_t = 0.0
	hang_v = 0.0


## from the hang: jump back off the wall (a wall kick, so the double jump is still there)
func _ledge_kick() -> void:
	var C := Config
	var L := ledge
	_let_go()
	x -= L.fx * 0.05
	z -= L.fz * 0.05
	yaw = atan2(-L.fx, -L.fz)
	vx = -L.fx * 4.0
	vz = -L.fz * 4.0
	vy = C.jump_vel * C.ledge_hop
	jumping = true
	air_jump = true
	last_jump = &"jump"
	events.append(&"jump")


## hand over hand along the lip by d (+ = his right). Stops where the lip ends under the leading hand, or a wall or a step in it blocks the body.
func _shimmy(d: float) -> void:
	var C := Config
	var W := world
	var L := ledge
	var r := C.radius
	var rx := -L.fz
	var rz := L.fx
	var nx := x + rx * d
	var nz := z + rz * d
	var lead := 0.3 if d > 0.0 else -0.3
	var T := W.surface_in(nx + L.fx * (r + 0.3), nz + L.fz * (r + 0.3), L.t - 0.2, L.t + 0.2)
	var tl := W.surface_in(nx + rx * lead + L.fx * (r + 0.3), nz + rz * lead + L.fz * (r + 0.3), L.t - 0.2, L.t + 0.2)
	if T == -INF or tl == -INF:
		hang_v = 0.0
		return
	var ny := T - C.hang_drop
	if W.blocked(nx, nz, ny, C.height, r, C.step_up) or W.blocked(nx + L.fx * 0.6, nz + L.fz * 0.6, T, 0.5, 0.12, 0.05):
		hang_v = 0.0      # something in the way of the body, or of the hands on top
		return
	x = nx
	z = nz
	y = ny
	# keep to the wall where it steps back a little
	var s := 0.0
	while s < 0.12 and not W.blocked(x + L.fx * 0.02, z + L.fz * 0.02, y, C.height, r, C.step_up):
		x += L.fx * 0.02
		z += L.fz * 0.02
		s += 0.02
	L.t = T
	L.x0 = x
	L.z0 = z
	L.y0 = y
	L.ref = W.surface_in(x + L.fx * (r + 0.3), z + L.fz * (r + 0.3), T - 0.3, T + 0.3)
	var ph0 := hang_ph
	hang_ph += d / 0.5        # one cycle = two hand moves of 0.25 m
	if floori(hang_ph * 2.0) != floori(ph0 * 2.0):
		events.append(&"shimmy")
