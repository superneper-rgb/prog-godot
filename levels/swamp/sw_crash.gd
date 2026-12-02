class_name SwCrash
extends Cutscene
## The swamp's opening (reworked 2026-11-29): the train tears out of SERN's portal and crashes into the swamp; Prog picks himself up; the Ticket Man scrambles out panicking, lunges for Prog's gun,
## and both wrestle over the physical Deagle (driven with 2-bone IK on both rigs and real tug-of-war impulses) onto their knees until the muzzle twists onto the Ticket Man and goes off.

const PORTAL := Vector3(1.0, 9.0, -112.0)
const SPLASH := Vector3(1.0, 0.0, -95.0)
const ENGINE_REST := Vector3(-3.4, 0.0, -62.6)
const ENGINE_YAW := -0.18
const ENGINE_ROLL := 1.32
const TENDER_REST := Vector3(4.0, 0.0, -74.5)
const TENDER_YAW := 0.95
const TENDER_ROLL := -0.5
const LAND := Vector3(6.5, 0.0, -66.5)
const TM_OUT := Vector3(-0.6, 0.0, -68.2)
const PROG_YAW := -1.6
const GUN := "deagle"

# Deagle local landmarks (+Z muzzle, +Y up, +X Prog's left): Prog grips handle/rear, Ticket Man grabs front barrel/frame
const GUN_R := Vector3(-0.0655, -0.1132, -0.1140)
const GUN_L := Vector3(0.052, -0.065, -0.030)
const TM_GRAB_R := Vector3(0.052, 0.024, 0.145)       # +X is Ticket Man's right side when facing Prog
const TM_GRAB_L := Vector3(-0.052, 0.014, 0.125)      # -X is Ticket Man's left side when facing Prog
const GUN_MUZZLE := Vector3(0.0, 0.03, 0.27)

# Separation between Prog's root and Ticket Man's root during the grapple (plenty of face/knee clearance while staying inside both arm reaches)
const SEP_STAND := 1.30
const SEP_KNEEL := 1.36

# Fixed crash timeline (tight, kinetic): portal opens -> train out -> water impact -> tree crash -> Prog lands -> get-up
const T_OPEN := 0.2
const T_OUT := 0.9
const T_WATER := 1.8
const T_TREE := 3.6
const T_LAND := 4.0
const T_UP := 5.0

var lv: SwampLevel
var play := false
var t := 0.0
var train: UfTrain
var tm: OutcastNpc
var portal: MeshInstance3D
var portal_mat: ShaderMaterial
var flash: OmniLight3D
var fire: OmniLight3D
var fill: OmniLight3D
var said: Dictionary = {}
var at: Dictionary = {}
var end_t := 0.0

var _prev := 0.0
var _dt := 0.016
var _armed_was := false
var _idx_was := 0
var _probe: SkinProbe = null
var _voices: Array = []
var _rng := RandomNumberGenerator.new()
var _bang_done := false
var _kneel_thud := false
var _tm_thud := false

# Physical cutscene Deagle prop + muzzle flash quad (immune to Combat.update overwriting P.armed)
var _gun: Node3D = null
var _gun_flash: MeshInstance3D = null
var _gun_flash_t := 0.0

# Struggle choreography state (computed deterministically from t each frame)
var _tm_root := Transform3D.IDENTITY
var _tm_fall := 0.0
var _tm_grab := 0.0
var _tm_knees := 0.0
var _prog_knees := 0.0
var _shift := 0.0           # shared world translation along Prog->TM line (same direction for both: real tug-of-war!)
var _stretch := 0.0         # tiny elastic distance modulation (clamped to +-0.035m)
var _gun_w := 0.0           # 0..1 Prog right hand on gun
var _gun_lw := 0.0          # 0..1 Prog left hand on gun
var _recoil := 0.0          # 0..1 post-shot recoil kick
var _gun_off := Vector3.ZERO
var _gun_rot := Vector3.ZERO


func setup(level: SwampLevel) -> void:
	lv = level
	_rng.seed = 99
	train = UfTrain.new(null, null)
	train.name = "Wreck"
	lv.add_child(train)
	train.build_wreck(lv.world)
	portal_mat = ShaderMaterial.new()
	portal_mat.shader = load("res://levels/shaders/uf_portal.gdshader")
	portal_mat.set_shader_parameter(&"seed", 4.2)
	portal_mat.set_shader_parameter(&"open", 0.0)
	portal = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(16.0, 16.0)
	portal.mesh = q
	portal.material_override = portal_mat
	portal.position = PORTAL
	portal.rotation.y = PI
	portal.visible = false
	lv.add_child(portal)
	flash = OmniLight3D.new()
	flash.light_color = Color(0.7, 0.45, 1.0)
	flash.omni_range = 40.0
	flash.light_energy = 0.0
	flash.position = PORTAL
	lv.add_child(flash)
	fire = OmniLight3D.new()
	fire.light_color = Color(1.0, 0.45, 0.2)
	fire.omni_range = 12.0
	fire.light_energy = 0.0
	lv.add_child(fire)
	fill = OmniLight3D.new()
	fill.light_color = Color(0.74, 0.80, 1.0)
	fill.light_energy = 0.0
	fill.omni_range = 11.0
	fill.omni_attenuation = 1.3
	fill.light_specular = 0.25
	lv.add_child(fill)
	_build_gun()
	tm = OutcastNpc.new("ticketman")
	tm.name = "TicketMan"
	lv.add_child(tm)
	tm.visible = false
	_rest_wreck()
	_lay_tm()


func _build_gun() -> void:
	var ps: PackedScene = load("res://assets/weapons/%s.glb" % GUN)
	_gun = ps.instantiate() as Node3D if ps != null else Node3D.new()
	_gun.name = "CrashDeagle"
	_gun.visible = false
	lv.add_child(_gun)
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for py in 64:
		for px in 64:
			var u := (float(px) + 0.5) / 32.0 - 1.0
			var v := (float(py) + 0.5) / 32.0 - 1.0
			var r := sqrt(u * u + v * v)
			var ang := atan2(v, u)
			var rays := 0.55 + 0.45 * pow(absf(cos(ang * 4.0)), 3.0)
			var core := clampf(1.0 - r / (0.95 * rays), 0.0, 1.0)
			var a := pow(core, 2.0)
			var hot := clampf(1.0 - r * 2.4, 0.0, 1.0)
			img.set_pixel(px, py, Color(1.0, lerpf(0.55, 0.98, hot), lerpf(0.15, 0.85, hot), a))
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_texture = ImageTexture.create_from_image(img)
	fm.albedo_color = Color(1.0, 0.9, 0.6, 1.0)
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	fm.disable_fog = true
	var qm := QuadMesh.new()
	qm.size = Vector2(0.58, 0.58)
	_gun_flash = MeshInstance3D.new()
	_gun_flash.mesh = qm
	_gun_flash.material_override = fm
	_gun_flash.position = GUN_MUZZLE + Vector3(0.0, 0.0, 0.05)
	_gun_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gun_flash.visible = false
	_gun.add_child(_gun_flash)


## The wreck where it came to rest (and the Ticket Man's body), as the level is after the cutscene.
func _rest_wreck() -> void:
	var g := lv.ground.ground_y(ENGINE_REST.x, ENGINE_REST.z)
	train.engine.transform = Transform3D(Basis(Vector3.UP, ENGINE_YAW) * Basis(Vector3.BACK, ENGINE_ROLL), Vector3(ENGINE_REST.x, g + 0.9, ENGINE_REST.z))
	var g2 := lv.ground.ground_y(TENDER_REST.x, TENDER_REST.z)
	train.tender.transform = Transform3D(Basis(Vector3.UP, TENDER_YAW) * Basis(Vector3.BACK, TENDER_ROLL), Vector3(TENDER_REST.x, g2 + 0.5, TENDER_REST.z))
	fire.position = train.engine.transform * Vector3(0.0, 1.0, 1.0)
	fire.light_energy = 1.6
	lv.world.add({"kind": "box", "cx": ENGINE_REST.x, "cz": ENGINE_REST.z, "hx": 1.9, "hz": 7.0, "yaw": ENGINE_YAW, "bottom": g - 1.0, "top": g + 2.6, "tag": "wall"})
	lv.world.add({"kind": "box", "cx": TENDER_REST.x, "cz": TENDER_REST.z, "hx": 1.6, "hz": 3.2, "yaw": TENDER_YAW, "bottom": g2 - 1.0, "top": g2 + 3.0, "tag": "wall"})


