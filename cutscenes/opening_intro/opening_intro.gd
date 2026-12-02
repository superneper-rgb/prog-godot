class_name OpeningIntro
extends Node
## New Game Opening Cutscene (Acts 1-4): Rainy FOINT transit stop (Owner & Klorky's Schleedknack confrontation) -> PROG title card -> moody bus ride & nameless grimy apartment lobby -> 8-floor escalating dingy elevator montage -> Floor 28 silence & real apartment bed collapse -> seamless handoff into AptWakeup.

const LOOK_STATION := {
	"ao": 0.82, "ao_radius": 1.2, "ao_fade": 48.0,
	"bloom": 0.34, "bloom_threshold": 0.82, "bloom_knee": 0.24, "bloom_hot": 0.45,
	"streak": 0.12, "streak_cut": 0.48, "streak_tint": [0.35, 0.68, 1.0],
	"scurve": 0.12, "saturation": 1.02, "vibrance": 0.18,
	"shadow_tint": [0.92, 0.94, 1.12], "high_tint": [1.02, 1.0, 0.96],
	"vignette": 0.36, "vignette_tint": [0.01, 0.0, 0.05], "grain": 0.026,
}
const LOOK_RIDE := {
	"ao": 0.72, "ao_radius": 0.9, "ao_fade": 32.0,
	"bloom": 0.46, "bloom_threshold": 0.68, "bloom_knee": 0.24,
	"streak": 0.20, "streak_cut": 0.32, "streak_tint": [0.40, 0.72, 1.0],
	"scurve": 0.12, "saturation": 0.92, "vibrance": 0.12,
	"shadow_tint": [0.90, 0.96, 1.12], "high_tint": [1.02, 1.0, 0.95],
	"vignette": 0.42, "vignette_tint": [0.005, 0.01, 0.04], "grain": 0.030,
}
const LOOK_LOBBY := {
	"ao": 0.76, "ao_radius": 0.9, "ao_fade": 34.0,
	"bloom": 0.36, "bloom_threshold": 0.64,
	"gamma": [1.08, 1.10, 1.02], "scurve": 0.08, "saturation": 0.86, "vibrance": 0.04,
	"shadow_tint": [0.96, 1.02, 0.95], "high_tint": [1.04, 1.01, 0.92],
	"vignette": 0.34, "vignette_tint": [0.01, 0.015, 0.01], "grain": 0.034,
}
const LOOK_ELEV := {
	"ao": 0.78, "ao_radius": 0.8, "ao_fade": 26.0,
	"bloom": 0.28, "bloom_threshold": 0.82, "bloom_knee": 0.24,
	"gamma": [1.04, 1.06, 0.99], "scurve": 0.10, "saturation": 0.92,
	"shadow_tint": [0.96, 1.02, 0.96], "high_tint": [1.02, 1.0, 0.95],
	"vignette": 0.38, "vignette_tint": [0.01, 0.015, 0.01], "grain": 0.032,
}
const LOOK_ELEV_CHAOS := {
	"ao": 0.78, "ao_radius": 0.8, "ao_fade": 26.0,
	"bloom": 0.40, "bloom_threshold": 0.76, "bloom_knee": 0.25, "bloom_hot": 0.50,
	"streak": 0.14, "streak_cut": 0.44, "streak_tint": [0.85, 0.42, 1.0],
	"scurve": 0.14, "saturation": 1.10, "vibrance": 0.20,
	"shadow_tint": [0.98, 0.94, 1.08], "high_tint": [1.04, 0.98, 0.96],
	"vignette": 0.42, "vignette_tint": [0.03, 0.0, 0.04], "aberration": 0.0020, "grain": 0.034,
}

var on := false
var camera := View.Shot.new()
var t := 0.0
var hold := false      # freeze clock for deterministic peek testing

var _level: ExportedLevel
var _sets: OpeningSets = null
var _actors: OpeningActors = null
var _audio: OpeningAudio = null
var _chain_wakeup := true
var _skip_at := -1.0
var _finishing := false
var _apt_hidden := false
var _cur_stage := &""
var _cur_look := &""
var _cur_floor := 1
var _prev_armed := false
var _prev_idx := -1
var _prev_tv := true
var _front_door: Node3D = null

# Boarding the bus, in seconds after it stops: he starts to get up, is on his feet BOARD_RISE_T later, reaches the foot of the doorway, is inside, the doors are shut.
const BOARD_RISE := 0.25
const BOARD_RISE_T := 1.10
const BOARD_STEP := 3.65
const BOARD_IN := 4.70
const BOARD_SHUT := 5.20
const STEP_EDGE := 0.48      # how far short of the bus's sill he stops to step up

# ---- Prog works the doors himself (user, 2026-12-02; the street door, the lift's and his own used to open by themselves before he got to them). Each is a
# path walked at a real speed (_walk_prog) and a hand put where the thing is (OpeningActors.Reach). ----
const ST_PATH: Array[Vector2] = [Vector2(0.0, 0.45), Vector2(0.24, -1.7), Vector2(0.24, -6.6)]      # off the bus, up the steps and in through the street door
const ST_V := 0.95
const ST_TOUCH_Z := -3.45       # where he is when his palm meets the street door
const ENTRY_OPEN := 1.40        # how far it swings in
const LB_PATH: Array[Vector2] = [Vector2(0.24, -7.3), Vector2(0.32, -13.31)]      # across the lobby to the call button
const LB_IN: Array[Vector2] = [Vector2(0.32, -13.31), Vector2(0.05, -13.98), Vector2(0.0, -14.8)]      # ... and into the lift
const LB_V := 1.0
const HALL_PATH: Array[Vector2] = [Vector2(-2.5, 5.85), Vector2(-1.38, 5.62), Vector2(-0.93, 5.07)]      # floor 28's corridor, to his own door (toward the camera, so the knob and his hand are on its side of him)
const APT_IN: Array[Vector2] = [Vector2(-0.93, 5.07), Vector2(-0.9, 4.3), Vector2(-0.5, 3.55), Vector2(0.9, 2.62), Vector2(2.55, 2.45), Vector2(2.72, 1.35)]      # through it and across the kitchen
const APT_BED: Array[Vector2] = [Vector2(2.72, 1.1), Vector2(2.72, 0.25), Vector2(4.05, -1.05), Vector2(3.98, -2.12)]      # into the bedroom, to the bed
const APT_OPEN := 1.42          # how far his front door swings in
const APT_Y := 0.01

# Timeline tables built dynamically from actual voice clip durations
var _K: Dictionary = {}
var _events: Array[Dictionary] = []
var _ei := 0
var _subs: Array[Dictionary] = []
var _floors: Array[Dictionary] = []      # elevator floor schedule entries
var _riders: Array[Rider] = []


## One of the lift's riders: their own spot in the car, the floor they get on at (where they wait by the door, and the part of that floor's open-door time
## they walk in for) and the floor they get off at (which end of the corridor they leave by, +1 the +X end, and when).
class Rider:
	var key := ""
	var slot := Vector2.ZERO      # x, z in the car (Prog is at 0, -0.25; the doorway is x = -0.79..0.79 at z = 1.1)
	var yaw := 0.0
	var half_w := 0.4             # half their width, arms and all: what has to fit through the doorway and past Prog
	var tuck := 0.0               # > 0: their hands are held this close to their middle while they stand in the car
	var f_on := 0
	var wait := Vector2.ZERO      # where they stand in the corridor when the doors open
	var u_on := Vector2(0.1, 0.5)
	var f_off := 0
	var side_off := 1.0
	var u_off := Vector2(0.1, 0.5)

	func _init(k: String, sl: Vector2, yw: float, hw: float, on: int, wt: Vector2, w_on: Vector2, off: int, s_off: float, w_off: Vector2, tk: float = 0.0) -> void:
		key = k
		slot = sl
		yaw = yw
		half_w = hw
		f_on = on
		wait = wt
		u_on = w_on
		f_off = off
		side_off = s_off
		u_off = w_off
		tuck = tk

	## their own side of the doorway
	func lane() -> float:
		return signf(slot.x) * minf(0.30, 0.76 - half_w)

	## From the doorway to their spot: straight to it by the door, or down the gap between Prog's arm and the wall to one beside or behind him.
	func _inside() -> Array:
		var pts: Array = [Vector2(lane(), 0.82)]
		if slot.y < 0.2:
			pts.append(Vector2(signf(slot.x) * 0.95, 0.30))
		pts.append(slot)
		return pts

	## how far out from the lift's wall (its face is z = 1.26) they walk along it: room for their shoulders, and behind the floor's commotion
	func lane_z() -> float:
		return clampf(1.28 + half_w, 1.62, 1.86)

	## the way in: from where they wait, along the wall to the front of the doorway, in
	func path_in() -> Array:
		var pts: Array = [wait, Vector2(lane() + signf(wait.x) * 0.12, 1.60)]
		pts.append_array(_inside())
		return pts

	## the way out: straight out of the doorway, then off along the wall
	func path_out() -> Array:
		var pts := _inside()
		pts.reverse()
		pts.append(Vector2(lane(), 1.50))
		pts.append(Vector2(side_off * (0.80 + half_w * 0.5), lane_z()))
		pts.append(Vector2(side_off * (2.2 + half_w), lane_z()))
		return pts


## Where a rider is at one moment of a floor.
class RiderAt:
	var here := false      # in the car, or in the corridor on their way in or out
	var pos := Vector2.ZERO
	var yaw := 0.0
	var moving := false
	var dist := 0.0
	var speed := 0.0
var _last_sub_key := ""

# Overlay UI placed under Game.ui below Game.ui.dialog so shared letterbox & subtitles sit on top
var _fade: ColorRect = null
var _title_box: Control = null
var _title_lbl: Label = null
var _title_sub: Label = null
var _hint: Label = null


func _init(level: ExportedLevel) -> void:
	name = "OpeningIntro"
	_level = level


## True while Acts 1-3 own the viewport and ApartmentLevel's room/props/audio should stay hidden.
func hides_apartment() -> bool:
	return on and _apt_hidden


func play(chain_wakeup: bool = true) -> bool:
	var P := Game.player
	if on or P == null:
		return false
	_chain_wakeup = chain_wakeup
	if _audio == null:
		_audio = OpeningAudio.new()
		add_child(_audio)
	if _sets == null:
		_sets = OpeningSets.new()
		_sets.build(_level)
	if _actors == null:
		_actors = OpeningActors.new()
		_actors.build(_sets)
	var fd := _level.node_named("front door")
	_front_door = fd[0] if not fd.is_empty() else null

	_prev_armed = P.armed
	_prev_idx = P.weapon_idx
	P.armed = false
	P.rl_on = false
	P.ads = false
	P.vx = 0.0
	P.vz = 0.0
	P.vy = 0.0
	P.grounded = true
	P.crouch_hide = true
	P.mode = &"cine"      # hides Game.view.blob during Acts 1-3

	if _level.get(&"props") != null:
		_prev_tv = _level.props.tv_on
		_level.props.set_tv(true)

	_build_timeline()
	_build_ui()
	Game.ui.dialog.set_bars(true, true)
	Game.ui.dialog.subtitle("")
	Game.hud.set_suppressed(true)

	on = true
	t = 0.0
	_ei = 0
	_skip_at = -1.0
	_finishing = false
	_cur_stage = &""
	_cur_look = &""
	_cur_floor = 1
	_last_sub_key = ""
	_set_apt_hidden(true)
	_actors.attach_prog(Game.animator)
	_audio.start_beds()
	_eval_frame(0.016)
	return true


func skip() -> void:
	if not on or _finishing or _skip_at >= 0.0:
		return
	_skip_at = t
	_audio.stop_voice()
	Game.ui.dialog.subtitle("")


## Jump deterministically to any timestamp s (seconds) for visual verification via peek.mjs.
func seek(s: float) -> void:
	if not on:
		return
	t = clampf(s, 0.0, float(_K.get("end", 120.0)) - 0.02)
	_ei = 0
	while _ei < _events.size() and float(_events[_ei]["t"]) <= t:
		_ei += 1
	_audio.stop_voice()
	_last_sub_key = ""
	Game.ui.dialog.subtitle("")
	_eval_frame(0.016)
	if Game.animator != null:
		_actors.attach_prog(Game.animator)
		_actors._prog_t = t
		Game.animator.update(0.016, Game.player)
		pose_player(Game.animator)


func dispose() -> void:
	if _actors != null:
		_actors.detach_prog()
	if _audio != null:
		_audio.stop_all()
	if _sets != null:
		_sets.dispose()
		_sets = null
	_actors = null
	_cleanup_ui()
	if on:
		_restore_apartment(false)
		on = false


# ==============================================================================
# Dynamic Timeline Builder (reads real voice durations from OpeningAudio)
# ==============================================================================

func _ev(tm: float, fn: Callable) -> void:
	_events.append({"t": tm, "fn": fn})


func _say(tm: float, id: String, who: String, fallback_text: String, fallback_dur: float, gain: float = 1.28) -> float:
	var d := _audio.line_dur(id, fallback_dur)
	var txt := _audio.line_text(id, fallback_text)
	_subs.append({"t0": tm, "t1": tm + d + 0.18, "who": who, "text": txt, "id": id})
	_ev(tm, func() -> void: _audio.speak(id, gain))
	return tm + d


