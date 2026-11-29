class_name PalaceMusic
extends Node
## THE FOINT PERVERT PALACE score (assets/music/palace/*.ogg, rendered by tools/palace_music/build.py).
## Six dark analog electronic/industrial cues (Filmmaker x dark Com Truise) calibrated to PROG's night-city shootout atmosphere:
##   quay    arrival crane shot & foreman talk at the gate (96 BPM, ultra-minimal dark sub-pulse & misty Juno haze)
##   climb   Sambo bolts -> west scaffold, floor 3 steel & beam bundle ride (114 BPM, dark electro-funk / rebar shootout)
##   siege   floor 6 ambush, hoist cage & top slab crew (114 BPM, beat-locked to climb; raw Filmmaker EBM / minimal-wave)
##   (SILENCE on crane basket ascent & the entire suicide / rant / space-yacht / spider-head finale cutscene — keeps the dry comedy intact)
##   boss_a  Sambo 2.0 Act 1 (top slab) & Act 2 (floor 6 after smash) (124 BPM, heavy Filmmaker industrial EBM)
##   boss_b  Sambo 2.0 Act 3 (jets blown, bare core last stand) (124 BPM, beat-locked to boss_a; industrial overdrive)
##   (SILENCE during mech wreck & the little alien's begging dialogue)
##   off_air Prog turning and walking away toward the hoist (86 BPM, warm dark Com Truise nocturnal cool-down)
##
## Exposes the Game.music interface (volume, play(), duck(), stop()) so the pause menu's slider and duck work directly.

const DIR := "res://assets/music/palace/"
const BUS := &"PalaceMusic"
const BASE_GAIN := 0.24        # calibrated so volume=0.65 sits cleanly (~-16 dB) under voice lines & weapons
const CUES: Array[StringName] = [&"quay", &"climb", &"siege", &"boss_a", &"boss_b", &"off_air"]
## Pairs sharing exact BPM & 16-bar grid: incoming cue starts at outgoing cue's playback position for seamless beat-lock.
const SYNC_GROUP := {
	&"climb": &"ascent_114",
	&"siege": &"ascent_114",
	&"boss_a": &"boss_124",
	&"boss_b": &"boss_124",
}

var volume := 0.65:
	set(v):
		volume = clampf(v, 0.0, 1.0)
var ducked := false            # pause menu duck (GameUi.set_paused)
var playing := false

var _players: Dictionary = {}  # StringName -> AudioStreamPlayer
var _weights: Dictionary = {}  # StringName -> float (0..1 linear blend; equal-power applied on output)
var _cur: StringName = &""
var _fade_dur := 1.6
var _master_k := 0.0           # overall fade-in / ending fade-out envelope (0..1)
var _duck_k := 1.0             # smoothed contextual + pause duck multiplier
var _lp: AudioEffectLowPassFilter = null
var _lp_hz := 20000.0
var _bus_owned := false


func _ready() -> void:
	name = "PalaceMusic"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_bus()
	for id: StringName in CUES:
		var path := DIR + String(id) + ".ogg"
		if not ResourceLoader.exists(path):
			push_warning("PalaceMusic: missing " + path)
			continue
		var st: AudioStream = load(path)
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = true
		elif st is AudioStreamMP3:
			(st as AudioStreamMP3).loop = true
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
	_master_k = 0.0
	for id: StringName in _players:
		var p: AudioStreamPlayer = _players[id]
		if p.playing:
			p.stop()
		p.volume_db = -80.0
		_weights[id] = 0.0


func duck(value: bool) -> void:
	ducked = value


## Switch target cue with smooth equal-power crossfade; beat-matched pairs preserve exact bar phase.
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
		if prev != &"" and _players.has(prev) and SYNC_GROUP.get(prev, &"") != &"" and SYNC_GROUP.get(prev, &"") == SYNC_GROUP.get(target, &""):
			var prev_p: AudioStreamPlayer = _players[prev]
			if prev_p.playing:
				var st_len := next_p.stream.get_length() if next_p.stream != null else 0.0
				offset = fposmod(prev_p.get_playback_position(), st_len) if st_len > 0.0 else 0.0
		next_p.volume_db = -80.0
		next_p.play(offset)


## Driven once per frame from PalaceLevel.tick() using real_dt so fades keep gliding during pause / dialogues / cutscenes.
func update_for(lv: PalaceLevel, real_dt: float) -> void:
	if not playing:
		return
	var dt := clampf(real_dt, 0.0001, 0.05)

	# 1. Pick the cue and crossfade speed for the current mission beat
	var want_cue: StringName = &"quay"
	var fade := 1.6
	var out_fade := false
	var st := lv._stage

	if st == "end" or (lv.ending != null and lv.ending.on) or (lv.mech != null and (lv.mech.mode == &"dying" or lv.mech.mode == &"dead")):
		# Keep the mech explosion & the little alien's begging dialogue dry; swell off_air only as Prog walks away
		if lv.ending != null and lv.ending.phase == &"walk":
			want_cue = &"off_air"
			fade = 2.0
		elif lv.ending != null and lv.ending.phase == &"out":
			want_cue = &"off_air"
			fade = 1.0
			out_fade = true
		else:
			want_cue = &""
			fade = 1.5
	elif st == "boss":
		if lv.mech != null and (lv.mech.bare or lv.mech.act >= 3):
			want_cue = &"boss_b"
			fade = 1.4
		else:
			want_cue = &"boss_a"
			fade = 0.9
	elif st == "crane" or (lv.finale != null and lv.finale.on):
		# No music in the crane ride or suicide / rant / drop-pod cutscene so the dry humor lands clean
		want_cue = &""
		fade = 2.2
	elif st == "slab" or st == "hoist" or st == "top":
		want_cue = &"siege"
		fade = 2.0
	elif st == "scaffold" or st == "steel" or st == "bundle" or (st == "gate" and lv.flags.get("ran", false)):
		want_cue = &"climb"
		fade = 1.4
	else:
		want_cue = &"quay"
		fade = 1.6

	set_cue(want_cue, fade)

	# 2. Contextual ducking & subtle low-pass warmth (pauses, dialogues, weapon wheel, boss impact beats)
	var want_duck := 1.0
	var want_lp := 20000.0
	if ducked or Game.paused:
		want_duck = 0.22
		want_lp = 1450.0
	elif Game.dialogue.on:
		want_duck = 0.48
		want_lp = 8500.0
	elif Game.wheel != null and Game.wheel.is_open:
		want_duck = 0.55
		want_lp = 4200.0
	elif lv.mech != null and lv.mech.beat != &"":
		want_duck = 0.68
		want_lp = 6500.0

	var duck_tc := 0.12 if want_duck < _duck_k else 0.35
	_duck_k += (want_duck - _duck_k) * (1.0 - exp(-dt / duck_tc))
	_lp_hz += (want_lp - _lp_hz) * (1.0 - exp(-dt / 0.22))
	if _lp != null:
		_lp.cutoff_hz = _lp_hz

	var master_tgt := 0.0 if out_fade else 1.0
	var master_rate := (1.0 / 0.85) if out_fade else (1.0 / 1.2)
	_master_k = move_toward(_master_k, master_tgt, dt * master_rate)

	# 3. Equal-power crossfade across all cues; stop dormant players once faded to zero
	var step := dt / _fade_dur
	var base := volume * BASE_GAIN * _duck_k * _master_k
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
