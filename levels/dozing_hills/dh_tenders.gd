class_name DhTenders
extends Node3D
## THE DOZING HILLS' people (dh_level.gd): the Tenders, a small round folk who live on the sleeping giant's back, comb its fur and sing it to sleep (names and looks are
## proposals for the user). Built low-poly in code and Gouraud-lit like everything here (dh_prop.gdshader); every talk goes through the shared dialogue (Game.dialogue).
##   OLD WOBBIN  the elder, at his tower's door over the bowl: bushy brows, a drooping moustache, spectacles, a long fur comb. He tells you about the bad dreams, says
##               "give 'em a spin" for the shelled ones, and asks you to send Pim home.
##   PIM         asleep inside one of the giant's dreams: a big floating bubble by the island tower (Spyro 1's crystal-trapped dragons, done the PROG way). Walk into it
##               and it pops; she drops out, wakes, tells you about the soup, then finds the lullaby bells gone...
##   THE THIEF   ...and a long-legged something sprints along the north shore with a sack of bells jingling on its back, over the hill and away: the hook for the next stretch.
## Voices: tools/dozing_voice/build.mjs (Gemini; one voice each, no one else's); a line with no recording yet types out with the dialogue's babble.

const VOICE := "res://assets/sfx/dozing_hills/voice/"
const ELDER_AT := Vector3(20.6, 0.0, -32.0)       # in front of his door (the elder's tower, dh_props.gd TOWERS[0])
const ELDER_YAW := -1.9
const BUBBLE_AT := Vector3(-1.5, DhGround.ISLAND_Y + 1.7, 91.5)
const BUBBLE_R := 1.55

var lv: DozingHillsLevel
var elder: Tender
var pim: Tender
var bubble: MeshInstance3D
var _zs: Array[Label3D] = []
var _z_t := 0.0
var _pim_def: Dictionary = {}
var _drop_t := -1.0
var _talk_in := -1.0
var _thief_in := -1.0
var _snd_pop: AudioStream


func _init(level: DozingHillsLevel) -> void:
	lv = level
	name = "Tenders"


func build() -> void:
	var gy := lv.ground.ground_y(ELDER_AT.x, ELDER_AT.z)
	elder = Tender.new(lv, "elder", 0x9a8ab8, 0x8a78e8, 1.0)
	add_child(elder)
	elder.position = Vector3(ELDER_AT.x, gy, ELDER_AT.z)
	elder.face = ELDER_YAW
	elder.rotation.y = ELDER_YAW
	Game.dialogue.add_talker({"id": "tender_elder", "name": "OLD WOBBIN", "x": ELDER_AT.x, "y": gy, "z": ELDER_AT.z, "yaw": ELDER_YAW, "radius": 2.8,
		"color": "#ffd8a8", "voice_pitch": 0.75, "type_rate": 30.0, "actor": elder, "lines": _elder_lines, "on_end": _elder_done,
		"shot": {"cam_dist": 3.0, "cam_y": 1.0, "look_y": 0.75}})
	pim = Tender.new(lv, "pim", 0xf0a070, 0xe87aa8, 0.82)
	add_child(pim)
	_snd_pop = load("res://assets/sfx/dozing_hills/bubble_pop.wav") if ResourceLoader.exists("res://assets/sfx/dozing_hills/bubble_pop.wav") else null
	if Game.story_get("dhRescued_pim"):
		_pim_home()
	else:
		_bubble()
	_north()


# ---------------------------------------------------------------- lines

## a line with its recording if there is one (dh_thief.gd and dh_north.gd use it too)
func line(id: String, text: String) -> Variant:
	return _line(id, text)


func _line(id: String, text: String) -> Variant:
	var p := VOICE + id + ".wav"
	if ResourceLoader.exists(p):
		return {"text": text, "clip": p}
	return text


func _elder_lines() -> Array:
	if Game.story_get("dhTalk_elder"):
		return [_line("e_05", "When it breathes in, the knolls come up to meet you. Hop while they're high.")]
	return [_line("e_01", "Shh, shh! Not so loud, little one. The hills are sleeping."),
		_line("e_02", "Its bad dreams are out again, the grumpy little things. Pop one and it turns back into a good dream. See? Beads!"),
		_line("e_03b", "The crusty ones won't feel that little gun of yours. Crack the shell with that blade, then pop what's inside!"),      # (2026-11-30: no spin dash any more; "e_03b" has no recording yet, so it types out with the babble)
		_line("e_04", "And if you see Pim, send her home. She went out to the island tower to sing it a lullaby, and that was hours ago.")]


func _elder_done(_d: Variant) -> void:
	Game.story_set("dhTalk_elder")


func _pim_lines() -> Array:
	return [_line("p_01", "Huh? Oh! I fell asleep inside one of its dreams. It was about soup. A really, really big soup."),
		_line("p_02", "Wait. Where are the bells? The lullaby bells were right here!")]


func _pim_done(_d: Variant) -> void:
	if not Game.story_get("dhRescued_pim"):
		Game.story_set("dhRescued_pim")
		_thief_in = 0.6


# ---------------------------------------------------------------- the bubble

