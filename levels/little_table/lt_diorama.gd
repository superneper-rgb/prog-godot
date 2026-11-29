class_name LtDiorama
extends RefCounted
## THE LITTLE TABLE centerpiece & 1:20 live sympathetic diorama + Morb's 14-hand rig + Pincher Sky-Hand + 20x Titan Echo.
## Coordinate law: real (wx, wy, wz) -> mini (wx * S, TABLE_Y + (wy - 8.4) * S, TABLE_Z0 + wz * S), with S = 0.05.

const S := 0.05
const TABLE_Y := 14.92
const TABLE_Z0 := -0.80

class HandDef:
	var pivot: Node3D
	var palm: MeshInstance3D
	var base: Vector3
	var phase := 0.0
	var speed := 1.4
	var role := "idle"

var level: Node3D
var world: World
var look: LtLook
var units: LtUnits
var audio: LtAudio
var world_ref: Variant = null

var _root: Node3D
var _morb_root: Node3D
var _hands: Array[HandDef] = []
var _teapot: Node3D
var _tea_stream: MeshInstance3D

# Interactive miniature nodes & Targets
var _mini_bridge_pivot: Node3D
var _mini_latch_ring: MeshInstance3D
var _mini_seal_node: Node3D
var _mini_lotus_node: Node3D
var _mini_fig_node: Node3D
var _mini_fig_pos := Vector3(0.0, 15.10, 1.55)
var _mini_fig_vel := Vector3.ZERO
var _mini_fig_splashed := false

var _pincher_root: Node3D
var _pincher_alive := false
var _pincher_killed := false

# Colossal Emerald Sky-Hand over Island 1 Court
var _sky_hand: Node3D
var _sky_telegraph: MeshInstance3D
var _sky_tele_mat: ShaderMaterial
var _sky_cup_node: Node3D
var _sky_cup_solids: Array[World.Solid] = []
var _sky_phase := 0   # 0 idle, 1 telegraph + descend, 2 landed/active, 3 dismissed
var _sky_t := 0.0

# Live 20x Spectral Mirror & Titan Echo state (stepping onto table -> live animated Prog/Tommy out over islands!)
var _mirror_root: Node3D
var _mirror_actor: Node3D = null
var _mirror_skel: Skeleton3D = null
var _mirror_prop: Node3D = null
var _mirror_char_id := ""
var _mirror_mat: ShaderMaterial
var _mirror_ring: MeshInstance3D
var _mirror_ring_mat: ShaderMaterial
var _mirror_alpha := 0.0
var _mirror_pulse := 0.0
var _mirror_base_y := 12.0
var _mirror_last_xz := Vector2(0.0, 52.0)
var _was_on_table := false
var _step_chime_cd := 0.0
var _titan_cd := 0.0
var _titan_remote_active := false
var _titan_remote_landed := false
var _titan_remote_t := 0.0
var _titan_target := Vector3.ZERO

# Sympathetic tether flashes & targets
var _tether_node: MeshInstance3D
var _tether_mat: ShaderMaterial
var _tether_t := 0.0

var latch_target: Target
var lotus_target: Target
var seal_target: Target
var fig_target: Target
var pincher_target: Target

var bridge_dropped := false
var lotus_raised := false
var seal_broken := false


func _init(p_level: Node3D, p_world: World, p_look: LtLook, p_units: LtUnits, p_audio: LtAudio) -> void:
	level = p_level
	world = p_world
	look = p_look
	units = p_units
	audio = p_audio
	_root = Node3D.new()
	_root.name = "LittleTableDiorama"
	level.add_child(_root)


static func to_mini(wp: Vector3) -> Vector3:
	return Vector3(wp.x * S, TABLE_Y + (wp.y - 8.4) * S, TABLE_Z0 + wp.z * S)


static func to_world(mp: Vector3, ground_y: float = 12.0) -> Vector3:
	return Vector3(mp.x / S, ground_y, (mp.z - TABLE_Z0) / S)


func on_table(x: float, z: float) -> bool:
	return x >= -3.8 and x <= 3.8 and z >= -2.3 and z <= 4.0


func build(kit: LtKit, lt_world: Variant) -> void:
	world_ref = lt_world

	# Physical Little Table plinth + carved jade basin (walkable so player can Titan-Slam directly onto it!)
	kit.slab(&"timber", -3.9, 3.9, -2.4, 4.1, TABLE_Y - 0.02, 0.92, {"bevel": true, "rim": &"brass"})
	kit.box(&"jade_unit", -3.55, 3.55, TABLE_Y - 0.14, TABLE_Y + 0.01, -2.05, 3.75, {"solid": true, "tag": "table_top"})
	# Brass frame corners & short walk-up jade steps on South & West sides
	for cx: float in [-3.75, 3.75]:
		for cz: float in [-2.25, 3.95]:
			kit.box(&"brass", cx - 0.22, cx + 0.22, 14.0, TABLE_Y + 0.08, cz - 0.22, cz + 0.22, {"solid": false})
	kit.slab(&"jade", -1.4, 1.4, -3.2, -2.35, 14.48, 0.48, {"bevel": false})
	kit.slab(&"jade", -4.7, -3.85, -0.8, 2.2, 14.48, 0.48, {"bevel": false})

	# Miniature Turquoise Water Plane inside the jade basin
	var mw_m := PlaneMesh.new()
	mw_m.size = Vector2(7.0, 5.7)
	mw_m.subdivide_width = 8
	mw_m.subdivide_depth = 8
	var mw := MeshInstance3D.new()
	mw.mesh = mw_m
	mw.material_override = look.mats[&"mini_water"]
	mw.position = Vector3(0.0, TABLE_Y + 0.02, 0.85)
	_root.add_child(mw)

	# Miniature Archipelago Landmasses inside the basin (1:20 exact scale!)
	_build_mini_archipelago()
	_build_morb_rig()
	_build_sky_hand()
	_build_titan_rig()
	_build_targets()


