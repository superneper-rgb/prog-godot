class_name SwMossback
extends Node3D
## The Mossback village (levels/swamp/swamp_level.gd): the swamp's third, in the north. It is built on MOTHER, a colossal bog-toad asleep in the shallows who never wakes; the tick-folk who
## live in the moss on her back (each the size of a fist, six legs, one big eye, whiny) think she is the whole world. Her left front leg lies out on the bank: that is the way up. She
## breathes, and the whole village rises and falls with her. The ship's engine core came down here and she swallowed it in her sleep; it is stuck in her throat and she coughs all
## night. Bring the matron fourteen crystals, put them where Mother breathes, and she coughs it up (a short set piece, Cough below): it lands on the bank and is Prog's.
## Mother is enemies/mossback_mother.gd, the ticks enemies/mossback_npc.gd (loaded by path, so the level builds without them). Her walkable back is her model's walk mesh, added
## to World as one mesh solid and moved with her breath every frame; the huts, lanterns and ticks ride a node moved the same way. Story flags: swMet_mossback, swPaid_mossback,
## swPart_mossback, swTalk_mb_<kind>.

const MOTHER := Vector3(-34.0, 0.0, 122.0)          # where she lies (y from the floor: the pool's bottom)
const MOTHER_YAW := 2.14                             # her head toward the bank at the south-east, her left front leg out on it
const PART_LAND := Vector3(-3.0, 0.0, 100.5)         # where the engine core comes down (the bank, sw_ground.gd's ISLANDS)
const HUTS := 9
const TICKS: Array[String] = ["matron", "whiner_a", "whiner_b", "nymph"]
const TALK := {"matron": "TICK MATRON", "whiner_a": "TICK", "whiner_b": "TICK", "nymph": "TICK NYMPH"}

var lv: SwampLevel
var mother: Node3D = null            # the MossbackMother (null until it exists)
var walk: World.Solid = null         # her back, for walking on
var back: Node3D                     # everything that lives on her back, moved with her breath
var ticks: Dictionary = {}           # kind -> MossbackNpc
var spots: Array[Vector3] = []       # level places on her back (rest pose), highest first: huts and ticks stand on these
var core: Node3D                     # the engine core (in her throat, then flying, then on the bank)
var core_light: OmniLight3D
var cough: Cough = null
var _core_state := 0                 # 0 in her throat, 1 flying, 2 on the bank, 3 taken
var _core_t := 0.0
var _core_from := Vector3.ZERO
var _by := 0.0                       # her breath now (metres up)
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _snore: AudioStreamPlayer3D = null
var _was_coughing := false
var _cap: StandardMaterial3D
var _bead: StandardMaterial3D


func _init(level: SwampLevel) -> void:
	lv = level
	name = "MossbackVillage"
	_rng.seed = 7272


func ground(x: float, z: float) -> float:
	return lv.ground.ground_y(x, z)


func build() -> void:
	back = Node3D.new()
	back.name = "OnMother"
	add_child(back)
	_materials()
	_mother()
	_core()
	if mother != null:
		_spots()
		_huts()
		_ticks()
		_talkers()
	cough = Cough.new()
	cough.vil = self
	add_child(cough)
	if Game.story_get("swPaid_mossback"):
		_core_state = 3 if Game.story_get("swPart_mossback") else 2
		_place_core_on_bank()
		if mother != null and mother.has_method(&"set_cured"):
			mother.call(&"set_cured", true)


func _materials() -> void:
	_cap = StandardMaterial3D.new()
	_cap.vertex_color_use_as_albedo = true
	_cap.roughness = 0.8
	_cap.emission_enabled = true
	_cap.emission = Color(0.05, 0.09, 0.07)
	_bead = StandardMaterial3D.new()
	_bead.albedo_color = Color.BLACK
	_bead.emission_enabled = true
	_bead.emission = Color(0.55, 1.0, 0.75)
	_bead.emission_energy_multiplier = 3.0


