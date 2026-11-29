class_name LordCaliberBody
extends Node3D
## Lord Caliber's full hero character controller (model assets/lord_caliber/lord_caliber.glb, height ~1.24 m, faces +Z).
## Drives complex procedural stances (idle, Club 9 hands-on-hips power stance, cigar lounge, walk/run swagger, overhead power-up taunt,
## wrestling flip/slam), expressive talking gestures, proper anatomical jaw/teeth speech, automatic & manual spherical blinking,
## independent 3D eye & head tracking, golden power aura shell, and 7-chain collision-safe cape physics (LordCaliberCape).

const MODEL := "res://assets/lord_caliber/lord_caliber.glb"
const AURA_SHADER := preload("res://npcs/lord_caliber/lord_caliber_aura.gdshader")
const SMOKE_SHADER := preload("res://npcs/lord_caliber/cigar_smoke.gdshader")
const HEIGHT := 1.24

var skel: Skeleton3D
var head_mesh: MeshInstance3D = null
var B := {}                               # bone name -> bone index
var _rest_rot: Array[Quaternion] = []
var _rest_pos: Array[Vector3] = []
var cape: LordCaliberCape = null
var mats: Array[Material] = []            # own duplicated materials (for hit flash)
var _aura_shells: Array[MeshInstance3D] = []
var _aura_mat: ShaderMaterial = null
var _cigar: Node3D = null
var _cigar_ember: StandardMaterial3D = null
var _cigar_tip: Node3D = null
var _smoke_mm: MultiMeshInstance3D = null
var _smoke_p: Array[Vector3] = []
var _smoke_v: Array[Vector3] = []
var _smoke_age: PackedFloat32Array = PackedFloat32Array()
var _smoke_life: PackedFloat32Array = PackedFloat32Array()
var _smoke_r0: PackedFloat32Array = PackedFloat32Array()
var _smoke_r1: PackedFloat32Array = PackedFloat32Array()
var _smoke_a0: PackedFloat32Array = PackedFloat32Array()
var _smoke_next := 0
var _tip_smoke_t := 0.0
var _exhale_t := 0.0
var _puff_wait := 0.8                     # seconds until next cigar drag (starts soon when entering lounge)
var _puff_u := -1.0                       # >= 0: active puff cycle time (0..2.9 s), -1 = idle hold
var _puff_draw := 0.0                     # 0..1 hand-to-mouth blend during a drag
var _puff_ember := 0.0                    # 0..1 bright glowing ember flare while inhaling
var _puff_exhale := 0.0                   # 0..1 smug chin-up exhale phase
# Impervious electric-charge deflection FX (pooled jagged lightning arcs + sparks at bullet impact point!)
var _elec_mesh: ImmediateMesh = null
var _elec_mi: MeshInstance3D = null
var _elec_flash: MeshInstance3D = null
var _elec_flash_mat: StandardMaterial3D = null
var _elec_t := 0.0                        # active electric crackle timer
var _elec_pos := Vector3.ZERO             # world impact point where charge arcs off
var _elec_nrm := Vector3(0.0, 0.0, 1.0)   # outward normal from body at impact
var _elec_aura := 0.0                     # temporary aura surge when deflecting a shot
var _bs := {}                             # blend shape name -> index on head_mesh

# ---- Public character controls (owned by Club 9 controller, missions, cutscenes, or AnimViewer) ----
var stance := &"power"                    # &"idle" | &"power" | &"lounge" | &"taunt" | &"wrestle_flip"
var speed := 0.0                          # m/s: > 0.08 drives walk/run swagger gait
var talking := false
var jaw_override := -1.0                  # >= 0 forces exact jaw openness (0..1) for cutscenes / viewer
var blink_override := -1.0                # >= 0 forces exact eyelid closure (0..1)
var aura := 0.0                           # 0..1 golden power aura + cape updraft
var cigar_on := false                     # hold a lit cigar in right hand (auto-on in &"lounge")
var mood := &"smug"                       # &"smug" | &"angry" | &"neutral"
var look_on := false
var look_target := Vector3.ZERO           # world point head & eyes track
var floor_y := 0.0                        # world ground Y for cape hem clamp

# Optional external world-space IK overrides for future missions/cutscenes (weight 0..1)
var hand_l := Vector3.ZERO
var hand_l_w := 0.0
var hand_r := Vector3.ZERO
var hand_r_w := 0.0
var foot_l := Vector3.ZERO
var foot_l_w := 0.0
var foot_r := Vector3.ZERO
var foot_r_w := 0.0

# ---- Internal animation state ----
var _t := 0.0
var _gait := 0.0
var _walk_w := 0.0
var _run_w := 0.0
var _power_w := 1.0
var _lounge_w := 0.0
var _taunt_w := 0.0
var _flip_w := 0.0
var _aura_cur := 0.0
var _talk_w := 0.0
var _jaw_cur := 0.0
var _blink_t := 2.6                       # seconds to next automatic blink
var _blink_u := -1.0                      # 0..1 active blink phase (-1 = open)
var _blink_cur := 0.0
var _dbl_blink := false
var _eye_dart_t := 1.2
var _eye_dart := Vector2.ZERO
var _head_yaw := 0.0
var _head_pitch := 0.0
var _gest := 0
var _gest_t := 0.0
var _gw: PackedFloat32Array = [1.0, 0.0, 0.0, 0.0]
var _rng := RandomNumberGenerator.new()

enum { G_HIPS, G_POINT, G_BOAST, G_PALMS }


