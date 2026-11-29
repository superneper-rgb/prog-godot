class_name LtWorld
extends RefCounted
## THE LITTLE TABLE — THE VIOLET SHALLOWS physical architecture:
##   - Bioluminescent Shallow Sea (`world.water` at Y = 8.4) + bamboo climb-out ladders
##   - Morb's Gazebo (X = -9.5..9.5, Z = -9.5..9.5, Y = 14.0) + 4 colossal twilight cloud legs
##   - Animated Hinged North Drawbridge (Z = 9.5..23.5, Y = 14.0)
##   - Island 1 (Teacup Pier -> Porcelain Court -> Flanking Galleries & Wall-Run -> West Basalt Reef ->
##     East Lotus Pole-Swing Shortcut -> Anchor Belfry Terrace & North Anchor Bell)
##   - Finished distant vista landmarks (Corked Lagoon East, Windmill Spire West, Fallen Island Below)

class WaterSurface:
	extends RefCounted
	var level := 8.4
	func at(x: float, z: float) -> Variant:
		if x > -125.0 and x < 125.0 and z > -95.0 and z < 145.0:
			return level
		return null

class VelvetPalm:
	var pos: Vector3
	var vel: Vector3
	var lock_t: float
	var ring: MeshInstance3D
	var cd := 0.0

class Stash:
	var pos: Vector3
	var amount: int
	var label: String
	var root: Node3D
	var ring: MeshInstance3D
	var hit_box: World.Solid = null
	var taken := false

var level: Node3D
var world: World
var look: LtLook
var kit: LtKit
var diorama: LtDiorama
var audio: LtAudio
var mach: FwhMachines

var water_surf := WaterSurface.new()
var _root: Node3D
var palms: Array[VelvetPalm] = []
var stashes: Array[Stash] = []
var kills: Array[Array] = []

# Dynamic real-world linked structures
var _bridge_pivot: Node3D
var _bridge_solids: Array[World.Solid] = []
var _bridge_down := false
var _bridge_ang := deg_to_rad(84.0)

var _east_lotus_nodes: Array[Node3D] = []
var _east_lotus_solids: Array[World.Solid] = []
var _east_lotus_up := false
var _east_lotus_y := 6.0

var _west_seal_node: Node3D
var _west_seal_solid: World.Solid
var _west_cache_stash: Stash
var _west_seal_broken := false

var _windmill_blades: Node3D
var _cork_node: Node3D
var _bell_ring: MeshInstance3D
var _portal_ring: MeshInstance3D
var _portal_mat: ShaderMaterial

var rim_clasp_target: Target
var anchor_bell_target: Target
var west_seal_target: Target
var bell_rung := false
var portal_open := false


func _init(p_level: Node3D, p_world: World, p_look: LtLook, p_mach: FwhMachines, p_diorama: LtDiorama, p_audio: LtAudio) -> void:
	level = p_level
	world = p_world
	look = p_look
	mach = p_mach
	diorama = p_diorama
	audio = p_audio
	kit = LtKit.new(world, look)
	_root = Node3D.new()
	_root.name = "VioletShallows"
	level.add_child(_root)


func build() -> void:
	world.water = water_surf
	world.projectile_floor_at = func(_x: float, _z: float) -> float: return water_surf.level

	_build_sea_and_vistas()
	_build_gazebo()
	_build_north_bridge()
	_build_island1_pier_and_court()
	_build_west_secret_reef()
	_build_east_lotus_shortcut()
	_build_belfry_terrace()

	diorama.build(kit, self)
	kit.flush(_root)