func _build_mini_archipelago() -> void:
	var p := Node3D.new()
	p.name = "MiniIslands"
	_root.add_child(p)

	# Mini Central Gazebo (wx -9.5..9.5, wz -9.5..9.5)
	_mini_box(p, &"slate_unit", Vector3(0.0, 15.10, -0.80), Vector3(0.95, 0.24, 0.95))
	# Mini broken South Notch + fallen mini 4th island sitting on the real gazebo floor next to the table!
	_mini_box(p, &"slate_unit", Vector3(-4.8, 14.12, -3.4), Vector3(0.85, 0.24, 0.85), Vector3(0.18, 0.45, -0.25))
	_mini_box(p, &"roof_unit", Vector3(-4.8, 14.34, -3.4), Vector3(0.35, 0.22, 0.35), Vector3(0.18, 0.45, -0.25))

	# Mini North Turntable Drawbridge (pivots around center (0, 15.20, mz_mid) from sideways 84 deg -> flush 0 deg!)
	_mini_bridge_pivot = Node3D.new()
	_mini_bridge_pivot.position = Vector3(0.0, 15.20, TABLE_Z0 + 16.5 * S)
	_mini_bridge_pivot.rotation.y = deg_to_rad(84.0)
	_root.add_child(_mini_bridge_pivot)
	_mini_box(_mini_bridge_pivot, &"timber", Vector3(0.0, 0.02, 0.0), Vector3(0.36, 0.05, 0.70))

	# Glowing Brass Clasp Latch on the mini bridge approach (target visual!)
	var lm := TorusMesh.new()
	lm.inner_radius = 0.09
	lm.outer_radius = 0.14
	lm.rings = 12
	lm.ring_segments = 5
	_mini_latch_ring = MeshInstance3D.new()
	_mini_latch_ring.mesh = lm
	_mini_latch_ring.material_override = look.mats[&"glow_gold"]
	_mini_latch_ring.position = Vector3(0.0, 15.36, TABLE_Z0 + 8.5 * S)
	_root.add_child(_mini_latch_ring)

	# Mini Island 1: Pier -> Porcelain Court -> Belfry -> Vistas
	_mini_box(p, &"slate_unit", Vector3(0.0, 15.10, TABLE_Z0 + 30.0 * S), Vector3(0.95, 0.24, 0.70))
	_mini_box(p, &"porcelain_unit", Vector3(0.0, 15.02, TABLE_Z0 + 51.0 * S), Vector3(1.52, 0.18, 1.40))
	_mini_box(p, &"slate_unit", Vector3(0.0, 15.16, TABLE_Z0 + 74.5 * S), Vector3(1.30, 0.28, 0.95))
	# Mini Gazebo & Belfry miniature lanterns + mini Golden Anchor Bell inside mini Belfry arch
	for lx: float in [-0.36, 0.36]:
		_mini_box(p, &"lantern", Vector3(lx, 15.25, -0.45), Vector3(0.06, 0.08, 0.06))
		_mini_box(p, &"lantern", Vector3(lx, 15.32, TABLE_Z0 + 76.0 * S), Vector3(0.05, 0.08, 0.05))
	_mini_box(p, &"glow_gold", Vector3(0.0, 15.33, TABLE_Z0 + 76.0 * S), Vector3(0.09, 0.11, 0.09))

	# Mini Pagoda Belfry Roof
	_mini_box(p, &"roof_unit", Vector3(0.0, 15.42, TABLE_Z0 + 76.0 * S), Vector3(0.45, 0.16, 0.38))

	# Mini West Reef & Violet Basalt Seal (x=+19.5, z=44.0)
	_mini_box(p, &"slate_unit", Vector3(19.5 * S, 15.02, TABLE_Z0 + 44.0 * S), Vector3(0.46, 0.14, 0.56))
	_mini_seal_node = Node3D.new()
	_mini_seal_node.position = to_mini(Vector3(19.5, 11.5, 44.0))
	_root.add_child(_mini_seal_node)
	_mini_box(_mini_seal_node, &"basalt", Vector3(0.0, 0.12, 0.0), Vector3(0.22, 0.24, 0.22))
	_mini_box(_mini_seal_node, &"glow_violet", Vector3(0.0, 0.26, 0.0), Vector3(0.10, 0.08, 0.10))

	# Mini East Lotus Seal (x=-18.5, z=48.0) -> raises East Lagoon Pillars
	_mini_lotus_node = Node3D.new()
	_mini_lotus_node.position = to_mini(Vector3(-18.5, 12.0, 48.0))
	_root.add_child(_mini_lotus_node)
	var lot_m := CylinderMesh.new()
	lot_m.top_radius = 0.14
	lot_m.bottom_radius = 0.08
	lot_m.height = 0.16
	lot_m.radial_segments = 8
	var lot_mi := MeshInstance3D.new()
	lot_mi.mesh = lot_m
	lot_mi.material_override = look.mats[&"glow_emerald"]
	lot_mi.position = Vector3(0.0, 0.08, 0.0)
	_mini_lotus_node.add_child(lot_mi)

	# Distant vista miniatures (Corked Lagoon East -56, 12 & Windmill Spire West +56, 14)
	_mini_box(p, &"porcelain_unit", Vector3(-56.0 * S, 15.04, TABLE_Z0 + 12.0 * S), Vector3(0.65, 0.18, 0.65))
	_mini_box(p, &"timber", Vector3(-56.0 * S, 15.20, TABLE_Z0 + 12.0 * S), Vector3(0.14, 0.22, 0.14))
	_mini_box(p, &"roof_unit", Vector3(56.0 * S, 15.22, TABLE_Z0 + 14.0 * S), Vector3(0.45, 0.42, 0.45))

	# 35cm Porcelain Colossus Figurine tracking Lord Kiln-Stride
	_mini_fig_node = Node3D.new()
	_mini_fig_node.name = "MiniColossusFigurine"
	_root.add_child(_mini_fig_node)
	var body_m := CylinderMesh.new()
	body_m.top_radius = 0.08
	body_m.bottom_radius = 0.06
	body_m.height = 0.26
	body_m.radial_segments = 8
	var fb := MeshInstance3D.new()
	fb.mesh = body_m
	fb.material_override = look.mats[&"porcelain_unit"]
	fb.position = Vector3(0.0, 0.14, 0.0)
	_mini_fig_node.add_child(fb)
	var f_hat := MeshInstance3D.new()
	var fhm := CylinderMesh.new()
	fhm.top_radius = 0.03
	fhm.bottom_radius = 0.10
	fhm.height = 0.06
	fhm.radial_segments = 8
	f_hat.mesh = fhm
	f_hat.material_override = look.mats[&"roof_unit"]
	f_hat.position = Vector3(0.0, 0.30, 0.0)
	_mini_fig_node.add_child(f_hat)
	var f_ring := MeshInstance3D.new()
	var frm := TorusMesh.new()
	frm.inner_radius = 0.12
	frm.outer_radius = 0.16
	frm.rings = 10
	frm.ring_segments = 4
	f_ring.mesh = frm
	f_ring.material_override = look.mats[&"glow_gold"]
	f_ring.position = Vector3(0.0, 0.04, 0.0)
	_mini_fig_node.add_child(f_ring)
	_mini_fig_node.visible = false

	# Mischievous Emerald Glass Pincher on the table (spawns when raiding!)
	_pincher_root = Node3D.new()
	_pincher_root.name = "TablePincher"
	_pincher_root.position = Vector3(-0.2, 15.14, TABLE_Z0 + 52.0 * S)
	_root.add_child(_pincher_root)
	var pb := MeshInstance3D.new()
	var pbm := SphereMesh.new()
	pbm.radius = 0.20
	pbm.height = 0.36
	pbm.radial_segments = 10
	pbm.rings = 6
	pb.mesh = pbm
	pb.material_override = look.mats[&"glow_emerald"]
	pb.position = Vector3(0.0, 0.20, 0.0)
	_pincher_root.add_child(pb)
	var phat := MeshInstance3D.new()
	var phm := CylinderMesh.new()
	phm.top_radius = 0.09
	phm.bottom_radius = 0.13
	phm.height = 0.18
	phat.mesh = phm
	phat.material_override = look.mats[&"brass"]
	phat.position = Vector3(0.0, 0.44, 0.0)
	_pincher_root.add_child(phat)
	_pincher_root.visible = false


