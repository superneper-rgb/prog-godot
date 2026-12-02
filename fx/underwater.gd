class_name UnderwaterFx
extends Node3D
## Under the water (2026-11-29, with diving: player/player.gd _under_step). While the camera is below a world's water: the full-screen murk (fx/underwater.gdshader), every
## sound muffled (a low-pass on the master bus), a thin stream of bubbles from Prog's mouth with a bigger breath let out now and then, and his air told only by what you see
## and hear (no meter). It also plays the water's beats around diving: going under, kicking, coming up (a gasp when he was short of air).
## A level sets how its water looks from inside with `var underwater := {"murk": Color, "deep": Color, "glow": Color, "vis": metres}`; anything it leaves out is the default here.
## Lives for the session (Game makes it once); a level's water is read through Game.world.water.

const LOOK := {"murk": Color(0.05, 0.12, 0.14), "deep": Color(0.01, 0.02, 0.03), "glow": Color(0.35, 0.45, 0.55), "vis": 12.0}
const LP_UNDER := 650.0              # the master bus's low-pass under the water (Hz)
const LP_OPEN := 20000.0

var on := false
var quad: MeshInstance3D
var mat: ShaderMaterial
var stream: GPUParticles3D           # the bubbles always trickling from his mouth
var burst: GPUParticles3D            # a breath let out, a kick, going under
var _lp: AudioEffectLowPassFilter
var _lp_idx := -1
var _breath_t := 2.0
var _look_for: Object = null
var _amb: AudioStreamPlayer
var _ssr_was := false
var _bub: AudioStream


func _ready() -> void:
	name = "Underwater"
	var qm := QuadMesh.new()
	qm.size = Vector2(2.0, 2.0)
	mat = ShaderMaterial.new()
	mat.shader = load("res://fx/underwater.gdshader")
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	fn.fractal_octaves = 3
	nt.noise = fn
	mat.set_shader_parameter(&"noise_tex", nt)
	mat.render_priority = 100
	quad = MeshInstance3D.new()
	quad.mesh = qm
	quad.material_override = mat
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.extra_cull_margin = 16384.0
	quad.visible = false
	add_child(quad)
	stream = _bubbles(24, 1.6, false)
	burst = _bubbles(40, 1.9, true)
	_lp = AudioEffectLowPassFilter.new()
	_lp.cutoff_hz = LP_OPEN
	_lp.resonance = 0.6
	AudioServer.add_bus_effect(0, _lp)
	_lp_idx = AudioServer.get_bus_effect_count(0) - 1
	AudioServer.set_bus_effect_enabled(0, _lp_idx, false)
	var ap := "res://assets/sfx/swim/under_amb.wav"      # the water's own sound round you: a low rumble, far bubbles (a loop, faded in and out with the camera)
	if ResourceLoader.exists(ap):
		var st := (load(ap) as AudioStreamWAV).duplicate() as AudioStreamWAV
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(st.get_length() * st.mix_rate) - 1
		_amb = AudioStreamPlayer.new()
		_amb.stream = st
		_amb.bus = &"SFX"
		_amb.volume_db = -60.0
		add_child(_amb)
		_amb.play()
	if ResourceLoader.exists("res://assets/sfx/swim/bubbles.wav"):
		_bub = load("res://assets/sfx/swim/bubbles.wav")


func _bubbles(n: int, life: float, one_shot: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.one_shot = one_shot
	p.explosiveness = 0.85 if one_shot else 0.0
	p.emitting = false
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 14, 8))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 30.0 if one_shot else 12.0
	pm.initial_velocity_min = 0.4 if one_shot else 0.2
	pm.initial_velocity_max = 1.6 if one_shot else 0.6
	pm.gravity = Vector3(0.0, 2.2, 0.0)      # (buoyancy: they speed up as they rise)
	pm.damping_min = 0.6
	pm.damping_max = 1.2
	pm.scale_min = 0.35
	pm.scale_max = 1.2 if one_shot else 0.8
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 2.0
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.15
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.18 if one_shot else 0.05
	p.process_material = pm
	var ring := GradientTexture2D.new()      # a bubble: clear in the middle, a bright rim, a glint
	ring.fill = GradientTexture2D.FILL_RADIAL
	ring.fill_from = Vector2(0.5, 0.5)
	ring.fill_to = Vector2(1.0, 0.5)
	ring.width = 64
	ring.height = 64
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 0.8, 0.92, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0)])
	ring.gradient = g
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = ring
	m.albedo_color = Color(0.75, 0.9, 0.95)
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


