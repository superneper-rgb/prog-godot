class_name OpeningActors
extends RefCounted
## Live cast, Schleedknack hero prop, and Prog procedural pose controller for OpeningIntro: loads rigged assets/folk/ species & assets/objects/ aliens directly for deterministic cutscene animation.

## One animated character on stage (rigged folk GLTF or object GLB) with stride-synced walking, skeleton-space body acting (ClubDance.turn), and two-bone arm IK (ClubDance.two_bone).
class CastActor:
	var id := ""
	var root: Node3D
	var model: Node3D
	var skel: Skeleton3D = null
	var anim: AnimationPlayer = null
	var clip := &"idle"
	var clip_len := 1.0
	var height := 1.7
	var stride_walk := 1.1
	var stride_run := 1.85
	var radius := 0.45
	var head_bone := -1
	var neck_bone := -1
	var neck_chain: PackedInt32Array = PackedInt32Array()
	var arm_u_l := -1
	var arm_f_l := -1
	var hand_l := -1
	var arm_u_r := -1
	var arm_f_r := -1
	var hand_r := -1
	var talk_amp := 0.0
	var head_yaw := 0.0
	var head_pitch := 0.0
	var head_roll := 0.0
	var body_lean := 0.0
	var body_twist := 0.0
	var body_tilt := 0.0
	var gesture := &""
	var gesture_k := 0.0
	var time_off := 0.0
	# Distance-synced gait (set >= 0.0 while walking to plant feet cleanly with zero sliding!)
	var walk_dist := -1.0
	# When true during idle, starts from clean rest-stand frame 0.0 (suppressing idle quirks like Klorky nodding off)
	var act_stand := false
	# Skeleton-space two-bone arm IK targets (+X left, +Y up, +Z forward)
	var ik_l_on := false
	var ik_l_tgt := Vector3.ZERO
	var ik_l_pole := Vector3(0.45, -0.25, -0.28)
	var ik_r_on := false
	var ik_r_tgt := Vector3.ZERO
	var ik_r_pole := Vector3(-0.45, -0.25, -0.28)

	func set_visible(v: bool) -> void:
		root.visible = v

	func clear_act() -> void:
		act_stand = false
		walk_dist = -1.0
		body_lean = 0.0
		body_twist = 0.0
		body_tilt = 0.0
		head_yaw = 0.0
		head_pitch = 0.0
		head_roll = 0.0
		ik_l_on = false
		ik_r_on = false

	func place(pos: Vector3, yaw: float, p_clip: StringName = &"idle", rot_x: float = 0.0, rot_z: float = 0.0) -> void:
		root.position = pos
		root.rotation = Vector3(rot_x, yaw, rot_z)
		if p_clip != clip:
			set_clip(p_clip)

	func set_clip(c: StringName) -> void:
		clip = c
		if anim == null:
			return
		if anim.has_animation(c):
			var a := anim.get_animation(c)
			clip_len = maxf(a.length, 0.1)
			anim.play(c)
		elif anim.has_animation(&"idle"):
			var a := anim.get_animation(&"idle")
			clip_len = maxf(a.length, 0.1)
			anim.play(&"idle")

	func skel_to_world(p: Vector3) -> Vector3:
		if skel != null:
			return skel.global_transform * p
		return root.global_transform * p

	func world_to_skel(wp: Vector3) -> Vector3:
		if skel != null:
			return skel.global_transform.affine_inverse() * wp
		return root.global_transform.affine_inverse() * wp

	func hand_world_pos(side: String) -> Vector3:
		if skel != null:
			var b := hand_l if side == "L" else hand_r
			if b >= 0:
				var gp := skel.get_bone_global_pose(b)
				return skel.global_transform * gp.origin
		return root.global_transform * Vector3(0.32 if side == "L" else -0.32, height * 0.58, 0.25)

	func hand_world_basis(side: String) -> Basis:
		if skel != null:
			var b := hand_l if side == "L" else hand_r
			if b >= 0:
				return (skel.global_transform.basis * skel.get_bone_global_pose(b).basis).orthonormalized()
		return root.global_transform.basis.orthonormalized()

	## Deterministic animation + skeleton-space acting + two-bone arm IK (identical live and on seek).
	func update_at(t: float, speed_mul: float = 1.0) -> void:
		if not root.visible:
			return
		if anim != null and anim.assigned_animation != "":
			if act_stand and clip == &"idle":
				anim.seek(0.0, true)
			elif walk_dist >= 0.0 and (clip == &"walk" or clip == &"run"):
				var st := stride_run if clip == &"run" else stride_walk
				var phase := fposmod(walk_dist / maxf(st, 0.15), 1.0)
				anim.seek(phase * clip_len, true)
			else:
				var pos_t := fposmod((t + time_off) * speed_mul, clip_len)
				anim.seek(pos_t, true)
		if skel == null:
			return

		# 1. Clean skeleton-space torso lean/twist/tilt (uses ClubDance.turn so bone-local roll never twists meshes!)
		if absf(body_lean) > 0.002 or absf(body_twist) > 0.002 or absf(body_tilt) > 0.002:
			var has_chest := skel.find_bone("chest") >= 0
			var sp_k := 0.45 if has_chest else 0.85
			ClubDance.turn(skel, "spine", Vector3(body_lean * sp_k, body_twist * sp_k, body_tilt * sp_k))
			if has_chest:
				ClubDance.turn(skel, "chest", Vector3(body_lean * 0.55, body_twist * 0.55, body_tilt * 0.55))

		# 2. Expressive neck & head aim + talking emphasis in skeleton space
		var tb := sin(t * 24.0) * 0.08 * talk_amp
		var tr := sin(t * 15.0) * 0.045 * talk_amp
		var duck_p := 0.52 * gesture_k if gesture == &"duck" else 0.0
		if not neck_chain.is_empty():
			var n_cnt := float(neck_chain.size())
			for ni in neck_chain.size():
				var bn := skel.get_bone_name(neck_chain[ni])
				var frac := (0.62 if neck_chain.size() > 1 else 0.42) / n_cnt
				ClubDance.turn(skel, bn, Vector3((head_pitch + duck_p) * frac, head_yaw * frac, head_roll * frac))
		if head_bone >= 0:
			var h_frac := 0.38 if neck_chain.size() > 1 else 0.58
			ClubDance.turn(skel, skel.get_bone_name(head_bone), Vector3(head_pitch * h_frac + tb, head_yaw * h_frac, head_roll * h_frac + tr))

		# 3. Clean two-bone arm IK (never twists sleeves or clips torso!)
		if ik_l_on and arm_u_l >= 0 and arm_f_l >= 0 and hand_l >= 0:
			_solve_arm(arm_u_l, arm_f_l, hand_l, ik_l_tgt, ik_l_pole)
		if ik_r_on and arm_u_r >= 0 and arm_f_r >= 0 and hand_r >= 0:
			_solve_arm(arm_u_r, arm_f_r, hand_r, ik_r_tgt, ik_r_pole)

	func _solve_arm(iu: int, il: int, ie: int, target: Vector3, pole_off: Vector3) -> void:
		var sh := skel.get_bone_global_pose(iu).origin
		var el := skel.get_bone_global_pose(il).origin
		var wr := skel.get_bone_global_pose(ie).origin
		var a := sh.distance_to(el)
		var b := el.distance_to(wr)
		var max_r := maxf(0.08, a + b - 0.015)
		var min_r := absf(a - b) + 0.025
		var v := target - sh
		var d := v.length()
		var clamped := target
		if d > max_r:
			clamped = sh + v * (max_r / d)
		elif d < min_r and d > 1e-4:
			clamped = sh + v * (min_r / d)
		ClubDance.two_bone(skel, iu, il, ie, clamped, sh + pole_off)


