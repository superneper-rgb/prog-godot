class_name DozingHillsLevel
extends Level
## THE DOZING HILLS (working name; level id `dozing-hills`): a good-vibes breather between PROG's crazy missions and a nod to the late-90s platformers' look, feel and play
## (the user's brief and picks, 2026-11-28: docs/dozing_hills.md). Tommy plays it. The valley is the back of a hill-sized creature, asleep: its knolls rise and fall as it breathes,
## its good dreams fall into the grass as beads, its bad dreams hatch as grumpy little creatures, and the Tenders, a small round folk, live on it and keep it asleep.
## THE SLICE (2026-11-30): the tail meadow, the bead trail round the bowl, the first bad dreams, the breathing knolls, the first long glide to the island tower, the first rescue,
## and the thief running off with the lullaby bells.
## THE REST (2026-12-01, the user: "continue past that initial slice through to the end"): the north shore, the bell thief chase round the north meadow, the hamlet
## and Granny Hush, Tamsel's burrs and the old chest, Dob and Wisp in their bubbles, the fight under the giant's chin, its yawn, and the bells rung from the crown.
## Pieces: the ground and water dh_ground.gd, the sky dh_sky.gd, the set dressing dh_props.gd, the castle walls, towers and mountains dh_castle.gd, the breathing knolls dh_knolls.gd, the beads dh_beads.gd, Tommy's moves
## here dh_moves.gd, the fights dh_dreams.gd (enemies/bad_dream.gd), the Tenders and their bubbles dh_tenders.gd, the thief chase dh_thief.gd, the north's stepping
## stones, burrs, chest, yawn and crown dh_north.gd.
## THE LOOK (user, 2026-11-30: "looks nothing like a ps1 game spyro level"): this level is drawn like a PS1 Spyro level, not like the rest of PROG. From the research
## (docs/dozing_hills.md "The look"): soft point-sampled 64-texel tiles (tools/dozing_tex/build.py), all light painted into Gouraud vertex colours with the sky's
## colour in the shade, no real-time shadows but the blob, no fog, textures fading to flat colour far off (the originals' untextured far meshes), a polygon sky.
## (user, 2026-11-30: no screen filter. The low-res, dithered output pass and the vertex snapping were removed: the look has to come from the world itself.)

const SPAWN := {"x": 0.0, "y": 6.4, "z": -80.0, "yaw": 0.0}
const SPAWN_KNOLLS := {"x": 0.0, "y": 0.4, "z": 0.5, "yaw": 0.0}
const SPAWN_LOOKOUT := {"x": 0.0, "y": DhGround.LOOKOUT_Y + 0.3, "z": 57.0, "yaw": 0.0}
const SPAWN_NORTH := {"x": 0.0, "y": 1.0, "z": 124.0, "yaw": 0.0}
const SPAWN_CHIN := {"x": 0.0, "y": DhGround.CHIN_Y + 0.3, "z": 170.0, "yaw": 0.0}
const SUN_DIR := Vector3(-0.78, 0.05, 0.51)      # where the sun went down, west-north-west: the sky's afterglow sits there (dh_sky.gd)
const MOON_DIR := Vector3(0.45, 0.4, 0.8)        # the big moon low over the north-north-east, where the level runs: it lights everything (dh_ground.gd SUN)
## (user, 2026-11-30: lean toward the PS1 Spyro night levels, Dark Hollow, Haunted Towers, Lofty Castle: the valley is lit by the moon now, not the sunset)

var gentle := true                   # fx/fx.gd: no blood when Tommy is hit (a good-vibes level)
var dialogue_skin := DozingSkin.new()      # ui/dialog_skin.gd: the Tenders' own soft look for the shared dialogue box, the talk prompt and the subtitle line (the user, 2026-11-30)
var loadout: Array = ["melee_combo", "pistol"]      # (the user, 2026-11-30: Tommy's weapon here is the BLADE, combat/blade_sim.gd, and he keeps his gun; no cap-spin dash)
var equip := "melee_combo"