func _build_sea_and_vistas() -> void:
	var wm := PlaneMesh.new()
	wm.size = Vector2(260.0, 260.0)
	wm.subdivide_width = 44
	wm.subdivide_depth = 44
	var wmi := MeshInstance3D.new()
	wmi.name = "TwilightSea"
	wmi.mesh = wm
	wmi.material_override = look.mats[&"water"]
	wmi.position = Vector3(0.0, water_surf.level, 35.0)
	_root.add_child(wmi)

	# Distant East Landmark: The Corked Lagoon (-58, 10, 12)
	kit.island_base(-58.0, 12.0, 26.0, 26.0, -10.0, 11.5, 1.3)
	kit.slab(&"porcelain", -69.0, -47.0, 1.0, 23.0, 12.0, 1.2)
	kit.pagoda_arch(-62.0, -54.0, 18.0, 12.0, 6.2, true)
	_cork_node = Node3D.new()
	_cork_node.position = Vector3(-58.0, 12.6, 12.0)
	_root.add_child(_cork_node)
	var cm := MeshInstance3D.new()
	var cym := CylinderMesh.new()
	cym.top_radius = 2.6
	cym.bottom_radius = 2.1
	cym.height = 4.2
	cym.radial_segments = 12
	cm.mesh = cym
	cm.material_override = look.mats[&"timber"]
	_cork_node.add_child(cm)

	# Distant West Landmark: Windmill Spire (+58, 12, 16) with turning golden sails
	kit.island_base(58.0, 16.0, 24.0, 24.0, -10.0, 12.0, 2.7)
	kit.slab(&"slate", 48.0, 68.0, 6.0, 26.0, 12.0, 1.2)
	kit.box(&"porcelain", 53.0, 63.0, 12.0, 29.0, 11.0, 21.0, {"solid": false})
	kit.box(&"roof", 51.0, 65.0, 29.0, 32.5, 9.0, 23.0, {"solid": false})
	_windmill_blades = Node3D.new()
	_windmill_blades.position = Vector3(53.0, 25.0, 16.0)
	_root.add_child(_windmill_blades)
	var sail_m := BoxMesh.new()
	sail_m.size = Vector3(0.4, 15.0, 1.8)
	for ai in 2:
		var b := MeshInstance3D.new()
		b.mesh = sail_m
		b.material_override = look.mats[&"lantern"]
		b.rotation.x = float(ai) * PI * 0.5
		_windmill_blades.add_child(b)

	# Distant Fallen 4th Island tilted in the mist beneath the Gazebo & Drawbridge (Y = -12)
	kit.slab(&"slate", -9.0, 9.0, -18.0, -4.0, -11.0, 2.2, {"solid": false, "bevel": false})
	kit.box(&"roof", -4.0, 4.0, -11.0, -7.0, -14.0, -8.0, {"solid": false})


func _build_gazebo() -> void:
	const YG := 14.0
	kit.island_base(0.0, 0.0, 22.0, 22.0, -12.0, YG - 1.2, 0.5)
	kit.slab(&"slate", -9.5, 9.5, -9.5, 9.5, YG, 1.4, {"rim": &"timber"})
	# 4 monumental carved table legs under Gazebo plunging into sea
	for sx: float in [-8.2, 8.2]:
		for sz: float in [-8.2, 8.2]:
			kit.box(&"timber", sx - 0.85, sx + 0.85, -14.0, YG - 1.4, sz - 0.85, sz + 0.85, {"solid": false})

	# Perimeter temple balustrade leaving North Bridge doorway (-4..4 at Z=9.3) & side ladder mouths (Z=-1.1..1.1) open
	kit.rail(Vector3(-9.3, YG, -9.3), Vector3(9.3, YG, -9.3))
	kit.rail(Vector3(-9.3, YG, -9.3), Vector3(-9.3, YG, -1.1))
	kit.rail(Vector3(-9.3, YG, 1.1), Vector3(-9.3, YG, 9.3))
	kit.rail(Vector3(9.3, YG, -9.3), Vector3(9.3, YG, -1.1))
	kit.rail(Vector3(9.3, YG, 1.1), Vector3(9.3, YG, 9.3))
	kit.rail(Vector3(-9.3, YG, 9.3), Vector3(-4.0, YG, 9.3))
	kit.rail(Vector3(4.0, YG, 9.3), Vector3(9.3, YG, 9.3))
	kit.bamboo_ladder(Vector3(-9.55, water_surf.level - 0.4, 0.0), Vector3(1.0, 0.0, 0.0), YG)
	kit.bamboo_ladder(Vector3(9.55, water_surf.level - 0.4, 0.0), Vector3(-1.0, 0.0, 0.0), YG)

	# Unobstructed Pagoda Gate framing North Drawbridge & Island 1 in distance
	kit.pagoda_arch(-4.1, 4.1, 9.2, YG, 5.4, true)
	kit.lamp_post(_root, Vector3(-7.4, YG, -6.5))
	kit.lamp_post(_root, Vector3(7.4, YG, -6.5))
	kit.lamp_post(_root, Vector3(-7.4, YG, 6.5))
	kit.lamp_post(_root, Vector3(7.4, YG, 6.5))
	_omni(Vector3(0.0, YG + 4.4, 0.5), Color("ffdfaa"), 1.65, 22.0)

	# Backup Rim Clasp Pedestal beside North Gate (same effect as shooting the miniature clasp!)
	kit.box(&"porcelain", -5.2, -4.3, YG, YG + 1.15, 8.1, 9.0)
	kit.box(&"glow_gold", -5.0, -4.5, YG + 1.15, YG + 1.65, 8.3, 8.8, {"solid": false})
	rim_clasp_target = Target.new(9310, -4.75, 8.55, YG + 0.9, {"r": 0.65, "h": 1.3, "max": 100.0, "hp": 100.0})
	rim_clasp_target.data["impervious"] = true
	rim_clasp_target.data["on_hit"] = func(_pt: Variant, _from: Variant, _amt: float) -> void:
		diorama.trigger_bridge()

	mach.pad(-9.5, 9.5, -9.5, 9.5, YG, 0.0, {"x": 0.0, "y": YG + 0.05, "z": -5.8, "yaw": 0.0})
	kills.append([-36.0, 36.0, -24.0, 12.0, 5.0])