var cast: Dictionary = {}      # key -> CastActor
var schleed: Node3D = null
var schleed_core_mat: StandardMaterial3D = null
var schleed_vent: Node3D = null
var schleed_puffs: Array[MeshInstance3D] = []
var schleed_light: OmniLight3D = null

# Prog state driven by OpeningIntro each frame, applied inside pose_player(an)
var prog_pos := Vector3.ZERO
var prog_yaw := 0.0
var prog_pitch := 0.0
var prog_mode := &"sit_bench"      # sit_bench | sit_bus | rise | step_up | walk | stand_elev | lie_bed
var prog_seat_h := 0.475           # sit_* and rise: the seat's top over prog_pos.y (prog_pos is the ground under his hips)
var prog_rise := 0.0               # rise: 0 seated .. 1 on his feet, SEAT_FEET ahead of where he sat
var prog_step := 0.0               # step_up: 0 at the foot of the step .. 1 standing on it
var prog_step_h := 0.32            # step_up: how high the step is ...
var prog_step_edge := 0.48         # ... and how far ahead of prog_pos its edge is
var prog_walk_v := 0.0
var prog_head_yaw := 0.0
var prog_head_pitch := 0.0
var prog_exhale := 0.0
var prog_tuck := 0.0      # the lift stand: his arms held in against his sides (a full car), 0..1
var prog_cig: Node3D = null
var prog_cig_ember: MeshInstance3D = null
var prog_cig_on := false
var prog_reach: Array[Reach] = [Reach.new(), Reach.new()]      # what each hand is doing this frame: 0 left, 1 right
var prog_walk_look := Vector2.ZERO      # walking: his head turned (x, to his left) and tipped (y, down) on top of the gait


func build(sets: OpeningSets) -> void:
	# ---- Act 1: Owner (cyclops) + Klorky (couch_worm) + Schleedknack prop ----
	_spawn_folk("owner", "cyclops", sets.station_root, 0.1)
	_spawn_folk("klorky", "couch_worm", sets.station_root, 1.3)
	_build_schleedknack(sets.station_root)

	# ---- Act 2C: Apathetic lobby clerk behind cracked glass ----
	var clerk := _spawn_folk("lobby_clerk", "binocular", sets.street_lobby_root, 0.4)
	clerk.place(Vector3(2.95, 0.55, -9.1), -PI * 0.5, &"idle")

	# ---- Act 3: Elevator riders & hallway chaos cast (NEVER using disguised / Sambo!) ----
	var elev_folk := [
		["twohead", "twohead", 0.0],
		["cone", "cone", 0.5],
		["veg_granny", "veg_granny", 1.1],
		["slime", "slime", 0.2],
		["fish_biker", "fish_biker", 0.8],
		["brainjar", "brainjar", 1.7],
		["snakeneck", "snakeneck", 0.3],
		["cyclops_gamer", "cyclops_gamer", 1.4],
		["lilac_spider", "lilac_spider", 0.6],
		["manta_maid", "manta_maid", 1.2],
		["grinbuddy", "grinbuddy", 0.0],
		["cratebot", "cratebot", 0.9],
		["fishbowl", "fishbowl", 0.4],
		["hole_chest", "hole_chest", 1.0],
		["naga", "naga", 0.7],
		["mop_fringe", "mop_fringe", 1.5],
		["conehat", "conehat", 0.2],
		["jelly_drill", "jelly_drill", 0.9],
		["heart_tech", "heart_tech", 0.5],
		["arch_legs", "arch_legs", 0.0],
		["mechanic", "mechanic", 1.1],
		["bean_clock", "bean_clock", 0.3],
		["hotdog", "hotdog", 0.8],
		["tvbot", "tvbot", 1.3],
		["ufo", "ufo", 0.6],
		["blob", "blob", 0.4],
	]
	for e: Array in elev_folk:
		var a := _spawn_folk(String(e[0]), String(e[1]), sets.elevator_root, float(e[2]))
		a.set_visible(false)

	# Non-folk iconic enemies/aliens for Floors 15 & 22
	_spawn_obj("gray_a", "res://assets/objects/gray_buttonman.glb", sets.elevator_root, 1.55)
	_spawn_obj("gray_b", "res://assets/objects/gray_tommy.glb", sets.elevator_root, 1.55)
	_spawn_obj("green_punk", "res://assets/objects/green_alien_punk.glb", sets.elevator_root, 1.50)
	_spawn_obj("crawler", "res://assets/objects/enemy_crawler.glb", sets.elevator_root, 1.15)
	for k: String in ["gray_a", "gray_b", "green_punk", "crawler"]:
		if cast.has(k):
			(cast[k] as CastActor).set_visible(false)

	# Prog's damp Act 1 cigarette prop
	prog_cig = Node3D.new()
	prog_cig.name = "ProgBenchCig"
	sets.station_root.add_child(prog_cig)
	OpeningSets._cyl(prog_cig, 0.005, 0.005, 0.03, Vector3(0.0, 0.015, 0.0), OpeningSets._mat(0xd8a060, 0.9), 8, false)
	OpeningSets._cyl(prog_cig, 0.0048, 0.0048, 0.065, Vector3(0.0, 0.06, 0.0), OpeningSets._mat(0xedeae2, 0.9), 8, false)
	prog_cig_ember = OpeningSets._cyl(prog_cig, 0.0052, 0.0052, 0.008, Vector3(0.0, 0.094, 0.0), OpeningSets._emissive(0xff5218, 3.8), 8, false)
	prog_cig.scale = Vector3.ONE * 1.45
	prog_cig.visible = false