func _init() -> void:
	name = "LordCaliber"
	_rng.seed = 9001
	var root: Node3D = (load(MODEL) as PackedScene).instantiate()
	add_child(root)
	var skels := root.find_children("*", "Skeleton3D", true, false)
	skel = skels[0] as Skeleton3D
	for i in skel.get_bone_count():
		var bn := skel.get_bone_name(i)
		B[bn] = i
		var rl := skel.get_bone_rest(i)
		_rest_rot.append(rl.basis.get_rotation_quaternion().normalized())
		_rest_pos.append(rl.origin)

	_aura_mat = ShaderMaterial.new()
	_aura_mat.shader = AURA_SHADER
	_aura_mat.set_shader_parameter(&"strength", 0.0)

	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mi.get_blend_shape_count() > 0:
			head_mesh = mi
			for k in mi.get_blend_shape_count():
				_bs[mi.mesh.get_blend_shape_name(k)] = k
		# Own materials for hit flash + crisp Godot PBR tuning
		for s in mi.get_surface_override_material_count():
			var src := mi.mesh.surface_get_material(s)
			if src is StandardMaterial3D:
				var d := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
				d.emission_enabled = true
				d.emission = Color.BLACK
				mi.set_surface_override_material(s, d)
				mats.append(d)
		# Attach additive golden aura silhouette shell cleanly to Coat & Head (keeps crisp outer silhouette glow without inner button rings!)
		if mi.name.contains("Coat") or mi.name.contains("Head"):
			var sh := MeshInstance3D.new()
			sh.name = mi.name + "_Aura"
			sh.mesh = mi.mesh
			sh.skin = mi.skin
			sh.skeleton = mi.skeleton
			sh.material_override = _aura_mat
			sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sh.visible = false
			mi.get_parent().add_child(sh)
			_aura_shells.append(sh)

	cape = LordCaliberCape.create(skel, B)
	_build_cigar()
	_build_smoke()
	_build_electric()


func _build_cigar() -> void:
	_cigar = Node3D.new()
	_cigar.name = "LavishCigar"
	add_child(_cigar)
	var body_m := CylinderMesh.new()
	body_m.top_radius = 0.0068
	body_m.bottom_radius = 0.0074
	body_m.height = 0.115
	body_m.radial_segments = 10
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.24, 0.13, 0.06)
	bmat.roughness = 0.78
	var bmi := MeshInstance3D.new()
	bmi.mesh = body_m
	bmi.material_override = bmat
	bmi.rotation.x = PI * 0.5
	bmi.position = Vector3(0.0, 0.0, 0.045)
	_cigar.add_child(bmi)

	# Gold cigar band
	var band_m := CylinderMesh.new()
	band_m.top_radius = 0.0076
	band_m.bottom_radius = 0.0076
	band_m.height = 0.014
	band_m.radial_segments = 10
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.92, 0.72, 0.22)
	gmat.metallic = 0.9
	gmat.roughness = 0.25
	var gmi := MeshInstance3D.new()
	gmi.mesh = band_m
	gmi.material_override = gmat
	gmi.rotation.x = PI * 0.5
	gmi.position = Vector3(0.0, 0.0, 0.018)
	_cigar.add_child(gmi)

	# Glowing orange-red lit ember tip
	var tip_m := SphereMesh.new()
	tip_m.radius = 0.0070
	tip_m.height = 0.014
	_cigar_ember = StandardMaterial3D.new()
	_cigar_ember.albedo_color = Color(0.25, 0.22, 0.20)
	_cigar_ember.emission_enabled = true
	_cigar_ember.emission = Color(1.0, 0.34, 0.04)
	_cigar_ember.emission_energy_multiplier = 2.8
	var tmi := MeshInstance3D.new()
	tmi.mesh = tip_m
	tmi.material_override = _cigar_ember
	tmi.position = Vector3(0.0, 0.0, 0.104)
	_cigar.add_child(tmi)
	_cigar_tip = tmi
	_cigar.visible = false


const SMOKE_N := 28


func _build_smoke() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 10
	sm.rings = 6
	mm.mesh = sm
	mm.instance_count = SMOKE_N
	var mat := ShaderMaterial.new()
	mat.shader = SMOKE_SHADER
	_smoke_mm = MultiMeshInstance3D.new()
	_smoke_mm.name = "CigarSmoke"
	_smoke_mm.multimesh = mm
	_smoke_mm.material_override = mat
	_smoke_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_smoke_mm.top_level = true
	add_child(_smoke_mm)
	_smoke_p.resize(SMOKE_N)
	_smoke_v.resize(SMOKE_N)
	_smoke_age.resize(SMOKE_N)
	_smoke_life.resize(SMOKE_N)
	_smoke_r0.resize(SMOKE_N)
	_smoke_r1.resize(SMOKE_N)
	_smoke_a0.resize(SMOKE_N)
	for i in SMOKE_N:
		_smoke_p[i] = Vector3.ZERO
		_smoke_v[i] = Vector3.ZERO
		_smoke_age[i] = 99.0
		_smoke_life[i] = 1.0
		_smoke_r0[i] = 0.01
		_smoke_r1[i] = 0.05
		_smoke_a0[i] = 0.0
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		mm.set_instance_color(i, Color(1.0, 1.0, 1.0, 0.0))


func _spawn_smoke(pos: Vector3, vel: Vector3, r0: float, r1: float, life: float, alpha: float) -> void:
	var i := _smoke_next
	_smoke_next = (_smoke_next + 1) % SMOKE_N
	_smoke_p[i] = pos
	_smoke_v[i] = vel
	_smoke_age[i] = 0.0
	_smoke_life[i] = life
	_smoke_r0[i] = r0
	_smoke_r1[i] = r1
	_smoke_a0[i] = alpha


func _build_electric() -> void:
	_elec_mesh = ImmediateMesh.new()
	var emat := StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	emat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	emat.disable_fog = true
	emat.vertex_color_use_as_albedo = true
	emat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	emat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_elec_mi = MeshInstance3D.new()
	_elec_mi.name = "ImperviousElectric"
	_elec_mi.mesh = _elec_mesh
	_elec_mi.material_override = emat
	_elec_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_elec_mi.top_level = true
	_elec_mi.visible = false
	add_child(_elec_mi)

	var fm := SphereMesh.new()
	fm.radius = 0.075
	fm.height = 0.15
	fm.radial_segments = 10
	fm.rings = 6
	_elec_flash_mat = StandardMaterial3D.new()
	_elec_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_elec_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_elec_flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_elec_flash_mat.disable_fog = true
	_elec_flash_mat.albedo_color = Color(1.0, 0.92, 0.55, 0.0)
	_elec_flash = MeshInstance3D.new()
	_elec_flash.name = "ImperviousFlash"
	_elec_flash.mesh = fm
	_elec_flash.material_override = _elec_flash_mat
	_elec_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_elec_flash.top_level = true
	_elec_flash.visible = false
	add_child(_elec_flash)