func _bubble() -> void:
	var sm := SphereMesh.new()
	sm.radius = BUBBLE_R
	sm.height = BUBBLE_R * 2.0
	sm.radial_segments = 14
	sm.rings = 8
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.86, 0.78, 1.0, 0.32)
	m.rim_enabled = false
	bubble = MeshInstance3D.new()
	bubble.name = "DreamBubble"
	bubble.mesh = sm
	bubble.material_override = m
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bubble.position = BUBBLE_AT
	add_child(bubble)
	var shine := MeshInstance3D.new()      # a soft highlight on its upper side
	var sh := SphereMesh.new()
	sh.radius = 0.32
	sh.height = 0.2
	sh.radial_segments = 8
	sh.rings = 4
	shine.mesh = sh
	var sm2 := StandardMaterial3D.new()
	sm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm2.albedo_color = Color(1.0, 1.0, 1.0, 0.7)
	shine.material_override = sm2
	shine.position = Vector3(-0.55, 0.95, 0.6)
	bubble.add_child(shine)
	pim.position = BUBBLE_AT + Vector3(0.0, -0.45, 0.0)
	pim.rotation = Vector3(0.35, 2.6, 0.5)
	pim.asleep = true
	for i in 3:
		var z := Label3D.new()
		z.text = "z"
		z.font_size = 96
		z.pixel_size = 0.005
		z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		z.modulate = Color(1.0, 0.95, 1.0, 0.0)
		z.outline_size = 12
		z.outline_modulate = Color(0.45, 0.3, 0.6, 0.0)
		add_child(z)
		_zs.append(z)


func _pop() -> void:
	if bubble == null:
		return
	Game.fx.sparks(bubble.position, 26, 3.5, null, 0xe8d0ff)
	Game.fx.sparks(bubble.position, 14, 2.5, null, 0xfff0a0)
	if _snd_pop != null:
		var p := AudioStreamPlayer3D.new()
		p.stream = _snd_pop
		p.bus = &"SFX"
		p.position = bubble.position
		add_child(p)
		p.finished.connect(p.queue_free)
		p.play()
	bubble.queue_free()
	bubble = null
	for z: Label3D in _zs:
		z.queue_free()
	_zs.clear()
	_drop_t = 0.0


## she stands at the island tower's door, awake (after the rescue, or when you come back)
func _pim_home() -> void:
	var at := BUBBLE_AT + Vector3(-1.2, 0.0, 1.0)
	at.y = lv.ground.ground_y(at.x, at.z)
	pim.position = at
	pim.rotation = Vector3(0.0, PI, 0.0)
	pim.face = PI
	pim.asleep = false
	_pim_def = Game.dialogue.add_talker({"id": "tender_pim", "name": "PIM", "x": at.x, "y": at.y, "z": at.z, "yaw": PI, "radius": 2.6, "color": "#ffd0e0",
		"voice_pitch": 1.35, "type_rate": 34.0, "actor": pim, "on_end": _pim_done, "shot": {"cam_dist": 2.8, "cam_y": 0.9, "look_y": 0.6},
		"lines": func() -> Array: return _pim_lines() if not Game.story_get("dhRescued_pim") else [_line("p_04", "Please get the bells back before it wakes up!")]})


# ---------------------------------------------------------------- every frame

func update(dt: float) -> void:
	var P := Game.player
	if bubble != null:
		var t := Time.get_ticks_msec() * 0.001
		bubble.scale = Vector3(1.0 + 0.04 * sin(t * 2.1), 1.0 + 0.04 * sin(t * 2.1 + 1.6), 1.0 + 0.04 * sin(t * 1.7 + 0.8))
		bubble.position.y = BUBBLE_AT.y + 0.18 * sin(t * 1.3)
		pim.position = bubble.position + Vector3(0.0, -0.45, 0.0)
		_z_t += dt
		for i in _zs.size():
			var u := fmod(_z_t * 0.45 + i / 3.0, 1.0)
			var z := _zs[i]
			z.position = bubble.position + Vector3(0.4 + 0.3 * sin(u * 6.0 + i), 0.9 + 1.6 * u, 0.2)
			z.modulate.a = sin(u * PI) * 0.95
			z.outline_modulate.a = z.modulate.a
			z.font_size = int(70 + 60 * u)
		var d := Vector3(P.x, P.y + 0.9, P.z).distance_to(bubble.position)
		if d < BUBBLE_R + 0.6 and not P.dead:
			_pop()
	if _drop_t >= 0.0:      # out of the bubble she drops to the grass, sits up, rubs her eyes
		_drop_t += dt
		var gy := lv.ground.ground_y(pim.position.x, pim.position.z)
		pim.position.y = maxf(gy, pim.position.y - dt * 7.0)
		pim.rotation = pim.rotation.lerp(Vector3(0.0, atan2(P.x - pim.position.x, P.z - pim.position.z), 0.0), minf(1.0, dt * 4.0))
		if _drop_t > 0.5:
			pim.asleep = false
		if _drop_t > 1.3:
			_drop_t = -1.0
			_pim_home()
			_talk_in = 0.3
	if _talk_in >= 0.0:
		_talk_in -= dt
		if _talk_in < 0.0 and not _pim_def.is_empty() and not Game.dialogue.on:
			Game.dialogue.start(_pim_def)
	if _thief_in >= 0.0 and not Game.dialogue.on:
		_thief_in -= dt
		if _thief_in < 0.0:
			lv.thief.intro()      # (dh_thief.gd: out from behind the island tower, across the lake, and the chase)
	_north_update(dt)


