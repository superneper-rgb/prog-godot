class_name OpeningAudio
extends Node
## Audio, music-vs-silence arc, procedural SFX, and Gemini TTS voice playback for OpeningIntro.

const VOICE_DIR := "res://assets/sfx/opening_intro/"
const BUS_RAIN := &"OpeningRain"
const BUS_MUZAK := &"OpeningMuzak"
const BUS_VOICE := &"OpeningVoice"
const BUS_TAIL := &"OpeningVoiceTail"      # a line the lift doors shut on plays out here, dulled by a low-pass
const DOOR_CUT_FADE := 1.1      # seconds a line lives on, muffled, after lift doors shut on it


## One voice line in the air: its player, which line it is, and how far in.
class Voice:
	var player: AudioStreamPlayer
	var id := ""
	var t := 0.0
	var dur := 0.0
	var env := ""
	var gain := 1.0
	var tail_t := -1.0      # >= 0 once lift doors have shut on it: muffled and dying away

var lines_meta: Dictionary = {}      # id -> {spk, text, dur, env}
var _rain: AudioStreamPlayer
var _traffic: AudioStreamPlayer
var _noir: AudioStreamPlayer
var _muzak: AudioStreamPlayer
var _buzz: AudioStreamPlayer
# Three voices, so two people can talk over each other (the floor-11 tug of war) while a third line fades behind closed
# doors. As first written there was one player, and every new line or door close chopped the last one off.
var _voices: Array[Voice] = []
var _rain_lp: AudioEffectLowPassFilter
var _tail_lp: AudioEffectLowPassFilter
var _snd: Dictionary = {}
var _active := false
# Voice lines are asked for on a loader thread when the cutscene starts and fetched when spoken. Loading each one at the
# moment its line began (as first written) froze the picture for 45-135 ms on 21 of the 25 lines on a fresh launch.
var _voice_asked: Dictionary = {}      # line id -> path, requested on a loader thread
var _voice_got: Dictionary = {}        # line id -> AudioStream (or null if the file is missing)


func _ready() -> void:
	name = "OpeningAudio"
	_load_meta()
	_request_voices()
	_setup_buses()
	_rain = _loop_player("res://assets/sfx/city-rain.mp3", BUS_RAIN)
	_traffic = _loop_player("res://assets/sfx/city-distant-traffic.mp3", BUS_RAIN)
	_muzak = _loop_player("res://assets/sfx/openverse-shop-piano-elevator.mp3", BUS_MUZAK)
	_noir = AudioStreamPlayer.new()
	_noir.stream = _synth_noir_bed()
	_noir.bus = &"Music"
	_noir.volume_db = -80.0
	add_child(_noir)
	_buzz = AudioStreamPlayer.new()
	_buzz.stream = _synth_fluorescent_hum()
	_buzz.bus = &"SFX"
	_buzz.volume_db = -80.0
	add_child(_buzz)
	for i in 3:
		var v := Voice.new()
		v.player = AudioStreamPlayer.new()
		v.player.bus = BUS_VOICE
		add_child(v.player)
		_voices.append(v)
	_build_sfx()


func _load_meta() -> void:
	var p := VOICE_DIR + "lines.json"
	if FileAccess.file_exists(p):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		if parsed is Dictionary:
			lines_meta = parsed


func _request_voices() -> void:
	for id: String in lines_meta:
		var p := VOICE_DIR + id + ".wav"
		if ResourceLoader.exists(p) and ResourceLoader.load_threaded_request(p, "AudioStreamWAV") == OK:
			_voice_asked[id] = p


## The line's sound: already loaded by the thread in the normal case (the first line is 10 s in); waits for it otherwise.
func _voice_stream(id: String) -> AudioStream:
	if _voice_got.has(id):
		return _voice_got[id]
	var st: AudioStream = null
	if _voice_asked.has(id):
		st = ResourceLoader.load_threaded_get(_voice_asked[id]) as AudioStream
	else:
		var p := VOICE_DIR + id + ".wav"
		if ResourceLoader.exists(p):
			st = load(p) as AudioStream
	_voice_got[id] = st
	return st


