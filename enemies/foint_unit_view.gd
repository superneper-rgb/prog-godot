class_name FointUnitView
extends CreatureView
## The FOINT UNIT on screen: the game's common attack robot (the user's concept, 2026-12-01; it replaced the old BREAKER art, which only the FOINT heavies still wear, through RobotView).
## The brain is the same Robot (enemies/robot.gd); the body is assets/objects/foint_unit.glb (tools/foint_unit/build_foint_unit.py): rigid parts on joints, posed here by hand every
## frame. A stride-matched walk (a planted foot does not slide); the upper arms held straight out to the sides, the forearms hanging from the elbows; the box cannon (its RIGHT
## hand) raised and turned onto its target through the shot's wind-up, its charge bars filling; the claw (its left) hauled back with the talons spread, then raked across
## the front; the screen face: green eyes on patrol with a blink now and then, narrowed and slanted red ones while it hunts; and the death: the knees go, a pop in the chest
## throws the head off its stalk, the frame topples and twitches.

const PATH := "res://assets/objects/foint_unit.glb"
const SCREEN_PITCH := -1.0471976       # the head plate's frame: Basis(RIGHT, this) (build_foint_unit.py: rot_x(-(90 - 30) degrees))
const CH_GLOW := 0
const CH_MUZZLE := 1
const HIP_LEG := 0.98                  # hip joint over the sole, at rest
const FOOT_OFF := 0.2                  # the feet off the turning axis

static var _model: CreatureModel = null


static func get_model() -> CreatureModel:
	if _model == null:
		var cm := CreatureModel.build(PATH, _glow, {}, {"worn": 6, "screen": 5, "muzzle": 2, "core": 1}, Callable(), 1024)
		cm.body_mat.set_shader_parameter(&"flash_tint", Vector3(0.9, 0.82, 0.7))
		for r: String in ["screen", "muzzle", "core"]:      # (they shine only in the copy's colours: the glow the glb carries for Blender's previews would add on top)
			cm.drop_emission(r)
		_model = cm
	return _model


static func _glow(s: RobotGfx.SpriteSoup, m: CreatureModel) -> void:
	s.sprite(m.names["m_screen"], CH_GLOW, Vector3.ZERO, 0.7)
	s.sprite(m.names["m_core"], CH_GLOW, Vector3.ZERO, 0.3)
	s.sprite(m.names["m_back"], CH_GLOW, Vector3.ZERO, 0.32)
	s.sprite(m.names["muzzle"], CH_MUZZLE, Vector3.ZERO, 0.5)


## A piece knocked off in the death (the head, a talon), tumbling on a row of its own so it stays where it fell after the body has sunk (as RobotView's debris).
class Debris:
	var j := 0
	var kids: Array[int] = []
	var pos := Vector3.ZERO
	var rot := Vector3.ZERO
	var v := Vector3.ZERO
	var w := Vector3.ZERO
	var rest := false
	var recheck := 0.0


var j_hips := 0
var j_neck := 0
var j_head := 0
var j_eye: Array[int] = [0, 0]          # left (+x), right
var j_sh_g := 0
var j_el_g := 0
var j_wr_g := 0
var j_sh_c := 0
var j_el_c := 0
var j_wr_c := 0
var j_tal: Array[int] = []             # three talons, then the thumb
var j_th: Array[int] = [0, 0]          # left, right
var j_kn: Array[int] = [0, 0]
var j_ft: Array[int] = [0, 0]
var j_m: Array[int] = [0, 0, 0]        # sprite_world(i): the screen, the core, the back
var rb: Array[Basis] = []             # rest bases
var hips_rest := Vector3.ZERO
var eye_rest: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var plate := Basis(Vector3.RIGHT, SCREEN_PITCH)
var plate_t := plate.transposed()

var phase := 0.0
var pop := 1.0
var sink_y := 0.0
var walk_ph := 0.0
var eff := 0.0
var step_idx := 0
var has_step := false
var col := RobotView.ROBOT_COL_GREEN
var intensity := 1.0
var last_state := &"idle"
var popped := false
var blink_t := 2.0
var blink := 0.0
var deb: Array[Debris] = []
var deb_row := -1
var _detached: Dictionary = {}        # joints the death threw off: the body row leaves them alone
var _hidden := false
var _dbg: Label3D = null
var _ring: MeshInstance3D = null
var _dsig := ""