func _mother() -> void:
	var path := "res://enemies/mossback_mother.gd"
	if not ResourceLoader.exists(path) or not ResourceLoader.exists("res://assets/swamp/mossback_mother.gltf"):      # (she is being made)
		return
	var scr: GDScript = load(path)
	mother = scr.new()
	add_child(mother)
	mother.call(&"place", MOTHER.x, ground(MOTHER.x, MOTHER.z), MOTHER.z, MOTHER_YAW)
	var tris: PackedVector3Array = mother.call(&"walk_tris")
	if not tris.is_empty():
		walk = lv.world.add_mesh(tris, "floor")
	if mother.has_signal(&"hacked"):
		mother.connect(&"hacked", _on_hacked)
	var st := _wav("mother_snore")      # her breath, all night (assets/sfx/swamp/effects_2026-11-28.json): one take, looped, at her head
	if st != null:
		st = st.duplicate() as AudioStreamWAV
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(st.get_length() * st.mix_rate) - 1
		_snore = AudioStreamPlayer3D.new()
		_snore.stream = st
		_snore.bus = &"SFX"
		_snore.unit_size = 18.0
		_snore.max_distance = 120.0
		_snore.volume_db = -4.0
		add_child(_snore)
		_snore.global_position = mother.call(&"mouth_world")
		_snore.play()


static func _wav(n: String) -> AudioStreamWAV:
	var p := "res://assets/sfx/swamp/" + n + ".wav"
	return load(p) as AudioStreamWAV if ResourceLoader.exists(p) else null


func sound_at(n: String, at: Vector3, gain: float = 1.0) -> void:
	var st := _wav(n)
	if st != null:
		Game.sfx.clip_at(st, at.x, at.y, at.z, {"range": 140.0, "ref": 18.0, "gain": gain})


## Level spots on her back for the huts and the ticks: a grid over her, the floor her walk mesh gives (World answers it), kept where it is high and flat
func _spots() -> void:
	var cand: Array[Vector3] = []
	var top := -INF
	for i in 25:
		for j in 25:
			var x := MOTHER.x - 16.0 + i * 32.0 / 24.0
			var z := MOTHER.z - 16.0 + j * 32.0 / 24.0
			var y := lv.world.ground_height(x, z, 0.05, 40.0)
			if y <= SwGround.WATER_Y + 2.0:
				continue
			var e := 0.6
			var sl := maxf(absf(lv.world.ground_height(x + e, z, 0.05, 40.0) - lv.world.ground_height(x - e, z, 0.05, 40.0)), absf(lv.world.ground_height(x, z + e, 0.05, 40.0) - lv.world.ground_height(x, z - e, 0.05, 40.0))) / (2.0 * e)
			if sl > 0.45:
				continue
			cand.append(Vector3(x, y, z))
			top = maxf(top, y)
	cand.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y > b.y)
	for c: Vector3 in cand:
		if c.y < top - 2.5:
			break
		var far := true
		for s: Vector3 in spots:
			if Vector2(s.x - c.x, s.z - c.z).length() < 2.2:
				far = false
				break
		if far:
			spots.append(c)


