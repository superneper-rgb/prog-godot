class_name DhMoves
extends Node3D
## Tommy's moves in THE DOZING HILLS (dh_level.gd), the parts that are this level's: the sound of the cap glide and its hover, and the few motes of light the propeller
## throws off. The glide and the hover themselves are the Player's (Config.glide_speed, set by the level), and the propeller's spin is the Animator's.
## (2026-11-30, the user: no cap-spin dash, "that spin attack or anything like that": it lived here and is gone; his weapon is the blade, dh_level.gd loadout. And the
## glide's sparkles were "a bit much ... far more mild I want people to really see the propellor spinning": forty big white squares became these few specks.)

var lv: DozingHillsLevel
var _hover_seen := 99.0
var _glide_snd: AudioStreamPlayer
var _hover_snd: AudioStreamPlayer
var _trail: GPUParticles3D


func _init(level: DozingHillsLevel) -> void:
	lv = level
	name = "Moves"
	var hp := "res://assets/sfx/dozing_hills/hover.wav"
	if ResourceLoader.exists(hp):
		_hover_snd = AudioStreamPlayer.new()
		_hover_snd.stream = load(hp)
		_hover_snd.bus = &"SFX"
		_hover_snd.volume_db = -5.0
		add_child(_hover_snd)
	var gp := "res://assets/sfx/dozing_hills/glide_loop.wav"
	if ResourceLoader.exists(gp):
		var st := (load(gp) as AudioStreamWAV).duplicate() as AudioStreamWAV
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(st.get_length() * st.mix_rate) - 1
		_glide_snd = AudioStreamPlayer.new()
		_glide_snd.stream = st
		_glide_snd.bus = &"SFX"
		_glide_snd.volume_db = -60.0
		add_child(_glide_snd)
	_make_trail()


## a few tiny soft motes drifting off behind the cap: enough to say the propeller is working, never enough to hide it
func _make_trail() -> void:
	_trail = GPUParticles3D.new()
	_trail.amount = 5
	_trail.lifetime = 0.55
	_trail.emitting = false
	_trail.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.22
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 60.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.3
	pm.gravity = Vector3(0.0, -0.3, 0.0)
	pm.scale_min = 0.6
	pm.scale_max = 1.0
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.96, 0.86, 0.5))
	grad.set_color(1, Color(1.0, 0.8, 0.9, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	_trail.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.05, 0.05)
	var dot := Gradient.new()
	dot.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	dot.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var dt := GradientTexture2D.new()
	dt.gradient = dot
	dt.width = 16
	dt.height = 16
	dt.fill = GradientTexture2D.FILL_RADIAL
	dt.fill_from = Vector2(0.5, 0.5)
	dt.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = dt
	qm.material = mat
	_trail.draw_pass_1 = qm
	add_child(_trail)


func update(dt: float) -> void:
	var P := Game.player
	# ---- the glide: the propeller's whirr, the hover's lift ----
	if P.hover_t < _hover_seen and P.hover_t < 0.05 and _hover_snd != null:
		_hover_snd.play()
	_hover_seen = P.hover_t
	if _glide_snd != null:
		if P.gliding and not _glide_snd.playing:
			_glide_snd.play()
		var want := -9.0 if P.gliding else -60.0
		_glide_snd.volume_db = move_toward(_glide_snd.volume_db, want, dt * (90.0 if P.gliding else 60.0))
		if not P.gliding and _glide_snd.volume_db <= -59.0 and _glide_snd.playing:
			_glide_snd.stop()
	_trail.emitting = P.gliding
	var an := Game.animator
	if an != null and an.prop != null:
		_trail.global_position = an.prop.global_position
	else:
		_trail.global_position = Vector3(P.x, P.y + 1.25, P.z)
