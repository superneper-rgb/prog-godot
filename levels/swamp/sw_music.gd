class_name SwampMusic
extends Node
## THE MOONLIT SWAMP score (assets/music/swamp/*.ogg, rendered by tools/swamp_music/build.py).
## Two beat-locked 100 BPM FILMMAKER-inspired dark lo-fi industrial / nocturnal swamp cues in D# Phrygian:
##   explore   32 bars (76.80 s) — stalking nocturnal swamp groove, 12-bit crushed percussion, hollow submerged knocks, sidechain-pumped haunted mist drones & bowed-iron swells
##   dervish   16 bars (38.40 s) — Briar Dervish bramble-ring ambush (exact 100 BPM beat-lock to explore; raw death-lessons industrial stomp)
## Silent during the opening crash, Mother's cough, and flight-home cutscenes (swells in as Prog walks off into the swamp at the end of the crash).
## Exposes the Game.music interface (volume, play(), duck(), stop()) so the pause menu slider and ducking work directly.

const DIR := "res://assets/music/swamp/"
const BUS := &"SwampMusic"
const BASE_GAIN := 0.24
const CUES: Array[StringName] = [&"explore", &"dervish"]

var volume := 0.65:
	set(v):
		volume = clampf(v, 0.0, 1.0)
var ducked := false
var playing := false

var _players: Dictionary = {}  # StringName -> AudioStreamPlayer
var _weights: Dictionary = {}  # StringName -> float
var _cur: StringName = &""
var _fade_dur := 1.6
var _duck_k := 1.0
var _lp: AudioEffectLowPassFilter = null
var _lp_hz := 20000.0
var _bus_owned := false


func _ready() -> void:
	name = "SwampMusic"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_bus()
	for id: StringName in CUES:
		var path := DIR + String(id) + ".ogg"
		if not ResourceLoader.exists(path):
			push_warning("SwampMusic: missing " + path)
			continue
		var st: AudioStream = load(path)
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = true
		var p := AudioStreamPlayer.new()
		p.name = "Cue_" + String(id)
		p.stream = st
		p.bus = BUS
		p.volume_db = -80.0
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_players[id] = p
		_weights[id] = 0.0


func _setup_bus() -> void:
	var ix := AudioServer.get_bus_index(BUS)
	if ix < 0:
		AudioServer.add_bus()
		ix = AudioServer.bus_count - 1
		AudioServer.set_bus_name(ix, BUS)
		AudioServer.set_bus_send(ix, &"Music")
		_lp = AudioEffectLowPassFilter.new()
		_lp.cutoff_hz = 20000.0
		_lp.resonance = 0.5
		AudioServer.add_bus_effect(ix, _lp)
		_bus_owned = true
	else:
		if AudioServer.get_bus_effect_count(ix) > 0:
			_lp = AudioServer.get_bus_effect(ix, 0) as AudioEffectLowPassFilter


func _exit_tree() -> void:
	stop()
	if _bus_owned:
		var ix := AudioServer.get_bus_index(BUS)
		if ix >= 0:
			AudioServer.remove_bus(ix)
		_bus_owned = false


func play() -> void:
	playing = true


func stop() -> void:
	playing = false
	_cur = &""
	for id: StringName in _players:
		var p: AudioStreamPlayer = _players[id]
		if p.playing:
			p.stop()
		p.volume_db = -80.0
		_weights[id] = 0.0


func duck(value: bool) -> void:
	ducked = value


## Switch target cue with equal-power crossfade, preserving exact 118 BPM bar phase between explore (32 bars) and dervish (16 bars).
func set_cue(target: StringName, fade: float = 1.6) -> void:
	if target == _cur:
		return
	var prev := _cur
	_cur = target
	_fade_dur = maxf(0.15, fade)
	if target == &"" or not _players.has(target):
		return
	var next_p: AudioStreamPlayer = _players[target]
	if not next_p.playing:
		var offset := 0.0
		if prev != &"" and _players.has(prev):
			var prev_p: AudioStreamPlayer = _players[prev]
			if prev_p.playing:
				var st_len := next_p.stream.get_length() if next_p.stream != null else 0.0
				offset = fposmod(prev_p.get_playback_position(), st_len) if st_len > 0.0 else 0.0
		next_p.volume_db = -80.0
		next_p.play(offset)


func update_for(lv: SwampLevel, real_dt: float) -> void:
	if not playing:
		return
	var dt := clampf(real_dt, 0.0001, 0.05)

	# 1. Pick cue based on cutscene / combat state
	var want_cue: StringName = &"explore"
	var fade := 2.0
	if lv.crash != null and lv.crash.on:
		var walk_t: float = float(lv.crash.at.get("walk", 999.0))
		if lv.crash.t >= walk_t:
			# Swell in smoothly as Prog walks away from the wreck into the glowing swamp
			want_cue = &"explore"
			fade = 2.6
		else:
			want_cue = &""
			fade = 0.6
	elif (lv.mossback != null and lv.mossback.cough != null and lv.mossback.cough.on) or (lv.ship != null and lv.ship.on):
		want_cue = &""
		fade = 1.4
	elif lv.fights != null and lv.fights.boss_alive() != null:
		want_cue = &"dervish"
		fade = 0.85
	else:
		want_cue = &"explore"
		fade = 2.2

	set_cue(want_cue, fade)

	# 2. Contextual ducking & filter warmth (pause, dialogue, wheel, intimate village proximity)
	var want_duck := 1.0
	var want_lp := 20000.0
	if ducked or Game.paused:
		want_duck = 0.22
		want_lp = 1450.0
	elif Game.dialogue.on:
		want_duck = 0.44
		want_lp = 7800.0
	elif Game.wheel != null and Game.wheel.is_open:
		want_duck = 0.55
		want_lp = 4200.0
	elif want_cue == &"explore" and Game.player != null:
		var P := Game.player
		var in_village := Vector2(P.x - SwVillage.C.x, P.z - SwVillage.C.y).length() < 18.0 \
			or Vector2(P.x - SwBowlfish.C.x, P.z - SwBowlfish.C.y).length() < 18.0 \
			or Vector2(P.x - SwMossback.MOTHER.x, P.z - SwMossback.MOTHER.z).length() < 28.0
		if in_village:
			want_duck = 0.82
			want_lp = 11000.0

	var duck_tc := 0.12 if want_duck < _duck_k else 0.35
	_duck_k += (want_duck - _duck_k) * (1.0 - exp(-dt / duck_tc))
	_lp_hz += (want_lp - _lp_hz) * (1.0 - exp(-dt / 0.25))
	if _lp != null:
		_lp.cutoff_hz = _lp_hz

	# 3. Equal-power crossfade across cues
	var step := dt / _fade_dur
	var base := volume * BASE_GAIN * _duck_k
	for id: StringName in _players:
		var p: AudioStreamPlayer = _players[id]
		var w: float = float(_weights[id])
		var tgt := 1.0 if id == _cur else 0.0
		w = move_toward(w, tgt, step)
		_weights[id] = w
		if w > 0.0005:
			if not p.playing:
				p.play()
			var eq := sin(w * PI * 0.5)
			p.volume_db = linear_to_db(maxf(base * eq, 1e-5))
		else:
			if p.playing:
				p.stop()
			p.volume_db = -80.0