func _init(p_r: Robot) -> void:
	super._init(p_r, get_model())
	var n: Dictionary = model.names
	j_hips = n["hips"]
	j_spine = n["spine"]
	j_neck = n["neck"]
	j_head = n["head"]
	j_eye.assign([n["eye_l"], n["eye_r"]])
	j_sh_g = n["sh_g"]
	j_el_g = n["el_g"]
	j_wr_g = n["wr_g"]
	j_sh_c = n["sh_c"]
	j_el_c = n["el_c"]
	j_wr_c = n["wr_c"]
	j_tal.assign([n["tal_0"], n["tal_1"], n["tal_2"], n["tal_t"]])
	j_th.assign([n["th_l"], n["th_r"]])
	j_kn.assign([n["kn_l"], n["kn_r"]])
	j_ft.assign([n["ft_l"], n["ft_r"]])
	j_m.assign([n["m_screen"], n["m_core"], n["m_back"]])
	j_el_l = j_el_g
	j_muzzle = n["muzzle"]
	for i in model.rest.size():
		rb.append(model.rest[i].basis.orthonormalized())
	hips_rest = model.rest[j_hips].origin
	eye_rest.assign([model.rest[j_eye[0]].origin, model.rest[j_eye[1]].origin])
	phase = fmod(R.id * 0.913, 6.0)
	blink_t = 1.0 + fmod(R.id * 0.37, 3.0)
	last_state = R.state
	var d := batch.data
	var o := row * batch.stride
	d[o + 12 + CH_GLOW] = 1.0
	d[o + 12 + CH_MUZZLE] = 1.0
	_write_muzzle_col(d, o)


func _write_muzzle_col(d: PackedFloat32Array, o: int) -> void:
	d[o + 20] = RobotView.MUZ_COL.r
	d[o + 21] = RobotView.MUZ_COL.g
	d[o + 22] = RobotView.MUZ_COL.b


## The row goes back; the knocked-off pieces stay where they fell until the level ends (RobotView does the same).
func dispose() -> void:
	if _dbg != null:
		_dbg.queue_free()
		_ring.queue_free()
	if row_gen == batch.gen and deb_row >= 0:
		batch.data[deb_row * batch.stride] = 0.0
	super.dispose()


func sprite_world(i: int) -> Vector3:
	return pose.world[j_m[clampi(i, 0, 2)]].origin


func set_culled(on: bool) -> void:
	super.set_culled(on)
	if on:
		_hidden = true


func _on_respawn() -> void:
	if deb_row >= 0 and row_gen == batch.gen:
		batch.release(deb_row)
	deb_row = -1
	deb.clear()
	_detached.clear()
	popped = false
	pop = 0.0


