class_name SchleedRangeLevel
extends Level
## SCHLEEDTECH PROVING GROUNDS — RANGE 09 ("THE KILN"): 5-zone canyon proving grounds.
## Sector 1: Drop Pad -> Calibration Gantry -> Live-Fire Shield Court (3 leased Pylon relays).
## Sector 2: Kinetic Propulsion Foundry (launch pads, shoot-to-project bridge, Tether-Drones) ->
##   The Prototype Kiln (Unit-09 Bastion O.M.E.N. mini-boss & Extraction Helipad).

var loadout: Array = ["pistol", "rifle", "shotgun"]
var equip := "rifle"

var look := {
	"ao": 0.75, "ao_radius": 1.25, "ao_fade": 70.0,
	"mist": 0.0018, "mist_falloff": 0.02, "mist_y": -10.0, "mist_color": [0.78, 0.48, 0.30], "mist_glow": [0.16, 0.09, 0.03], "mist_light": [0.42, 0.48, -0.77],
	"bloom": 0.34, "bloom_threshold": 0.80, "bloom_knee": 0.18, "bloom_hot": 0.60, "bloom_luma": 0.35, "bloom_spread": 0.75,
	"scurve": 0.12, "saturation": 1.06, "vibrance": 0.18,
	"shadow_tint": [0.96, 0.94, 1.04], "high_tint": [1.05, 0.99, 0.93],
	"vignette": 0.24, "vignette_tint": [0.03, 0.015, 0.01], "grain": 0.012, "sharpen": 0.22,
}

var sr_look: SrLook
var mach: FwhMachines
var audio: SrAudio
var units: SrUnits
var sw: SrWorld
var nav: SrNav
var bo: Blockout = null

var _sky: MeshInstance3D = null
var _sun_was := Transform3D.IDENTITY
var _reinforce_was := Callable()
var _gantry_sent := false
var _court_phase := 0          # 0 idle, 1 wave 1 active, 2 phase 2 (spiders + sweep + relays), 3 cleared
var _court_t := 0.0
var _foundry_sent := false
var _switch_sent := false
var _kiln_phase := 0           # 0 idle, 1 Bastion phase 1, 2 Bastion overdrive, 3 cleared
var _kiln_t := 0.0
var _bastion_bot: Robot = null
var _pa_bridge_done := false
var _pa_court_done := false
var _pa_sector2_done := false
var _pa_foundry_done := false


func build() -> void:
	world.fall_reset_y = -24.0
	world.drone_leash = true
	world.target_spots = []
	world.clerk_spot = [0.0, -900.0]
	world.pickup_spots = [
		[-8.0, 6.2, 13.4],      # Zone 1 booth roof stash ammo
		[5.5, 29.5, 10.0],      # Zone 1 far terrace
		[-9.5, 76.0, 16.0],     # Zone 2 high catwalk
		[-6.0, 93.0, 15.0],     # Zone 3 North gallery
		[-9.5, 112.0, 10.0],    # Zone 3 lower West
		[9.5, 112.0, 10.0],     # Zone 3 lower East
		[-6.5, 179.0, 12.5],    # Zone 4 Foundry Island
		[6.0, 228.0, 15.0],     # Zone 4 Kiln Overlook
		[-18.0, 244.0, 16.2],   # Zone 5 NW flank
		[18.0, 274.0, 16.2],    # Zone 5 SE flank
		[-10.5, 259.5, 12.0],   # Zone 5 arena West
		[10.5, 259.5, 12.0],    # Zone 5 arena East
	]

	sr_look = SrLook.new()
	sr_look.make()
	_sky_dome()
	_render_state()

	mach = FwhMachines.new(world)
	audio = SrAudio.new()
	audio.load_all()
	units = SrUnits.new(self, world, sr_look, audio)
	sw = SrWorld.new(self, world, sr_look, mach, units, audio)
	sw.build()

	bo = Blockout.new(self, {
		"id": id,
		"name": "SCHLEEDTECH RANGE 09",
		"drone_leash": true,
		"on_enter_stage": _on_enter_stage,
		"on_complete": _on_complete,
	})
	bo._guide_on = false
	bo._guide_root.visible = false
	_define_stages()
	bo.build_checkpoints()

	portals.append({
		"id": "sr_exit_hub",
		"label": "EXTRACT TO FOINT CITY",
		"x": 0.0,
		"y": 12.0,
		"z": 289.0,
		"radius": 2.4,
		"to": "hub",
		"spawn_at": "",
		"active": func() -> bool: return sw.kiln_cleared,
	})


