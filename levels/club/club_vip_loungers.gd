class_name ClubVipLoungers
extends Node3D
## The VIP lounge's intergalactic goth chicks lounging on Club 9's L-shaped leather couches behind Lord Caliber.
## Loads full rigged FOINT CITY folk GLTFs (vip_crescent, manta_goth, vip_siren, lilac_spider) on live Skeleton3Ds,
## poses each into a bespoke seated couch posture (crossed legs, cushion lean, four-arm spider lounge, sipping glowing VIP cocktails),
## sways smoothly to Club 9's beat, and tracks Lord Caliber / Prog with subtle head glances.

const DAIS_Y := 0.36
const SEAT_Y := 0.86            # exact VIP sofa cushion top (levels/club/level.js: vt + 0.50)
const BEAT_HZ := ClubLevel.BEAT_HZ

# [species_id, x, z, yaw, style, phase, drink_col (or null), hip_off, scale]
# West couch (facing +X): cushion x=-12.10..-11.40, z=8.3..13.0 -> hips nestled at x=-11.82
# North couch (facing -Z): cushion z=13.00..13.62, x=-11.4..-7.4 -> hips nestled at z=13.36
const SEATS: Array = [
	["vip_crescent", -11.82, 9.85,  1.48, &"cross_r_drink", 0.0, Color(0.95, 0.22, 0.85), 0.02, 1.00],
	["manta_goth",   -11.80, 11.75, 1.66, &"recline_cool",  1.7, null,                    0.00, 1.00],
	["vip_siren",    -10.15, 13.38, 2.98, &"cross_l_drink", 3.1, Color(0.18, 0.92, 1.0),  0.02, 1.00],
	["lilac_spider",  -8.45, 13.32, -2.92, &"spider_lounge", 4.6, Color(1.0, 0.56, 0.14), 0.03, 0.90],
]


class Lounger:
	var root: Node3D
	var skel: Skeleton3D
	var B := {}
	var rest_rot: Array[Quaternion] = []
	var rest_pos: Array[Vector3] = []
	var style := &""
	var phase := 0.0
	var base_yaw := 0.0
	var seat_pos := Vector3.ZERO
	var hip_rest_y := 0.86
	var hip_off := 0.02
	var scl := 1.0
	var glass: Node3D = null
	var glass_hand := "hand.R"
	var look_yaw := 0.0
	var look_pitch := 0.0


var _loungers: Array[Lounger] = []
var _light: OmniLight3D = null


func build() -> void:
	name = "ClubVipLoungers"
	for entry: Array in SEATS:
		var sid: String = entry[0]
		var path := "res://assets/folk/%s/%s.gltf" % [sid, sid]
		if not ResourceLoader.exists(path):
			push_warning("ClubVipLoungers: missing folk model " + path)
			continue
		var L := _spawn_lounger(path, Vector3(float(entry[1]), DAIS_Y, float(entry[2])), float(entry[3]), entry[4], float(entry[5]), entry[6], float(entry[7]), float(entry[8]))
		if L != null:
			_loungers.append(L)

	# Soft warm-violet VIP lounge beauty fill so all four couch loungers read crisply without shadows
	_light = OmniLight3D.new()
	_light.name = "VipCouchBeautyLight"
	_light.position = Vector3(-10.2, 2.25, 11.4)
	_light.light_color = Color(0.96, 0.72, 0.98)
	_light.light_energy = 1.45
	_light.omni_range = 5.4
	_light.omni_attenuation = 1.35
	_light.shadow_enabled = false
	add_child(_light)
	tick(0.0, 0.0)


func _spawn_lounger(path: String, pos: Vector3, yaw: float, style: StringName, phase: float, drink_col: Variant, hip_off: float, scl: float) -> Lounger:
	var scene := load(path) as PackedScene
	if scene == null:
		return null
	var inst := scene.instantiate() as Node3D
	inst.scale = Vector3.ONE * scl
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = yaw
	holder.add_child(inst)
	add_child(holder)

	var skels := inst.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return null
	var sk := skels[0] as Skeleton3D
	# Stop any auto-playing glTF walk/idle AnimationPlayer so our bespoke couch pose owns the skeleton cleanly
	for ap: Node in inst.find_children("*", "AnimationPlayer", true, false):
		(ap as AnimationPlayer).stop()
	for mi: Node in inst.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	var L := Lounger.new()
	L.root = holder
	L.skel = sk
	L.style = style
	L.phase = phase
	L.base_yaw = yaw
	L.seat_pos = pos
	L.hip_off = hip_off
	L.scl = scl
	for i in sk.get_bone_count():
		var bn := sk.get_bone_name(i)
		L.B[bn] = i
		var rl := sk.get_bone_rest(i)
		L.rest_rot.append(rl.basis.get_rotation_quaternion().normalized())
		L.rest_pos.append(rl.origin)
	if L.B.has("hips"):
		L.hip_rest_y = sk.get_bone_global_rest(L.B["hips"]).origin.y
	if drink_col is Color:
		L.glass = _make_martini(drink_col as Color)
		L.glass_hand = "hand.R" if style == &"cross_r_drink" else "hand.L"
		holder.add_child(L.glass)
	return L


