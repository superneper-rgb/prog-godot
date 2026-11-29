class_name LtAudio
extends RefCounted
## THE LITTLE TABLE voice PA & sympathetic-reality SFX cues.
## Plays Morb & Pincher Gemini TTS lines and chunks subtitles to <= 76 chars per beat.

const VOICE_DIR := "res://assets/little_table/voice/"
const SND_BELL := preload("res://assets/sfx/grind/fx/jackpot.wav")
const SND_SMASH := preload("res://assets/sfx/grind/fx/smash.wav")
const SND_RUMBLE := preload("res://assets/sfx/grind/fx/door_rumble.wav")
const SND_POWERUP := preload("res://assets/sfx/grind/fx/powerup.wav")
const SND_SHATTER := preload("res://assets/sfx/warehouse/boss-purge.mp3")
const SND_POLE := preload("res://assets/sfx/warehouse/arena-gate.mp3")

var _streams: Dictionary = {}
var _queue: Array[Dictionary] = []
var _sub_beats: Array[Dictionary] = []
var _busy_t := 0.0
var _sub_t := 0.0
var _said: Dictionary = {}


func load_all() -> void:
	for k: String in [
		"morb_welcome", "morb_bridge", "morb_titan", "morb_figurine",
		"morb_pincher", "morb_seal_hint", "morb_victory",
		"pincher_giggle", "pincher_squeak",
	]:
		var p := VOICE_DIR + k + ".wav"
		if ResourceLoader.exists(p):
			_streams[k] = ResourceLoader.load(p)


func reset_history() -> void:
	_said.clear()
	_queue.clear()
	_sub_beats.clear()
	_busy_t = 0.0
	_sub_t = 0.0
	if Game.hud != null:
		Game.hud.subtitles_clear()


func announce(speaker: String, key: String, text: String, once: bool = true) -> void:
	if once and _said.has(key):
		return
	_said[key] = true
	var st: AudioStream = _streams.get(key)
	var dur := st.get_length() if st != null else maxf(2.6, float(text.length()) * 0.055)
	_queue.append({"speaker": speaker, "key": key, "text": text, "stream": st, "dur": dur})


func update(dt: float) -> void:
	if not _sub_beats.is_empty():
		_sub_t -= dt
		if _sub_t <= 0.0:
			_show_next_beat()
	if _busy_t > 0.0:
		_busy_t = maxf(0.0, _busy_t - dt)
		return
	if _queue.is_empty():
		return
	var item: Dictionary = _queue.pop_front()
	var st: AudioStream = item["stream"]
	if st != null and Game.sfx != null:
		Game.sfx.clip(st, {"gain": 0.94, "voice": true})
	var dur := float(item["dur"])
	_enqueue_beats(String(item["speaker"]), String(item["text"]), dur)
	_busy_t = dur + 0.35


func _enqueue_beats(speaker: String, text: String, total_dur: float) -> void:
	_sub_beats.clear()
	var chunks := _wrap_chunks(text, 76)
	var total_chars := 0
	for c in chunks:
		total_chars += maxi(1, c.length())
	for c in chunks:
		var d := total_dur * (float(maxi(1, c.length())) / float(maxi(1, total_chars)))
		_sub_beats.append({"speaker": speaker, "text": c, "dur": maxf(1.5, d)})
	_show_next_beat()


func _show_next_beat() -> void:
	if _sub_beats.is_empty():
		return
	var b: Dictionary = _sub_beats.pop_front()
	_sub_t = float(b["dur"])
	if Game.hud != null:
		Game.hud.subtitles_clear()
		Game.hud.subtitle({"name": String(b["speaker"]), "text": String(b["text"]), "dur": _sub_t})


static func _wrap_chunks(text: String, limit: int) -> PackedStringArray:
	var words := text.split(" ", false)
	var out := PackedStringArray()
	var cur := ""
	for w in words:
		if cur == "":
			cur = w
		elif cur.length() + 1 + w.length() <= limit:
			cur += " " + w
		else:
			out.append(cur)
			cur = w
	if cur != "":
		out.append(cur)
	return out


func cue(st: AudioStream, pos: Vector3, gain: float = 0.85, range_m: float = 65.0, rate: float = 1.0) -> void:
	if st == null or Game.sfx == null:
		return
	Game.sfx.clip_at(st, pos.x, pos.y, pos.z, {"gain": gain, "range": range_m, "rate": rate})