func update(dt: float, now: float, fx: Variant) -> void:
	if row_gen != batch.gen:
		return
	var t := now + phase
	var state := R.state
	if state != last_state:
		if last_state == &"dead":
			_on_respawn()
		last_state = state
	var dead := state == &"dead"
	var st := R.state_t
	var AI_: AiTable = R.ai
	sink_y = (R.dead_t - 9.0) * 0.3 if dead and R.dead_t > 9.0 else 0.0
	var g_visible := not (dead and sink_y > 0.95)
	pop = 0.0 if dead else minf(1.0, pop + dt * 4.0)
	var vis := R.visual_scale if R.visual_scale != 0.0 else 1.0
	var g_scale := (1.0 if dead else 0.4 + 0.6 * pop) * vis
	# ---- locomotion: stride-matched (as RobotView's heavies): per leg, the foot travels back along the body at that leg's own ground speed ----
	var fwd := R.lvz
	var lat := R.lvx
	var spd := sqrt(fwd * fwd + lat * lat)
	var run := clampf(spd / AI_.run, 0.0, 1.0)
	var turn := 0.0 if dead else clampf(R.yaw_rate, -7.0, 7.0)
	eff += (maxf(spd, absf(turn) * FOOT_OFF * 1.15) - eff) * (1.0 - exp(-10.0 * dt))
	var stride := clampf(0.4 + 0.32 * eff, 0.55, 1.5)
	var cad := PI * eff / stride if eff > 0.12 and not dead else 0.0
	walk_ph += dt * cad
	var si := floori(walk_ph / PI)
	if not has_step:
		has_step = true
		step_idx = si
	if si != step_idx:
		step_idx = si
		if spd > 0.9 and not dead and fx != null:
			fx.robot_step(self, spd)
	var ph := walk_ph
	var s_l := sin(ph)
	var c_l := cos(ph)
	var leg := 2.0 * HIP_LEG * vis
	var k_asn := PI / (cad * leg) if cad > 0.0 else 0.0
	var a_l := asin(clampf((fwd - FOOT_OFF * turn) * k_asn, -0.75, 0.75))
	var a_r := asin(clampf((fwd + FOOT_OFF * turn) * k_asn, -0.75, 0.75))
	var a_lat := asin(clampf(lat * k_asn, -0.6, 0.6))
	var sw_l := maxf(absf(a_l), absf(a_lat))
	var sw_r := maxf(absf(a_r), absf(a_lat))
	var sw := maxf(sw_l, sw_r)
	# ---- targets (radians / metres), eased below ----
	var hips_dy := -0.03 * run + 0.016 * sw * cos(2.0 * ph + 0.4)
	var hips_p := 0.0
	var hips_yaw := 0.1 * sw * s_l
	var hips_r := -0.04 * sw * s_l
	var sp_p := 0.1 * run
	var sp_y := -0.09 * sw * s_l
	var sp_r := 0.0
	var nk_p := 0.0
	var hd_p := 0.0
	var hd_y := 0.0
	var hd_r := 0.0
	var th_l := -a_l * s_l
	var th_r := a_r * s_l
	var th_l_z := a_lat * s_l + 0.03
	var th_r_z := -a_lat * s_l - 0.03
	var kn_l := sw_l * 1.2 * maxf(0.0, c_l) + 0.05
	var kn_r := sw_r * 1.2 * maxf(0.0, -c_l) + 0.05
	# arms: f swings an upper arm forward, r raises it, e brings the forearm forward and up, ez swings the forearm out; claw opens the talons (0..1)
	var g_f := 0.08
	var g_r := 0.0
	var g_e := 0.12 + 0.12 * sw * -s_l
	var g_ez := 0.0
	var c_f := 0.08
	var c_r := 0.0
	var c_e := 0.12 + 0.12 * sw * s_l
	var c_ez := 0.0
	var claw := 0.15
	var aim_k := 0.0                    # how far the cannon is turned onto its target
	var aim_up := 0.0                   # its pitch above level
	var eye_sy := 1.0
	var eye_tilt := 0.0
	var eye_du := 0.0
	var eye_sq := 0.0                   # one eye squints more than the other
	var rate := 12.0
	var light_phase := &"rest"
	var a_u := clampf(R.a_u, 0.0, 1.0)
	var melee := R.atk == &"melee"
	match state:
		&"idle", &"return":
			var scan := 1.0 if state == &"idle" and R.pause > 0.0 else 0.35
			hd_y = sin(t * 0.55) * 0.55 * scan
			hd_p = sin(t * 0.37) * 0.05
			sp_p += sin(t * 1.6) * 0.012
			hips_dy += sin(t * 1.6) * 0.004
			claw = 0.15 + 0.12 * maxf(0.0, sin(t * 0.7))
			eye_du = sin(t * 0.55) * 0.02 * scan
		&"alert":
			var u := clampf(st / 0.3, 0.0, 1.0)
			var k := sin(u * PI)                                               # startle: snaps up, the neck jerks back, both arms flare, talons spread
			sp_p -= 0.2 * k
			nk_p = -0.25 * k
			hips_dy += 0.05 * k
			g_r = 0.22 * u
			c_r = 0.22 * u
			g_e = 0.6 * u
			c_e = 0.6 * u
			claw = u
			hd_p = -0.15 * u
			eye_sy = 1.0 + 0.35 * k
			rate = 18.0
			light_phase = &"alert"
		&"pursue":
			sp_p += 0.14
			hd_p = 0.06
			g_f = 0.15
			g_e = 0.75 + 0.1 * sw * -s_l
			c_f = 0.3
			c_e = 0.55 + 0.1 * sw * s_l
			claw = 0.55 + 0.12 * sin(t * 6.0)
			light_phase = &"chase"
		&"windup":
			var e := _ease(a_u)
			if melee:                                                          # the claw hauled back and up, talons spread wide, the body coiled to the left
				c_f = -0.9 * e
				c_r = 0.35 * e
				c_e = 0.5 * e
				c_ez = 0.4 * e
				claw = 0.2 + 0.8 * e
				sp_y = 0.5 * e
				hips_yaw = 0.2 * e
				sp_p = -0.15 * e
				hips_dy = -0.05 * e
				hd_y = -0.45 * e
				hd_p = 0.08 * e
				th_l = 0.25 * e
				th_r = -0.25 * e
				g_r = -0.1 * e
				g_e = 0.3 * e
				c_f += sin(t * 55.0) * 0.025 * a_u
			else:                                                              # the cannon comes up onto him and its bars charge; the stance braces
				g_f = 0.25 * e
				g_r = -0.06 * e
				g_e = (1.45 + R.aim) * e + 0.12 * (1.0 - e)
				aim_k = e
				aim_up = R.aim
				sp_y = 0.12 * e
				hips_dy = -0.04 * e
				th_l = -0.2 * e
				th_r = 0.25 * e
				hd_y = -0.12 * e
				hd_p = 0.08 * e
				c_f = -0.15 * e
				c_e = 0.3 * e
				claw = 0.3
				g_f += sin(t * 70.0) * 0.01 * a_u
			eye_sy = 1.0 - 0.55 * e
			rate = 16.0
			light_phase = &"windup"
		&"attack":
			if melee:                                                          # the rake: fast across the front, the talons closing through it
				var w_ := clampf(a_u / 0.4, 0.0, 1.0)
				var e := _ease(w_)
				var over := sin((a_u - 0.4) * 9.0) * 0.05 * (1.0 - a_u) if a_u > 0.4 else 0.0
				c_f = lerpf(-0.9, 1.4, e) + over
				c_r = lerpf(0.35, -0.05, e)
				c_e = lerpf(0.5, 1.2, e)
				c_ez = lerpf(0.4, 0.0, e)
				claw = lerpf(1.0, 0.0, clampf((a_u - 0.12) / 0.3, 0.0, 1.0))
				sp_y = lerpf(0.5, -0.55, e)
				hips_yaw = lerpf(0.2, -0.25, e)
				sp_p = lerpf(-0.15, 0.3, e)
				hips_dy = -0.08 * e
				hd_y = lerpf(-0.45, 0.3, e)
				hd_p = 0.15 * e
				th_l = lerpf(0.25, -0.35, e)
				th_r = lerpf(-0.25, 0.2, e)
				g_r = -0.1
				g_e = 0.3
			else:                                                              # the kick of the shot
				var k := 1.0 - a_u
				g_f = 0.25
				g_r = -0.06
				g_e = 1.45 + R.aim + 0.4 * k
				aim_k = 1.0
				aim_up = R.aim + 0.35 * k
				sp_p = -0.15 * k
				sp_y = 0.12
				hips_dy = -0.04
				th_l = -0.2
				th_r = 0.25
				hd_y = -0.12
				hd_p = 0.08 - 0.1 * k
				c_f = -0.15
				c_e = 0.3
				claw = 0.3
			eye_sy = 0.4
			rate = 40.0
			light_phase = &"atk"
		&"recover":
			var e := _ease(a_u)
			if melee:                                                          # stuck low after the rake, the arm heavy across the front, slowly coming back (the opening)
				c_f = lerpf(1.4, 0.1, e)
				c_r = lerpf(-0.05, 0.0, e)
				c_e = lerpf(1.2, 0.2, e)
				claw = 0.2
				sp_y = lerpf(-0.55, 0.0, e)
				hips_yaw = -0.25 * (1.0 - e)
				sp_p = lerpf(0.32, 0.05, e)
				hips_dy = -0.08 * (1.0 - e)
				hd_p = 0.22 * (1.0 - e)
				th_l = -0.35 * (1.0 - e)
				th_r = 0.2 * (1.0 - e)
			else:
				g_f = 0.25 * (1.0 - e)
				g_e = lerpf(1.45 + R.aim, 0.3, e)
				aim_k = 1.0 - e
				aim_up = R.aim
				sp_y = 0.12 * (1.0 - e)
				th_l = -0.2 * (1.0 - e)
				th_r = 0.25 * (1.0 - e)
				hd_y = -0.1 * (1.0 - e)
			eye_sy = lerpf(0.5, 0.65, e)
			rate = 9.0
			light_phase = &"cool"
		&"stagger":
			var u := clampf(st / AI_.stagger, 0.0, 1.0)
			var env := u / 0.12 if u < 0.12 else 1.0 - (u - 0.12) / 0.88
			var f := R.hit_x * sin(R.yaw) + R.hit_z * cos(R.yaw)
			var l := R.hit_x * cos(R.yaw) - R.hit_z * sin(R.yaw)
			var e2 := env * env * 0.5 + env * 0.5
			sp_p = f * 0.65 * e2
			sp_r = -l * 0.4 * e2
			hips_p = f * 0.3 * e2
			hips_r = -l * 0.2 * e2
			hd_p = f * 0.7 * e2 + sin(t * 40.0) * 0.04 * env
			hd_y = l * 0.3 * e2
			hd_r = sin(t * 23.0) * 0.12 * env
			hips_dy = -0.1 * env
			g_r = 0.5 * env
			c_r = 0.5 * env
			g_e = 0.6 * env - f * 0.4 * e2
			c_e = 0.6 * env - f * 0.4 * e2
			claw = env
			th_l = f * 0.45 * e2 - 0.1
			th_r = -f * 0.3 * e2 + 0.15
			kn_l = 0.4 * env
			kn_r = 0.5 * env
			eye_sy = 0.6 + 0.6 * absf(sin(t * 37.0))
			eye_du = sin(t * 29.0) * 0.03 * env
			eye_sq = 0.4 * env
			rate = 24.0
			light_phase = &"flicker"
		&"search":
			var moving := spd > 0.4
			hd_y = sin(t * 1.1) * 0.9 * (0.4 if moving else 1.0)
			hd_p = 0.05 + sin(t * 0.7) * 0.06
			sp_p += 0.06
			g_e = 0.5
			claw = 0.4
			eye_du = sin(t * 1.1) * 0.035
			eye_sq = 0.35
			eye_sy = 0.8
			light_phase = &"search"
		&"dead":
			light_phase = &"dead"
	if R.light == &"red" and state != &"stagger":
		eye_tilt = 0.32
		eye_sy = minf(eye_sy, 0.68) if state != &"alert" else eye_sy
	# ---- a blink now and then on patrol ----
	if R.light == &"green" and not dead:
		blink_t -= dt
		if blink_t <= 0.0:
			blink = 0.14
			blink_t = 2.5 + fmod(t * 7.13, 4.0)
	blink = maxf(0.0, blink - dt)
	if blink > 0.0:
		eye_sy *= 0.12
	# ---- brief flinch (on top of any state) ----
	if R.flinch_t > 0.0 and not dead:
		var p := R.flinch_t / AI_.flinch
		var k := p * p
		var f := R.hit_x * sin(R.yaw) + R.hit_z * cos(R.yaw)
		var l := R.hit_x * cos(R.yaw) - R.hit_z * sin(R.yaw)
		sp_p += f * 0.24 * k
		sp_r += -l * 0.18 * k
		hd_p += f * 0.35 * k
		hd_y += l * 0.25 * k
		g_e += f * 0.25 * k
		c_e += f * 0.25 * k
		hips_dy -= 0.025 * k
		eye_sy *= 1.0 - 0.6 * k
	# ---- death: knees buckle, arms drop, a pop in the chest (the head flies), then the frame topples about its feet and twitches ----
	var fall_rx := 0.0
	var fall_y := 0.0
	if dead:
		var D := R.dead_t
		var f := R.hit_x * sin(R.yaw) + R.hit_z * cos(R.yaw)
		var dirn := -1.0 if f <= 0.0 else 1.0                                  # hit from the front -> falls backwards
		var k1 := _ease(clampf(D / 0.75, 0.0, 1.0))
		var k2 := clampf((D - 0.55) / 0.7, 0.0, 1.0)
		var bounce := sin((D - 1.25) * 11.0) * 0.05 * exp(-(D - 1.25) * 3.5) if D > 1.25 else 0.0
		var fall := minf(1.45, k2 * k2 * 1.45) + bounce
		var tw := maxf(0.0, 1.0 - (D - 1.3) / 3.2) * (1.0 if sin(D * 31.0) * sin(D * 7.3) > 0.2 else 0.0) if D > 1.3 else 0.0
		hips_dy = -0.32 * k1 - 0.1 * k2
		th_l = -0.95 * k1
		th_r = -0.7 * k1
		kn_l = 1.55 * k1
		kn_r = 1.35 * k1
		sp_p = 0.15 * k1 * -dirn
		hd_p = 0.5 * k1
		hd_y = 0.35 * k1
		hd_r = 0.25 * k1
		g_r = -0.45 * k1 + tw * 0.3
		c_r = -0.55 * k1 - tw * 0.2
		g_e = 0.3 * k1 + tw * 0.4
		c_e = 0.15 * k1
		claw = 1.0 - k1 * 0.7 + tw * 0.5
		rate = 14.0
		fall_rx = dirn * -fall * 0.99
		fall_y = 0.12 * (fall - 0.9) if fall > 0.9 else 0.0
		if not popped and D > 0.5:
			popped = true
			if fx != null:
				fx.robot_pop(self)
			_throw_off(j_head, [j_eye[0], j_eye[1], j_m[0]])
			_throw_off(j_tal[1], [])
	# ---- the state colour and how bright it burns (RobotView's light phases) ----
	var lt := R.light
	var target := RobotView.ROBOT_COL_RED if lt == &"red" else (RobotView.ROBOT_COL_GREEN if lt == &"green" else RobotView.ROBOT_COL_OFF)
	col = col.lerp(target, 1.0 - exp(-(30.0 if lt == &"red" else 8.0) * dt))
	var I := 1.0
	match light_phase:
		&"rest":
			I = 0.8 + 0.2 * sin(t * 2.2)
		&"alert":
			I = 1.2 if sin(t * 30.0) > 0.0 else 0.4
		&"chase":
			I = 0.9 + 0.2 * sin(t * 9.0)
		&"windup":
			I = 1.2 if sin(t * (6.0 + 20.0 * a_u) * 2.0) > -0.1 else 0.35
		&"atk":
			I = 1.5
		&"cool":
			I = 0.55 + 0.25 * sin(t * 6.0)
		&"flicker":
			I = 1.1 if sin(t * 83.0) * sin(t * 47.0) > -0.2 else 0.05
		&"search":
			I = 0.6 + 0.45 * (1.0 if sin(t * 3.2) > 0.0 else 0.3)
		&"dead":
			var D := R.dead_t
			if D < 0.15:
				I = 1.6
			elif D < 1.9:
				I = (0.9 if sin(D * 47.0) * sin(D * 19.0) > 0.0 else 0.04) * maxf(0.0, 1.0 - D / 1.9)
			else:
				I = 0.5 if D < 3.2 and sin(D * 29.0) > 0.93 else 0.0
	intensity = I
	var ch := 0.0                       # the cannon's charge: fills through the shot's wind-up, flashes on the shot
	if state == &"windup" and not melee:
		ch = a_u
	elif state == &"attack" and not melee:
		ch = 2.0 - a_u
	var d := batch.data
	var o := row * batch.stride
	d[o] = R.flash
	d[o + 4] = col.r
	d[o + 5] = col.g
	d[o + 6] = col.b
	d[o + 7] = I
	d[o + 8] = 0.15 + ch * 0.85
	d[o + 9] = 0.03 + ch * (0.5 if state == &"attack" else 0.12)
	d[o + 10] = 0.02 + (ch * 0.3 if state == &"attack" else 0.0)
	d[o + 16] = col.r
	d[o + 17] = col.g
	d[o + 18] = col.b
	d[o + 19] = minf(0.9, 0.5 * I)
	d[o + 23] = 0.0 if R.dead else minf(1.0, ch * 0.9)
	update_bar(dt, 2.62 * g_scale, 1.0)
	_tick_debris(dt)
	_debug()
	if not g_visible or culled or (R.shattered and dead):
		_hide()
		return
	_hidden = false
	# ---- ease ----
	var hk := 14.0
	hips_dy = _qq(&"hdy", hips_dy, hk, dt)
	hips_p = _qq(&"hp", hips_p, rate, dt)
	hips_yaw = _qq(&"hyw", hips_yaw, rate, dt)
	hips_r = _qq(&"hr", hips_r, rate, dt)
	sp_p = _qq(&"spp", sp_p, rate, dt)
	sp_y = _qq(&"spy", sp_y, rate, dt)
	sp_r = _qq(&"spr", sp_r, rate, dt)
	nk_p = _qq(&"nkp", nk_p, rate, dt)
	hd_p = _qq(&"hdp", hd_p, rate, dt)
	hd_y = _qq(&"hdy2", hd_y, rate, dt)
	hd_r = _qq(&"hdr", hd_r, rate, dt)
	th_l = _qq(&"thl", th_l, rate, dt)
	th_r = _qq(&"thr", th_r, rate, dt)
	th_l_z = _qq(&"thlz", th_l_z, rate, dt)
	th_r_z = _qq(&"thrz", th_r_z, rate, dt)
	kn_l = _qq(&"knl", kn_l, rate, dt)
	kn_r = _qq(&"knr", kn_r, rate, dt)
	g_f = _qq(&"gf", g_f, rate, dt)
	g_r = _qq(&"gr", g_r, rate, dt)
	g_e = _qq(&"ge", g_e, rate, dt)
	g_ez = _qq(&"gez", g_ez, rate, dt)
	c_f = _qq(&"cf", c_f, rate, dt)
	c_r = _qq(&"cr", c_r, rate, dt)
	c_e = _qq(&"ce", c_e, rate, dt)
	c_ez = _qq(&"cez", c_ez, rate, dt)
	claw = _qq(&"claw", claw, 16.0, dt)
	aim_k = _qq(&"aimk", aim_k, rate, dt)
	aim_up = _qq(&"aimu", aim_up, rate, dt)
	eye_sy = _qq(&"esy", eye_sy, 30.0, dt)
	eye_tilt = _qq(&"etl", eye_tilt, 14.0, dt)
	eye_du = _qq(&"edu", eye_du, 12.0, dt)
	eye_sq = _qq(&"esq", eye_sq, 12.0, dt)
	# ---- the joints ----
	var P := pose
	var sn := sin(R.yaw)
	var cs := cos(R.yaw)
	var root := Transform3D(Basis(Vector3(cs * g_scale, 0.0, -sn * g_scale), Vector3(0.0, g_scale, 0.0), Vector3(sn * g_scale, 0.0, cs * g_scale)), Vector3(R.x, R.y - sink_y, R.z))
	if dead:
		root = root * Transform3D(Basis(Vector3.RIGHT, fall_rx), Vector3(0.0, fall_y, 0.0))
	P.pos[j_hips] = hips_rest + Vector3(0.0, hips_dy, 0.0)
	_jrot(j_hips, Basis.from_euler(Vector3(hips_p, hips_yaw, hips_r), EULER_ORDER_XYZ))
	_jrot(j_spine, Basis.from_euler(Vector3(sp_p, sp_y, sp_r), EULER_ORDER_XYZ))
	_jrot(j_neck, Basis(Vector3.RIGHT, nk_p))
	_jrot(j_head, Basis.from_euler(Vector3(hd_p, hd_y, hd_r), EULER_ORDER_XYZ))
	_arm(j_sh_g, j_el_g, -1.0, g_f, g_r, g_e, g_ez)
	_arm(j_sh_c, j_el_c, 1.0, c_f, c_r, c_e, c_ez)
	_jrot(j_wr_g, Basis())
	_jrot(j_wr_c, Basis(Vector3.RIGHT, -0.15 * claw))
	for i in 3:                                                                # the talons curl in towards the body: open = swung out
		_jrot(j_tal[i], Basis(Vector3.BACK, 0.75 * claw + 0.05 * (i - 1)) * Basis(Vector3.UP, (i - 1) * 0.25 * claw))
	_jrot(j_tal[3], Basis(Vector3.BACK, -0.6 * claw))
	for k in 2:
		var th := th_l if k == 0 else th_r
		var thz := th_l_z if k == 0 else th_r_z
		var kn := kn_l if k == 0 else kn_r
		_jrot(j_th[k], Basis.from_euler(Vector3(th, 0.0, thz), EULER_ORDER_XYZ))
		_jrot(j_kn[k], Basis(Vector3.RIGHT, kn))
		_jrot(j_ft[k], Basis.from_euler(Vector3(clampf(-(th + kn) - hips_p, -0.7, 0.7), 0.0, -thz * 0.8), EULER_ORDER_XYZ))
	for k in 2:                                                                # the eyes: narrowed / slanted / looking aside, in the screen's own plane
		var s := 1.0 if k == 0 else -1.0
		var sy := maxf(0.06, eye_sy * (1.0 - (eye_sq if k == 0 else 0.0)))
		var m := plate * Basis(Vector3.BACK, s * eye_tilt) * Basis.from_scale(Vector3(1.0, sy, 1.0)) * plate_t
		P.rot[j_eye[k]] = rb[j_eye[k]] * m
		P.pos[j_eye[k]] = eye_rest[k] + plate * Vector3(eye_du, 0.0, 0.0)
	P.compose(root)
	if aim_k > 0.001:
		_aim_gun(root, aim_up, aim_k)
	var gone := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), P.world[j_spine].origin)      # (thrown off: drawn on the debris row, a point here)
	for j: int in _detached:
		P.world[j] = gone
	upload()