func _build_north_bridge() -> void:
	const YB := 14.0
	_bridge_pivot = Node3D.new()
	_bridge_pivot.name = "NorthDrawbridge"
	_bridge_pivot.position = Vector3(0.0, YB, 16.5)
	_bridge_pivot.rotation.y = _bridge_ang
	_root.add_child(_bridge_pivot)

	# Central sea pier supporting the turntable bridge
	kit.island_base(0.0, 16.5, 4.6, 4.6, -10.0, YB - 0.65, 6.2)

	# Ornate 14m timber & cobalt-porcelain turntable bridge centered around (0, YB, 16.5)
	var deck_m := BoxMesh.new()
	deck_m.size = Vector3(7.2, 0.65, 14.0)
	var dmi := MeshInstance3D.new()
	dmi.mesh = deck_m
	dmi.material_override = look.mats[&"porcelain"]
	dmi.position = Vector3(0.0, -0.325, 0.0)
	_bridge_pivot.add_child(dmi)

	var rail_m := BoxMesh.new()
	rail_m.size = Vector3(0.28, 0.85, 13.8)
	for sx: float in [-3.46, 3.46]:
		var rm := MeshInstance3D.new()
		rm.mesh = rail_m
		rm.material_override = look.mats[&"timber"]
		rm.position = Vector3(sx, 0.42, 0.0)
		_bridge_pivot.add_child(rm)
	var trim_m := BoxMesh.new()
	trim_m.size = Vector3(7.4, 0.24, 0.45)
	for sz: float in [-6.7, 6.7]:
		var tm := MeshInstance3D.new()
		tm.mesh = trim_m
		tm.material_override = look.mats[&"brass"]
		tm.position = Vector3(0.0, 0.02, sz)
		_bridge_pivot.add_child(tm)

	# Bridge colliders (start off while rotated sideways, turn solid cleanly when aligned!)
	var bs := world.add({"kind": "box", "cx": 0.0, "cz": 16.5, "hx": 3.6, "hz": 7.0, "bottom": YB - 0.65, "top": YB, "tag": "north_bridge"})
	bs.set_off(true)
	_bridge_solids.append(bs)


func _build_island1_pier_and_court() -> void:
	const YP := 14.0
	const YC := 12.0

	# North Landing Pier (Z = 23.5..35.0, Y = 14.0)
	kit.island_base(0.0, 29.0, 21.0, 14.0, -10.0, YP - 1.2, 1.1)
	kit.slab(&"slate", -9.5, 9.5, 23.5, 35.0, YP, 1.2, {"rim": &"timber"})
	kit.bamboo_ladder(Vector3(-9.55, water_surf.level - 0.4, 29.5), Vector3(1.0, 0.0, 0.0), YP)
	kit.bamboo_ladder(Vector3(9.55, water_surf.level - 0.4, 29.5), Vector3(-1.0, 0.0, 0.0), YP)
	kit.lamp_post(_root, Vector3(-7.2, YP, 26.0))
	kit.lamp_post(_root, Vector3(7.2, YP, 26.0))

	# Velvet-Palm Return Pad #1 on East flank of Landing Pier -> clean parabolic arc into Morb's Gazebo
	_velvet_palm(Vector3(-6.8, YP, 29.0), Vector3(1.2, 22.8, -25.2), 1.05)

	# Flush Staircase down into the Porcelain Court (Z = 35.0..40.0, Y = 12.0..14.0)
	kit.staircase(-4.6, 4.6, 35.0, 40.0, YC, YP, "-z", -10.0)
	kit.rail(Vector3(-9.3, YP, 35.0), Vector3(-4.6, YP, 35.0))
	kit.rail(Vector3(4.6, YP, 35.0), Vector3(9.3, YP, 35.0))

	# Main Porcelain Court Arena (X = -15..15, Z = 40..65, Y = 12.0)
	kit.island_base(0.0, 52.5, 34.0, 28.0, -10.0, YC - 1.2, 2.2)
	kit.slab(&"porcelain", -15.0, 15.0, 40.0, 65.0, YC, 1.4, {"rim": &"slate"})
	kit.slab(&"slate", -15.0, -4.6, 35.0, 40.0, YP, 1.2)
	kit.slab(&"slate", 4.6, 15.0, 35.0, 40.0, YP, 1.2)
	kit.bamboo_ladder(Vector3(-15.05, water_surf.level - 0.4, 52.5), Vector3(1.0, 0.0, 0.0), YC)
	kit.bamboo_ladder(Vector3(15.05, water_surf.level - 0.4, 54.0), Vector3(-1.0, 0.0, 0.0), YC)

	# Flanking Elevated Temple Galleries (Z = 53..63, Y = 15.2) + Wall-Run Ribbons — leaves Z=40..48.5 open to West Reef & East Lagoon!
	kit.slab(&"slate", -15.0, -10.5, 53.0, 63.0, 15.2, 0.9)
	kit.slab(&"slate", 10.5, 15.0, 53.0, 63.0, 15.2, 0.9)
	kit.wall_run_ribbon(-15.4, -14.8, 12.0, 16.4, 49.5, 62.5, 1.0)
	kit.wall_run_ribbon(14.8, 15.4, 12.0, 16.4, 49.5, 62.5, -1.0)
	# Side stairs up to elevated galleries (flush from Court Y=12.0 up to Gallery Y=15.2)
	kit.staircase(-14.6, -11.0, 49.0, 53.5, YC, 15.2, "+z", 8.0)
	kit.staircase(11.0, 14.6, 49.0, 53.5, YC, 15.2, "+z", 8.0)
	# Open flush threshold step connecting Porcelain Court cleanly onto West Secret Reef
	kit.slab(&"slate", 14.6, 15.8, 41.0, 48.0, 11.75, 0.9, {"bevel": false, "tag": "reef_step"})

	# Decorative ceramic cover planters inside Court
	for cx: float in [-7.5, 7.5]:
		for cz: float in [47.0, 56.5]:
			kit.box(&"timber", cx - 1.2, cx + 1.2, YC, YC + 1.25, cz - 1.2, cz + 1.2)
			kit.box(&"porcelain", cx - 0.9, cx + 0.9, YC + 1.25, YC + 1.65, cz - 0.9, cz + 0.9)

	mach.pad(-9.5, 9.5, 23.5, 35.0, YP, 0.0, {"x": 0.0, "y": YP + 0.05, "z": 29.0, "yaw": 0.0})
	mach.pad(-15.0, 15.0, 40.0, 65.0, YC, 0.0, {"x": 0.0, "y": YC + 0.05, "z": 42.5, "yaw": 0.0})
	kills.append([-45.0, 45.0, 12.0, 92.0, 3.5])