func _lay_tm() -> void:
	var p := _struggle_tm_spot(SEP_KNEEL)
	tm.visible = true
	_tm_fall = 1.0
	_tm_grab = 0.0
	_tm_knees = 0.0
	_pose_tm_body(p, _tm_yaw(), 1.0, 1.0, 0.0, 0.0, 0.0)


# ---- running it -------------------------------------------------------------------------------------------------------------------------------------------------------------

func _len(id: String) -> float:
	var st := SwLines.clip(id)
	return st.get_length() if st != null else 1.2


func start() -> void:
	on = true
	t = 0.0
	_prev = -1.0
	_dt = 0.016
	said = {}
	_voices.clear()
	_bang_done = false
	_kneel_thud = false
	_tm_thud = false
	_tm_fall = 0.0
	_tm_grab = 0.0
	_tm_knees = 0.0
	_prog_knees = 0.0
	_shift = 0.0
	_stretch = 0.0
	_gun_w = 0.0
	_gun_lw = 0.0
	_recoil = 0.0
	_gun_flash_t = 0.0
	_gun.visible = false
	_gun_flash.visible = false
	var P := Game.player
	_armed_was = P.armed
	_idx_was = P.weapon_idx
	P.armed = false
	P.aiming = false
	P.vx = 0.0
	P.vz = 0.0
	_hide_tm()
	portal.visible = true
	# Tight, overlapping timeline (~32s total): every line drives real physical beats with zero dead air
	at["groan"] = T_UP - 0.35
	at["grunt"] = T_UP + 0.85
	at["up_end"] = T_UP + 3.20                                   # matches _body() last keyframe (3.20s) exactly
	at["huh"] = at["up_end"] + 0.15
	at["tm_out"] = at["huh"] + maxf(0.75, _len("p_crash_03") + 0.25)
	at["t1"] = at["tm_out"] + 0.25                               # TM scrambles out yelling immediately
	at["t2"] = at["t1"] + maxf(3.6, _len("t_crash_01") - 0.25)   # frantic pace, minimal gap
	at["draw"] = at["t2"] + maxf(2.4, _len("t_crash_02") * 0.52) # Prog calmly draws the Deagle as TM freaks out about the trees
	at["t3"] = at["t2"] + maxf(4.2, _len("t_crash_02") - 0.45)   # TM spots the gun and lunges
	at["lunge"] = at["t3"] + 0.10
	at["reach"] = at["lunge"] + 0.52                             # clamps onto the barrel!
	at["p4"] = at["reach"] + maxf(1.8, _len("t_crash_03") - 1.15)
	at["close"] = at["p4"] + 0.55                                # tight hands-on-gun close-up cut
	at["t4"] = at["p4"] + maxf(1.9, _len("p_crash_04") - 0.55)
	at["knees"] = at["t4"] + 0.30                                # crash hard onto their knees
	at["p5"] = at["t4"] + maxf(2.1, _len("t_crash_04") - 0.35)   # "Let go!"
	at["bang"] = at["p5"] + maxf(0.65, _len("p_crash_05") + 0.08)
	at["t5"] = at["bang"] + 0.20                                 # "...oh."
	at["stand"] = at["bang"] + 1.05
	at["sigh"] = at["stand"] + 0.95
	at["walk"] = at["sigh"] + maxf(0.85, _len("p_crash_06") + 0.20)
	end_t = at["walk"] + 2.10
	enter_cine(true)
	lv.hush = true
	update(0.0)


func skip() -> void:
	if not on:
		return
	_stop_voice()
	t = end_t
	_finish()


func _finish() -> void:
	on = false
	_stop_voice()
	fill.light_energy = 0.0
	portal.visible = false
	flash.light_energy = 0.0
	_gun.visible = false
	_gun_flash.visible = false
	_rest_wreck()
	_lay_tm()
	var P := Game.player
	var stand := _prog_stand_spot()
	if t < at["walk"] + 0.5:
		P.x = stand.x
		P.z = stand.z
		P.y = lv.ground.ground_y(stand.x, stand.z)
		P.yaw = 0.35
	P.vx = 0.0
	P.vz = 0.0
	P.armed = _armed_was
	P.weapon_idx = _idx_was
	P.aiming = false
	var an: Animator = Game.animator
	if an != null:
		an.pose_hook = Callable()
		an.actor.rotation = Vector3(0.0, P.yaw, 0.0)
	Game.rig.yaw = P.yaw
	Game.rig.snap_to(P)
	leave_cine()
	lv.hush = false
	Game.story_set("swCrashSeen")
	lv.crash_done()


func update(dt: float) -> void:
	if not on:
		return
	if Game.ui.dlg_req or (Inp.using_pad and Inp.btn(&"attack").pressed):
		Game.ui.dlg_req = false
		Inp.btn(&"attack").pressed = false
		skip()
		return
	_dt = maxf(0.001, dt)
	_prev = t
	t += dt
	_gun_flash_t = maxf(0.0, _gun_flash_t - dt)
	_struggle_state()
	_events()
	_train(dt)
	_ticket_man()
	_prog(dt)
	_camera()
	if t >= end_t:
		_finish()


func _crossed(T: float) -> bool:
	return _prev < T and t >= T


func _say(id: String, where: Vector3) -> void:
	if said.has(id):
		return
	said[id] = true
	var st := SwLines.clip(id)
	var dur := _len(id)
	if st != null:
		var v: Variant = Game.sfx.clip_at(st, where.x, where.y + 1.5, where.z, {"range": 60.0, "ref": 6.0, "gain": 1.4, "voice": true})
		if v != null:
			_voices.append(v)
	Game.hud.subtitle({"name": SwLines.who(id), "text": SwLines.text(id), "dur": dur + 0.35})


func _stop_voice() -> void:
	for v: Variant in _voices:
		if v != null and v.has_method(&"stop_now"):
			v.stop_now()
	_voices.clear()
	Game.hud.subtitles_clear()


func _sfx(file: String, p: Vector3, gain: float = 1.0, rng: float = 120.0) -> void:
	var st: AudioStream = load("res://assets/sfx/swamp/" + file + ".wav") if ResourceLoader.exists("res://assets/sfx/swamp/" + file + ".wav") else null
	if st != null:
		Game.sfx.clip_at(st, p.x, p.y, p.z, {"range": rng, "ref": 12.0, "gain": gain})


func _events() -> void:
	var P := Game.player
	var pp := Vector3(P.x, P.y, P.z)
	if _crossed(T_OPEN):
		_sfx("portal_tear", PORTAL, 1.3, 250.0)
	if _crossed(T_WATER):
		_sfx("train_splash", SPLASH, 1.5, 250.0)
	if _crossed(T_TREE - 0.12):
		_sfx("train_impact", ENGINE_REST, 1.6, 250.0)
	if _crossed(T_TREE):
		Game.fx.explosion(ENGINE_REST + Vector3(0.0, 2.0, 5.0), 3.0)
		Game.fx.sparks(ENGINE_REST + Vector3(0.0, 2.0, 5.5), 40, 9.0)
	if _crossed(T_LAND):
		_sfx("body_thud", LAND, 1.4, 60.0)
		Game.fx.dust(_land_spot(), 18, 1.2)
	if _crossed(T_TREE + 0.8):
		_sfx("wreck_settle", ENGINE_REST, 1.0, 120.0)
	if _crossed(at["groan"]):
		_say("p_crash_01", pp)
	if _crossed(at["grunt"]):
		_say("p_crash_02", pp)
	if _crossed(at["huh"]):
		_say("p_crash_03", pp)
	if _crossed(at["t1"]):
		_say("t_crash_01", tm.position)
	if _crossed(at["t2"]):
		_say("t_crash_02", tm.position)
	if _crossed(at["t3"]):
		_say("t_crash_03", tm.position)
	if _crossed(at["p4"]):
		_say("p_crash_04", pp)
	if _crossed(at["t4"]):
		_say("t_crash_04", tm.position)
	if not _kneel_thud and _crossed(at["knees"] + 0.34):
		_kneel_thud = true
		var mid := (_prog_spot() + _struggle_tm_spot(SEP_KNEEL)) * 0.5
		_sfx("body_thud", mid, 0.85, 45.0)
		Game.fx.dust(mid, 12, 0.8)
	if _crossed(at["p5"]):
		_say("p_crash_05", pp)
	if _crossed(at["bang"]):
		_bang()
	if not _tm_thud and _crossed(at["bang"] + 0.44):
		_tm_thud = true
		_sfx("body_thud", tm.position, 1.15, 55.0)
		Game.fx.dust(tm.position, 14, 0.9)
	if _crossed(at["t5"]):
		_say("t_crash_05", tm.position)
	if _crossed(at["sigh"]):
		_say("p_crash_06", pp)