## a joint's rotation on top of its rest
func _jrot(j: int, b: Basis) -> void:
	pose.rot[j] = rb[j] * b


## one arm. s: -1 the gun arm (the robot's right), +1 the claw arm. Upper arm: swung forward (f), raised (r); forearm: forward and up (e), out (ez).
func _arm(j_sh: int, j_el: int, s: float, f: float, r: float, e: float, ez: float) -> void:
	_jrot(j_sh, Basis(Vector3.UP, -s * f) * Basis(Vector3.BACK, s * r))
	_jrot(j_el, Basis(Vector3.RIGHT, -e) * Basis(Vector3.BACK, s * ez))


## the cannon turned to look straight down the robot's aim (its pitch `up`), blended in by k; the hand stays where the arm put it
func _aim_gun(root: Transform3D, up: float, k: float) -> void:
	var P := pose
	var w := P.world[j_wr_g]
	var sc := w.basis.get_scale()
	var dir := (root.basis.orthonormalized() * Vector3(0.0, sin(up), cos(up))).normalized()
	var yv := -dir
	var zv := (Vector3.UP - dir * Vector3.UP.dot(dir)).normalized()
	var aimed := Basis(yv.cross(zv), yv, zv)
	var q := w.basis.orthonormalized().get_rotation_quaternion().slerp(aimed.get_rotation_quaternion(), clampf(k, 0.0, 1.0))
	var nw := Transform3D(Basis(q).scaled(sc), w.origin)
	P.world[j_wr_g] = nw
	P.world[j_muzzle] = nw * Transform3D(P.rot[j_muzzle].scaled_local(P.scl[j_muzzle]), P.pos[j_muzzle])


