class_name ClubLordCaliber
extends Node3D
## LORD CALIBER running CLUB 9 from the elevated VIP dais: famous, lavish, and casually radiating supernatural power.
## Cycles between his hands-on-hips power stance (subtle golden aura) and cigar-lounge idle while overseeing the dance floor;
## tracks Prog with head & eyes when nearby, and holds court through the shared Dialogue system (jaw/teeth speech, blinks, gestures, aura flare).

const STAND := Vector3(-7.75, 0.36, 10.45)     # elevated VIP dais edge overlooking the dance floor, clear of tables & ropes
const BASE_YAW := 2.25                         # facing southeast across the dance floor toward (0, 0, 5)
const TALK_YAW := -2.55                        # turns toward Prog stepping up from the VIP entry opening (x=-9.55, z=7.5)
const TID := 909001                            # combat target id: impervious to all fire (deflects with electric charge)

var body: LordCaliberBody
var talker: Dictionary = {}
var target: Target = null
var _solid: World.Solid = null
var _key_light: OmniLight3D = null
var _in_talk := false
var _yaw := BASE_YAW
var _phase_t := 0.0
var _aura_pulse := 0.0
var _met := false


func build(_level: Node3D) -> void:
	name = "ClubLordCaliber"
	body = LordCaliberBody.new()
	body.position = STAND
	body.rotation.y = BASE_YAW
	body.floor_y = STAND.y
	body.stance = &"power"
	body.aura = 0.28
	body.mood = &"smug"
	add_child(body)

	# Dedicated warm golden VIP key light (shadowless, short range: keeps 60+ fps while making brocade & face pop)
	_key_light = OmniLight3D.new()
	_key_light.name = "CaliberVipLight"
	_key_light.position = STAND + Vector3(0.45, 1.95, -0.55)
	_key_light.light_color = Color(1.0, 0.84, 0.56)
	_key_light.light_energy = 1.65
	_key_light.omni_range = 4.2
	_key_light.omni_attenuation = 1.4
	_key_light.shadow_enabled = false
	add_child(_key_light)

	_solid = Game.world.add({"kind": "disc", "cx": STAND.x, "cz": STAND.z, "r": 0.34, "bottom": STAND.y, "top": STAND.y + 1.45, "tag": "npc", "no_cam": true})
	target = Target.new(TID, STAND.x, STAND.z, STAND.y, {
		"r": 0.38, "h": 1.28, "max": 999999.0, "hp": 999999.0,
		"npc": true, "heavy": true, "w": 0.0,
		"impervious": true,
		"on_hit": Callable(self, &"_on_shot"),
	})
	Game.combat.targets.append(target)

	talker = Game.dialogue.add_talker({
		"id": "club9_lord_caliber",
		"name": "LORD CALIBER",
		"x": STAND.x,
		"y": STAND.y,
		"z": STAND.z,
		"yaw": TALK_YAW,
		"radius": 2.7,
		"color": "#f2b838",
		"voice": "alienSyl",
		"voice_pitch": 0.62,
		"actor": self,
		"lines": _lines,
		"on_start": func(_d: Dictionary) -> void: _on_start(),
		"on_end": func(_d: Dictionary) -> void: _on_end(),
		"shot": {"cam_dist": 2.35, "cam_side": 0.12, "cam_y": 1.15, "look_y": 0.88, "look_side": 0.26, "spot_fwd": 1.15, "spot_side": 0.85},
	})


func _lines() -> Array:
	if _met:
		return [
			{"text": "Back again, darling? You cannot resist the aura. Few can.", "stance": &"lounge", "aura": 0.25, "mood": &"smug"},
			{"text": "Drink well, enjoy Club 9, and stay ready. A man of my caliber ALWAYS has grand work on the horizon.", "stance": &"power", "aura": 0.72, "mood": &"smug"},
		]
	return [
		{"text": "What's all this rubbish? You walk into MY velvet sanctuary looking like that?", "stance": &"power", "aura": 0.45, "mood": &"angry"},
		{"text": "You ain't ever seen a man of this caliber. Welcome to Club 9—the crown jewel of FOINT CITY, paid in full by sheer magnificence.", "stance": &"lounge", "aura": 0.22, "mood": &"smug"},
		{"text": "Look at them on that floor. They worship the lights, the bass... and they ENVY MY POWER!", "stance": &"taunt", "aura": 1.15, "mood": &"angry"},
		{"text": "Keep your weapon sharp, darling. Soon I'll have a job worthy of standing beside a living god.", "stance": &"power", "aura": 0.50, "mood": &"smug"},
	]