func on_enter() -> void:
	Config.pole_swing = 1
	Config.wall_run = 1
	Config.wall_jump = 1
	sw.register_targets()
	if Game.enemies != null:
		_reinforce_was = Game.enemies.on_reinforce
		Game.enemies.on_reinforce = Callable()
	units.set_leaves(true)
	nav = SrNav.new(world)
	units.nav = nav
	units.set_leaves(false)
	bo.on_level_entered()
	audio.announce("pa_welcome", "Attention unscheduled contractor! You have entered SchleedTech Range Zero-Nine. Your unauthorized presence has been upgraded to: Voluntary Stress Test. Please proceed across the Hard-Light Bridge.")


func on_exit() -> void:
	Config.restore_defaults()
	if Game.view != null and Game.view.sun != null:
		Game.view.sun.global_transform = _sun_was
	if Game.enemies != null:
		Game.enemies.on_reinforce = _reinforce_was
	sw.cleanup_targets()
	audio.reset_history()
	units.clear()
	if bo != null:
		bo.dispose()


func camera_placed(cam: Vector3, _real_dt: float) -> void:
	if _sky != null:
		_sky.global_position = cam


func tick(dt: float) -> void:
	var P := Game.player
	audio.update(dt)
	bo.update(dt, P, Game.combat)
	mach.update(dt, P)
	units.update(dt, P)
	sw.tick(dt, P)

	if P == null or P.dead:
		return

	# Zone 1 Bridge PA
	if not _pa_bridge_done and P.z > 9.5 and P.z < 26.0:
		_pa_bridge_done = true
		audio.announce("pa_bridge", "Reminder: SchleedTech Orange Hard-Light is sixty percent denser than Goint Blue. Please ignore the rhythmic capacitor drop-outs. Legal requires us to mention gravity remains active.")

	# Zone 2 Calibration Gantry Bay Alpha trigger
	if not _gantry_sent and P.z > 55.5 and P.z < 75.0:
		_gantry_sent = true
		audio.announce("pa_gantry", "Calibration Gantry telemetry looks great! Deploying automated compliance units from Bay Alpha. Remember: flinching voids your complimentary lanyard.")
		var bay_alpha: SrUnits.Bay = sw.bays.get("alpha")
		if bay_alpha != null:
			units.send(bay_alpha, ["aegis", "aegis"], "gantry", 0.5)
		units.spawn("relay_drone", Vector3(4.0, 12.2, 65.5), PI, {"no_respawn": true}).set_meta(&"wave", "gantry")

	# Zone 3 Live-Fire Shield Court escalation
	_tick_court(dt, P)

	# Zone 4 Propulsion Foundry triggers
	if not _pa_sector2_done and P.z > 139.0 and P.z < 165.0:
		_pa_sector2_done = true
		audio.announce("pa_sector2", "Wait — you actually went through the Sector Two blast gate? Fantastic! Welcome to the Kinetic Propulsion Foundry. Please sign the posthumous waiver with your boots.")

	if not _foundry_sent and P.z > 168.0 and P.z < 192.0:
		_foundry_sent = true
		var bay_beta: SrUnits.Bay = sw.bays.get("beta")
		if bay_beta != null:
			units.send(bay_beta, ["aegis", "arc_spider"], "foundry", 0.4)
		units.spawn("tether_drone", Vector3(-6.0, 13.5, 182.0), 0.0, {"no_respawn": true}).set_meta(&"wave", "foundry")

	if not _pa_foundry_done and P.z > 183.5 and P.z < 204.0:
		_pa_foundry_done = true
		audio.announce("pa_foundry", "Try shooting that glowing amber capacitor pylon! One bullet projects a nine-second hard-light bridge. Legal advises that nine seconds is an optimistic engineering estimate.")

	if not _switch_sent and P.z > 202.0 and P.z < 224.0:
		_switch_sent = true
		units.spawn("aegis", Vector3(0.0, 12.55, 208.5), PI, {"no_respawn": true}).set_meta(&"wave", "switch")
		units.spawn("relay_drone", Vector3(4.5, 13.5, 209.5), PI, {"no_respawn": true}).set_meta(&"wave", "switch")

	# Zone 5 Prototype Kiln boss escalation
	_tick_kiln(dt, P)

	# Soft fall recovery across all canyon gaps
	for k: Array in sw.kills:
		if P.x > float(k[0]) and P.x < float(k[1]) and P.z > float(k[2]) and P.z < float(k[3]) and P.y < float(k[4]):
			_fall_back(P)
			break