func _build_morb_rig() -> void:
	# Morb hovers prominently beside the screen-right rim of the table, completely clear of the top-left HUD
	_morb_root = Node3D.new()
	_morb_root.name = "MorbHost"
	_morb_root.position = Vector3(-5.1, 15.85, -0.5)
	_root.add_child(_morb_root)

	var m_light := OmniLight3D.new()
	m_light.position = Vector3(0.0, 0.9, 0.0)
	m_light.light_color = Color("ffd6f0")
	m_light.light_energy = 1.15
	m_light.omni_range = 7.5
	m_light.shadow_enabled = false
	_morb_root.add_child(m_light)

	# Floating Porcelain Teapot pouring an animated golden tea arc toward the Little Table
	_teapot = Node3D.new()
	_teapot.position = Vector3(0.0, 0.65, 0.0)
	_morb_root.add_child(_teapot)
	var pot_b := MeshInstance3D.new()
	var pbm := SphereMesh.new()
	pbm.radius = 0.34
	pbm.height = 0.52
	pot_b.mesh = pbm
	pot_b.material_override = look.mats[&"porcelain_unit"]
	_teapot.add_child(pot_b)
	var spout := MeshInstance3D.new()
	var spm := CylinderMesh.new()
	spm.top_radius = 0.04
	spm.bottom_radius = 0.09
	spm.height = 0.38
	spout.mesh = spm
	spout.material_override = look.mats[&"brass"]
	spout.position = Vector3(0.32, 0.06, 0.0)
	spout.rotation.z = -0.95
	_teapot.add_child(spout)

	var cup := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.26
	cm.bottom_radius = 0.16
	cm.height = 0.28
	cup.mesh = cm
	cup.material_override = look.mats[&"porcelain_unit"]
	cup.position = Vector3(0.52, -0.36, 0.0)
	_morb_root.add_child(cup)

	_tea_stream = MeshInstance3D.new()
	var tsm := CylinderMesh.new()
	tsm.top_radius = 0.032
	tsm.bottom_radius = 0.05
	tsm.height = 0.78
	_tea_stream.mesh = tsm
	_tea_stream.material_override = look.mats[&"tea"]
	_tea_stream.position = Vector3(0.48, 0.12, 0.0)
	_morb_root.add_child(_tea_stream)

	# 14 Velvet-Gloved Disembodied Hands arranged in two crisp readable rings
	var palm_m := BoxMesh.new()
	palm_m.size = Vector3(0.32, 0.38, 0.14)
	var finger_m := BoxMesh.new()
	finger_m.size = Vector3(0.065, 0.25, 0.085)
	var cuff_m := CylinderMesh.new()
	cuff_m.top_radius = 0.16
	cuff_m.bottom_radius = 0.16
	cuff_m.height = 0.11
	cuff_m.radial_segments = 8

	for i in 14:
		var ang := (float(i) / 14.0) * TAU
		var tier := 0 if i < 6 else 1
		var rad := 1.02 if tier == 0 else 1.56
		var hy := 0.58 if tier == 0 else 0.08 + sin(float(i) * 1.7) * 0.42
		var hd := HandDef.new()
		hd.pivot = Node3D.new()
		hd.base = Vector3(cos(ang) * rad, hy, sin(ang) * rad)
		hd.pivot.position = hd.base
		hd.pivot.rotation.y = -ang + PI * 0.5
		hd.phase = float(i) * 0.65
		hd.speed = 1.6 if tier == 0 else 1.15
		hd.role = "pour" if i < 2 else ("gesture" if i < 6 else "idle")
		_morb_root.add_child(hd.pivot)

		hd.palm = MeshInstance3D.new()
		hd.palm.mesh = palm_m
		hd.palm.material_override = look.mats[&"velvet_unit"]
		hd.pivot.add_child(hd.palm)

		var cuff := MeshInstance3D.new()
		cuff.mesh = cuff_m
		cuff.material_override = look.mats[&"glow_gold"]
		cuff.position = Vector3(0.0, -0.22, 0.0)
		hd.pivot.add_child(cuff)

		for fi in 4:
			var fg := MeshInstance3D.new()
			fg.mesh = finger_m
			fg.material_override = look.mats[&"velvet_unit"]
			fg.position = Vector3(-0.105 + float(fi) * 0.07, 0.29, 0.0)
			fg.rotation.x = 0.22
			hd.pivot.add_child(fg)

		var th := MeshInstance3D.new()
		th.mesh = finger_m
		th.material_override = look.mats[&"velvet_unit"]
		th.position = Vector3(0.18, 0.08, 0.02)
		th.rotation.z = -0.55
		hd.pivot.add_child(th)
		_hands.append(hd)


