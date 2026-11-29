class_name LittleTableLevel
extends Level
## THE LITTLE TABLE — THE VIOLET SHALLOWS (Vertical Slice):
## A tranquil twilight archipelago tethered 1:20 to the jade diorama in Morb's central gazebo.
## Climb or shoot the Little Table to lower the drawbridge, hurl Porcelain Colossi into the sea,
## Titan-Slam the diorama to drop a 20x Spectral Echo onto Island 1, and ring the North Anchor Bell.

var loadout: Array = ["pistol", "rifle", "shotgun"]
var equip := "rifle"

var look := {
	"ao": 0.72, "ao_radius": 1.25, "ao_fade": 70.0,
	"mist": 0.0020, "mist_falloff": 0.02, "mist_y": -10.0, "mist_color": [0.55, 0.39, 0.53], "mist_glow": [0.18, 0.10, 0.12], "mist_light": [0.42, 0.34, -0.84],
	"bloom": 0.32, "bloom_threshold": 0.82, "bloom_knee": 0.18, "bloom_hot": 0.58, "bloom_luma": 0.35, "bloom_spread": 0.72,
	"scurve": 0.10, "saturation": 1.08, "vibrance": 0.20,
	"shadow_tint": [0.92, 0.90, 1.06], "high_tint": [1.04, 0.96, 0.96],
	"vignette": 0.22, "vignette_tint": [0.03, 0.015, 0.04], "grain": 0.010, "sharpen": 0.20,
}

var lt_look: LtLook
var mach: FwhMachines
var audio: LtAudio
var units: LtUnits
var diorama: LtDiorama
var lw: LtWorld
var nav: LtNav
var bo: Blockout = null

var _sky: MeshInstance3D = null
var _sun_was := Transform3D.IDENTITY
var _reinforce_was := Callable()
var _was_slamming := false

var _pier_sent := false
var _court_sent := false
var _pincher_sent := false
var _belfry_sent := false
var _seal_hint_done := false


func build() -> void:
	world.fall_reset_y = -24.0
	world.drone_leash = true
	world.target_spots = []
	world.clerk_spot = [0.0, -900.0]
	world.pickup_spots = [
		[0.0, 6.2, 14.0],       # Gazebo north terrace
		[0.0, 29.0, 14.0],      # North Landing Pier
		[-12.5, 52.0, 15.2],    # Porcelain Court East high gallery
		[12.5, 52.0, 15.2],     # Porcelain Court West high gallery
		[0.0, 70.0, 15.5],      # Anchor Belfry terrace
	]

	lt_look = LtLook.new()
	lt_look.make()
	_sky_dome()
	_render_state()

	mach = FwhMachines.new(world)
	audio = LtAudio.new()
	audio.load_all()
	units = LtUnits.new(self, world, lt_look, audio)
	diorama = LtDiorama.new(self, world, lt_look, units, audio)
	lw = LtWorld.new(self, world, lt_look, mach, diorama, audio)
	lw.build()

	bo = Blockout.new(self, {
		"id": id,
		"name": "THE LITTLE TABLE",
		"drone_leash": true,
		"on_enter_stage": _on_enter_stage,
		"on_complete": _on_complete,
	})
	bo._guide_on = false
	bo._guide_root.visible = false
	_define_stages()
	bo.build_checkpoints()

	portals.append({
		"id": "lt_exit_hub",
		"label": "RETURN TO FOINT CITY",
		"x": 0.0,
		"y": 15.5,
		"z": 80.8,
		"radius": 2.4,
		"to": "hub",
		"spawn_at": "",
		"active": func() -> bool: return lw.portal_open,
	})


func on_enter() -> void:
	Config.pole_swing = 1
	Config.wall_run = 1
	Config.wall_jump = 1
	lw.register_targets()
	if Game.enemies != null:
		_reinforce_was = Game.enemies.on_reinforce
		Game.enemies.on_reinforce = Callable()
	nav = LtNav.new(world)
	units.nav = nav
	_populate_island1()
	bo.on_level_entered()
	audio.announce("MORB", "morb_welcome", "Ah, welcome to the Shallows! Do mind the Little Table — the North Bridge clasp has slipped, so give that tiny golden latch a tap and the real bridge behind you should fall right into place.")


func on_exit() -> void:
	Config.restore_defaults()
	if Game.view != null and Game.view.sun != null:
		Game.view.sun.global_transform = _sun_was
	if Game.enemies != null:
		Game.enemies.on_reinforce = _reinforce_was
	lw.cleanup_targets()
	audio.reset_history()
	units.clear()
	if bo != null:
		bo.dispose()