## the level's own water, as it looks from inside
func _look() -> void:
	var lv: Object = Game.level
	if lv == _look_for:
		return
	_look_for = lv
	var L := LOOK.duplicate()
	if lv != null and "underwater" in lv:
		L.merge(lv.get(&"underwater") as Dictionary, true)
	mat.set_shader_parameter(&"murk", L["murk"])
	mat.set_shader_parameter(&"deep", L["deep"])
	mat.set_shader_parameter(&"sky_glow", L["glow"])
	mat.set_shader_parameter(&"vis", float(L["vis"]))


## after the camera has been placed this frame
func update(dt: float, cam: Camera3D) -> void:
	var W: World = Game.world
	var P: Player = Game.player
	if cam == null or W == null or P == null:
		return
	_look()
	var cp := cam.global_position
	var s: Variant = W.water.call(&"at", cp.x, cp.z) if W.water != null else null
	var was := on
	on = s != null and cp.y < float(s) - 0.02
	quad.visible = on
	if Game.view != null and Game.view.post != null:
		Game.view.post.mist_hold = 0.0 if on else 1.0
	if on != was and Game.view != null and Game.view.env != null:      # screen-space reflections: none under the water (the moon glinted off the lake floor)
		if on:
			_ssr_was = Game.view.env.ssr_enabled
			Game.view.env.ssr_enabled = false
		else:
			Game.view.env.ssr_enabled = _ssr_was
	if on:
		mat.set_shader_parameter(&"surface_y", float(s))
		mat.set_shader_parameter(&"air", P.air)
	if on != was:
		AudioServer.set_bus_effect_enabled(0, _lp_idx, true)
	_lp.cutoff_hz = lerpf(_lp.cutoff_hz, LP_UNDER if on else LP_OPEN, minf(1.0, dt * (10.0 if on else 4.0)))
	if not on and _lp.cutoff_hz > LP_OPEN * 0.9:
		AudioServer.set_bus_effect_enabled(0, _lp_idx, false)
	# his bubbles: a trickle from the mouth, a breath let out every few seconds (more often, and bigger, as the air runs low)
	var diving := P.mode == &"swim" and P.under
	stream.emitting = diving
	if diving:
		var mouth := _mouth(P)
		stream.global_position = mouth
		var depth := (float(P.swim_s) if P.swim_s != null else mouth.y) - mouth.y
		var life := clampf(depth / 1.6, 0.25, 2.4)
		stream.lifetime = life
		burst.lifetime = life
		_breath_t -= dt
		if _breath_t <= 0.0:
			_breath_t = lerpf(1.2, 4.0, P.air) + randf_range(-0.4, 0.4)
			_puff(mouth, 0.6 if P.air > 0.35 else 1.0)
	_wading(dt, P)
	if _amb != null:
		_amb.volume_db = lerpf(_amb.volume_db, -10.0 if on else -60.0, minf(1.0, dt * 3.0))