func _build_sky_hand() -> void:
	# Colossal 14m Emerald Glass Sky-Hand looming over Porcelain Court (0, 26, 51)
	_sky_hand = Node3D.new()
	_sky_hand.name = "ColossalSkyHand"
	_sky_hand.position = Vector3(0.0, 28.0, 51.0)
	_root.add_child(_sky_hand)

	var palm_m := BoxMesh.new()
	palm_m.size = Vector3(4.6, 5.2, 2.0)
	var spalm := MeshInstance3D.new()
	spalm.mesh = palm_m
	spalm.material_override = look.mats[&"sky_hand"]
	_sky_hand.add_child(spalm)

	var wrist_m := CylinderMesh.new()
	wrist_m.top_radius = 1.9
	wrist_m.bottom_radius = 2.1
	wrist_m.height = 4.2
	var wrist := MeshInstance3D.new()
	wrist.mesh = wrist_m
	wrist.material_override = look.mats[&"velvet_unit"]
	wrist.position = Vector3(0.0, 4.6, 0.0)
	_sky_hand.add_child(wrist)

	var fing_m := BoxMesh.new()
	fing_m.size = Vector3(0.95, 4.4, 1.05)
	for fi in 4:
		var f := MeshInstance3D.new()
		f.mesh = fing_m
		f.material_override = look.mats[&"sky_hand"]
		f.position = Vector3(-1.65 + float(fi) * 1.10, -4.4, 0.35)
		f.rotation.x = -0.38
		_sky_hand.add_child(f)

	var thumb := MeshInstance3D.new()
	thumb.mesh = fing_m
	thumb.material_override = look.mats[&"sky_hand"]
	thumb.position = Vector3(2.85, -1.5, 0.5)
	thumb.rotation.z = 0.55
	thumb.rotation.x = -0.35
	_sky_hand.add_child(thumb)
	_sky_hand.visible = false

	# Ground drop telegraph ring in Court center (crisp slim jade rune circle)
	_sky_tele_mat = look.make_spectral_mat(2.0, Color("14b86e"), 0.72)
	var tm := TorusMesh.new()
	tm.inner_radius = 3.55
	tm.outer_radius = 3.74
	tm.rings = 32
	tm.ring_segments = 6
	_sky_telegraph = MeshInstance3D.new()
	_sky_telegraph.mesh = tm
	_sky_telegraph.material_override = _sky_tele_mat
	_sky_telegraph.position = Vector3(0.0, 12.15, 51.0)
	_sky_telegraph.visible = false
	_root.add_child(_sky_telegraph)

	# Giant Porcelain Teacup + Walkable Spoon Ramp that the Sky-Hand plonks into the Court!
	_sky_cup_node = Node3D.new()
	_sky_cup_node.name = "GiantCourtTeacup"
	_sky_cup_node.position = Vector3(0.0, 26.0, 51.0)
	_root.add_child(_sky_cup_node)

	var g_saucer := MeshInstance3D.new()
	var gsm := CylinderMesh.new()
	gsm.top_radius = 3.6
	gsm.bottom_radius = 2.9
	gsm.height = 0.55
	gsm.radial_segments = 16
	g_saucer.mesh = gsm
	g_saucer.material_override = look.mats[&"porcelain"]
	g_saucer.position = Vector3(0.0, 0.28, 0.0)
	_sky_cup_node.add_child(g_saucer)

	var g_cup := MeshInstance3D.new()
	var gcm := CylinderMesh.new()
	gcm.top_radius = 2.6
	gcm.bottom_radius = 1.9
	gcm.height = 2.2
	gcm.radial_segments = 16
	g_cup.mesh = gcm
	g_cup.material_override = look.mats[&"porcelain"]
	g_cup.position = Vector3(0.0, 1.60, 0.0)
	_sky_cup_node.add_child(g_cup)

	var g_rim := MeshInstance3D.new()
	var grm := CylinderMesh.new()
	grm.top_radius = 2.45
	grm.bottom_radius = 2.45
	grm.height = 0.08
	grm.radial_segments = 16
	g_rim.mesh = grm
	g_rim.material_override = look.mats[&"tea"]
	g_rim.position = Vector3(0.0, 2.72, 0.0)
	_sky_cup_node.add_child(g_rim)

	# Giant angled teaspoon leaning onto the saucer as a walkable high-ground ramp!
	var spoon := MeshInstance3D.new()
	var spm := BoxMesh.new()
	spm.size = Vector3(1.5, 0.24, 5.4)
	spoon.mesh = spm
	spoon.material_override = look.mats[&"brass"]
	spoon.position = Vector3(0.0, 1.35, -3.5)
	spoon.rotation.x = -0.50
	_sky_cup_node.add_child(spoon)
	_sky_cup_node.visible = false

	# Pre-built colliders kept off until the Sky-Hand lands the Giant Teacup onto (0, 12.0, 51.0)
	var s_saucer := world.add({"kind": "disc", "cx": 0.0, "cz": 51.0, "r": 3.55, "bottom": 12.0, "top": 12.56, "tag": "sky_cup"})
	var s_cup := world.add({"kind": "disc", "cx": 0.0, "cz": 51.0, "r": 2.45, "bottom": 12.5, "top": 14.76, "tag": "sky_cup"})
	var s_ramp := world.add({"kind": "ramp", "cx": 0.0, "cz": 47.6, "hx": 0.85, "hz": 2.4, "yaw": 0.0, "bottom": 11.8, "top": 14.76, "top_low": 12.05, "tag": "sky_spoon"})
	for s: World.Solid in [s_saucer, s_cup, s_ramp]:
		s.set_off(true)
		_sky_cup_solids.append(s)