## Triggers a crackling electric deflection charge right where a shot hits him — completely impervious, zero flinch!
func deflect_hit(hit_world: Vector3, from_world: Vector3 = Vector3.ZERO) -> void:
	_elec_pos = hit_world
	var ctr := global_position + Vector3(0.0, 0.72, 0.0)
	var d := (from_world - hit_world) if from_world != Vector3.ZERO else (hit_world - ctr)
	d.y *= 0.35
	_elec_nrm = d.normalized() if d.length_squared() > 1e-4 else (global_basis * Vector3.BACK)
	_elec_t = 0.34
	_elec_aura = 1.15
	if cape != null:
		cape.kick(-_elec_nrm * 0.85 + Vector3(0.0, 0.65, 0.0))
	# Spawn a couple tiny scorch-smoke wisps right off the zapped impact point
	for _k in 3:
		var sv := _elec_nrm * _rng.randf_range(0.18, 0.42) + Vector3(_rng.randf_range(-0.18, 0.18), _rng.randf_range(0.12, 0.32), _rng.randf_range(-0.18, 0.18))
		_spawn_smoke(hit_world, sv, 0.012, 0.065, _rng.randf_range(0.5, 0.85), 0.32)


func _update_electric(dt: float) -> void:
	_elec_aura = maxf(0.0, _elec_aura - dt * 2.2)
	if _elec_t <= 0.0:
		if _elec_mi != null:
			_elec_mi.visible = false
		if _elec_flash != null:
			_elec_flash.visible = false
		return
	_elec_t = maxf(0.0, _elec_t - dt)
	var k := clampf(_elec_t / 0.34, 0.0, 1.0)

	# Glowing electric core flash right at the impact point
	_elec_flash.visible = true
	_elec_flash.global_position = _elec_pos + _elec_nrm * 0.02
	_elec_flash.scale = Vector3.ONE * (0.45 + 1.15 * k)
	_elec_flash_mat.albedo_color = Color(0.65, 0.88, 1.0, 0.85 * k * k)

	# 6 jagged flickering electric arcs crackling outward & skittering across his silhouette!
	_elec_mi.visible = true
	_elec_mesh.clear_surfaces()
	var up_ref := Vector3.UP if absf(_elec_nrm.y) < 0.9 else Vector3.RIGHT
	var t1 := _elec_nrm.cross(up_ref).normalized()
	var t2 := _elec_nrm.cross(t1).normalized()
	_elec_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for b in 6:
		var ang := TAU * float(b) / 6.0 + _rng.randf_range(-0.35, 0.35)
		var dir_tan := (t1 * cos(ang) + t2 * sin(ang)).normalized()
		var arc_len := _rng.randf_range(0.16, 0.32) * (0.55 + 0.45 * k)
		var prev := _elec_pos + _elec_nrm * 0.015
		var col := Color(0.55, 0.88, 1.0, 0.95 * k) if (b % 2 == 0) else Color(1.0, 0.86, 0.38, 0.95 * k)
		for s in range(1, 6):
			var u := float(s) / 5.0
			var jit := (t1 * _rng.randf_range(-0.045, 0.045) + t2 * _rng.randf_range(-0.045, 0.045) + _elec_nrm * _rng.randf_range(0.0, 0.055)) * sin(u * PI)
			var cur := _elec_pos + dir_tan * (arc_len * u) + _elec_nrm * (0.04 + 0.09 * u) + jit
			_elec_mesh.surface_set_color(col)
			_elec_mesh.surface_add_vertex(prev)
			_elec_mesh.surface_set_color(Color(col.r, col.g, col.b, col.a * (1.0 - 0.5 * u)))
			_elec_mesh.surface_add_vertex(cur)
			prev = cur
	_elec_mesh.surface_end()


# ---- Dialogue actor interface (core/dialogue.gd) ----
func set_talk(v: bool) -> void:
	talking = v


func look_at_xz(x: float, z: float, y: float = 1.45) -> void:
	look_on = true
	look_target = Vector3(x, y, z)


func look_at_point(x: float, z: float) -> void:
	look_at_xz(x, z, global_position.y + 1.15)


func look_away() -> void:
	look_on = false


func mouth_world() -> Vector3:
	if B.has("head"):
		var hx := skel.global_transform * skel.get_bone_global_pose(B["head"])
		return hx.origin + hx.basis * Vector3(0.0, 0.042, 0.122)
	return global_position + Vector3(0.0, 0.986, 0.12)


func head_world() -> Vector3:
	if B.has("head"):
		return skel.global_transform * skel.get_bone_global_pose(B["head"]).origin + Vector3(0.0, 0.11, 0.0)
	return global_position + Vector3(0.0, 1.07, 0.0)


func trigger_blink() -> void:
	_blink_u = 0.0


func flash(f: float) -> void:
	for m in mats:
		if m is StandardMaterial3D:
			(m as StandardMaterial3D).emission = Color(f * 0.7, f * 0.08, f * 0.08)


# ---- Skeleton pose helpers (work in model space: +X left, +Y up, +Z forward) ----
func _reset_bones() -> void:
	for i in skel.get_bone_count():
		skel.set_bone_pose_position(i, _rest_pos[i])
		skel.set_bone_pose_rotation(i, _rest_rot[i])


func _g(i: int) -> Transform3D:
	return skel.get_bone_global_pose(i)


func _set_basis(i: int, gb: Basis, w: float = 1.0) -> void:
	var p := skel.get_bone_parent(i)
	var pb := _g(p).basis.orthonormalized() if p >= 0 else Basis.IDENTITY
	var q := (pb.inverse() * gb.orthonormalized()).get_rotation_quaternion().normalized()
	if w < 0.999:
		q = skel.get_bone_pose_rotation(i).slerp(q, clampf(w, 0.0, 1.0))
	skel.set_bone_pose_rotation(i, q)