## Tick huts: domes of moss no higher than Prog's knee, each with a round door, a mushroom-cap roof on the bigger ones, glowing beads on threads between them
func _huts() -> void:
	var g := PlantBuild.Geo.new()
	var caps := PlantBuild.Geo.new()
	var beads: Array[Vector3] = []
	var n := mini(HUTS, maxi(0, spots.size() - TICKS.size()))
	for i in n:
		var p := spots[TICKS.size() + i]
		var r := _rng.randf_range(0.25, 0.45)
		g.merge(PlantBuild.blob(r, Vector3(1.0, 0.8, 1.0), 0.35, 0x1a2a1e, 0x34503a, i * 5.0, 10, 7), Transform3D(Basis.IDENTITY, p + Vector3.UP * r * 0.55))
		var door := PlantBuild.blob(r * 0.32, Vector3(1.0, 1.2, 0.4), 0.0, 0x050806, 0x050806, 0.0, 8, 5)
		var a := _rng.randf() * TAU
		g.merge(door, Transform3D(Basis(Vector3.UP, a), p + Vector3(sin(a), 0.0, cos(a)) * r * 0.92 + Vector3.UP * r * 0.35))
		if i % 2 == 0:      # a mushroom-cap roof
			var prof := PackedVector2Array([Vector2(0.03, 0.0), Vector2(r * 1.25, -0.05), Vector2(r * 1.05, 0.12), Vector2(r * 0.4, 0.24), Vector2(0.02, 0.27)])
			caps.merge(PlantBuild.lathe(prof, PackedInt32Array([0x6a3a52, 0x8a4a62, 0x7a4258, 0x5a2e46, 0x5a2e46]), 12, 0, 0.0, 0.05, i * 3.0, false), Transform3D(Basis.IDENTITY, p + Vector3.UP * (r * 1.15)))
		beads.append(p + Vector3.UP * (r * 1.6 + 0.15))
	SwFlora._cool(g)
	var mi := MeshInstance3D.new()
	mi.name = "TickHuts"
	mi.mesh = g.mesh(lv.flora.m["knee"])
	back.add_child(mi)
	var ci := MeshInstance3D.new()
	ci.mesh = caps.mesh(_cap)
	back.add_child(ci)
	var threads := PlantBuild.Geo.new()
	for i in beads.size():      # glowing beads on silk between the huts (their street lamps)
		var a := beads[i]
		var b := beads[(i + 1) % beads.size()]
		if a.distance_to(b) > 7.0:
			continue
		var pts := PackedVector3Array()
		for k in 7:
			var u := k / 6.0
			pts.append(a.lerp(b, u) + Vector3.DOWN * 0.5 * u * (1.0 - u))
		threads.merge(PlantBuild.tube(pts, 0.008, 0.008, 3, 0xb0c8b8, 0xb0c8b8, 0.0, 0.0, false))
		for k in [2, 4]:
			var bm := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.04
			sm.height = 0.08
			sm.radial_segments = 6
			sm.rings = 3
			bm.mesh = sm
			bm.material_override = _bead
			bm.position = pts[k]
			bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			back.add_child(bm)
	var tm := MeshInstance3D.new()
	tm.mesh = threads.mesh(lv.village._silk)
	tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	back.add_child(tm)
	var l := OmniLight3D.new()      # (one soft light over the village for all the beads)
	l.light_color = Color(0.55, 1.0, 0.75)
	l.light_energy = 0.9
	l.omni_range = 9.0
	if not spots.is_empty():
		l.position = spots[0] + Vector3.UP * 2.0
	back.add_child(l)


func _ticks() -> void:
	var path := "res://enemies/mossback_npc.gd"
	if not ResourceLoader.exists(path) or not ResourceLoader.exists("res://assets/swamp/mossback_matron.gltf"):
		return
	var scr: GDScript = load(path)
	for i in TICKS.size():
		if i >= spots.size():
			break
		var kind := TICKS[i]
		var npc: Node3D = scr.new(kind)
		var v: Variant = npc.get(&"view")
		if v == null or (v as Object).get(&"pose") == null:
			npc.free()
			continue
		back.add_child(npc)
		var p := spots[i]
		npc.call(&"place", p.x, p.y, p.z, atan2(PART_LAND.x - p.x, PART_LAND.z - p.z))
		ticks[kind] = npc


func tick_at(kind: String) -> Vector3:
	var i := TICKS.find(kind)
	return spots[i] if i >= 0 and i < spots.size() else MOTHER


func _talkers() -> void:
	for i in TICKS.size():
		if i >= spots.size():
			break
		var kind := TICKS[i]
		var p := tick_at(kind)
		var def := {"id": "tick_" + kind, "name": TALK[kind], "x": p.x, "y": p.y, "z": p.z, "yaw": atan2(PART_LAND.x - p.x, PART_LAND.z - p.z), "radius": 2.2 if kind != "matron" else 2.8,
			"color": "#c8f0a0", "voice_pitch": 1.6 if kind == "nymph" else 1.35, "type_rate": 36.0, "lines": _lines_for.bind(kind), "on_end": _talked.bind(kind),
			"shot": {"cam_dist": 1.6, "cam_side": 0.5, "cam_y": 0.55, "look_y": 0.15, "look_side": 0.2, "spot_fwd": 1.1, "spot_side": 0.9}}      # (a tick is a fist high: the shot comes down close)
		if ticks.has(kind):
			def["actor"] = ticks[kind]
		Game.dialogue.add_talker(def)