func _build_titan_rig() -> void:
	# Live 20x Spectral Mirror of the active player character (Prog or Tommy) out over the islands!
	_mirror_root = Node3D.new()
	_mirror_root.name = "SpectralTitanMirror"
	_root.add_child(_mirror_root)

	_mirror_mat = look.make_spectral_mat(1.0, LtLook.VIOLET_TITAN, 0.0)

	_mirror_ring = MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 7.2
	rm.outer_radius = 9.0
	rm.rings = 24
	rm.ring_segments = 6
	_mirror_ring.mesh = rm
	_mirror_ring_mat = look.make_spectral_mat(2.0, LtLook.GOLD, 0.0)
	_mirror_ring.material_override = _mirror_ring_mat
	_mirror_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mirror_ring.visible = false
	_mirror_root.add_child(_mirror_ring)

	# Golden sympathetic tether line shooting from table to world event
	_tether_mat = look.make_spectral_mat(2.0, LtLook.GOLD, 0.90)
	_tether_node = MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.07
	bm.bottom_radius = 0.11
	bm.height = 1.0
	bm.radial_segments = 8
	_tether_node.mesh = bm
	_tether_node.material_override = _tether_mat
	_tether_node.visible = false
	_root.add_child(_tether_node)


func _ensure_mirror_rig(B: Builds.Build) -> void:
	if _mirror_char_id == B.id and _mirror_actor != null and is_instance_valid(_mirror_actor):
		return
	if _mirror_actor != null and is_instance_valid(_mirror_actor):
		_mirror_actor.queue_free()
	_mirror_actor = null
	_mirror_skel = null
	_mirror_prop = null
	_mirror_char_id = B.id

	var packed := load(B.file) as PackedScene
	if packed == null:
		return
	var gltf_scene := packed.instantiate() as Node3D
	_mirror_actor = Node3D.new()
	_mirror_actor.name = "MirrorActor_" + B.id
	_mirror_actor.scale = Vector3.ONE * (B.scale * 20.0)
	gltf_scene.position.y = -B.pivot
	_mirror_actor.add_child(gltf_scene)
	_mirror_root.add_child(_mirror_actor)

	_mirror_skel = Animator._find_skeleton(gltf_scene)
	_mirror_prop = gltf_scene.find_child("propeller", true, false) as Node3D
	_apply_mirror_mat(gltf_scene, B)
	_mirror_actor.visible = false


func _apply_mirror_mat(n: Node, B: Builds.Build) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.skin != null and Animator._mesh_cache.has(B.file + mi.name):
			mi.mesh = Animator._mesh_cache[B.file + mi.name]
		mi.material_override = _mirror_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-4.0, -4.0, -4.0), Vector3(8.0, 8.0, 8.0))
		mi.ignore_occlusion_culling = true
	for c in n.get_children():
		_apply_mirror_mat(c, B)


func _build_targets() -> void:
	# 1. Miniature North Bridge Clasp Latch (wx=0, wz=8.5 -> mz=-0.375)
	var mp_bridge := to_mini(Vector3(0.0, 14.0, 8.5))
	latch_target = Target.new(9301, mp_bridge.x, mp_bridge.z, mp_bridge.y - 0.1, {"r": 0.48, "h": 0.85, "max": 100.0, "hp": 100.0})
	latch_target.data["impervious"] = true
	latch_target.data["on_hit"] = func(_pt: Variant, _from: Variant, _amt: float) -> void:
		trigger_bridge()

	# 2. Miniature East Lotus Seal (wx=-18.5, wz=48.0)
	var mp_lotus := to_mini(Vector3(-18.5, 12.0, 48.0))
	lotus_target = Target.new(9302, mp_lotus.x, mp_lotus.z, mp_lotus.y - 0.1, {"r": 0.45, "h": 0.85, "max": 100.0, "hp": 100.0})
	lotus_target.data["impervious"] = true
	lotus_target.data["on_hit"] = func(_pt: Variant, _from: Variant, _amt: float) -> void:
		trigger_lotus()

	# 3. Miniature West Reef Basalt Seal (wx=19.5, wz=44.0) -> shoot or stomp triggers Titan Echo!
	var mp_seal := to_mini(Vector3(19.5, 11.5, 44.0))
	seal_target = Target.new(9303, mp_seal.x, mp_seal.z, mp_seal.y - 0.1, {"r": 0.48, "h": 0.85, "max": 100.0, "hp": 100.0})
	seal_target.data["impervious"] = true
	seal_target.data["on_hit"] = func(_pt: Variant, _from: Variant, _amt: float) -> void:
		spawn_titan_echo(Vector3(19.5, 11.5, 44.0), mp_seal)

	# 4. 35cm Porcelain Colossus Figurine (moves in 1:20 lockstep; shoot to knock into mini pond!)
	fig_target = Target.new(9304, 0.0, 1.75, 15.05, {"r": 0.36, "h": 0.80, "max": 100.0, "hp": 100.0})
	fig_target.data["impervious"] = true
	fig_target.data["on_hit"] = func(_pt: Variant, from: Variant, _amt: float) -> void:
		_push_figurine(from)

	# 5. Table-Gremlin "Pincher" (generous sniper hit radius when raiding!)
	pincher_target = Target.new(9305, -0.2, 1.80, 15.14, {"r": 0.85, "h": 1.65, "max": 60.0, "hp": 60.0})
	pincher_target.data["impervious"] = true
	pincher_target.data["on_hit"] = func(_pt: Variant, _from: Variant, amt: float) -> void:
		_hurt_pincher(amt)


func register_targets() -> void:
	if Game.combat == null:
		return
	for t: Target in [latch_target, lotus_target, seal_target]:
		if not Game.combat.targets.has(t):
			Game.combat.targets.append(t)
	_sync_optional_targets()


func _sync_optional_targets() -> void:
	if Game.combat == null:
		return
	var show_fig := units.colossus_bot != null and not units.colossus_bot.dead and not _mini_fig_splashed
	if show_fig:
		if not Game.combat.targets.has(fig_target):
			Game.combat.targets.append(fig_target)
	elif Game.combat.targets.has(fig_target):
		Game.combat.targets.erase(fig_target)

	if _pincher_alive:
		if not Game.combat.targets.has(pincher_target):
			Game.combat.targets.append(pincher_target)
	elif Game.combat.targets.has(pincher_target):
		Game.combat.targets.erase(pincher_target)


func cleanup_targets() -> void:
	if Game.combat == null:
		return
	for t: Target in [latch_target, lotus_target, seal_target, fig_target, pincher_target]:
		Game.combat.targets.erase(t)