func _build_timeline() -> void:
	# The lift's riders, in a car 3 m by 2.5 m. Each side of Prog is a queue: whoever stands nearer the door got on later and gets off sooner, so nobody
	# ever has to walk through anybody. On his right hand: twohead; then the snake-neck behind the gamer; then the naga behind the mop. On his left: the
	# slime; then the hollow giant behind the fishbowl. For that, three of them get off sooner than they used to (2026-12-02): the gamer at 19 with the
	# snake-neck (it was 22), the fishbowl at 22 and the mop at 25 (both were 26, when four left through one doorway in under two seconds). On a floor the
	# ones getting off go first. In the corridor they keep to the strip along the lift's wall, behind that floor's own commotion; `wait` is where the walk
	# in starts, beside the door if there is room there and out of the frame if not. A walk out may run on past the doors closing.
	_riders = [
		Rider.new("twohead", Vector2(-0.97, -0.22), 0.10, 0.48, 3, Vector2(-1.32, 1.72), Vector2(0.03, 0.36), 11, -1.0, Vector2(0.03, 0.42), 0.26),
		Rider.new("slime", Vector2(0.88, 0.47), -0.10, 0.46, 7, Vector2(1.45, 1.76), Vector2(0.04, 0.44), 15, -1.0, Vector2(0.03, 0.80)),
		Rider.new("snakeneck", Vector2(-0.92, -0.96), 0.18, 0.50, 11, Vector2(2.75, 1.78), Vector2(0.30, 0.62), 19, -1.0, Vector2(0.06, 0.62)),
		Rider.new("cyclops_gamer", Vector2(-0.97, -0.25), 0.10, 0.40, 11, Vector2(3.40, 1.68), Vector2(0.44, 0.82), 19, -1.0, Vector2(0.0, 0.50)),
		Rider.new("hole_chest", Vector2(0.80, -0.72), -0.25, 0.60, 15, Vector2(1.75, 1.90), Vector2(0.26, 0.74), 26, 1.0, Vector2(0.18, 1.45), 0.50),
		Rider.new("fishbowl", Vector2(0.98, 0.58), -0.10, 0.37, 15, Vector2(2.95, 1.66), Vector2(0.50, 0.95), 22, -1.0, Vector2(0.02, 0.90)),
		Rider.new("naga", Vector2(-0.91, -0.70), 0.35, 0.36, 19, Vector2(1.35, 1.66), Vector2(0.30, 0.80), 26, -1.0, Vector2(0.0, 1.25)),
		Rider.new("mop_fringe", Vector2(-0.84, 0.37), 0.10, 0.61, 19, Vector2(2.60, 1.90), Vector2(0.36, 0.82), 25, -1.0, Vector2(0.02, 1.20)),
	]
	_K.clear()
	_events.clear()
	_subs.clear()
	_floors.clear()

	# ---- ACT 1: Rainy FOINT Transit Stop (NO MUSIC) ----
	_K["shot1_end"] = 5.0
	_K["shot2_end"] = 9.0
	_ev(0.35, func() -> void: _audio.sfx("train_pass", 0.95))

	var c := 10.5
	_K["o1"] = c
	c = _say(c, "o1", "OWNER", "I lend you my schleedknack. My personal schleedknack. And this is how you return it?", 4.6) + 0.35
	_K["k1"] = c
	c = _say(c, "k1", "KLORKY", "What? I put batteries in it.", 2.0) + 0.25
	_K["o2"] = c
	c = _say(c, "o2", "OWNER", "These cheap fucking GOINT batteries!", 2.4) + 0.25
	_K["k2"] = c
	c = _say(c, "k2", "KLORKY", "They fit, don't they?", 1.65) + 0.28
	_K["o3"] = c
	c = _say(c, "o3", "OWNER", "A turd floats in water. Doesn't MAKE IT A BOAT!", 3.4) + 0.35
	_K["k3"] = c
	c = _say(c, "k3", "KLORKY", "You know what your problem is? You gotta make somebody feel small. I did you a favor.", 6.3) + 0.32
	_K["o4"] = c
	_ev(c + 1.15, func() -> void: _audio.sfx("shorkle", 1.05))
	c = _say(c, "o4", "OWNER", "A favor? It's fucking shorkling now!", 3.5) + 0.28
	_K["k4"] = c
	c = _say(c, "k4", "KLORKY", "It was doing that when you gave it to me.", 2.2) + 0.25
	_K["o5"] = c
	_ev(c + 0.15, func() -> void: _audio.sfx("shorkle", 1.15))
	c = _say(c, "o5", "OWNER", "Through the VENT, Klorky!", 2.0) + 0.38
	_K["k5"] = c
	c = _say(c, "k5", "KLORKY", "Yeah, well, I bet this guy thinks you're a fucking asshole too!", 3.45) + 0.30
	_K["o6"] = c
	var o6_d := _audio.line_dur("o6", 8.4)
	_K["o6_prog_cu"] = c + o6_d * 0.56       # reverse telephoto deadpan on Prog as Owner screams "ORIFICE FOR A SHIT MACHINE, HUH?!"
	_ev(c + o6_d - 1.1, func() -> void: _audio.sfx("bus_arrive", 0.95))
	c = _say(c, "o6", "OWNER", "Oh yeah? Aye! AYE! ASSHOLE, HUH? You think I'm some kind of—some kind of ORIFICE FOR A SHIT MACHINE, HUH?", 8.4) + 0.75
	_K["bus_stop"] = c
	_ev(c - 0.1, func() -> void: _audio.sfx("bus_door", 0.9))
	_K["k6"] = c + 0.35
	# Boarding (2026-12-02): Prog gets up as the doors open, crosses the pavement to them and steps up into the bus, and the doors shut behind him: BOARD_SHUT
	# seconds from the stop, about 1.8 s more than the old cut from the bench into a seat. Klorky's last line plays over the start of it.
	c = maxf(_say(c + 0.35, "k6", "KLORKY", "Aye, leave the schleedknack!", 2.1) + 0.6, c + BOARD_SHUT)

	# ---- COLD OPEN STING: Bus pulls away + PROG Title Card ----
	_K["bus_boarded"] = c
	_ev(c - 0.55, func() -> void: _audio.sfx("bus_door", 0.85))
	_ev(c + 0.45, func() -> void: _audio.sfx("bus_leave", 0.95))
	_K["title_in"] = c + 1.05
	_ev(c + 1.05, func() -> void: _audio.sfx("title_hit", 0.9))
	c += 5.4
	_K["act2a"] = c

	# ---- ACT 2A: Moody Rainy Bus Window Ride ----
	c += 5.6
	_K["act2b"] = c

	# ---- ACT 2B: Off Bus onto Rainy Street + Nameless Grimy Complex ----
	_ev(c + 0.15, func() -> void: _audio.sfx("bus_leave", 0.75))
	# He stands a moment as the bus pulls out, walks up the steps and shoves the street door in: the scene is as long as that walk, and cuts as he goes through.
	var st_t0 := c + 0.55
	var st_touch := _move_time(ST_PATH, st_t0, ST_V, PI, ST_PATH[0].distance_to(ST_PATH[1]) + (ST_PATH[1].y - ST_TOUCH_Z))
	_K["st_walk"] = st_t0
	_K["st_touch"] = st_touch
	_ev(st_touch + 0.04, func() -> void: _audio.sfx("lobby_door", 0.85))
	c = st_touch + 0.95
	_K["act2c"] = c

	# ---- ACT 2C: Dingy Lobby (Binocular Clerk + Leaking Pipe -> Elevator) ----
	# Already walking at the cut; he stops at the call button, presses it, waits for the doors and goes in.
	var lb_t0 := c - 1.1
	var lb_press := _move_time(LB_PATH, lb_t0, LB_V, PI, _path_len(LB_PATH)) + 0.3
	_K["lb_walk"] = lb_t0
	_K["lb_press"] = lb_press
	_K["lb_in"] = lb_press + 1.5
	_ev(lb_press, func() -> void: _audio.sfx("btn_click", 1.0))
	_ev(lb_press + 0.65, func() -> void: _audio.sfx("elev_ding", 0.75))
	_ev(lb_press + 0.8, func() -> void: _audio.sfx("elev_open", 0.85))
	c = lb_press + 3.3
	_K["act3"] = c

	# ---- ACT 3: 8-Floor Escalating Dingy Elevator Montage (accelerating open + travel durations!) ----
	# Format: [floor_num, travel_closed_dur, open_dur, chaos_sfx, lines: [[delay, id, who, fallback, talks_over?, gain?]]]
	# The doors shut on whoever is still talking (OpeningAudio.door_cut): floors 22 and 25 are cut mid-rant on purpose
	# (user, 2026-12-02), the floors keep speeding up, and the subtitle of a cut line ends on a dash.
	var d3a := _audio.line_dur("f3_a", 3.95)
	var d7a := _audio.line_dur("f7_a", 3.68)
	var d11a := _audio.line_dur("f11_a", 3.30)
	var d15a := _audio.line_dur("f15_a", 4.11)
	var floor_specs: Array = [
		[3, 1.40, d3a + _audio.line_dur("f3_b", 2.29) + 1.05, "", [
			[0.25, "f3_a", "TWO-HEAD (BOWLER)", "I'm telling you, you fucked my wife in my dream!"],
			[0.45 + d3a, "f3_b", "TWO-HEAD (BEANIE)", "Dude, we have the same cock!"],
		]],
		[7, 1.15, d7a + _audio.line_dur("f7_b", 3.17) + 0.20, "chaos_spark", [
			[0.20, "f7_a", "FISH BIKER", "Watch where you're fuckin' clicking, jar-boy!"],
			[0.25 + d7a, "f7_b", "BRAIN JAR", "Hey! Hold the door, my fuckin' knee—!"],
		]],
		# The two in the tug of war talk over each other; the floor is long enough for the second line to finish (it
		# used to lose its last 0.4 s to the doors, and the first its last 0.3 s to the second).
		[11, 0.95, maxf(6.25, d11a + _audio.line_dur("f11_b", 3.5) + 0.20), "", [
			[0.15, "f11_a", "MANTA MAID", "Give me the little bastard, he ate my keys!"],
			[d11a - 0.15, "f11_b", "GRINBUDDY", "Ha-haaa! Pull harder, my ribs are popping!", true],
		]],
		[15, 0.80, d15a + _audio.line_dur("f15_b", 1.04) + 0.20, "chaos_laser", [
			[0.12, "f15_a", "GREEN ALIEN", "Get your grey fuckin' hands off me, you bastards!"],
			[0.08 + d15a, "f15_b", "GRAY MOBSTER", "Evenin', neighbor."],
		]],
		# (19 and 26 stand open half a second longer than they did, 3.05 s and 1.8 s: at 19 two riders get off and two get on through one doorway, and
		# at 26 the last two leave and one of them says goodnight on his way)
		[19, 0.65, maxf(3.60, _audio.line_dur("f19_a", 2.72) + 0.35), "chaos_goo", [
			[0.12, "f19_a", "HEART TECH", "Shit! Shit! It's ovulating on the carpet!"],
		]],
		[22, 0.52, 2.85, "chaos_alarm", [
			[0.10, "f22_a", "MECHANIC", "Get back here, you two-legged doorway! I'll weld your ass shut!"],
		]],
		[25, 0.42, 2.55, "chaos_spark", [
			[0.06, "f25_a", "HOTDOG", "Stop biting my bun, you CRT piece of shit!"],
		]],
		[26, 0.36, maxf(2.30, _audio.line_dur("f26_a", 1.41) + 0.38), "chaos_inferno", [
			# This take is 8-11 dB under every other line (peak 0.33), so it is lifted to match.
			[0.14, "f26_a", "HOLE-CHEST", "Alright man, have a good night!", false, 2.7],
		]],
	]
	for sp: Array in floor_specs:
		var fl: int = sp[0]
		var tr_d: float = sp[1]
		var op_d: float = sp[2]
		var csfx: String = sp[3]
		var t_travel := c
		var t_open := c + tr_d
		var t_close := t_open + op_d
		_floors.append({"floor": fl, "t_travel": t_travel, "t_open": t_open, "t_close": t_close})
		_ev(t_open - 0.08, func() -> void: _audio.sfx("elev_ding", 0.65))
		_ev(t_open, func() -> void: _audio.sfx("elev_open", 0.85))
		if csfx != "":
			var c_gain := 0.7 if csfx == "chaos_inferno" else 0.95      # the roar sits under floor 26's one calm line
			_ev(t_open + 0.12, func() -> void: _audio.sfx(csfx, c_gain))
		var t_shut := t_close - 0.12      # the closing doors meet the voice here
		for ln: Array in (sp[4] as Array):
			var l_at := t_open + float(ln[0])
			var l_id := String(ln[1])
			var l_who := String(ln[2])
			var l_over: bool = ln.size() > 4 and bool(ln[4])
			var l_gain: float = float(ln[5]) if ln.size() > 5 else 1.18
			var full := _audio.line_dur(l_id, 1.8)
			var heard := t_shut - l_at
			var txt := _audio.line_text(l_id, String(ln[3]))
			if full - heard > 0.35:
				txt = _audio.text_until(l_id, heard, txt)
			var d := minf(full, maxf(0.6, heard))
			_subs.append({"t0": l_at, "t1": l_at + d + 0.1, "who": l_who, "text": txt, "id": l_id})
			_ev(l_at, func() -> void: _audio.speak(l_id, l_gain, l_over))
		_ev(t_shut, func() -> void:
			_audio.door_cut()
			_audio.sfx("elev_close", 0.9))
		c = t_close

	# ---- ACT 4: Floor 28 DEAD SILENCE -> Real Apartment Entry & Bed Collapse ----
	_K["f28_silence"] = c
	_K["f28_open"] = c + 1.35
	_ev(float(_K["f28_open"]) - 0.05, func() -> void: _audio.sfx("elev_ding", 0.95))
	_ev(float(_K["f28_open"]) + 0.08, func() -> void: _audio.sfx("elev_open", 0.72))
	_ev(float(_K["f28_open"]) + 1.45, func() -> void: _audio.sfx("exhale", 0.9))
	c = float(_K["f28_open"]) + 3.8
	# The corridor: the last steps to his door, the knob, the push. Then the same door from inside as he comes through it, and a cut ahead to the bedroom.
	_K["act4_door"] = c
	var hl_t0 := c - 0.7
	var hl_at := _move_time(HALL_PATH, hl_t0, ST_V, _path_yaw(HALL_PATH), _path_len(HALL_PATH)) + 0.2      # (... and turned to face it)
	_K["hl_walk"] = hl_t0
	_K["apt_grip"] = hl_at + 0.25
	_K["apt_push"] = hl_at + 0.75
	_ev(float(_K["apt_grip"]) + 0.2, func() -> void: _audio.sfx("apt_door", 0.85))
	c = float(_K["apt_push"]) + 0.85
	_K["act4_apt"] = c
	_K["apt_bedcam"] = c + 2.5
	_K["bd_walk"] = c + 2.0
	_K["act4_bed"] = _move_time(APT_BED, c + 2.0, LB_V, PI, _path_len(APT_BED)) + 0.05
	_ev(float(_K["act4_bed"]) + 0.55, func() -> void: _audio.sfx("bed_flop", 0.95))
	_K["fade_out"] = float(_K["act4_bed"]) + 2.8
	_K["end"] = float(_K["fade_out"]) + 1.8

	_events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))


