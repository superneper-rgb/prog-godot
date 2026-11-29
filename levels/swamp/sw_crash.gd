class_name SwCrash
extends Cutscene
## The swamp's opening (user's brief, 2026-11-26): the train from UNDERFOINT comes out of SERN's portal over the swamp, crashes, and is destroyed. Prog gets up slowly, hurt but all right,
## confused, saying nothing but pain grunts and a "huh". The Ticket Man, who was driving, survived too: he gets up freaking out about how screwed they are, Prog keeps his composure, and
## the Ticket Man (a dopey, deep, goofy voice) grabs for Prog's gun: "I need your fucking gun, man". Prog: "we can work together". He keeps pulling, they go down on their knees, the gun
## goes off and kills him. Prog stands up, sighs and walks on into the level.
## Locked camera angles, hard cuts (memory: cutscene-and-boss-feel). The train is UNDERFOINT's own engine and power car (UfTrain.build_wreck) flown along a fixed path; after the cutscene
## they stay where they stopped, on their sides, burning a little, and the Ticket Man lies where he fell. It is the level's `cine` while `on` (core/view.gd): the world runs and this
## moves Prog itself. X skips to the end. Voice lines are levels/swamp/sw_lines.gd; the scene's beats are timed from the lines' own lengths, so a re-voice keeps it in sync.

const PORTAL := Vector3(1.0, 9.0, -112.0)
const SPLASH := Vector3(1.0, 0.0, -95.0)            # where the engine hits the water
const ENGINE_REST := Vector3(-3.4, 0.0, -62.6)     # where its middle stops, against the crash cypress
const ENGINE_YAW := -0.18
const ENGINE_ROLL := 1.32                           # on its side
const TENDER_REST := Vector3(4.0, 0.0, -74.5)
const TENDER_YAW := 0.95
const TENDER_ROLL := -0.5
const LAND := Vector3(6.5, 0.0, -66.5)              # Prog's mud bank
const TM_OUT := Vector3(-0.6, 0.0, -68.2)           # where the Ticket Man crawls out of the wreck
const PROG_YAW := -1.6                              # lying, his head toward the wreck
const GUN := "deagle"
## the crash (fixed times): portal opens, the train comes out, hits the water, hits the tree, Prog lands
const T_OPEN := 0.4
const T_OUT := 1.5
const T_WATER := 2.6
const T_TREE := 5.0
const T_LAND := 5.5
const T_UP := 9.0                                   # the close shot on him: the get-up starts from here

var lv: SwampLevel
var play := false
var t := 0.0
var train: UfTrain
var tm: OutcastNpc
var portal: MeshInstance3D
var portal_mat: ShaderMaterial
var flash: OmniLight3D
var fire: OmniLight3D
var fill: OmniLight3D               # a soft cool light that rides with the camera, so faces read at night (cutscene only)
var said: Dictionary = {}           # line id -> said
var at: Dictionary = {}             # beat name -> time
var end_t := 0.0
var _prev := 0.0
var _armed_was := false
var _idx_was := 0
var _probe: SkinProbe = null
var _shots: Array = []              # [start, Callable(t) -> void]
var _voice: Object = null
var _rng := RandomNumberGenerator.new()
var _bang_done := false
var _tm_fall := 0.0
var _tug := 0.0
var _knees := 0.0
var _gun_k := 0.0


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
	portal.rotation.y = PI      # facing the swamp (north)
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
	fire.omni_range = 11.0
	fire.light_energy = 0.0
	lv.add_child(fire)
	fill = OmniLight3D.new()
	fill.light_color = Color(0.72, 0.78, 1.0)
	fill.light_energy = 0.0
	fill.omni_range = 9.0
	fill.omni_attenuation = 1.4
	fill.light_specular = 0.2
	lv.add_child(fill)
	tm = OutcastNpc.new("ticketman")
	tm.name = "TicketMan"
	lv.add_child(tm)
	tm.visible = false
	_rest_wreck()
	_lay_tm()


## The wreck where it came to rest (and the Ticket Man's body), as the level is after the cutscene. Their colliders too.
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
	var p := _struggle_tm_spot()
	tm.visible = true
	_tm_fall = 1.0
	_pose_tm(p, _tm_yaw(), 0.0, 1.0, 0.0)