func reset_state() -> void:
	bridge_dropped = false
	lotus_raised = false
	seal_broken = false
	_mini_fig_splashed = false
	_mini_fig_vel = Vector3.ZERO
	_pincher_alive = false
	_pincher_killed = false
	_pincher_root.visible = false
	pincher_target.hp = 60.0
	_sky_phase = 0
	_sky_t = 0.0
	_sky_hand.visible = false
	_sky_telegraph.visible = false
	_sky_cup_node.visible = false
	for s: World.Solid in _sky_cup_solids:
		s.set_off(true)
	_mirror_alpha = 0.0
	_mirror_pulse = 0.0
	_was_on_table = false
	_step_chime_cd = 0.0
	_titan_remote_active = false
	_titan_remote_landed = false
	_titan_remote_t = 0.0
	if _mirror_actor != null and is_instance_valid(_mirror_actor):
		_mirror_actor.visible = false
	if _mirror_ring != null and is_instance_valid(_mirror_ring):
		_mirror_ring.visible = false
	_mini_bridge_pivot.rotation.y = deg_to_rad(84.0)
	_mini_latch_ring.visible = true
	_mini_seal_node.visible = true
	_mini_lotus_node.scale = Vector3.ONE
	_sync_optional_targets()


func trigger_bridge() -> void:
	if bridge_dropped:
		return
	bridge_dropped = true
	_mini_latch_ring.visible = false
	_fire_tether(to_mini(Vector3(0.0, 14.0, 9.5)), Vector3(0.0, 14.4, 14.5))
	if world_ref != null:
		world_ref.drop_north_bridge()
	audio.cue(LtAudio.SND_BELL, Vector3(0.0, 15.2, -0.35), 0.90, 60.0, 1.1)
	if Game.hud != null:
		Game.hud.toast("NORTH BRIDGE CLASP TRIPPED!", 2.2)
	audio.announce("MORB", "morb_bridge", "Splendid! Nothing quite like a crisp snap at twenty-to-one scale. Do mind the porcelain fellows across the way.")


func trigger_lotus() -> void:
	if lotus_raised:
		return
	lotus_raised = true
	_mini_lotus_node.scale = Vector3(1.25, 1.85, 1.25)
	_fire_tether(to_mini(Vector3(-18.5, 12.0, 48.0)), Vector3(-18.5, 13.5, 50.0))
	if world_ref != null:
		world_ref.raise_east_lotus()
	audio.cue(LtAudio.SND_POWERUP, Vector3(-0.92, 15.2, 1.6), 0.85, 55.0, 1.05)
	if Game.hud != null:
		Game.hud.toast("EAST LOTUS PILLARS RAISED!", 2.2)


func trigger_pincher() -> void:
	if _pincher_alive or _pincher_killed:
		return
	_pincher_alive = true
	pincher_target.hp = 60.0
	_pincher_root.visible = true
	_sky_phase = 1
	_sky_t = 0.0
	_sky_hand.visible = true
	_sky_telegraph.visible = true
	_sky_cup_node.visible = true
	_sky_hand.position = Vector3(0.0, 31.0, 51.0)
	_sky_cup_node.position = Vector3(0.0, 26.2, 51.0)
	_sync_optional_targets()
	audio.announce("PINCHER", "pincher_giggle", "*manic glass-goblin chittering and cackling!*")
	audio.announce("MORB", "morb_pincher", "Oh dear! A Pincher has scrambled onto my table and poked the courtyard teacup — do look up, or snipe the little rascal from there!")


func _hurt_pincher(amt: float) -> void:
	if not _pincher_alive:
		return
	pincher_target.hp -= amt
	if Game.fx != null:
		Game.fx.sparks(Vector3(_pincher_root.position.x, _pincher_root.position.y + 0.35, _pincher_root.position.z), 10, 5.0, null, 0x2bf59c)
	if pincher_target.hp <= 0.0:
		_pincher_alive = false
		_pincher_killed = true
		_pincher_root.visible = false
		_sky_phase = 3
		_sky_telegraph.visible = false
		_sync_optional_targets()
		Game.add_money(300)
		audio.cue(LtAudio.SND_SHATTER, _pincher_root.position, 0.85, 90.0, 1.25)
		audio.announce("PINCHER", "pincher_squeak", "*indignant high-pitched goblin squeak!*")
		if Game.hud != null:
			Game.hud.toast("PINCHER SNIPED OFF THE TABLE!  +$300", 2.6)


func _push_figurine(from: Variant) -> void:
	if _mini_fig_splashed:
		return
	var dir := Vector3(1.0, 0.0, 0.0)
	if from is Object or from is Dictionary:
		var fx: float = from.get("x") if "x" in from else 0.0
		var fz: float = from.get("z") if "z" in from else -1.0
		dir = Vector3(_mini_fig_pos.x - fx, 0.0, _mini_fig_pos.z - fz)
	elif from is Vector3:
		dir = Vector3(_mini_fig_pos.x - (from as Vector3).x, 0.0, _mini_fig_pos.z - (from as Vector3).z)
	dir.y = 0.0
	if dir.length_squared() < 0.001:
		dir = Vector3(1.0, 0.0, 0.2)
	else:
		dir = dir.normalized()
	_mini_fig_vel += dir * 2.2
	if Game.fx != null:
		Game.fx.sparks(Vector3(_mini_fig_pos.x, _mini_fig_pos.y + 0.2, _mini_fig_pos.z), 8, 4.0, null, 0xf5be48)


func spawn_titan_echo(real_xz: Vector3, mini_origin: Vector3) -> void:
	if _titan_cd > 0.0:
		return
	var gh := world.ground_height(real_xz.x, real_xz.z, 2.0, 22.0)
	var gy := maxf(8.4, gh) if is_finite(gh) else real_xz.y
	var impact := Vector3(real_xz.x, gy, real_xz.z)
	var P := Game.player
	var live := P != null and not P.dead and on_table(P.x, P.z) and P.y >= 14.55
	audio.announce("MORB", "morb_titan", "Good heavens! Stepping right onto the table! Look at the sheer size of you out over the islands — marvelous footwork.")
	if live:
		_titan_cd = 1.1
		_mirror_pulse = 1.0
		_fire_tether(mini_origin, impact + Vector3(0.0, 6.0, 0.0))
		_apply_titan_impact(impact)
	else:
		_titan_cd = 1.6
		_titan_remote_active = true
		_titan_remote_landed = false
		_titan_remote_t = 0.0
		_titan_target = impact
		_mirror_pulse = 0.85
		_fire_tether(mini_origin, _titan_target + Vector3(0.0, 8.0, 0.0))