func _spawn_folk(key: String, species: String, par: Node3D, off: float) -> CastActor:
	var a := CastActor.new()
	a.id = key
	a.time_off = off
	a.root = Node3D.new()
	a.root.name = "Actor_" + key
	par.add_child(a.root)
	var path := FolkSkin.model_path(species)
	if ResourceLoader.exists(path):
		var sc: Node3D = (load(path) as PackedScene).instantiate()
		a.root.add_child(sc)
		a.model = sc
		var sks := sc.find_children("*", "Skeleton3D", true, false)
		if not sks.is_empty():
			a.skel = sks[0] as Skeleton3D
			_bind_bones(a)
		var aps := sc.find_children("*", "AnimationPlayer", true, false)
		if not aps.is_empty():
			a.anim = aps[0] as AnimationPlayer
			a.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			a.set_clip(&"idle")
	if FileAccess.file_exists(FolkSkin.meta_path(species)):
		var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(FolkSkin.meta_path(species)))
		if info is Dictionary:
			a.height = float(info.get("height", 1.7))
			a.stride_walk = float(info.get("stride_walk", 1.1))
			a.stride_run = float(info.get("stride_run", 1.85))
			a.radius = float(info.get("radius", 0.45))
	cast[key] = a
	return a


func _spawn_obj(key: String, glb_path: String, par: Node3D, h: float) -> CastActor:
	var a := CastActor.new()
	a.id = key
	a.height = h
	a.root = Node3D.new()
	a.root.name = "Obj_" + key
	par.add_child(a.root)
	if ResourceLoader.exists(glb_path):
		var sc: Node3D = (load(glb_path) as PackedScene).instantiate()
		a.root.add_child(sc)
		a.model = sc
		var sks := sc.find_children("*", "Skeleton3D", true, false)
		if not sks.is_empty():
			a.skel = sks[0] as Skeleton3D
			_bind_bones(a)
		var aps := sc.find_children("*", "AnimationPlayer", true, false)
		if not aps.is_empty():
			a.anim = aps[0] as AnimationPlayer
			a.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			a.set_clip(&"idle")
	cast[key] = a
	return a


static func _bind_bones(a: CastActor) -> void:
	var sk := a.skel
	a.head_bone = sk.find_bone("head")
	a.neck_bone = sk.find_bone("neck")
	a.neck_chain = PackedInt32Array()
	for n_name: String in ["neck", "neck1", "neck2", "neck3"]:
		var ni := sk.find_bone(n_name)
		if ni >= 0:
			a.neck_chain.append(ni)
	a.arm_u_l = sk.find_bone("upper_arm.L")
	a.arm_f_l = sk.find_bone("forearm.L")
	a.hand_l = sk.find_bone("hand.L")
	a.arm_u_r = sk.find_bone("upper_arm.R")
	a.arm_f_r = sk.find_bone("forearm.R")
	a.hand_r = sk.find_bone("hand.R")
	# Fallback substring lookup for non-folk object GLBs
	if a.head_bone < 0:
		for i in sk.get_bone_count():
			var bn := sk.get_bone_name(i).to_lower()
			if a.head_bone < 0 and (bn == "head" or bn.begins_with("head")):
				a.head_bone = i
			elif a.neck_bone < 0 and (bn == "neck" or bn.begins_with("neck")):
				a.neck_bone = i
				a.neck_chain.append(i)