func _exit_tree() -> void:
	for id: String in _voice_asked:      # collect what was asked for and never spoken (a skipped cutscene), so no request is left open
		if not _voice_got.has(id):
			ResourceLoader.load_threaded_get(_voice_asked[id])
	_voice_asked.clear()


func _setup_buses() -> void:
	var ri := AudioServer.get_bus_index(BUS_RAIN)
	if ri < 0:
		AudioServer.add_bus()
		ri = AudioServer.bus_count - 1
		AudioServer.set_bus_name(ri, BUS_RAIN)
		AudioServer.set_bus_send(ri, &"SFX")
		_rain_lp = AudioEffectLowPassFilter.new()
		_rain_lp.cutoff_hz = 11000.0
		AudioServer.add_bus_effect(ri, _rain_lp)
	else:
		_rain_lp = AudioServer.get_bus_effect(ri, 0) as AudioEffectLowPassFilter
	if AudioServer.get_bus_index(BUS_MUZAK) < 0:
		AudioServer.add_bus()
		var mi := AudioServer.bus_count - 1
		AudioServer.set_bus_name(mi, BUS_MUZAK)
		AudioServer.set_bus_send(mi, &"Music")
		var hp := AudioEffectHighPassFilter.new()
		hp.cutoff_hz = 460.0
		AudioServer.add_bus_effect(mi, hp)
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 2900.0
		AudioServer.add_bus_effect(mi, lp)
	if AudioServer.get_bus_index(BUS_VOICE) < 0:
		AudioServer.add_bus()
		var vi := AudioServer.bus_count - 1
		AudioServer.set_bus_name(vi, BUS_VOICE)
		AudioServer.set_bus_send(vi, &"SFX")
	var ti := AudioServer.get_bus_index(BUS_TAIL)
	if ti < 0:
		AudioServer.add_bus()
		ti = AudioServer.bus_count - 1
		AudioServer.set_bus_name(ti, BUS_TAIL)
		AudioServer.set_bus_send(ti, &"SFX")
		_tail_lp = AudioEffectLowPassFilter.new()
		_tail_lp.cutoff_hz = 900.0
		AudioServer.add_bus_effect(ti, _tail_lp)
	else:
		_tail_lp = AudioServer.get_bus_effect(ti, 0) as AudioEffectLowPassFilter