func camera_placed(cam: Vector3, _real_dt: float) -> void:
	if _sky != null:
		_sky.global_position = cam


func after_animator(an: Animator, dt: float) -> void:
	if diorama != null:
		diorama.sync_mirror(an, Game.player, dt)


func tick(dt: float) -> void:
	var P := Game.player
	audio.update(dt)
	bo.update(dt, P, Game.combat)
	mach.update(dt, P)
	units.update(dt, P)
	diorama.update(dt, P)
	lw.tick(dt, P)

	if P == null or P.dead:
		_was_slamming = false
		return

	# Detect Ground-Slam on the Little Table -> triggers 20x Spectral Titan Echo on real island!
	if P.slam_hit != null or (_was_slamming and not P.slamming and P.grounded):
		if diorama.on_table(P.x, P.z) and P.y >= 14.6:
			var wp := LtDiorama.to_world(Vector3(P.x, P.y, P.z), 12.0)
			diorama.spawn_titan_echo(wp, Vector3(P.x, P.y + 0.15, P.z))
	_was_slamming = P.slamming

	# North Landing Pier: Kite-Drone swoops down from high twilight sky when crossing Pier
	if not _pier_sent and P.z > 23.0 and P.z < 38.0:
		_pier_sent = true
		units.spawn("kite", Vector3(0.0, 30.0, 38.0), PI, {"no_respawn": true}).set_meta(&"wave", "pier")

	# Porcelain Court: high-altitude Kite-Drone arrives aloft
	if not _court_sent and P.z > 39.0 and P.z < 65.0:
		_court_sent = true
		units.spawn("kite", Vector3(-9.5, 30.5, 56.0), PI, {"no_respawn": true}).set_meta(&"wave", "court")

	# Table-Gremlin "Pincher" Sky-Hand Raid mid-Court!
	if not _pincher_sent and ((P.z > 48.0 and P.z < 64.0) or (units.colossus_bot != null and not units.colossus_bot.dead and units.colossus_bot.hp < units.colossus_bot.max * 0.72)):
		_pincher_sent = true
		diorama.trigger_pincher()

	# West Reef Basalt Seal hint if player swims or walks right up to the giant violet basalt seal
	if not _seal_hint_done and not diorama.seal_broken and Vector2(P.x - 19.5, P.z - 44.0).length() < 7.5:
		_seal_hint_done = true
		audio.announce("MORB", "morb_seal_hint", "Terribly thick basalt, that seal. If you hop onto my table and give that tiny violet rock a firm stomp, it should crack wide open.")

	# Anchor Belfry: Kite-Drone swoops from upper twilight clouds
	if not _belfry_sent and P.z > 64.5 and P.z < 83.0:
		_belfry_sent = true
		units.spawn("kite", Vector3(0.0, 31.5, 76.5), PI, {"no_respawn": true}).set_meta(&"wave", "belfry")

	# Soft fall recovery if knocked beneath sea abyss
	for k: Array in lw.kills:
		if P.x > float(k[0]) and P.x < float(k[1]) and P.z > float(k[2]) and P.z < float(k[3]) and P.y < float(k[4]):
			_fall_back(P)
			break


func _define_stages() -> void:
	bo.stage({
		"id": "gazebo_table",
		"name": "MORB'S GAZEBO",
		"spawn": {"x": 0.0, "y": 14.05, "z": -5.8, "yaw": 0.0},
		"objectives": [
			{"id": "bridge", "kind": "custom", "text": "Tap the Mini Drawbridge Clasp on the Little Table", "at": [0.0, 15.2, -0.35], "radius": 3.0, "guide": false,
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return diorama.bridge_dropped},
		],
	})
	bo.stage({
		"id": "north_pier",
		"name": "TEACUP PIER",
		"spawn": {"x": 0.0, "y": 14.05, "z": 29.0, "yaw": 0.0},
		"objectives": [
			{"id": "enter_court", "kind": "reach", "text": "Cross into the Porcelain Court", "at": [0.0, 12.0, 44.0], "radius": 5.5, "guide": false},
		],
	})
	bo.stage({
		"id": "porcelain_court",
		"name": "PORCELAIN COURT",
		"spawn": {"x": 0.0, "y": 12.05, "z": 42.5, "yaw": 0.0},
		"objectives": [
			{"id": "court_climb", "kind": "reach", "text": "Defeat Lord Kiln-Stride (or splash its Table Figurine!) & ascend to Belfry", "at": [0.0, 15.5, 70.0], "radius": 5.5, "guide": false},
		],
	})
	bo.stage({
		"id": "anchor_belfry",
		"name": "NORTH ANCHOR BELFRY",
		"spawn": {"x": 0.0, "y": 15.55, "z": 70.0, "yaw": 0.0},
		"objectives": [
			{"id": "bell", "kind": "custom", "text": "Shoot or strike the Golden North Anchor Bell", "at": [0.0, 17.5, 76.0], "radius": 4.0, "guide": false,
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return lw.bell_rung},
			{"id": "exit", "kind": "custom", "text": "Step into the Twilight Exit Portal (Press X)", "at": [0.0, 15.5, 80.8], "radius": 2.6, "guide": false,
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return lw.portal_open and P.z > 79.0},
		],
	})