# ---------------------------------------------------------------- the north (2026-12-01: the rest of the level past the slice)
## GRANNY HUSH the bell-keeper, at the hamlet tower's door (dh_props.gd TOWERS[2]): she sends you after the thief, then up to the crown with the bells.
## TAMSEL by the north shore: the giant's itch (dh_north.gd's burrs); her reward is the key to the old chest.
## DOB (a Tender baby) and WISP asleep in dream bubbles, like Pim: Dob on the east shelf off the tail meadow, Wisp over the ring knoll.

const GRANNY_AT := Vector3(32.0, 0.0, 137.2)
const GRANNY_YAW := 3.4
const TAMSEL_AT := Vector3(8.5, 0.0, 129.5)
const TAMSEL_YAW := 3.6
const SLEEPERS := [
	{"id": "dob", "name": "DOB", "at": Vector3(37.5, DhGround.SHELF_Y + 1.5, -54.0), "skin": 0xa8d0f0, "cap": 0xffd060, "s": 0.6, "color": "#d8f0ff", "pitch": 1.7},
	{"id": "wisp", "name": "WISP", "at": Vector3(DhGround.MOUND_C.x, DhGround.MOUND_Y + 1.7, DhGround.MOUND_C.y), "skin": 0xd0a0e8, "cap": 0x60c0a0, "s": 0.85,
		"color": "#f0d8ff", "pitch": 1.2},
]

var granny: Tender
var tamsel: Tender
var sleepers: Array[Dictionary] = []


func _north() -> void:
	var gy := lv.ground.ground_y(GRANNY_AT.x, GRANNY_AT.z)
	granny = Tender.new(lv, "granny", 0xc0a8b8, 0x5ac0c8, 0.95)
	add_child(granny)
	granny.position = Vector3(GRANNY_AT.x, gy, GRANNY_AT.z)
	granny.face = GRANNY_YAW
	granny.rotation.y = GRANNY_YAW
	Game.dialogue.add_talker({"id": "tender_granny", "name": "GRANNY HUSH", "x": GRANNY_AT.x, "y": gy, "z": GRANNY_AT.z, "yaw": GRANNY_YAW, "radius": 2.8,
		"color": "#c8f0f0", "voice_pitch": 0.85, "type_rate": 30.0, "actor": granny, "lines": _granny_lines, "on_end": _granny_done,
		"shot": {"cam_dist": 3.0, "cam_y": 1.0, "look_y": 0.75}})
	var ty := lv.ground.ground_y(TAMSEL_AT.x, TAMSEL_AT.z)
	tamsel = Tender.new(lv, "tamsel", 0xe8c890, 0xe87a5a, 0.9)
	add_child(tamsel)
	tamsel.position = Vector3(TAMSEL_AT.x, ty, TAMSEL_AT.z)
	tamsel.face = TAMSEL_YAW
	tamsel.rotation.y = TAMSEL_YAW
	Game.dialogue.add_talker({"id": "tender_tamsel", "name": "TAMSEL", "x": TAMSEL_AT.x, "y": ty, "z": TAMSEL_AT.z, "yaw": TAMSEL_YAW, "radius": 2.6,
		"color": "#ffe0c0", "voice_pitch": 1.1, "type_rate": 32.0, "actor": tamsel, "lines": _tamsel_lines, "on_end": _tamsel_done,
		"shot": {"cam_dist": 2.9, "cam_y": 0.95, "look_y": 0.7}})
	for d: Dictionary in SLEEPERS:
		var t := Tender.new(lv, String(d["id"]), int(d["skin"]), int(d["cap"]), float(d["s"]))
		add_child(t)
		var sl := {"d": d, "t": t, "bubble": null, "zs": [], "drop": -1.0, "talk": -1.0, "def": {}, "zt": randf()}
		sleepers.append(sl)
		if Game.story_get("dhRescued_" + String(d["id"])):
			_sleeper_home(sl)
		else:
			var at: Vector3 = d["at"]
			sl["bubble"] = _bubble_mesh(at)
			t.position = at + Vector3(0.0, -0.45 * float(d["s"]), 0.0)
			t.rotation = Vector3(0.35, 2.6, 0.5)
			t.asleep = true
			sl["zs"] = _z_labels()


## how many Tenders are awake and home (the objective panel shows it)
func woken() -> int:
	var n := 0
	for k: String in ["pim", "dob", "wisp"]:
		if Game.story_get("dhRescued_" + k):
			n += 1
	return n


func _granny_lines() -> Array:
	if Game.story_get("dhDone"):
		return [_line("h_06", "Listen to it. Sleeping like a baby.")]
	if not Game.story_get("dhBells"):
		return [_line("h_01", "Oh! Did you see it? That long-legged rascal has my lullaby bells. Catch it, dear, quick as you can!")]
	if not Game.story_get("dhTalk_keeper"):
		return [_line("h_02", "My bells! Oh, you clever thing. But listen... hear how it's grumbling?"),
			_line("h_03", "The bells have to ring from the crown, up on the bridge of its nose. That's where a lullaby carries."),
			_line("h_04", "And the only way up is a yawn. It won't yawn with all those bad dreams crowding under its chin. Pop them, and its breath will carry you up. Hold on to your little hat!")]
	return [_line("h_05", "Under its chin, dear. Pop the bad dreams, then ride the yawn.")]