# ==============================================================================
# Frame Update & Deterministic Evaluation
# ==============================================================================

func update(dt: float) -> void:
	if not on:
		return
	if Game.paused:
		_audio.set_paused(true)
		return
	_audio.set_paused(false)
	if not hold:
		t += dt
	_audio.tick_voice(dt)

	# Skip controls (matches AptWakeup: X / Enter / Space / Pad B)
	if Inp.key_hit(KEY_X) or Inp.key_hit(KEY_ENTER) or Inp.key_hit(KEY_SPACE) or Inp.key_hit(KEY_KP_ENTER):
		skip()
	if Inp.using_pad and (Inp.btn(&"b").pressed or Inp.btn(&"attack").pressed):
		Inp.btn(&"attack").pressed = false
		skip()

	while _ei < _events.size() and float(_events[_ei]["t"]) <= t:
		var ev := _events[_ei]
		_ei += 1
		if _skip_at < 0.0:
			(ev["fn"] as Callable).call()

	if _skip_at >= 0.0 and t - _skip_at >= 0.45:
		_finish_and_handoff()
		return
	if t >= float(_K["end"]):
		_finish_and_handoff()
		return

	_eval_frame(dt)


func _eval_frame(dt: float) -> void:
	var t_a2a := float(_K["act2a"])
	var t_a2b := float(_K["act2b"])
	var t_a2c := float(_K["act2c"])
	var t_a3 := float(_K["act3"])
	var t_a4d := float(_K["act4_door"])
	var t_a4 := float(_K["act4_apt"])

	_actors.frame_reset()
	if t < t_a2a:
		_set_apt_hidden(true)
		_set_stage(&"station", &"station")
		_eval_act1(dt)
	elif t < t_a2b:
		_set_apt_hidden(true)
		_set_stage(&"bus_ride", &"ride")
		_eval_act2a(dt)
	elif t < t_a3:
		_set_apt_hidden(true)
		_set_stage(&"street_lobby", &"lobby")
		_eval_act2bc(dt, t >= t_a2c)
	elif t < t_a4d:
		_set_apt_hidden(true)
		_set_stage(&"elevator", &"elev")
		_eval_act3_and_f28(dt)
	elif t < t_a4:
		_set_stage(&"apt_hall", &"apartment")
		_set_apt_hidden(false)
		_eval_act4_door(dt)
	else:
		_set_stage(&"apt_hall" if t < t_a4 + 2.3 else &"none", &"apartment")      # (the corridor stays until the door has shut on it)
		_set_apt_hidden(false)
		_eval_act4_apartment(dt)

	_sets.tick(t, dt, _cur_stage, _cur_floor)
	_update_subtitles()
	_update_overlays()

	# Sync Game.player so Animator computes walk gait cleanly when prog_mode == &"walk"
	var P := Game.player
	if P != null:
		P.x = _actors.prog_pos.x
		P.y = _actors.prog_pos.y
		P.z = _actors.prog_pos.z
		P.yaw = _actors.prog_yaw
		P.grounded = true
		P.dead = false
		P.crouch_hide = true
		if _actors.prog_mode == &"walk":
			P.vx = sin(_actors.prog_yaw) * _actors.prog_walk_v
			P.vz = cos(_actors.prog_yaw) * _actors.prog_walk_v
		else:
			P.vx = 0.0
			P.vz = 0.0


func pose_player(an: Animator) -> void:
	if not on or _actors == null:
		return
	_actors.pose_prog(an, t)


# ==============================================================================
# ACT 1: Rainy FOINT Transit Stop + Owner & Klorky + Bus Departure / PROG Title
# ==============================================================================