func _bang() -> void:
	_bang_done = true
	_gun_flash_t = 0.14
	var P := Game.player
	var muz := _gun.to_global(GUN_MUZZLE) if _gun.visible else Vector3(P.x, P.y + 0.85, P.z) + _line_dir() * 0.65
	var chest_pos: Vector3 = tm.view.pose.world[tm._j["chest"]].origin if tm != null else (tm.position + Vector3(0.0, 0.65, 0.0))
	var d := _line_dir()
	Game.sfx.play_at(GUN, muz.x, muz.y, muz.z, {"range": 120.0})
	Game.fx.sparks(muz, 16, 5.5)
	Game.fx._blood_spray(chest_pos, d.x, d.z, 22, 3.8)
	flash.position = muz
	flash.light_color = Color(1.0, 0.78, 0.42)
	flash.omni_range = 12.0
	flash.light_energy = 9.0


# ---- struggle choreography (pure function of t: sharp jerky yanks, zero symmetric thrusting) --------------------------------------------------------------------------------

## Fast-attack / stiff-rebound yank impulse starting at t0, duration dur
static func _yank(tt: float, t0: float, dur: float) -> float:
	var u := clampf((tt - t0) / dur, 0.0, 1.0)
	if u <= 0.0 or u >= 1.0:
		return 0.0
	return sin(u * PI) * (1.0 - 0.35 * u)


func _struggle_state() -> void:
	var r: float = at["reach"]
	var k0: float = at["knees"]
	var b: float = at["bang"]
	var st: float = at["stand"]
	var draw0: float = at["draw"]
	var sigh0: float = at["sigh"]

	# Prog draws the gun from his hip (draw0..+0.42), keeps his right hand locked at weight 1.0 the entire time it's visible, then lowers it to his hip and holsters (st+0.05..+0.50)
	var gun_on := t >= draw0 + 0.05 and t < st + 0.50
	_gun_w = 1.0 if gun_on else 0.0
	# Prog's left hand clasps onto the gun as TM lunges in, releases right after the shot
	_gun_lw = ease_out(seg(t, at["lunge"] + 0.15, r + 0.10)) * (1.0 - ease_(seg(t, b + 0.15, b + 0.50)))
	# Ticket Man clamps onto the barrel at reach, flies off immediately at bang (zero delay!)
	_tm_grab = ease_out(seg(t, r - 0.12, r + 0.08)) * (1.0 - ease_out(seg(t, b, b + 0.08)))
	# Crash onto their knees fast (0.36s), Ticket Man stays down as he falls, Prog rises at stand
	var kn_in := ease_in(seg(t, k0, k0 + 0.36))
	_tm_knees = kn_in * (1.0 - ease_out(seg(t, b, b + 0.35)))
	_prog_knees = kn_in * (1.0 - ease_(seg(t, st, st + 0.85)))
	# Immediate violent knockback on the gunshot (0.0s delay -> slams flat in 0.46s)
	_tm_fall = ease_out(seg(t, b, b + 0.46))
	# Sharp upward gun recoil at bang
	_recoil = exp(-maxf(0.0, t - b) * 9.5) * (1.0 if t >= b else 0.0)

	# Discrete asymmetric tug impulses along the SAME world line (both bodies move together!)
	var g := _tm_grab
	if g <= 0.001:
		_shift = 0.0
		_stretch = 0.0
		_gun_off = Vector3.ZERO
		_gun_rot = Vector3.ZERO
		return

	# Sequence of jerky wrestling bursts (positive = TM yanks toward himself; negative = Prog wrenches back)
	var y1 := _yank(t, r + 0.00, 0.55)       # TM lunges & yanks hard
	var y2 := _yank(t, r + 0.75, 0.65)       # Prog wrenches back toward his hip
	var y3 := _yank(t, r + 1.55, 0.60)       # TM twists hard right
	var y4 := _yank(t, at["p4"] + 0.25, 0.70)# Prog braces & pulls down-left ("Easy!")
	var y5 := _yank(t, at["t4"] - 0.10, 0.60)# TM yanks hard ("Gimme the gun!") -> drops them to knees
	var y6 := _yank(t, k0 + 0.45, 0.60)      # frantic wrench left on knees
	var y7 := _yank(t, k0 + 1.15, 0.60)      # wrench right
	var y8 := _yank(t, at["p5"] - 0.05, 0.55)# Prog pulls back ("Let go!")
	var final_pull := ease_in(seg(t, b - 0.42, b)) # TM's last desperate yank straight at his own chest!

	var raw_shift := 0.11 * y1 - 0.12 * y2 + 0.09 * y3 - 0.11 * y4 + 0.13 * y5 - 0.10 * y6 + 0.11 * y7 - 0.12 * y8 + 0.10 * final_pull
	# High-frequency muscle strain micro-tremor (tiny, 1.5 cm, feels like white-knuckle grip tension)
	var jitter := (sin(t * 27.0) * 0.009 + sin(t * 41.0) * 0.006) * g
	_shift = (raw_shift + jitter) * g
	_stretch = clampf((0.03 * y1 + 0.025 * y5 - 0.025 * y4 + 0.03 * final_pull) * g, -0.035, 0.035)

	# Gun position offset in struggle frame (x = side, y = up, z = along Prog->TM)
	var gx := (0.09 * y3 - 0.10 * y4 + 0.11 * y6 - 0.10 * y7 + 0.05 * y1) * g * (1.0 - final_pull * 0.85)
	var gy := (0.11 * y1 - 0.08 * y2 + 0.08 * y3 - 0.10 * y4 + 0.06 * y6 - 0.04 * y7 + 0.03 * final_pull) * g
	var gz := (0.06 * y1 - 0.06 * y2 + 0.05 * y5 - 0.05 * y8 + 0.05 * final_pull) * g
	_gun_off = Vector3(gx, gy, gz)

	# Gun orientation during struggle: twisted sideways/upward while wrestling, then snaps straight at TM's chest right before bang!
	var pitch := (-0.28 * y1 + 0.22 * y2 - 0.25 * y3 + 0.30 * y4 - 0.20 * y6 + 0.18 * y7) * g
	var yaw := (0.42 * y3 - 0.45 * y4 + 0.48 * y6 - 0.44 * y7 - 0.25 * y2) * g
	var roll := (0.55 * y1 - 0.50 * y3 + 0.60 * y6 - 0.55 * y7) * g
	# Just before bang, TM yanks the barrel directly onto his own chest line (yaw -> 0, pitch -> slight upward into chest)
	pitch = lerpf(pitch, -0.06, final_pull)
	yaw = lerpf(yaw, 0.0, final_pull)
	roll = lerpf(roll, 0.15, final_pull)
	_gun_rot = Vector3(pitch, yaw, roll)


# ---- the train: out of the portal, into the water, along the furrow, into the tree --------------------------------------------------------------------------------------------