## standing or walking in water: rings spread from his legs where they go in (the water is dark: without them he looked to walk on it), a splash and a slosh with each step
var _wade_t := 0.0
var _step_ph := 0.0
func _wading(dt: float, P: Player) -> void:
	if P.wade < 0.06 or not P.grounded or Game.fx == null:
		return
	var s := P.y + P.wade
	var spd := Vector2(P.vx, P.vz).length()
	var k := clampf(P.wade / 1.0, 0.2, 1.0)
	_wade_t -= dt
	if _wade_t <= 0.0:
		_wade_t = 0.9 if spd < 0.5 else 0.22
		var back := Vector2(sin(P.yaw), cos(P.yaw)) * (-0.35 if spd > 0.5 else 0.0)
		Game.fx.ripple(P.x + back.x, s, P.z + back.y, 0.55 + 0.5 * k + 0.12 * spd, 1.0 if spd > 0.5 else 1.6, 0.16 + 0.12 * k)
	if spd > 0.6:      # a step: the stride's beat, about one a 0.7 m
		var p0 := _step_ph
		_step_ph = fmod(_step_ph + dt * spd / 1.4, 1.0)
		if floori(_step_ph * 2.0) != floori(p0 * 2.0):
			var side := 0.18 if _step_ph < 0.5 else -0.18
			var f := Vector2(sin(P.yaw), cos(P.yaw))
			var fx := P.x + f.x * 0.45 + f.y * side
			var fz := P.z + f.y * 0.45 - f.x * side
			Game.fx._spray(3 + int(5.0 * clampf(spd / 6.0, 0.0, 1.0) * (1.2 - k)), fx, fz, s, 1.2 + 1.8 * clampf(spd / 6.0, 0.0, 1.0), 0.45, 0.4)
			Game.fx.ripple(fx, s, fz, 0.7 + 0.3 * k, 0.8, 0.2)
			Game.sfx.play("stroke", {"k": 0.18 + 0.3 * clampf(spd / 6.0, 0.0, 1.0)})


func _mouth(P: Player) -> Vector3:
	var f := Vector3(sin(P.yaw), 0.0, cos(P.yaw))
	return Vector3(P.x, P.y + 0.6, P.z) + f * (0.75 * cos(P.swim_pitch * 0.5))


func _puff(at: Vector3, k: float) -> void:
	burst.global_position = at
	burst.amount_ratio = clampf(k, 0.1, 1.0)
	burst.restart()
	burst.emitting = true
	if _bub != null:
		Game.sfx.clip(_bub, {"gain": 0.35 + 0.5 * k, "rate": randf_range(0.9, 1.15)})


## the player's water beats this frame (Game passes its events)
func handle(pev: Array[StringName]) -> void:
	var P: Player = Game.player
	if P == null:
		return
	for e: StringName in pev:
		match e:
			&"dive":      # the duck-dive: the surface breaks over him
				var sy: float = P.swim_s if P.swim_s != null else P.y
				if Game.fx != null:
					Game.fx._spray(18, P.x, P.z, sy, 3.2, 1.0, 0.6)
					Game.fx.ripple(P.x, sy, P.z, 2.2, 1.1, 0.3)
				Game.sfx.play("splash", {"k": 0.55})
				_puff(_mouth(P), 1.0)
			&"kick":
				_puff(_mouth(P) - Vector3(sin(P.yaw), 0.0, cos(P.yaw)) * 1.4, 0.45)
				Game.sfx.play("stroke", {"k": 0.9})
			&"under_stroke":
				Game.sfx.play("stroke", {"k": 0.35})
			&"surface":   # up through it: spray, rings, and a gasp if he was short of air
				var sy2: float = P.swim_s if P.swim_s != null else P.y
				if Game.fx != null:
					Game.fx._spray(20 + int(20.0 * P.gasp), P.x, P.z, sy2, 3.0 + 2.0 * P.gasp, 0.9, 0.6)
					Game.fx.ripple(P.x, sy2, P.z, 2.4, 1.2, 0.32)
				Game.sfx.play("splash", {"k": 0.35 + 0.4 * P.gasp})
				if P.gasp > 0.35:
					_gasp(P.gasp)


func _gasp(k: float) -> void:
	var path := "res://assets/sfx/swim/gasp.wav"
	if not ResourceLoader.exists(path):
		return
	Game.sfx.clip(load(path) as AudioStream, {"gain": lerpf(0.6, 1.0, k), "voice": true})


func _exit_tree() -> void:
	if _lp_idx >= 0 and _lp_idx < AudioServer.get_bus_effect_count(0):
		AudioServer.remove_bus_effect(0, _lp_idx)