func _eval_act1(dt: float) -> void:
	var s1_end := float(_K["shot1_end"])
	var s2_end := float(_K["shot2_end"])
	var t_o1 := float(_K["o1"])
	var t_o2 := float(_K["o2"])
	var t_o3 := float(_K["o3"])
	var t_o4 := float(_K["o4"])
	var t_k4 := float(_K["k4"])
	var t_o5 := float(_K["o5"])
	var t_k5 := float(_K["k5"])
	var t_o6 := float(_K["o6"])
	var t_o6_cu := float(_K["o6_prog_cu"])
	var t_bstop := float(_K["bus_stop"])
	var t_k6 := float(_K["k6"])
	var t_board := float(_K["bus_boarded"])

	# Audio: ZERO music during station rain; moody noir swells only on PROG title card!
	var noir_g := Cutscene.ease_(Cutscene.seg(t, float(_K["title_in"]) - 0.3, float(_K["title_in"]) + 1.2)) * 0.42
	_audio.set_mix(0.68, 10500.0, 0.36, noir_g, 0.0, 1.0, 0.12, dt)

	# Elevated train roaring across viaduct during Shot 1
	var tr_u := Cutscene.seg(t, 0.2, 4.9)
	_sets.train_node.position = Vector3(lerpf(-62.0, 74.0, tr_u), 7.85, 13.5)
	_sets.train_spark_light.light_energy = 10.0 * (0.4 + 0.6 * absf(sin(t * 27.0))) if (tr_u > 0.05 and tr_u < 0.92) else 0.0

	# The bus: hidden until it is on its way (o6_prog_cu), then down the kerb from +X to its stop with the doorway in front of the bench, and away toward -X once
	# the doors have shut. (It used to come the other way and stop with its only door, the driver's, 5 m up the pavement from where Prog walked into its side.)
	var bus := _sets.bus_a1
	var bus_stop := OpeningSets.BUS_STOP_X
	var bus_x := bus_stop + 42.0
	var doors := 0.0
	if t >= t_o6_cu - 0.5 and t < t_board:
		bus_x = lerpf(bus_stop + 34.0, bus_stop, Cutscene.ease_out(Cutscene.seg(t, t_o6_cu - 0.5, t_bstop)))
		doors = Cutscene.ease_(Cutscene.seg(t, t_bstop, t_bstop + 0.6)) * (1.0 - Cutscene.ease_(Cutscene.seg(t, t_board - 0.55, t_board)))
	elif t >= t_board:
		bus_x = lerpf(bus_stop, bus_stop - 46.0, Cutscene.ease_in(Cutscene.seg(t, t_board + 0.35, float(_K["act2a"]) + 0.5)))
	bus.root.visible = t >= t_o6_cu - 0.6
	bus.root.position = Vector3(bus_x, 0.0, OpeningSets.BUS_LANE_Z)
	bus.set_doors(doors)
	bus.roll(bus_stop - bus_x)

	# Prog: on the bench through the argument. When the doors open he gets up, crosses the pavement to them and steps up inside, where he stands as the bus leaves.
	# (2026-12-02: he used to cut from sitting into a full-speed walk, and from the walk into a seat.)
	var t_rise := t_bstop + BOARD_RISE
	var t_walk := t_rise + BOARD_RISE_T
	var t_step := t_bstop + BOARD_STEP
	var t_in := t_bstop + BOARD_IN
	var seat := Vector3(OpeningSets.PROG_LANE_X, 0.15, -2.42)
	var step_z := OpeningSets.BUS_LANE_Z - OpeningSets.BUS_FLANK - STEP_EDGE      # where he stands to step up: STEP_EDGE short of the bus's sill
	_actors.prog_yaw = 0.0
	_actors.prog_seat_h = OpeningSets.BENCH_SEAT
	_actors.prog_head_yaw = 0.0
	_actors.prog_head_pitch = 0.04
	_actors.prog_cig_on = t < t_o6_cu + 1.0
	if t < t_rise:
		_actors.prog_mode = &"sit_bench"
		_actors.prog_pos = seat
	elif t < t_walk:
		_actors.prog_mode = &"rise"
		_actors.prog_pos = seat
		_actors.prog_rise = (t - t_rise) / BOARD_RISE_T
	elif t < t_step:
		var z0 := seat.z + OpeningActors.SEAT_FEET
		var pace := (step_z - z0) / (t_step - t_walk)
		var wm := _move_actor([Vector2(seat.x, z0), Vector2(seat.x, step_z)], t, t_walk, pace, 0.0, 0.0)
		var wm_was := _move_actor([Vector2(seat.x, z0), Vector2(seat.x, step_z)], t - 0.03, t_walk, pace, 0.0, 0.0)
		_actors.prog_mode = &"walk"
		_actors.prog_pos = Vector3(float(wm["x"]), 0.15, float(wm["z"]))
		_actors.prog_walk_v = (float(wm["dist"]) - float(wm_was["dist"])) / 0.03      # the gait follows the speed he is really moving at, through the start and the stop
	else:
		_actors.prog_mode = &"step_up"
		_actors.prog_step = Cutscene.seg(t, t_step, t_in)
		_actors.prog_step_h = OpeningSets.BUS_FLOOR + 0.016 - 0.15      # (the floor's covering is 16 mm thick)
		_actors.prog_step_edge = STEP_EDGE
		_actors.prog_pos = Vector3(seat.x + bus_x - bus_stop, 0.15, step_z)      # (once inside, he goes where the bus goes)

	# ---- Owner (cyclops) & Klorky (couch_worm): stride-synced walks, 1.80m clear spacing, ClubDance two-bone arm IK & real Schleedknack grip ----
	var owner := _actors.actor("owner")
	var klorky := _actors.actor("klorky")
	# They stay on stage, still walking away, until the scene cuts to the bus ride. (They used to be switched off 0.6 s
	# after the bus doors shut, mid-stride and in plain view of the title shot.)
	var pair_vis := t >= s2_end - 0.55 and t < float(_K["act2a"])
	owner.set_visible(pair_vis)
	klorky.set_visible(pair_vis)
	_actors.schleed.visible = pair_vis
	if pair_vis:
		owner.clear_act()
		klorky.clear_act()
		var t_k1 := float(_K["k1"])
		var t_k2 := float(_K["k2"])
		var t_k3 := float(_K["k3"])
		var o_pos := Vector3(-0.88, 0.15, 0.14)
		var o_yaw := PI * 0.46      # faces Klorky (+X)
		var o_clip := &"idle"
		var o_dist := -1.0
		var k_pos := Vector3(0.92, 0.15, 0.24)
		var k_yaw := -PI * 0.52     # faces Owner (-X)
		var k_clip := &"idle"
		var k_dist := -1.0

		# --- 1. Locomotion (distance-synced footsteps, always facing travel direction, smooth foot pivots) ---
		if t < t_o1 + 0.65:
			# Both walk cleanly in from the left (+X): Klorky tries to lumber past, Owner strides up behind holding Schleedknack; Klorky pivots back to face Owner!
			var om := _move_actor([Vector2(-3.15, 0.14), Vector2(-0.88, 0.14)], t, s2_end - 0.45, 1.15, PI * 0.5, PI * 0.46)
			o_pos = Vector3(float(om["x"]), 0.15, float(om["z"]))
			o_yaw = float(om["yaw"])
			o_clip = &"walk" if bool(om["moving"]) else &"idle"
			o_dist = float(om["dist"])
			var km := _move_actor([Vector2(-0.65, 0.24), Vector2(0.92, 0.24)], t, s2_end - 0.45, 0.85, PI * 0.5, -PI * 0.52)
			k_pos = Vector3(float(km["x"]), 0.15, float(km["z"]))
			k_yaw = float(km["yaw"])
			k_clip = &"walk" if bool(km["moving"]) else &"idle"
			k_dist = float(km["dist"])
		elif t >= t_k5 and t < t_o6:
			# Klorky smoothly pivots toward Prog on the bench to drag him into the argument
			var ku := Cutscene.ease_(Cutscene.seg(t, t_k5 + 0.15, t_k5 + 0.72))
			k_yaw = _lerp_angle(-PI * 0.52, -PI * 0.78, ku)
		elif t >= t_o6 and t < t_bstop + 0.15:
			# Owner snaps head on "Oh yeah?", pivots to face Prog, then marches briskly with planted footsteps up to 0.94m clear of the bench!
			var om := _move_actor([Vector2(-0.88, 0.14), Vector2(-0.36, -1.24)], t, t_o6 + 0.45, 1.15, PI * 0.46, PI)
			o_pos = Vector3(float(om["x"]), 0.15, float(om["z"]))
			o_yaw = float(om["yaw"])
			o_clip = &"walk" if bool(om["moving"]) else &"idle"
			o_dist = float(om["dist"])
			k_yaw = _lerp_angle(-PI * 0.78, -PI * 0.72, Cutscene.ease_(Cutscene.seg(t, t_o6, t_o6 + 0.9)))
		elif t >= t_bstop + 0.15:
			# Owner scoffs, turns cleanly to +X, and strides off along z=-0.68; Klorky turns to +X and lumbers after along z=+0.36 (1.04m clear in Z!)
			# Their lanes run on down the pavement well past anything the title shot can see, clear of the bus-stop pole
			# (now at the kerb) and the far street lamp, which Owner's old lane walked through.
			var om := _move_actor([Vector2(-0.36, -1.24), Vector2(0.65, -0.68), Vector2(3.4, -0.68), Vector2(6.5, -1.15), Vector2(30.0, -1.15)], t, t_bstop + 0.15, 1.48, PI, PI * 0.5)
			o_pos = Vector3(float(om["x"]), 0.15, float(om["z"]))
			o_yaw = float(om["yaw"])
			o_clip = &"walk" if bool(om["moving"]) else &"idle"
			o_dist = float(om["dist"])
			# Klorky stays put for most of his last line, turning to shout it after Owner as he goes by, and only then lumbers after him. (He used to set off before
			# he spoke, so the line came from the back of his head.)
			var k_track := _lerp_angle(-PI * 0.72, atan2(o_pos.x - 0.92, o_pos.z - 0.24), Cutscene.ease_(Cutscene.seg(t, t_bstop + 0.3, t_bstop + 1.1)))
			var km := _move_actor([Vector2(0.92, 0.24), Vector2(1.7, -0.02), Vector2(30.0, -0.10)], t, t_k6 + 1.25, 1.05, k_track, PI * 0.5)
			k_pos = Vector3(float(km["x"]), 0.15, float(km["z"]))
			k_yaw = float(km["yaw"])
			k_clip = &"run" if bool(km["moving"]) else &"idle"
			k_dist = float(km["dist"])

		owner.talk_amp = maxf(_audio.voice_level("o1"), maxf(_audio.voice_level("o2"), maxf(_audio.voice_level("o3"), maxf(_audio.voice_level("o4"), maxf(_audio.voice_level("o5"), _audio.voice_level("o6"))))))
		klorky.talk_amp = maxf(_audio.voice_level("k1"), maxf(_audio.voice_level("k2"), maxf(_audio.voice_level("k3"), maxf(_audio.voice_level("k4"), maxf(_audio.voice_level("k5"), _audio.voice_level("k6"))))))
		owner.walk_dist = o_dist
		klorky.walk_dist = k_dist
		owner.act_stand = (o_clip == &"idle")
		klorky.act_stand = (k_clip == &"idle")

		# --- 2. Owner Skeleton-Space Body Acting & Two-Bone Arm IK (physically gripping Schleedknack!) ---
		var o_br := sin(t * 2.1) * 0.014
		var o_emp := owner.talk_amp
		# hold_mode: 0 = two-handed grip, 1 = right hand grips / left hand gestures, 2 = left hand grips / right hand gestures, 3 = right hand hip carry while exiting
		var hold_mode := 0
		var sc_c := Vector3(0.0, 1.05 + o_br, 0.34)
		var sc_rot := Vector3(0.08, 0.0, 0.0)
		var free_tgt := Vector3(-0.34, 1.05, 0.32)

		if t < t_o1:
			# Walking in carrying Schleedknack firmly in both hands
			sc_c = Vector3(0.0, 1.03, 0.33)
			owner.body_lean = 0.05
		elif t < t_k1:
			# o1: "I lend you my schleedknack. My personal schleedknack. And this is how you return it?"
			var u1 := Cutscene.seg(t, t_o1, t_k1)
			var pump := sin(Cutscene.seg(u1, 0.32, 0.62) * PI) * 0.09
			var tilt_acc := Cutscene.ease_(Cutscene.seg(u1, 0.62, 0.92))
			sc_c = Vector3(0.0, 1.06 + pump + o_emp * 0.03, 0.35 + tilt_acc * 0.04)
			sc_rot = Vector3(0.12 + tilt_acc * 0.24, 0.0, sin(t * 9.0) * 0.05 * o_emp)
			owner.body_lean = 0.08 + tilt_acc * 0.07
			owner.head_pitch = 0.04
		elif t < t_o2:
			# Listening to k1 ("What? I put batteries in it.") — incredulous stare
			sc_c = Vector3(0.0, 1.05 + o_br, 0.34)
			owner.body_lean = 0.05
			owner.head_roll = -0.09
		elif t < t_k2:
			# o2: "These cheap fucking GOINT batteries!" — holds right handle, tilts blue GOINT bay forward & jabs left hand near batteries!
			var u2 := Cutscene.seg(t, t_o2, t_k2)
			var jab := sin(t * 14.0) * 0.045 * o_emp
			hold_mode = 1
			sc_c = Vector3(-0.08, 1.12 + o_emp * 0.03, 0.36)
			sc_rot = Vector3(0.24, 0.42, -0.14)
			free_tgt = Vector3(0.22 + jab, 1.16 + o_emp * 0.05, 0.36)
			owner.body_lean = 0.12
			owner.body_twist = -0.10 * sin(u2 * PI)
		elif t < t_o3:
			# Listening to k2 ("They fit, don't they?")
			sc_c = Vector3(0.0, 1.04 + o_br, 0.34)
			owner.body_lean = 0.04
			owner.head_roll = 0.11
		elif t < t_k3:
			# o3: "A turd floats in water. Doesn't MAKE IT A BOAT!" — left hand cradles Schleedknack, right hand flings out in exasperation!
			var u3 := Cutscene.seg(t, t_o3, t_k3)
			var fling := Cutscene.ease_(Cutscene.seg(u3, 0.42, 0.72)) * (1.0 - 0.35 * Cutscene.seg(u3, 0.78, 1.0))
			hold_mode = 2
			sc_c = Vector3(0.14, 1.02 + o_br, 0.30)
			sc_rot = Vector3(0.10, -0.25, 0.08)
			free_tgt = Vector3(-0.34 - fling * 0.14, 1.02 + fling * 0.16 + o_emp * 0.04, 0.34 + fling * 0.08)
			owner.body_lean = 0.09 + fling * 0.06
			owner.body_twist = 0.14 * fling
		elif t < t_o4:
			# Listening to k3 ("You gotta make somebody feel small. I did you a favor.")
			sc_c = Vector3(0.0, 1.05 + o_br, 0.34)
			owner.body_lean = 0.06
			owner.head_pitch = 0.06
			owner.head_roll = -0.07
		elif t < t_k4:
			# o4: "A favor? It's fucking shorkling now!" — thrusts Schleedknack forward in BOTH hands, tilting the spitting VENT into frame!
			var u4 := Cutscene.seg(t, t_o4, t_k4)
			var thrust := Cutscene.ease_(Cutscene.seg(u4, 0.25, 0.55))
			sc_c = Vector3(0.0, 1.11 + thrust * 0.05 + sin(t * 22.0) * 0.015 * thrust, 0.36 + thrust * 0.05)
			sc_rot = Vector3(0.18 + thrust * 0.16, -0.22 * thrust, sin(t * 18.0) * 0.06 * thrust)
			owner.body_lean = 0.11 + thrust * 0.06
		elif t < t_o5:
			# Listening to k4 ("It was doing that when you gave it to me.")
			sc_c = Vector3(0.0, 1.10 + o_br, 0.36)
			sc_rot = Vector3(0.16, -0.10, 0.0)
			owner.body_lean = 0.09
			owner.head_roll = 0.08
		elif t < t_k5:
			# o5: "Through the VENT, Klorky!" — shakes Schleedknack violently in both hands as vent blasts vapor!
			sc_c = Vector3(0.0, 1.15 + sin(t * 26.0) * 0.025, 0.39)
			sc_rot = Vector3(0.28, -0.28, cos(t * 24.0) * 0.10)
			owner.body_lean = 0.15
		elif t < t_o6:
			# k5: Klorky points at Prog -> Owner whips head toward Prog!
			var glance := Cutscene.ease_(Cutscene.seg(t, t_k5 + 0.55, t_k5 + 1.05))
			sc_c = Vector3(0.0, 1.06 + o_br, 0.34)
			owner.head_yaw = 0.62 * glance
			owner.body_twist = 0.18 * glance
		elif t < t_bstop + 0.15:
			# o6: Marches straight up to Prog, then leans in holding Schleedknack in left hand while jabbing right hand inches from Prog's face!
			if o_clip == &"walk":
				hold_mode = 2
				sc_c = Vector3(0.16, 1.02, 0.30)
				sc_rot = Vector3(0.10, -0.22, 0.05)
				free_tgt = Vector3(-0.34, 0.94 + sin(o_dist * 5.2) * 0.08, 0.24)
				owner.body_lean = 0.10
			else:
				hold_mode = 2
				var jab := sin(t * 16.0) * 0.065 * o_emp
				sc_c = Vector3(0.16, 1.06 + o_emp * 0.025, 0.33)
				sc_rot = Vector3(0.16, -0.26, 0.08)
				free_tgt = Vector3(-0.18, 1.18 + o_emp * 0.06, 0.36 + maxf(0.0, jab))
				owner.body_lean = 0.16 + o_emp * 0.04
				owner.body_twist = 0.12
				owner.head_pitch = 0.08
		else:
			# Storming off right carrying Schleedknack firmly in his right hand at his hip
			hold_mode = 3
			sc_c = Vector3(-0.26, 0.88, 0.22)
			sc_rot = Vector3(-0.15, 0.25, 0.18)
			owner.body_lean = 0.08

		# Configure Owner's two-bone arm IK targets from hold_mode
		var sc_b := Basis.from_euler(sc_rot)
		owner.ik_l_pole = Vector3(0.38, -0.26, -0.32)
		owner.ik_r_pole = Vector3(-0.38, -0.26, -0.32)
		if hold_mode == 0:
			owner.ik_l_on = true
			owner.ik_r_on = true
			owner.ik_l_tgt = sc_c + sc_b * Vector3(0.155, -0.02, -0.045)
			owner.ik_r_tgt = sc_c + sc_b * Vector3(-0.155, -0.02, -0.045)
		elif hold_mode == 1:
			owner.ik_r_on = true
			owner.ik_l_on = true
			owner.ik_r_tgt = sc_c + sc_b * Vector3(-0.155, -0.02, -0.045)
			owner.ik_l_tgt = free_tgt
		elif hold_mode == 2:
			owner.ik_l_on = true
			owner.ik_r_on = true
			owner.ik_l_tgt = sc_c + sc_b * Vector3(0.155, -0.02, -0.045)
			owner.ik_r_tgt = free_tgt
		else:
			owner.ik_l_on = false
			owner.ik_r_on = true
			owner.ik_r_tgt = sc_c + Vector3(-0.08, 0.02, -0.04)

		# --- 3. Klorky Skeleton-Space Worm-Neck Acting & Wide Two-Bone Arm IK (zero belly/sleeve clipping!) ---
		var k_br := sin(t * 1.9 + 1.1) * 0.015
		var k_emp := klorky.talk_amp
		klorky.ik_l_pole = Vector3(0.48, -0.22, -0.24)
		klorky.ik_r_pole = Vector3(-0.48, -0.22, -0.24)
		if k_clip == &"idle":
			# Default relaxed belly-side arms (safely outside couch_worm's wide belly!)
			klorky.ik_l_on = true
			klorky.ik_r_on = true
			klorky.ik_l_tgt = Vector3(0.46, 0.56 + k_br, 0.24)
			klorky.ik_r_tgt = Vector3(-0.46, 0.56 + k_br, 0.24)
			if t >= t_k1 and t < t_o2:
				# k1: "What? I put batteries in it." — defensive palms-up two-hand shrug
				var s1 := sin(Cutscene.seg(t, t_k1, t_o2 - 0.15) * PI)
				klorky.ik_l_tgt = Vector3(0.46 + 0.06 * s1, 0.56 + 0.26 * s1 + k_emp * 0.04, 0.24 + 0.08 * s1)
				klorky.ik_r_tgt = Vector3(-0.46 - 0.06 * s1, 0.56 + 0.26 * s1 + k_emp * 0.04, 0.24 + 0.08 * s1)
				klorky.body_lean = -0.06 * s1
				klorky.head_roll = 0.15 * s1
				klorky.head_pitch = -0.08 * s1
			elif t >= t_k2 and t < t_o3:
				# k2: "They fit, don't they?" — smug wide shrug, chin up
				var s2 := sin(Cutscene.seg(t, t_k2, t_o3 - 0.15) * PI)
				klorky.ik_l_tgt = Vector3(0.46 + 0.07 * s2, 0.56 + 0.28 * s2, 0.24 + 0.06 * s2)
				klorky.ik_r_tgt = Vector3(-0.46 - 0.07 * s2, 0.56 + 0.28 * s2, 0.24 + 0.06 * s2)
				klorky.body_lean = -0.07 * s2
				klorky.head_roll = -0.16 * s2
				klorky.head_pitch = -0.14 * s2
			elif t >= t_k3 and t < t_o4:
				# k3: "You gotta make somebody feel small. I did you a favor." — indignant gesture at Owner, then chest tap
				var u3 := Cutscene.seg(t, t_k3, t_o4 - 0.2)
				if u3 < 0.62:
					var g := sin(Cutscene.seg(u3, 0.05, 0.60) * PI)
					klorky.ik_r_tgt = Vector3(-0.40 + 0.04 * g, 0.58 + 0.28 * g + k_emp * 0.04, 0.26 + 0.16 * g)
					klorky.body_lean = 0.10 * g
					klorky.head_pitch = 0.05 * g
				else:
					var f := sin(Cutscene.seg(u3, 0.62, 0.98) * PI)
					klorky.ik_r_tgt = Vector3(-0.36, 0.60 + 0.24 * f, 0.28 + 0.08 * f)
					klorky.ik_l_tgt = Vector3(0.48, 0.62 + 0.12 * f, 0.26)
					klorky.body_lean = -0.06 * f
					klorky.head_pitch = -0.12 * f
			elif t >= t_k4 and t < t_o5:
				# k4: "It was doing that when you gave it to me." — casual dismissive right-hand wave-off
				var w4 := sin(Cutscene.seg(t, t_k4, t_o5 - 0.15) * PI)
				klorky.ik_r_tgt = Vector3(-0.48 + sin(t * 7.5) * 0.07 * w4, 0.58 + 0.24 * w4, 0.24 + 0.12 * w4)
				klorky.head_yaw = 0.20 * w4
				klorky.head_roll = -0.12 * w4
			elif t >= t_k5 and t < t_o6:
				# k5: "Yeah, well, I bet this guy thinks you're a fucking asshole too!" — turns worm neck & points straight at Prog!
				var p5 := Cutscene.ease_(Cutscene.seg(t, t_k5 + 0.2, t_k5 + 0.7))
				klorky.body_twist = -0.22 * p5
				klorky.head_yaw = -0.36 * p5
				klorky.ik_r_tgt = Vector3(-0.46, 0.56, 0.24).lerp(Vector3(-0.38, 0.90, 0.44), p5)
				klorky.ik_l_tgt = Vector3(0.48, 0.62, 0.24)
			elif t >= t_o6 and t < t_bstop + 0.15:
				# Watches Owner stomp over and scream at Prog with smug amusement
				klorky.head_yaw = -0.26
				klorky.body_lean = -0.05
		elif t >= t_k6 - 0.18:
			# Chasing Owner yelling "Aye, leave the schleedknack!" — right arm reaching out toward Owner while legs run cleanly!
			klorky.ik_r_on = true
			klorky.ik_r_tgt = Vector3(-0.36, 0.84 + k_emp * 0.04, 0.42)
			klorky.head_pitch = -0.08

		# Apply transforms and solve full skeletons (walk + body acting + two-bone arm IK!)
		owner.place(o_pos, o_yaw, o_clip)
		klorky.place(k_pos, k_yaw, k_clip)
		owner.update_at(t)
		klorky.update_at(t)

		# --- 4. Lock Schleedknack DIRECTLY to Owner's solved real hand world position(s)! ---
		var shorkle := 0.20
		if (t >= t_o4 + 0.85 and t < t_k4) or (t >= t_o5 and t < t_k5):
			shorkle = 1.0
		elif t >= t_o6 and t < t_bstop:
			shorkle = 0.62
		var owner_w_basis := (owner.root.global_transform.basis * sc_b).orthonormalized()
		var prop_w_pos := Vector3.ZERO
		var prop_w_basis := owner_w_basis
		if hold_mode == 0:
			# Two-handed grip: bridge directly between Owner's solved left & right wrists!
			var wl := owner.hand_world_pos("L")
			var wr := owner.hand_world_pos("R")
			var x_ax := (wl - wr).normalized()
			if x_ax.length_squared() < 0.01:
				x_ax = owner_w_basis.x
			var up_ref := owner_w_basis.y
			var z_ax := x_ax.cross(up_ref).normalized()
			var y_ax := z_ax.cross(x_ax).normalized()
			prop_w_basis = Basis(x_ax, y_ax, z_ax)
			prop_w_pos = (wl + wr) * 0.5 + z_ax * 0.052 + y_ax * 0.022
		elif hold_mode == 1 or hold_mode == 3:
			# Right-hand grip: Schleedknack right handle locked directly in Owner's solved right hand!
			var wr := owner.hand_world_pos("R")
			prop_w_pos = wr + owner_w_basis.x * 0.132 + owner_w_basis.z * 0.045 + owner_w_basis.y * 0.02
		else:
			# Left-hand grip: Schleedknack left handle locked directly in Owner's solved left hand!
			var wl := owner.hand_world_pos("L")
			prop_w_pos = wl - owner_w_basis.x * 0.132 + owner_w_basis.z * 0.045 + owner_w_basis.y * 0.02
		_actors.update_schleed_xform(t, shorkle, prop_w_pos, prop_w_basis)

	# ---- Act 1 Dynamic Camera Shots (re-framed for clean 1.80m Owner/Klorky spacing) ----
	var sway := Vector3(sin(t * 0.9) * 0.014, cos(t * 0.7) * 0.010, 0.0)
	if t < s1_end:
		# Shot 1: High Neo-Gotham Crane from passing elevated train down to flickering bus shelter
		var u := Cutscene.ease_(t / s1_end)
		_set_cam(Vector3(10.5, 9.2, 8.8).lerp(Vector3(5.6, 2.8, 4.6), u), Vector3(-2.0, 7.6, 13.0).lerp(Vector3(-0.3, 1.35, -2.2), u), lerpf(50.0, 44.0, u))
	elif t < s2_end:
		# Shot 2: Low wet-curb push-in on Prog deadpan on bench
		var u := Cutscene.ease_((t - s1_end) / (s2_end - s1_end))
		_set_cam(Vector3(2.35, 0.85, 1.3).lerp(Vector3(1.15, 1.18, -0.35), u) + sway, Vector3(-0.35, 1.24, -2.35), lerpf(42.0, 35.0, u))
	elif t < t_o2:
		# Shot 3: Over-Prog's-shoulder watching Klorky lumber past & Owner cut him off gripping Schleedknack
		var u := Cutscene.ease_((t - s2_end) / maxf(0.1, t_o2 - s2_end))
		_set_cam(Vector3(-1.45, 1.48, -3.15).lerp(Vector3(-1.22, 1.46, -2.95), u) + sway, Vector3(0.05, 1.15, 0.18), 44.0)
	elif t < t_o3:
		# Shot 4A: Low wet-asphalt two-shot favoring Owner holding up the crooked blue GOINT batteries
		var u := Cutscene.ease_((t - t_o2) / maxf(0.1, t_o3 - t_o2))
		_set_cam(Vector3(1.95, 1.04, 2.15).lerp(Vector3(1.65, 1.08, 1.92), u) + sway, Vector3(-0.22, 1.16, 0.18), 40.0)
	elif t < t_o4:
		# Shot 4B: Reverse two-shot favoring Klorky's smug gestures & Owner gesturing back
		var u := Cutscene.ease_((t - t_o3) / maxf(0.1, t_o4 - t_o3))
		_set_cam(Vector3(-2.15, 1.14, 1.95).lerp(Vector3(-1.85, 1.16, 1.72), u) + sway, Vector3(0.28, 1.12, 0.20), 40.0)
	elif t < t_k4:
		# Shot 5A: Hero macro insert on the Schleedknack gripped cleanly in BOTH of Owner's hands (blue GOINT batteries + spitting green VENT + Prog behind!)
		var sp := _actors.schleed.global_position
		var u := Cutscene.ease_((t - t_o4) / maxf(0.1, t_k4 - t_o4))
		_set_cam(sp + Vector3(0.45, 0.16, 0.72).lerp(Vector3(0.36, 0.12, 0.58), u), sp + Vector3(-0.02, 0.02, 0.0), 34.0)
	elif t < t_o5:
		# Shot 5B: Clean close-up on Klorky waving it off in the rain (eyes + gesture cleanly framed!)
		_set_cam(Vector3(-0.52, 1.38, 1.58) + sway, Vector3(0.88, 1.20, 0.24), 38.0)
	elif t < t_k5:
		# Shot 5C: Whip close-up on Owner shaking the spitting Schleedknack!
		_set_cam(Vector3(0.55, 1.32, 1.42) + sway * 1.4, Vector3(-0.68, 1.24, 0.14), 35.0)
	elif t < t_o6:
		# Shot 6A: Clean wide-medium showing Klorky turning & pointing directly at Prog on the bench!
		_set_cam(Vector3(2.15, 1.28, 1.35) + sway, Vector3(0.08, 1.18, -0.75), 44.0)
	elif t < t_o6_cu:
		# Shot 6B: Owner striding cleanly up to the shelter & gesturing right in Prog's face!
		var u := Cutscene.ease_((t - t_o6) / maxf(0.1, t_o6_cu - t_o6))
		_set_cam(Vector3(1.88, 1.30, 0.35).lerp(Vector3(1.28, 1.32, -1.62), u) + sway * 1.4, Vector3(-0.48, 1.24, -1.25).lerp(Vector3(-0.34, 1.24, -1.82), u), lerpf(46.0, 38.0, u))
	elif t < t_bstop + 0.15:
		# Shot 7A: Clean past-Owner's-shoulder telephoto deadpan close-up on Prog's unblinking wet face as bus headlights sweep across!
		var u := Cutscene.ease_((t - t_o6_cu) / maxf(0.1, (t_bstop + 0.15) - t_o6_cu))
		_set_cam(Vector3(0.54, 1.36, -1.46).lerp(Vector3(0.38, 1.34, -1.66), u) + sway * 0.5, Vector3(-0.36, 1.30, -2.40), lerpf(34.0, 29.0, u))
	elif t < t_bstop + BOARD_STEP - 0.85:
		# Shot 7B: down the pavement from the bus's nose end. Owner storms off, Klorky shouts k6 after him and follows; nearer us Prog gets up off the bench (left)
		# and starts across to the bus's open doors (right). Everyone is seen whole: the old shot from the kerb had Klorky as the top of a head.
		var u := Cutscene.ease_(Cutscene.seg(t, t_bstop + 0.15, t_bstop + BOARD_STEP - 0.85))
		_set_cam(Vector3(-4.6, 1.3, -1.5).lerp(Vector3(-4.35, 1.28, -1.3), u), Vector3(0.6, 1.1, -0.35), 46.0)      # (from here the shelter's near post stands clear of him as he gets up)
	elif t < t_board:
		# Shot 7C: from inside the bus, across the aisle and out through the open doors: Prog comes up out of the rain into the saloon's light and steps up; the doors shut behind him.
		var u := Cutscene.ease_(Cutscene.seg(t, t_bstop + BOARD_STEP - 0.85, t_board))
		var door_x := OpeningSets.BUS_STOP_X - OpeningSets.BUS_DOOR_Z
		# (the aim comes up with him: at his knees for the step, on his face once he is in)
		var rise := Cutscene.ease_(Cutscene.seg(t, t_bstop + BOARD_STEP + 0.35, t_bstop + BOARD_IN + 0.2))
		_set_cam(Vector3(door_x + 0.03, 1.5, OpeningSets.BUS_LANE_Z + lerpf(0.92, 0.86, u)), Vector3(door_x, lerpf(1.2, 1.3, u) + 0.52 * rise, OpeningSets.KERB_Z), 52.0)
	else:
		# Shot 8 (PROG Title Card): low on the wet road behind the bus as its tail lamps pull away, the aim drifting up off it to the city across the street.
		# (From the road, not the kerb: beside the bus the first second was its blank flank, and Owner and Klorky, still walking, would cross the title.)
		var u := Cutscene.ease_((t - t_board) / maxf(0.1, float(_K["act2a"]) - t_board))
		var tail_x := OpeningSets.BUS_STOP_X + 5.76
		_set_cam(Vector3(tail_x + 3.2, 0.62, 3.1).lerp(Vector3(tail_x + 2.4, 0.95, 3.3), u), Vector3(lerpf(tail_x - 1.4, -20.0, u), lerpf(1.5, 5.2, u), lerpf(3.3, 14.0, u)), 48.0)