func _populate_island1() -> void:
	# Pre-position Island 1's grounded guardians so zero bots pop into existence & Lord Kiln-Stride's
	# 35cm figurine is already walking on Morb's Little Table right from spawn!
	units.spawn("skitterer", Vector3(-4.5, 14.1, 32.5), PI, {"no_respawn": true}).set_meta(&"wave", "pier")
	units.spawn("skitterer", Vector3(4.5, 14.1, 32.5), PI, {"no_respawn": true}).set_meta(&"wave", "pier")
	units.spawn("colossus", Vector3(0.0, 12.1, 54.0), PI, {"no_respawn": true}).set_meta(&"wave", "court")
	units.spawn("skitterer", Vector3(-7.0, 12.1, 51.0), PI, {"no_respawn": true}).set_meta(&"wave", "court")
	units.spawn("skitterer", Vector3(7.0, 12.1, 51.0), PI, {"no_respawn": true}).set_meta(&"wave", "court")
	units.spawn("skitterer", Vector3(-5.5, 15.6, 74.0), PI, {"no_respawn": true}).set_meta(&"wave", "belfry")
	units.spawn("skitterer", Vector3(5.5, 15.6, 74.0), PI, {"no_respawn": true}).set_meta(&"wave", "belfry")


func _on_enter_stage(_b: Blockout, info: Dictionary) -> void:
	var st := String(info.get("stage", ""))
	if info.get("retry", false):
		mach.sync(0.0)
	_pier_sent = false
	_court_sent = false
	_pincher_sent = false
	_belfry_sent = false
	_seal_hint_done = false
	units.clear()
	lw.reset_state()
	_populate_island1()
	if st != "gazebo_table":
		diorama.trigger_bridge()


func _on_complete(_b: Blockout) -> void:
	if Game.hud != null:
		Game.hud.toast("SLICE COMPLETE — PRESS X AT TWILIGHT PORTAL", 3.2)


func _fall_back(P: Player) -> void:
	P.reset()
	P.invuln = maxf(P.invuln, 1.0)
	Game.rig.snap_to(P)
	if Game.hud != null:
		Game.hud.toast("SHALLOWS RETURN", 1.3)


var checkpoints: Array:
	get:
		return bo.checkpoints if bo != null else []


func load_checkpoint(which: Variant) -> bool:
	return bo.load_cp(which)


func _render_state() -> void:
	var v := Game.view
	v.apply_render_state({
		"background": LtLook.SKY_HORIZON,
		"tone_mapping": View.TONE_ACES,
		"exposure": 1.05,
		"fog": [LtLook.FOG_COLOR, 0.0020],
		"hemi": [Color("8876b8"), Color("5a4468"), 1.38],
		"sun": [Color("ffcaa2"), 3.0],
		"sun_cast": true,
		"sun_lean": false,
		"clip": [0.1, 1600.0],
	})
	_sun_was = v.sun.global_transform
	v.sun.look_at_from_position(LtLook.sun_dir() * 120.0, Vector3(0.0, 12.0, 35.0))
	v.sun.directional_shadow_max_distance = 135.0


func _sky_dome() -> void:
	var m := SphereMesh.new()
	m.radius = 900.0
	m.height = 1800.0
	m.radial_segments = 40
	m.rings = 20
	_sky = MeshInstance3D.new()
	_sky.name = "VioletSky"
	_sky.mesh = m
	_sky.material_override = lt_look.mats[&"sky"]
	_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky.extra_cull_margin = 16384.0
	add_child(_sky)