# ---- running it -------------------------------------------------------------------------------------------------------------------------------------------------------------

## line length (or a guess while the line is not voiced)
func _len(id: String) -> float:
	var st := SwLines.clip(id)
	return st.get_length() if st != null else 1.8


func start() -> void:
	on = true
	t = 0.0
	_prev = -1.0
	said = {}
	_bang_done = false
	_tm_fall = 0.0
	_tug = 0.0
	_knees = 0.0
	_gun_k = 0.0
	var P := Game.player
	_armed_was = P.armed
	_idx_was = P.weapon_idx
	P.armed = false
	P.vx = 0.0
	P.vz = 0.0
	_hide_tm()
	portal.visible = true
	# the beats after the get-up are timed from the lines
	var c := T_UP
	at["groan"] = c + 0.3
	at["grunt"] = maxf(c + 2.9, at["groan"] + _len("p_crash_01") + 0.15)      # (after the groan has finished: its take was re-cut 2026-11-28 and runs 2.9 s)
	at["up_end"] = c + 6.2
	at["huh"] = at["up_end"] + 0.5
	at["tm_out"] = at["huh"] + _len("p_crash_03") + 0.6
	at["t1"] = at["tm_out"] + 1.4
	at["t2"] = at["t1"] + _len("t_crash_01") + 0.15
	at["reach"] = at["t2"] + _len("t_crash_02") + 0.2      # he is at Prog: grabs the gun
	at["t3"] = at["reach"] + 0.1
	at["p4"] = at["t3"] + _len("t_crash_03") + 0.25
	at["t4"] = at["p4"] + _len("p_crash_04") + 0.15
	at["knees"] = at["t4"] + 0.4
	at["p5"] = at["t4"] + _len("t_crash_04") + 0.1
	at["bang"] = at["p5"] + _len("p_crash_05") + 0.25
	at["t5"] = at["bang"] + 0.3
	at["stand"] = at["bang"] + 2.2
	at["sigh"] = at["stand"] + 1.4
	at["walk"] = at["sigh"] + _len("p_crash_06") * 0.6
	end_t = at["walk"] + 2.4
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
	fill.light_energy = 0.0
	portal.visible = false
	flash.light_energy = 0.0
	_rest_wreck()
	_lay_tm()
	var P := Game.player
	var stand := _prog_stand_spot()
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
	if Game.ui.dlg_req or (Inp.using_pad and Inp.btn(&"attack").pressed):      # X: skip it
		Game.ui.dlg_req = false
		Inp.btn(&"attack").pressed = false
		skip()
		return
	_prev = t
	t += dt
	_events()
	_train(dt)
	_ticket_man(dt)
	_prog()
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
		_voice = Game.sfx.clip_at(st, where.x, where.y + 1.5, where.z, {"range": 60.0, "ref": 6.0, "gain": 1.4, "voice": true})
	Game.hud.subtitle({"name": SwLines.who(id), "text": SwLines.text(id), "dur": dur + 0.4})


func _stop_voice() -> void:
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
	if _crossed(T_TREE - 0.15):
		_sfx("train_impact", ENGINE_REST, 1.6, 250.0)
	if _crossed(T_TREE):
		Game.fx.explosion(ENGINE_REST + Vector3(0.0, 2.0, 5.0), 3.0)
		Game.fx.sparks(ENGINE_REST + Vector3(0.0, 2.0, 5.5), 40, 9.0)
	if _crossed(T_LAND):
		_sfx("body_thud", LAND, 1.4, 60.0)
		Game.fx.dust(_land_spot(), 18, 1.2)
	if _crossed(T_TREE + 1.2):
		_sfx("wreck_settle", ENGINE_REST, 1.1, 120.0)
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
	if _crossed(at["p5"]):
		_say("p_crash_05", pp)
	if _crossed(at["bang"]):
		_bang()
	if _crossed(at["t5"]):
		_say("t_crash_05", tm.position)
	if _crossed(at["sigh"]):
		_say("p_crash_06", pp)


