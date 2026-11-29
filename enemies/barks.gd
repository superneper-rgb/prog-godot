class_name Barks
extends RefCounted
## The robots' spoken lines (JS class Barks): who may talk right now. Per-robot cooldowns, a global gap, a limited number of voices, and a quieter line
## never talks over a more important one. It only decides; the sound and the subtitle hang off the `bark` event.
## A line in a pool is a String (babbled, its length guessed from the text) or a recorded line, a Dictionary {id, text, dur, env} (the FOINT site crew,
## FointGoonVoices: its id is the clip Sfx.speak plays, dur the clip's length, env its loudness for the jaw at ENV_RATE frames a second, "a" silent .. "z" loud).

const BARKS := {
	"pain": ["OW. PROCESSING OW.", "CHASSIS BREACH!", "NOT THE PAINT!", "HYDRAULICS LEAKING", "THAT WAS MY GOOD ARM", "FAULT 0x2F: OUCH", "I WAS JUST PATROLLING", "REPORTING THIS TO MANAGEMENT", "SPARE PARTS DO NOT GROW ON TREES", "WARNING: RUDE", "SENSOR ARRAY RINGING", "MY WARRANTY!"],
	"die": ["SHUTTING... DOWN...", "TELL MY... SPARE PARTS...", "NO MORE... UPDATES...", "POWER... LOSS...", "BACKUP... NOT FOUND..."],
	"alert": ["HOSTILE!", "INTRUDER ON THE GRID!", "CONTACT!", "ALL UNITS: TROUBLE", "DETECTED. UNFORTUNATELY.", "SOMEONE IS IN TROUBLE"],
}
const BARK_PRIO := {"die": 3, "pain": 2, "mind": 2, "summon": 2, "alert": 1, "shoot": 1, "mate": 2, "reload": 1, "move": 1, "alarm": 2}
const ENV_RATE := 25.0                 # a recorded line's env frames a second (tools/crew_voice/cut.py writes them)
const VOICED_PITCH := 2.0 / 3.0       # Sfx.speak plays a clip at 0.9 + pitch * 0.15: a recording plays at its own speed


class Active:
	var r: Robot
	var end := 0.0
	var prio := 0
	var kind := ""
	var start := 0.0
	var env := ""                      # a recorded line's loudness (see the header); "" for a babbled one


var E: Enemies
var t := 0.0
var active: Array[Active] = []
var last_start := -9.0
var recent: PackedStringArray = []


func _init(en: Enemies) -> void:
	E = en


func update(dt: float) -> void:
	t += dt
	_drop_ended()


func _drop_ended() -> void:
	for i in range(active.size() - 1, -1, -1):
		if not (active[i].end > t):
			active.remove_at(i)


## A bark of this enemy is being spoken right now (a view opens its mouth).
func is_talking(r: Robot) -> bool:
	for a: Variant in active:
		if a.r == r:
			return true
	return false


func say(r: Robot, kind: String) -> bool:
	var P: Player = E.P
	if P == null or r.mute:                                                       # r.mute: the prophet's meat followers only squelch
		return false
	if U.hyp(r.x - P.x, r.z - P.z) > AI.voice_range:                              # nobody would hear it
		return false
	if kind != "die" and r.bark_cd > 0.0:                                         # per-robot cooldown
		return false
	if t - last_start < 0.22:                                                     # global minimum gap
		return false
	_drop_ended()
	var pr: int = BARK_PRIO.get(kind, 0)
	if active.size() >= maxi(1, int(Config.ai_max_voices)):
		var low: Active = null
		for a in active:
			if low == null or a.prio < low.prio or (a.prio == low.prio and a.end < low.end):
				low = a
		if low == null or low.prio >= pr:                                         # global limit: a quieter line never talks over a more important one
			return false
		active.erase(low)
		E.push({"t": "bark_cut", "id": low.r.id})
	var own: Variant = r.bark_set.get(kind) if not r.bark_set.is_empty() else null          # some enemies (the gray alien) bring their own lines
	var fallback: Variant = BARKS.get(kind)      # (a bark only some enemies have, such as a goon's "shoot": the others simply say nothing)
	if own == null and fallback == null:
		return false
	var pool: Array = own if own != null else fallback
	var k := 0
	var tries := 0
	while true:
		k = int(randf() * pool.size())
		tries += 1
		if not (tries < 8 and (recent.has(_heard(pool, kind, k)) or r.last_line == kind + str(k))):
			break
	recent.append(_heard(pool, kind, k))
	if recent.size() > 4:
		recent.remove_at(0)
	r.last_line = kind + str(k)
	var line: Variant = pool[k]
	if line is Dictionary:
		_speak(r, kind, line, String((line as Dictionary).id), true)
	else:
		_speak(r, kind, {"text": line}, ("alien_" if not r.bark_set.is_empty() else "") + kind + str(k), true)
	if kind == "pain":
		r.bark_cd = 3.2 + randf() * 1.5
	elif kind == "alert":
		r.bark_cd = 8.0
	elif kind == "die":
		r.bark_cd = 0.0
	else:
		r.bark_cd = 4.0 + randf() * 4.0
	return true


## What the room last heard, for not saying it again soon: a recording by its clip (two crewmen's first alert lines are different lines), a babbled line by its kind and index.
static func _heard(pool: Array, kind: String, k: int) -> String:
	var line: Variant = pool[k]
	return String((line as Dictionary).id) if line is Dictionary else kind + str(k)


## A scripted line (a level's cue, not the AI's): said now whatever the cooldowns, the gap and the voice limit; his own line, if he is talking, is cut.
## line: a recorded line (see the header) with its "kind" (the jaw opens wider on a shout). sound false: only the jaw moves (the caller plays the recording, as a talk does).
func say_now(r: Robot, line: Dictionary, sound := true) -> void:
	_drop_ended()
	for i in range(active.size() - 1, -1, -1):
		if active[i].r == r:
			active.remove_at(i)
			if sound:
				E.push({"t": "bark_cut", "id": r.id})
	var kind := String(line.get("kind", "alert"))
	_speak(r, kind, line, String(line.get("id", "")), sound)
	r.bark_cd = maxf(r.bark_cd, float(line.get("dur", 1.0)) + 1.0)      # the AI does not talk over it


## The line is said: it holds a voice for its length (the jaw moves while it does) and, with sound, the bark event plays it with its subtitle.
## line: {text} for a babbled line, a recorded line otherwise; key: the recording Sfx.speak looks for.
func _speak(r: Robot, kind: String, line: Dictionary, key: String, sound: bool) -> void:
	var text := String(line.text)
	var voiced := line.has("env")
	var dur := float(line.dur) if voiced else clampf(0.4 + text.length() * 0.055, 0.7, 2.8)
	var a := Active.new()
	a.r = r
	a.start = t
	a.end = t + dur
	a.prio = BARK_PRIO.get(kind, 0)
	a.kind = kind
	a.env = String(line.env) if voiced else ""
	active.append(a)
	last_start = t
	if not sound:
		return
	E.push({"t": "bark", "id": r.id, "num": r.num, "key": key, "text": text, "dur": dur, "kind": kind, "pitch": VOICED_PITCH if voiced else r.voice,
		"x": r.x, "y": r.y + 1.7 * (r.h / AI.h if r.h != 0.0 else 1.0), "z": r.z, "name": r.name, "speech": r.speech})