func _train(dt: float) -> void:
	var o := ease_(seg(t, T_OPEN, T_OPEN + 0.65)) * (1.0 - ease_(seg(t, T_TREE + 1.0, T_TREE + 2.2)))
	portal_mat.set_shader_parameter(&"open", o)
	portal.visible = o > 0.01
	if not _bang_done:
		flash.position = PORTAL
		flash.light_color = Color(0.7, 0.45, 1.0)
		flash.omni_range = 40.0
		flash.light_energy = o * 4.5
	else:
		flash.light_energy = maxf(0.0, flash.light_energy - dt * 48.0)
	if t < T_OUT:
		train.engine.visible = false
		train.tender.visible = false
		return
	train.engine.visible = true
	train.tender.visible = true
	if t < T_TREE:
		var e := _engine_xf(t)
		train.engine.transform = e
		train.tender.transform = _tender_xf(t)
		if t > T_WATER:
			var nose := e.origin + e.basis.z * 6.0
			if _rng.randf() < dt * 36.0:
				Game.fx.dust(Vector3(nose.x, 0.2, nose.z), 7, 1.6)
				Game.fx.ripple(nose.x, SwGround.WATER_Y + 0.02, nose.z, 4.2, 1.3, 0.5)
			if _rng.randf() < dt * 24.0:
				Game.fx.sparks(e.origin + Vector3(0.0, 0.4, 0.0), 7, 6.5)
	else:
		var k := ease_out(seg(t, T_TREE, T_TREE + 0.45))
		var g := lv.ground.ground_y(ENGINE_REST.x, ENGINE_REST.z)
		var rest := Transform3D(Basis(Vector3.UP, ENGINE_YAW) * Basis(Vector3.BACK, ENGINE_ROLL), Vector3(ENGINE_REST.x, g + 0.9, ENGINE_REST.z))
		var from := _engine_xf(T_TREE)
		train.engine.transform = Transform3D(from.basis.slerp(rest.basis, k), from.origin.lerp(rest.origin, k))
		# Pure function of t (fixes old frame-rate-dependent exponential lerp snap)
		var g2 := lv.ground.ground_y(TENDER_REST.x, TENDER_REST.z)
		var trest := Transform3D(Basis(Vector3.UP, TENDER_YAW) * Basis(Vector3.BACK, TENDER_ROLL), Vector3(TENDER_REST.x, g2 + 0.5, TENDER_REST.z))
		var tfrom := _tender_xf(T_TREE)
		var tk := ease_out(seg(t, T_TREE, T_TREE + 0.75))
		train.tender.transform = Transform3D(tfrom.basis.slerp(trest.basis, tk), tfrom.origin.lerp(trest.origin, tk))
		fire.position = train.engine.transform * Vector3(0.0, 1.0, 1.0)
		fire.light_energy = (1.7 + 0.5 * sin(t * 13.0) + 0.3 * sin(t * 7.1)) * ease_(seg(t, T_TREE, T_TREE + 0.25))
		if _rng.randf() < dt * 3.5:
			Game.fx.sparks(fire.position, 4, 3.0)


func _engine_xf(tt: float) -> Transform3D:
	var a := PORTAL + Vector3(0.0, -2.0, 0.0)
	if tt < T_WATER:
		var u := seg(tt, T_OUT, T_WATER)
		var p := a.lerp(Vector3(SPLASH.x, 1.1, SPLASH.z), u)
		p.y += 1.6 * sin(u * PI) * (1.0 - u)
		var pitch := lerpf(0.0, 0.28, u)
		return Transform3D(Basis(Vector3.UP, 0.02) * Basis(Vector3.RIGHT, pitch), p)
	var u2 := seg(tt, T_WATER, T_TREE)
	var s := ease_out(u2)
	var g := lv.ground.ground_y(ENGINE_REST.x, ENGINE_REST.z)
	var p2 := Vector3(SPLASH.x, 1.1, SPLASH.z).lerp(Vector3(ENGINE_REST.x, g + 1.0, ENGINE_REST.z - 1.5), s)
	p2.y += 0.55 * absf(sin(u2 * 10.0)) * (1.0 - u2)
	var roll := ENGINE_ROLL * 0.72 * ease_in(seg(u2, 0.4, 1.0))
	var yaw := lerpf(0.02, ENGINE_YAW, u2)
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, 0.28 * (1.0 - u2)), p2)


func _tender_xf(tt: float) -> Transform3D:
	var lag := _engine_xf(maxf(T_OUT, tt - 0.52))
	return Transform3D(lag.basis * Basis(Vector3.UP, 0.45 * seg(tt, T_WATER + 0.6, T_TREE)), lag.origin - lag.basis.z * 3.0)


# ---- geometry helpers ------------------------------------------------------------------------------------------------------------------------------------------------------

func _land_spot() -> Vector3:
	return Vector3(LAND.x, lv.ground.ground_y(LAND.x, LAND.z), LAND.z)


func _prog_spot() -> Vector3:
	return _land_spot()


func _prog_stand_spot() -> Vector3:
	var p := _land_spot() + Vector3(0.55, 0.0, 1.85)
	p.y = lv.ground.ground_y(p.x, p.z)
	return p


## Horizontal unit vector from Prog's spot toward Ticket Man's emergence spot
func _line_dir() -> Vector3:
	var p := _prog_spot()
	return Vector3(TM_OUT.x - p.x, 0.0, TM_OUT.z - p.z).normalized()


func _struggle_tm_spot(sep: float = SEP_STAND) -> Vector3:
	var p := _prog_spot()
	var q := p + _line_dir() * sep
	q.y = lv.ground.ground_y(q.x, q.z)
	return q


func _tm_yaw() -> float:
	var d := -_line_dir()
	return atan2(d.x, d.z)


func _prog_face_tm_yaw() -> float:
	var d := _line_dir()
	return atan2(d.x, d.z)


# ---- the Ticket Man: real scramble walk cycle, panic gestures, 2-bone IK onto gun, violent knockback -----------------------------------------------------------------------

func _hide_tm() -> void:
	_pose_tm_body(Vector3(TM_OUT.x, -60.0, TM_OUT.z), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)


func _ticket_man() -> void:
	if t < at["tm_out"]:
		_hide_tm()
		return
	tm.visible = true
	var tm_out: float = at["tm_out"]
	var t2: float = at["t2"]
	var lunge0: float = at["lunge"]
	var reach0: float = at["reach"]

	# Rise from wreck (0.65s), panic-scramble in toward ~2.15m away, freak out at the trees, then lunge in to SEP_STAND!
	var rise := ease_out(seg(t, tm_out, tm_out + 0.65))
	var scurry := seg(t, tm_out + 1.05, t2 + 1.15)        # ~3.6s brisk frantic scramble over ~4.2m (~1.2 m/s)
	var lunge := seg(t, lunge0, reach0)                   # 0.52s desperate lunge over ~0.9m
	var from := Vector3(TM_OUT.x, lv.ground.ground_y(TM_OUT.x, TM_OUT.z), TM_OUT.z)
	var mid_stop := _struggle_tm_spot(2.15)
	var sep := lerpf(SEP_STAND, SEP_KNEEL, _tm_knees) + _stretch
	var grab_spot := _struggle_tm_spot(sep)

	var p := from
	var stride_k := 0.0
	var stride_freq := 11.5
	var look_trees := 0.0
	if t < lunge0:
		var u := ease_(scurry)
		p = from.lerp(mid_stop, u)
		# Sinusoidal speed envelope so legs ramp smoothly in and out of the scurry
		stride_k = sin(scurry * PI) if (scurry > 0.0 and scurry < 1.0) else 0.0
		# Once near mid_stop during t2 ("The trees are glowin', man!"), he looks wildly up at the glowing trees
		look_trees = ease_(seg(t, t2 + 0.35, t2 + 0.85)) * (1.0 - ease_(seg(t, at["t3"] - 0.15, lunge0)))
	else:
		var ul := ease_out(lunge)
		p = mid_stop.lerp(grab_spot, ul)
		stride_k = sin(lunge * PI) * 1.15 if (lunge > 0.0 and lunge < 1.0) else 0.0
		stride_freq = 16.0

	# Apply shared tug-of-war shift (same world direction as Prog!)
	p += _line_dir() * _shift
	p.y = lv.ground.ground_y(p.x, p.z)
	# Subtle grounded walk bounce while scurrying (no skating/hovering)
	if stride_k > 0.01:
		p.y += 0.035 * absf(sin(t * stride_freq)) * stride_k

	var yaw := _tm_yaw()
	if look_trees > 0.01:
		yaw += 0.35 * sin(t * 3.8) * look_trees
	_pose_tm_body(p, yaw, rise, _tm_fall, _tm_grab, stride_k, look_trees)
	tm.set_talk(_talking_tm())