func _turn(nm: String, axis: Vector3, angle: float) -> void:
	if absf(angle) < 1e-5 or not B.has(nm):
		return
	var i: int = B[nm]
	_set_basis(i, Basis(axis, angle) * _g(i).basis)


func _ik(up_n: String, lo_n: String, end_n: String, target: Vector3, pole: Vector3, w: float) -> void:
	if w <= 0.001 or not B.has(up_n) or not B.has(lo_n) or not B.has(end_n):
		return
	var up: int = B[up_n]
	var lo: int = B[lo_n]
	var end: int = B[end_n]
	var S := _g(up).origin
	var E0 := _g(lo).origin
	var H0 := _g(end).origin
	var l1 := S.distance_to(E0)
	var l2 := E0.distance_to(H0)
	var d := target - S
	var dl := clampf(d.length(), 0.02, (l1 + l2) * 0.992)
	var dn := d.normalized()
	var a := (l1 * l1 - l2 * l2 + dl * dl) / (2.0 * dl)
	var h := sqrt(maxf(0.0, l1 * l1 - a * a))
	var pn := pole - dn * pole.dot(dn)
	pn = pn.normalized() if pn.length() > 1e-4 else Vector3.DOWN
	var E := S + dn * a + pn * h
	var T := S + dn * dl
	var q1 := Quaternion((E0 - S).normalized(), (E - S).normalized())
	_set_basis(up, Basis(q1) * _g(up).basis, w)
	var glo := _g(lo)
	var H1 := _g(end).origin
	var q2 := Quaternion((H1 - glo.origin).normalized(), (T - glo.origin).normalized())
	_set_basis(lo, Basis(q2) * glo.basis, w)


func _curl_hand(sfx: String, curl: float, spread: float = 0.0, index_straight: float = 0.0) -> void:
	var sg := 1.0 if sfx == ".L" else -1.0
	var fnames: Array[String] = ["index", "middle", "ring", "pinky"]
	for fi in 4:
		var c := curl * (1.0 - index_straight if fi == 0 else 1.0)
		var fn := fnames[fi]
		for k in [1, 2, 3]:
			var bn := "%s_%d%s" % [fn, k, sfx]
			if B.has(bn):
				var ang := c * (0.95 if k == 1 else (1.05 if k == 2 else 0.78))
				# Curl fingers cleanly inward toward palm (around local bone forward/Z axis)
				_turn(bn, Vector3.FORWARD, -sg * ang)
				if k == 1 and absf(spread) > 1e-4:
					_turn(bn, Vector3.UP, (1.5 - float(fi)) * spread)
	if B.has("thumb_1" + sfx):
		_turn("thumb_1" + sfx, Vector3.UP, -sg * curl * 0.52)
		_turn("thumb_2" + sfx, Vector3.RIGHT, curl * 0.45)
		_turn("thumb_3" + sfx, Vector3.RIGHT, curl * 0.45)


func _set_bs(nm: String, val: float) -> void:
	if head_mesh != null and _bs.has(nm):
		head_mesh.set_blend_shape_value(_bs[nm], clampf(val, 0.0, 1.0))


