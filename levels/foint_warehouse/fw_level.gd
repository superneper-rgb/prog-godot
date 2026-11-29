class_name FointWarehouseLevel
extends Level
## FOINT WAREHOUSE (new level, 2026-11-23; the plan is docs/foint_warehouse.md; the old port in levels/warehouse stays until the user approves this one). The first serious level: a heist
## on FOINT's megafactory at night. In from the roof by RAILJACK, down through the departments (each combat room followed by a stretch of factory platforming), RAILJACK again into
## Containment for Batch 07, up the hoist tower and out to the Foreman on the export apron. Built in code: fw_kit.gd (materials and parts), fw_machines.gd (what moves and carries),
## fw_security.gd (the doors the robots come out of, lockdowns, spawning), fw_outside.gd (the city and the rain), one FwSection per stretch. One Blockout runs the stages, F6, the
## objective panel and respawning.
##
## Sections built so far: fw_top.gd (THE ROOF, the rafters, DISPATCH), fw_conveyor.gd (the parcel line), fw_sorting.gd (SORTING), fw_press.gd (the press line), fw_freight.gd (FREIGHT and the carriage down),
## fw_basement.gd (the magnet yard, RECLAMATION, RAILJACK at the Containment door), fw_vault.gd (CONTAINMENT and Batch 07, the hoist tower),
## fw_apron.gd (the EXPORT APRON, THE FOREMAN (fw_foreman.gd), the van).

const SECTION_SCRIPTS: Array[GDScript] = [preload("res://levels/foint_warehouse/fw_top.gd"), preload("res://levels/foint_warehouse/fw_conveyor.gd"),
	preload("res://levels/foint_warehouse/fw_sorting.gd"), preload("res://levels/foint_warehouse/fw_press.gd"),
	preload("res://levels/foint_warehouse/fw_freight.gd"), preload("res://levels/foint_warehouse/fw_basement.gd"),
	preload("res://levels/foint_warehouse/fw_vault.gd"), preload("res://levels/foint_warehouse/fw_apron.gd")]

var kit: FwKit
var sec: FwSecurity
var mach: FwMachines
var out: FwOutside
var bo: Blockout = null
var sections: Array[FwSection] = []
var music: MusicTrack
var alarm := false
var carrying := false      # Prog has Batch 07 (from Containment on)

## The level's cine (core/view.gd reads it): the Foreman's entrance shot and the escape, from the apron.
var cine: Variant:
	get:
		var ap := section_named("Apron")
		return ap.call(&"current_cine") if ap != null else null
var loadout: Array = ["pistol", "legacy_smg"]      # the old warehouse's kit: the service pistol and the original SMG
var equip := "pistol"
var _outside := 1.0
var _fx_t := 0.0

## The look: a working plant at night. Haze in the halls, strong bloom on the work lamps, cool shadows, warm highlights.
var look := {"ao": 0.75, "ao_radius": 1.6, "ao_fade": 70.0, "mist": 0.0045, "mist_falloff": 0.06, "mist_y": 14.0, "mist_color": [0.1, 0.11, 0.15], "bloom": 0.62, "bloom_threshold": 0.85,
	"bloom_knee": 0.3, "scurve": 0.14, "saturation": 1.06, "shadow_tint": [0.92, 0.97, 1.08], "high_tint": [1.06, 1.0, 0.92], "vignette": 0.38, "vignette_tint": [0.0, 0.0, 0.02], "grain": 0.025}


func build() -> void:
	world.fall_reset_y = -80.0
	world.target_spots = []            # no shooting-range dummies here (Combat._build_range); the clerk's target stands far off under the plant
	world.clerk_spot = [0.0, -400.0]
	# ammo pods: two in every fight, at the edges where you fall back to, one on each hoist landing, three round the apron
	world.pickup_spots = [[-8.0, -40.0, 14.0], [8.0, -22.0, 14.0], [-20.0, 64.0, 8.4], [14.0, 46.0, 4.0], [-27.0, 156.0, -5.8], [20.0, 180.0, -10.0],
		[64.0, 204.0, -22.0], [46.0, 180.0, -22.0], [47.0, 222.0, -16.6], [81.0, 244.0, -16.6], [58.0, 260.0, -14.0], [58.0, 260.0, -5.0],
		[30.0, 292.0, 0.0], [98.0, 292.0, 0.0], [64.0, 274.0, 0.0]]
	kit = FwKit.new(self, world)
	sec = FwSecurity.new(kit)
	mach = FwMachines.new(world)
	out = FwOutside.new(self, world)
	out.city(Vector3(0.0, 0.0, 60.0), 300.0, 900.0, 150, Rect2(-120.0, -140.0, 360.0, 520.0))
	out.build_rain()
	bo = Blockout.new(self, {"id": id, "name": "FOINT WAREHOUSE", "on_enter_stage": _on_enter_stage})      # (before the sections: they put RAILJACK's terminals on it)
	for scr: GDScript in SECTION_SCRIPTS:
		var s: FwSection = scr.new(self)
		sections.append(s)
		s.build()
	for s in sections:
		s.stages(bo)
	bo.build_checkpoints()
	_render_state()
	var theme: AudioStreamMP3 = load("res://assets/sfx/warehouse-alarm-theme.mp3")
	if theme != null:
		theme.loop = true
		music = MusicTrack.new(theme, 0.0)
		add_child(music)


## A section by its node's name ("Top", "Conveyor", "Sorting", ...), or null.
func section_named(nm: String) -> FwSection:
	for s in sections:
		if s.node.name == nm:
			return s
	return null


func _render_state() -> void:
	Game.view.apply_render_state({"background": Color("07060c"), "tone_mapping": View.TONE_ACES, "exposure": 1.5, "fog": [Color("1b1d2c"), 0.0075],
		"hemi": [Color("8494c0"), Color("3a332c"), 2.5], "sun": [Color("9fb4e6"), 0.55], "sun_cast": false, "clip": [0.1, 1400.0]})


func on_enter() -> void:
	bo.on_level_entered()
	var E := Game.combat.enemies
	E.fire_hook = sec.fire_hook
	Game.music = music


func on_exit() -> void:
	var ap := section_named("Apron")
	if ap != null:
		(ap.get(&"foreman") as FwForeman).bind(false)
	bo.dispose()
	var E := Game.combat.enemies
	E.fire_hook = Callable()
	sec.clear()


func start_music() -> void:
	pass


func _on_enter_stage(_b: Blockout, info: Dictionary) -> void:
	# a retry or a checkpoint puts every machine back to its first phase, so a run always meets them the same way
	if info.get("retry", false):
		mach.sync(0.0)


func tick(dt: float) -> void:
	var P := Game.player
	bo.update(dt, P, Game.combat)
	mach.update(dt, P)
	sec.update(dt, P)
	for s in sections:
		s.tick(dt, P)
	if music != null:
		var want := 0.55 if alarm else 0.0
		music.volume = move_toward(music.volume, want, dt * 0.15)
		if want > 0.0 and not music.playing:
			music.play()


func camera_placed(cam: Vector3, real_dt: float) -> void:
	var o := 0.0
	for s in sections:
		var v := s.outside_at(cam)
		if v >= 0.0:
			o = v
			break
	_outside = o
	out.update(cam, o, real_dt)


## the console's `cp` and CONTINUE
var checkpoints: Array:
	get:
		return bo.checkpoints if bo != null else []


func load_checkpoint(which: Variant) -> bool:
	return bo.load_cp(which)


## Sound the alarm (Dispatch's floor tripped): the music, the siren, the PA.
func sound_alarm() -> void:
	if alarm:
		return
	alarm = true
	if Game.sfx != null:
		Game.sfx.clip(load("res://assets/sfx/warehouse/intruder-siren.mp3"), {"gain": 0.7})
		Game.sfx.clip(load("res://assets/sfx/warehouse/pa-lockdown.mp3"), {"gain": 0.9})