func _talking_tm() -> bool:
	for id: String in ["t_crash_01", "t_crash_02", "t_crash_03", "t_crash_04", "t_crash_05"]:
		var key := id.replace("t_crash_0", "t")
		if at.has(key) and t >= float(at[key]) and t < float(at[key]) + _len(id):
			return true
	return false


func _pose_tm_body(p: Vector3, yaw: float, rise: float, fall: float, grab: float, stride_k: float, look_trees: float) -> void:
	var v := tm.view
	var pose := v.pose
	var J := tm._j
	var tt := t
	var kn := _tm_knees
	var scramble := (1.0 - rise) * (1.0 - fall)
	var panic := 0.07 * sin(tt * 10.5) * (1.0 - fall) * (1.0 - grab * 0.6)
	var rest := pose.model.rest[J["pelvis"]].origin
	# Exact knee drop: Ticket Man thigh=0.31m, shin=0.30m -> drop 0.28m so knee sits right on the mud (never buried)
	var pelv_drop := 0.34 * scramble + 0.28 * kn
	var sway_x := 0.035 * sin(tt * 11.5) * stride_k
	pose.pos[J["pelvis"]] = rest + Vector3(sway_x, -pelv_drop, 0.0)
	pose.euler(J["pelvis"], 0.08 * grab, 0.08 * sin(tt * 11.5) * stride_k, 0.05 * sin(tt * 11.5) * stride_k)

	# Spine & chest: stooped on emergence, braced upright enough in the grapple that his beak stays behind the barrel, arched back when shot!
	var pull_lean := clampf(-_shift * 0.85, -0.10, 0.10) * grab
	var spine_x := 0.55 * scramble + 0.14 * grab + pull_lean - 0.12 * look_trees - 0.35 * fall + panic
	var chest_x := 0.32 * scramble + 0.08 * grab + pull_lean * 0.5 - 0.10 * look_trees - 0.25 * fall
	var twist_y := _gun_rot.y * 0.30 * grab + 0.18 * sin(tt * 5.2) * look_trees
	pose.euler(J["spine"], spine_x, twist_y * 0.5, -_gun_off.x * 0.8 * grab)
	pose.euler(J["chest"], chest_x, twist_y * 0.5, -_gun_off.x * 0.6 * grab)

	# Neck & head: stays cleanly above/behind the gun barrel when grappling, cranes up at glowing trees during t2, snaps back on gunshot
	var neck_x := -0.08 * grab - 0.25 * look_trees + 0.40 * fall
	var head_x := -0.05 * grab - 0.30 * look_trees + 0.45 * fall + panic * 0.8
	var head_y := 0.35 * sin(tt * 4.2) * look_trees + 0.22 * sin(tt * 5.5) * (1.0 - grab) * (1.0 - fall) * (1.0 - look_trees)
	pose.euler(J["neck"], neck_x, head_y * 0.4, 0.0)
	pose.euler(J["head"], head_x, head_y * 0.6, 0.08 * sin(tt * 7.0) * (1.0 - fall) * (1.0 - grab))

	var talk := 1.0 if _talking_tm() else 0.0
	pose.euler(J["jaw"], 0.03 + talk * absf(sin(tt * 13.0)) * 0.42 + fall * 0.32, 0.0, 0.0)

	# Arms (non-IK base pose: frantic gestures during panic/trees, flung out wide when blasted back; IK overrides when grab > 0)
	for sd: float in [1.0, -1.0]:
		var tag := "L" if sd > 0.0 else "R"
		var ph := tt * 11.5 + (0.0 if sd > 0.0 else PI)
		var arm_pump := 0.55 * sin(ph) * stride_k
		var wave := (1.0 - grab) * (1.0 - fall) * rise
		var tree_up := look_trees * (1.35 + 0.25 * sin(tt * 7.5 + sd * 1.4))
		var panic_flail := wave * (1.0 - look_trees) * (0.45 + 0.35 * sin(tt * 9.0 + sd * 1.6))
		var ua_x := -0.45 * scramble - tree_up - panic_flail + arm_pump + 0.25 * fall
		var ua_z := sd * (0.14 + 0.38 * look_trees + 0.22 * panic_flail + 0.85 * fall)
		var fa_x := -0.65 * scramble - 0.75 * panic_flail - 0.55 * look_trees - 0.45 * stride_k - 0.15 * fall
		pose.euler(J["upper_arm" + tag], ua_x, 0.0, ua_z)
		pose.euler(J["forearm" + tag], fa_x, 0.0, 0.0)
		pose.euler(J["hand" + tag], -0.15 * wave, 0.0, 0.0)

	# Legs: real alternating stride when scurrying/lunging, one-knee-down during kneel, flung loose when dead
	var st_ph := tt * (16.0 if t >= float(at.get("lunge", 999.0)) and t < float(at.get("reach", 999.0)) else 11.5)
	for sd: float in [1.0, -1.0]:
		var tag := "L" if sd > 0.0 else "R"
		var leg_ph := st_ph + (0.0 if sd > 0.0 else PI)
		var swing := sin(leg_ph) * stride_k
		var lift := maxf(0.0, -cos(leg_ph)) * stride_k
		# Planted fighting stance when standing in grapple (left foot braced slightly forward, right back)
		var brace_th := (-0.28 if sd > 0.0 else 0.18) * grab * (1.0 - kn)
		var brace_sh := (0.32 if sd > 0.0 else 0.24) * grab * (1.0 - kn)
		# One-knee-down fighting kneel: left leg planted forward, right knee resting on mud
		var kn_th := (-1.22 if sd > 0.0 else -0.08) * kn
		var kn_sh := (1.32 if sd > 0.0 else 1.52) * kn
		var kn_ft := (-0.10 if sd > 0.0 else -0.42) * kn
		# Scramble crouch at emergence
		var sc_th := -1.10 * scramble
		var sc_sh := 1.40 * scramble
		# Walk cycle
		var wk_th := -0.62 * swing - 0.18 * stride_k
		var wk_sh := 0.22 * stride_k + 0.85 * lift
		var wk_ft := -0.15 * swing - 0.25 * lift
		# Shot knockback: legs buckle and sprawl slightly apart
		var fl_th := (-0.22 + 0.08 * sd) * fall
		var fl_sh := 0.25 * fall
		pose.euler(J["thigh" + tag], sc_th + wk_th + brace_th + kn_th + fl_th, 0.0, sd * (0.06 + 0.10 * fall))
		pose.euler(J["shin" + tag], sc_sh + wk_sh + brace_sh + kn_sh + fl_sh, 0.0, 0.0)
		pose.euler(J["foot" + tag], -0.25 * scramble + wk_ft + kn_ft, 0.0, 0.0)

	# Gunshot knockback root transform: blasted 0.58m back onto his back (stays squarely inside the frame)
	var back_dir := Vector3(sin(yaw), 0.0, cos(yaw))       # TM's forward (toward Prog)
	var knock_dist := 0.58 * fall
	var knock_arc := 0.16 * sin(fall * PI)
	var root_pos := p - back_dir * knock_dist + Vector3(0.0, 0.14 * fall + knock_arc, 0.0)
	if fall > 0.05:
		root_pos.y = maxf(root_pos.y, lv.ground.ground_y(root_pos.x, root_pos.z) + 0.14 * fall)
	var tilt := -1.48 * fall
	_tm_root = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt), root_pos)
	tm.R.x = _tm_root.origin.x
	tm.R.y = _tm_root.origin.y
	tm.R.z = _tm_root.origin.z
	tm.R.yaw = yaw
	tm.position = _tm_root.origin
	pose.compose(_tm_root)
	v.upload()
	var d := v.batch.data
	d[v.row * v.batch.stride + 43] = -1.0