func _granny_done(_d: Variant) -> void:
	if Game.story_get("dhBells") and not Game.story_get("dhTalk_keeper"):
		Game.story_set("dhTalk_keeper")


func _tamsel_lines() -> Array:
	var burrs: int = lv.north.burrs_left() if lv.north != null else 5
	if Game.story_get("dhKey"):
		return [_line("t_05", "The chest's on the hamlet's terrace, past the big tower. Go on!")]
	if burrs == 0 and Game.story_get("dhTalk_tamsel"):
		return [_line("t_04", "Oh, listen to it sigh! Here: the key to the old chest on the hamlet's terrace. It's been stuck shut since my granny lost it.")]
	if not Game.story_get("dhTalk_tamsel"):
		return [_line("t_01", "It won't settle! Can you feel it twitching? Burrs. Five of them, stuck in its fur where it can't scratch."),
			_line("t_02", "You've got a blade. Cut them out for me? I'll make it worth your while.")]
	return ["Still itching. Look for the purple prickly things. %d to go." % burrs]


func _tamsel_done(_d: Variant) -> void:
	if not Game.story_get("dhTalk_tamsel"):
		Game.story_set("dhTalk_tamsel")
	elif lv.north != null and lv.north.burrs_left() == 0 and not Game.story_get("dhKey"):
		Game.story_set("dhKey")
		Game.hud.toast("THE OLD CHEST'S KEY", 3.0)


func _sleeper_lines(id: String, first: bool) -> Array:
	if id == "dob":
		return ["Ba! Babababa!", "Ba?"] if first else ["Ba!"]
	if first:
		return [_line("w_01", "Mmh... I dreamt I could fly. Then I could! Then I was in a bubble."),
			_line("w_02", "Thank you! If you're after the bells, Granny Hush rings them. She's at the big tower.")]
	return ["The stones breathe, you know. Wait for them to come up."]


## a dream bubble at `at` (Pim's is built the same way): see-through, a soft highlight
func _bubble_mesh(at: Vector3) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = BUBBLE_R
	sm.height = BUBBLE_R * 2.0
	sm.radial_segments = 14
	sm.rings = 8
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.86, 0.78, 1.0, 0.32)
	var b := MeshInstance3D.new()
	b.name = "DreamBubble"
	b.mesh = sm
	b.material_override = m
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.position = at
	add_child(b)
	var shine := MeshInstance3D.new()
	var sh := SphereMesh.new()
	sh.radius = 0.32
	sh.height = 0.2
	sh.radial_segments = 8
	sh.rings = 4
	shine.mesh = sh
	var sm2 := StandardMaterial3D.new()
	sm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm2.albedo_color = Color(1.0, 1.0, 1.0, 0.7)
	shine.material_override = sm2
	shine.position = Vector3(-0.55, 0.95, 0.6)
	b.add_child(shine)
	return b


func _z_labels() -> Array:
	var out: Array = []
	for i in 3:
		var z := Label3D.new()
		z.text = "z"
		z.font_size = 96
		z.pixel_size = 0.005
		z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		z.modulate = Color(1.0, 0.95, 1.0, 0.0)
		z.outline_size = 12
		z.outline_modulate = Color(0.45, 0.3, 0.6, 0.0)
		add_child(z)
		out.append(z)
	return out


func _sleeper_home(sl: Dictionary) -> void:
	var d: Dictionary = sl["d"]
	var t: Tender = sl["t"]
	var at: Vector3 = d["at"]
	var id := String(d["id"])
	at.y = lv.ground.ground_y(at.x, at.z)
	t.position = at
	t.rotation = Vector3(0.0, PI, 0.0)
	t.face = PI
	t.asleep = false
	sl["def"] = Game.dialogue.add_talker({"id": "tender_" + id, "name": String(d["name"]), "x": at.x, "y": at.y, "z": at.z, "yaw": PI, "radius": 2.4,
		"color": String(d["color"]), "voice_pitch": float(d["pitch"]), "type_rate": 32.0, "actor": t,
		"on_end": func(_x: Variant) -> void: Game.story_set("dhRescued_" + id),
		"shot": {"cam_dist": 2.6, "cam_y": 0.8, "look_y": 0.5},
		"lines": func() -> Array: return _sleeper_lines(id, not Game.story_get("dhRescued_" + id))})