func update(dt: float) -> void:
	dt = clampf(dt, 0.0, 0.05)
	_t += dt
	var k := 1.0 - exp(-dt * 8.5)
	var moving := speed > 0.08
	_walk_w = lerpf(_walk_w, 1.0 if moving else 0.0, k)
	_run_w = lerpf(_run_w, clampf((speed - 1.6) / 1.8, 0.0, 1.0) if moving else 0.0, k)
	_power_w = lerpf(_power_w, 1.0 if (stance == &"power" and not moving) else 0.0, k)
	_lounge_w = lerpf(_lounge_w, 1.0 if (stance == &"lounge" and not moving) else 0.0, k)
	_taunt_w = lerpf(_taunt_w, 1.0 if (stance == &"taunt" and not moving) else 0.0, k)
	_flip_w = lerpf(_flip_w, 1.0 if stance == &"wrestle_flip" else 0.0, k)
	_talk_w = lerpf(_talk_w, 1.0 if talking else 0.0, 1.0 - exp(-dt * 11.0))
	var want_aura := maxf(maxf(aura, _elec_aura), 1.0 if stance == &"taunt" else (0.55 if stance == &"power" and aura > 0.0 else 0.0))
	_aura_cur = lerpf(_aura_cur, want_aura, 1.0 - exp(-dt * 8.0))

	if moving:
		var stride := lerpf(0.68, 1.05, _run_w)
		_gait = fposmod(_gait + (speed / stride) * TAU * dt, TAU)

	# Talking gesture cycling
	_gest_t -= dt
	if talking and _gest_t <= 0.0:
		var g := _rng.randi_range(0, 2)
		_gest = g if g < _gest else g + 1
		_gest_t = _rng.randf_range(1.1, 2.0)
	elif not talking:
		_gest = G_HIPS
		_gest_t = 0.0
	var gk := 1.0 - exp(-dt * 6.5)
	for i in 4:
		_gw[i] = lerpf(_gw[i], 1.0 if i == _gest else 0.0, gk)

	# Natural automatic blinking (fast 55 ms snap-close, smooth 115 ms open, occasional double-blink!)
	if blink_override >= 0.0:
		_blink_cur = lerpf(_blink_cur, clampf(blink_override, 0.0, 1.0), 1.0 - exp(-dt * 26.0))
	else:
		if _blink_u >= 0.0:
			_blink_u += dt / 0.17
			if _blink_u >= 1.0:
				_blink_u = -1.0
				_blink_cur = 0.0
				if _dbl_blink:
					_dbl_blink = false
					_blink_t = 0.11
				else:
					_blink_t = _rng.randf_range(2.4, 5.2)
					_dbl_blink = _rng.randf() < 0.22
			else:
				# Asymmetric natural lid curve: closes in first 33%, opens smoothly over 67%
				_blink_cur = _blink_u / 0.33 if _blink_u < 0.33 else 1.0 - (_blink_u - 0.33) / 0.67
		else:
			_blink_cur = 0.0
			_blink_t -= dt
			if _blink_t <= 0.0:
				_blink_u = 0.0

	# Eye micro-saccades
	_eye_dart_t -= dt
	if _eye_dart_t <= 0.0:
		_eye_dart_t = _rng.randf_range(0.9, 2.6)
		_eye_dart = Vector2(_rng.randf_range(-0.14, 0.14), _rng.randf_range(-0.07, 0.07))

	# Occasional cigar puff animation cycle (bring to lips -> inhale & flare ember -> pull away -> smug exhale plume!)
	var can_puff := (_lounge_w > 0.65 or cigar_on) and not talking and _walk_w < 0.2 and _taunt_w < 0.2
	if can_puff:
		if _puff_u >= 0.0:
			_puff_u += dt
			if _puff_u >= 2.95:
				_puff_u = -1.0
				_puff_wait = _rng.randf_range(4.2, 7.2)
		else:
			_puff_wait -= dt
			if _puff_wait <= 0.0:
				_puff_u = 0.0
	else:
		_puff_u = -1.0
		_puff_wait = minf(_puff_wait, 0.9)

	var draw_goal := 0.0
	var ember_goal := 0.0
	var exhale_goal := 0.0
	if _puff_u >= 0.0:
		# 0.0..0.55 raise to lips, 0.55..1.18 hold & inhale, 1.18..1.75 lower back out, 1.48..2.65 smug chin-up exhale!
		if _puff_u < 0.55:
			draw_goal = smoothstep(0.0, 0.55, _puff_u)
		elif _puff_u < 1.18:
			draw_goal = 1.0
			ember_goal = smoothstep(0.55, 0.80, _puff_u)
		elif _puff_u < 1.75:
			draw_goal = 1.0 - smoothstep(1.18, 1.75, _puff_u)
			ember_goal = 1.0 - smoothstep(1.18, 1.55, _puff_u)
		if _puff_u >= 1.48 and _puff_u <= 2.65:
			exhale_goal = sin(clampf((_puff_u - 1.48) / 1.17, 0.0, 1.0) * PI)
	_puff_draw = lerpf(_puff_draw, draw_goal, 1.0 - exp(-dt * 12.0))
	_puff_ember = lerpf(_puff_ember, ember_goal, 1.0 - exp(-dt * 14.0))
	_puff_exhale = lerpf(_puff_exhale, exhale_goal, 1.0 - exp(-dt * 9.0))

	# Anatomical jaw speech oscillation (+ subtle mouth open during cigar draw & exhale!)
	var want_jaw := 0.0
	if jaw_override >= 0.0:
		want_jaw = clampf(jaw_override, 0.0, 1.0)
	elif talking:
		# Natural syllabic speech rhythm (layered sines + pause beats so jaw opens & closes crisply on syllables)
		var syl := 0.5 + 0.5 * sin(_t * 14.5) * (0.65 + 0.35 * sin(_t * 5.7 + 0.8))
		var beat := smoothstep(0.15, 0.55, 0.5 + 0.5 * sin(_t * 3.1))
		want_jaw = clampf((0.12 + 0.72 * syl) * beat, 0.0, 0.92)
	elif stance == &"taunt":
		want_jaw = 0.55 + 0.15 * sin(_t * 5.0)
	elif _puff_ember > 0.05 or _puff_exhale > 0.05:
		want_jaw = maxf(_puff_ember * 0.15, _puff_exhale * 0.22)
	_jaw_cur = lerpf(_jaw_cur, want_jaw, 1.0 - exp(-dt * 24.0))

	_apply_pose(dt)
	_apply_face()
	_apply_aura()
	_update_cigar()
	_update_smoke(dt)
	_update_electric(dt)

	if cape != null:
		cape.update(dt, floor_y, _aura_cur)