func _bang() -> void:
	_bang_done = true
	var P := Game.player
	var muz := Vector3(P.x, P.y + 1.1, P.z) + Vector3(sin(P.yaw), 0.0, cos(P.yaw)) * 0.6
	Game.sfx.play_at(GUN, muz.x, muz.y, muz.z, {"range": 120.0})
	Game.fx.sparks(muz, 10, 4.0)
	Game.fx._blood_spray(tm.position + Vector3(0.0, 1.0, 0.0), sin(P.yaw), cos(P.yaw), 14, 3.0)
	flash.position = muz
	flash.light_color = Color(1.0, 0.8, 0.5)
	flash.omni_range = 8.0
	flash.light_energy = 6.0


# ---- the train: out of the portal, into the water, along the furrow, into the tree --------------------------------------------------------------------------------------------

func _train(dt: float) -> void:
	var o := ease_(seg(t, T_OPEN, T_OPEN + 1.0)) * (1.0 - ease_(seg(t, T_TREE + 1.5, T_TREE + 3.0)))
	portal_mat.set_shader_parameter(&"open", o)
	portal.visible = o > 0.01
	if not _bang_done:
		flash.position = PORTAL
		flash.light_color = Color(0.7, 0.45, 1.0)
		flash.omni_range = 40.0
		flash.light_energy = o * 4.0
	else:
		flash.light_energy = maxf(0.0, flash.light_energy - dt * 40.0)
	if t < T_OUT:
		train.engine.visible = false
		train.tender.visible = false
		return
	train.engine.visible = true
	train.tender.visible = true
	if t < T_TREE:
		var e := _engine_xf(t)
		train.engine.transform = e
		# the power car follows 12 m behind along the same path, jackknifing at the end
		var lag := _engine_xf(maxf(T_OUT, t - 0.75))
		train.tender.transform = Transform3D(lag.basis * Basis(Vector3.UP, 0.4 * seg(t, T_WATER + 1.0, T_TREE)), lag.origin - lag.basis.z * 3.0)
		if t > T_WATER:
			var nose := e.origin + e.basis.z * 6.0
			if _rng.randf() < dt * 30.0:
				Game.fx.dust(Vector3(nose.x, 0.2, nose.z), 6, 1.5)
				Game.fx.ripple(nose.x, SwGround.WATER_Y + 0.02, nose.z, 4.0, 1.2, 0.5)
			if _rng.randf() < dt * 20.0:
				Game.fx.sparks(e.origin + Vector3(0.0, 0.4, 0.0), 6, 6.0)
	else:
		var k := ease_out(seg(t, T_TREE, T_TREE + 0.6))
		var g := lv.ground.ground_y(ENGINE_REST.x, ENGINE_REST.z)
		var rest := Transform3D(Basis(Vector3.UP, ENGINE_YAW) * Basis(Vector3.BACK, ENGINE_ROLL), Vector3(ENGINE_REST.x, g + 0.9, ENGINE_REST.z))
		var from := _engine_xf(T_TREE)
		train.engine.transform = Transform3D(from.basis.slerp(rest.basis, k), from.origin.lerp(rest.origin, k))
		var g2 := lv.ground.ground_y(TENDER_REST.x, TENDER_REST.z)
		var trest := Transform3D(Basis(Vector3.UP, TENDER_YAW) * Basis(Vector3.BACK, TENDER_ROLL), Vector3(TENDER_REST.x, g2 + 0.5, TENDER_REST.z))
		var tk := ease_out(seg(t, T_TREE - 0.2, T_TREE + 1.0))
		train.tender.transform = Transform3D(train.tender.transform.basis.slerp(trest.basis, tk), train.tender.transform.origin.lerp(trest.origin, tk))
		fire.position = train.engine.transform * Vector3(0.0, 1.0, 1.0)
		fire.light_energy = (1.6 + 0.5 * sin(t * 13.0) + 0.3 * sin(t * 7.1)) * ease_(seg(t, T_TREE, T_TREE + 0.3))
		if _rng.randf() < dt * 3.0:
			Game.fx.sparks(fire.position, 4, 3.0)