static func _make_martini(liq_col: Color) -> Node3D:
	var g := Node3D.new()
	g.name = "VipMartini"
	var glass_m := StandardMaterial3D.new()
	glass_m.albedo_color = Color(0.88, 0.92, 1.0, 0.35)
	glass_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_m.roughness = 0.08
	glass_m.metallic = 0.15

	var base := CylinderMesh.new()
	base.top_radius = 0.028; base.bottom_radius = 0.032; base.height = 0.006; base.radial_segments = 10
	var b_mi := MeshInstance3D.new(); b_mi.mesh = base; b_mi.material_override = glass_m; b_mi.position.y = -0.045
	g.add_child(b_mi)

	var stem := CylinderMesh.new()
	stem.top_radius = 0.004; stem.bottom_radius = 0.004; stem.height = 0.075; stem.radial_segments = 8
	var s_mi := MeshInstance3D.new(); s_mi.mesh = stem; s_mi.material_override = glass_m; s_mi.position.y = -0.006
	g.add_child(s_mi)

	var cup := CylinderMesh.new()
	cup.top_radius = 0.046; cup.bottom_radius = 0.006; cup.height = 0.058; cup.radial_segments = 12
	var c_mi := MeshInstance3D.new(); c_mi.mesh = cup; c_mi.material_override = glass_m; c_mi.position.y = 0.058
	g.add_child(c_mi)

	# Glowing neon cocktail liquid inside the cone
	var liq := CylinderMesh.new()
	liq.top_radius = 0.036; liq.bottom_radius = 0.005; liq.height = 0.038; liq.radial_segments = 12
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = liq_col
	lmat.emission_enabled = true
	lmat.emission = liq_col
	lmat.emission_energy_multiplier = 1.65
	lmat.roughness = 0.12
	var l_mi := MeshInstance3D.new(); l_mi.mesh = liq; l_mi.material_override = lmat; l_mi.position.y = 0.052
	g.add_child(l_mi)
	return g


static func _g(sk: Skeleton3D, i: int) -> Transform3D:
	return sk.get_bone_global_pose(i)


static func _turn(L: Lounger, bn: String, axis: Vector3, ang: float) -> void:
	if absf(ang) < 1e-5 or not L.B.has(bn):
		return
	var sk := L.skel
	var i: int = L.B[bn]
	var p := sk.get_bone_parent(i)
	var pb := _g(sk, p).basis.orthonormalized() if p >= 0 else Basis.IDENTITY
	var gb := Basis(axis, ang) * _g(sk, i).basis.orthonormalized()
	sk.set_bone_pose_rotation(i, (pb.inverse() * gb).get_rotation_quaternion().normalized())