func _tick_court(dt: float, P: Player) -> void:
	if _court_phase == 0:
		if P.z >= 91.0 and P.z <= 136.0:
			_court_phase = 1
			_court_t = 0.0
			if not _pa_court_done:
				_pa_court_done = true
				audio.announce("pa_court", "Welcome to the Live-Fire Shield Court! Our Aegis units feature prototype orange energy shields. Try breaking one! Goint's lawyers said it couldn't be done. They were wrong about a lot of things.")
			var w_low: SrUnits.Bay = sw.bays.get("w_low")
			var e_low: SrUnits.Bay = sw.bays.get("e_low")
			if w_low != null:
				units.send(w_low, ["aegis"], "court1", 0.4)
			if e_low != null:
				units.send(e_low, ["aegis"], "court1", 0.8)
			units.spawn("relay_drone", Vector3(-12.0, 10.5, 118.0), PI, {"no_respawn": true}).set_meta(&"wave", "court1")
			units.spawn("relay_drone", Vector3(12.0, 10.5, 118.0), PI, {"no_respawn": true}).set_meta(&"wave", "court1")
	elif _court_phase == 1:
		_court_t += dt
		if _court_t > 4.0 and units.left("court1") <= 0:
			_court_phase = 2
			_court_t = 0.0
			sw.unlock_relays()
			audio.announce("pa_phase2", "Impressive durability, volunteer! Escalating to Stress Test Tier Two. Releasing Arc-Spiders and activating central Pylon Sweep. Please do not damage the Pylon's three glowing amber cooling relays. Seriously, those are leased.")
			if Game.hud != null:
				Game.hud.toast("RELAYS EXPOSED — DESTROY ALL 3", 2.2)
			var w_up: SrUnits.Bay = sw.bays.get("w_up")
			var e_up: SrUnits.Bay = sw.bays.get("e_up")
			var w_low: SrUnits.Bay = sw.bays.get("w_low")
			var e_low: SrUnits.Bay = sw.bays.get("e_low")
			if w_up != null:
				units.send(w_up, ["aegis"], "court2", 0.4)
			if e_up != null:
				units.send(e_up, ["aegis"], "court2", 0.7)
			if w_low != null:
				units.send(w_low, ["arc_spider", "arc_spider"], "court2", 0.5)
			if e_low != null:
				units.send(e_low, ["arc_spider", "arc_spider"], "court2", 0.9)
			units.spawn("relay_drone", Vector3(0.0, 14.5, 126.0), PI, {"no_respawn": true}).set_meta(&"wave", "court2")
	elif _court_phase == 2:
		if sw.broken_relays() >= 3:
			_court_phase = 3
			sw.open_exit_gate()
			for r in units.bots:
				if not r.dead and not r.gone and Game.combat != null and String(r.get_meta(&"wave", "")).begins_with("court"):
					Game.combat.damage(r, 9999.0, Vector3(0.0, 10.0, 112.0), 4.0, null, false)
			Game.add_money(1000)
			audio.announce("pa_clear", "Okay, you broke all three leased relays. Fantastic data though! Sector Two Blast Gate is opening. Please exit through the gate before accounting arrives.")
			if Game.hud != null:
				Game.hud.toast("SECTOR 2 BLAST GATE OPEN  +$1000", 2.6)