func _build_west_secret_reef() -> void:
	# West Secret Basalt Reef (X = 15..26, Z = 40..50, Y = 11.5) shattered by Titan Echo slam on Little Table!
	const YR := 11.5
	kit.island_base(20.5, 44.5, 11.0, 12.0, -10.0, YR - 1.0, 3.8)
	kit.slab(&"slate", 15.0, 26.0, 40.0, 50.0, YR, 1.1)
	kit.lamp_post(_root, Vector3(24.0, YR, 48.0))

	# Breakable Violet-Fissured Basalt Monolith Seal sheltering Golden Teapot Stash (+$500)
	_west_seal_node = Node3D.new()
	_west_seal_node.position = Vector3(19.5, YR, 44.0)
	_root.add_child(_west_seal_node)
	var sm := MeshInstance3D.new()
	var sbm := BoxMesh.new()
	sbm.size = Vector3(3.4, 4.2, 3.4)
	sm.mesh = sbm
	sm.material_override = look.mats[&"basalt"]
	sm.position = Vector3(0.0, 2.1, 0.0)
	_west_seal_node.add_child(sm)
	var crown := MeshInstance3D.new()
	var crm := BoxMesh.new()
	crm.size = Vector3(1.8, 1.2, 1.8)
	crown.mesh = crm
	crown.material_override = look.mats[&"glow_violet"]
	crown.position = Vector3(0.0, 4.5, 0.0)
	_west_seal_node.add_child(crown)

	_west_seal_solid = world.add({"kind": "box", "cx": 19.5, "cz": 44.0, "hx": 1.8, "hz": 1.8, "bottom": YR, "top": YR + 4.5, "tag": "basalt_seal"})
	_west_cache_stash = _add_stash(Vector3(23.5, YR, 44.0), 500, "TITAN SEAL TEAPOT CACHE", false)
	kit.bamboo_ladder(Vector3(20.5, water_surf.level - 0.4, 50.05), Vector3(0.0, 0.0, -1.0), YR)

	west_seal_target = Target.new(9312, 19.5, 44.0, YR, {"r": 2.0, "h": 4.4, "max": 100.0, "hp": 100.0})
	west_seal_target.data["impervious"] = true
	west_seal_target.data["on_hit"] = func(_pt: Variant, _from: Variant, _amt: float) -> void:
		if _west_seal_broken:
			return
		audio.cue(LtAudio.SND_SMASH, Vector3(19.5, YR + 2.0, 44.0), 0.72, 48.0, 0.60)
		if Game.fx != null:
			Game.fx.sparks(Vector3(19.5, YR + 2.2, 44.0), 10, 6.0, null, 0xa85cff)
		if Game.hud != null:
			Game.hud.toast("TOO THICK — STOMP THE MINI ROCK ON MORB'S TABLE!", 2.2)
		audio.announce("MORB", "morb_seal_hint", "Terribly thick basalt, that seal. If you hop onto my table and give that tiny violet rock a firm stomp, it should crack wide open.")