## Owner's personal Schleedknack: handheld biomechanical gadget sized to fit Owner's real hands (+X left grip, -X right grip), glowing core dome, crooked blue GOINT batteries in front-left bay, and pulsing side VENT emitting smooth green shorkle vapor puffs.
func _build_schleedknack(par: Node3D) -> void:
	schleed = Node3D.new()
	schleed.name = "PersonalSchleedknack"
	par.add_child(schleed)
	var casing := OpeningSets._mat(0x322d40, 0.42, 0.38, 0.6)
	var rib_m := OpeningSets._mat(0x584968, 0.46, 0.28, 0.55)
	var grip_m := OpeningSets._mat(0x1b1922, 0.78, 0.15, 0.35)
	var flesh_gasket := OpeningSets._mat(0x9a425c, 0.34, 0.0, 0.65)
	schleed_core_mat = OpeningSets._emissive(0x88ff44, 1.85)
	# Compact chunky handheld chassis (width 0.24m so Owner's hands clamp directly onto side grips at x = ±0.135)
	OpeningSets._box(schleed, Vector3(0.22, 0.13, 0.19), Vector3.ZERO, casing, false)
	for rz: float in [-0.065, 0.0, 0.065]:
		OpeningSets._box(schleed, Vector3(0.24, 0.145, 0.026), Vector3(0.0, 0.0, rz), rib_m, false)
	# Left & right rubberized vertical grip handles where Owner's hands clasp!
	for sx: float in [-0.132, 0.132]:
		OpeningSets._cyl(schleed, 0.024, 0.024, 0.135, Vector3(sx, -0.005, -0.01), grip_m, 10, false)
		OpeningSets._box(schleed, Vector3(0.036, 0.022, 0.042), Vector3(sx * 0.88, 0.055, -0.01), rib_m, false)
		OpeningSets._box(schleed, Vector3(0.036, 0.022, 0.042), Vector3(sx * 0.88, -0.062, -0.01), rib_m, false)
	# Glowing bio-core dome on top + fleshy gasket collar
	var core_sph := SphereMesh.new()
	core_sph.radius = 0.056
	core_sph.height = 0.105
	core_sph.radial_segments = 14
	core_sph.rings = 8
	var core_mi := MeshInstance3D.new()
	core_mi.mesh = core_sph
	core_mi.material_override = schleed_core_mat
	core_mi.position = Vector3(0.0, 0.088, 0.0)
	core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	schleed.add_child(core_mi)
	OpeningSets._cyl(schleed, 0.072, 0.078, 0.032, Vector3(0.0, 0.064, 0.0), flesh_gasket, 12, false)
	# Two crooked bright-blue GOINT AA batteries jammed sloppily out the front-left battery bay (+Z, -X)
	var goint_blue := OpeningSets._emissive(0x2496ff, 1.85)
	var goint_band := OpeningSets._mat(0x102848, 0.4, 0.2, 0.6)
	var cap_gold := OpeningSets._mat(0xe6b640, 0.24, 0.8, 0.88)
	for bi in 2:
		var bat := Node3D.new()
		bat.position = Vector3(-0.072 - float(bi) * 0.022, 0.025 - float(bi) * 0.046, 0.105 + float(bi) * 0.012)
		bat.rotation = Vector3(PI * 0.44 + (0.18 if bi == 0 else -0.14), -0.28 + float(bi) * 0.24, 0.14 * (1.0 if bi == 0 else -1.0))
		schleed.add_child(bat)
		OpeningSets._cyl(bat, 0.021, 0.021, 0.095, Vector3.ZERO, goint_blue, 10, false)
		OpeningSets._cyl(bat, 0.022, 0.022, 0.028, Vector3(0.0, -0.01, 0.0), goint_band, 10, false)
		OpeningSets._cyl(bat, 0.014, 0.014, 0.014, Vector3(0.0, 0.052, 0.0), cap_gold, 10, false)
	# Articulated louvered VENT (+Z, +X front-right nozzle — visibly SHORKLES!)
	schleed_vent = Node3D.new()
	schleed_vent.position = Vector3(0.068, 0.004, 0.105)
	schleed.add_child(schleed_vent)
	OpeningSets._box(schleed_vent, Vector3(0.088, 0.085, 0.038), Vector3.ZERO, flesh_gasket, false)
	for li in 3:
		var fin := OpeningSets._box(schleed_vent, Vector3(0.076, 0.012, 0.026), Vector3(0.0, -0.024 + float(li) * 0.024, 0.018), rib_m, false)
		fin.rotation.x = 0.35
	# Organic billowing shorkle vapor puffs emitted forward-out from the VENT
	schleed_puffs.clear()
	var puff_mesh := SphereMesh.new()
	puff_mesh.radius = 0.042
	puff_mesh.height = 0.084
	puff_mesh.radial_segments = 10
	puff_mesh.rings = 6
	var puff_mat := OpeningSets._emissive(0x76ff5c, 0.95, 0.34)
	puff_mat.roughness = 0.9
	for pi in 8:
		var p := MeshInstance3D.new()
		p.mesh = puff_mesh
		p.material_override = puff_mat
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visible = false
		schleed_vent.add_child(p)
		schleed_puffs.append(p)
	schleed_light = OpeningSets._omni(schleed, 0x80ff52, 0.75, 2.2, Vector3(0.04, 0.12, 0.16), false)
	OpeningSets._omni(schleed, 0x6cb8ff, 0.65, 1.6, Vector3(-0.16, 0.06, 0.22), false)


## Animate the Schleedknack locked directly to Owner's solved hand transform; shorkle_amt 0..1 drives wet vent spasms & sputtering vapor.
func update_schleed_xform(t: float, shorkle_amt: float, world_pos: Vector3, world_basis: Basis) -> void:
	if schleed == null:
		return
	var jit := shorkle_amt * 0.012
	var jpos := Vector3(sin(t * 53.0) * jit, cos(t * 61.0) * jit, sin(t * 47.0) * jit)
	var jrot := Basis.from_euler(Vector3(sin(t * 39.0) * 0.09 * shorkle_amt, 0.0, cos(t * 44.0) * 0.10 * shorkle_amt))
	schleed.global_transform = Transform3D((world_basis * jrot).orthonormalized(), world_pos + jpos)
	var pulse := 1.5 + 0.5 * sin(t * 5.0) + shorkle_amt * (2.0 * absf(sin(t * 28.0)))
	schleed_core_mat.emission_energy_multiplier = pulse
	schleed_light.light_energy = 0.75 + shorkle_amt * 1.9 * absf(sin(t * 24.0))
	schleed_vent.scale = Vector3(1.0 + shorkle_amt * 0.22 * sin(t * 29.0), 1.0 + shorkle_amt * 0.24 * absf(sin(t * 32.0)), 1.0 + shorkle_amt * 0.35 * absf(sin(t * 35.0)))
	const P_OFF := [0.0, 0.19, 0.31, 0.48, 0.57, 0.73, 0.84, 0.92]
	const P_SX := [-0.04, 0.05, -0.02, 0.06, -0.05, 0.03, -0.03, 0.04]
	for i in schleed_puffs.size():
		var p := schleed_puffs[i]
		if shorkle_amt < 0.08:
			p.visible = false
			continue
		var cyc := fposmod(t * (2.6 + float(i % 3) * 0.55) + float(P_OFF[i]), 1.0)
		p.visible = true
		var puff_z := 0.03 + pow(cyc, 0.78) * 0.28
		var puff_y := 0.01 + cyc * 0.14 + sin(t * 9.0 + float(i) * 1.7) * 0.025 * cyc
		var puff_x := float(P_SX[i]) * (0.4 + cyc * 1.6) + cos(t * 7.0 + float(i)) * 0.018 * cyc
		p.position = Vector3(puff_x, puff_y, puff_z)
		var env := sin(cyc * PI) * (0.55 + 0.95 * cyc) * shorkle_amt
		p.scale = Vector3(1.15, 0.88, 1.05) * maxf(0.01, env)