# ==============================================================================
# ACT 2A: Moody Rainy Bus Window Ride
# ==============================================================================

func _eval_act2a(dt: float) -> void:
	var t0 := float(_K["act2a"])
	var dur := float(_K["act2b"]) - t0
	var u := Cutscene.seg(t, t0, t0 + dur)
	# Muffled rain hitting glass + brooding dark noir synth bed
	_audio.set_mix(0.42, 620.0, 0.25, 0.46, 0.0, 1.0, 0.05, dt)

	_actors.prog_mode = &"sit_bus"
	_actors.prog_seat_h = OpeningSets.BUS_SEAT
	_actors.prog_pos = Vector3(0.05, sin(t * 7.5) * 0.008, -0.32)
	_actors.prog_yaw = PI * 0.5
	_actors.prog_head_yaw = 0.55       # gazes quietly out the rain-streaked bus window (-Z)
	_actors.prog_head_pitch = 0.05
	_actors.prog_cig_on = false

	# Slow intimate 3/4 profile drift inside the bus looking across Prog toward the rain-streaked glass & neon towers
	var bump := Vector3(0.0, sin(t * 7.5) * 0.008 + cos(t * 13.0) * 0.004, 0.0)
	_set_cam(Vector3(0.86, 1.36, 0.68).lerp(Vector3(0.56, 1.32, 0.58), Cutscene.ease_(u)) + bump, Vector3(-0.02, 1.22, -0.45), lerpf(40.0, 35.0, u))


# ==============================================================================
# ACT 2B & 2C: Off Bus onto Rainy Street, Nameless Tenement & Dingy Lobby
# ==============================================================================

func _eval_act2bc(dt: float, in_lobby: bool) -> void:
	var t_b := float(_K["act2b"])
	var t_c := float(_K["act2c"])
	var t_3 := float(_K["act3"])

	if not in_lobby:
		var u := Cutscene.seg(t, t_b, t_c)
		# Noir cue fades down as rain & gritty tenement vibes take over
		_audio.set_mix(0.58, 9500.0, 0.28, lerpf(0.36, 0.08, u), 0.0, 1.0, 0.14, dt)
		# Bus pulling away behind Prog
		var away := 34.0 * Cutscene.ease_in(u)
		_sets.bus_a2.root.position = Vector3(OpeningSets.BUS_DOOR_Z - away, 0.0, OpeningSets.STREET_BUS_Z)
		_sets.bus_a2.roll(away)
		# Prog trudges from the pavement up the two wet steps (0.15, 0.35, the landing at 0.55) and shoves the wired-glass door in with his right hand
		# (2026-12-02: it swung out through him by itself, and he slid 4 m at a gait half as fast again as he was moving)
		var t_touch := float(_K["st_touch"])
		_walk_prog(ST_PATH, float(_K["st_walk"]), ST_V, PI, PI, 0.15)
		var z_p := _actors.prog_pos.z
		_actors.prog_pos.y = 0.15 + 0.2 * Cutscene.ease_(Cutscene.seg(-z_p, 1.70, 2.12)) + 0.2 * Cutscene.ease_(Cutscene.seg(-z_p, 2.55, 2.97))
		_stage_entry_push(z_p)
		var t_close := t_touch - 1.25
		if t < t_close:
			# Low wide sidewalk shot (unobstructed by departing bus on road) looking up at the nameless battered high-rise as Prog climbs the steps
			var eu := Cutscene.ease_(Cutscene.seg(t, t_b, t_close + 0.6))
			_set_cam(Vector3(-3.65, 1.32, 0.85).lerp(Vector3(-2.35, 1.48, -0.95), eu), Vector3(0.0, lerpf(3.4, 1.78, eu), -3.8), lerpf(50.0, 45.0, eu))
		else:
			# ... and from the landing's rail, over his right shoulder: the hand, the door, the lobby's light behind it
			var cu := Cutscene.ease_(Cutscene.seg(t, t_close, t_c))
			_set_cam(Vector3(1.50, 1.74, -2.05).lerp(Vector3(1.42, 1.72, -2.40), cu), Vector3(0.10, lerpf(1.76, 1.70, cu), -4.05), 53.0)
	else:
		# Inside dingy lobby: rain muffled, noir cue gone, only sickly tube hum + leaking pipe
		_audio.set_mix(0.14, 420.0, 0.0, 0.0, 0.0, 1.0, 0.24, dt)
		_actors.actor("lobby_clerk").update_at(t)
		_sets.entry_door_pivot.rotation.y = ENTRY_OPEN * (1.0 - Cutscene.ease_(Cutscene.seg(t, t_c + 0.9, t_c + 2.5)))      # (on its closer, once he is clear of it)

		# He walks to the call button and presses it, waits, and goes in when the doors have opened (2026-12-02: he stopped a metre short with his arms down,
		# the button lit by itself, and he crossed the lobby at 1.6 m/s on a 1.25 m/s gait)
		var t_press := float(_K["lb_press"])
		var t_in := float(_K["lb_in"])
		if t < t_in:
			_walk_prog(LB_PATH, float(_K["lb_walk"]), LB_V, PI, PI, OpeningSets.LOBBY_Y)
		else:
			_walk_prog(LB_IN, t_in, 0.9, PI, 0.0, OpeningSets.LOBBY_Y)
		# the finger: up as he takes the last step, onto the button, held there a moment, away
		var k := Cutscene.ease_(Cutscene.seg(t, t_press - 0.62, t_press - 0.10)) * (1.0 - Cutscene.ease_(Cutscene.seg(t, t_press + 0.30, t_press + 0.85)))
		var along := Vector3(0.22, -0.10, -1.0).normalized()
		var off := 0.014 * (Cutscene.seg(t, t_press - 0.10, t_press) - Cutscene.seg(t, t_press + 0.16, t_press + 0.30)) - 0.03 * (1.0 - Cutscene.seg(t, t_press - 0.45, t_press - 0.10))
		_actors.prog_reach[1].tip_on(k, OpeningSets.LOBBY_BTN + along * off, along)
		var wait_k := Cutscene.ease_(Cutscene.seg(t, t_press + 0.45, t_press + 0.95)) * (1.0 - Cutscene.ease_(Cutscene.seg(t, t_in - 0.1, t_in + 0.3)))
		_actors.prog_walk_look = Vector2(-0.30 * k, 0.18 * k - 0.16 * wait_k)      # he looks at the button, then up at the floor indicator
		_sets.lobby_btn_mat.emission_energy_multiplier = 2.6 if t >= t_press else 0.25
		_sets.lobby_btn_light.light_energy = 1.1 if t >= t_press else 0.06
		var d_open := Cutscene.ease_(Cutscene.seg(t, t_press + 0.8, t_press + 1.45))
		_sets.lobby_elev_door_l.position.x = lerpf(-0.42, -1.16, d_open)
		_sets.lobby_elev_door_r.position.x = lerpf(0.42, 1.16, d_open)

		var t_ins := t_press - 0.75
		var t_back := t_press + 0.62
		if t < t_ins:
			# Slow atmospheric lobby tracking shot showing leaking pipe left, binocular clerk right, elevator ahead
			var cu := Cutscene.ease_(Cutscene.seg(t, t_c, t_ins + 0.8))
			_set_cam(Vector3(-2.15, 1.48, -5.2).lerp(Vector3(-1.45, 1.44, -10.8), cu), Vector3(0.25, 1.38, lerpf(-9.2, -13.9, cu)), 46.0)
		elif t < t_back:
			# the button, over his right shoulder: his hand comes in and presses it
			var cu := Cutscene.ease_(Cutscene.seg(t, t_ins, t_back))
			_set_cam(Vector3(1.32, 1.96, -12.78).lerp(Vector3(1.28, 1.93, -12.88), cu), Vector3(1.02, 1.52, -13.83), 36.0)
		else:
			# ... and from behind him as the doors open and he goes in
			var cu := Cutscene.ease_(Cutscene.seg(t, t_back, t_3))
			_set_cam(Vector3(-1.15, 1.30, -9.70).lerp(Vector3(-1.0, 1.32, -10.15), cu), Vector3(0.10, 1.72, -13.9), 48.0)


# ==============================================================================
# ACT 3 & FLOOR 28: Escalating Dingy Elevator Montage -> Dead Silence
# ==============================================================================

func _eval_act3_and_f28(dt: float) -> void:
	var t_f28_sil := float(_K["f28_silence"])
	var t_f28_open := float(_K["f28_open"])

	# Determine active floor entry
	var cur_f := 28
	var doors_k := 0.0
	var is_open_phase := false
	var fl_u := 0.0
	var fl_idx := 8

	if t < t_f28_sil:
		for i in _floors.size():
			var fd: Dictionary = _floors[i]
			if t >= float(fd["t_travel"]) and t < float(fd["t_close"]):
				cur_f = int(fd["floor"])
				fl_idx = i
				if t >= float(fd["t_open"]):
					is_open_phase = true
					var op_len := float(fd["t_close"]) - float(fd["t_open"])
					fl_u = clampf((t - float(fd["t_open"])) / maxf(0.05, op_len), 0.0, 1.0)
					var open_anim := Cutscene.ease_(Cutscene.seg(t, float(fd["t_open"]), float(fd["t_open"]) + 0.24))
					var close_anim := 1.0 - Cutscene.ease_(Cutscene.seg(t, float(fd["t_close"]) - 0.22, float(fd["t_close"])))
					doors_k = minf(open_anim, close_anim)
				break
	else:
		cur_f = 28
		fl_idx = 8
		if t >= t_f28_open:
			is_open_phase = true
			fl_u = Cutscene.seg(t, t_f28_open, float(_K["act4_door"]))
			doors_k = Cutscene.ease_(Cutscene.seg(t, t_f28_open, t_f28_open + 0.52))

	if cur_f != _cur_floor:
		_cur_floor = cur_f
		_sets.set_hallway_floor(cur_f)
	# Switch elevator PostFx look for chaotic neon/strobe floors vs dingy fluorescent
	var want_look := &"elev_chaos" if (is_open_phase and cur_f >= 19 and cur_f <= 26) else &"elev"
	if want_look != _cur_look:
		_apply_named_look(want_look)

	# Slide elevator doors
	_sets.elev_door_l.position.x = lerpf(-0.42, -1.18, doors_k)
	_sets.elev_door_r.position.x = lerpf(0.42, 1.18, doors_k)

	# Audio: Tinny elevator muzak (pitch warps up from Floor 19 -> 26), ducks under hallway chaos, HARD CUTS TO DEAD SILENCE on Floor 28!
	if cur_f == 28:
		_audio.set_mix(0.0, 800.0, 0.0, 0.0, 0.0, 1.0, 0.16, dt)
	else:
		var warp := 1.0 + maxf(0.0, float(fl_idx - 3)) * 0.045
		var muz_g := 0.07 if is_open_phase else 0.34
		_audio.set_mix(0.0, 800.0, 0.0, 0.0, muz_g, warp, 0.18, dt)

	# ---- Prog: LOCKED DEAD-CENTER IN THE EXACT SAME SPOT THROUGHOUT ALL 8 FLOORS! ----
	if cur_f == 28 and is_open_phase and fl_u > 0.56:
		var step_u := Cutscene.seg(fl_u, 0.56, 1.0)
		_actors.prog_mode = &"walk"
		_actors.prog_pos = Vector3(0.0, 0.0, lerpf(-0.25, 2.35, step_u))
		_actors.prog_yaw = 0.0
		_actors.prog_walk_v = 1.25
		_actors.prog_exhale = 0.0
	else:
		_actors.prog_mode = &"stand_elev"
		_actors.prog_pos = Vector3(0.0, 0.0, -0.25)
		# his arms in against his sides from the first rider beside him (floor 3) until the car empties at 26; alone again, he lets them hang
		var fd_a: Dictionary = _floors[0]
		var fd_z: Dictionary = _floors[_floors.size() - 1]
		_actors.prog_tuck = Cutscene.ease_(Cutscene.seg(t, float(fd_a["t_open"]) + 1.3, float(fd_a["t_open"]) + 2.2)) \
				* (1.0 - Cutscene.ease_(Cutscene.seg(t, float(fd_z["t_close"]) + 0.2, float(fd_z["t_close"]) + 1.1)))
		# and his hands hanging in front of his thighs, elbows back, out of the way of whoever stands at his side (the mop is 1.2 m across). His arms are
		# short: any higher than this and the elbows have to go out, which is hands on hips and wider than before.
		for sd in 2:
			var hx := 0.25 if sd == 0 else -0.25
			var hand := _actors.prog_reach[sd]
			hand.palm_on(_actors.prog_tuck, Vector3(hx, 0.69, -0.10), Vector3(-hx * 0.5, 0.0, -1.0).normalized(), Vector3(-hx * 0.3, -1.0, 0.0).normalized())
			hand.elbow = Vector3(hx * 0.8, -0.3, -1.0)
		_actors.prog_yaw = 0.0
		_actors.prog_head_yaw = 0.0
		_actors.prog_head_pitch = 0.03
		_actors.prog_exhale = sin(Cutscene.seg(fl_u, 0.25, 0.56) * PI) if (cur_f == 28 and is_open_phase) else 0.0

	# ---- Stage Elevator Riders + Hallway Chaos Actors for Current Floor ----
	_stage_elevator_floor(cur_f, is_open_phase, fl_u)

	# ---- Locked-On Match-Cut Camera (Interior cramped muzak <-> Open-door Hallway Chaos!) ----
	var rattle_amp := 0.004 if cur_f == 28 else (0.006 + float(fl_idx) * 0.0035)
	var rattle := Vector3(sin(t * 31.0) * rattle_amp, cos(t * 39.0) * rattle_amp * 0.8, 0.0)
	if not is_open_phase:
		# Tight interior lock-on shot keeping Prog's full deadpan face & shoulders dead-center surrounded by weird companions
		var in_fov := 58.0 if cur_f == 28 else lerpf(60.0, 54.0, float(fl_idx) / 8.0)
		_set_cam(Vector3(0.0, 1.48, 1.00) + rattle, Vector3(0.0, 1.44, -0.25), in_fov)
	else:
		# Hallway match-cut keeping BOTH Prog dead-center AND the glowing red floor indicator 100% readable inside letterbox!
		var hall_fov := 47.0 if cur_f == 28 else lerpf(49.0, 44.5, float(fl_idx) / 7.0)
		var chaos_shake := rattle * (1.8 if (cur_f >= 19 and cur_f <= 26) else 0.7)
		_set_cam(Vector3(0.0, 1.44, 4.62) + chaos_shake, Vector3(0.0, 1.38, -0.25), hall_fov)


func _stage_elevator_floor(fl: int, open_phase: bool, u: float) -> void:
	_actors.hide_elevator_cast()
	var spd := 1.0 + (0.25 if fl >= 22 else 0.0)

	# ---- 1. Riders INSIDE the elevator around Prog (Prog is at x=0, z=-0.25) ----
	# A rider is in the car from the moment they walk in on their floor until they walk out on their last one, the closed-door rides between included.
	# Each has a spot of their own (_riders) and walks to and from it through the doorway, facing the way they go, on strides that match the ground covered
	# (2026-12-02: two of them stood in the same spot, most stood in Prog's arms, and all of them slid in a straight line through the door jambs).
	var op_len := _floor_open_len(fl)
	for r: Rider in _riders:
		var ra := _rider_at(r, fl, open_phase, u * op_len, op_len)
		if not ra.here:
			continue
		var a := _actors.actor(r.key)
		if a == null:
			continue
		a.set_visible(true)
		if r.key == "twohead":
			a.talk_amp = maxf(_audio.voice_level("f3_a"), _audio.voice_level("f3_b"))
		elif r.key == "hole_chest":
			a.talk_amp = _audio.voice_level("f26_a")
		elif r.key == "snakeneck":      # (the car's ceiling is lower than its head)
			a.gesture = &"duck"
			a.gesture_k = 1.0
		# a walk up to a brisk one, then the run clip, each on its own stride
		var run := ra.moving and a.anim != null and a.anim.has_animation(&"run") and ra.speed > a.stride_walk * 1.7
		a.walk_dist = ra.dist if ra.moving else -1.0
		a.place(Vector3(ra.pos.x, 0.0, ra.pos.y), ra.yaw, (&"run" if run else &"walk") if ra.moving else &"idle")
		a.update_at(t)
		if r.tuck > 0.0:
			_tuck_arms(a, r.tuck, 1.0 - clampf(ra.pos.distance_to(r.slot) / 0.8, 0.0, 1.0))

	# ---- 2. Chaotic HALLWAY Scenes Behind/In Front of the Opening Doors ----
	if not open_phase:
		return
	match fl:
		3:
			var cone := _actors.actor("cone")
			cone.set_visible(true)
			cone.place(Vector3(-2.05, 0.0, 1.85), PI, &"idle")
			cone.update_at(t)
			var gran := _actors.actor("veg_granny")
			gran.set_visible(true)
			gran.place(Vector3(1.85, 0.0, 2.05), PI * 0.35, &"idle")
			gran.update_at(t)
		7:
			var biker := _actors.actor("fish_biker")
			biker.set_visible(true)
			biker.talk_amp = _audio.voice_level("f7_a")
			biker.place(Vector3(-1.15 + sin(u * PI) * 0.45, 0.0, 2.25), PI * 0.48, &"walk" if u < 0.35 else &"idle")
			biker.update_at(t)
			var brain := _actors.actor("brainjar")
			brain.set_visible(true)
			brain.talk_amp = _audio.voice_level("f7_b")
			var tilt := -0.42 * Cutscene.ease_(Cutscene.seg(u, 0.18, 0.45))
			# (he sets off from further out, 1.25 / 2.55, it was 0.85 / 2.3: the slime gets on along the wall in front of him)
			brain.place(Vector3(lerpf(1.25, 1.35, u), 0.0, lerpf(2.55, 1.65, u)), -PI * 0.55, &"idle", 0.0, tilt)
			brain.update_at(t)
		11:
			var spid := _actors.actor("lilac_spider")
			spid.set_visible(true)
			# (the tug of war is 0.2 m further from the lift's wall than it was, z = 2.55: the riders pass behind it)
			spid.place(Vector3(-1.35 - sin(t * 9.0) * 0.14, 0.0, 2.55), PI * 0.5, &"run")
			spid.update_at(t, 1.2)
			var maid := _actors.actor("manta_maid")
			maid.set_visible(true)
			maid.talk_amp = _audio.voice_level("f11_a")
			maid.place(Vector3(1.25 - sin(t * 9.0) * 0.14, 0.0, 2.55), -PI * 0.5, &"run")
			maid.update_at(t, 1.2)
			var grin := _actors.actor("grinbuddy")
			grin.set_visible(true)
			grin.talk_amp = _audio.voice_level("f11_b")
			grin.place(Vector3(-sin(t * 9.0) * 0.14, 0.98, 2.55), 0.0, &"idle", 0.0, PI * 0.5 + sin(t * 14.0) * 0.18)
			grin.root.scale = Vector3(1.0, 1.45, 1.0)
			grin.update_at(t)
			var cr := _actors.actor("cratebot")
			cr.set_visible(true)
			# (it crosses between the one getting off and the two getting on, in the riders' own strip: it used to take the whole floor over it)
			cr.place(Vector3(lerpf(3.2, -3.4, Cutscene.seg(u, 0.10, 0.50)), 0.0, 1.65), -PI * 0.5, &"run")
			cr.update_at(t, 1.5)
		15:
			# Frame Gray mobsters on left & right of centerline so Prog dead-center stays clearly visible!
			var dx := lerpf(-2.4, -0.95, Cutscene.ease_(minf(1.0, u * 1.4)))
			var ga := _actors.actor("gray_a")
			var gb := _actors.actor("gray_b")
			var gp := _actors.actor("green_punk")
			if ga != null:
				ga.set_visible(true)
				ga.talk_amp = _audio.voice_level("f15_b")
				var nod := PI * 0.5 if u < 0.52 else lerpf(PI * 0.5, PI, Cutscene.seg(u, 0.52, 0.72))
				ga.place(Vector3(1.25 + sin(u * PI) * 0.25, 0.0, 2.70), nod, &"walk" if u < 0.52 else &"idle")      # (z was 2.35: the giant gets on behind him)
				ga.update_at(t)
			if gb != null:
				gb.set_visible(true)
				gb.place(Vector3(dx - 0.15, 0.0, 2.55), PI * 0.5, &"walk")
				gb.update_at(t)
			if gp != null:
				gp.set_visible(true)
				gp.talk_amp = _audio.voice_level("f15_a")
				gp.place(Vector3(dx - 0.95, 0.32, 2.35), PI * 0.5, &"idle", PI * 0.48, sin(t * 22.0) * 0.25)
				gp.update_at(t)
		19:
			# Frame purple/green cult mayhem cleanly to left & right of Prog dead-center!
			var ch := _actors.actor("conehat")
			ch.set_visible(true)
			ch.place(Vector3(-1.35, 0.0, 2.55), PI * 0.35, &"idle")
			ch.update_at(t)
			var jd := _actors.actor("jelly_drill")
			jd.set_visible(true)
			jd.root.scale = Vector3.ONE * 0.68
			jd.place(Vector3(1.18, 0.36 + sin(t * 14.0) * 0.14, 2.80), t * 4.5, &"run")      # (z was 2.45: the naga and the mop get on behind it)
			jd.update_at(t, 1.6)
			var ht := _actors.actor("heart_tech")
			ht.set_visible(true)
			ht.talk_amp = _audio.voice_level("f19_a")
			ht.place(Vector3(-1.85 + sin(t * 11.0) * 0.25, absf(sin(t * 12.0)) * 0.36, 2.45), PI * 0.42, &"run")      # (z was 2.15: two riders leave behind him)
			ht.update_at(t, 1.5)
		22:
			var al := _actors.actor("arch_legs")
			al.set_visible(true)
			al.place(Vector3(lerpf(-2.6, 3.4, u), 0.0, 2.15), PI * 0.5, &"run")
			al.update_at(t, 1.8)
			var mech := _actors.actor("mechanic")
			mech.set_visible(true)
			mech.talk_amp = _audio.voice_level("f22_a")
			mech.place(Vector3(lerpf(-4.2, 1.6, u), 0.0, 2.35), PI * 0.5, &"run")
			mech.update_at(t, 1.7)
			var crw := _actors.actor("crawler")
			if crw != null:
				crw.set_visible(true)
				crw.place(Vector3(lerpf(2.8, -3.2, u), 0.0, 1.75), -PI * 0.5, &"run")
				crw.update_at(t, 1.9)
			var bc := _actors.actor("bean_clock")
			bc.set_visible(true)
			bc.place(Vector3(-1.45, 0.0, 2.85), 0.0, &"run")
			bc.update_at(t, 1.5)
		25:
			var hd := _actors.actor("hotdog")
			hd.set_visible(true)
			hd.talk_amp = _audio.voice_level("f25_a")
			hd.place(Vector3(-0.95 + sin(t * 24.0) * 0.14, 0.0, 2.65), PI * 0.42, &"run")      # (the fight is 0.3 m further out: the mop leaves behind it)
			hd.update_at(t, spd * 1.4)
			var tv := _actors.actor("tvbot")
			tv.set_visible(true)
			tv.place(Vector3(-0.35 + cos(t * 24.0) * 0.14, 0.0, 2.70), -PI * 0.42, &"run", 0.0, sin(t * 28.0) * 0.22)
			tv.update_at(t, spd * 1.5)
			var uf := _actors.actor("ufo")
			uf.set_visible(true)
			uf.place(Vector3(1.15 + sin(t * 16.0) * 0.4, 1.25 + cos(t * 19.0) * 0.18, 2.5), -0.4, &"run", 0.0, 0.48)
			uf.update_at(t, 1.6)
			var bl := _actors.actor("blob")
			bl.set_visible(true)
			bl.place(Vector3(lerpf(2.4, -2.6, u), 0.0, 1.75), -PI * 0.5, &"run")
			bl.update_at(t, 1.8)
		26, 28:
			pass