func _hide() -> void:
	if _hidden:
		return
	_hidden = true
	for j in pose.world.size():
		batch.hide_slot(row, j)
	batch.data[row * batch.stride + 43] = -1.0


## The death throws a piece off: it leaves the body (its world matrix stays as it was thrown) and flies on the debris row.
func _throw_off(j: int, kids: Array) -> void:
	if deb_row < 0:
		deb_row = batch.acquire()
		var dd := batch.data
		var oo := deb_row * batch.stride
		dd[oo + 1] = 1.0
		dd[oo + 43] = -1.0
	var b := Debris.new()
	b.j = j
	for c: int in kids:
		b.kids.append(c)
	var xf := pose.world[j]
	b.pos = xf.origin
	b.rot = xf.basis.orthonormalized().get_euler(EULER_ORDER_XYZ)
	var side := Vector3(cos(R.yaw), 0.0, -sin(R.yaw)) * (randf() * 2.0 - 1.0)
	b.v = side * 1.6 + Vector3(R.hit_x, 0.0, R.hit_z) * 2.2 + Vector3(0.0, 3.6 + randf() * 1.5, 0.0)
	b.w = Vector3(randf() * 8.0 - 4.0, randf() * 6.0 - 3.0, randf() * 8.0 - 4.0)
	deb.append(b)
	_detached[j] = true
	for c: int in kids:
		_detached[c] = true
	batch.hide_slot(row, j)
	_place_debris(b)


