extends RefCounted
## The sounds any first fight may play, whoever is in it, loaded on a worker thread while the game starts up.
## Every rendered take is its own small file and opening one takes about 15 ms on the project's drive, whatever its size: a first shot, hit or death that loaded its own takes stalled the frame 60-150 ms (2026-11-24).
## Config asks for them in _init, the first code of the game to run: the main thread then spends many seconds compiling scripts, and the takes load beside it. Game.enter_level waits for the last of them
## (Sfx.fight_ready), so none is ever loaded in play. Everything else in the bank follows in the background as before (Sfx._warm_tick).
## No class_name on purpose: Config preloads it by path, and it must not pull in Sfx (and through it the whole game) that early.

const DIR := "res://assets/sfx/synth/"
## What a key of the bank starts with: the guns and their reloads, hits and blasts, the stock robots and drones, the player, the menus a fight opens (the wheel).
const PREFIXES: Array[String] = [
	"pistol", "deagle", "shotgun", "rifle", "smg", "rocket", "sniper", "legacy_", "dual_silenced", "swarm.", "brass", "lock", "empty", "equip.", "rl.",
	"flail", "saw", "arc", "yoke", "bellows", "well", "loop.",
	"hit", "kill", "explode", "clang", "bolt", "plasma", "robot", "babble.", "alertBeep", "stagger", "chime", "wind.", "swing", "melee", "zap", "droneCall", "respawn", "step",
	"whoosh", "punchHit", "slam", "land", "foot.", "pain", "playerHurt", "playerDie", "clip.prog", "clip.flail", "clip.weapon", "shield", "lowHealth", "pickup", "deny", "menu.", "hum.",
]
## Never part of a fight: the last to load in the background.
const LAST: Array[String] = ["ad.", "amb.", "vend", "storm.", "veh", "mech", "clip.", "dogSyl", "splash", "stroke"]

static var asked := PackedStringArray()      # takes asked for and not collected yet


static func is_fight(key: String) -> bool:
	for p in PREFIXES:
		if key.begins_with(p):
			return true
	return false


static func is_last(key: String) -> bool:
	for p in LAST:
		if key.begins_with(p):
			return true
	return false


static func path(key: String, take: int) -> String:
	return DIR + key + "_" + str(take) + ".wav"


## Start loading them (nothing without a window: a headless check plays no sound and should not wait for any).
static func request() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for key: String in SfxBank.BANK:
		if is_fight(key):
			for i in int(SfxBank.BANK[key].n):
				var p := path(key, i)
				if ResourceLoader.load_threaded_request(p, "AudioStreamWAV") == OK:
					asked.append(p)


static func busy() -> bool:
	for i in range(asked.size() - 1, -1, -1):      # (they load in the order they were asked for: the last one answers first)
		if ResourceLoader.load_threaded_get_status(asked[i]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return true
	return false