func _tick_kiln(dt: float, P: Player) -> void:
	if _kiln_phase == 0:
		if P.z >= 239.0 and P.z <= 284.0:
			_kiln_phase = 1
			_kiln_t = 0.0
			_bastion_bot = null
			sw.furnace_active = true
			audio.announce("pa_boss", "Congratulations on reaching the Prototype Kiln! Meet Unit Zero-Nine Bastion — our unreleased O.M.E.N. war frame. Try not to scratch the crimson plate, and definitely take out its Tether-Drones first.")
			if Game.hud != null:
				Game.hud.toast("UNIT-09 BASTION — DEPLOYING", 2.4)
			var boss_bay: SrUnits.Bay = sw.bays.get("kiln_boss")
			if boss_bay != null:
				units.send(boss_bay, ["bastion"], "kiln_boss", 0.3)
			var kw: SrUnits.Bay = sw.bays.get("kiln_w")
			var ke: SrUnits.Bay = sw.bays.get("kiln_e")
			if kw != null:
				units.send(kw, ["arc_spider"], "kiln_add", 0.6)
			if ke != null:
				units.send(ke, ["arc_spider"], "kiln_add", 0.8)
			units.spawn("tether_drone", Vector3(-7.0, 13.8, 266.0), PI, {"no_respawn": true}).set_meta(&"wave", "kiln_add")
	elif _kiln_phase == 1:
		_kiln_t += dt
		if _bastion_bot == null:
			for r in units.bots:
				if String(r.get_meta(&"wave", "")) == "kiln_boss":
					_bastion_bot = r
					break
		if _kiln_t > 2.5 and units.left("kiln_boss") <= 0:
			_finish_kiln()
		elif _bastion_bot != null and not _bastion_bot.dead and _bastion_bot.hp < _bastion_bot.max * 0.55:
			_kiln_phase = 2
			_kiln_t = 0.0
			if Game.hud != null:
				Game.hud.toast("UNIT-09 OVERDRIVE — TETHER DRONE & SPIDERS INBOUND", 2.2)
			var kw: SrUnits.Bay = sw.bays.get("kiln_w")
			var ke: SrUnits.Bay = sw.bays.get("kiln_e")
			if kw != null:
				units.send(kw, ["arc_spider", "arc_spider"], "kiln_add", 0.4)
			if ke != null:
				units.send(ke, ["arc_spider", "arc_spider"], "kiln_add", 0.6)
			units.spawn("tether_drone", Vector3(7.5, 13.8, 266.0), PI, {"no_respawn": true}).set_meta(&"wave", "kiln_add")
	elif _kiln_phase == 2:
		_kiln_t += dt
		if _kiln_t > 1.0 and units.left("kiln_boss") <= 0:
			_finish_kiln()


func _finish_kiln() -> void:
	_kiln_phase = 3
	sw.open_kiln_exit()
	for r in units.bots:
		if not r.dead and not r.gone and Game.combat != null and String(r.get_meta(&"wave", "")).begins_with("kiln"):
			Game.combat.damage(r, 9999.0, Vector3(0.0, 12.0, 260.0), 4.0, null, false)
	Game.add_money(2000)
	audio.announce("pa_victory", "Unbelievable. You totalled Unit Zero-Nine, voided fourteen warranties, and somehow earned a two-thousand-dollar contractor bonus. Extraction pad is open — please never visit Range Ten.")
	if Game.hud != null:
		Game.hud.toast("PROTOTYPE KILN CLEARED  +$2000", 2.8)