func _place_debris(b: Debris) -> void:
	var sc := pose.world[j_hips].basis.get_scale().x
	var xf := Transform3D(Basis.from_euler(b.rot, EULER_ORDER_XYZ).scaled(Vector3(sc, sc, sc)), b.pos)
	batch.set_slot(deb_row, b.j, xf)
	for c in b.kids:
		batch.set_slot(deb_row, c, xf * Transform3D(pose.rot[c].scaled_local(pose.scl[c]), pose.pos[c]))


func _tick_debris(dt: float) -> void:
	if deb.is_empty() or deb_row < 0:
		return
	batch.data[deb_row * batch.stride] = R.flash
	for b in deb:
		if b.rest:
			# (RobotView, BUG-109: a piece that came to rest on a moving solid drops again when it has gone)
			b.recheck -= dt
			if b.recheck > 0.0:
				continue
			b.recheck = 0.25
			var gy0 := maxf(0.0, R.world.ground_height(b.pos.x, b.pos.z, 0.1, b.pos.y + 0.5))
			if b.pos.y > gy0 + 0.3:
				b.rest = false
				b.v = Vector3.ZERO
			else:
				continue
		b.v.y -= 15.0 * dt
		b.pos += b.v * dt
		b.rot += b.w * dt
		var gy := maxf(0.0, R.world.ground_height(b.pos.x, b.pos.z, 0.1, b.pos.y + 0.5))
		if b.pos.y < gy + 0.08:
			b.pos.y = gy + 0.08
			if b.v.y < -2.5:
				b.v.y *= -0.35
				b.v.x *= 0.6
				b.v.z *= 0.6
				b.w *= 0.6
			else:
				b.rest = true
		_place_debris(b)