func tick(time: float, dt: float) -> void:
	var beat := sin(time * TAU * BEAT_HZ * 0.5)
	var P := Game.player
	var caliber_pos := ClubLordCaliber.STAND + Vector3(0.0, 1.05, 0.0)

	for L in _loungers:
		var sk := L.skel
		for i in sk.get_bone_count():
			sk.set_bone_pose_position(i, L.rest_pos[i])
			sk.set_bone_pose_rotation(i, L.rest_rot[i])

		var sway := sin(time * 1.15 + L.phase)
		var b_nod := sin(time * TAU * BEAT_HZ * 0.5 + L.phase)
		var sip := 0.0
		if L.glass != null:
			# Take an occasional graceful cocktail sip every ~7 seconds
			var cyc := fposmod(time + L.phase * 1.9, 7.5)
			if cyc < 2.2:
				sip = sin(clampf(cyc / 2.2, 0.0, 1.0) * PI)

		# 1. Drop hips flush onto the leather sofa cushion (SEAT_Y - DAIS_Y = 0.50 m) so glutes & boots sit grounded
		var target_hip_y := ((SEAT_Y - DAIS_Y) + L.hip_off) / maxf(L.scl, 0.1)
		if L.B.has("hips"):
			var hi: int = L.B["hips"]
			var dy := target_hip_y - L.hip_rest_y
			sk.set_bone_pose_position(hi, L.rest_pos[hi] + Vector3(0.0, dy, -0.04))

		# 2. Reclined torso & bass sway nestled against burgundy leather backrest
		var recline := -0.18 if L.style != &"spider_lounge" else -0.09
		_turn(L, "hips", Vector3.RIGHT, recline * 0.35)
		_turn(L, "spine", Vector3.RIGHT, recline * 0.45 + 0.03 * b_nod)
		_turn(L, "chest", Vector3.RIGHT, recline * 0.25 + 0.03 * sin(time * 2.0 + L.phase))
		_turn(L, "spine", Vector3.UP, 0.07 * sway)
		_turn(L, "chest", Vector3.FORWARD, 0.04 * sway)

		# 3. Seated legs (crossed or relaxed lounge — heels grounded on VIP dais!)
		match L.style:
			&"cross_r_drink":
				# Right leg crossed stylishly over left knee
				_turn(L, "thigh.L", Vector3.RIGHT, -1.38)
				_turn(L, "thigh.L", Vector3.FORWARD, -0.05)
				_turn(L, "shin.L", Vector3.RIGHT, 1.42)
				_turn(L, "foot.L", Vector3.RIGHT, 0.10)
				_turn(L, "thigh.R", Vector3.RIGHT, -1.58)
				_turn(L, "thigh.R", Vector3.FORWARD, -0.22)
				_turn(L, "thigh.R", Vector3.UP, 0.22)
				_turn(L, "shin.R", Vector3.RIGHT, 1.66 + 0.04 * beat)
				_turn(L, "foot.R", Vector3.RIGHT, 0.34)
			&"cross_l_drink":
				# Left leg crossed gracefully over right knee
				_turn(L, "thigh.R", Vector3.RIGHT, -1.38)
				_turn(L, "thigh.R", Vector3.FORWARD, 0.05)
				_turn(L, "shin.R", Vector3.RIGHT, 1.42)
				_turn(L, "foot.R", Vector3.RIGHT, 0.10)
				_turn(L, "thigh.L", Vector3.RIGHT, -1.58)
				_turn(L, "thigh.L", Vector3.FORWARD, 0.22)
				_turn(L, "thigh.L", Vector3.UP, -0.22)
				_turn(L, "shin.L", Vector3.RIGHT, 1.66 + 0.04 * beat)
				_turn(L, "foot.L", Vector3.RIGHT, 0.34)
			&"spider_lounge":
				# Four-armed lilac spider: long wine-red flared legs crossed sleekly over right knee
				_turn(L, "thigh.R", Vector3.RIGHT, -1.40)
				_turn(L, "thigh.R", Vector3.FORWARD, 0.06)
				_turn(L, "shin.R", Vector3.RIGHT, 1.44)
				_turn(L, "foot.R", Vector3.RIGHT, 0.12)
				_turn(L, "thigh.L", Vector3.RIGHT, -1.58)
				_turn(L, "thigh.L", Vector3.FORWARD, 0.20)
				_turn(L, "thigh.L", Vector3.UP, -0.20)
				_turn(L, "shin.L", Vector3.RIGHT, 1.64 + 0.04 * beat)
				_turn(L, "foot.L", Vector3.RIGHT, 0.30)
			_:
				# Confident angled VIP lounge sit (manta_goth)
				_turn(L, "thigh.L", Vector3.RIGHT, -1.38)
				_turn(L, "thigh.L", Vector3.FORWARD, -0.14)
				_turn(L, "shin.L", Vector3.RIGHT, 1.40)
				_turn(L, "thigh.R", Vector3.RIGHT, -1.34)
				_turn(L, "thigh.R", Vector3.FORWARD, 0.12)
				_turn(L, "shin.R", Vector3.RIGHT, 1.42)

		# 4. Natural lounging arms (grounded cushion hand-rests, tucked cocktail sips, 4-arm spider lounge!)
		match L.style:
			&"cross_r_drink":
				# Left hand leaning gracefully onto the leather cushion beside hip; right hand sipping magenta martini
				_turn(L, "upper_arm.L", Vector3.FORWARD, -0.34)
				_turn(L, "upper_arm.L", Vector3.RIGHT, 0.18)
				_turn(L, "forearm.L", Vector3.FORWARD, 0.24)
				_turn(L, "forearm.L", Vector3.RIGHT, -0.24)
				_turn(L, "upper_arm.R", Vector3.RIGHT, -0.34 - 0.28 * sip)
				_turn(L, "upper_arm.R", Vector3.FORWARD, -0.14)
				_turn(L, "forearm.R", Vector3.RIGHT, -1.38 - 0.36 * sip)
				_turn(L, "forearm.R", Vector3.UP, -0.26 - 0.14 * sip)
			&"cross_l_drink":
				# Right hand leaning gracefully onto the leather cushion beside hip; left hand sipping cyan martini
				_turn(L, "upper_arm.R", Vector3.FORWARD, 0.34)
				_turn(L, "upper_arm.R", Vector3.RIGHT, 0.18)
				_turn(L, "forearm.R", Vector3.FORWARD, -0.24)
				_turn(L, "forearm.R", Vector3.RIGHT, -0.24)
				_turn(L, "upper_arm.L", Vector3.RIGHT, -0.34 - 0.28 * sip)
				_turn(L, "upper_arm.L", Vector3.FORWARD, 0.14)
				_turn(L, "forearm.L", Vector3.RIGHT, -1.38 - 0.36 * sip)
				_turn(L, "forearm.L", Vector3.UP, 0.26 + 0.14 * sip)
			&"recline_cool":
				# Manta goth: arms kept low (sleeves skin tight under armpit) — left hand on cushion, right hand on thigh
				_turn(L, "upper_arm.L", Vector3.FORWARD, -0.22)
				_turn(L, "upper_arm.L", Vector3.RIGHT, 0.18)
				_turn(L, "forearm.L", Vector3.RIGHT, -0.34)
				_turn(L, "forearm.L", Vector3.FORWARD, 0.16)
				_turn(L, "upper_arm.R", Vector3.RIGHT, -0.42)
				_turn(L, "upper_arm.R", Vector3.FORWARD, -0.06)
				_turn(L, "forearm.R", Vector3.RIGHT, -0.82)
				_turn(L, "forearm.R", Vector3.UP, -0.26)
			_:
				# Four-armed lilac spider: upper right leans on cushion, upper left holds amber martini, lower pair rests coolly on knees/thighs!
				_turn(L, "upper_arm.R", Vector3.FORWARD, 0.28)
				_turn(L, "upper_arm.R", Vector3.RIGHT, 0.16)
				_turn(L, "forearm.R", Vector3.FORWARD, -0.20)
				_turn(L, "forearm.R", Vector3.RIGHT, -0.22)
				_turn(L, "upper_arm.L", Vector3.RIGHT, -0.32 - 0.26 * sip)
				_turn(L, "upper_arm.L", Vector3.FORWARD, 0.12)
				_turn(L, "forearm.L", Vector3.RIGHT, -1.32 - 0.34 * sip)
				_turn(L, "forearm.L", Vector3.UP, 0.24 + 0.12 * sip)
				# Lower spider arms resting gently along thighs/cushion, subtle beat pulse
				_turn(L, "arm2.L", Vector3.RIGHT, -0.46)
				_turn(L, "arm2.L", Vector3.UP, -0.24 + 0.04 * beat)
				_turn(L, "fore2.L", Vector3.RIGHT, -0.22)
				_turn(L, "arm2.R", Vector3.RIGHT, -0.46)
				_turn(L, "arm2.R", Vector3.UP, 0.24 - 0.04 * beat)
				_turn(L, "fore2.R", Vector3.RIGHT, -0.22)

		# 5. Subtle head tracking: mostly admiring Lord Caliber, glancing at Prog when he steps into VIP!
		var tgt := caliber_pos
		if P != null:
			var dp := Vector2(P.x - L.seat_pos.x, P.z - L.seat_pos.z).length()
			if dp < 3.6 and sin(time * 0.45 + L.phase) > 0.15:
				tgt = Vector3(P.x, P.y + 1.4, P.z)
		var local_t := L.root.global_transform.affine_inverse() * tgt
		var dy_head := local_t.y - 1.24
		var want_y := clampf(atan2(local_t.x, maxf(0.15, local_t.z)), -0.75, 0.75)
		var want_p := clampf(-atan2(dy_head, maxf(0.25, Vector2(local_t.x, local_t.z).length())), -0.25, 0.28)
		var hk := 1.0 - exp(-maxf(dt, 0.016) * 4.5)
		L.look_yaw = lerpf(L.look_yaw, want_y, hk)
		L.look_pitch = lerpf(L.look_pitch, want_p, hk)
		_turn(L, "neck", Vector3.UP, L.look_yaw * 0.35)
		_turn(L, "head", Vector3.UP, L.look_yaw * 0.65)
		_turn(L, "head", Vector3.RIGHT, L.look_pitch + 0.06 * b_nod + 0.12 * sip)
		_turn(L, "head", Vector3.FORWARD, 0.07 * sway)
		# Gentle lobe bob on manta_goth
		if L.B.has("lobe.L"):
			_turn(L, "lobe.L", Vector3.FORWARD, 0.05 * b_nod)
			_turn(L, "lobe.R", Vector3.FORWARD, -0.05 * b_nod)

		# 6. Keep glowing VIP cocktail upright right in palm!
		if L.glass != null and L.B.has(L.glass_hand):
			var hx := sk.global_transform * _g(sk, L.B[L.glass_hand])
			L.glass.global_position = hx.origin + Vector3(0.0, 0.015, 0.0)
			L.glass.global_basis = Basis.IDENTITY