func hide_elevator_cast() -> void:
	for k: String in cast:
		if k != "owner" and k != "klorky" and k != "lobby_clerk":
			(cast[k] as CastActor).set_visible(false)


func actor(key: String) -> CastActor:
	return cast.get(key) as CastActor


# ==============================================================================
# Prog's Procedural Pose Hook (runs inside Animator.update + actor placement in pose_player)
# ==============================================================================

var _prog_t := 0.0
var _hooked: Animator = null


func attach_prog(an: Animator) -> void:
	if _hooked == an:
		return
	detach_prog()
	if an != null:
		_hooked = an
		an.pose_hook = _prog_pose_hook
		_hand_rig = [_measure_hand(an, 0), _measure_hand(an, 1)]


func detach_prog() -> void:
	if _hooked != null and is_instance_valid(_hooked):
		_hooked.pose_hook = Callable()
	_hooked = null


func _prog_pose_hook(an: Animator) -> void:
	var t := _prog_t
	if prog_mode == &"sit_bench" or prog_mode == &"sit_bus":
		_pose_seated(an, t, 0.0)
	elif prog_mode == &"rise":
		_pose_seated(an, t, prog_rise)
	elif prog_mode == &"step_up":
		_pose_step(an, prog_step)
	elif prog_mode == &"walk":
		var hi := Animator.KEYS.find(&"head")
		if hi >= 0:
			an.pose[hi] += Vector3(prog_walk_look.y, prog_walk_look.x, 0.0)
	elif prog_mode == &"stand_elev":
		var breath := sin(t * 1.8) * 0.014
		var ex := prog_exhale
		_set_pose(an, &"thighL", Vector3.ZERO)
		_set_pose(an, &"thighR", Vector3.ZERO)
		_set_pose(an, &"shinL", Vector3.ZERO)
		_set_pose(an, &"shinR", Vector3.ZERO)
		_set_pose(an, &"spine1", Vector3(0.04 + 0.08 * ex + breath, 0.0, 0.0))
		_set_pose(an, &"spine2", Vector3(0.05 + 0.09 * ex + breath, 0.0, 0.0))
		_set_pose(an, &"head", Vector3(prog_head_pitch + 0.14 * ex, prog_head_yaw, 0.0))
		var tk := prog_tuck      # (measured from above: 1.13 m across the hands as he stands, 0.95 m tucked)
		_set_pose(an, &"upper_armL", Vector3(0.05 + 0.05 * tk, 0.0, -0.14 - 0.40 * tk))
		_set_pose(an, &"upper_armR", Vector3(0.05 + 0.05 * tk, 0.0, 0.14 + 0.40 * tk))
		_set_pose(an, &"forearmL", Vector3(-0.14 - 0.15 * tk, 0.0, 0.0))
		_set_pose(an, &"forearmR", Vector3(-0.14 - 0.15 * tk, 0.0, 0.0))
	elif prog_mode == &"lie_bed":
		_set_pose(an, &"thighL", Vector3(0.08, 0.0, -0.08))
		_set_pose(an, &"thighR", Vector3(-0.04, 0.0, 0.08))
		_set_pose(an, &"shinL", Vector3(0.12, 0.0, 0.0))
		_set_pose(an, &"shinR", Vector3(0.06, 0.0, 0.0))
		_set_pose(an, &"upper_armL", Vector3(-0.18, 0.0, -0.35))
		_set_pose(an, &"upper_armR", Vector3(-0.12, 0.0, 0.28))
		_set_pose(an, &"head", Vector3(0.1, 0.15, 0.08))


func pose_prog(an: Animator, t: float) -> void:
	_prog_t = t
	attach_prog(an)
	var A := an.actor
	A.visible = true
	var piv := an.B.pivot * an.B.scale
	var seated := prog_mode == &"sit_bench" or prog_mode == &"sit_bus" or prog_mode == &"rise"
	if seated or prog_mode == &"step_up":
		# the hips are where the pose put them (_rise_hip / _step_at): ahead of prog_pos along his facing, and over its ground
		var rise_k := prog_rise if prog_mode == &"rise" else 0.0
		var hip := _rise_hip(rise_k) if seated else _step_at(prog_step).hip
		# (as getting up hands over to the animator's stand, so does the height: its pose carries its own pelvis offset under an origin `piv` up)
		var ay := lerpf(hip.y + HIP_DROP, piv, _rise_handover(rise_k)) if seated else hip.y + HIP_DROP
		A.position = prog_pos + Vector3(sin(prog_yaw) * hip.x, ay, cos(prog_yaw) * hip.x)
		A.rotation = Vector3(0.0, prog_yaw, 0.0)
		if prog_cig != null:
			prog_cig.visible = prog_cig_on
			if prog_cig_on and an.by_key.has(&"handR"):
				var hp := an.bone_world_pos(an.by_key[&"handR"].bone)
				prog_cig.global_position = hp + Vector3(0.0, 0.02, 0.05)
				prog_cig.rotation = Vector3(0.35, prog_yaw, -0.4)
				prog_cig_ember.scale = Vector3.ONE * (0.9 + 0.25 * sin(t * 4.0))
			if not seated:
				prog_cig.visible = false
	elif prog_mode == &"stand_elev":
		A.position = Vector3(prog_pos.x, prog_pos.y + piv - 0.02 * prog_exhale, prog_pos.z)
		A.rotation = Vector3(0.0, prog_yaw, 0.0)
		# his feet on the floor: this pose straightens the legs under a pelvis the idle carries for bent ones, which left him hanging 8 cm over it
		var fl_rec: Animator.BoneRec = an.by_key.get(&"footL")
		var fr_rec: Animator.BoneRec = an.by_key.get(&"footR")
		if fl_rec != null and fr_rec != null:
			var low := minf(an.bone_world_pos(fl_rec.bone).y, an.bone_world_pos(fr_rec.bone).y)
			A.position.y -= clampf(low - (prog_pos.y + ANKLE), -0.2, 0.2)
		if prog_cig != null:
			prog_cig.visible = false
	elif prog_mode == &"lie_bed":
		A.position = Vector3(prog_pos.x, prog_pos.y, prog_pos.z)
		A.rotation = Vector3(prog_pitch, prog_yaw, 0.0)
		if prog_cig != null:
			prog_cig.visible = false
	else:
		A.position = Vector3(prog_pos.x, prog_pos.y + piv, prog_pos.z)
		A.rotation = Vector3(0.0, prog_yaw, 0.0)
		if prog_cig != null:
			prog_cig.visible = false
	_pose_hands(an)