func _L(ids: Array) -> Array:
	var out: Array = []
	for id: String in ids:
		out.append(SwLines.talk(id))
	return out


func _lines_for(kind: String) -> Array:
	var seen := Game.story_get("swTalk_mb_" + kind)
	var price := int(SwampLevel.PRICES["mossback"])
	match kind:
		"matron":
			if Game.story_get("swPaid_mossback"):
				return _L(["m_after_01"])
			if not Game.story_get("swMet_mossback"):
				return _L(["m_meet_01", "p_m_01", "m_meet_02", "m_meet_03", "p_m_02", "m_meet_04"])
			if lv.crystals.count() >= price:
				return _L(["m_trade_01"])
			return _L(["m_wait_01"])
		"whiner_a":
			return _L(["x_02"] if seen else ["x_01", "x_02"])
		"whiner_b":
			return _L(["y_02"] if seen else ["y_01", "p_y_01", "y_02"])
		"nymph":
			return _L(["n_02"] if seen else ["n_01", "n_02", "p_n_01"])
	return []


func _talked(_d: Variant, kind: String) -> void:
	Game.story_set("swTalk_mb_" + kind)
	if kind != "matron":
		return
	if not Game.story_get("swMet_mossback"):
		Game.story_set("swMet_mossback")
		lv.crystals.hud.set_count(lv.crystals.count(), true)
		return
	if not Game.story_get("swPaid_mossback") and lv.crystals.count() >= int(SwampLevel.PRICES["mossback"]):
		Game.story_set("swPaid_mossback")
		lv.crystals.hud.set_count(lv.crystals.count(), true)
		cough.start()


# ---- the engine core ---------------------------------------------------------------------------------------------------------------------------------------------------------

## The ship's engine core: a thick drum with cooling fins and a glass band lit amber-white from inside, heavy end caps, a torn cable loom
func _core() -> void:
	core = Node3D.new()
	core.name = "EngineCore"
	add_child(core)
	var b := UfBuild.new(lv.world)
	b.mats["metal"] = lv.bowlfish._metal
	var hot := StandardMaterial3D.new()
	hot.albedo_color = Color(1.0, 0.85, 0.6)
	hot.emission_enabled = true
	hot.emission = Color(1.0, 0.72, 0.42)
	hot.emission_energy_multiplier = 6.0
	b.mats["hot"] = hot
	var ax := Basis(Vector3.RIGHT, PI * 0.5)      # (standing up)
	b.ocyl("hot", Transform3D(ax, Vector3.ZERO), 0.36, 0.16, 16)
	for s: float in [-1.0, 1.0]:
		b.ocyl("metal", Transform3D(ax, Vector3(0.0, s * 0.36, 0.0)), 0.42, 0.2, 16)
		b.ocyl("metal", Transform3D(ax, Vector3(0.0, s * 0.6, 0.0)), 0.3, 0.05, 12)
	for k in 8:
		var a := TAU * k / 8.0
		b.obox("metal", Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 0.45, 0.0, cos(a) * 0.45)), Vector3(0.015, 0.5, 0.08))
	b.commit(core)
	core_light = OmniLight3D.new()
	core_light.light_color = Color(1.0, 0.74, 0.46)
	core_light.light_energy = 2.4
	core_light.omni_range = 8.0
	core.add_child(core_light)
	core.visible = false


func _place_core_on_bank() -> void:
	core.visible = _core_state == 2
	core.position = Vector3(PART_LAND.x, ground(PART_LAND.x, PART_LAND.z) + 0.35, PART_LAND.z)
	core.rotation = Vector3(0.5, 0.8, 0.2)


func _on_hacked() -> void:
	if _core_state != 0:
		return
	_core_state = 1
	_core_t = 0.0
	_core_from = mother.call(&"mouth_world") if mother != null else Vector3(PART_LAND.x, 6.0, PART_LAND.z + 8.0)
	core.visible = true