## Two-bone analytic world-space IK for Ticket Man's arms (pure joint rotations -> zero tearing or hyperextension)
func _ik_tm_arm(tag: String, target: Vector3, pole: Vector3, w: float) -> void:
	if w <= 0.002:
		return
	var pose := tm.view.pose
	var J := tm._j
	var iu: int = J["upper_arm" + tag]
	var if_: int = J["forearm" + tag]
	var ih: int = J["hand" + tag]
	var par_u: int = pose.model.parent[iu]
	var par_b := pose.world[par_u].basis.orthonormalized()
	var S := pose.world[iu].origin
	var rest_v1 := pose.model.rest[if_].origin
	var rest_v2 := pose.model.rest[ih].origin
	var la := rest_v1.length()
	var lb := rest_v2.length()
	var u1_rest := rest_v1 / la
	var u2_rest := rest_v2 / lb

	var to_t := target - S
	var d := clampf(to_t.length(), absf(la - lb) + 0.03, (la + lb) * 0.96)
	var dir := to_t.normalized() if to_t.length_squared() > 1e-8 else Vector3.DOWN
	var x := (la * la + d * d - lb * lb) / (2.0 * d)
	var h := sqrt(maxf(0.0, la * la - x * x))
	var n := pole - dir * pole.dot(dir)
	if n.length_squared() < 1e-6:
		n = Vector3.DOWN
	n = n.normalized()
	var E := S + dir * x + n * h
	var W := S + dir * d

	var d1_loc := (par_b.inverse() * (E - S)).normalized()
	var q1 := Quaternion(u1_rest, d1_loc)
	pose.rot[iu] = pose.rot[iu].slerp(Basis(q1), w).orthonormalized()

	var ub := (par_b * pose.rot[iu]).orthonormalized()
	var e_act := S + ub * rest_v1
	var d2_loc := (ub.inverse() * (W - e_act)).normalized()
	var q2 := Quaternion(u2_rest, d2_loc)
	pose.rot[if_] = pose.rot[if_].slerp(Basis(q2), w).orthonormalized()

	# Slight inward wrist wrap so tortoise claws grip the barrel cleanly
	var sd := 1.0 if tag == "L" else -1.0
	pose.rot[ih] = pose.rot[ih].slerp(Basis.from_euler(Vector3(-0.22, 0.0, -sd * 0.25), EULER_ORDER_XYZ), w)


# ---- Prog -----------------------------------------------------------------------------------------------------------------------------------------------------------------

## Snappy single-effort get-up (3.2s total, synced exactly with at["up_end"]): flat -> push -> kneel -> crouch -> hunch -> standing
func _body(tt: float) -> Dictionary:
	var GU: Array = [
		[-2.0, 1.5, ImplantInject.FLAT],
		[0.15, 1.5, ImplantInject.FLAT],
		[0.75, 1.28, ImplantInject.PUSH],
		[1.45, 1.38, ImplantInject.KNEEL],
		[2.15, 0.68, ImplantInject.CROUCH],
		[2.75, 0.18, ImplantInject.HUNCH],
		[3.20, 0.0, {}],
	]
	var x := tt - T_UP
	var i := 0
	while i < GU.size() - 2 and x >= float(GU[i + 1][0]):
		i += 1
	var a: Array = GU[i]
	var b: Array = GU[i + 1]
	var u := ease_(seg(x, a[0], b[0]))
	var pose := {}
	var pa: Dictionary = a[2]
	var pb: Dictionary = b[2]
	for k: StringName in pa:
		pose[k] = (pa[k] as Vector3).lerp(pb.get(k, Vector3.ZERO), u)
	for k: StringName in pb:
		if not pa.has(k):
			pose[k] = Vector3.ZERO.lerp(pb[k], u)
	return {"th": lerpf(a[1], b[1], u) if x < float(GU[GU.size() - 1][0]) else 0.0, "pose": pose}


func _prog(dt: float) -> void:
	var P := Game.player
	var spot := _prog_spot()
	P.armed = false
	P.aiming = false
	if t < T_LAND:
		P.x = spot.x
		P.z = spot.z
		P.y = spot.y
		P.yaw = PROG_YAW
		return
	if t >= float(at["walk"]):
		# Real physics walk-off using Cutscene.player_step() so Prog actually walks with full gait IK!
		player_step(dt, 0.58, 0.35)
		return
	var face := PROG_YAW
	if t >= float(at["up_end"]) - 0.15:
		var to_tm := _prog_face_tm_yaw()
		face = lerp_angle(PROG_YAW, to_tm, ease_(seg(t, at["huh"] + 0.15, at["tm_out"] + 0.45)))
	if t >= float(at["sigh"]):
		face = lerp_angle(face, 0.35, ease_(seg(t, at["sigh"] + 0.25, at["walk"])))
	var pos := spot + _line_dir() * _shift
	P.x = pos.x
	P.z = pos.z
	P.y = lv.ground.ground_y(pos.x, pos.z)
	P.yaw = face
	P.vx = 0.0
	P.vz = 0.0


func pose_player(an: Animator) -> void:
	if not on:
		return
	an.pose_hook = _hook
	var P := Game.player
	var a := an.actor
	var B := an.B
	var sc: float = B.scale
	if an.wv != null:
		an.wv.group.visible = false
	if t < T_LAND:
		a.visible = false
		_gun.visible = false
		return
	a.visible = true
	if t >= float(at["walk"]):
		_gun.visible = false
		return

	var body := _body(t)
	var th: float = body["th"]
	var pose: Dictionary = body["pose"]
	var shin: Variant = pose.get(&"shinL")
	var fold := clampf((shin as Vector3).x / 1.7, 0.0, 1.0) if shin != null else 0.0
	var fwd := Vector3(sin(P.yaw), 0.0, cos(P.yaw))
	var fly := 1.0 - seg(t, T_LAND - 0.40, T_LAND)
	var off := Vector3(-3.4, 2.0, -1.4) * fly * fly
	var L_ := B.pivot * sc * (1.0 - 0.5 * fold) * (1.0 - 0.36 * _prog_knees)
	a.rotation = Vector3(th + fly * 2.0, P.yaw, 0.0)
	a.position = Vector3(P.x + fwd.x * L_ * sin(th), P.y + L_ * cos(th), P.z + fwd.z * L_ * sin(th)) + off

	# Ground-clamp BOTH when tipped over AND when kneeling so boots/knees sit flush on the mud!
	if (th > 0.03 or _prog_knees > 0.01) and fly <= 0.0:
		if _probe == null:
			_probe = SkinProbe.new(an)
		an.skel.force_update_all_bone_transforms()
		var low := _probe.lowest()
		if low < INF:
			var clamp_w := maxf(clampf(th / 0.35, 0.0, 1.0), clampf(_prog_knees / 0.25, 0.0, 1.0))
			a.position.y += (P.y - low) * clamp_w

	# Place the physical Deagle and lock BOTH Prog's hands and Ticket Man's hands onto it on the SAME frame!
	if _gun_w > 0.01:
		an._refresh_xf()
		_place_and_grip_gun(an)
	else:
		_gun.visible = false
		_gun_flash.visible = false