func _on_start() -> void:
	_in_talk = true
	body.stance = &"power"
	body.aura = 0.45


func _on_end() -> void:
	_in_talk = false
	_met = true
	body.set_talk(false)
	body.stance = &"lounge"
	body.aura = 0.22
	body.mood = &"smug"


# ---- Dialogue actor callbacks ----
func on_line(L: Dictionary) -> void:
	if L.has("stance"):
		body.stance = L["stance"]
	if L.has("aura"):
		body.aura = float(L["aura"])
		if body.aura > 0.8 and body.cape != null:
			body.cape.kick(Vector3(0.0, 1.8, 0.0))
	if L.has("mood"):
		body.mood = L["mood"]


func set_talk(v: bool) -> void:
	body.set_talk(v)


func look_at_point(x: float, z: float) -> void:
	var py := Game.player.y + 1.42 if Game.player != null else STAND.y + 1.15
	body.look_at_xz(x, z, py)


func look_away() -> void:
	body.look_away()


func mouth_world() -> Vector3:
	return body.mouth_world()


func _exit_tree() -> void:
	if target != null and Game.combat != null:
		Game.combat.targets.erase(target)


## Shooting Lord Caliber does zero damage — a crackling electric charge pops right off the impact spot and he doesn't even flinch.
func _on_shot(pt: Variant, from: Variant, _amount: float) -> void:
	if body == null:
		return
	var hit_p := STAND + Vector3(0.0, 0.78, 0.0)
	if pt is Vector3:
		hit_p = pt as Vector3
	elif pt is Dictionary and (pt as Dictionary).has("x"):
		var d := pt as Dictionary
		hit_p = Vector3(float(d["x"]), float(d.get("y", STAND.y + 0.78)), float(d["z"]))
	var from_p := Vector3.ZERO
	if from is Vector3:
		from_p = from as Vector3
	elif from is Object and "x" in from and "z" in from:
		from_p = Vector3(float(from.get("x")), float(from.get("y")) + 1.1 if "y" in from else STAND.y + 0.9, float(from.get("z")))
	elif from is Dictionary and (from as Dictionary).has("x"):
		var fd := from as Dictionary
		from_p = Vector3(float(fd["x"]), float(fd.get("y", STAND.y + 0.9)), float(fd["z"]))
	body.deflect_hit(hit_p, from_p)
	if Game.fx != null:
		Game.fx.sparks(hit_p, 12, 4.5, body._elec_nrm, 0x88e6ff)
	if Game.sfx != null:
		Game.sfx.play_at("arc_zap", hit_p.x, hit_p.y, hit_p.z, {"range": 22.0, "pitch": 1.25})


func tick(_time: float, dt: float) -> void:
	if body == null:
		return
	var P := Game.player
	var goal_yaw := BASE_YAW
	if _in_talk:
		goal_yaw = TALK_YAW
		if P != null:
			body.look_at_xz(P.x, P.z, P.y + 1.42)
	else:
		_phase_t += dt
		# Lavish VIP cycle: 8 s hands-on-hips power stance (golden shimmer) -> 10 s cigar lounge!
		var cyc := fposmod(_phase_t, 18.0)
		if cyc < 8.0:
			body.stance = &"power"
			_aura_pulse = 0.28 + 0.16 * (0.5 + 0.5 * sin(cyc * 2.1))
			body.aura = _aura_pulse
			body.mood = &"smug"
		else:
			body.stance = &"lounge"
			body.aura = 0.10
			body.mood = &"smug"
		if P != null:
			var dx := P.x - STAND.x
			var dz := P.z - STAND.z
			var dist := hypot(dx, dz)
			if dist < 5.2:
				body.look_at_xz(P.x, P.z, P.y + 1.45)
				if dist < 3.1:
					goal_yaw = atan2(dx, dz)
			else:
				body.look_away()

	var dy := atan2(sin(goal_yaw - _yaw), cos(goal_yaw - _yaw))
	_yaw += dy * (1.0 - exp(-dt * 6.0))
	body.rotation.y = _yaw
	if _key_light != null:
		_key_light.light_energy = 1.55 + body.aura * 0.9
	body.update(dt)


static func hypot(a: float, b: float) -> float:
	return sqrt(a * a + b * b)