func _north_update(dt: float) -> void:
	var P := Game.player
	var t := Time.get_ticks_msec() * 0.001
	for sl: Dictionary in sleepers:
		var d: Dictionary = sl["d"]
		var tn: Tender = sl["t"]
		var b: Variant = sl["bubble"]
		if b != null:
			var bb := b as MeshInstance3D
			var home: Vector3 = d["at"]
			bb.scale = Vector3(1.0 + 0.04 * sin(t * 2.1), 1.0 + 0.04 * sin(t * 2.1 + 1.6), 1.0 + 0.04 * sin(t * 1.7 + 0.8))
			bb.position.y = home.y + 0.18 * sin(t * 1.3)
			tn.position = bb.position + Vector3(0.0, -0.45 * float(d["s"]), 0.0)
			sl["zt"] = float(sl["zt"]) + dt
			var zs: Array = sl["zs"]
			for i in zs.size():
				var u := fmod(float(sl["zt"]) * 0.45 + i / 3.0, 1.0)
				var z := zs[i] as Label3D
				z.position = bb.position + Vector3(0.4 + 0.3 * sin(u * 6.0 + i), 0.9 + 1.6 * u, 0.2)
				z.modulate.a = sin(u * PI) * 0.95
				z.outline_modulate.a = z.modulate.a
				z.font_size = int(70 + 60 * u)
			if Vector3(P.x, P.y + 0.9, P.z).distance_to(bb.position) < BUBBLE_R + 0.6 and not P.dead:
				Game.fx.sparks(bb.position, 26, 3.5, null, 0xe8d0ff)
				Game.fx.sparks(bb.position, 14, 2.5, null, 0xfff0a0)
				if _snd_pop != null:
					var ps := AudioStreamPlayer3D.new()
					ps.stream = _snd_pop
					ps.bus = &"SFX"
					ps.position = bb.position
					add_child(ps)
					ps.finished.connect(ps.queue_free)
					ps.play()
				bb.queue_free()
				sl["bubble"] = null
				for z: Variant in zs:
					(z as Label3D).queue_free()
				sl["zs"] = []
				sl["drop"] = 0.0
		var drop := float(sl["drop"])
		if drop >= 0.0:
			drop += dt
			sl["drop"] = drop
			var gy := lv.ground.ground_y(tn.position.x, tn.position.z)
			tn.position.y = maxf(gy, tn.position.y - dt * 7.0)
			tn.rotation = tn.rotation.lerp(Vector3(0.0, atan2(P.x - tn.position.x, P.z - tn.position.z), 0.0), minf(1.0, dt * 4.0))
			if drop > 0.5:
				tn.asleep = false
			if drop > 1.3:
				sl["drop"] = -1.0
				_sleeper_home(sl)
				sl["talk"] = 0.3
		var tk := float(sl["talk"])
		if tk >= 0.0:
			tk -= dt
			sl["talk"] = tk
			if tk < 0.0 and not (sl["def"] as Dictionary).is_empty() and not Game.dialogue.on:
				Game.dialogue.start(sl["def"])


# ================================================================ a Tender