# ---- Prog's legs by measurement (player/animator.gd, Prog's build at scale 1, in the plane he bends them in; taken from the animator's own stand on the pavement) ----
const HIP_DROP := 0.090       # the hip joints under the actor's origin, with no pelvis offset (an.py)
const LEG_L1 := 0.340         # hip to knee
const LEG_L2 := 0.300         # knee to ankle
const ANKLE := 0.117          # the ankle joint over the ground of a foot standing flat
const STAND_HIP := 0.755      # the hip joints over the ground when he stands
const SEAT_THIGH := 0.10      # from a seat's top to the hip joints of him sitting on it
const SEAT_FEET := 0.36       # how far ahead of his hips his feet are planted when he sits
const FOOT_FLAT := 0.0        # the foot's own turn that lays the sole level once the leg's turn is taken out


## Where his hip joints are while he sits (k = 0), gets up, and stands (k = 1): x ahead of the seat point (prog_pos), y over its ground.
## The weight goes forward over the feet first, then up.
func _rise_hip(k: float) -> Vector2:
	return Vector2(SEAT_FEET * Cutscene.ease_(Cutscene.seg(k, 0.0, 0.8)), lerpf(prog_seat_h + SEAT_THIGH, STAND_HIP, Cutscene.ease_(Cutscene.seg(k, 0.22, 1.0))))


## How far getting up has handed over to the animator's own standing pose (the last fifth of it).
static func _rise_handover(k: float) -> float:
	return Cutscene.ease_(Cutscene.seg(k, 0.8, 1.0))


## Sitting (k = 0), getting up (0..1), on his feet (1). His feet stay where they were planted, SEAT_FEET ahead of the seat, and the legs are solved onto them (_leg_to),
## so nothing slides and no seat or floor is sunk into (2026-12-02: the old fixed pose sat him 14 cm into the bench with his feet under the pavement, and standing
## up was a cut). The last fifth blends into the animator's own standing pose, so the walk that follows starts from exactly that.
func _pose_seated(an: Animator, t: float, k: float) -> void:
	var breath := sin(t * 1.9) * 0.018
	var hip := _rise_hip(k)
	var up := Cutscene.ease_(Cutscene.seg(k, 0.15, 0.95))
	var sit := 1.0 - up
	var tilt := 0.88 * sit                                       # sitting, the pelvis is rolled back and the spine bends forward over it (AptWakeup's split: the shorts bend with the thighs)
	var lean := 0.42 * sin(PI * Cutscene.seg(k, 0.0, 0.9))      # getting up, he leans out over his feet first
	var w := _rise_handover(k)                                  # ... and hands over to the animator's standing pose at the end
	_mix(an, &"pelvis", Vector3(-tilt, 0.0, 0.0), w)
	_mix(an, &"spine1", Vector3(0.55 * tilt + 0.16 * sit + 0.5 * lean + breath, 0.0, 0.0), w)
	_mix(an, &"spine2", Vector3(0.45 * tilt + 0.12 * sit + 0.3 * lean + breath, 0.0, 0.0), w)
	_mix(an, &"chest", Vector3(0.06 * sit + 0.2 * lean, 0.0, 0.0), w)
	_mix(an, &"head", Vector3(prog_head_pitch + 0.06 * sit - 0.75 * lean, prog_head_yaw, sin(t * 0.6) * 0.02 * sit), w)
	var aw := Cutscene.ease_(Cutscene.seg(k, 0.4, 1.0))
	var push := sin(PI * Cutscene.seg(k, 0.0, 0.6))             # the hands press on the knees as the weight comes forward
	_mix(an, &"upper_armL", Vector3(-0.48 - 0.16 * push, 0.0, -0.18), aw)
	_mix(an, &"forearmL", Vector3(-0.72 + 0.25 * push, 0.0, 0.22), aw)
	_mix(an, &"upper_armR", Vector3((-0.56 if prog_cig_on else -0.48) - 0.16 * push, 0.0, 0.18), aw)
	_mix(an, &"forearmR", Vector3((-0.88 if prog_cig_on else -0.72) + 0.25 * push, 0.0, -0.22), aw)
	for sd in 2:
		_leg_to(an, sd, SEAT_FEET - hip.x, hip.y - ANKLE, -tilt, 0.07 * sit, w)
	an.py *= w


## The hips and both soles at one moment of a step up.
class StepPose:
	var hip := Vector2.ZERO        # ahead of the start point, over the lower ground
	var foot_l := Vector2.ZERO     # each ankle's ground point: ahead, and how high the sole is
	var foot_r := Vector2.ZERO