func _apply_pose(dt: float) -> void:
	_reset_bones()
	var br := sin(_t * 2.1)
	var hips_i: int = B["hips"]
	var hp := _rest_pos[hips_i]

	# ---- 1. Hips vertical bob, sway, hover & wrestling tuck ----
	var bob := 0.005 * br
	var sway_x := 0.010 * sin(_t * 1.05) * (1.0 - _walk_w)
	if _walk_w > 0.01:
		var walk_bob := absf(sin(_gait)) * lerpf(0.022, 0.044, _run_w) - lerpf(0.010, 0.024, _run_w)
		bob = lerpf(bob, walk_bob, _walk_w)
		sway_x += sin(_gait) * lerpf(0.028, 0.018, _run_w) * _walk_w
	if _taunt_w > 0.01:
		# Subtle supernatural power hover!
		bob += (0.14 + 0.035 * sin(_t * 3.4)) * _taunt_w
	if _flip_w > 0.01:
		bob += 0.38 * _flip_w
	skel.set_bone_pose_position(hips_i, hp + Vector3(sway_x, bob, 0.0))

	# Full-body flip rotation during wrestling top-rope splash
	if _flip_w > 0.01:
		_turn("hips", Vector3.RIGHT, fposmod(_t * 6.5, TAU) * _flip_w)

	# ---- 2. Spine & chest carriage (puffed heroic chest, swagger counter-twist) ----
	var lean_x := -0.07 * _power_w - 0.09 * _taunt_w + (0.08 + 0.10 * _run_w) * _walk_w + 0.42 * _flip_w
	var twist_y := -0.14 * sin(_gait) * _walk_w + 0.10 * sin(_t * 1.5) * _talk_w
	var roll_z := 0.04 * sin(_t * 1.05) * (1.0 - _walk_w) - 0.06 * sin(_gait) * _walk_w
	_turn("spine_1", Vector3.RIGHT, lean_x * 0.45 + 0.015 * br)
	_turn("spine_2", Vector3.RIGHT, lean_x * 0.55 + 0.02 * br)
	_turn("chest", Vector3.RIGHT, -0.04 * _power_w - 0.06 * _taunt_w)
	_turn("spine_2", Vector3.UP, twist_y * 0.55)
	_turn("chest", Vector3.UP, twist_y * 0.45)
	_turn("spine_1", Vector3.FORWARD, roll_z)

	# ---- 3. Legs (confident wide power stance, smooth 2-bone IK swagger walk/run, or tucked flip!) ----
	if _flip_w > 0.05:
		for sfx: String in [".L", ".R"]:
			_turn("thigh" + sfx, Vector3.RIGHT, -1.25 * _flip_w)
			_turn("shin" + sfx, Vector3.RIGHT, 1.55 * _flip_w)
			_turn("foot" + sfx, Vector3.RIGHT, 0.35 * _flip_w)
	elif _walk_w > 0.01:
		var step_len := lerpf(0.16, 0.25, _run_w) * _walk_w
		var lift_h := lerpf(0.065, 0.125, _run_w) * _walk_w
		for si in 2:
			var sfx := ".L" if si == 0 else ".R"
			var sg := 1.0 if si == 0 else -1.0
			var ph := _gait + (0.0 if si == 0 else PI)
			var swing := maxf(0.0, sin(ph))
			var z_f := cos(ph) * step_len
			var y_f := 0.112 + swing * lift_h
			var foot_tgt := Vector3(sg * 0.112, y_f, z_f)
			_ik("thigh" + sfx, "shin" + sfx, "foot" + sfx, foot_tgt, Vector3(sg * 0.12, 0.0, 1.0), _walk_w)
			# Crisp heel strike & toe push-off
			_turn("foot" + sfx, Vector3.RIGHT, (-0.28 * cos(ph) + 0.18 * swing) * _walk_w)
			_turn("toe" + sfx, Vector3.RIGHT, maxf(0.0, -cos(ph)) * 0.35 * _walk_w)
	else:
		# Wide heroic stance (feet planted cleanly, slight athletic knee flex in power/taunt)
		var wide := 0.08 * _power_w + 0.06 * _taunt_w
		if wide > 0.005:
			_turn("thigh.L", Vector3.FORWARD, -wide)
			_turn("thigh.R", Vector3.FORWARD, wide)
			_turn("foot.L", Vector3.FORWARD, wide * 0.85)
			_turn("foot.R", Vector3.FORWARD, -wide * 0.85)

	# ---- 4. Arms & Articulated 5-Finger Hands ----
	# Note: in Godot Vector3.FORWARD = (0, 0, -1), so +angle rotates left arm (+X, -Y) DOWN toward torso, -angle lifts it UP overhead!
	var base_drop := 0.48 * (1.0 - _taunt_w) * (1.0 - _power_w) * (1.0 - _lounge_w)
	if base_drop > 0.01:
		_turn("upper_arm.L", Vector3.FORWARD, base_drop)
		_turn("upper_arm.R", Vector3.FORWARD, -base_drop)
		_turn("forearm.L", Vector3.RIGHT, -0.26 * base_drop)
		_turn("forearm.R", Vector3.RIGHT, -0.26 * base_drop)
		_curl_hand(".L", 0.35 * base_drop)
		_curl_hand(".R", 0.35 * base_drop)

	# Walk/run arm swing (pumps cleanly beside the coat!)
	if _walk_w > 0.01:
		var sw := lerpf(0.45, 0.82, _run_w) * _walk_w
		_turn("upper_arm.L", Vector3.RIGHT, -sin(_gait) * sw)
		_turn("upper_arm.R", Vector3.RIGHT, sin(_gait) * sw)
		_turn("forearm.L", Vector3.RIGHT, -(0.45 + maxf(0.0, sin(_gait)) * 0.65) * _walk_w)
		_turn("forearm.R", Vector3.RIGHT, -(0.45 + maxf(0.0, -sin(_gait)) * 0.65) * _walk_w)
		_curl_hand(".L", 0.72 * _walk_w)
		_curl_hand(".R", 0.72 * _walk_w)

	# Iconic Club 9 Hands-On-Hips Power Stance! (club_001.png!)
	if _power_w > 0.01:
		var pw := _power_w * (1.0 - _talk_w * (1.0 - _gw[G_HIPS]))
		if pw > 0.01:
			var hip_y := _g(hips_i).origin.y + 0.055
			_ik("upper_arm.L", "forearm.L", "hand.L", Vector3(0.185, hip_y, 0.035), Vector3(1.0, 0.12, -0.25), pw)
			_ik("upper_arm.R", "forearm.R", "hand.R", Vector3(-0.185, hip_y, 0.035), Vector3(-1.0, 0.12, -0.25), pw)
			_curl_hand(".L", 0.92 * pw)
			_curl_hand(".R", 0.92 * pw)

	# Lavish Cigar Lounge Stance! (holds lit cigar casually out beside face, occasionally raising it to lips for a slow drag & smoke exhale!)
	if _lounge_w > 0.01:
		var lw := _lounge_w
		var hip_y := _g(hips_i).origin.y + 0.055
		_ik("upper_arm.L", "forearm.L", "hand.L", Vector3(0.185, hip_y, 0.030), Vector3(1.0, 0.10, -0.25), lw * (1.0 - _talk_w * 0.6))
		_curl_hand(".L", 0.85 * lw)
		var idle_sway := 0.5 + 0.5 * sin(_t * 0.85)
		var hold_tgt := Vector3(-0.24 + 0.045 * idle_sway, 0.86 + 0.035 * idle_sway, 0.21 + 0.020 * idle_sway)
		var mouth_tgt := Vector3(-0.075, 0.985, 0.195)
		var cig_tgt := hold_tgt.lerp(mouth_tgt, _puff_draw)
		var cig_pole := Vector3(-0.90, -0.45, -0.20).lerp(Vector3(-0.78, -0.58, 0.15), _puff_draw)
		_ik("upper_arm.R", "forearm.R", "hand.R", cig_tgt, cig_pole, lw)
		_curl_hand(".R", lerpf(0.58, 0.72, _puff_draw) * lw, 0.08, 0.55)

	# Overhead Wrestling Top-Rope / Power-Up Taunt! (arms triumphantly raised overhead, hovering with billowing cape!)
	if _taunt_w > 0.01:
		var tw := _taunt_w
		var sway_a := 0.08 * sin(_t * 3.8)
		_turn("clavicle.L", Vector3.FORWARD, -0.22 * tw)
		_turn("clavicle.R", Vector3.FORWARD, 0.22 * tw)
		_turn("upper_arm.L", Vector3.FORWARD, (-1.68 - sway_a) * tw)
		_turn("upper_arm.R", Vector3.FORWARD, (1.68 + sway_a) * tw)
		_turn("upper_arm.L", Vector3.RIGHT, -0.20 * tw)
		_turn("upper_arm.R", Vector3.RIGHT, -0.20 * tw)
		_turn("forearm.L", Vector3.FORWARD, -0.32 * tw)
		_turn("forearm.R", Vector3.FORWARD, 0.32 * tw)
		_curl_hand(".L", 0.95 * tw)
		_curl_hand(".R", 0.95 * tw)

	# Expressive talking gestures layered cleanly over stance!
	if _talk_w > 0.01 and _walk_w < 0.3:
		var tk := _talk_w * (1.0 - _taunt_w)
		if tk > 0.01:
			var pt_w := _gw[G_POINT] * tk
			var bo_w := _gw[G_BOAST] * tk
			var pa_w := _gw[G_PALMS] * tk
			if pt_w > 0.01:
				var pt_t := Vector3(-0.08 + 0.03 * sin(_t * 6.5), 0.92 + 0.03 * sin(_t * 8.0), 0.36)
				_ik("upper_arm.R", "forearm.R", "hand.R", pt_t, Vector3(-0.8, -0.6, -0.3), pt_w)
				_curl_hand(".R", 0.95 * pt_w, 0.0, 0.95)   # sharp accusatory finger point!
			if bo_w > 0.01:
				var bo_t := Vector3(0.06, 0.80 + 0.02 * sin(_t * 7.0), 0.21)
				_ik("upper_arm.L", "forearm.L", "hand.L", bo_t, Vector3(0.8, -0.5, -0.3), bo_w)
				_curl_hand(".L", 0.45 * bo_w)
			if pa_w > 0.01:
				var bob_g := 0.025 * sin(_t * 5.2)
				_ik("upper_arm.L", "forearm.L", "hand.L", Vector3(0.32, 0.78 + bob_g, 0.24), Vector3(0.9, -0.6, -0.3), pa_w)
				_ik("upper_arm.R", "forearm.R", "hand.R", Vector3(-0.32, 0.78 - bob_g, 0.24), Vector3(-0.9, -0.6, -0.3), pa_w)
				_curl_hand(".L", 0.22 * pa_w, 0.10)
				_curl_hand(".R", 0.22 * pa_w, 0.10)

	# External cutscene / mission IK overrides
	var inv_xf := skel.global_transform.affine_inverse()
	if hand_l_w > 0.01:
		_ik("upper_arm.L", "forearm.L", "hand.L", inv_xf * hand_l, Vector3(0.8, -0.5, -0.4), hand_l_w)
	if hand_r_w > 0.01:
		_ik("upper_arm.R", "forearm.R", "hand.R", inv_xf * hand_r, Vector3(-0.8, -0.5, -0.4), hand_r_w)
	if foot_l_w > 0.01:
		_ik("thigh.L", "shin.L", "foot.L", inv_xf * foot_l, Vector3(0.1, 0.0, 1.0), foot_l_w)
	if foot_r_w > 0.01:
		_ik("thigh.R", "shin.R", "foot.R", inv_xf * foot_r, Vector3(-0.1, 0.0, 1.0), foot_r_w)

	# ---- 5. Head & Neck Tracking (arrogant chin-up tilt + smooth target tracking) ----
	var want_yaw := sin(_t * 0.55) * 0.22 * (1.0 - _walk_w)
	var want_pitch := -0.11 * _power_w - 0.08 * _taunt_w - 0.04 * _lounge_w   # smug nose-in-the-air chin tilt!
	var eye_yaw := _eye_dart.x
	var eye_pitch := _eye_dart.y
	if look_on:
		var local_tgt := inv_xf * look_target
		var hp_head := _g(B["head"]).origin + Vector3(0.0, 0.12, 0.0)
		var dv := local_tgt - hp_head
		var raw_y := atan2(dv.x, maxf(0.05, dv.z))
		var raw_p := -atan2(dv.y, maxf(0.05, Vector2(dv.x, dv.z).length()))
		want_yaw = clampf(raw_y, -0.88, 0.88)
		want_pitch = clampf(raw_p, -0.42, 0.38)
		eye_yaw = clampf(raw_y - _head_yaw, -0.34, 0.34)
		eye_pitch = clampf(raw_p - _head_pitch, -0.22, 0.22)
	var hk := 1.0 - exp(-dt * 7.0)
	_head_yaw = lerpf(_head_yaw, want_yaw, hk)
	_head_pitch = lerpf(_head_pitch, want_pitch, hk)

	var talk_nod := (0.07 * sin(_t * 7.8) + 0.03 * sin(_t * 12.1)) * _talk_w
	var talk_cock := 0.08 * sin(_t * 1.9) * _talk_w
	var puff_pitch := 0.09 * _puff_draw - 0.15 * _puff_exhale
	var puff_yaw := -0.11 * _puff_draw + 0.06 * _puff_exhale
	_turn("neck", Vector3.UP, (_head_yaw + puff_yaw) * 0.38)
	_turn("neck", Vector3.RIGHT, (_head_pitch + puff_pitch) * 0.32)
	_turn("head", Vector3.UP, (_head_yaw + puff_yaw) * 0.62)
	_turn("head", Vector3.RIGHT, (_head_pitch + puff_pitch) * 0.68 + talk_nod)
	_turn("head", Vector3.FORWARD, talk_cock + 0.04 * sin(_t * 0.7) * _power_w - 0.05 * _puff_exhale)

	# ---- 6. Independent 3D Eyeball Tracking & Anatomical Jaw Rotation ----
	for eb: String in ["eye.L", "eye.R"]:
		_turn(eb, Vector3.UP, eye_yaw)
		_turn(eb, Vector3.RIGHT, eye_pitch)

	if _jaw_cur > 0.002 and B.has("jaw"):
		# Rotate jaw cleanly downward around right-hand X axis (+X left -> positive X rotation opens jaw DOWNWARD in Godot +Z forward!)
		_turn("jaw", Vector3.RIGHT, _jaw_cur * 0.44)