class Tender:
	extends Node3D
	## A Tender: an egg of a body with a paler belly, two big eyes with lids, a wide mouth, a button nose, stubby arms and feet, a nightcap in its tower's colour.
	## The elder adds bushy brows, a moustache, spectacles and a long fur comb. Implements the dialogue's actor: look_at_point, look_away, set_talk, mouth_world.
	var lv: DozingHillsLevel
	var kind := ""
	var face := 0.0              # the yaw it turns back to
	var asleep := false
	var talking := false
	var _look := Vector2.ZERO
	var _looking := false
	var _t := 0.0
	var _blink := 2.0
	var _body: Node3D
	var _lids: Array[Node3D] = []
	var _mouth: Node3D
	var _talk_k := 0.0

	func _init(level: DozingHillsLevel, p_kind: String, skin: int, cap: int, s: float) -> void:
		lv = level
		kind = p_kind
		name = "Tender_" + p_kind
		_t = randf() * 10.0
		var vc: Material = lv.mats["vc"]
		_body = Node3D.new()
		_body.scale = Vector3.ONE * s
		add_child(_body)
		var belly := Color.hex((skin << 8) | 0xff).lerp(Color(1.0, 0.95, 0.85), 0.55)
		var g := PlantBuild.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.4, 0.05), Vector2(0.55, 0.32), Vector2(0.57, 0.68), Vector2(0.49, 0.98), Vector2(0.3, 1.18), Vector2(0.0, 1.26)]),
			PackedInt32Array([skin]), 10)
		g.merge(PlantBuild.blob(0.4, Vector3(0.95, 1.05, 0.5), 0.0, belly.to_html(false).hex_to_int(), belly.to_html(false).hex_to_int(), 0.0, 8, 6), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.48, 0.3)))
		for sd: float in [-1.0, 1.0]:      # arms, hands, feet
			g.merge(PlantBuild.tube(PackedVector3Array([Vector3(sd * 0.5, 0.62, 0.0), Vector3(sd * 0.68, 0.45, 0.08), Vector3(sd * 0.7, 0.3, 0.16)]), 0.08, 0.07, 5, skin, skin))
			g.merge(PlantBuild.blob(0.1, Vector3.ONE, 0.0, skin, skin, 0.0, 6, 4), Transform3D(Basis.IDENTITY, Vector3(sd * 0.7, 0.28, 0.17)))
			g.merge(PlantBuild.blob(0.15, Vector3(1.0, 0.55, 1.4), 0.0, 0x6a4a5a, 0x7a5a6a, 0.0, 6, 4), Transform3D(Basis.IDENTITY, Vector3(sd * 0.22, 0.05, 0.1)))
		g.merge(PlantBuild.blob(0.07, Vector3(1.2, 0.9, 0.9), 0.0, 0xf08070, 0xf8a090, 0.0, 6, 4), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.74, 0.55)))      # the nose
		# the nightcap: soft, drooping back, a pompom
		var capc := PackedVector3Array()
		for k in 6:
			var u := k / 5.0
			capc.append(Vector3(0.12 * u, 1.02 + 0.62 * sin(u * 1.4), -0.5 * u * u))
		g.merge(PlantBuild.tube(PlantBuild.curve(capc, 2), 0.5, 0.06, 8, cap, cap, 0.0, 0.0))
		g.merge(PlantBuild.blob(0.12, Vector3.ONE, 0.0, 0xfff6ff, 0xffffff, 0.0, 6, 4), Transform3D(Basis.IDENTITY, capc[capc.size() - 1]))
		var white := PlantBuild.Geo.new()
		var dark := PlantBuild.Geo.new()
		for sd: float in [-1.0, 1.0]:      # the eyes: big whites, dark pupils, a glint
			var ec := Vector3(sd * 0.17, 0.88, 0.44)
			white.merge(PlantBuild.blob(0.17, Vector3(1.0, 1.15, 0.6), 0.0, 0xf4f0ff, 0xffffff, 0.0, 8, 6), Transform3D(Basis.IDENTITY, ec))
			dark.merge(PlantBuild.blob(0.085, Vector3(1.0, 1.15, 0.5), 0.0, 0x1a1028, 0x2a1838, 0.0, 6, 4), Transform3D(Basis.IDENTITY, ec + Vector3(-sd * 0.02, -0.02, 0.085)))
			white.merge(PlantBuild.blob(0.03, Vector3.ONE, 0.0, 0xffffff, 0xffffff, 0.0, 4, 3), Transform3D(Basis.IDENTITY, ec + Vector3(0.03, 0.04, 0.13)))
		if kind == "elder" or kind == "granny":      # the elder: bushy brows, a drooping moustache; both old ones: spectacles
			for sd: float in [-1.0, 1.0]:
				if kind == "elder":
					white.merge(PlantBuild.blob(0.13, Vector3(1.4, 0.55, 0.7), 0.15, 0xe8e4f0, 0xffffff, sd, 6, 4), Transform3D(Basis(Vector3.BACK, -sd * 0.25), Vector3(sd * 0.2, 1.08, 0.46)))
					white.merge(PlantBuild.tube(PackedVector3Array([Vector3(sd * 0.05, 0.66, 0.56), Vector3(sd * 0.2, 0.62, 0.55), Vector3(sd * 0.3, 0.5, 0.5)]), 0.07, 0.03, 5, 0xe8e4f0, 0xffffff))
				dark.merge(PlantBuild.tube(Tender._ring(0.2, 8), 0.022, 0.022, 4, 0x3a2a30, 0x3a2a30, 0.0, 0.0, false), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sd * 0.17, 0.88, 0.56)))
		if kind == "granny":      # (2026-12-01) the bell-keeper: a white bun of hair under the cap's brim, a little bell on a cord round her neck
			white.merge(PlantBuild.blob(0.2, Vector3(1.0, 0.8, 1.0), 0.1, 0xe8e4f0, 0xffffff, 2.0, 7, 5), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.02, -0.38)))
			g.merge(PlantBuild.lathe(PackedVector2Array([Vector2(0.09, 0.0), Vector2(0.085, 0.04), Vector2(0.06, 0.1), Vector2(0.02, 0.13)]), PackedInt32Array([0xffc030, 0xffe070]), 7),
				Transform3D(Basis.IDENTITY, Vector3(0.0, 0.36, 0.55)))
		if kind == "elder" or kind == "tamsel":
			var comb := PlantBuild.tube(PackedVector3Array([Vector3(0.72, -0.05, 0.25), Vector3(0.76, 1.0, 0.25), Vector3(0.78, 1.75, 0.22)]), 0.035, 0.035, 5, 0x8a5434, 0xa06a44)
			comb.merge(DhProps.box_geo(Vector3(0.78, 1.8, 0.22), Vector3(0.3, 0.05, 0.05), 0.0, 0xd8b070))
			for k in 7:
				comb.merge(DhProps.box_geo(Vector3(0.78 - 0.26 + k * 0.087, 1.94, 0.22), Vector3(0.018, 0.1, 0.02), 0.0, 0xd8b070))
			g.merge(comb)
		_add_mesh(g, vc)
		_add_mesh(white, vc)
		_add_mesh(dark, vc)
		for sd: float in [-1.0, 1.0]:      # the lids: half-shells in the skin's colour that drop over the eyes
			var lid := Node3D.new()
			lid.position = Vector3(sd * 0.17, 0.88, 0.44)
			_body.add_child(lid)
			var lg := PlantBuild.blob(0.185, Vector3(1.0, 1.15, 0.64), 0.0, skin, skin, 0.0, 8, 6)
			var keep := PlantBuild.Geo.new()      # only its top half: a cap that rotates down
			keep.merge(lg)
			for i in keep.pos.size():
				if keep.pos[i].y < 0.0:
					keep.pos[i].y = 0.0
			var mi := MeshInstance3D.new()
			mi.mesh = keep.mesh(vc)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lid.add_child(mi)
			_lids.append(lid)
		_mouth = Node3D.new()
		_mouth.position = Vector3(0.0, 0.55, 0.52)
		_body.add_child(_mouth)
		var mg := PlantBuild.blob(0.14, Vector3(1.5, 0.5, 0.45), 0.0, 0x4a1424, 0x6a2034, 0.0, 8, 5)
		mg.merge(PlantBuild.blob(0.07, Vector3(1.4, 0.5, 0.5), 0.0, 0xe86a80, 0xf08a98, 0.0, 6, 4), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.03, 0.03)))
		var mm := MeshInstance3D.new()
		mm.mesh = mg.mesh(vc)
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mouth.add_child(mm)

	static func _ring(r: float, n: int) -> PackedVector3Array:
		var p := PackedVector3Array()
		for i in n + 1:
			var a := TAU * i / n
			p.append(Vector3(sin(a) * r, 0.0, cos(a) * r))
		return p

	func _add_mesh(g: PlantBuild.Geo, mat: Material) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = g.mesh(mat)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body.add_child(mi)

	# ---- the dialogue's actor ----
	func look_at_point(x: float, z: float) -> void:
		_look = Vector2(x, z)
		_looking = true

	func look_away() -> void:
		_looking = false

	func set_talk(on: bool) -> void:
		talking = on

	func mouth_world() -> Vector3:
		return _mouth.global_position

	func _process(delta: float) -> void:
		_t += delta
		# breathing, a little bounce while talking
		_talk_k = move_toward(_talk_k, 1.0 if talking else 0.0, delta * 6.0)
		var br := sin(_t * (1.2 if asleep else 2.0))
		_body.position.y = 0.02 * br + 0.04 * _talk_k * absf(sin(_t * 9.0))
		_body.scale.y = _body.scale.x * (1.0 + 0.025 * br)
		# turning to whoever it talks to (only when standing)
		if not asleep and get_parent() != null:
			var want := face
			if _looking:
				want = atan2(_look.x - global_position.x, _look.y - global_position.z)
			rotation.y = rotation.y + U.wrap_angle(want - rotation.y) * minf(1.0, delta * 5.0)
		# the lids: shut asleep, a blink now and then awake
		_blink -= delta
		var shut := 1.0 if asleep else 0.0
		if not asleep and _blink < 0.12:
			shut = 1.0
			if _blink < 0.0:
				_blink = randf_range(2.5, 5.0)
		var open_a := 0.05 if kind == "elder" else -0.75      # (the elder's lids hang half down: he is very old and very sleepy)
		for lid: Node3D in _lids:
			lid.rotation.x = lerpf(open_a, 1.45, shut)
		# the mouth: open and shut as it talks
		var open := 0.25 + (0.9 * absf(sin(_t * 11.0)) * _talk_k if talking else 0.0)
		_mouth.scale = Vector3(1.0, maxf(0.2, open + 0.3 * _talk_k), 1.0)