## The look (core/looks.gd): warm and clean, a little bloom on the sunset, colour turned up, no grain
## The look (core/looks.gd): nothing on top. The PS1 had no ambient occlusion, bloom, grading or grain; the colours are the vertex colours and the tiles, as they are.
var look := {"ao": 0.0, "mist": 0.0, "bloom": 0.0, "streak": 0.0, "black_point": 0.0, "scurve": 0.0, "saturation": 1.0, "vibrance": 0.0, "vignette": 0.0, "aberration": 0.0,
	"grain": 0.0, "sharpen": 0.0}

var ground: DhGround
var sky: DhSky
var props: DhProps
var castle: DhCastle
var knolls: DhKnolls
var beads: DhBeads
var moves: DhMoves
var dreams: DhDreams
var tenders: DhTenders
var thief: DhThief
var north: DhNorth
var music: MusicTrack
var ambience: AudioStreamPlayer
var bo: Blockout = null
var mats: Dictionary = {}
var _tex: Dictionary = {}
var noise: NoiseTexture2D
var breath := 0.0                    # the giant's breath: 0 out .. 1 in (dh_knolls.gd, the props' sway, the sound)
var breath_ph := 0.0
var _env_was: Dictionary = {}
var _sun_was: Transform3D
var _char_was := ""


func build() -> void:
	noise = _noise_tex(0.012, 5, 11)
	_materials()
	_render_state()
	Config.glide_speed = 9.0
	ground = DhGround.new()
	ground.spots = DhProps.shadow_spots()      # (what will stand on the grass: the land paints a shadow under each)
	ground.bake()
	Game._lt("dh_bake")
	ground.build(self, world, [mats["g_grass"], mats["g_path"], mats["g_sand"], mats["g_rock"], mats["g_stone"]])
	world.water = ground.water
	_water()
	sky = DhSky.new(self)
	add_child(sky)
	sky.build()
	_edge()
	Game._lt("dh_ground")
	props = DhProps.new(self)
	add_child(props)
	props.build()
	castle = DhCastle.new(self)
	add_child(castle)
	castle.build()
	Game._lt("dh_props")
	knolls = DhKnolls.new(self)
	add_child(knolls)
	knolls.build()
	beads = DhBeads.new(self)
	add_child(beads)
	beads.build()
	moves = DhMoves.new(self)
	add_child(moves)
	dreams = DhDreams.new(self)
	add_child(dreams)
	tenders = DhTenders.new(self)
	add_child(tenders)
	tenders.build()
	thief = DhThief.new(self)
	add_child(thief)
	thief.build()
	north = DhNorth.new(self)
	add_child(north)
	north.build()
	Game._lt("dh_pieces")
	_audio()
	_stages()
	world.spawn = SPAWN.duplicate()
	world.target_spots = []
	world.pickup_spots = []
	world.clerk_spot = [0.0, -900.0]
	world.fall_reset_y = DhGround.FALL_Y