# ==============================================================================
# ACT 4: Real Apartment Entry & Bed Collapse -> Seamless AptWakeup Handoff
# ==============================================================================

func _eval_act4_apartment(dt: float) -> void:
	# OpeningAudio completely silent here; ApartmentLevel's real AptAudio (rain, TV static, tap drip) takes over!
	_audio.set_mix(0.0, 800.0, 0.0, 0.0, 0.0, 1.0, 0.0, dt)
	var t0 := float(_K["act4_apt"])
	var t_bed := float(_K["act4_bed"])
	var t_end := float(_K["end"])

	if t < t_bed:
		# He comes in through the door he pushed open in the corridor (_eval_act4_door: the same walk, the same door), crosses the kitchen, and the cut to the
		# bedroom's camera skips the rest of the way (2026-12-02: the door opened by itself with him already inside, and he covered 9 m in 5.6 s on a 1.18 m/s gait)
		_stage_apt_door()
		var t_cam2 := float(_K["apt_bedcam"])
		if t < t_cam2:
			_walk_prog(APT_IN, float(_K["apt_push"]) + 0.12, LB_V, PI, PI, APT_Y)
			var cu := Cutscene.ease_(Cutscene.seg(t, t0, t_cam2))
			_set_cam(Vector3(0.68, 1.54, 0.65).lerp(Vector3(0.55, 1.50, 0.85), cu), Vector3(_actors.prog_pos.x, 1.18, _actors.prog_pos.z), 50.0)
		else:
			_walk_prog(APT_BED, float(_K["bd_walk"]), LB_V, PI, PI, APT_Y)
			var cu := Cutscene.ease_(Cutscene.seg(t, t_cam2, t_bed))
			_set_cam(Vector3(2.15, 1.68, -3.95).lerp(Vector3(3.35, 1.50, -4.12), cu), Vector3(_actors.prog_pos.x, 1.16, _actors.prog_pos.z), 52.0)
	else:
		# Prog collapses heavily onto his real bed into AptWakeup.LIE pose!
		var u := Cutscene.seg(t, t_bed, t_end)
		if _front_door != null:
			_front_door.rotation.y = 0.0
		var flop := Cutscene.ease_out(Cutscene.seg(u, 0.0, 0.24))
		_actors.prog_mode = &"lie_bed"
		_actors.prog_pos = Vector3(lerpf(3.65, 2.6, flop), lerpf(0.92, 0.75, flop), lerpf(-2.12, -2.12, flop))
		_actors.prog_yaw = PI * 0.5
		_actors.prog_pitch = lerpf(-0.15, -PI * 0.5 + 0.05, flop)
		# Pull slowly back across the dim rainy bedroom (matching AptWakeup's mood & camera language)
		var cu := Cutscene.ease_(u)
		_set_cam(Vector3(3.65, 1.44, -4.02).lerp(Vector3(3.05, 1.88, -4.35), cu), Vector3(2.52, 0.72, -2.12), 50.0)


## Floor 28's corridor, outside his own door: the last steps to it, his hand to the knob, the door pushed in. The cut inside comes as he goes through.
func _eval_act4_door(dt: float) -> void:
	_audio.set_mix(0.0, 800.0, 0.0, 0.0, 0.0, 1.0, 0.10, dt)
	var t0 := float(_K["act4_door"])
	var t_push := float(_K["apt_push"])
	if t < t_push + 0.12:
		_walk_prog(HALL_PATH, float(_K["hl_walk"]), ST_V, _path_yaw(HALL_PATH), PI, APT_Y)
	else:
		_walk_prog(APT_IN, t_push + 0.12, LB_V, PI, PI, APT_Y)
	_stage_apt_door()
	var cu := Cutscene.ease_(Cutscene.seg(t, t0, float(_K["act4_apt"])))
	_set_cam(Vector3(1.55, 1.42, 6.62).lerp(Vector3(1.38, 1.40, 6.50), cu), Vector3(-0.85, 1.12, 4.80), 46.0)


## His own front door (the level's): the knob turned, the door pushed in, let go as he walks through it, and shut behind him by its closer.
func _stage_apt_door() -> void:
	if _front_door == null:
		return
	var t_grip := float(_K["apt_grip"])
	var t_push := float(_K["apt_push"])
	var t_in := float(_K["act4_apt"])
	_front_door.rotation.y = APT_OPEN * Cutscene.ease_(Cutscene.seg(t, t_push, t_push + 1.15)) * (1.0 - Cutscene.ease_(Cutscene.seg(t, t_in + 1.0, t_in + 2.1)))
	# the knob on the corridor's side, wherever the door has swung it (the leaf is 0.98 wide from its hinge; AptWakeup's "knob" is the same one from inside)
	var out := _front_door.global_basis.z.normalized()
	var knob := _front_door.to_global(Vector3(0.84, 1.0, 0.085))
	var k := Cutscene.ease_(Cutscene.seg(t, t_grip - 0.5, t_grip)) * (1.0 - Cutscene.ease_(Cutscene.seg(t, t_push + 0.36, t_push + 0.78)))
	var turn := 0.55 * Cutscene.ease_(Cutscene.seg(t, t_grip + 0.06, t_grip + 0.30)) * (1.0 - Cutscene.ease_(Cutscene.seg(t, t_push + 0.15, t_push + 0.5)))
	_actors.prog_reach[1].grip_on(k, knob, -out, Vector3(-0.45, 0.9, 0.0).rotated(out, -turn))
	_actors.prog_walk_look = Vector2(-0.10 * k, 0.22 * k)


## The street door, by where he is: his right palm goes to it, it swings in ahead of the shove, and he lets it go as it leaves his reach.
func _stage_entry_push(z_p: float) -> void:
	var push := ST_TOUCH_Z - z_p      # how far he has walked past the touch
	var th := ENTRY_OPEN * Cutscene.ease_(Cutscene.seg(push, 0.0, 0.92))
	_sets.entry_door_pivot.rotation.y = th
	var out := Vector3(sin(th), 0.0, cos(th))      # the door's street face
	var on := OpeningSets.ENTRY_HINGE + Vector3(cos(th), 0.0, -sin(th)) * 1.26 + Vector3(0.0, 1.24, 0.0) + out * 0.04
	var k := Cutscene.ease_(Cutscene.seg(push, -0.62, -0.06)) * (1.0 - Cutscene.ease_(Cutscene.seg(push, 0.26, 0.62)))
	_actors.prog_reach[1].palm_on(k, on, -out, Vector3(-0.22, 1.0, 0.0))
	_actors.prog_walk_look = Vector2(0.0, 0.10 * k)


## Prog walking a path at a real speed: where he is, which way he faces, and a gait at the speed he is really doing, through the start and the stop, so his
## feet do not slide. y is the ground's height. Past the end he stands (the animator's own idle).
## how long floor `fl`'s doors stand open
func _floor_open_len(fl: int) -> float:
	for fd: Dictionary in _floors:
		if int(fd["floor"]) == fl:
			return maxf(0.2, float(fd["t_close"]) - float(fd["t_open"]))
	return 1.0


## Where a rider is `tm` seconds into floor `fl`'s open doors (open_phase), or on the ride up to it.
func _rider_at(r: Rider, fl: int, open_phase: bool, tm: float, op_len: float) -> RiderAt:
	var ra := RiderAt.new()
	if fl < r.f_on or fl > r.f_off or (fl == r.f_on and not open_phase):
		return ra
	ra.here = true
	ra.pos = r.slot
	ra.yaw = r.yaw
	if not open_phase or (fl != r.f_on and fl != r.f_off):
		return ra
	var boarding := fl == r.f_on
	var win := r.u_on if boarding else r.u_off
	var pts := r.path_in() if boarding else r.path_out()
	var total := _path_len(pts)
	ra.speed = total / maxf(0.3, (win.y - win.x) * op_len)
	# waiting, they face the lift; leaving, they end up facing the way they went
	var end_d: Vector2 = (pts[-1] as Vector2) - (pts[-2] as Vector2)
	var m := _move_actor(pts, tm, win.x * op_len, ra.speed, PI if boarding else r.yaw, r.yaw if boarding else atan2(end_d.x, end_d.y))
	ra.pos = Vector2(float(m["x"]), float(m["z"]))
	ra.yaw = float(m["yaw"])
	ra.moving = bool(m["moving"])
	ra.dist = float(m["dist"])
	if not boarding and ra.dist >= total - 0.005:
		ra.here = false      # (out of the frame by then)
	return ra


## A rider's hands held in toward their middle (the skeleton's own space: +X their left, +Z forward), `k` of the way: in a full lift arms hang inside the
## shoulders, not through a neighbour or the wall.
static func _tuck_arms(a: OpeningActors.CastActor, half: float, k: float) -> void:
	if k <= 0.01 or a.skel == null:
		return
	for sd in 2:
		var iu := a.arm_u_l if sd == 0 else a.arm_u_r
		var il := a.arm_f_l if sd == 0 else a.arm_f_r
		var ie := a.hand_l if sd == 0 else a.hand_r
		if iu < 0 or il < 0 or ie < 0:
			continue
		var hp := a.skel.get_bone_global_pose(ie).origin
		var sx := 1.0 if sd == 0 else -1.0
		var tgt := Vector3(sx * minf(hp.x * sx, half), hp.y + 0.04, maxf(hp.z, 0.10))
		a._solve_arm(iu, il, ie, hp.lerp(tgt, k), Vector3(sx * 0.10, -0.20, -0.60))      # (elbows back, not out)


func _walk_prog(pts: Array, t0: float, speed: float, start_yaw: float, end_yaw: float, y: float) -> void:
	var m := _move_actor(pts, t, t0, speed, start_yaw, end_yaw)
	var was := _move_actor(pts, t - 0.03, t0, speed, start_yaw, end_yaw)
	_actors.prog_mode = &"walk"
	_actors.prog_pos = Vector3(float(m["x"]), y, float(m["z"]))
	_actors.prog_yaw = float(m["yaw"])
	_actors.prog_walk_v = (float(m["dist"]) - float(was["dist"])) / 0.03