## AI debug overlay: state label above the robot and the alert-radius ring on the ground (Config.ai_debug), as RobotView's. Nodes only while it is on: it is a dev tool.
func _debug() -> void:
	var on := Config.ai_debug != 0
	if on and _dbg == null:
		_dbg = Label3D.new()
		_dbg.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_dbg.no_depth_test = true
		_dbg.pixel_size = 0.006
		_dbg.font_size = 28
		_dbg.outline_size = 8
		_dbg.render_priority = 20
		Game.level.add_child(_dbg)
		_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.985
		tm.outer_radius = 1.0
		tm.rings = 96
		tm.ring_segments = 3
		_ring.mesh = tm
		var rm := StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_ring.material_override = rm
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Game.level.add_child(_ring)
	if _dbg == null:
		return
	_dbg.visible = on
	_ring.visible = on
	if not on:
		return
	_dbg.position = Vector3(R.x, R.y + 3.2, R.z)
	_ring.position = Vector3(R.x, R.y + 0.06, R.z)
	_ring.scale = Vector3(Config.ai_alert_radius, Config.ai_alert_radius, Config.ai_alert_radius)
	var rm2: StandardMaterial3D = _ring.material_override
	rm2.albedo_color = Color(RobotView.ROBOT_COL_RED if R.light == &"red" else RobotView.ROBOT_COL_GREEN, 0.12 if R.dead else 0.5)
	var sig := "%s%s%d%d%s%s" % [R.state, R.light, roundi(R.hp), roundi(R.poise / 10.0), R.slot, str(floori(R.state_t)) if R.state_t < 9.0 else "9"]
	if sig != _dsig:
		_dsig = sig
		_dbg.modulate = Color(1.0, 0.35, 0.29) if R.light == &"red" else (Color(0.43, 1.0, 0.6) if R.light == &"green" else Color(0.47, 0.47, 0.47))
		_dbg.text = "#%s %s\nhp %d  light %s\npoise %d%s  t %.1f" % [str(R.num).pad_zeros(2), String(R.state).to_upper(), roundi(R.hp), R.light, roundi(R.poise), ("  slot " + R.slot) if R.slot != &"" else "", R.state_t]
