class_name FwhSound
extends RefCounted
## FOINT WAREHOUSE (slice): what it sounds like. Three loops whose loudness follows where you are (the plant's hum, the nearest running belt, the sorter), the alarm's music, the cannons, and the people on
## the radio and behind the glass (recorded lines with subtitles, one at a time, never over each other).

const DIR := "res://assets/sfx/fwh/"
const RADIO := &"FwhRadio"          # the handler's voice comes through a band-pass; the level takes the bus away again when it goes
const LINES := {
	# who, text
	"h_job": ["HANDLER", "The batch is in a vault, forty-eight metres under this roof. That panel by the door gets you in."],
	"p_out": ["PROG", "And out?"],
	"h_out": ["HANDLER", "Through every department FOINT has. They're very proud of them."],
	"h_alarm": ["HANDLER", "There's the alarm. Security comes up from below. So that's where you're going."],
	"h_door": ["HANDLER", "They opened it for you. Go in."],
	"h_line": ["HANDLER", "Parcel Line. There's no floor, only belts. Keep moving."],
	"p_who": ["PROG", "Who builds a place like this?"],
	"h_share": ["HANDLER", "Shareholders."],
	"h_end": ["HANDLER", "Sorting. That's as far as today's schedule goes."],
	"h_sort": ["HANDLER", "Sorting. This is where they decide who matters."],
	"h_crawl": ["HANDLER", "Maintenance spiders. They bite at the ankle. Aim for the floor."],
	"h_sdoor": ["HANDLER", "Same courtesy as upstairs. Use it."],
	"h_mach": ["HANDLER", "Machine Hall. It doesn't stop for staff. It won't stop for you."],
	"h_freight": ["HANDLER", "Freight. Everything FOINT owns came through here once. Including the security."],
	"h_heavy": ["HANDLER", "That's a heavy. It paints you before it fires. Be elsewhere."],
	"h_car": ["HANDLER", "Something's coming up the shaft. Good. It saves us calling it."],
	"h_ride": ["HANDLER", "Thirty-six metres. It stops at every floor. Company policy."],
	"h_b1": ["HANDLER", "Returns."],
	"h_b2": ["HANDLER", "Complaints."],
	"h_b3": ["HANDLER", "Human Resources."],
	"h_scrap": ["HANDLER", "Bottom."],
	"h_end2": ["HANDLER", "Scrap's through there. Not today."],
	"h_crane": ["HANDLER", "Scrap Cranes. Everything they ever dropped is down there. Don't join it."],
	"h_recl": ["HANDLER", "Reclamation. They take things apart here. You're a thing."],
	"h_ram": ["HANDLER", "That one doesn't shoot. It runs. Let it, and step aside."],
	"h_vault": ["HANDLER", "Containment. That's the vault. Quietly, if you know how."],
	"h_vault2": ["HANDLER", "So, no."],
	"h_vopen": ["HANDLER", "It's open. Batch seven. Nothing else."],
	"p_got": ["PROG", "Got it."],
	"h_dont": ["HANDLER", "Good. Don't open it."],
	"h_vdoor": ["HANDLER", "Outbound, north-west. You know how this goes by now."],
	"h_outb": ["HANDLER", "Outbound. Straight up. Forty metres, and company policy is below you."],
	"h_comp": ["HANDLER", "That's the Slag Compactor. It's slower than you. Don't test that."],
	"h_yard": ["HANDLER", "The van's behind the gate. The export loader is in front of it."],
	"p_loader": ["PROG", "That's not a loader."],
	"h_invoice": ["HANDLER", "It's on the invoice as a loader. Shoot the eye when it opens."],
	"h_down": ["HANDLER", "Van. Now."],
	"r_back": ["INSPECTOR", "Is it faulty, or are you?"],
	"r_bin": ["INSPECTOR", "Bin."],
	"r_receipt": ["INSPECTOR", "No receipt."],
	"r_you": ["INSPECTOR", "We can take it back. We can't take you back."],
	"r_dent": ["INSPECTOR", "That was resellable."],
	"u_form": ["CUSTODIAN", "Nobody has signed for it. Nobody ever signs for it."],
	"u_seven": ["CUSTODIAN", "Six is fine. Seven isn't."],
	"u_hush": ["CUSTODIAN", "This is a quiet floor."],
	"u_sign": ["CUSTODIAN", "You have to sign it out."],
	"u_insured": ["CUSTODIAN", "That was insured."],
	"q_lost": ["QUALITY", "Lost."],
	"q_lost2": ["QUALITY", "Lost. Lost. Lost."],
	"q_gold": ["QUALITY", "Gold. Careful with that one."],
	"q_shoot": ["QUALITY", "Damaged in transit. Lost."],
	"q_you": ["QUALITY", "You aren't labelled."],
	"f_sign": ["DOCK CLERK", "Sign here. And here. And on the hand."],
	"f_late": ["DOCK CLERK", "That was due in March."],
	"f_next": ["DOCK CLERK", "Next load."],
	"f_break": ["DOCK CLERK", "I'm on my break. Keep shooting."],
	"f_dent": ["DOCK CLERK", "That's coming out of somebody's pay."],
	"c_next": ["CLERK", "Next."],
	"c_form": ["CLERK", "That's form nineteen. You want form nineteen B."],
	"c_noise": ["CLERK", "Sir. Please get shot quietly."],
	"c_number": ["CLERK", "Take a number, please."],
}