# ================================================================ the thief

class Thief:
	extends Node3D
	## The bell thief (unnamed, the user's to name): a round plum furball with a bandit-ish grin on two long stilt legs with big feet, a sack of lullaby bells on its
	## back. dh_thief.gd drives it: pose() each frame, lose_bell() when the blade knocks one out, drop_sack() on the third.
	var lv: DozingHillsLevel
	var _ph := 0.0
	var _t := 0.0
	var _dodge := 0.0
	var _body: Node3D
	var _sack: Node3D
	var _bells: Array[Node3D] = []
	var _legs: Array[Node3D] = []
	var _shins: Array[Node3D] = []

	## the sack alone (also what lies on the grass when it drops it): a lumpy burlap bag, its neck tied
	static func sack_geo() -> PlantBuild.Geo:
		var g := PlantBuild.blob(0.42, Vector3(1.0, 1.15, 0.9), 0.15, 0xc8a868, 0xe8cc90, 5.0, 8, 6)
		g.merge(PlantBuild.lathe(PackedVector2Array([Vector2(0.12, 0.0), Vector2(0.08, 0.08), Vector2(0.16, 0.2), Vector2(0.0, 0.24)]), PackedInt32Array([0xa88848, 0xc8a868]), 7),
			Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, 0.0)))
		return g

	func _init(level: DozingHillsLevel) -> void:
		lv = level
		name = "Thief"
		var vc: Material = lv.mats["vc"]
		_body = Node3D.new()
		_body.position = Vector3(0.0, 2.1, 0.0)
		add_child(_body)
		var g := PlantBuild.blob(0.62, Vector3(1.0, 0.92, 1.05), 0.12, 0x3a2a5a, 0x6a4a8a, 3.0, 9, 7)
		g.merge(PlantBuild.blob(0.4, Vector3(1.0, 0.9, 0.5), 0.0, 0x9a7ab8, 0xb898d0, 0.0, 8, 5), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.1, 0.42)))      # the belly
		g.merge(DhProps.box_geo(Vector3(0.0, 0.2, 0.5), Vector3(0.48, 0.09, 0.12), 0.0, 0x2a1a3a))      # the mask band
		for sd: float in [-1.0, 1.0]:
			g.merge(PlantBuild.blob(0.13, Vector3(1.0, 1.1, 0.6), 0.0, 0xfff070, 0xffff90, 0.0, 6, 4), Transform3D(Basis.IDENTITY, Vector3(sd * 0.2, 0.22, 0.6)))
			g.merge(PlantBuild.blob(0.06, Vector3(1.0, 1.2, 0.5), 0.0, 0x100818, 0x100818, 0.0, 5, 4), Transform3D(Basis.IDENTITY, Vector3(sd * 0.19, 0.21, 0.68)))
			g.merge(PlantBuild.tube(PackedVector3Array([Vector3(sd * 0.35, 0.5, 0.0), Vector3(sd * 0.5, 0.85, -0.1), Vector3(sd * 0.42, 1.0, -0.25)]), 0.09, 0.02, 5, 0x3a2a5a, 0x6a4a8a))      # tufted ears
		g.merge(PlantBuild.blob(0.22, Vector3(1.6, 0.45, 0.4), 0.0, 0xfff8f0, 0xffffff, 0.0, 8, 4), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.1, 0.58)))      # the grin
		var mi := MeshInstance3D.new()
		mi.mesh = g.mesh(vc)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body.add_child(mi)
		# the sack on its back and the three bells tied to it (each its own node, so a hit can knock one off)
		_sack = Node3D.new()
		_sack.position = Vector3(0.0, 0.35, -0.65)
		_body.add_child(_sack)
		var sm := MeshInstance3D.new()
		sm.mesh = Thief.sack_geo().mesh(vc)
		sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sack.add_child(sm)
		var bell := PlantBuild.lathe(PackedVector2Array([Vector2(0.16, 0.0), Vector2(0.15, 0.06), Vector2(0.1, 0.16), Vector2(0.03, 0.22)]), PackedInt32Array([0xffc030, 0xffe070]), 8).mesh(vc)
		for k in 3:
			var b := MeshInstance3D.new()
			b.mesh = bell
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			b.position = Vector3(-0.25 + k * 0.25, 0.4 + 0.1 * (k % 2), -0.05)
			_sack.add_child(b)
			_bells.append(b)
		for sd: float in [-1.0, 1.0]:
			var hip := Node3D.new()
			hip.position = Vector3(sd * 0.25, 2.0, 0.0)
			add_child(hip)
			var thigh := MeshInstance3D.new()
			thigh.mesh = PlantBuild.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.0, -0.5, 0.05), Vector3(0.0, -1.0, 0.0)]), 0.07, 0.05, 5, 0x2a1a3a, 0x3a2a4a).mesh(vc)
			hip.add_child(thigh)
			var knee := Node3D.new()
			knee.position = Vector3(0.0, -1.0, 0.0)
			hip.add_child(knee)
			var shin := MeshInstance3D.new()
			var sg := PlantBuild.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.0, -0.5, -0.04), Vector3(0.0, -1.0, 0.0)]), 0.05, 0.04, 5, 0x2a1a3a, 0x3a2a4a)
			sg.merge(PlantBuild.blob(0.16, Vector3(1.0, 0.5, 1.8), 0.0, 0x5a3a6a, 0x7a5a8a, 0.0, 6, 4), Transform3D(Basis.IDENTITY, Vector3(0.0, -1.0, 0.12)))
			shin.mesh = sg.mesh(vc)
			knee.add_child(shin)
			_legs.append(hip)
			_shins.append(knee)

	## Where it is and what it is doing: run > 0 running (1 = its usual pace), 0 standing taunting you (a bounce on the spot, the sack shaken), < 0 knocked on its
	## bottom, dizzy.
	func pose(p: Vector3, yaw: float, dt: float, run: float) -> void:
		_t += dt
		_dodge = maxf(0.0, _dodge - dt * 3.0)
		position = p
		rotation.y = yaw
		var side := sin(_dodge * PI) * 0.9
		if run > 0.0:
			_ph += dt * 9.0 * clampf(run, 0.6, 1.6)
			_body.position = Vector3(side, 2.1 + 0.15 * absf(sin(_ph)), 0.0)
			_body.rotation = Vector3(0.25, 0.0, 0.0)
			for i in _legs.size():
				var s := sin(_ph + PI * i)
				_legs[i].rotation = Vector3(0.9 * s, 0.0, 0.0)
				_shins[i].rotation.x = 0.5 + 0.6 * maxf(0.0, -cos(_ph + PI * i))
			_sack.rotation.x = 0.2 * sin(_ph * 2.0)
		elif run == 0.0:
			var b := absf(sin(_t * 7.0))
			_body.position = Vector3(side, 2.0 + 0.22 * b, 0.0)
			_body.rotation = Vector3(-0.1, 0.0, 0.18 * sin(_t * 3.5))
			for i in _legs.size():
				_legs[i].rotation = Vector3(0.0, 0.0, (0.12 + 0.1 * b) * (1.0 if i == 0 else -1.0))
				_shins[i].rotation.x = 0.25 * b
			_sack.rotation.x = -0.5 + 0.35 * sin(_t * 14.0)      # it shakes the sack at you: jingle jingle
		else:
			_body.position = Vector3(0.0, 0.75, -0.2)
			_body.rotation = Vector3(-0.55, 0.0, 0.25 * sin(_t * 6.0))
			for i in _legs.size():
				_legs[i].rotation = Vector3(-1.35, 0.0, (0.35 if i == 0 else -0.35))
				_shins[i].rotation.x = 0.1
			for i in _legs.size():
				_legs[i].position.y = 0.75
			_sack.rotation.x = 0.6
		if run >= 0.0:
			for i in _legs.size():
				_legs[i].position.y = 2.0

	## a bullet came: it hops aside
	func dodge() -> void:
		_dodge = 1.0

	## a blade hit knocks a bell off the sack
	func lose_bell() -> void:
		for b: Node3D in _bells:
			if b.visible:
				b.visible = false
				return

	func drop_sack() -> void:
		_sack.visible = false