func _define_stages() -> void:
	bo.stage({
		"id": "zone1_pad",
		"name": "DROP PAD",
		"spawn": {"x": 0.0, "y": 10.05, "z": 0.0, "yaw": 0.0},
		"objectives": [
			{"id": "bridge", "kind": "reach", "text": "Cross the Dual Hard-Light Bridge or East Swing Pole", "at": [0.0, 10.0, 30.0], "radius": 6.0, "guide": false},
		],
	})
	bo.stage({
		"id": "zone2_gantry",
		"name": "CALIBRATION GANTRY",
		"spawn": {"x": 0.0, "y": 12.05, "z": 43.2, "yaw": 0.0},
		"objectives": [
			{"id": "gantry_cross", "kind": "reach", "text": "Traverse the Trolleys or East Wall-Run & climb to Shield Court", "at": [0.0, 15.9, 85.0], "radius": 5.5, "guide": false},
		],
	})
	bo.stage({
		"id": "zone3_court",
		"name": "SHIELD COURT",
		"spawn": {"x": 0.0, "y": 15.05, "z": 93.0, "yaw": 0.0},
		"objectives": [
			{"id": "pylon", "kind": "custom", "text": "Survive Wave 1 & shatter all 3 Pylon relays", "at": [0.0, 10.0, 112.0], "radius": 6.0, "guide": false,
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return _court_phase >= 3},
			{"id": "exit", "kind": "custom", "text": "Enter Sector 2: Propulsion Foundry", "at": [0.0, 10.0, 146.0], "radius": 5.0, "guide": false,
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return P.z > 152.0},
		],
	})
	bo.stage({
		"id": "zone4_chasm",
		"name": "PROPULSION FOUNDRY",
		"spawn": {"x": 0.0, "y": 10.05, "z": 154.0, "yaw": 0.0},
		"objectives": [
			{"id": "foundry_cross", "kind": "reach", "text": "Launch to Foundry Island, shoot Crystal & ascend to Kiln", "at": [0.0, 15.0, 228.5], "radius": 5.5, "guide": false},
		],
	})
	bo.stage({
		"id": "zone5_kiln",
		"name": "PROTOTYPE KILN",
		"spawn": {"x": 0.0, "y": 15.05, "z": 228.5, "yaw": 0.0},
		"objectives": [
			{"id": "bastion", "kind": "custom", "text": "Sever Tether-Drones & defeat Unit-09 Bastion", "at": [0.0, 12.0, 260.0], "radius": 6.0, "guide": false,
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return sw.kiln_cleared},
			{"id": "extract", "kind": "custom", "text": "Reach the Extraction Helipad (Press X)", "at": [0.0, 12.0, 289.0], "radius": 3.0, "guide": false,
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return sw.kiln_cleared and P.z > 286.0},
		],
	})


func _on_enter_stage(_b: Blockout, info: Dictionary) -> void:
	var st := String(info.get("stage", ""))
	if info.get("retry", false):
		mach.sync(0.0)
	_gantry_sent = false
	_foundry_sent = false
	_switch_sent = false
	_bastion_bot = null
	units.clear()
	sw.reset_sector2()
	if st == "zone1_pad" or st == "zone2_gantry" or st == "zone3_court":
		_court_phase = 0
		_court_t = 0.0
		_kiln_phase = 0
		_kiln_t = 0.0
		sw.reset_court()
	elif st == "zone4_chasm" or st == "zone5_kiln":
		_court_phase = 3
		_kiln_phase = 0
		_kiln_t = 0.0
		sw.reset_court()
		sw.open_exit_gate()


func _on_complete(_b: Blockout) -> void:
	if Game.hud != null:
		Game.hud.toast("SLICE COMPLETE — PRESS X AT EXTRACTION PAD", 3.2)


func _fall_back(P: Player) -> void:
	P.reset()
	P.invuln = maxf(P.invuln, 1.0)
	Game.rig.snap_to(P)
	if Game.hud != null:
		Game.hud.toast("CAPACITOR RECALL", 1.3)


var checkpoints: Array:
	get:
		return bo.checkpoints if bo != null else []


func load_checkpoint(which: Variant) -> bool:
	return bo.load_cp(which)


func _render_state() -> void:
	var v := Game.view
	v.apply_render_state({
		"background": SrLook.SKY_HORIZON,
		"tone_mapping": View.TONE_ACES,
		"exposure": 1.06,
		"fog": [SrLook.FOG_COLOR, 0.0018],
		"hemi": [Color("6a90c4"), Color("78422a"), 1.35],
		"sun": [Color("ffd09a"), 3.2],
		"sun_cast": true,
		"sun_lean": false,
		"clip": [0.1, 1600.0],
	})
	_sun_was = v.sun.global_transform
	v.sun.look_at_from_position(SrLook.sun_dir() * 120.0, Vector3(0.0, 10.0, 70.0))
	v.sun.directional_shadow_max_distance = 135.0


func _sky_dome() -> void:
	var m := SphereMesh.new()
	m.radius = 900.0
	m.height = 1800.0
	m.radial_segments = 40
	m.rings = 20
	_sky = MeshInstance3D.new()
	_sky.name = "SchleedSky"
	_sky.mesh = m
	_sky.material_override = sr_look.mats[&"sky"]
	_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky.extra_cull_margin = 16384.0
	add_child(_sky)