## Stepping up onto something prog_step_h high whose edge is prog_step_edge ahead (the bus's floor from the pavement). The right foot goes up first, the hips climb
## over it, the left follows and lands a short pace further on. Both feet clear the edge on the way.
func _step_at(k: float) -> StepPose:
	var h := prog_step_h
	var r_land := prog_step_edge + 0.24
	var l_land := r_land + 0.23
	var sp := StepPose.new()
	var ur := Cutscene.seg(k, 0.04, 0.38)
	sp.foot_r = Vector2(r_land * Cutscene.ease_(ur), h * Cutscene.ease_(Cutscene.seg(ur, 0.0, 0.45)) + 0.10 * sin(PI * ur))
	var ul := Cutscene.seg(k, 0.48, 0.90)
	sp.foot_l = Vector2(l_land * Cutscene.ease_(ul), h * Cutscene.ease_(Cutscene.seg(ul, 0.0, 0.45)) + 0.09 * sin(PI * ul))
	var dip := 0.075 * sin(PI * Cutscene.seg(k, 0.04, 0.5)) + 0.02 * Cutscene.seg(k, 0.5, 1.0)      # (he ends with his feet a pace apart, so a touch lower than a stand)
	sp.hip = Vector2((r_land + l_land) * 0.5 * k * k * (3.0 - 2.0 * k), STAND_HIP - dip + h * Cutscene.ease_(Cutscene.seg(k, 0.36, 0.82)))
	return sp


## The step up as a pose: the legs solved onto _step_at's feet, the body leaning into the climb. k = 1 is how he then stands inside the bus.
func _pose_step(an: Animator, k: float) -> void:
	var sp := _step_at(k)
	var lean := 0.22 * sin(PI * Cutscene.seg(k, 0.12, 0.85))
	_mix(an, &"pelvis", Vector3.ZERO, 0.0)
	_mix(an, &"spine1", Vector3(0.05 + 0.6 * lean, 0.0, 0.0), 0.0)
	_mix(an, &"spine2", Vector3(0.05 + 0.3 * lean, 0.0, 0.0), 0.0)
	_mix(an, &"head", Vector3(prog_head_pitch - 0.5 * lean, prog_head_yaw, 0.0), 0.0)
	_leg_to(an, 0, sp.foot_l.x - sp.hip.x, sp.hip.y - sp.foot_l.y - ANKLE, 0.0, 0.0, 0.0)
	_leg_to(an, 1, sp.foot_r.x - sp.hip.x, sp.hip.y - sp.foot_r.y - ANKLE, 0.0, 0.0, 0.0)
	an.py = Vector3.ZERO


## One leg (0 left, 1 right) bent so its ankle is `ahead` in front of and `below` under its hip joint, in the plane he faces along. pelvis_x is the pelvis's own
## lean (the thigh is posed on top of it), splay opens the knee outward, and the result is mixed w of the way back to the animator's pose. A leg too short to
## reach lifts its heel: the ankle comes up the line to the hip and the foot tips onto its toes.
func _leg_to(an: Animator, side: int, ahead: float, below: float, pelvis_x: float, splay: float, w: float) -> void:
	var reach := LEG_L1 + LEG_L2 - 0.002
	var d := Vector2(ahead, below).length()
	var tip := 0.0
	if d > reach:
		tip = (d - reach) * 4.0
		d = reach
	d = maxf(d, 0.14)
	var at_hip := acos(clampf((LEG_L1 * LEG_L1 + d * d - LEG_L2 * LEG_L2) / (2.0 * LEG_L1 * d), -1.0, 1.0))
	var bend := PI - acos(clampf((LEG_L1 * LEG_L1 + LEG_L2 * LEG_L2 - d * d) / (2.0 * LEG_L1 * LEG_L2), -1.0, 1.0))
	var th := atan2(ahead, below) + at_hip      # the thigh, forward of straight down
	var left := side == 0
	_mix(an, &"thighL" if left else &"thighR", Vector3(-th - pelvis_x, 0.0, splay if left else -splay), w)
	_mix(an, &"shinL" if left else &"shinR", Vector3(bend, 0.0, 0.0), w)
	_mix(an, &"footL" if left else &"footR", Vector3(th - bend + tip + FOOT_FLAT, 0.0, 0.0), w)


## Sets one bone's pose, w of the way back to what the animator had there (0: all ours).
static func _mix(an: Animator, key: StringName, v: Vector3, w: float) -> void:
	var i := Animator.KEYS.find(key)
	if i >= 0:
		an.pose[i] = v.lerp(an.pose[i], w)


static func _set_pose(an: Animator, key: StringName, v: Vector3) -> void:
	var i := Animator.KEYS.find(key)
	if i >= 0:
		an.pose[i] = v


# ==============================================================================
# Prog's hands at work: a door pushed, a button pressed, a knob turned
# ==============================================================================

## What one hand is doing this frame. The intro sets it every frame (frame_reset() first); it is solved in pose_prog once the body is placed: the animator's own
## two-bone arm IK takes the wrist there, then the wrist is turned and the fingers set. (cutscenes/hand_pose.gd is not used: it curls fingers about their bones'
## X and takes the right palm to be on the hand bone's +X, and Prog's rig, hands modelled half closed, hinges its fingers about Z with that palm on -X. _measure_hand
## reads all of that off the skeleton instead.)
class Reach:
	var w := 0.0                     # 0: the arm is the animator's .. 1: the hand is on `at`
	var kind := &"palm"              # &"palm": the palm lies on `at` .. &"tip": the index fingertip is on it .. &"grip": the hand is closed round it
	var at := Vector3.ZERO           # in the world
	var face := Vector3.FORWARD      # where the palm faces (palm, grip), or where the finger points (tip)
	var up := Vector3.UP             # where the fingers point (palm, grip), or where the back of the hand faces (tip)
	var fingers := &""               # FINGER_POSES; &"": as the model has them
	var fw := 0.0                    # how far the fingers have gone to that pose
	var elbow := Vector3.ZERO        # which way the elbow goes, in his own frame; ZERO: down and a little out and back

	func clear() -> void:
		w = 0.0
		fw = 0.0
		fingers = &""
		elbow = Vector3.ZERO

	## the palm flat on a surface point, facing into it, fingers pointing along `fingers_to`
	func palm_on(k: float, p: Vector3, into: Vector3, fingers_to: Vector3) -> void:
		w = k
		fw = k
		kind = &"palm"
		at = p
		face = into
		up = fingers_to
		fingers = &"flat"

	## the index fingertip on a point, the finger pointing along `along`
	func tip_on(k: float, p: Vector3, along: Vector3) -> void:
		w = k
		fw = k
		kind = &"tip"
		at = p
		face = along
		up = Vector3.UP
		fingers = &"point"

	## the hand closed round a knob, the palm facing into the door it is on
	func grip_on(k: float, p: Vector3, into: Vector3, fingers_to: Vector3) -> void:
		w = k
		fw = k
		kind = &"grip"
		at = p
		face = into
		up = fingers_to
		fingers = &"knob"