## the engine along its path: out of the portal falling, a bounce on the water, then sliding and tipping toward the tree
func _engine_xf(tt: float) -> Transform3D:
	var a := PORTAL + Vector3(0.0, -2.0, 0.0)
	if tt < T_WATER:
		var u := seg(tt, T_OUT, T_WATER)
		var p := a.lerp(Vector3(SPLASH.x, 1.1, SPLASH.z), u)
		p.y += 2.0 * sin(u * PI) * (1.0 - u)
		var pitch := lerpf(0.0, 0.25, u)      # nose down as it drops
		return Transform3D(Basis(Vector3.UP, 0.02) * Basis(Vector3.RIGHT, pitch), p)
	var u2 := seg(tt, T_WATER, T_TREE)
	var s := ease_out(u2)
	var g := lv.ground.ground_y(ENGINE_REST.x, ENGINE_REST.z)
	var p2 := Vector3(SPLASH.x, 1.1, SPLASH.z).lerp(Vector3(ENGINE_REST.x, g + 1.0, ENGINE_REST.z - 1.5), s)
	p2.y += 0.5 * absf(sin(u2 * 9.0)) * (1.0 - u2)      # bucking through the mud
	var roll := ENGINE_ROLL * 0.7 * ease_in(seg(u2, 0.45, 1.0))
	var yaw := lerpf(0.02, ENGINE_YAW, u2)
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, 0.25 * (1.0 - u2)), p2)


# ---- the Ticket Man ------------------------------------------------------------------------------------------------------------------------------------------------------------

func _struggle_tm_spot() -> Vector3:
	var p := _prog_spot()
	var d := (Vector3(TM_OUT.x, 0.0, TM_OUT.z) - Vector3(p.x, 0.0, p.z)).normalized()
	var q := p + d * 0.95
	q.y = lv.ground.ground_y(q.x, q.z)
	return q


func _tm_yaw() -> float:
	var p := _prog_spot()
	var q := _struggle_tm_spot()
	return atan2(p.x - q.x, p.z - q.z)


## (he is drawn in the creatures' shared batch, which a node's `visible` does not reach: until he crawls out he waits under the mud)
func _hide_tm() -> void:
	_pose_tm(Vector3(TM_OUT.x, -60.0, TM_OUT.z), 0.0, 0.0, 0.0, 0.0)


func _ticket_man(dt: float) -> void:
	if t < at["tm_out"]:
		_hide_tm()
		return
	tm.visible = true
	var walk := seg(t, at["tm_out"] + 1.0, at["reach"])
	var rise := ease_(seg(t, at["tm_out"], at["tm_out"] + 1.2))
	var from := Vector3(TM_OUT.x, lv.ground.ground_y(TM_OUT.x, TM_OUT.z), TM_OUT.z)
	var to := _struggle_tm_spot()
	var p := from.lerp(to, ease_(walk))
	p.y = lv.ground.ground_y(p.x, p.z)
	var yaw := atan2(to.x - from.x, to.z - from.z) if walk < 1.0 else _tm_yaw()
	# the tug: back and forth along the line between them, harder once they are down
	var tugging := seg(t, at["reach"], at["reach"] + 0.3) * (1.0 - seg(t, at["bang"], at["bang"] + 0.05))
	_tug = tugging * (sin(t * 7.5) * 0.12 + sin(t * 12.3) * 0.05) * (1.0 + _knees)
	_knees = ease_(seg(t, at["knees"], at["knees"] + 0.6))
	_tm_fall = ease_in(seg(t, at["bang"] + 0.15, at["bang"] + 1.0))
	var back := Vector3(sin(yaw), 0.0, cos(yaw))
	p -= back * _tug
	var bob := 0.04 * absf(sin(t * 6.0)) * (1.0 if walk > 0.0 and walk < 1.0 else 0.0)
	p.y += bob
	_pose_tm(p, yaw, rise, _tm_fall, tugging)
	tm.set_talk(said.has("t_crash_01") and _talking_tm())


func _talking_tm() -> bool:
	for id: String in ["t_crash_01", "t_crash_02", "t_crash_03", "t_crash_04"]:
		if said.has(id) and t >= at[id.replace("t_crash_0", "t")] and t < at[id.replace("t_crash_0", "t")] + _len(id):
			return true
	return false