func sync_mirror(an: Animator, P: Player, dt: float) -> void:
	if an == null or P == null:
		return
	_ensure_mirror_rig(an.B)
	if _mirror_actor == null or not is_instance_valid(_mirror_actor):
		return
	_step_chime_cd = maxf(0.0, _step_chime_cd - dt)
	_mirror_pulse = maxf(0.0, _mirror_pulse - dt * 1.45)

	var on_tbl := not P.dead and on_table(P.x, P.z) and P.y >= 14.55
	if on_tbl:
		_titan_remote_active = false
		var wx := P.x / S
		var wz := (P.z - TABLE_Z0) / S
		_mirror_last_xz = Vector2(wx, wz)
		var gh := world.ground_height(wx, wz, 2.0, 22.0)
		var target_base := maxf(8.4, gh) if is_finite(gh) else 8.4
		if _mirror_alpha < 0.02:
			_mirror_base_y = target_base
		else:
			_mirror_base_y = lerpf(_mirror_base_y, target_base, minf(1.0, dt * 10.0))

		var table_lift := maxf(0.0, P.y - (TABLE_Y + 0.01))
		var actor_dy := an.actor.position.y - P.y
		var wy := _mirror_base_y + table_lift * 20.0 + actor_dy * 20.0
		_mirror_actor.position = Vector3(wx, wy, wz)
		_mirror_actor.rotation_order = an.actor.rotation_order
		_mirror_actor.rotation = an.actor.rotation

		_mirror_ring.position = Vector3(wx, _mirror_base_y + 0.20, wz)
		_mirror_ring.rotation.y += dt * 0.8
		_mirror_ring.scale = Vector3.ONE * (1.0 + _mirror_pulse * 0.45)

		var cam_pos := Game.camera.global_position if Game.camera != null else Vector3(P.x, P.y + 1.6, P.z - 3.0)
		var cam_dist := Vector2(wx - cam_pos.x, wz - cam_pos.z).length()
		var cam_fade := clampf((cam_dist - 10.0) / 8.0, 0.0, 1.0)
		_mirror_alpha = move_toward(_mirror_alpha, cam_fade, dt * 3.2)

		if cam_fade > 0.35:
			audio.announce("MORB", "morb_titan", "Good heavens! Stepping right onto the table! Look at the sheer size of you out over the islands — marvelous footwork.")
			if not _was_on_table and _step_chime_cd <= 0.0:
				_step_chime_cd = 2.0
				_mirror_pulse = 0.65
				audio.cue(LtAudio.SND_POWERUP, Vector3(P.x, P.y + 0.5, P.z), 0.42, 35.0, 1.18)
		_was_on_table = true
	elif _titan_remote_active:
		_was_on_table = false
		var u := clampf(_titan_remote_t / 0.55, 0.0, 1.0)
		var pivot_lift := (an.B.pivot * an.B.scale) * 20.0
		_mirror_actor.position = Vector3(_titan_target.x, lerpf(36.0, _titan_target.y, u * u) + pivot_lift, _titan_target.z)
		_mirror_actor.rotation = Vector3(0.0, PI, 0.0)
		_mirror_ring.position = Vector3(_titan_target.x, _titan_target.y + 0.20, _titan_target.z)
		_mirror_ring.rotation.y += dt * 1.4
		_mirror_ring.scale = Vector3.ONE * (1.0 + _mirror_pulse * 0.45)
		var target_a := clampf((2.2 - _titan_remote_t) / 0.45, 0.0, 1.0)
		_mirror_alpha = move_toward(_mirror_alpha, target_a, dt * 6.0)
	else:
		_was_on_table = false
		_mirror_alpha = move_toward(_mirror_alpha, 0.0, dt * 3.0)

	var show := _mirror_alpha > 0.005
	_mirror_actor.visible = show
	_mirror_ring.visible = show
	if show:
		if _mirror_skel != null and an.skel != null:
			var nb := mini(_mirror_skel.get_bone_count(), an.skel.get_bone_count())
			for bi: int in nb:
				_mirror_skel.set_bone_pose_position(bi, an.skel.get_bone_pose_position(bi))
				_mirror_skel.set_bone_pose_rotation(bi, an.skel.get_bone_pose_rotation(bi))
				_mirror_skel.set_bone_pose_scale(bi, an.skel.get_bone_pose_scale(bi))
		if _mirror_prop != null and an.prop != null:
			_mirror_prop.rotation = an.prop.rotation
		_mirror_mat.set_shader_parameter(&"opacity", _mirror_alpha * 0.44)
		_mirror_mat.set_shader_parameter(&"pulse", _mirror_pulse)
		_mirror_ring_mat.set_shader_parameter(&"opacity", _mirror_alpha * (0.48 + _mirror_pulse * 0.42))
		_mirror_ring_mat.set_shader_parameter(&"pulse", _mirror_pulse)


func _fire_tether(a: Vector3, b: Vector3) -> void:
	_tether_t = 0.65
	var d := b - a
	var L := maxf(0.1, d.length())
	var up := d / L
	var ref := Vector3.FORWARD if absf(up.y) > 0.92 else Vector3.UP
	var right := up.cross(ref).normalized()
	var fwd := right.cross(up).normalized()
	_tether_node.transform = Transform3D(Basis(right, up * L, fwd), (a + b) * 0.5)
	_tether_node.visible = true