## Places the Deagle strictly inside BOTH characters' arm reaches and drives 2-bone IK on Prog + Ticket Man simultaneously.
func _place_and_grip_gun(an: Animator) -> void:
	_gun.visible = true
	_gun_flash.visible = _gun_flash_t > 0.0
	if _gun_flash.visible:
		var fs := 0.75 + 0.5 * (_gun_flash_t / 0.09)
		_gun_flash.scale = Vector3(fs, fs, fs)

	var d := _line_dir()
	var right := Vector3(-d.z, 0.0, d.x)      # Prog's right (+X in gun space is Prog's left = -right)
	var p_sh_l := an.bone_world_pos(an._arm_u[0])
	var p_sh_r := an.bone_world_pos(an._arm_u[1])
	var p_mid := (p_sh_l + p_sh_r) * 0.5
	var p_reach := 0.58

	# Draw from right hip -> low-ready in front of right side -> chest-level contested center -> recoil -> lower to hip before hiding (never floats!)
	var g := _tm_grab
	var base_yaw := atan2(d.x, d.z)
	var hip_pos := p_sh_r + d * 0.14 + right * 0.08 + Vector3(0.0, -0.52, 0.0)
	var hip_basis := Basis(Vector3.UP, base_yaw + 0.10) * Basis(Vector3.RIGHT, 1.15)
	var draw_u := ease_out(seg(t, float(at["draw"]) + 0.05, float(at["draw"]) + 0.42))
	var low_pos := hip_pos.lerp(p_sh_r + d * 0.46 + right * 0.12 + Vector3(0.0, -0.34, 0.0), draw_u)
	var low_basis := hip_basis.slerp(Basis(Vector3.UP, base_yaw + 0.16) * Basis(Vector3.RIGHT, 0.46), draw_u)

	var fight_pos := p_mid + d * 0.45 + Vector3(0.0, -0.34, 0.0) + right * _gun_off.x + Vector3(0.0, _gun_off.y, 0.0) + d * _gun_off.z
	# If Ticket Man is grabbing, also clamp gun center inside Ticket Man's comfortable shoulder reach so his arms NEVER tear/hyperextend!
	if g > 0.01 and tm.visible:
		var tm_sh := (tm.view.pose.world[tm._j["upper_armL"]].origin + tm.view.pose.world[tm._j["upper_armR"]].origin) * 0.5
		var from_tm := fight_pos - tm_sh
		if from_tm.length() > 0.55:
			fight_pos = tm_sh + from_tm.normalized() * 0.55
	# Clamp inside Prog's comfortable reach too
	var from_p := fight_pos - p_mid
	if from_p.length() > p_reach:
		fight_pos = p_mid + from_p.normalized() * p_reach

	var fight_basis := Basis(Vector3.UP, base_yaw + _gun_rot.y) * Basis(Vector3.RIGHT, _gun_rot.x) * Basis(Vector3.BACK, _gun_rot.z)

	# Post-shot hold: recoils upward/back, then lowers cleanly back down to right hip before hiding
	var post := ease_out(seg(t, at["bang"], at["bang"] + 0.12))
	var hols_u := ease_(seg(t, float(at["stand"]) + 0.05, float(at["stand"]) + 0.50))
	var after_pos := (p_mid + d * (0.42 - 0.10 * _recoil) + right * 0.14 + Vector3(0.0, -0.30 + 0.14 * _recoil, 0.0)).lerp(hip_pos, hols_u)
	var after_basis := (Basis(Vector3.UP, base_yaw + 0.12) * Basis(Vector3.RIGHT, -0.58 * _recoil + 0.35 * (1.0 - _recoil))).slerp(hip_basis, hols_u)

	var pos := low_pos.lerp(fight_pos, g)
	var bas := low_basis.slerp(fight_basis, g)
	if post > 0.001:
		pos = pos.lerp(after_pos, post)
		bas = bas.slerp(after_basis, post)
	_gun.global_transform = Transform3D(bas.orthonormalized(), pos)

	# 1) Solve Prog's two-bone arm IK onto the gun (uses Animator's own torso-clearance IK + baked V1 right-hand grip!)
	var r_tgt := _gun.to_global(GUN_R)
	var r_pole := an._aq * Vector3(-0.6, -1.0, -0.2)
	an._ik(1, r_tgt, r_pole, _gun_w, 1.0, _dt)
	var v1g: Dictionary = Animator._v1_grip(an.B.grips, GUN) if an.B.grips != "" else {}
	if v1g.has("r"):
		an._v1_hand(1, _gun, v1g["r"], _gun_w)
		var fq: Array = v1g["r"]["f"]
		for i in 15:
			var rec: Animator.BoneRec = an._fing[15 + i]
			if rec != null:
				var q: Array = fq[i]
				an.skel.set_bone_pose_rotation(rec.bone, rec.rest * Quaternion.IDENTITY.slerp(Quaternion(q[0], q[1], q[2], q[3]), _gun_w))

	if _gun_lw > 0.01:
		var l_tgt := _gun.to_global(GUN_L)
		var l_pole := an._aq * Vector3(0.55, -1.0, -0.15)
		an._ik(0, l_tgt, l_pole, _gun_lw, 1.0, _dt)
		for f in 5:
			for j in 3:
				var rec: Animator.BoneRec = an._fing[f * 3 + j]
				if rec != null:
					var ang := (0.45 if f == 4 else 1.15) * _gun_lw
					an.skel.set_bone_pose_rotation(rec.bone, rec.rest * Animator.q_axis(Vector3.RIGHT, Animator.FCURL * ang))

	# 2) Solve Ticket Man's two-bone arm IK onto the EXACT SAME gun transform and upload!
	if g > 0.01 and tm.visible:
		var tm_fwd := -d
		var tm_left := -right
		var tm_r_tgt := _gun.to_global(TM_GRAB_R)
		var tm_l_tgt := _gun.to_global(TM_GRAB_L)
		var pole_r := -tm_left * 0.65 - Vector3.UP * 0.78 - tm_fwd * 0.20
		var pole_l := tm_left * 0.65 - Vector3.UP * 0.78 - tm_fwd * 0.20
		_ik_tm_arm("R", tm_r_tgt, pole_r, g)
		_ik_tm_arm("L", tm_l_tgt, pole_l, g)
		tm.view.pose.compose(_tm_root)
		tm.view.upload()


func _hook(a: Animator) -> void:
	if not on or t >= float(at["walk"]):
		return
	if t >= T_LAND:
		var body := _body(t)
		var pose: Dictionary = body["pose"]
		var ua: Variant = pose.get(&"upper_armL")
		var bear := clampf(-(ua as Vector3).x / 1.45, 0.0, 1.0) if ua != null else 0.0
		var tr := sin(t * 34.0) * 0.035 * bear
		for k: StringName in pose:
			var v: Vector3 = pose[k]
			add_pose(a, k, v.x, v.y, v.z)
		add_pose(a, &"upper_armL", tr, 0.0, 0.0)
		add_pose(a, &"upper_armR", -tr, 0.0, 0.0)

	# Hurt rib clutch briefly between standing up and drawing the gun
	var hurt := ease_(seg(t, at["up_end"] - 0.35, at["up_end"])) * (1.0 - ease_(seg(t, at["draw"] - 0.15, at["draw"] + 0.25)))
	add_pose(a, &"spine1", 0.14 * hurt, 0.0, 0.0)
	add_pose(a, &"upper_armL", -0.32 * hurt, 0.0, 0.22 * hurt)
	add_pose(a, &"forearmL", -1.15 * hurt, 0.0, 0.0)

	# Looking around: "Huh?"
	var look_u := seg(t, at["huh"] - 0.15, at["tm_out"] + 0.15)
	var look := sin(look_u * PI)
	add_pose(a, &"head", -0.05 * look, 0.55 * sin(look_u * TAU) * look, 0.0)

	# Struggle torso brace & gaze (Prog looks DOWN at the gun/Ticket Man, leans into/against each yank!)
	var g := _tm_grab
	var lean_x := (0.14 + _shift * 1.4 - 0.18 * _recoil) * maxf(g, _recoil)
	var twist_y := _gun_rot.y * 0.25 * g
	add_pose(a, &"spine1", lean_x * 0.65, twist_y * 0.5, _gun_off.x * 0.6 * g)
	add_pose(a, &"spine2", lean_x * 0.35 - 0.08 * _recoil, twist_y * 0.5, 0.0)
	var watch_tm := ease_(seg(t, at["tm_out"], at["tm_out"] + 0.5)) * (1.0 - ease_(seg(t, at["sigh"] + 0.3, at["walk"])))
	add_pose(a, &"head", (0.20 + 0.10 * g) * watch_tm, _gun_rot.y * 0.20 * g, 0.0)

	# Braced standing fighting stance before dropping to knees
	var brace := g * (1.0 - _prog_knees)
	add_pose(a, &"thighL", -0.24 * brace, 0.0, 0.08 * brace)
	add_pose(a, &"shinL", 0.26 * brace, 0.0, 0.0)
	add_pose(a, &"thighR", 0.18 * brace, 0.0, -0.08 * brace)
	add_pose(a, &"shinR", 0.18 * brace, 0.0, 0.0)

	# Grounded one-knee-down fighting kneel: left boot planted flat forward, right knee down on the mud
	var kn := _prog_knees
	add_pose(a, &"thighL", -1.35 * kn, 0.0, 0.10 * kn)
	add_pose(a, &"shinL", 1.35 * kn, 0.0, 0.0)
	add_pose(a, &"thighR", -0.08 * kn, 0.0, -0.08 * kn)
	add_pose(a, &"shinR", 1.55 * kn, 0.0, 0.0)
	add_pose(a, &"footR", -0.55 * kn, 0.0, 0.0)

	# Aftermath: looks down at Ticket Man's body, then short annoyed shoulder-drop sigh
	var after := ease_(seg(t, at["bang"] + 0.35, at["bang"] + 0.85)) * (1.0 - ease_(seg(t, at["sigh"] + 0.4, at["walk"])))
	add_pose(a, &"head", 0.28 * after, 0.0, 0.0)
	var sigh := sin(seg(t, at["sigh"], at["sigh"] + maxf(0.65, _len("p_crash_06"))) * PI)
	add_pose(a, &"spine2", 0.09 * sigh, 0.0, 0.0)
	add_pose(a, &"clavicleL", 0.0, 0.0, -0.14 * sigh)
	add_pose(a, &"clavicleR", 0.0, 0.0, 0.14 * sigh)