func _stages() -> void:
	bo = Blockout.new(self, {"id": id, "name": "THE DOZING HILLS", "spawn": SPAWN})
	bo.stage({"id": "meadow", "quiet": true, "name": "The tail meadow", "spawn": SPAWN, "objectives": [
		{"id": "wander", "label": "The Dozing Hills", "text": "Follow the dreambeads down into the valley.", "kind": "custom", "guide": false,
			"detail": func() -> String: return "%d dreambeads" % beads.total(),
			"done": func(_k: Blockout, _p: Player, _c: Combat) -> bool: return Game.story_get("dhKnollsReached")},
	]})
	bo.stage({"id": "knolls", "quiet": true, "name": "The breathing knolls", "spawn": SPAWN_KNOLLS, "objectives": [
		{"id": "cross", "label": "The far bank", "text": "Cross the ravine on the knolls while the hills breathe in.", "kind": "custom", "guide": false,
			"done": func(_k: Blockout, _p: Player, _c: Combat) -> bool: return Game.story_get("dhLookout")},
	]})
	bo.stage({"id": "glide", "quiet": true, "name": "The lookout", "spawn": SPAWN_LOOKOUT, "objectives": [
		{"id": "tower", "label": "The tower", "text": "Glide to the tower on the island: hold jump through the double jump.", "kind": "custom", "guide": false,
			"done": func(_k: Blockout, _p: Player, _c: Combat) -> bool: return Game.story_get("dhRescued_pim")},
	]})
	bo.stage({"id": "north", "quiet": true, "name": "The north meadow", "spawn": SPAWN_NORTH, "objectives": [
		{"id": "thief", "label": "The bells", "text": "Catch the bell thief. Only the blade is quick enough.", "kind": "custom", "guide": false,
			"done": func(_k: Blockout, _p: Player, _c: Combat) -> bool: return Game.story_get("dhBells")},
	]})
	var woke := func() -> String: return "Tenders woken: %d / 3" % tenders.woken()
	bo.stage({"id": "crown", "quiet": true, "name": "The giant's chin", "spawn": SPAWN_CHIN, "objectives": [
		{"id": "keeper", "label": "The bell-keeper", "text": "Take the bells to Granny Hush at the hamlet's tower.", "kind": "custom", "guide": false, "detail": woke,
			"done": func(_k: Blockout, _p: Player, _c: Combat) -> bool: return Game.story_get("dhTalk_keeper")},
		{"id": "chin", "label": "Under its chin", "text": "Pop the bad dreams under the giant's chin, so it can yawn.", "kind": "custom", "guide": false, "detail": woke,
			"done": func(_k: Blockout, _p: Player, _c: Combat) -> bool: return Game.story_get("dhYawn")},
		{"id": "ride", "label": "The yawn", "text": "Jump into the yawn and ride it up. Glide on to the crown on its nose.", "kind": "custom", "guide": false, "detail": woke,
			"done": func(_k: Blockout, _p: Player, _c: Combat) -> bool: return Game.story_get("dhCrown")},
		{"id": "ring", "label": "The lullaby", "text": "Ring the bells.", "kind": "custom", "guide": false, "detail": woke,
			"done": func(_k: Blockout, _p: Player, _c: Combat) -> bool: return Game.story_get("dhDone")},
	]})
	bo.build_checkpoints()


func on_enter() -> void:
	_char_was = Game.char_pick
	if Game.char_pick != "tommy":
		Game.spawn_character("tommy")      # (this level is Tommy's: the user's pick, 2026-11-28; on_exit gives the other one back)
	bo.on_level_entered()
	Game.music = music
	if ambience != null:
		ambience.play()


func start_music() -> void:
	if music != null and not music.playing:
		music.play()


var checkpoints: Array:
	get:
		return bo.checkpoints if bo != null else []


func load_checkpoint(which: Variant) -> bool:
	return bo.load_cp(which)


func on_exit() -> void:
	if Game.music == music:
		Game.music = null
	if bo != null:
		bo.dispose()
	var env := Game.view.env
	for k: String in _env_was:
		env.set(k, _env_was[k])
	Game.view.sun.transform = _sun_was
	if _char_was != "" and _char_was != Game.char_pick:
		Game.spawn_character(_char_was)