## the Ticket Man's body: up from the mud (rise 0..1), reaching for the gun (grab), on his knees (_knees), shot and falling onto his back (fall)
func _pose_tm(p: Vector3, yaw: float, rise: float, fall: float, grab: float) -> void:
	var v := tm.view
	var pose := v.pose
	var J := tm._j
	var tt := t
	var crouch := (1.0 - rise) * 0.9 + _knees * (1.0 - fall)
	var panic := 0.06 * sin(tt * 11.0) * (1.0 - fall)
	var rest := pose.model.rest[J["pelvis"]].origin
	pose.pos[J["pelvis"]] = rest + Vector3(0.0, -0.45 * crouch, 0.0)
	pose.euler(J["pelvis"], 0.0, 0.0, 0.0)
	pose.euler(J["spine"], 0.5 * (1.0 - rise) + 0.25 * grab - 0.4 * fall + panic, 0.0, 0.0)
	pose.euler(J["chest"], 0.3 * (1.0 - rise) + 0.15 * grab - 0.2 * fall, 0.0, 0.0)
	pose.euler(J["neck"], -0.2 * grab + 0.3 * fall, 0.0, 0.0)
	pose.euler(J["head"], -0.15 * grab + 0.35 * fall + panic, 0.15 * sin(tt * 3.0) * (1.0 - grab) * (1.0 - fall), 0.0)
	var talk := 1.0 if _talking_tm() else 0.0
	pose.euler(J["jaw"], 0.03 + talk * absf(sin(tt * 10.0)) * 0.45 + fall * 0.35, 0.0, 0.0)
	for sd: float in [1.0, -1.0]:
		var tag := "L" if sd > 0.0 else "R"
		# arms: flailing while he panics, out and forward at the gun while he grabs, flung out when he falls
		var flail := (1.0 - grab) * (1.0 - fall) * rise * (0.6 + 0.4 * sin(tt * 8.0 + sd))
		pose.euler(J["upper_arm" + tag], -1.35 * grab - 0.5 * flail + 0.4 * fall, 0.0, sd * (0.15 + 0.6 * fall + 0.3 * flail))
		pose.euler(J["forearm" + tag], -0.5 * grab - 0.8 * flail - 0.2 * fall, 0.0, 0.0)
		pose.euler(J["hand" + tag], -0.3 * grab, 0.0, 0.0)
		pose.euler(J["thigh" + tag], -1.3 * crouch - 0.4 * fall + 0.1 * sd * fall, 0.0, sd * 0.06)
		pose.euler(J["shin" + tag], 1.6 * crouch + 0.3 * fall, 0.0, 0.0)
		pose.euler(J["foot" + tag], -0.3 * crouch, 0.0, 0.0)
	# shot: he goes over backwards onto the ground
	var tilt := -1.45 * fall
	var root := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt), p + Vector3(0.0, 0.15 * fall, 0.0) - Vector3(sin(yaw), 0.0, cos(yaw)) * 0.5 * fall)
	tm.R.x = root.origin.x
	tm.R.y = root.origin.y
	tm.R.z = root.origin.z
	tm.R.yaw = yaw
	tm.position = root.origin
	pose.compose(root)
	v.upload()
	var d := v.batch.data
	d[v.row * v.batch.stride + 43] = -1.0


# ---- Prog -----------------------------------------------------------------------------------------------------------------------------------------------------------------

func _land_spot() -> Vector3:
	return Vector3(LAND.x, lv.ground.ground_y(LAND.x, LAND.z), LAND.z)


func _prog_spot() -> Vector3:
	return _land_spot()


func _prog_stand_spot() -> Vector3:
	var p := _land_spot() + Vector3(0.4, 0.0, 1.6)
	p.y = lv.ground.ground_y(p.x, p.z)
	return p