func _build_east_lotus_shortcut() -> void:
	# 3 Raiseable Porcelain Lotus Stepping Pillars + Aerial Lantern Swing Pole across East Lagoon (X = -21..-16, Z = 44..67)
	var coords: Array = [Vector3(-18.5, 12.6, 46.0), Vector3(-18.5, 13.8, 52.5), Vector3(-18.5, 14.8, 59.0)]
	for i in coords.size():
		var cp: Vector3 = coords[i]
		var pn := Node3D.new()
		pn.position = Vector3(cp.x, 6.0, cp.z)
		_root.add_child(pn)
		var col := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 2.0
		cm.bottom_radius = 1.4
		cm.height = 6.5
		cm.radial_segments = 10
		col.mesh = cm
		col.material_override = look.mats[&"porcelain"]
		col.position = Vector3(0.0, -3.25, 0.0)
		pn.add_child(col)
		var rim := MeshInstance3D.new()
		var rm := TorusMesh.new()
		rm.inner_radius = 1.75
		rm.outer_radius = 2.1
		rm.rings = 14
		rm.ring_segments = 5
		rim.mesh = rm
		rim.material_override = look.mats[&"glow_emerald"]
		pn.add_child(rim)
		pn.set_meta(&"target_y", cp.y)
		_east_lotus_nodes.append(pn)

		var ps := world.add({"kind": "disc", "cx": cp.x, "cz": cp.z, "r": 2.0, "bottom": cp.y - 6.0, "top": cp.y, "tag": "lotus_pillar"})
		ps.set_off(true)
		_east_lotus_solids.append(ps)

	# Grounded wooden Torii stanchion & Lantern Swing Pole leaping cleanly onto open Belfry SE Terrace
	kit.pole_lantern(Vector3(-15.5, 17.5, 63.0), "x", 2.2, -8.0)
	kit.box(&"timber", -18.1, -12.9, 18.7, 19.15, 62.72, 63.28, {"solid": false})
	kit.box(&"roof", -18.5, -12.5, 19.15, 19.45, 62.6, 63.4, {"solid": false})