# ---- camera: locked angles, dynamic hard cuts, zero 1-frame fill lag -------------------------------------------------------------------------------------------------------

func _camera() -> void:
	var jolt := exp(-maxf(0.0, t - T_TREE) * 6.5) * (1.0 if t >= T_TREE else 0.0) \
		+ exp(-maxf(0.0, t - T_WATER) * 7.5) * (0.5 if t >= T_WATER else 0.0) \
		+ exp(-maxf(0.0, t - float(at["bang"])) * 11.0) * (0.95 if t >= float(at["bang"]) else 0.0) \
		+ exp(-maxf(0.0, t - (float(at["knees"]) + 0.34)) * 10.0) * (0.35 if t >= float(at["knees"]) + 0.34 else 0.0)
	var drift := Vector3(sin(t * 0.8) * 0.04, sin(t * 1.0 + 1.0) * 0.03, 0.0)
	drift += Vector3(sin(t * 67.0), sin(t * 59.0 + 2.0), 0.0) * 0.17 * jolt

	var P := Game.player
	var pp := Vector3(P.x, P.y, P.z)
	var spot := _prog_spot()
	var line := _line_dir()
	var side := Vector3(line.z, 0.0, -line.x)      # Prog's left-side camera offset (keeps wreck out of tight clutter)
	var face := pp + Vector3(0.0, 1.52, 0.0)

	if t < 2.05:
		# 1. Wide from bank: portal rips open, train rockets out over the water
		shot(Vector3(9.0, 2.0, -58.0) + drift, Vector3(1.0, 5.2, -104.0), 50.0)
	elif t < T_TREE + 0.25:
		# 2. Low beside the furrow: train ploughs past and slams into the cypress
		var k := seg(t, 2.05, T_TREE + 0.25)
		var e := train.engine.global_position
		shot(Vector3(-15.0, 1.15, -73.0) + drift * 1.8, Vector3(e.x, 1.4, e.z).lerp(Vector3(-3.0, 2.0, -58.0), ease_(k) * 0.3), 48.0)
	elif t < T_UP:
		# 3. Prog hits the mud bank with the burning wreck behind him
		shot(Vector3(11.0, 1.45, -61.8) + drift, spot + Vector3(-1.2, 0.65, -0.5), 46.0)
	elif t < float(at["up_end"]):
		# 4. Front-3/4 low angle on Prog pushing himself up (framed cleanly with full headroom, seeing his face/chest!)
		var u := ease_(seg(t, T_UP + 0.3, at["up_end"]))
		var fwd0 := Vector3(sin(PROG_YAW), 0.0, cos(PROG_YAW))
		var sd0 := Vector3(fwd0.z, 0.0, -fwd0.x)
		var cam_p := spot + fwd0 * 3.3 + sd0 * 1.85 + Vector3(0.0, 0.55 + 0.88 * u, 0.0) + drift
		shot(cam_p, spot + Vector3(0.0, 0.45 + 0.92 * u, 0.0), 42.0)
	elif t < float(at["tm_out"]):
		# 5. Standing, clutching ribs, looking round: "Huh?"
		var f := Vector3(sin(P.yaw), 0.0, cos(P.yaw))
		var sd := Vector3(f.z, 0.0, -f.x)
		shot(pp + f * 2.9 + sd * 1.2 + Vector3(0.0, 1.48, 0.0) + drift, face - Vector3(0.0, 0.08, 0.0), 38.0)
	elif t < float(at["t2"]):
		# 6. Medium-wide on Ticket Man scrambling out of the smoking wreck panicking
		var tm_p := tm.position
		shot(tm_p + line * 0.3 + side * 3.1 - line * 2.1 + Vector3(0.0, 1.45, 0.0) + drift, tm_p + Vector3(0.0, 1.0, 0.0), 42.0)
	elif t < float(at["reach"]):
		# 7. Two-shot from side-3/4: Ticket Man freaking out at trees, Prog draws Deagle, TM lunges!
		var mid_a := pp.lerp(tm.position, 0.48)
		shot(mid_a + side * 3.35 - line * 1.15 + Vector3(0.0, 1.48, 0.0) + drift, mid_a + Vector3(0.0, 1.12, 0.0), 42.0)
	elif t < float(at["close"]):
		# 8. Struggle Shot A: tight side-3/4 two-shot as TM clamps onto the barrel and yanks
		var mid_b := (pp + tm.position) * 0.5
		shot(mid_b + side * 3.05 - line * 0.40 + Vector3(0.0, 1.38, 0.0) + drift, mid_b + Vector3(0.0, 1.08, 0.0), 38.0)
	elif t < float(at["knees"]) - 0.12:
		# 9. Struggle Shot B: elevated 3/4 close-up on the Deagle and all four hands wrenching over it (zero forearm occlusion!)
		var gp := _gun.global_position if _gun.visible else ((pp + tm.position) * 0.5 + Vector3(0.0, 1.05, 0.0))
		shot(gp + side * 1.48 + line * 0.42 + Vector3(0.0, 0.38, 0.0) + drift * 0.7, gp + Vector3(0.0, -0.02, 0.0), 36.0)
	elif t < float(at["bang"]) + 0.55:
		# 10. Struggle Shot C: low intense side angle as they crash onto their knees -> "Let go!" -> BANG + knockback (full head-to-boot framing!)
		var mid_c := (pp + _struggle_tm_spot(SEP_KNEEL)) * 0.5 + line * 0.15
		var low := 1.38 - 0.32 * _prog_knees
		shot(mid_c + side * 3.65 - line * 0.30 + Vector3(0.0, low, 0.0) + drift, mid_c + Vector3(0.0, low - 0.06, 0.0), 38.0)
	elif t < float(at["walk"]):
		# 11. Aftermath: wider still angle — Ticket Man clearly lit on the mud, Prog stands and sighs
		var q2 := _struggle_tm_spot(SEP_KNEEL) + line * 0.55
		shot(pp - side * 3.9 - line * 1.2 + Vector3(0.0, 2.05, 0.0) + drift * 0.5, pp.lerp(q2, 0.45) + Vector3(0.0, 0.72, 0.0), 44.0)
	else:
		# 12. Walk-off: behind and above as Prog walks away into the glowing swamp
		var b2 := Vector3(sin(0.35), 0.0, cos(0.35))
		shot(spot - b2 * 3.6 + Vector3(0.0, 2.45, 0.0), pp + b2 * 5.5 + Vector3(0.0, 1.15, 0.0), 48.0)

	# Update fill light AFTER shot() so it never lags 1 frame behind hard camera cuts!
	if t < T_LAND:
		fill.light_energy = 0.0
	elif t < float(at["tm_out"]):
		fill.position = camera.pos + (camera.look - camera.pos).normalized() * 0.8 + Vector3(0.0, 0.75, 0.0)
		fill.light_energy = 0.80
	elif t < float(at["bang"]) + 0.55:
		var mid_l := (pp + tm.position) * 0.5
		fill.position = mid_l + (camera.pos - mid_l).normalized() * 2.1 + Vector3(0.0, 1.45, 0.0)
		fill.light_energy = 1.70
	elif t < float(at["walk"]):
		# Illuminate Ticket Man's body clearly on the dark mud during the aftermath
		fill.position = tm.position + (camera.pos - tm.position).normalized() * 1.6 + Vector3(0.0, 1.6, 0.0)
		fill.light_energy = 1.95
	else:
		fill.position = pp + Vector3(0.0, 2.2, 0.0)
		fill.light_energy = 0.80