## Prog's body as keyframes after he lands: [time from T_UP, tilt (0 upright, 1.5 face down), pose]
func _body(tt: float) -> Dictionary:
	var GU: Array = [[-4.0, 1.5, ImplantInject.FLAT], [1.0, 1.5, ImplantInject.FLAT], [1.8, 1.3, ImplantInject.PUSH], [2.2, 1.33, ImplantInject.PUSH], [2.6, 1.5, ImplantInject.FLAT],
		[3.0, 1.5, ImplantInject.FLAT], [3.8, 1.3, ImplantInject.PUSH], [4.5, 1.42, ImplantInject.KNEEL], [5.0, 1.4, ImplantInject.KNEEL], [5.8, 0.75, ImplantInject.CROUCH],
		[6.5, 0.2, ImplantInject.HUNCH], [7.2, 0.0, {}]]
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


func _prog() -> void:
	var P := Game.player
	var spot := _prog_spot()
	if t < T_LAND:
		P.x = spot.x
		P.z = spot.z
		P.y = spot.y
		P.yaw = PROG_YAW
		return
	var up_done: bool = t >= float(at["up_end"])
	var face := PROG_YAW
	if up_done:
		var to_tm := atan2(TM_OUT.x - spot.x, TM_OUT.z - spot.z)
		face = lerp_angle(PROG_YAW, to_tm, ease_(seg(t, at["huh"] - 0.2, at["tm_out"] + 0.8)))
	var walk := seg(t, at["walk"], end_t)
	var stand := _prog_stand_spot()
	if walk > 0.0:
		face = lerp_angle(face, 0.35, ease_(seg(t, at["walk"] - 0.6, at["walk"] + 0.3)))
		var w := spot.lerp(stand, ease_(walk))
		P.x = w.x
		P.z = w.z
		P.y = lv.ground.ground_y(w.x, w.z)
	else:
		P.x = spot.x
		P.z = spot.z
		P.y = spot.y
	P.yaw = face
	# the gun: out when the Ticket Man comes at him, held low in both hands through the struggle, down again after
	_gun_k = clampf(seg(t, at["t2"], at["t2"] + 0.5) * (1.0 - seg(t, at["sigh"], at["sigh"] + 0.6)), 0.0, 1.0)
	P.armed = _gun_k > 0.05
	if P.armed:
		P.weapon_idx = Weapons.index_of(GUN)
	P.aiming = false
	P.aim_pitch = -0.5 * _gun_k


func pose_player(an: Animator) -> void:
	if not on:
		return
	an.pose_hook = _hook
	var P := Game.player
	var a := an.actor
	var B := an.B
	var sc: float = B.scale
	var body := _body(t) if t >= T_LAND else {"th": 0.0, "pose": {}}
	var th: float = body["th"]
	var pose: Dictionary = body["pose"]
	var knees := _knees * (1.0 - ease_(seg(t, at["stand"], at["stand"] + 1.2)))
	var shin: Variant = pose.get(&"shinL")
	var fold := maxf(clampf((shin as Vector3).x / 1.7, 0.0, 1.0) if shin != null else 0.0, knees * 0.85)
	var L_ := B.pivot * sc * (1.0 - 0.5 * fold)
	var fwd := Vector3(sin(P.yaw), 0.0, cos(P.yaw))
	if t < T_LAND:
		a.visible = false
		return
	a.visible = true
	# thrown in: the last half second before he lands he comes in from the train's side
	var fly := 1.0 - seg(t, T_LAND - 0.45, T_LAND)
	var off := Vector3(-3.5, 2.2, -1.5) * fly * fly
	var tug := fwd * (-_tug * 0.8)
	a.rotation = Vector3(th + fly * 2.0, P.yaw, 0.0)
	a.position = Vector3(P.x + fwd.x * L_ * sin(th), P.y + L_ * cos(th), P.z + fwd.z * L_ * sin(th)) + off + tug
	if th > 0.03 and fly <= 0.0:      # tipped over: rest the lowest part of him on the mud
		if _probe == null:
			_probe = SkinProbe.new(an)
		an.skel.force_update_all_bone_transforms()
		var low := _probe.lowest()
		if low < INF:
			a.position.y += (P.y - low) * clampf(th / 0.4, 0.0, 1.0)