func _core_update(dt: float) -> void:
	match _core_state:
		1:      # flying: a high arc out of her mouth onto the bank
			_core_t += dt
			var u := clampf(_core_t / 1.7, 0.0, 1.0)
			var to := Vector3(PART_LAND.x, ground(PART_LAND.x, PART_LAND.z) + 0.35, PART_LAND.z)
			core.position = _core_from.lerp(to, u) + Vector3.UP * 7.0 * 4.0 * u * (1.0 - u)
			core.rotation += Vector3(7.0, 3.0, 2.0) * dt
			if u >= 1.0:
				_core_state = 2
				_place_core_on_bank()
				Game.sfx.play_at("splash", to.x, to.y, to.z, {"range": 60.0, "k": 1.0})
				Game.fx.shake = maxf(Game.fx.shake, 0.35)
		2:      # on the bank, steaming: walk into it
			core_light.light_energy = 2.4 + 0.4 * sin(_t * 4.0)
			var P := Game.player
			if not cough.on and Vector2(P.x - core.position.x, P.z - core.position.z).length() < 1.6 and absf(P.y - core.position.y) < 2.0:
				_core_state = 3
				core.visible = false
				Game.story_set("swPart_mossback")
				Game.sfx.play("pickup")
				Game.hud.toast("SHIP PART: THE ENGINE CORE  (%d / 3)" % lv.parts_count(), 3.0)


func update(dt: float) -> void:
	_t += dt
	if mother != null:
		mother.call(&"update", _t, dt)
		_by = float(mother.call(&"breath_y"))
		back.position.y = _by
		if walk != null:
			PhysicsServer3D.body_set_state(walk.body, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, Vector3(0.0, _by, 0.0)))
		var co := mother.has_method(&"is_coughing") and bool(mother.call(&"is_coughing"))
		if co and not _was_coughing and not cough.on:      # (her small coughs, by herself; the big one's sound is the cutscene's)
			sound_at("mother_cough", mother.call(&"mouth_world"), 1.2)
		_was_coughing = co
		var sh := float(mother.call(&"shake")) if mother.has_method(&"shake") else 0.0
		var P := Game.player
		if sh > 0.05 and Vector2(P.x - MOTHER.x, P.z - MOTHER.z).length() < 40.0:
			Game.fx.shake = maxf(Game.fx.shake, sh * 0.45)
			for k: String in ticks:
				if ticks[k].has_method(&"cling"):
					ticks[k].call(&"cling")
	for k: String in ticks:
		ticks[k].call(&"update", _t, dt)
	_core_update(dt)
	if cough != null and cough.on:
		cough.update(dt)