func _build_belfry_terrace() -> void:
	const YB := 15.5
	const YC := 12.0
	# Flush Twin Staircases up from Porcelain Court (Z = 61..65)
	kit.staircase(-9.5, -5.0, 61.0, 65.0, YC, YB, "+z", 8.0)
	kit.staircase(5.0, 9.5, 61.0, 65.0, YC, YB, "+z", 8.0)

	# Belfry Terrace Platform (X = -14..14, Z = 65..84, Y = 15.5)
	kit.island_base(0.0, 74.5, 30.0, 21.0, -10.0, YB - 1.2, 4.4)
	kit.slab(&"slate", -14.0, 14.0, 65.0, 84.0, YB, 1.4, {"rim": &"timber"})
	kit.rail(Vector3(-13.8, YB, 65.2), Vector3(-13.8, YB, 74.4))
	kit.rail(Vector3(-13.8, YB, 76.6), Vector3(-13.8, YB, 83.8))
	kit.rail(Vector3(13.8, YB, 65.2), Vector3(13.8, YB, 74.4))
	kit.rail(Vector3(13.8, YB, 76.6), Vector3(13.8, YB, 83.8))
	kit.rail(Vector3(-13.8, YB, 83.8), Vector3(13.8, YB, 83.8))
	# Leave -13.8..-9.5 open for the East Lagoon Lantern Pole swing landing!
	kit.rail(Vector3(-5.0, YB, 65.2), Vector3(5.0, YB, 65.2))
	kit.rail(Vector3(9.5, YB, 65.2), Vector3(13.8, YB, 65.2))
	kit.bamboo_ladder(Vector3(-14.05, water_surf.level - 0.4, 75.5), Vector3(1.0, 0.0, 0.0), YB)
	kit.bamboo_ladder(Vector3(14.05, water_surf.level - 0.4, 75.5), Vector3(-1.0, 0.0, 0.0), YB)

	# Grand North Anchor Belfry Pavillion & Shootable Golden Bell (0, YB + 2.8, 76.0)
	kit.pagoda_arch(-5.2, 5.2, 76.0, YB, 6.4, true)
	var bell_m := CylinderMesh.new()
	bell_m.top_radius = 0.65
	bell_m.bottom_radius = 1.25
	bell_m.height = 1.85
	bell_m.radial_segments = 12
	var bell := MeshInstance3D.new()
	bell.mesh = bell_m
	bell.material_override = look.mats[&"brass"]
	bell.position = Vector3(0.0, YB + 3.4, 76.0)
	_root.add_child(bell)

	var beam_m := CylinderMesh.new()
	beam_m.top_radius = 0.22
	beam_m.bottom_radius = 0.22
	beam_m.height = 1.9
	var hang := MeshInstance3D.new()
	hang.mesh = beam_m
	hang.material_override = look.mats[&"timber"]
	hang.position = Vector3(0.0, YB + 5.1, 76.0)
	_root.add_child(hang)

	var clapper := MeshInstance3D.new()
	var clm := SphereMesh.new()
	clm.radius = 0.42
	clapper.mesh = clm
	clapper.material_override = look.mats[&"brass"]
	clapper.position = Vector3(0.0, YB + 2.35, 76.0)
	_root.add_child(clapper)

	var b_ring_m := TorusMesh.new()
	b_ring_m.inner_radius = 1.15
	b_ring_m.outer_radius = 1.38
	b_ring_m.rings = 16
	b_ring_m.ring_segments = 5
	_bell_ring = MeshInstance3D.new()
	_bell_ring.mesh = b_ring_m
	_bell_ring.material_override = look.mats[&"glow_gold"]
	_bell_ring.position = Vector3(0.0, YB + 2.4, 76.0)
	_root.add_child(_bell_ring)

	anchor_bell_target = Target.new(9311, 0.0, 76.0, YB + 2.0, {"r": 1.45, "h": 2.8, "max": 100.0, "hp": 100.0})
	anchor_bell_target.data["impervious"] = true
	anchor_bell_target.data["on_hit"] = func(_pt: Variant, _from: Variant, _amt: float) -> void:
		ring_anchor_bell()

	# Velvet-Palm Return Pad #2 back to Gazebo + Optional Belfry Eaves Stash (+$400)
	_velvet_palm(Vector3(-9.5, YB, 72.5), Vector3(2.64, 28.0, -50.2), 1.36)
	_add_stash(Vector3(10.2, YB, 72.5), 400, "BELFRY LANTERN CACHE")
	kit.lamp_post(_root, Vector3(-11.0, YB, 81.0))
	kit.lamp_post(_root, Vector3(11.0, YB, 81.0))

	# Twilight Sea Exit Portal Shrine at Z = 80.5 (glows violet-gold once bell is rung!)
	_portal_mat = look.make_spectral_mat(2.0, LtLook.VIOLET_TITAN, 0.85)
	var pm := TorusMesh.new()
	pm.inner_radius = 1.85
	pm.outer_radius = 2.25
	pm.rings = 24
	pm.ring_segments = 6
	_portal_ring = MeshInstance3D.new()
	_portal_ring.mesh = pm
	_portal_ring.material_override = _portal_mat
	_portal_ring.position = Vector3(0.0, YB + 0.15, 80.8)
	_portal_ring.visible = false
	_root.add_child(_portal_ring)

	mach.pad(-14.0, 14.0, 65.0, 84.0, YB, 0.0, {"x": 0.0, "y": YB + 0.05, "z": 70.0, "yaw": 0.0})


func _velvet_palm(pos: Vector3, launch_vel: Vector3, lock_t: float) -> void:
	kit.slab(&"porcelain", pos.x - 1.45, pos.x + 1.45, pos.z - 1.45, pos.z + 1.45, pos.y + 0.10, 0.16, {"rim": &"brass", "bevel": false})
	var hand := Node3D.new()
	hand.position = pos + Vector3(0.0, 0.14, 0.0)
	hand.rotation.y = atan2(launch_vel.x, launch_vel.z)
	_root.add_child(hand)

	# Sculpted palm-up royal plum velvet glove resting on cushion
	var palm := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(1.15, 0.24, 1.15)
	palm.mesh = pm
	palm.material_override = look.mats[&"velvet_unit"]
	palm.position = Vector3(0.0, 0.12, 0.0)
	hand.add_child(palm)

	var cuff := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.48
	cm.bottom_radius = 0.56
	cm.height = 0.26
	cuff.mesh = cm
	cuff.material_override = look.mats[&"brass"]
	cuff.position = Vector3(0.0, 0.14, -0.78)
	cuff.rotation.x = PI * 0.5
	hand.add_child(cuff)

	var fing_m := BoxMesh.new()
	fing_m.size = Vector3(0.22, 0.20, 0.85)
	for fi in 4:
		var fg := MeshInstance3D.new()
		fg.mesh = fing_m
		fg.material_override = look.mats[&"velvet_unit"]
		fg.position = Vector3(-0.39 + float(fi) * 0.26, 0.22, 0.86)
		fg.rotation.x = -0.30
		hand.add_child(fg)

	var thumb := MeshInstance3D.new()
	thumb.mesh = fing_m
	thumb.material_override = look.mats[&"velvet_unit"]
	thumb.position = Vector3(0.68, 0.22, 0.25)
	thumb.rotation.y = -0.58
	thumb.rotation.x = -0.25
	hand.add_child(thumb)

	var vp := VelvetPalm.new()
	vp.pos = pos
	vp.vel = launch_vel
	vp.lock_t = lock_t
	var rm := TorusMesh.new()
	rm.inner_radius = 1.24
	rm.outer_radius = 1.32
	rm.rings = 20
	rm.ring_segments = 5
	vp.ring = MeshInstance3D.new()
	vp.ring.mesh = rm
	vp.ring.material_override = look.mats[&"brass"]
	vp.ring.position = pos + Vector3(0.0, 0.32, 0.0)
	_root.add_child(vp.ring)
	palms.append(vp)