func _hook(a: Animator) -> void:
	if not on:
		return
	if t >= T_LAND:
		var body := _body(t)
		var pose: Dictionary = body["pose"]
		var ua: Variant = pose.get(&"upper_armL")
		var bear := clampf(-(ua as Vector3).x / 1.45, 0.0, 1.0) if ua != null else 0.0
		var tr := sin(t * 36.0) * 0.045 * bear
		for k: StringName in pose:
			var v: Vector3 = pose[k]
			add_pose(a, k, v.x, v.y, v.z)
		add_pose(a, &"upper_armL", tr, 0.0, 0.0)
		add_pose(a, &"upper_armR", -tr, 0.0, 0.0)
	# hurt: hunched a little and a hand to his side until the Ticket Man shows up
	var hurt := seg(t, at["up_end"] - 0.5, at["up_end"]) * (1.0 - seg(t, at["tm_out"], at["tm_out"] + 1.0))
	add_pose(a, &"spine1", 0.15 * hurt, 0.0, 0.0)
	add_pose(a, &"upper_armL", -0.3 * hurt, 0.0, 0.25 * hurt)
	add_pose(a, &"forearmL", -1.2 * hurt, 0.0, 0.0)
	# looking round: "huh?"
	var look := seg(t, at["huh"] - 0.4, at["huh"] + 1.4) * (1.0 - seg(t, at["huh"] + 1.4, at["huh"] + 1.8))
	add_pose(a, &"head", -0.08 * look, 0.55 * sin(seg(t, at["huh"] - 0.4, at["huh"] + 1.4) * TAU) * look, 0.0)
	# the struggle: both hands on the gun, low; pulled about; on his knees
	var g := _gun_k * seg(t, at["reach"], at["reach"] + 0.3) * (1.0 - seg(t, at["stand"], at["stand"] + 1.0))
	add_pose(a, &"spine1", (0.1 + 0.25 * _tug * 4.0) * g, 0.0, 0.0)
	add_pose(a, &"spine2", -0.1 * g, 0.0, 0.0)
	var kn := _knees * (1.0 - ease_(seg(t, at["stand"], at["stand"] + 1.2)))
	add_pose(a, &"thighL", -1.4 * kn, 0.0, 0.08 * kn)
	add_pose(a, &"thighR", -0.25 * kn, 0.0, -0.08 * kn)
	add_pose(a, &"shinL", 1.55 * kn, 0.0, 0.0)
	add_pose(a, &"shinR", 1.9 * kn, 0.0, 0.0)
	add_pose(a, &"footR", 0.6 * kn, 0.0, 0.0)
	# after: head down at the body, then the sigh (shoulders drop)
	var after := seg(t, at["bang"] + 0.6, at["bang"] + 1.4) * (1.0 - seg(t, at["walk"], at["walk"] + 0.5))
	add_pose(a, &"head", 0.35 * after, 0.0, 0.0)
	var sigh := sin(seg(t, at["sigh"], at["sigh"] + _len("p_crash_06")) * PI)
	add_pose(a, &"spine2", 0.08 * sigh, 0.0, 0.0)
	add_pose(a, &"clavicleL", 0.0, 0.0, -0.12 * sigh)
	add_pose(a, &"clavicleR", 0.0, 0.0, 0.12 * sigh)


# ---- the camera: locked angles, hard cuts ---------------------------------------------------------------------------------------------------------------------------------