static func _path_len(pts: Array) -> float:
	var total := 0.0
	for i in range(1, pts.size()):
		total += (pts[i] as Vector2).distance_to(pts[i - 1] as Vector2)
	return total


## the way a path sets off
static func _path_yaw(pts: Array) -> float:
	var d: Vector2 = (pts[1] as Vector2) - (pts[0] as Vector2)
	return atan2(d.x, d.y)


## When _move_actor's walker is `dist` along its path: the same turn and ramps, read the other way round.
static func _move_time(pts: Array, t0: float, speed: float, start_yaw: float, dist: float) -> float:
	var total := _path_len(pts)
	var td_in := clampf(absf(_wrap_angle(_path_yaw(pts) - start_yaw)) / 4.2, 0.0, 0.45)
	var tw := maxf(0.1, total / maxf(speed, 0.1))
	var r := minf(0.24, tw * 0.30)
	var vm := total / maxf(tw - r, 0.05)
	dist = clampf(dist, 0.0, total)
	var wt := 0.0
	if dist < 0.5 * vm * r:
		wt = sqrt(2.0 * dist * r / vm)
	elif dist < total - 0.5 * vm * r:
		wt = dist / vm + r * 0.5
	else:
		wt = tw - sqrt(2.0 * (total - dist) * r / vm)
	return t0 + td_in + wt


static func _wrap_angle(a: float) -> float:
	return atan2(sin(a), cos(a))


static func _lerp_angle(a: float, b: float, u: float) -> float:
	return a + _wrap_angle(b - a) * clampf(u, 0.0, 1.0)


## Distance-synced character locomotion: pivots toward the path, walks along it at exact physical `speed` with smooth acceleration (returning exact cumulative distance `dist` for planted stride phase), then pivots cleanly onto `end_yaw`.
static func _move_actor(pts: Array, tm: float, t0: float, speed: float, start_yaw: float, end_yaw: float) -> Dictionary:
	var p0: Vector2 = pts[0]
	var p1: Vector2 = pts[1] if pts.size() > 1 else p0
	var p_last: Vector2 = pts[-1]
	var p_prev: Vector2 = pts[-2] if pts.size() > 1 else p0
	var total := 0.0
	for i in range(1, pts.size()):
		total += (pts[i] as Vector2).distance_to(pts[i - 1] as Vector2)
	var dir_start := atan2(p1.x - p0.x, p1.y - p0.y) if p1.distance_to(p0) > 1e-4 else start_yaw
	var dir_end := atan2(p_last.x - p_prev.x, p_last.y - p_prev.y) if p_last.distance_to(p_prev) > 1e-4 else end_yaw
	var td_in := clampf(absf(_wrap_angle(dir_start - start_yaw)) / 4.2, 0.0, 0.45)
	var tw := maxf(0.1, total / maxf(speed, 0.1))
	var td_out := clampf(absf(_wrap_angle(end_yaw - dir_end)) / 4.2, 0.0, 0.48)
	var el := tm - t0
	if el <= 0.0:
		return {"x": p0.x, "z": p0.y, "yaw": start_yaw, "moving": false, "dist": 0.0}
	if el < td_in:
		return {"x": p0.x, "z": p0.y, "yaw": _lerp_angle(start_yaw, dir_start, Cutscene.ease_(el / td_in)), "moving": false, "dist": 0.0}
	var wt := el - td_in
	if wt < tw:
		# Smooth trapezoidal speed ramp so characters never jerk-start or skid-stop
		var r := minf(0.24, tw * 0.30)
		var vm := total / maxf(tw - r, 0.05)
		var along := 0.0
		if wt < r:
			along = 0.5 * vm * wt * wt / maxf(r, 1e-4)
		elif wt < tw - r:
			along = vm * (wt - r * 0.5)
		else:
			var rem_t := tw - wt
			along = total - 0.5 * vm * rem_t * rem_t / maxf(r, 1e-4)
		var u := clampf(along / maxf(total, 1e-4), 0.0, 1.0)
		var u_next := clampf((along + 0.35) / maxf(total, 1e-4), 0.0, 1.0)
		var vpts: Array[Vector2] = []
		for q: Variant in pts:
			vpts.append(q as Vector2)
		var pos := _sample_path(vpts, u)
		var nxt := _sample_path(vpts, u_next)
		var yaw := atan2(nxt.x - pos.x, nxt.y - pos.y) if nxt.distance_to(pos) > 0.02 else dir_end
		return {"x": pos.x, "z": pos.y, "yaw": yaw, "moving": true, "dist": along}
	var ot := wt - tw
	var out_yaw := _lerp_angle(dir_end, end_yaw, Cutscene.ease_(ot / td_out)) if td_out > 0.01 else end_yaw
	return {"x": p_last.x, "z": p_last.y, "yaw": out_yaw, "moving": false, "dist": total}


static func _sample_path(pts: Array[Vector2], u: float) -> Vector2:
	u = clampf(u, 0.0, 1.0)
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i].distance_to(pts[i - 1])
	var rem := u * total
	for i in range(1, pts.size()):
		var d := pts[i].distance_to(pts[i - 1])
		if rem <= d or i == pts.size() - 1:
			return pts[i - 1].lerp(pts[i], clampf(rem / maxf(d, 1e-4), 0.0, 1.0))
		rem -= d
	return pts[-1]


# ==============================================================================
# Lighting, Look Grades, Subtitles, Overlays & Clean Restoration
# ==============================================================================

func _set_cam(pos: Vector3, look: Vector3, fov: float) -> void:
	camera.pos = pos
	camera.look = look
	camera.fov = fov


func _set_stage(stage: StringName, look_key: StringName) -> void:
	if _cur_stage != stage:
		_cur_stage = stage
		_sets.set_stage(stage)
		_apply_stage_env(stage)
	if _cur_look != look_key:
		_apply_named_look(look_key)


func _apply_stage_env(stage: StringName) -> void:
	var v := Game.view
	if v == null:
		return
	match stage:
		&"station":
			v.set_clip(0.1, 320.0)
			v.set_tone_mapping(View.TONE_ACES, 1.38)
			v.set_background(Color.hex(0x06050dff))
			v.set_fog_exp2(Color.hex(0x0c0818ff), 0.014)
			v.set_hemi(Color.hex(0x283862ff), Color.hex(0x0e0a16ff), 0.85)
			v.set_sun(Color.hex(0x4a6aa8ff), 0.55)
			v.sun.shadow_enabled = false
		&"bus_ride":
			v.set_clip(0.08, 120.0)
			v.set_tone_mapping(View.TONE_ACES, 1.25)
			v.set_background(Color.hex(0x05050bff))
			v.set_fog_exp2(Color.hex(0x0a0814ff), 0.022)
			v.set_hemi(Color.hex(0x1f3050ff), Color.hex(0x0b0c12ff), 0.55)
			v.set_sun(Color.hex(0x3a5488ff), 0.22)
			v.sun.shadow_enabled = false
		&"street_lobby":
			v.set_clip(0.08, 160.0)
			v.set_tone_mapping(View.TONE_ACES, 1.22)
			v.set_background(Color.hex(0x07060eff))
			v.set_fog_exp2(Color.hex(0x0d0b16ff), 0.018)
			v.set_hemi(Color.hex(0x2a3448ff), Color.hex(0x121010ff), 0.65)
			v.set_sun(Color.hex(0x4c628eff), 0.35)
			v.sun.shadow_enabled = false
		&"elevator":
			v.set_clip(0.08, 45.0)
			v.set_tone_mapping(View.TONE_ACES, 1.18)
			v.set_background(Color.hex(0x080808ff))
			v.set_fog_exp2(Color.hex(0x0e0d0bff), 0.028)
			v.set_hemi(Color.hex(0x34382cff), Color.hex(0x141210ff), 0.52)
			v.set_sun(Color.hex(0x404438ff), 0.12)
			v.sun.shadow_enabled = false
		_:
			_level._apply_render_state()


func _apply_named_look(key: StringName) -> void:
	_cur_look = key
	if Game.view == null:
		return
	match key:
		&"station":
			Game.view.apply_look(LOOK_STATION)
		&"ride":
			Game.view.apply_look(LOOK_RIDE)
		&"lobby":
			Game.view.apply_look(LOOK_LOBBY)
		&"elev":
			Game.view.apply_look(LOOK_ELEV)
		&"elev_chaos":
			Game.view.apply_look(LOOK_ELEV_CHAOS)
		_:
			Game.view.apply_look(Looks.get_look("apartment"))


func _set_apt_hidden(hide_it: bool) -> void:
	if _apt_hidden == hide_it:
		return
	_apt_hidden = hide_it
	if _level.scene_root != null:
		_level.scene_root.visible = not hide_it
	for l: Light3D in _level.lights:
		if is_instance_valid(l):
			l.visible = not hide_it
	if Game.player != null:
		Game.player.mode = &"cine" if hide_it else &"normal"


## The line being spoken, as a plain subtitle: the whole line at once, no box and no speaker's name (user, 2026-12-02; it
## used to be typed out letter by letter in the CRT dialogue box, which hid the bottom third of every shot). When two
## people talk over each other, the one who started last has the subtitle.
func _update_subtitles() -> void:
	var cur: Dictionary = {}
	for s: Dictionary in _subs:
		if t >= float(s["t0"]) and t <= float(s["t1"]) and (cur.is_empty() or float(s["t0"]) >= float(cur["t0"])):
			cur = s
	var key := String(cur.get("id", ""))
	if key == _last_sub_key:
		return
	_last_sub_key = key
	Game.ui.dialog.subtitle(String(cur["text"]) if not cur.is_empty() else "")


func _build_ui() -> void:
	_cleanup_ui()
	var dlg_idx := Game.ui.dialog.get_index()
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	Game.ui.add_child(_fade)
	Game.ui.move_child(_fade, dlg_idx)

	# Crisp PROG Cold-Open Title Card (placed under letterbox bars)
	_title_box = Control.new()
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_box.modulate.a = 0.0
	Game.ui.add_child(_title_box)
	Game.ui.move_child(_title_box, dlg_idx)
	_title_lbl = CrtTheme.label("PROG", &"raj700", 128, Color("e8f2ee"), 34)
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_lbl.offset_top = -24.0
	_title_box.add_child(_title_lbl)
	_title_sub = CrtTheme.label("FOINT CITY", &"raj600", 18, Color("7be3a8"), 14)
	_title_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_sub.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_sub.offset_top = 86.0
	_title_box.add_child(_title_sub)

	_hint = CrtTheme.label("X  SKIP", &"vt323", 20, Color("#5dff8f"), 4)
	_hint.modulate.a = 0.0
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	Game.ui.add_child(_hint)
	# In the lower letterbox bar, to the right of where the subtitles sit, so it is over none of the picture.
	_hint.position = Vector2(_hint.position.x - 26.0, _hint.position.y - Game.ui.size.y * 0.0625 + 10.0)


func _update_overlays() -> void:
	# Smooth fade curves: open from black -> act transitions -> end fade into AptWakeup
	var f := 0.0
	f = maxf(f, 1.0 - Cutscene.ease_(Cutscene.seg(t, 0.0, 1.4)))
	# Clean brief black dip from Title Card into Act 2A, Act 2A -> 2B, Act 2C -> Act 3, Floor 28 -> Act 4
	for dip: float in [float(_K["act2a"]), float(_K["act2b"]), float(_K["act3"]), float(_K["act4_door"])]:
		var d := absf(t - dip)
		if d < 0.35:
			f = maxf(f, 1.0 - d / 0.35)
	f = maxf(f, Cutscene.ease_(Cutscene.seg(t, float(_K["fade_out"]), float(_K["end"]) - 0.55)))
	if _skip_at >= 0.0:
		f = maxf(f, clampf((t - _skip_at) / 0.42, 0.0, 1.0))
	if _fade != null:
		_fade.color.a = clampf(f, 0.0, 1.0)

	# PROG Title Card over departing bus taillights
	var tin := float(_K["title_in"])
	var tout := float(_K["act2a"]) - 0.35
	var ta := Cutscene.ease_(Cutscene.seg(t, tin, tin + 0.55)) * (1.0 - Cutscene.ease_(Cutscene.seg(t, tout - 0.65, tout)))
	if _title_box != null:
		_title_box.modulate.a = ta
		var sc := lerpf(0.96, 1.04, Cutscene.seg(t, tin, tout))
		_title_lbl.scale = Vector2(sc, sc)
		_title_lbl.pivot_offset = _title_lbl.size * 0.5

	if _hint != null:
		var show_h := t > 2.2 and ta < 0.2
		_hint.modulate.a = move_toward(_hint.modulate.a, 0.5 if show_h else 0.0, 0.04)


func _cleanup_ui() -> void:
	for n: Control in [_fade, _title_box, _hint]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_fade = null
	_title_box = null
	_title_lbl = null
	_title_sub = null
	_hint = null


func _restore_apartment(for_wakeup: bool) -> void:
	if _actors != null:
		_actors.detach_prog()
	if _audio != null:
		_audio.stop_all()
	if _sets != null:
		_sets.set_stage(&"none")
	_set_apt_hidden(false)
	_level._apply_render_state()
	if Game.view != null:
		Game.view.apply_look(Looks.get_look("apartment"))
	if _front_door != null:
		_front_door.rotation.y = 0.0
	if _level.get(&"props") != null and not for_wakeup:
		_level.props.set_tv(_prev_tv)
	var P := Game.player
	if P != null:
		P.mode = &"normal"
		P.crouch_hide = false
		if not for_wakeup:
			P.armed = _prev_armed
			P.weapon_idx = _prev_idx
			P.x = ApartmentLevel.SPAWN["x"]
			P.y = ApartmentLevel.SPAWN["y"]
			P.z = ApartmentLevel.SPAWN["z"]
			P.vx = 0.0
			P.vz = 0.0
			Game.rig.snap_to(P)


func _finish_and_handoff() -> void:
	if _finishing:
		return
	_finishing = true
	on = false
	Game.ui.dialog.subtitle("")
	_cleanup_ui()
	_restore_apartment(_chain_wakeup)
	if _chain_wakeup and _level.get(&"wakeup") != null:
		# Seamless Part 1 -> Part 2 (AptWakeup takes over immediately on black!)
		_level.wakeup.play()
	else:
		Game.ui.dialog.set_bars(false)
		if Game.started:
			Game.hud.set_suppressed(false)
		Inp.guard_arm()