func _apply_face() -> void:
	_set_bs("blink_L", _blink_cur)
	_set_bs("blink_R", _blink_cur)
	var angry := 1.0 if (mood == &"angry" or stance == &"taunt") else (0.35 if talking else 0.18)
	var smug := 0.55 if (mood == &"smug" and _jaw_cur < 0.25) else 0.0
	var squint := 0.32 if (mood == &"smug" or stance == &"power") else (0.45 if mood == &"angry" else 0.0)
	squint = clampf(squint + 0.42 * _puff_draw + 0.25 * _puff_exhale, 0.0, 0.85)
	_set_bs("brow_furrow", angry)
	_set_bs("smirk", smug)
	_set_bs("squint", squint * (1.0 - _blink_cur))
	_set_bs("mouth_wide", clampf(_jaw_cur * 0.85, 0.0, 1.0))


func _apply_aura() -> void:
	var on := _aura_cur > 0.015
	_aura_mat.set_shader_parameter(&"strength", _aura_cur)
	for sh in _aura_shells:
		sh.visible = on


func _update_cigar() -> void:
	var show_cig := cigar_on or (_lounge_w > 0.25)
	_cigar.visible = show_cig
	if not show_cig or not B.has("hand.R"):
		return
	var hx := skel.global_transform * skel.get_bone_global_pose(B["hand.R"])
	var hand_pos := hx.origin + hx.basis * Vector3(-0.012, 0.058, 0.014)
	# Unlit end (local z=0) docks cleanly into his lips on draw; +Z (lit ember at z=+0.104) ALWAYS points outward away from his face!
	var fwd := (global_basis * Vector3.BACK).normalized()       # model +Z in world (forward)
	var right := (global_basis * Vector3.LEFT).normalized()    # model -X in world (his right)
	var up := (global_basis * Vector3.UP).normalized()
	var hold_dir := (fwd * 0.72 + right * 0.58 + up * 0.24).normalized()
	var draw_dir := (fwd * 0.94 + right * 0.28 - up * 0.12).normalized()
	var aim_dir := hold_dir.lerp(draw_dir, _puff_draw).normalized()
	var mouth_dock := mouth_world() + right * 0.014 - up * 0.002
	_cigar.global_position = hand_pos.lerp(mouth_dock, _puff_draw)
	# looking_at aligns -Z toward target, so looking_at(pos - aim_dir) aligns +Z (lit ember!) strictly along aim_dir!
	_cigar.global_basis = Basis.looking_at(-aim_dir, up)
	_cigar_ember.emission_energy_multiplier = 2.0 + 1.0 * (0.5 + 0.5 * sin(_t * 4.5)) + 5.2 * _puff_ember