func _camera() -> void:
	fill.light_energy = 0.9 if t >= T_LAND else 0.0
	fill.position = camera.pos + (camera.look - camera.pos).normalized() * 1.5 + Vector3(0.0, 0.6, 0.0)
	if t >= at["tm_out"]:      # the two of them: the light between them and the camera (the Ticket Man's dark uniform vanished otherwise)
		var Pq := Game.player
		var mid := (Vector3(Pq.x, Pq.y, Pq.z) + tm.position) * 0.5
		fill.position = mid + (camera.pos - mid).normalized() * 1.8 + Vector3(0.0, 1.3, 0.0)
		fill.light_energy = 1.5
	var drift := Vector3(sin(t * 0.7) * 0.05, sin(t * 0.9 + 1.0) * 0.04, 0.0)
	var jolt := exp(-maxf(0.0, t - T_TREE) * 6.0) * (1.0 if t >= T_TREE else 0.0) + exp(-maxf(0.0, t - T_WATER) * 7.0) * (0.5 if t >= T_WATER else 0.0)
	drift += Vector3(sin(t * 61.0), sin(t * 53.0 + 2.0), 0.0) * 0.18 * jolt      # (the View does no shake in a cutscene: the crash shakes the shot itself)
	var P := Game.player
	var pp := Vector3(P.x, P.y, P.z)
	var face := pp + Vector3(0.0, 1.55, 0.0)
	if t < 2.9:      # wide, from the bank: the quiet swamp, the hole opening over the water, the train coming out of it
		shot(Vector3(9.0, 2.0, -58.0) + drift, Vector3(1.0, 5.5, -104.0), 52.0)
	elif t < T_TREE + 0.3:      # low on the water beside the furrow: it ploughs past and into the tree
		var k := seg(t, 2.9, T_TREE + 0.3)
		var e := train.engine.global_position
		shot(Vector3(-15.0, 1.1, -73.0) + drift * 2.0, Vector3(e.x, 1.4, e.z).lerp(Vector3(-3.0, 2.0, -58.0), ease_(k) * 0.3), 50.0)
	elif t < T_LAND + 1.4:      # Prog comes down in the mud
		shot(Vector3(11.5, 1.1, -61.5) + drift, _land_spot() + Vector3(0.0, 0.4, 0.0), 44.0)
	elif t < T_UP:      # the wreck, settling and burning
		shot(Vector3(15.0, 3.6, -76.0) + drift, ENGINE_REST + Vector3(0.0, 1.6, 2.0), 46.0)
	elif t < at["up_end"]:      # close on him, low, as he gets up (the camera rises with him)
		var u := seg(t, at["grunt"], at["up_end"])
		shot(_land_spot() + Vector3(2.6, 0.35 + 1.0 * ease_(u), 2.2) + drift, face.lerp(_land_spot() + Vector3(0.0, 0.5, 0.0), 1.0 - ease_(u)), 40.0)
	elif t < at["tm_out"]:      # standing, hurt, looking round: huh? (from in front of him, a little to the side)
		var f := Vector3(sin(P.yaw), 0.0, cos(P.yaw))
		var sd := Vector3(f.z, 0.0, -f.x)
		shot(pp + f * 3.3 + sd * 1.6 + Vector3(0.0, 1.45, 0.0) + drift, face - Vector3(0.0, 0.1, 0.0), 40.0)
	elif t < at["reach"]:      # over his shoulder: the Ticket Man crawls out of the wreck and comes at him
		var b := Vector3(sin(P.yaw), 0.0, cos(P.yaw))
		var side := Vector3(b.z, 0.0, -b.x)
		shot(pp - b * 2.0 + side * 0.7 + Vector3(0.0, 1.75, 0.0) + drift, tm.position + Vector3(0.0, 1.2, 0.0), 44.0)
	elif t < at["bang"] + 0.05:      # the struggle: side on, both of them in frame
		var q := _struggle_tm_spot()
		var mid := (pp + q) * 0.5
		var line := (q - pp).normalized()
		var side2 := Vector3(line.z, 0.0, -line.x)
		var low := 1.45 - 0.55 * _knees
		shot(mid + side2 * 4.3 - line * 0.6 + Vector3(0.0, low, 0.0) + drift, mid + Vector3(0.0, low - 0.25, 0.0), 38.0)
	elif t < at["walk"]:      # after: wider and still, the body in the mud, Prog getting up off his knees
		var q2 := _struggle_tm_spot()
		var line2 := (q2 - pp).normalized()
		var side3 := Vector3(line2.z, 0.0, -line2.x)
		shot(pp - side3 * 4.5 - line2 * 1.5 + Vector3(0.0, 2.4, 0.0), (pp + q2) * 0.5 + Vector3(0.0, 0.7, 0.0), 46.0)
	else:      # he walks off into the swamp: from behind and above, toward the glow
		var b2 := Vector3(sin(0.35), 0.0, cos(0.35))
		shot(_prog_stand_spot() - b2 * 4.5 + Vector3(0.0, 2.6, 0.0), pp + b2 * 6.0 + Vector3(0.0, 1.2, 0.0), 50.0)