func update(dt: float, P: Player) -> void:
	var t := Game.time
	# Smoothly rotate miniature North Turntable Bridge into alignment when tripped
	var target_ang := 0.0 if bridge_dropped else deg_to_rad(84.0)
	_mini_bridge_pivot.rotation.y = lerpf(_mini_bridge_pivot.rotation.y, target_ang, minf(1.0, dt * 6.5))
	if _mini_latch_ring.visible:
		_mini_latch_ring.rotation.y += dt * 1.8

	# Animate Morb's 14 hovering velvet hands & pouring teapot
	for hd in _hands:
		var amp := 0.14 if hd.role == "gesture" else 0.08
		hd.pivot.position = hd.base + Vector3(0.0, sin(t * hd.speed + hd.phase) * amp, cos(t * 0.9 + hd.phase) * 0.04)
		hd.pivot.rotation.z = sin(t * hd.speed * 0.8 + hd.phase) * 0.18
	_teapot.rotation.z = -0.42 + sin(t * 1.4) * 0.06
	_tea_stream.scale.x = 0.85 + 0.15 * sin(t * 12.0)

	# Sync or push 35cm Porcelain Colossus Figurine
	_sync_optional_targets()
	if units.colossus_bot != null and not units.colossus_bot.dead and not _mini_fig_splashed:
		_mini_fig_node.visible = true
		var mp := to_mini(Vector3(units.colossus_bot.x, units.colossus_bot.y, units.colossus_bot.z))
		if _mini_fig_vel.length_squared() > 0.002:
			_mini_fig_pos += _mini_fig_vel * dt
			_mini_fig_vel *= exp(-3.5 * dt)
		else:
			_mini_fig_pos = _mini_fig_pos.lerp(mp, minf(1.0, dt * 8.0))
		_mini_fig_node.position = _mini_fig_pos
		_mini_fig_node.rotation.y = units.colossus_bot.face
		fig_target.x = _mini_fig_pos.x
		fig_target.z = _mini_fig_pos.z
		fig_target.y = _mini_fig_pos.y - 0.1
		# Did the player knock the figurine off Island 1's miniature lip into the pond?
		if absf(_mini_fig_pos.x) > 0.88 or _mini_fig_pos.z < 0.32 or _mini_fig_pos.z > 3.12:
			_mini_fig_splashed = true
			_mini_fig_node.visible = false
			_fire_tether(_mini_fig_pos, Vector3(units.colossus_bot.x, units.colossus_bot.y + 2.0, units.colossus_bot.z))
			units.eject_colossus_into_sea(true)
	else:
		_mini_fig_node.visible = false

	# Animate Pincher gremlin on table
	if _pincher_alive:
		var bob := absf(sin(t * 7.5)) * 0.18
		_pincher_root.position = Vector3(sin(t * 1.8) * 0.35, 15.14 + bob, TABLE_Z0 + 52.0 * S + cos(t * 2.1) * 0.18)
		_pincher_root.rotation.y = t * 3.4
		pincher_target.x = _pincher_root.position.x
		pincher_target.z = _pincher_root.position.z

	# Colossal Sky-Hand lowering Giant Porcelain Teacup onto Porcelain Court
	_tick_sky_hand(dt, t)

	# 20x Spectral Titan Echo slam!
	_titan_cd = maxf(0.0, _titan_cd - dt)
	_tick_titan_echo(dt)

	# Sympathetic Tether fade
	if _tether_t > 0.0:
		_tether_t = maxf(0.0, _tether_t - dt)
		_tether_mat.set_shader_parameter(&"pulse", _tether_t / 0.65)
		_tether_node.visible = _tether_t > 0.0
	elif _tether_node.visible:
		_tether_node.visible = false


func _tick_sky_hand(dt: float, t: float) -> void:
	if _sky_phase == 1:
		_sky_t += dt
		var u := clampf(_sky_t / 2.4, 0.0, 1.0)
		var ease_u := u * u * (3.0 - 2.0 * u)
		_sky_hand.position.y = lerpf(32.0, 18.2, ease_u)
		_sky_cup_node.position.y = lerpf(27.0, 12.0, ease_u)
		_sky_tele_mat.set_shader_parameter(&"pulse", 0.5 + 0.5 * sin(t * 10.0))
		if u >= 1.0:
			_sky_phase = 2
			_sky_t = 0.0
			_sky_telegraph.visible = false
			for s: World.Solid in _sky_cup_solids:
				s.set_off(false)
			audio.cue(LtAudio.SND_SMASH, Vector3(0.0, 12.5, 51.0), 0.85, 65.0, 0.85)
			if Game.fx != null:
				Game.fx.sparks(Vector3(0.0, 12.3, 51.0), 22, 8.5, null, 0x2bf59c)
	elif _sky_phase == 2:
		_sky_t += dt
		_sky_hand.position.y = 18.2 + _sky_t * 2.8
		if _sky_t > 1.8:
			_sky_hand.visible = false
	elif _sky_phase == 3:
		if _sky_hand.visible:
			_sky_hand.position.y += dt * 16.0
			_sky_hand.scale *= maxf(0.05, 1.0 - dt * 2.0)
			if _sky_hand.position.y > 36.0:
				_sky_hand.visible = false
				_sky_hand.scale = Vector3.ONE


func _tick_titan_echo(dt: float) -> void:
	if not _titan_remote_active:
		return
	_titan_remote_t += dt
	if not _titan_remote_landed:
		var u := clampf(_titan_remote_t / 0.55, 0.0, 1.0)
		if u >= 1.0:
			_titan_remote_landed = true
			_mirror_pulse = 1.0
			_apply_titan_impact(_titan_target)
	elif _titan_remote_t > 2.2:
		_titan_remote_active = false


func _apply_titan_impact(pos: Vector3) -> void:
	audio.cue(LtAudio.SND_SMASH, pos, 0.95, 95.0, 0.72)
	if Game.fx != null:
		Game.fx.sparks(Vector3(pos.x, pos.y + 1.0, pos.z), 32, 11.0, null, 0xa85cff)
		Game.fx.explosion(Vector3(pos.x, pos.y + 1.0, pos.z), 4.5)
		Game.fx.ripple(pos.x, pos.y + 0.35, pos.z, 12.0, 0.75, 0.85)
	# Shatter West Reef Basalt Seal if within 11.5m OR hit directly
	if not seal_broken and Vector2(pos.x - 19.5, pos.z - 44.0).length() < 11.5:
		seal_broken = true
		_mini_seal_node.visible = false
		if world_ref != null:
			world_ref.shatter_west_seal()
	# Crush & launch nearby enemies on the real island!
	if Game.combat != null:
		for r in units.bots:
			if not r.dead and not r.gone and Vector2(r.x - pos.x, r.z - pos.z).length() < 10.5:
				Game.combat.damage(r, 95.0, pos, 12.0, null, true)
	if not _mini_fig_splashed and units.colossus_bot != null and not units.colossus_bot.dead:
		if Vector2(units.colossus_bot.x - pos.x, units.colossus_bot.z - pos.z).length() < 10.0:
			_push_figurine(_mini_fig_pos + Vector3(-0.3, 0.0, -0.3))


func _mini_box(parent: Node3D, mat_key: StringName, pos: Vector3, sz: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = sz
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = look.mats[mat_key]
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi
