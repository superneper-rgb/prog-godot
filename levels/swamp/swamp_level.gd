class_name SwampLevel
extends Level
## THE MOONLIT SWAMP (working name; level id `swamp`): where the train goes through SERN's portal at the end of UNDERFOINT. It crashes into a glowing swamp a long way from FOINT CITY.
## A collectathon: three small villages of odd creatures live out here, each holding a part they took off a ship that crashed between them, and each will trade its part only for
## enough DORBATELEPHINIUM crystals. The crystals grow in ore you break, guarded by the swamp's plants; in eight deep pools a Crystal-back, a serpent with them grown through its back, comes up
## and burns a beam after you, and spills them when it dies (enemies/crystalback.gd; it took the Briar Dervish's place here 2026-11-30, the user's call).
## Built 2026-11-26 as a slice (the crash, the Lampmoths), the rest 2026-11-28: the Bowlfish (sw_bowlfish.gd) and the Mossback ticks living on Mother (sw_mossback.gd), the ship and the flight home (sw_ship.gd).
## Pieces: the floor and water sw_ground.gd, plants sw_flora.gd, the villages sw_village.gd (Lampmoths) / sw_bowlfish.gd / sw_mossback.gd, crystals sw_crystals.gd, fights sw_fights.gd,
## the crash sw_crash.gd, the ship sw_ship.gd.
## The fights follow Tabora's balance (Ratchet & Clank 2, the user asked for it 2026-11-28): ground packs (Snapstilts, its dune crawlers) almost always travel with fliers (Whirligigs,
## its sandflies), and the big one that bursts up and sweeps a beam (the Crystal-back, its dune monster) is a crystal source of its own.

const SPAWN := {"x": 6.9, "y": 0.6, "z": -64.9, "yaw": 0.35}            # where the crash leaves Prog standing
const SPAWN_VILLAGE := {"x": -33.0, "y": 0.8, "z": 8.0, "yaw": -0.6}
const MOON_DIR := Vector3(0.22, 0.36, 0.91)      # from the ground to the moon: low over the north, over the wreck of the ship
## Clearings nothing tall grows in: x, z, radius (the wreck, the village, each crystal site, the pit, the pool)
const CLEARINGS: Array[Vector3] = [Vector3(0.0, -76.0, 10.0), Vector3(-2.0, -60.0, 7.0), Vector3(8.0, -64.0, 9.0), Vector3(-42.0, 20.0, 15.0), Vector3(24.0, -34.0, 3.5),
	Vector3(33.0, -26.0, 3.5), Vector3(-58.0, -40.0, 9.0), Vector3(46.0, 38.0, 12.0), Vector3(61.0, -6.0, 13.0), Vector3(70.0, 2.6, 6.0), Vector3(-8.0, 52.0, 15.0), Vector3(-10.0, 74.0, 5.0),
	Vector3(-15.0, -73.0, 5.0), Vector3(11.5, -61.5, 4.0), Vector3(15.0, -76.0, 5.0), Vector3(9.0, -58.0, 4.0),      # (these four: where the crash's cameras stand)
	Vector3(1.0, -110.0, 11.0), Vector3(1.0, -95.0, 10.0), Vector3(2.0, -84.0, 9.0),      # (2026-11-29: clear sightline for the portal and train drop)
	Vector3(66.0, 60.0, 15.0), Vector3(24.0, 102.0, 15.0), Vector3(74.0, 20.0, 12.0), Vector3(54.0, 112.0, 12.0), Vector3(-62.0, 68.0, 12.0), Vector3(-46.0, -80.0, 11.0), Vector3(4.0, 6.0, 7.0),
	Vector3(60.0, 92.0, 11.0), Vector3(78.0, -44.0, 6.0), Vector3(-6.0, 104.0, 9.0), Vector3(-34.0, 122.0, 22.0), Vector3(40.0, 130.0, 4.0), Vector3(78.0, 80.0, 4.0), Vector3(-70.0, 40.0, 4.0),
	Vector3(20.0, 54.0, 3.0), Vector3(29.0, 63.0, 3.0)]      # (2026-11-28: the Bowlfish, the ship, the four new rings, the new crystal sites, Mother)
## what each village wants for its part (crystals)
## (the more the part matters, the more they want, user 2026-11-26: the bright 8, the canopy 10, the engine core 14; the swamp has 44, so a few can be missed)
const PRICES := {"lampmoth": 8, "bowlfish": 10, "mossback": 14}
const PARTS := ["lampmoth", "bowlfish", "mossback"]
## the ore: id, x, y (-99: on the floor), z
const ORES := [["knee_a", 24.0, -99.0, -34.0], ["knee_b", 33.0, -99.0, -26.0], ["glow_a", -61.0, -99.0, -42.0], ["glow_b", -54.0, -99.0, -36.0],
	["stones_a", 41.0, -99.0, 34.0], ["stones_b", 51.0, -99.0, 40.0], ["stones_c", 45.0, -99.0, 45.0], ["cypress_top", 70.0, 9.6, 2.6],      # (its y: on top of the hollow cypress, sw_climb.gd)
	# ---- 2026-11-28 ----
	["reeds_a", 0.0, -99.0, 4.0], ["reeds_b", 8.0, -99.0, 9.0], ["reeds_c", 7.0, -99.0, 1.0], ["drowned_a", 20.0, -99.0, 54.0], ["drowned_b", 29.0, -99.0, 63.0],
	["ship_a", 15.0, -99.0, 95.0], ["ship_b", 33.0, -99.0, 108.0], ["ship_c", 31.0, -99.0, 95.0], ["mother_a", -9.0, -99.0, 99.0], ["mother_b", -20.0, -99.0, 92.0], ["mother_c", -2.0, -99.0, 108.0],
	["glowmere_a", 55.0, -99.0, 88.0], ["glowmere_b", 64.0, -99.0, 95.0], ["glowmere_c", 59.0, -99.0, 99.0], ["fen_a", 75.0, -99.0, -46.0], ["fen_b", 80.0, -99.0, -41.0],
	["lookout", -10.0, -99.0, 75.0], ["lone_causeway", -35.0, -99.0, -11.0], ["lone_east", 78.0, -99.0, 80.0], ["lone_north", 40.0, -99.0, 130.0], ["lone_west", -70.0, -99.0, 40.0]]
## where people will be: the lights go to the glow nearest these
const POIS: Array[Vector2] = [Vector2(4.0, -64.0), Vector2(-42.0, 20.0), Vector2(-58.0, -40.0), Vector2(28.0, -30.0), Vector2(46.0, 38.0), Vector2(-8.0, 52.0), Vector2(62.0, -2.0), Vector2(-20.0, -22.0),
	Vector2(66.0, 60.0), Vector2(24.0, 102.0), Vector2(60.0, 92.0), Vector2(-12.0, 104.0), Vector2(74.0, 20.0), Vector2(-62.0, 68.0)]

## Under its water (fx/underwater.gd, 2026-11-29): black-green murk, a few metres to see, the moon a cold violet glow through the surface
var underwater := {"murk": Color(0.1, 0.17, 0.14), "deep": Color(0.025, 0.04, 0.035), "glow": Color(0.34, 0.36, 0.7), "vis": 8.0}

## The look (core/looks.gd): a cold moonlit night with ground mist on the water, glow that clings to the bioluminescence
var look := {"ao": 0.8, "ao_radius": 1.3, "ao_fade": 70.0, "mist": 0.038, "mist_falloff": 0.6, "mist_y": 0.1, "mist_color": [0.14, 0.15, 0.27], "mist_gain": 1.0, "mist_glow": [0.06, 0.06, 0.12],
	"mist_glow_pow": 6.0, "mist_light": [0.22, 0.36, 0.91], "mist_far": 420.0,
	"bloom": 0.55, "bloom_threshold": 0.62, "bloom_knee": 0.25, "bloom_hot": 0.7, "bloom_luma": 0.3, "bloom_spread": 0.85,
	"scurve": 0.09, "lift": [0.006, 0.007, 0.012], "saturation": 1.08, "vibrance": 0.22, "shadow_tint": [0.92, 0.96, 1.1], "high_tint": [1.0, 1.0, 1.04], "vignette": 0.36, "vignette_tint": [0.0, 0.0, 0.03], "grain": 0.022, "sharpen": 0.22}

var ground: SwGround
var flora: SwFlora
var crystals: SwCrystals
var fights: SwFights
var climb: SwClimb
var regions: SwRegions
var looks: SwLooks                 # each region's own look (sw_looks.gd, 2026-11-30)
var village: SwVillage
var bowlfish: SwBowlfish
var mossback: SwMossback
var ship: SwShip
var crash: SwCrash
var music: SwampMusic
var ambience: AudioStreamPlayer
var _sky_node: MeshInstance3D      # (it follows the camera: since 2026-11-29 the swamp reaches past its 500 m radius)
## the level's cutscene while one runs (core/game.gd and core/view.gd read it): the crash, Mother's cough, the flight home
var cine: Variant:
	get:
		if crash != null and crash.on:
			return crash
		if mossback != null and mossback.cough != null and mossback.cough.on:
			return mossback.cough
		if ship != null and ship.on:
			return ship
		return null
var bo: Blockout = null
var mats: Dictionary = {}          # name -> material, all made at load
var noise: NoiseTexture2D
var noise_nrm: NoiseTexture2D
var water_mat: ShaderMaterial
var _env_was: Dictionary = {}
var _sun_was: Transform3D
var _shadow_was: Array = []
var _wakes := PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])


func build() -> void:
	SnapstiltView.warm()      # (its first build takes about half a second: never mid-play)
	CrystalbackView.warm(self)      # (the serpents' model, materials and sounds, drawn once out of sight)
	Game._lt("sw_snapwarm")      # (where the load goes: Game.load_timing)
	_textures()
	_materials()
	_render_state()
	Game._lt("sw_mats")      # (where the load goes: Game.load_timing)
	ground = SwGround.new(world)
	ground.bake()
	Game._lt("sw_bake")      # (where the load goes: Game.load_timing)
	ground.build(self, mats["ground"])
	world.water = ground.surf
	water_mat.set_shader_parameter(&"floor_h", ground.tex)
	water_mat.set_shader_parameter(&"floor_rect", ground.tex_rect())
	ground.water(self, water_mat)
	Game._lt("sw_ground")      # (where the load goes: Game.load_timing)
	_sky()
	_edge()
	Game._lt("sw_sky_edge")      # (where the load goes: Game.load_timing)
	var clear: Array[Vector3] = CLEARINGS.duplicate()
	clear.append_array(SwRegions.CLEARINGS)
	flora = SwFlora.new(self, clear)
	flora.thin = SwRegions.THIN
	flora.build()
	Game._lt("sw_flora")      # (where the load goes: Game.load_timing)
	flora.patch(Vector2(-58.0, -40.0), 11.0, 140, [SwFlora.MINT, SwFlora.CYAN, SwFlora.VIOLET], 1.4, 4.2)      # Glowhollow: the extra-glowy one
	flora.patch(Vector2(-42.0, 20.0), 14.0, 30, [SwFlora.CYAN, SwFlora.MINT], 0.9, 2.0)
	flora.patch(Vector2(60.0, 92.0), 10.0, 120, [SwFlora.VIOLET, SwFlora.CYAN, SwFlora.MINT], 1.4, 4.2)      # the Glowmere: the second extra-glowy one (2026-11-28)
	flora.patch(Vector2(66.0, 60.0), 13.0, 26, [SwFlora.VIOLET, SwFlora.CYAN], 0.9, 2.0)
	looks = SwLooks.new(self)      # the regions' own looks: ground tint, scatter, glow (2026-11-30; before the patches are flushed and the lights placed, so their glow counts)
	add_child(looks)
	looks.build()
	flora.flush_patches()
	var pois: Array[Vector2] = POIS.duplicate()
	pois.append_array(SwRegions.POIS)
	flora.lights(40, pois)      # (22 before the north was added, 28 before the regions, 2026-11-29; they fade out with distance)
	Game._lt("sw_patches_lights")      # (where the load goes: Game.load_timing)
	climb = SwClimb.new(self)
	add_child(climb)
	climb.build()
	Game._lt("sw_climb")      # (where the load goes: Game.load_timing)
	regions = SwRegions.new(self)
	add_child(regions)
	regions.build()
	Game._lt("sw_regions")      # (where the load goes: Game.load_timing)
	crystals = SwCrystals.new(self)
	add_child(crystals)
	var ores := ORES.duplicate(true)
	ores.append_array(SwRegions.ORES.duplicate(true))
	for o: Array in ores:
		if o[0] == "cypress_top":
			o[2] = climb.base().y + SwClimb.TOP
		elif float(o[2]) == -98.0:      # on a landmark (sw_regions.gd): its height, and where it really is
			o[2] = regions.top_of(String(o[0]))
			if regions.spots.has(o[0]):
				var sp: Vector2 = regions.spots[o[0]]
				o[1] = sp.x
				o[3] = sp.y
	crystals.build(ores)
	Game._lt("sw_crystals")      # (where the load goes: Game.load_timing)
	fights = SwFights.new(self)
	add_child(fights)
	_stones(Vector2(46.0, 38.0), 9.5, 7)
	Game._lt("sw_stones")      # (where the load goes: Game.load_timing)
	village = SwVillage.new(self)
	add_child(village)
	village.build()
	village.talkers()
	Game._lt("sw_village")      # (where the load goes: Game.load_timing)
	bowlfish = SwBowlfish.new(self)
	add_child(bowlfish)
	bowlfish.build()
	Game._lt("sw_bowlfish")      # (where the load goes: Game.load_timing)
	mossback = SwMossback.new(self)
	add_child(mossback)
	mossback.build()
	Game._lt("sw_mossback")      # (where the load goes: Game.load_timing)
	ship = SwShip.new()
	add_child(ship)
	ship.setup(self)
	Game._lt("sw_ship")      # (where the load goes: Game.load_timing)
	crash = SwCrash.new()
	add_child(crash)
	crash.setup(self)
	music = SwampMusic.new()
	add_child(music)
	Game._lt("sw_crash")      # (where the load goes: Game.load_timing)
	_stages()
	world.spawn = SPAWN.duplicate()
	world.target_spots = []
	world.pickup_spots = []
	world.clerk_spot = [0.0, -400.0]
	world.fall_reset_y = SwGround.DEEP - 10.0


func _stages() -> void:
	bo = Blockout.new(self, {"id": id, "name": "THE SWAMP", "spawn": SPAWN})
	bo.stage({"id": "crash", "quiet": true, "name": "The crash", "spawn": SPAWN, "objectives": [
		{"id": "crash", "label": "...", "text": "...", "kind": "custom", "guide": false,
			"on_start": func(_k: Blockout, e: Dictionary) -> void: _maybe_crash(e.get("retry", false)),
			"done": func(_k: Blockout, _p: Player, _c: Combat) -> bool: return Game.story_get("swCrashSeen") and not crash.on},
	]})
	bo.stage({"id": "swamp", "quiet": true, "name": "Somewhere", "spawn": SPAWN, "objectives": [
		{"id": "find", "label": "Somewhere", "text": "Find out where you are. Something bright is hanging in the trees to the north-west.", "kind": "custom", "guide": false,
			"done": func(_k: Blockout, _p: Player, _c: Combat) -> bool: return Game.story_get("swMetElder")},
	]})
	bo.stage({"id": "parts", "quiet": true, "name": "The ship's parts", "spawn": SPAWN_VILLAGE, "objectives": [
		{"id": "parts", "label": "The ship", "text": "The swamp's villages took the ship apart. Trade them DORBATELEPHINIUM crystals for its parts: break the ore, and the serpents in the deep pools grow more on their backs.", "kind": "custom", "guide": false,
			"detail": func() -> String: return "%d / 3 parts  ·  %d crystals" % [parts_count(), crystals.count()],
			"done": func(_k: Blockout, _p: Player, _c: Combat) -> bool: return parts_count() >= 3},
	]})
	bo.stage({"id": "home", "quiet": true, "name": "Home", "spawn": SwShip.STAND, "objectives": [
		{"id": "fly", "label": "The ship", "text": "Take the parts to the ship.", "kind": "custom", "guide": false,
			"done": func(_k: Blockout, _p: Player, _c: Combat) -> bool: return Game.story_get("swFlown")},
	]})
	bo.build_checkpoints()


## the crash plays the first time (and from its own checkpoint); otherwise Prog is already standing in the mud by the wreck
var _from_portal := false      # came through UNDERFOINT's gate (the end of its chase): the crash plays again


func apply_spawn(at: String) -> void:
	_from_portal = at == "portal"


func _maybe_crash(_retry: bool) -> void:
	if not Game.story_get("swCrashSeen") or _from_portal:
		_from_portal = false
		crash.start()


func crash_done() -> void:
	Game.hud.toast("THE SWAMP", 2.2)


## the ship's parts Prog has (each village's swPart_ flag)
func parts_count() -> int:
	var n := 0
	for v: String in PARTS:
		if Game.story_get("swPart_" + v):
			n += 1
	return n


## a village that wants crystals and has told you so (the count stays up near it)
func _wants(v: String) -> bool:
	return Game.story_get("swMet_" + v) and not Game.story_get("swPaid_" + v)


func on_enter() -> void:
	bo.on_level_entered()
	if _from_portal and int(bo.state.get("stage", 0)) != 0:      # (a save further on: back to the crash)
		bo.load_cp("crash")
	Game.music = music
	_ambience()


func start_music() -> void:
	if music != null and not music.playing:
		music.play()


## the swamp at night: frogs, insects, water (a loop under everything)
func _ambience() -> void:
	var p := "res://assets/sfx/swamp/swamp_night.wav"
	if not ResourceLoader.exists(p):
		return
	var st := load(p) as AudioStreamWAV
	if st == null:
		return
	st = st.duplicate() as AudioStreamWAV
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_begin = 0
	st.loop_end = int(st.get_length() * st.mix_rate) - 1
	ambience = AudioStreamPlayer.new()
	ambience.stream = st
	ambience.bus = &"SFX"
	ambience.volume_db = -9.0
	add_child(ambience)
	ambience.play()


## the console's `cp`, and CONTINUE
var checkpoints: Array:
	get:
		return bo.checkpoints if bo != null else []


func load_checkpoint(which: Variant) -> bool:
	return bo.load_cp(which)


func on_exit() -> void:
	if Game.music == music:
		Game.music = null
	if music != null:
		music.stop()
	if bo != null:
		bo.dispose()
	var env := Game.view.env
	for k: String in _env_was:
		env.set(k, _env_was[k])
	var sun := Game.view.sun
	sun.transform = _sun_was
	if _shadow_was.size() == 3:
		sun.directional_shadow_mode = _shadow_was[0]
		sun.directional_shadow_max_distance = _shadow_was[1]
		sun.light_angular_distance = _shadow_was[2]


func tick(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null and _sky_node != null:
		_sky_node.global_position = cam.global_position
	if crash.on:
		crash.update(dt)
	bo.update(dt, Game.player, Game.combat)
	_wake(dt)
	crystals.update(dt)
	fights.update(dt)
	climb.update(dt)
	regions.update(dt)
	looks.update(dt)
	var d := fights.boss_alive()
	if d == null:
		bo.boss_bar(null)
	else:
		var label := "UNDER THE WATER" if d.under else ""
		bo.boss_bar({"name": d.boss_bar, "f": maxf(0.0, d.hp) / d.max, "label": label, "hot": d.mv == &"strike" or d.mv == &"recoil"})
	village.update(dt)
	bowlfish.update(dt)
	mossback.update(dt)
	ship.update(dt)
	var P := Game.player
	var hold := Game.story_get("swMetElder") and not Game.story_get("swPaid_lampmoth") and Vector2(P.x - SwVillage.C.x, P.z - SwVillage.C.y).length() < 20.0
	hold = hold or (_wants("bowlfish") and Vector2(P.x - SwBowlfish.C.x, P.z - SwBowlfish.C.y).length() < 20.0)
	hold = hold or (_wants("mossback") and Vector2(P.x - SwMossback.MOTHER.x, P.z - SwMossback.MOTHER.z).length() < 32.0)
	crystals.hud.hold(hold)
	if ambience != null:
		ambience.volume_db = lerpf(ambience.volume_db, -40.0 if hush else -9.0, minf(1.0, dt * 3.0))
	if music != null:
		music.update_for(self, Game.frame_real_dt)


# ---- the build ---------------------------------------------------------------------------------------------------------------------------------------------------------------

func _noise_tex(freq: float, octaves: int, normal: bool, seed_: int, size: int = 512) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.seed = seed_
	n.fractal_type = FastNoiseLite.FRACTAL_FBM if octaves > 1 else FastNoiseLite.FRACTAL_NONE
	n.fractal_octaves = octaves
	var t := NoiseTexture2D.new()
	t.width = size
	t.height = size
	t.seamless = true
	t.noise = n
	t.generate_mipmaps = true
	if normal:
		t.as_normal_map = true
		t.bump_strength = 4.0
	return t


func _textures() -> void:
	noise = _noise_tex(0.012, 5, false, 11)
	noise_nrm = _noise_tex(0.012, 5, true, 11)


func shader_mat(path: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


## every material, made once here (never mid-play)
func _materials() -> void:
	var D := "res://levels/swamp/"
	var nz := {"noise_tex": noise, "noise_nrm": noise_nrm}
	mats["ground"] = shader_mat(D + "sw_ground.gdshader", nz.duplicate())
	water_mat = shader_mat(D + "sw_water.gdshader", nz.duplicate())
	mats["water"] = water_mat
	mats["sky"] = shader_mat(D + "sw_sky.gdshader", {"noise_tex": noise, "moon_dir": MOON_DIR.normalized()})


## the light: the moon low in the north, cold and blue-violet; deep navy sky light, almost nothing coming up off the black water.
## The moon's shadow reaches 40 m in two cascades here (the swamp's trees cast a lot; four cascades to 72 m cost more than all the rest of the frame)
func _render_state() -> void:
	# (2026-11-30, the user: "slightly too dark". A nudge, still night: exposure 1.42, sky light 5a6cb4 / 161e22 x 2.3 and moon b4c2ff x 2.1 before; the ground's colours went up a third
	# in sw_ground.gdshader and the look's s-curve eased 0.12 -> 0.09 with a hair of lift, so the darks stop crushing to black)
	Game.view.apply_render_state({"background": Color("0b0d1c"), "tone_mapping": View.TONE_ACES, "exposure": 1.6, "fog": [Color("1c1f3a"), 0.0042],
		"hemi": [Color("5d70ba"), Color("1e2832"), 2.75], "sun": [Color("b8c6ff"), 2.4], "sun_cast": true, "sun_lean": false, "clip": [0.1, 900.0]})
	var sun := Game.view.sun
	_sun_was = sun.transform
	_shadow_was = [sun.directional_shadow_mode, sun.directional_shadow_max_distance, sun.light_angular_distance]
	sun.look_at_from_position(MOON_DIR.normalized() * 60.0, Vector3.ZERO)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 40.0
	sun.light_angular_distance = 0.5      # (measured at 1080p on the 1660 Ti: the soft shadow at 2.0 cost 2 ms more here)
	var env := Game.view.env
	var set_ := {"ssr_enabled": true, "ssr_max_steps": 40, "ssr_fade_in": 0.12, "ssr_fade_out": 1.6, "ssr_depth_tolerance": 0.4}
	for k: String in set_:
		_env_was[k] = env.get(k)
		env.set(k, set_[k])


func _sky() -> void:
	var sm := SphereMesh.new()
	sm.radius = 500.0
	sm.height = 1000.0
	sm.radial_segments = 48
	sm.rings = 24
	var mi := MeshInstance3D.new()
	mi.name = "Sky"
	mi.mesh = sm
	mi.material_override = mats["sky"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 16384.0
	add_child(mi)
	_sky_node = mi


## the edge nobody crosses: a ring of invisible walls just past the play area's line (the camera passes through)
func _edge() -> void:
	var pts: Array[Vector2] = []
	var cz := (SwGround.PLAY_ZS + SwGround.PLAY_ZN) * 0.5
	var hx := SwGround.PLAY_X + 2.0
	var hz := (SwGround.PLAY_ZN - SwGround.PLAY_ZS) * 0.5 + 2.0
	var r := SwGround.PLAY_ROUND
	for q in 4:
		var sx := 1.0 if q == 0 or q == 3 else -1.0
		var sz := 1.0 if q < 2 else -1.0
		var c := Vector2(sx * (hx - r), cz + sz * (hz - r))
		var a0 := [0.0, PI * 0.5, PI, PI * 1.5][q] as float
		for k in 7:
			var a := a0 + PI * 0.5 * k / 6.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var m := (a + b) * 0.5
		var d := b - a
		world.add({"kind": "box", "cx": m.x, "cz": m.y, "hx": d.length() * 0.5 + 0.4, "hz": 0.5, "yaw": atan2(-d.y, d.x), "bottom": -8.0, "top": 30.0, "tag": "wall", "no_cam": true})


## The Old Stones: a ring of leaning monoliths on the island, mossy, faint glowing lines cut into them (nobody here remembers who stood them up). Cover in the fight there.
func _stones(c: Vector2, r: float, n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	var g := PlantBuild.Geo.new()
	var glow := PlantBuild.Geo.new()
	for i in n:
		var a := TAU * i / n + rng.randf_range(-0.15, 0.15)
		var p := Vector3(c.x + sin(a) * r, 0.0, c.y + cos(a) * r)
		p.y = ground.ground_y(p.x, p.z) - 0.4
		var h := rng.randf_range(3.2, 4.8)
		var lean := Basis(Vector3(cos(a), 0.0, -sin(a)), rng.randf_range(-0.18, 0.12)) * Basis(Vector3.UP, a)
		var st := PlantBuild.blob(1.0, Vector3(0.75, h * 0.5, 0.42), 0.18, 0x22242c, 0x3c4048, i * 7.0, 10, 8)
		g.merge(st, Transform3D(lean, p + lean * Vector3(0.0, h * 0.5, 0.0)))
		for k in 3:      # the carving: three short glowing grooves on its inner face
			var y := h * (0.35 + 0.18 * k)
			var q0 := p + lean * Vector3(-0.28, y, -0.43)
			var q1 := p + lean * Vector3(0.28, y + 0.12 * (k - 1), -0.43)
			glow.merge(PlantBuild.tube(PackedVector3Array([q0, q1]), 0.035, 0.035, 4, SwFlora.VIOLET, SwFlora.CYAN, 0.0, 0.0, false))
		world.add({"kind": "disc", "cx": p.x, "cz": p.z, "r": 0.75, "bottom": p.y - 1.0, "top": p.y + h, "tag": "wall"})
	g.smooth()
	var mi := MeshInstance3D.new()
	mi.name = "OldStones"
	mi.mesh = g.mesh(flora.m["knee"])
	add_child(mi)
	var gm := MeshInstance3D.new()
	gm.mesh = glow.mesh(flora.m["lily"])
	gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gm)


# ---- every frame -------------------------------------------------------------------------------------------------------------------------------------------------------------

## rings spread round the player when he wades or swims (the water shader draws them)
func _wake(dt: float) -> void:
	var P := Game.player
	if P == null:
		return
	var depth := SwGround.WATER_Y - ground.ground_y(P.x, P.z)
	var in_water := depth > 0.05 and P.y < SwGround.WATER_Y + 0.4
	var spd := Vector2(P.vx, P.vz).length()
	var k := clampf(spd / 6.0, 0.0, 1.0) * (1.0 if in_water else 0.0)
	var w := _wakes[0]
	w.w = move_toward(w.w, k, dt * 2.5)
	if in_water:
		w.x = P.x
		w.y = P.z
	_wakes[0] = w
	water_mat.set_shader_parameter(&"wakes", _wakes)