## The cure (memory: cutscene-and-boss-feel: locked angles, hard cuts): the crystals go up her nose, she draws one huge breath, and the big cough throws the core out onto the bank.
## The world runs; this only frames it and moves the crystals. X skips to the end (the core on the bank).
class Cough:
	extends Cutscene
	var vil: SwMossback
	var play := false
	var t := 0.0
	var gems: Array[MeshInstance3D] = []
	var _coughed := false
	var _hack_played := false
	const END := 8.6

	func start() -> void:
		on = true
		t = 0.0
		_coughed = false
		_hack_played = false
		enter_cine(true)
		var P := Game.player
		P.vx = 0.0
		P.vz = 0.0
		for i in int(SwampLevel.PRICES["mossback"]):      # the crystals, flying from Prog up into her nostrils one after another
			var mi := MeshInstance3D.new()
			mi.mesh = vil.lv.crystals._gem_mesh
			mi.material_override = vil.lv.crystals._glow_mat
			mi.scale = Vector3.ONE * 1.3
			mi.visible = false
			vil.add_child(mi)
			gems.append(mi)

	func skip() -> void:
		if not on:
			return
		t = END
		if not _coughed:
			_coughed = true
			vil._on_hacked()
		vil._core_t = 99.0
		_end()

	func _nose() -> Vector3:
		if vil.mother != null:
			var m: Vector3 = vil.mother.call(&"mouth_world")
			var f := Vector3(sin(SwMossback.MOTHER_YAW), 0.0, cos(SwMossback.MOTHER_YAW))
			return m + f * 2.5 + Vector3.UP * 2.2      # (her nostrils: up and forward of the back of her mouth)
		return SwMossback.MOTHER + Vector3.UP * 6.0

	func _end() -> void:
		on = false
		for g: MeshInstance3D in gems:
			g.queue_free()
		gems.clear()
		leave_cine()
		if vil.mother != null and vil.mother.has_method(&"set_cured"):
			vil.mother.call(&"set_cured", true)
		var st := SwLines.clip("m_trade_02")
		var p := vil.tick_at("matron")
		if st != null:
			Game.sfx.clip_at(st, p.x, p.y + 0.5, p.z, {"range": 30.0, "gain": 1.3, "voice": true})
		Game.hud.subtitle({"name": SwLines.who("m_trade_02"), "text": SwLines.text("m_trade_02"), "dur": (st.get_length() if st != null else 3.0) + 0.4})

	func update(dt: float) -> void:
		if not on:
			return
		if Game.ui.dlg_req or (Inp.using_pad and Inp.btn(&"attack").pressed):
			Game.ui.dlg_req = false
			Inp.btn(&"attack").pressed = false
			skip()
			return
		t += dt
		if t > 0.4 and not _hack_played:      # (the take: a wheeze in, the hack at about 2 s in, the splash, a sigh)
			_hack_played = true
			vil.sound_at("mother_hack", _nose(), 1.4)
		var P := Game.player
		var from := Vector3(P.x, P.y + 1.4, P.z)
		var nose := _nose()
		for i in gems.size():      # one every 0.11 s, each 0.7 s in the air
			var u := (t - 0.3 - i * 0.11) / 0.7
			gems[i].visible = u > 0.0 and u < 1.0
			if gems[i].visible:
				gems[i].position = from.lerp(nose, u) + Vector3.UP * 3.0 * 4.0 * u * (1.0 - u)
				gems[i].rotation.y += dt * 8.0
		if t > 2.4 and not _coughed:
			_coughed = true
			if vil.mother != null and vil.mother.has_method(&"cough"):
				vil.mother.call(&"cough", true)
			else:
				vil._on_hacked()
		# the shots: on her face as the crystals go in; wide from the bank for the cough; the core in the mud
		var head := nose - Vector3.UP * 2.2
		var side := Vector3(cos(SwMossback.MOTHER_YAW), 0.0, -sin(SwMossback.MOTHER_YAW))
		var fwd := Vector3(sin(SwMossback.MOTHER_YAW), 0.0, cos(SwMossback.MOTHER_YAW))
		var jit := Vector3.ZERO
		if vil.mother != null and vil.mother.has_method(&"shake"):
			var sh := float(vil.mother.call(&"shake"))
			jit = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * sh * 0.12
		if t < 2.6:      # (pulled back and up 2026-11-28: from 9 m her face filled the frame as a dark wall and the crystals' arc was lost)
			shot(head + fwd * 15.0 + side * 5.0 + Vector3.UP * 5.0, head + Vector3.UP * 2.5 - fwd * 2.0, 55.0)
		elif t < 6.2:      # (her head from the bank side at 20 m, the landing spot at the frame's edge: from the bank itself she was small behind the ore)
			var land := Vector3(SwMossback.PART_LAND.x, vil.ground(SwMossback.PART_LAND.x, SwMossback.PART_LAND.z), SwMossback.PART_LAND.z)
			shot(head + fwd * 17.0 - side * 9.0 + Vector3.UP * 3.0 + jit, head.lerp(land, 0.3) + Vector3.UP * 2.5, 62.0)
		else:
			var c := vil.core.position      # (a locked camera at the landing spot that only turns to watch the core come down: it used to ride along behind it)
			var land2 := Vector3(SwMossback.PART_LAND.x, vil.ground(SwMossback.PART_LAND.x, SwMossback.PART_LAND.z), SwMossback.PART_LAND.z)
			shot(land2 + Vector3(3.2, 1.4, -2.6), c, 50.0)
		if t >= END:
			_end()