func _loop_player(path: String, bus_nm: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	if ResourceLoader.exists(path):
		var st: AudioStream = (load(path) as AudioStream).duplicate()
		if st is AudioStreamMP3:
			(st as AudioStreamMP3).loop = true
		p.stream = st
	p.bus = bus_nm
	p.volume_db = -80.0
	add_child(p)
	return p


## Brooding dark Neo-Gotham noir chord pad (F minor 9th + low sub pulse, seamless 8 s loop) for Title Card & Act 2 ride.
static func _synth_noir_bed() -> AudioStreamWAV:
	const R := 22050
	const DUR := 8.0
	var n := int(DUR * R)
	var b := PackedByteArray()
	b.resize(n * 2)
	const NOTES: Array[float] = [43.65, 65.41, 87.31, 103.83, 130.81, 155.56, 196.0]
	const GAINS: Array[float] = [0.24, 0.16, 0.14, 0.12, 0.09, 0.08, 0.05]
	for i in n:
		var t := float(i) / float(R)
		var lfo := 0.72 + 0.28 * sin(TAU * t / DUR)
		var pulse := 0.85 + 0.15 * sin(TAU * t * 0.5)
		var v := 0.0
		for k in NOTES.size():
			var f: float = NOTES[k]
			var ph: float = TAU * f * t
			var det: float = TAU * (f + 0.25 * (1.0 if k % 2 == 0 else -1.0)) * t
			v += (sin(ph) * 0.65 + sin(det) * 0.35 + sin(ph * 2.0) * 0.12) * GAINS[k]
		v *= lfo * pulse * 0.85
		b.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = R
	w.data = b
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	return w


## 60 Hz sickly flickering tube hum for shelter / lobby / elevator / Floor 28 silence.
static func _synth_fluorescent_hum() -> AudioStreamWAV:
	const R := 22050
	const DUR := 2.0
	var n := int(DUR * R)
	var b := PackedByteArray()
	b.resize(n * 2)
	for i in n:
		var t := float(i) / float(R)
		var v := sin(TAU * 60.0 * t) * 0.18 + sin(TAU * 120.0 * t) * 0.14 + sin(TAU * 240.0 * t) * 0.06 + sin(TAU * 360.0 * t) * 0.03
		b.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = R
	w.data = b
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	return w


func _build_sfx() -> void:
	_snd["train_pass"] = CineParts.sound("op_train", [
		["n", 0.0, 3.6, {"type": "bandpass", "f0": 180.0, "f1": 95.0, "q": 0.9, "gain": 0.55, "attack": 0.9, "wet": 0.35}],
		["t", 0.2, 3.0, 115.0, 68.0, {"type": "sawtooth", "gain": 0.14, "attack": 0.8, "wet": 0.3}],
		["n", 0.7, 0.08, {"type": "highpass", "f0": 2400.0, "gain": 0.25, "wet": 0.2}],
		["n", 1.35, 0.08, {"type": "highpass", "f0": 2600.0, "gain": 0.28, "wet": 0.2}],
		["n", 2.0, 0.08, {"type": "highpass", "f0": 2100.0, "gain": 0.22, "wet": 0.2}],
	])
	# Wet pressurized Schleedknack vent shorkling!
	_snd["shorkle"] = CineParts.sound("op_shorkle", [
		["t", 0.0, 0.18, 220.0, 520.0, {"type": "sawtooth", "gain": 0.26, "wet": 0.15}],
		["n", 0.02, 0.24, {"type": "bandpass", "f0": 1100.0, "f1": 3200.0, "q": 3.5, "gain": 0.42, "wet": 0.1}],
		["t", 0.22, 0.22, 460.0, 145.0, {"type": "sawtooth", "gain": 0.28, "wet": 0.15}],
		["n", 0.24, 0.28, {"type": "bandpass", "f0": 2400.0, "f1": 680.0, "q": 3.0, "gain": 0.45, "wet": 0.12}],
		["t", 0.48, 0.14, 180.0, 390.0, {"type": "triangle", "gain": 0.22, "wet": 0.1}],
	])
	_snd["bus_arrive"] = CineParts.sound("op_bus_arr", [
		["t", 0.0, 2.2, 68.0, 42.0, {"type": "sawtooth", "gain": 0.22, "attack": 0.4, "wet": 0.25}],
		["n", 0.0, 2.0, {"type": "lowpass", "f0": 320.0, "f1": 160.0, "gain": 0.35, "attack": 0.3, "wet": 0.2}],
		["n", 1.55, 0.65, {"type": "highpass", "f0": 2200.0, "f1": 4800.0, "gain": 0.38, "attack": 0.04, "wet": 0.18}],
	])
	_snd["bus_door"] = CineParts.sound("op_bus_door", [
		["n", 0.0, 0.42, {"type": "bandpass", "f0": 3200.0, "f1": 1400.0, "q": 1.6, "gain": 0.34, "wet": 0.1}],
		["t", 0.32, 0.1, 140.0, 62.0, {"type": "triangle", "gain": 0.35, "wet": 0.15}],
	])
	_snd["bus_leave"] = CineParts.sound("op_bus_leave", [
		["t", 0.0, 2.6, 48.0, 108.0, {"type": "sawtooth", "gain": 0.2, "attack": 0.2, "wet": 0.3}],
		["n", 0.0, 2.6, {"type": "lowpass", "f0": 280.0, "f1": 620.0, "gain": 0.34, "attack": 0.2, "wet": 0.25}],
	])
	_snd["title_hit"] = CineParts.sound("op_title", [
		["t", 0.0, 2.8, 55.0, 41.2, {"type": "sine", "gain": 0.45, "attack": 0.04, "wet": 0.45}],
		["t", 0.0, 2.4, 82.4, 82.4, {"type": "triangle", "gain": 0.16, "attack": 0.12, "wet": 0.4}],
	])
	_snd["lobby_door"] = CineParts.sound("op_lobby_door", [
		["t", 0.0, 0.65, 290.0, 175.0, {"type": "sawtooth", "gain": 0.09, "wet": 0.3}],
		["n", 0.0, 0.12, {"type": "bandpass", "f0": 1800.0, "q": 2.5, "gain": 0.28, "wet": 0.2}],
	])
	_snd["btn_click"] = CineParts.sound("op_btn", [
		["n", 0.0, 0.04, {"type": "highpass", "f0": 2400.0, "gain": 0.35, "wet": 0.08}],
		["t", 0.0, 0.05, 820.0, 520.0, {"type": "square", "gain": 0.08, "wet": 0.08}],
	])
	_snd["elev_ding"] = CineParts.sound("op_ding", [
		["t", 0.0, 1.35, 1174.6, 1170.0, {"type": "sine", "gain": 0.28, "attack": 0.002, "wet": 0.4}],
		["t", 0.0, 0.75, 2349.0, 2342.0, {"type": "sine", "gain": 0.11, "attack": 0.002, "wet": 0.4}],
		["t", 0.0, 0.25, 3520.0, 3510.0, {"type": "sine", "gain": 0.05, "attack": 0.002, "wet": 0.35}],
	])
	_snd["elev_open"] = CineParts.sound("op_eopen", [
		["n", 0.0, 0.48, {"type": "bandpass", "f0": 620.0, "f1": 940.0, "q": 2.2, "gain": 0.34, "attack": 0.04, "wet": 0.2}],
		["t", 0.02, 0.42, 165.0, 210.0, {"type": "sawtooth", "gain": 0.08, "wet": 0.2}],
		["t", 0.44, 0.08, 110.0, 52.0, {"type": "triangle", "gain": 0.26, "wet": 0.2}],
	])
	_snd["elev_close"] = CineParts.sound("op_eclose", [
		["n", 0.0, 0.4, {"type": "bandpass", "f0": 880.0, "f1": 480.0, "q": 2.0, "gain": 0.32, "wet": 0.2}],
		["t", 0.36, 0.14, 130.0, 44.0, {"type": "triangle", "gain": 0.44, "wet": 0.25}],
		["n", 0.36, 0.1, {"type": "lowpass", "f0": 950.0, "gain": 0.36, "wet": 0.2}],
	])
	_snd["chaos_spark"] = CineParts.sound("op_cspark", [
		["n", 0.0, 0.16, {"type": "highpass", "f0": 2600.0, "gain": 0.55, "wet": 0.18}],
		["t", 0.0, 0.14, 480.0, 120.0, {"type": "sawtooth", "gain": 0.28, "wet": 0.2}],
		["n", 0.22, 0.14, {"type": "highpass", "f0": 3200.0, "gain": 0.45, "wet": 0.15}],
	])
	_snd["chaos_laser"] = CineParts.sound("op_claser", [
		["t", 0.0, 0.26, 1600.0, 220.0, {"type": "sawtooth", "gain": 0.34, "wet": 0.25}],
		["n", 0.04, 0.2, {"type": "bandpass", "f0": 1400.0, "q": 1.4, "gain": 0.32, "wet": 0.2}],
	])
	_snd["chaos_goo"] = CineParts.sound("op_cgoo", [
		["t", 0.0, 0.22, 260.0, 95.0, {"type": "sine", "gain": 0.32, "wet": 0.12}],
		["n", 0.02, 0.25, {"type": "bandpass", "f0": 900.0, "f1": 2400.0, "q": 2.2, "gain": 0.48, "wet": 0.1}],
	])
	_snd["chaos_alarm"] = CineParts.sound("op_calarm", [
		["t", 0.0, 0.35, 780.0, 520.0, {"type": "square", "gain": 0.2, "wet": 0.25}],
		["t", 0.42, 0.35, 780.0, 520.0, {"type": "square", "gain": 0.2, "wet": 0.25}],
		["n", 0.0, 0.9, {"type": "bandpass", "f0": 650.0, "q": 1.1, "gain": 0.28, "wet": 0.2}],
	])
	_snd["chaos_inferno"] = CineParts.sound("op_cinferno", [
		["n", 0.0, 0.85, {"type": "bandpass", "f0": 420.0, "f1": 1100.0, "q": 0.7, "gain": 0.65, "attack": 0.05, "wet": 0.35}],
		["t", 0.0, 0.8, 92.0, 145.0, {"type": "sawtooth", "gain": 0.22, "wet": 0.3}],
	])
	_snd["exhale"] = CineParts.sound("op_exhale", [
		["n", 0.0, 1.15, {"type": "bandpass", "f0": 1150.0, "f1": 620.0, "q": 0.9, "gain": 0.18, "attack": 0.18, "wet": 0.15}],
	])
	_snd["apt_door"] = CineParts.sound("op_apt_door", [
		["t", 0.0, 0.45, 310.0, 190.0, {"type": "sawtooth", "gain": 0.07, "wet": 0.25}],
		["n", 0.0, 0.08, {"type": "bandpass", "f0": 2600.0, "q": 3.0, "gain": 0.26, "wet": 0.12}],
	])
	_snd["bed_flop"] = CineParts.sound("op_bed_flop", [
		["t", 0.0, 0.28, 105.0, 44.0, {"type": "sine", "gain": 0.42, "wet": 0.18}],
		["n", 0.0, 0.32, {"type": "lowpass", "f0": 680.0, "gain": 0.35, "wet": 0.15}],
		["t", 0.12, 0.25, 320.0, 260.0, {"type": "sawtooth", "gain": 0.05, "wet": 0.2}],
	])


func start_beds() -> void:
	_active = true
	if _rain.stream != null and not _rain.playing:
		_rain.play()
	if _traffic.stream != null and not _traffic.playing:
		_traffic.play()
	if _noir.stream != null and not _noir.playing:
		_noir.play()
	if _muzak.stream != null and not _muzak.playing:
		_muzak.play()
	if _buzz.stream != null and not _buzz.playing:
		_buzz.play()


func stop_all() -> void:
	_active = false
	for p: AudioStreamPlayer in [_rain, _traffic, _noir, _muzak, _buzz]:
		if p != null:
			p.stop()
	stop_voice()


func set_paused(p: bool) -> void:
	for pl: AudioStreamPlayer in [_rain, _traffic, _noir, _muzak, _buzz]:
		if pl != null:
			pl.stream_paused = p
	for v: Voice in _voices:
		v.player.stream_paused = p


func set_mix(rain_g: float, rain_hz: float, traffic_g: float, noir_g: float, muzak_g: float, muzak_pitch: float, buzz_g: float, dt: float) -> void:
	if not _active:
		return
	var k := 1.0 - exp(-dt * 9.0)
	if _rain_lp != null:
		_rain_lp.cutoff_hz = lerpf(_rain_lp.cutoff_hz, rain_hz, k)
	_set_vol(_rain, rain_g)
	_set_vol(_traffic, traffic_g)
	_set_vol(_noir, noir_g)
	_set_vol(_muzak, muzak_g)
	_muzak.pitch_scale = muzak_pitch
	_set_vol(_buzz, buzz_g)


static func _set_vol(p: AudioStreamPlayer, g: float) -> void:
	p.volume_db = -80.0 if g <= 0.0005 else linear_to_db(g)


func sfx(key: String, gain: float = 1.0) -> void:
	if _snd.has(key):
		CineParts.play(_snd[key], gain)


func line_dur(id: String, fallback: float = 2.0) -> float:
	if lines_meta.has(id):
		return float((lines_meta[id] as Dictionary).get("dur", fallback))
	return fallback


func line_text(id: String, fallback: String) -> String:
	if lines_meta.has(id):
		return String((lines_meta[id] as Dictionary).get("text", fallback))
	return fallback


static func _silence(v: Voice) -> void:
	v.player.stop()
	v.id = ""
	v.env = ""
	v.dur = 0.0
	v.tail_t = -1.0


## Say a line. It takes the floor (anyone mid-line stops) unless `over` is true, when it is spoken over whoever is talking.
## A line already fading behind closed lift doors is left to die away on its own either way.
func speak(id: String, gain: float = 1.25, over: bool = false) -> void:
	var use: Voice = null
	for v: Voice in _voices:
		if v.tail_t >= 0.0:
			continue
		if not over:
			_silence(v)
		if use == null and v.id == "":
			use = v
	if use == null:      # all three busy: take the tail that has faded furthest, else the first voice
		use = _voices[0]
		for v: Voice in _voices:
			if v.tail_t > use.tail_t:
				use = v
	_silence(use)
	use.id = id
	use.t = 0.0
	use.dur = line_dur(id, 1.8)
	use.env = String((lines_meta.get(id, {}) as Dictionary).get("env", ""))
	use.gain = gain
	var st := _voice_stream(id)
	if st != null:
		use.player.stream = st
		use.player.bus = BUS_VOICE
		use.player.volume_db = linear_to_db(maxf(gain, 1e-4))
		use.player.play()


func stop_voice() -> void:
	for v: Voice in _voices:
		_silence(v)


## The lift doors have shut on whoever is talking: each voice goes dull behind the steel and dies away over about a second,
## under whatever the next floor brings. (As first written the line was simply stopped dead mid-word.)
func door_cut() -> void:
	for v: Voice in _voices:
		if v.id != "" and v.tail_t < 0.0 and v.player.playing:
			v.tail_t = 0.0
			v.id = ""      # over, as far as subtitles and talking heads go
			v.player.bus = BUS_TAIL


func tick_voice(dt: float) -> void:
	var deepest := -1.0
	for v: Voice in _voices:
		if v.tail_t >= 0.0:
			v.tail_t += dt
			var k := clampf(v.tail_t / DOOR_CUT_FADE, 0.0, 1.0)
			v.player.volume_db = linear_to_db(maxf(v.gain * 0.6 * (1.0 - k) * (1.0 - k), 1e-4))
			deepest = maxf(deepest, k)
			if k >= 1.0:
				_silence(v)
		elif v.id != "":
			v.t += dt
			if v.t >= v.dur + 0.15:
				v.id = ""
				v.env = ""
	if deepest >= 0.0 and _tail_lp != null:
		_tail_lp.cutoff_hz = lerpf(900.0, 380.0, deepest)      # dull the moment the doors meet, duller as the car moves off


## The words of line `id` heard in its first `secs` seconds, ending on a dash: the subtitle for a line the lift doors cut.
## Speech is not evenly spread, so the share of the line's loud time that has passed (from its envelope) picks the place,
## and the cut backs up to the end of a whole word.
func text_until(id: String, secs: float, fallback: String) -> String:
	var txt := line_text(id, fallback)
	var env := String((lines_meta.get(id, {}) as Dictionary).get("env", ""))
	var share := clampf(secs / maxf(line_dur(id, 2.0), 0.1), 0.0, 1.0)
	if not env.is_empty():
		var upto := clampi(int(secs * 25.0), 0, env.length())
		var loud_before := 0
		var loud_all := 0
		for i in env.length():
			if env.unicode_at(i) - 97 >= 4:
				loud_all += 1
				if i < upto:
					loud_before += 1
		if loud_all > 0:
			share = float(loud_before) / float(loud_all)
	var n := int(share * float(txt.length()))
	if n >= txt.length():
		return txt
	var cut := txt.rfind(" ", n)
	if cut < 4:
		cut = n
	return txt.substr(0, cut).rstrip(" ,.!?;:-—") + "—"


## How far into line `id` the voice is, in seconds (-1 if it is not being spoken).
func line_time(id: String) -> float:
	for v: Voice in _voices:
		if v.id == id and v.tail_t < 0.0:
			return v.t
	return -1.0


## A speaker's loudness right now (0..1), from the 25 Hz envelope stored with each line in lines.json. With no id, the
## loudest line in the air.
func voice_level(id_filter: String = "") -> float:
	var best := 0.0
	for v: Voice in _voices:
		if v.id == "" or v.tail_t >= 0.0 or (id_filter != "" and v.id != id_filter):
			continue
		if v.env.is_empty():
			best = maxf(best, 0.6 if v.t < v.dur else 0.0)
			continue
		var idx := int(floorf(v.t * 25.0))
		if idx >= 0 and idx < v.env.length():
			best = maxf(best, clampf(float(v.env.unicode_at(idx) - 97) / 25.0, 0.0, 1.0))
	return best