func tick(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null and sky != null:
		sky.global_position = cam.global_position
	breath_ph = fmod(breath_ph + dt / DhKnolls.BREATH_T, 1.0)
	breath = 0.5 - 0.5 * cos(TAU * breath_ph)
	bo.update(dt, Game.player, Game.combat)
	var P := Game.player
	if P.z > -4.0 and P.y < 1.0 and not Game.story_get("dhKnollsReached"):
		Game.story_set("dhKnollsReached")
	if P.z > 52.0 and P.y > 9.5 and not Game.story_get("dhLookout"):
		Game.story_set("dhLookout")
	knolls.update(dt)
	props.update(dt)
	beads.update(dt)
	moves.update(dt)
	dreams.update(dt)
	tenders.update(dt)
	thief.update(dt)
	north.update(dt)


# ---- the build ---------------------------------------------------------------------------------------------------------------------------------------------------------------

func _noise_tex(freq: float, octaves: int, seed_: int, size: int = 512) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.seed = seed_
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = octaves
	var t := NoiseTexture2D.new()
	t.width = size
	t.height = size
	t.seamless = true
	t.noise = n
	t.generate_mipmaps = true
	return t


func shader_mat(path: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


## every material, made once here (never mid-play)
func _materials() -> void:
	var D := "res://levels/dozing_hills/"
	for nm: String in ["grass", "path", "sand", "rock", "stone"]:      # the land: one material a surface (dh_ground.gd S_*)
		mats["g_" + nm] = shader_mat(D + "dh_ground.gdshader", {"tex": tex(nm), "avg": tex_avg(nm)})
	var night := Color(0.36, 0.5, 0.95)      # (night, 2026-11-30: deep moonlit blue, as the PS1 Spyro night levels' water is, not the day's pale cyan)
	mats["water"] = shader_mat(D + "dh_water.gdshader", {"tex": tex("water"), "tint": night, "alpha": 0.85})
	mats["river"] = shader_mat(D + "dh_water.gdshader", {"tex": tex("water"), "flow": 1.0, "tint": night, "alpha": 0.85})
	mats["vc"] = pmat("vc", "", 0, Vector2.ONE)                      # untextured, Gouraud-lit: the far giant, the hills, the whisker
	mats["glow"] = pmat("glow", "", 0, Vector2.ONE, {"lit": 0.0})      # lit from inside: windows


## a tile (assets/dozing_hills/tex, tools/dozing_tex/build.py)
func tex(nm: String) -> Texture2D:
	if not _tex.has(nm):
		_tex[nm] = load("res://assets/dozing_hills/tex/%s.png" % nm)
	return _tex[nm]


## a tile's average colour: what it fades to far off
func tex_avg(nm: String) -> Color:
	var k := nm + "#avg"
	if not _tex.has(k):
		var img := tex(nm).get_image()
		if img.is_compressed():
			img.decompress()
		img.resize(1, 1, Image.INTERPOLATE_BILINEAR)
		_tex[k] = img.get_pixel(0, 0)
	return _tex[k]


## A prop material (dh_prop.gdshader), shared by key. map: 0 none, 1 round the object's Y axis, 2 boxed on its axes, 3 boxed in the world. opts: any of its uniforms.
func pmat(key: String, tile: String, map: int, scale: Vector2, opts: Dictionary = {}) -> ShaderMaterial:
	if mats.has("p:" + key):
		return mats["p:" + key]
	var m := ShaderMaterial.new()
	m.shader = load("res://levels/dozing_hills/dh_prop.gdshader")
	m.set_shader_parameter(&"map_mode", map)
	m.set_shader_parameter(&"tex_scale", scale)
	m.set_shader_parameter(&"sun_dir", MOON_DIR.normalized())
	m.set_shader_parameter(&"sun_col", Color(DhGround.SUN_COL.x, DhGround.SUN_COL.y, DhGround.SUN_COL.z) * 0.85)
	m.set_shader_parameter(&"sky_col", Color(DhGround.SKY_COL.x, DhGround.SKY_COL.y, DhGround.SKY_COL.z) * 0.8)
	m.set_shader_parameter(&"ground_col", Color(DhGround.BOUNCE_COL.x, DhGround.BOUNCE_COL.y, DhGround.BOUNCE_COL.z) * 0.8)
	if tile != "":
		m.set_shader_parameter(&"tex", tex(tile))
		m.set_shader_parameter(&"tex_avg", tex_avg(tile))
	for k: String in opts:
		m.set_shader_parameter(k, opts[k])
	mats["p:" + key] = m
	return m


## The light for what is not painted (Tommy, the bad dreams, the Tenders): a warm low sun from the west-north-west and the sky's violet. No shadows: the PS1 had none
## but the blob under the hero; no fog (the originals drew none: the world hides its own distance). The tone map is off, so a painted colour is the colour you see.
func _render_state() -> void:
	Game.view.apply_render_state({"background": Color("1c1a52"), "tone_mapping": View.TONE_NONE, "exposure": 1.0, "fog": null,
		"hemi": [Color("7a78d8"), Color("3a6a6a"), 1.0], "sun": [Color("c8d4ff"), 1.25], "sun_cast": false, "sun_lean": false, "clip": [0.1, 1400.0]})
	var sun := Game.view.sun
	_sun_was = sun.transform
	sun.look_at_from_position(MOON_DIR.normalized() * 60.0, Vector3.ZERO)
	var env := Game.view.env
	var set_ := {"ssr_enabled": false}
	for k: String in set_:
		_env_was[k] = env.get(k)
		env.set(k, set_[k])


## the water: the lake, the river in the ravine, the stream over the bowl
func _water() -> void:
	_water_plane("Lake", Vector2(-64.0, 56.0), Vector2(68.0, 138.0), DhGround.LAKE_Y, mats["water"], 66)
	_water_plane("River", Vector2(-38.0, 3.0), Vector2(48.0, 42.0), DhGround.RIVER_Y, mats["river"], 43)
	# the stream: a ribbon along its course
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := PackedVector3Array()
	for p: Vector2 in DhGround.STREAM:
		pts.append(Vector3(p.x, DhGround.STREAM_Y, p.y))
	var path := PlantBuild.curve(pts, 6)
	for i in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		var d := (b - a).normalized()
		var s := Vector3(-d.z, 0.0, d.x) * 2.6
		st.set_normal(Vector3.UP)
		st.add_vertex(a - s)
		st.add_vertex(b - s)
		st.add_vertex(a + s)
		st.add_vertex(a + s)
		st.add_vertex(b - s)
		st.add_vertex(b + s)
	var mi := MeshInstance3D.new()
	mi.name = "Stream"
	mi.mesh = st.commit()
	mi.material_override = mats["river"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _water_plane(nm: String, a: Vector2, b: Vector2, y: float, mat: Material, subdiv: int) -> void:
	var pm := PlaneMesh.new()
	pm.size = b - a
	pm.subdivide_width = subdiv
	pm.subdivide_depth = subdiv
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = pm
	mi.material_override = mat
	mi.position = Vector3((a.x + b.x) * 0.5, y, (a.y + b.y) * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## the edge nobody crosses: the fur-hills are steep, but a wall just inside their tops makes sure (the camera passes through)
func _edge() -> void:
	for z in range(-128, 196, 8):
		for side: float in [-1.0, 1.0]:
			var xs: Array[float] = DhGround.WALL_W if side < 0.0 else DhGround.WALL_E
			var x := DhGround._walls(float(z) + 4.0, xs) + side * 4.5      # (just behind the cliff's lip: nobody walks the hilltops)
			world.add({"kind": "box", "cx": x, "cz": float(z) + 4.0, "hx": 1.0, "hz": 4.6, "bottom": -10.0, "top": 60.0, "tag": "wall", "no_cam": true})
	world.add({"kind": "box", "cx": 0.0, "cz": -122.0, "hx": 60.0, "hz": 1.0, "bottom": -10.0, "top": 60.0, "tag": "wall", "no_cam": true})
	world.add({"kind": "box", "cx": 0.0, "cz": 199.0, "hx": 80.0, "hz": 1.0, "bottom": -10.0, "top": 14.0, "tag": "wall", "no_cam": true})      # (under the giant's muzzle: low, so the yawn's glide passes over it to the crown)


## the music (assets/music/dozing_hills, tools/dozing_music/build.py) and the meadow's evening sound under everything
func _audio() -> void:
	var mp := "res://assets/music/dozing_hills/explore.ogg"
	var st: AudioStream = load(mp) if ResourceLoader.exists(mp) else null
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	music = MusicTrack.new(st, 0.7)
	add_child(music)
	var ap := "res://assets/sfx/dozing_hills/ambience_loop.wav"
	if ResourceLoader.exists(ap):
		var a := (load(ap) as AudioStreamWAV).duplicate() as AudioStreamWAV
		a.loop_mode = AudioStreamWAV.LOOP_FORWARD
		a.loop_begin = 0
		a.loop_end = int(a.get_length() * a.mix_rate) - 1
		ambience = AudioStreamPlayer.new()
		ambience.stream = a
		ambience.bus = &"SFX"
		ambience.volume_db = -12.0
		add_child(ambience)