## One hand as it is built: its bones, which side of the hand bone the palm is on, and each finger joint's hinge and how far the model already has it bent.
class HandRig:
	var hand := -1
	var palm_x := 1.0                       # the palm is on this side of the hand bone's X
	var bones := PackedInt32Array()         # finger * 3 + joint: index, middle, ring, pinky
	var rests: Array[Quaternion] = []
	var axes := PackedVector3Array()        # each joint's hinge in its own frame: a positive turn curls it toward the palm
	var curl0 := PackedFloat32Array()       # the bend it has in the rest pose


## finger curls, 0 = straight: [knuckle, middle, tip] for the index, middle, ring and little finger (the thumb stays as modelled)
const FINGER_POSES := {
	&"flat": [[0.10, 0.10, 0.06], [0.06, 0.08, 0.05], [0.10, 0.10, 0.06], [0.16, 0.14, 0.08]],
	&"point": [[0.06, 0.08, 0.05], [1.25, 1.35, 0.90], [1.30, 1.35, 0.90], [1.30, 1.30, 0.85]],
	&"knob": [[0.70, 0.80, 0.55], [0.75, 0.85, 0.60], [0.80, 0.90, 0.60], [0.85, 0.90, 0.60]],
}
# from the wrist, in the hand bone's frame with x toward the palm: the middle of the palm, a knob held in it, and the tip of a pointing index finger
const PALM_AT := Vector3(0.034, 0.075, 0.0)
const GRIP_AT := Vector3(0.055, 0.08, 0.0)
const TIP_AT := Vector3(0.012, 0.222, 0.044)

var _hand_rig: Array[HandRig] = [null, null]


## Both hands free, the head on the gait: before each frame is staged.
func frame_reset() -> void:
	prog_reach[0].clear()
	prog_reach[1].clear()
	prog_walk_look = Vector2.ZERO


static func _measure_hand(an: Animator, sd: int) -> HandRig:
	var side := "R" if sd == 1 else "L"
	var hrec: Animator.BoneRec = an.by_key.get(StringName("hand" + side))
	if hrec == null:
		return null
	var sk := an.skel
	var hr := HandRig.new()
	hr.hand = hrec.bone
	var hb := sk.get_bone_global_rest(hr.hand).basis.orthonormalized()
	var toward := 0.0
	for f: String in ["index", "middle", "ring", "pinky"]:
		var recs: Array[Animator.BoneRec] = []
		for j in 3:
			recs.append(an.by_key.get(StringName("%s_0%d%s" % [f, j + 1, side])))
		if recs.has(null):
			return null
		var p0 := sk.get_bone_global_rest(recs[0].bone).origin
		var p1 := sk.get_bone_global_rest(recs[1].bone).origin
		var p2 := sk.get_bone_global_rest(recs[2].bone).origin
		var s1 := p1 - p0
		var s2 := p2 - p1
		var hinge := s1.cross(s2)
		hinge = hinge.normalized() if hinge.length() > 1e-6 else hb.z
		toward += (s2.normalized() - s1.normalized()).dot(hb.x)      # the fingers bend toward the palm
		var bend_k := hb.y.signed_angle_to(s1, hinge)
		var bend_m := s1.signed_angle_to(s2, hinge)
		for j in 3:
			hr.bones.append(recs[j].bone)
			hr.rests.append(recs[j].rest)
			hr.axes.append((sk.get_bone_global_rest(recs[j].bone).basis.orthonormalized().inverse() * hinge).normalized())
			hr.curl0.append(bend_k if j == 0 else (bend_m if j == 1 else bend_m * 0.8))      # (no bone past the last joint to measure it by)
	hr.palm_x = 1.0 if toward > 0.0 else -1.0
	return hr


## The hands, after the body: the wrist to its place (the animator's arm IK), then the wrist's turn and the fingers.
func _pose_hands(an: Animator) -> void:
	var aq := an.actor.global_basis.get_rotation_quaternion()
	for sd in 2:
		var r := prog_reach[sd]
		var hr := _hand_rig[sd]
		if hr == null:
			continue
		if r.w > 0.003:
			# the hand bone's frame in the world: x through the palm, y down the fingers
			var palm_to := (r.face if r.kind != &"tip" else -r.up).normalized()
			var fing_to := r.up if r.kind != &"tip" else r.face
			var x := palm_to * hr.palm_x
			var y := (fing_to - x * fing_to.dot(x)).normalized()
			var hq := Basis(x, y, x.cross(y)).get_rotation_quaternion()
			var off := PALM_AT if r.kind == &"palm" else (GRIP_AT if r.kind == &"grip" else TIP_AT)
			var wrist := r.at - hq * Vector3(off.x * hr.palm_x, off.y, off.z)
			an._ik(sd, wrist, aq * (r.elbow if r.elbow != Vector3.ZERO else Vector3(-0.5 if sd == 1 else 0.5, -1.0, -0.35)), r.w)
			var pq := Animator.q_inv(an.bone_world_quat(an.skel.get_bone_parent(hr.hand)))
			an.skel.set_bone_pose_rotation(hr.hand, an.skel.get_bone_pose_rotation(hr.hand).normalized().slerp((pq * hq).normalized(), r.w))
		if r.fw > 0.003 and FINGER_POSES.has(r.fingers):
			var fp: Array = FINGER_POSES[r.fingers]
			for i in hr.bones.size():
				var curl: float = fp[i / 3][i % 3]
				an.skel.set_bone_pose_rotation(hr.bones[i], hr.rests[i] * Quaternion(hr.axes[i], (curl - hr.curl0[i]) * r.fw))