var level: FwhLevel
var plant: AudioStreamPlayer
var belt: AudioStreamPlayer
var sorter: AudioStreamPlayer
var music: MusicTrack
var _want_plant := -60.0
var _queue: Array[String] = []
var _line: AudioStreamPlayer
var _radio: AudioStreamPlayer
var _click: AudioStreamPlayer
var _line_t := 0.0
var _open := false                  # the radio is open: it clicks shut when the line ends
var _said: Dictionary = {}
var _boom: AudioStream = load(DIR + "cannon_boom.mp3")
var _charge: AudioStream = load(DIR + "cannon_charge.mp3")
var _loader: AudioStream = load(DIR + "loader.mp3")
var _stamp: AudioStream = load(DIR + "stamp.mp3")
var _drop: AudioStream = load(DIR + "parcel_drop.mp3")
var _press: AudioStream = load(DIR + "press_slam.mp3")
var _ding: AudioStream = load(DIR + "lift_ding.mp3")
var _alarm: AudioStream = load(DIR + "alarm.wav")
var _voice: Dictionary = {}         # every recorded line and both radio clicks, loaded with the level: loading one as it is first heard cost a 20 to 67 ms frame
var _motor: AudioStreamPlayer
var _engines: AudioStreamPlayer


func _init(p_level: FwhLevel) -> void:
	level = p_level
	for id: String in LINES:
		_keep("v_" + id)
	for nm: String in ["radio_on", "radio_off"]:
		_keep(nm)
	plant = _loop("plant_loop.mp3")
	belt = _loop("belt_loop.mp3")
	sorter = _loop("sorter_loop.mp3")
	if level.next:
		_engines = _loop("machine_loop.mp3")
		_motor = _loop("lift_loop.mp3")
	_line = AudioStreamPlayer.new()
	_line.bus = &"SFX"
	level.add_child(_line)
	if AudioServer.get_bus_index(RADIO) < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, RADIO)
		AudioServer.set_bus_send(i, &"SFX")
		var hi := AudioEffectHighPassFilter.new()
		hi.cutoff_hz = 380.0
		AudioServer.add_bus_effect(i, hi)
		var lo := AudioEffectLowPassFilter.new()
		lo.cutoff_hz = 3400.0
		AudioServer.add_bus_effect(i, lo)
		var dr := AudioEffectDistortion.new()
		dr.mode = AudioEffectDistortion.MODE_OVERDRIVE
		dr.drive = 0.3
		AudioServer.add_bus_effect(i, dr)
	_radio = AudioStreamPlayer.new()
	_radio.bus = RADIO
	_radio.volume_db = 2.0
	level.add_child(_radio)
	_click = AudioStreamPlayer.new()
	_click.bus = &"SFX"
	_click.volume_db = -8.0
	level.add_child(_click)
	var theme: AudioStream = load("res://assets/sfx/warehouse-alarm-theme.mp3")
	if theme is AudioStreamMP3:
		(theme as AudioStreamMP3).loop = true
		music = MusicTrack.new(theme, 0.0)
		level.add_child(music)
		Game.music = music


## The alarm: soft chimes over the speakers.
func alarm() -> void:
	Game.sfx.clip(_alarm, {"gain": 0.5})


## A press coming down on the belt.
func press(at: Vector3) -> void:
	Game.sfx.clip_at(_press, at.x, at.y, at.z, {"gain": 0.9, "range": 60.0, "ref": 8.0, "rate": randf_range(0.95, 1.05)})


## The carriage's bell.
func ding(at: Vector3) -> void:
	Game.sfx.clip_at(_ding, at.x, at.y, at.z, {"gain": 0.8, "range": 60.0, "ref": 10.0})


## The carriage's motor, running or not.
func motor(on: bool) -> void:
	if _motor == null:
		return
	_motor_on = on
	if on and not _motor.playing:
		_motor.play()


var _motor_on := false


func _loop(file: String) -> AudioStreamPlayer:
	var st: AudioStream = load(DIR + file)
	if st is AudioStreamMP3:
		(st as AudioStreamMP3).loop = true
	var p := AudioStreamPlayer.new()
	p.stream = st
	p.volume_db = -60.0
	p.bus = &"SFX"
	level.add_child(p)
	return p


func stop() -> void:
	if Game.music == music:
		Game.music = null
	hush()
	_radio.bus = &"SFX"
	var i := AudioServer.get_bus_index(RADIO)
	if i >= 0:
		AudioServer.remove_bus(i)


## Where the camera is: the plant hums indoors, the sorter rumbles in its hall.
func place(zone: String, dt: float) -> void:
	for p: AudioStreamPlayer in [plant, belt, sorter]:
		if not p.playing:
			p.play()
	plant.volume_db = move_toward(plant.volume_db, -60.0 if zone == "roof" else -17.0, dt * 40.0)
	var k := 0.0
	if zone == "parcel":
		k = 1.0
	sorter.volume_db = move_toward(sorter.volume_db, lerpf(-60.0, -15.0, k), dt * 40.0)
	if _engines != null:
		if zone == "machine" and not _engines.playing:
			_engines.play()
		_engines.volume_db = move_toward(_engines.volume_db, -11.0 if zone == "machine" else -60.0, dt * 40.0)
		if zone != "machine" and _engines.volume_db <= -59.0 and _engines.playing:
			_engines.stop()
	if _motor != null:
		_motor.volume_db = move_toward(_motor.volume_db, -9.0 if _motor_on else -60.0, dt * (60.0 if _motor_on else 90.0))
		if not _motor_on and _motor.volume_db <= -59.0 and _motor.playing:
			_motor.stop()


func update(dt: float, P: Player) -> void:
	if P != null:
		var best := 1e9
		for b in level.mach.belts:
			if b.v.length_squared() < 0.01:
				continue
			var s := b.solid
			var dx := maxf(absf(P.x - s.cx) - s.hx, 0.0)
			var dz := maxf(absf(P.z - s.cz) - s.hz, 0.0)
			best = minf(best, dx * dx + dz * dz + (P.y - s.top) * (P.y - s.top))
		var d := sqrt(best)
		belt.volume_db = move_toward(belt.volume_db, linear_to_db(maxf(0.001, 0.42 / (1.0 + d * 0.35))), dt * 40.0)
	if music != null:
		var want := 0.5 if level.alarm else 0.0
		music.volume = move_toward(music.volume, want, dt * (0.25 if want > music.volume else 0.12))
		if want > 0.0 and not music.playing:
			music.play()
		elif want == 0.0 and music.volume <= 0.0 and music.playing:
			music.stop()
	# the next line once the last is done
	_line_t = maxf(0.0, _line_t - dt)
	if _line_t <= 0.0:
		if _open and (_queue.is_empty() or not _queue[0].begins_with("h_")):
			_open = false
			_clk("radio_off")
		if not _queue.is_empty():
			_speak(_queue.pop_front())


## Queue a line (each only once a visit, unless again).
func say(id: String, again: bool = false) -> void:
	if not LINES.has(id) or (_said.has(id) and not again):
		return
	_said[id] = true
	_queue.append(id)


func hush() -> void:
	_queue.clear()
	_line.stop()
	_radio.stop()
	_open = false
	_line_t = 0.0


func _keep(nm: String) -> void:
	var path := DIR + nm + ".wav"
	if ResourceLoader.exists(path):
		_voice[nm] = load(path)


func _clk(nm: String) -> void:
	_click.stream = _voice.get(nm)
	_click.play()


## Forget what has been said (a checkpoint).
func fresh() -> void:
	_said.clear()
	hush()


func _speak(id: String) -> void:
	var L: Array = LINES[id]
	var key := "v_" + id
	var dur := 1.6 + String(L[1]).length() * 0.055
	var on_radio := id.begins_with("h_")
	if on_radio and not _open:
		_open = true
		_clk("radio_on")
	if _voice.has(key):
		var st: AudioStream = _voice[key]
		var pl := _radio if on_radio else _line
		pl.stream = st
		pl.play()
		dur = st.get_length()
	_line_t = dur + 0.35
	Game.hud.subtitle({"name": L[0], "text": L[1], "dur": dur})


## The clerk's remark, from the booth (heard there, no subtitle queue: he talks over anything).
func clerk(id: String, at: Vector3) -> void:
	if _voice.has("v_" + id):
		Game.sfx.clip_at(_voice["v_" + id], at.x, at.y, at.z, {"gain": 1.0, "range": 26.0, "ref": 6.0, "voice": true})
	var P := Game.player
	if P != null and Vector3(P.x, P.y, P.z).distance_to(at) < 14.0 and _line_t <= 0.0:
		Game.hud.subtitle({"name": LINES[id][0], "text": LINES[id][1], "dur": 2.2})


func boom(at: Vector3, loud: float) -> void:
	Game.sfx.clip_at(_boom, at.x, at.y, at.z, {"gain": loud, "range": 150.0, "ref": 22.0, "rate": randf_range(0.94, 1.06)})


func charge(at: Vector3) -> void:
	Game.sfx.clip_at(_charge, at.x, at.y, at.z, {"gain": 0.35, "range": 40.0, "ref": 7.0})


func loader(at: Vector3) -> void:
	Game.sfx.clip_at(_loader, at.x, at.y, at.z, {"gain": 0.45, "range": 36.0, "ref": 6.0})


func drop(at: Vector3) -> void:
	Game.sfx.clip_at(_drop, at.x, at.y, at.z, {"gain": 0.5, "range": 24.0, "ref": 5.0, "rate": randf_range(0.9, 1.1)})


func stamp(at: Variant = null) -> void:
	if at is Vector3:
		Game.sfx.clip_at(_stamp, (at as Vector3).x, (at as Vector3).y, (at as Vector3).z, {"gain": 0.6, "range": 18.0, "ref": 3.0})
	else:
		Game.sfx.clip(_stamp, {"gain": 0.8})