func _add_stash(pos: Vector3, amount: int, label: String, start_open: bool = true) -> Stash:
	var st := Stash.new()
	st.pos = pos
	st.amount = amount
	st.label = label
	st.root = Node3D.new()
	st.root.position = pos
	st.root.visible = start_open
	_root.add_child(st.root)

	# Ornate Golden Teapot (brass belly + porcelain finial lid + spout + handle)
	var pot := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 0.44
	pm.height = 0.64
	pot.mesh = pm
	pot.material_override = look.mats[&"brass"]
	pot.position = Vector3(0.0, 0.46, 0.0)
	st.root.add_child(pot)

	var lid := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 0.14
	lid.mesh = lm
	lid.material_override = look.mats[&"porcelain_unit"]
	lid.position = Vector3(0.0, 0.84, 0.0)
	st.root.add_child(lid)

	var spout := MeshInstance3D.new()
	var spm := CylinderMesh.new()
	spm.top_radius = 0.05
	spm.bottom_radius = 0.11
	spm.height = 0.52
	spout.mesh = spm
	spout.material_override = look.mats[&"brass"]
	spout.position = Vector3(0.42, 0.56, 0.0)
	spout.rotation.z = -0.88
	st.root.add_child(spout)

	var hdl := MeshInstance3D.new()
	var hm := TorusMesh.new()
	hm.inner_radius = 0.14
	hm.outer_radius = 0.21
	hm.rings = 10
	hm.ring_segments = 4
	hdl.mesh = hm
	hdl.material_override = look.mats[&"brass"]
	hdl.position = Vector3(-0.42, 0.50, 0.0)
	st.root.add_child(hdl)

	var rm := TorusMesh.new()
	rm.inner_radius = 0.74
	rm.outer_radius = 0.82
	rm.rings = 16
	rm.ring_segments = 4
	st.ring = MeshInstance3D.new()
	st.ring.mesh = rm
	st.ring.material_override = look.mats[&"glow_gold"]
	st.ring.position = Vector3(0.0, 0.92, 0.0)
	st.root.add_child(st.ring)
	stashes.append(st)
	return st


func drop_north_bridge() -> void:
	_bridge_down = true


func raise_east_lotus() -> void:
	_east_lotus_up = true
	for s: World.Solid in _east_lotus_solids:
		s.set_off(false)


func shatter_west_seal() -> void:
	if _west_seal_broken:
		return
	_west_seal_broken = true
	_west_seal_node.visible = false
	_west_seal_solid.set_off(true)
	if Game.combat != null:
		Game.combat.targets.erase(west_seal_target)
	_west_cache_stash.root.visible = true
	audio.cue(LtAudio.SND_SHATTER, Vector3(19.5, 13.0, 44.0), 0.95, 75.0, 0.88)
	if Game.fx != null:
		Game.fx.sparks(Vector3(19.5, 13.0, 44.0), 26, 9.5, null, 0xa85cff)
		Game.fx.explosion(Vector3(19.5, 13.0, 44.0), 3.6)
	if Game.hud != null:
		Game.hud.toast("TITAN ECHO SHATTERED THE BASALT SEAL!", 2.6)


func ring_anchor_bell() -> void:
	if bell_rung:
		return
	bell_rung = true
	portal_open = true
	_portal_ring.visible = true
	_bell_ring.material_override = look.mats[&"glow_emerald"]
	audio.cue(LtAudio.SND_BELL, Vector3(0.0, 18.0, 76.0), 1.0, 120.0, 0.90)
	if Game.fx != null:
		Game.fx.sparks(Vector3(0.0, 18.5, 76.0), 32, 10.0, null, 0xf5be48)
		Game.fx.explosion(Vector3(0.0, 18.5, 76.0), 3.0)
	Game.add_money(1000)
	if Game.hud != null:
		Game.hud.toast("NORTH ANCHOR BELL RUNG!  +$1000", 2.8)
	audio.announce("MORB", "morb_victory", "Ah, the North Anchor Bell! Listen to that ring — the brass pin has seated itself cleanly. Whenever you are ready, the Lagoon and Windmill Spire await.")