func _update_smoke(dt: float) -> void:
	if _smoke_mm == null:
		return
	var mm := _smoke_mm.multimesh
	# 1. Continuous thin curling wisp from the glowing cigar tip whenever cigar is out
	if _cigar.visible and _cigar_tip != null:
		_tip_smoke_t -= dt
		if _tip_smoke_t <= 0.0:
			_tip_smoke_t = 0.14 if _puff_ember > 0.2 else 0.20
			var tip_w := _cigar_tip.global_position
			var drift := Vector3(_rng.randf_range(-0.04, 0.04), _rng.randf_range(0.22, 0.34), _rng.randf_range(-0.04, 0.04))
			_spawn_smoke(tip_w, drift, 0.008, 0.055, _rng.randf_range(1.4, 2.0), 0.26 + 0.14 * _puff_ember)

	# 2. Thick billowing exhale smoke plume from his mouth during Stage 4 of a puff!
	if _puff_exhale > 0.12:
		_exhale_t -= dt
		if _exhale_t <= 0.0:
			_exhale_t = 0.075
			var fwd := (global_basis * Vector3(0.0, 0.22, 1.0)).normalized()
			var mp := mouth_world() + fwd * 0.09
			var spread := Vector3(_rng.randf_range(-0.14, 0.14), _rng.randf_range(0.08, 0.24), _rng.randf_range(-0.14, 0.14))
			var vel := fwd * _rng.randf_range(0.32, 0.58) + spread
			_spawn_smoke(mp, vel, 0.022, _rng.randf_range(0.11, 0.16), _rng.randf_range(1.8, 2.6), 0.36 * _puff_exhale)

	# 3. Integrate & upload all pooled smoke puffs in one MultiMesh draw call
	for i in SMOKE_N:
		var age := _smoke_age[i]
		var life := _smoke_life[i]
		if age >= life:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			mm.set_instance_color(i, Color(1.0, 1.0, 1.0, 0.0))
			continue
		age += dt
		_smoke_age[i] = age
		var u := clampf(age / life, 0.0, 1.0)
		var v := _smoke_v[i]
		v.x *= exp(-dt * 1.4)
		v.z *= exp(-dt * 1.4)
		v.y = lerpf(v.y, 0.28, 1.0 - exp(-dt * 1.8))
		_smoke_v[i] = v
		var p := _smoke_p[i] + v * dt + Vector3(sin(_t * 2.3 + float(i)) * 0.035 * dt, 0.0, cos(_t * 1.9 + float(i)) * 0.035 * dt)
		_smoke_p[i] = p
		var r := lerpf(_smoke_r0[i], _smoke_r1[i], sqrt(u))
		var fade := sin(minf(u / 0.18, 1.0) * PI * 0.5) * pow(1.0 - u, 1.55)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * r), p))
		mm.set_instance_color(i, Color(0.86, 0.88, 0.94, _smoke_a0[i] * fade))