func register_targets() -> void:
	if Game.combat == null:
		return
	for t: Target in [rim_clasp_target, anchor_bell_target]:
		if not Game.combat.targets.has(t):
			Game.combat.targets.append(t)
	if not _west_seal_broken and not Game.combat.targets.has(west_seal_target):
		Game.combat.targets.append(west_seal_target)
	diorama.register_targets()


func cleanup_targets() -> void:
	if Game.combat != null:
		Game.combat.targets.erase(rim_clasp_target)
		Game.combat.targets.erase(anchor_bell_target)
		Game.combat.targets.erase(west_seal_target)
	diorama.cleanup_targets()


func reset_state() -> void:
	_bridge_down = false
	_bridge_ang = deg_to_rad(84.0)
	_bridge_pivot.rotation.y = _bridge_ang
	for s: World.Solid in _bridge_solids:
		s.set_off(true)
	_east_lotus_up = false
	_east_lotus_y = 6.0
	for n in _east_lotus_nodes:
		n.position.y = 6.0
	for s: World.Solid in _east_lotus_solids:
		s.set_off(true)
	_west_seal_broken = false
	_west_seal_node.visible = true
	_west_seal_solid.set_off(false)
	if Game.combat != null and not Game.combat.targets.has(west_seal_target):
		Game.combat.targets.append(west_seal_target)
	_west_cache_stash.root.visible = _west_cache_stash.taken
	bell_rung = false
	portal_open = false
	_portal_ring.visible = false
	_bell_ring.material_override = look.mats[&"glow_gold"]
	diorama.reset_state()


func tick(dt: float, P: Player) -> void:
	var t := Game.time
	if _windmill_blades != null:
		_windmill_blades.rotation.x += dt * 0.65
	if _cork_node != null:
		_cork_node.position.y = 12.6 + sin(t * 1.4) * 0.16

	# Animate North Turntable Bridge rotation & sync collision only once aligned
	var target_ang := 0.0 if _bridge_down else deg_to_rad(84.0)
	_bridge_ang = lerpf(_bridge_ang, target_ang, minf(1.0, dt * 5.2))
	_bridge_pivot.rotation.y = _bridge_ang
	var solid_on := _bridge_down and absf(_bridge_ang) < 0.25
	for s: World.Solid in _bridge_solids:
		if s.off == solid_on:
			s.set_off(not solid_on)

	# Animate East Lotus Pillars rising from turquoise sea
	if _east_lotus_up and _east_lotus_y < 15.0:
		_east_lotus_y = minf(15.0, _east_lotus_y + dt * 9.0)
		for n in _east_lotus_nodes:
			var ty := float(n.get_meta(&"target_y", 13.0))
			n.position.y = lerpf(n.position.y, ty, minf(1.0, dt * 6.5))

	# Rotate Belfry Bell ring & Exit Portal halo
	if _bell_ring != null:
		_bell_ring.rotation.y += dt * 1.6
	if _portal_ring.visible:
		_portal_ring.rotation.y += dt * 1.8
		_portal_ring.position.y = 15.7 + sin(t * 2.4) * 0.15
		_portal_mat.set_shader_parameter(&"pulse", 0.5 + 0.5 * sin(t * 5.0))

	# Update Velvet-Palm Express Return Pads
	for vp in palms:
		vp.cd = maxf(0.0, vp.cd - dt)
		vp.ring.position.y = vp.pos.y + 0.35 + 0.12 * sin(t * 3.8)
		if P != null and not P.dead and vp.cd <= 0.0:
			if Vector2(P.x - vp.pos.x, P.z - vp.pos.z).length() < 1.55 and absf(P.y - vp.pos.y) < 1.35:
				vp.cd = 1.2
				P.vy = vp.vel.y
				P.vx = vp.vel.x
				P.vz = vp.vel.z
				P.grounded = false
				P.long_j = true
				P.wall_lock = vp.lock_t
				P.coyote_t = 0.0
				P.air_jump = true
				audio.cue(LtAudio.SND_POLE, vp.pos, 0.90, 48.0, 1.3)
				if Game.hud != null:
					Game.hud.toast("VELVET PALM FLICK!", 1.2)

	# Stashes pickup
	for st in stashes:
		if st.taken or not st.root.visible:
			continue
		st.ring.rotation.y += dt * 2.2
		st.ring.position.y = 0.95 + sin(t * 3.0) * 0.1
		if P != null and not P.dead and Vector2(P.x - st.pos.x, P.z - st.pos.z).length() < 1.85 and absf(P.y - st.pos.y) < 2.2:
			st.taken = true
			st.root.visible = false
			Game.add_money(st.amount)
			audio.cue(LtAudio.SND_BELL, st.pos, 0.85, 35.0, 1.15)
			if Game.hud != null:
				Game.hud.toast("%s  +$%d" % [st.label, st.amount], 2.4)


func _omni(pos: Vector3, col: Color, energy: float, rng: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	_root.add_child(l)
	return l
