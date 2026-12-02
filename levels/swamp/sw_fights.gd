class_name SwFights
extends Node
## The swamp's fights (levels/swamp/swamp_level.gd): each crystal site has its guard, authored as squads that come in from a side you can see (wading up out of the pools, dropping
## out of the canopy), one squad at a time with a breath between, each bigger than the last you are likely to have met (memory: encounter-design-bar). The plants: Snapstilts (fodder,
## enemies/snapstilt.gd), Whirligigs (the air, enemies/whirligig.gd), Blisterbloats drifting in the extra-glowy hollow (enemies/blister_bloat.gd, kind "spore") and the Crystal-back
## (enemies/crystalback.gd, kind "crystalback"), the serpent that comes up out of its pool and burns a beam after you, and spills the crystals off its back when it dies. (Until 2026-11-30
## the Briar Dervish had that part, coming up out of the ground in bramble rings; the user took it out of the swamp and kept it for elsewhere.)
## A site wakes when you come near and its crystals are not all taken; it is done when everything it sent is dead. Nothing respawns. (THE LOOP below: since 2026-11-29 its guards stand there first.)
## THE BALANCE (2026-11-28, the user: "make the encounters revolve around a similar balance" to Ratchet & Clank 2's Tabora). Tabora has three natives: spitting dune crawlers (a ground
## pack, short range, coming in numbers), mutant sandflies travelling with them (small fliers that make you look up), and desert dune monsters hiding under the sand that burst out when
## you come near, hover and sweep a beam, and drop a crystal (about a third of its crystals come from them). Here: the Snapstilts are the pack, the Whirligigs fly with them (nearly every
## squad past the first is mixed, two or three stilts to a flier), and the Crystal-back is the one that bursts up and sweeps a beam: eight lairs, three crystals each.
## The Blisterbloats stay what they were, the hazard drifting in the two extra-glowy floors (Glowhollow, the Glowmere), with a mixed squad to finish the site.

## A squad: when it comes (after the site wakes, or when the squad before is down to `left`), what, and from where.
## A lair lists its Crystal-back's crystals in "ores" (spilled together when it dies) and its pool's radius in "pool"; its "r" is the bank: step onto it and it comes up.
const SITES := [
	{"id": "path", "at": Vector2(-11.0, -36.0), "r": 18.0, "ores": [], "squads": [
		{"after": 0.0, "units": [["snapstilt", -20.0, -30.0], ["snapstilt", -2.0, -42.0]]}]},                         # the first two: across the shallows either side of the causeway (stilts alone: the one lesson)
	{"id": "knee", "at": Vector2(28.0, -30.0), "r": 22.0, "ores": ["knee_a", "knee_b"], "squads": [
		{"after": 0.0, "units": [["snapstilt", 18.0, -16.0], ["snapstilt", 40.0, -36.0], ["snapstilt", 38.0, -18.0], ["whirligig", 16.0, -40.0]]},      # (the first flier: with the pack)
		{"left": 1, "units": [["snapstilt", 44.0, -26.0], ["snapstilt", 30.0, -44.0], ["whirligig", 28.0, -18.0]]}]},
	{"id": "glow", "at": Vector2(-58.0, -40.0), "r": 20.0, "ores": ["glow_a", "glow_b"], "squads": [
		{"after": 0.0, "units": [["spore", -62.0, -44.0], ["spore", -52.0, -34.0], ["spore", -56.0, -48.0], ["spore", -66.0, -36.0], ["spore", -50.0, -44.0]]},
		{"left": 2, "units": [["snapstilt", -44.0, -50.0], ["snapstilt", -70.0, -46.0], ["whirligig", -64.0, -26.0]]}]},
	{"id": "stones", "at": Vector2(46.0, 38.0), "r": 24.0, "ores": ["stones_a", "stones_b", "stones_c"], "squads": [
		{"after": 0.0, "units": [["snapstilt", 32.0, 46.0], ["snapstilt", 60.0, 30.0], ["snapstilt", 54.0, 54.0], ["whirligig", 36.0, 26.0]]},
		{"left": 2, "units": [["whirligig", 46.0, 52.0], ["whirligig", 40.0, 24.0], ["snapstilt", 62.0, 42.0], ["snapstilt", 30.0, 36.0]]},
		{"left": 1, "units": [["snapstilt", 46.0, 60.0], ["snapstilt", 60.0, 22.0], ["snapstilt", 28.0, 44.0], ["whirligig", 56.0, 44.0]]}]},
	{"id": "cypress", "at": Vector2(66.0, 2.0), "r": 14.0, "ores": ["cypress_top"], "above": 3.5, "squads": [
		{"after": 0.0, "units": [["whirligig", 60.0, 8.0], ["whirligig", 72.0, -4.0]]}]},
	{"id": "lair_ring", "at": Vector2(-8.0, 52.0), "r": 21.0, "pool": 12.0, "ores": ["lair_ring_1", "lair_ring_2", "lair_ring_3"], "squads": [      # between the village and the lookout (the Bramble Ring: the Dervish's until 2026-11-30)
		{"after": 0.0, "units": [["crystalback", -8.0, 52.0]]},
		{"after": 9.0, "units": [["snapstilt", -1.2, 68.1], ["whirligig", -14.8, 35.9]]},
		{"boss_below": 0.5, "units": [["snapstilt", 9.2, 55.0], ["snapstilt", -25.2, 49.0]]}]},
	# ---- 2026-11-28: the rest of the swamp ----
	{"id": "reeds", "at": Vector2(4.0, 6.0), "r": 16.0, "ores": ["reeds_a", "reeds_b", "reeds_c"], "squads": [
		{"after": 0.0, "units": [["snapstilt", -8.0, 14.0], ["snapstilt", 16.0, -2.0], ["whirligig", 4.0, 20.0]]},     # (they wade up out of the shallows either side of the reeds)
		{"left": 1, "units": [["snapstilt", 14.0, 16.0], ["snapstilt", -6.0, -4.0], ["whirligig", 18.0, 8.0]]}]},
	{"id": "drowned", "at": Vector2(24.0, 58.0), "r": 16.0, "ores": ["drowned_a", "drowned_b"], "squads": [
		{"after": 0.0, "units": [["snapstilt", 18.0, 62.0], ["snapstilt", 30.0, 54.0], ["snapstilt", 24.0, 66.0], ["snapstilt", 22.0, 50.0]]},      # (up out of the pool itself)
		{"left": 1, "units": [["snapstilt", 34.0, 60.0], ["whirligig", 14.0, 58.0], ["whirligig", 26.0, 70.0]]}]},
	{"id": "lair_e", "at": Vector2(74.0, 20.0), "r": 18.0, "pool": 10.0, "ores": ["lair_e_1", "lair_e_2", "lair_e_3"], "squads": [
		{"after": 0.0, "units": [["crystalback", 74.0, 20.0]]},
		{"after": 9.0, "units": [["snapstilt", 88.9, 24.1], ["snapstilt", 59.1, 15.9]]},
		{"boss_below": 0.5, "units": [["whirligig", 85.6, 9.7]]}]},
	{"id": "fen", "at": Vector2(78.0, -44.0), "r": 14.0, "ores": ["fen_a", "fen_b"], "squads": [
		{"after": 0.0, "units": [["snapstilt", 70.0, -36.0], ["snapstilt", 84.0, -52.0], ["snapstilt", 70.0, -52.0], ["whirligig", 80.0, -32.0]]}]},
	{"id": "glowmere", "at": Vector2(60.0, 92.0), "r": 18.0, "ores": ["glowmere_a", "glowmere_b", "glowmere_c"], "squads": [
		{"after": 0.0, "units": [["spore", 56.0, 86.0], ["spore", 64.0, 90.0], ["spore", 58.0, 98.0], ["spore", 66.0, 98.0], ["spore", 52.0, 94.0], ["spore", 62.0, 84.0]]},
		{"left": 3, "units": [["snapstilt", 48.0, 92.0], ["snapstilt", 72.0, 88.0], ["snapstilt", 60.0, 106.0], ["whirligig", 60.0, 80.0]]}]},
	{"id": "ship", "at": Vector2(24.0, 102.0), "r": 22.0, "ores": ["ship_a", "ship_b", "ship_c"], "squads": [      # (the biggest pack and the most fliers: the ship is the swamp's centre)
		{"after": 0.0, "units": [["snapstilt", 10.0, 92.0], ["snapstilt", 38.0, 112.0], ["snapstilt", 36.0, 92.0], ["whirligig", 24.0, 116.0]]},
		{"left": 1, "units": [["snapstilt", 12.0, 112.0], ["snapstilt", 40.0, 100.0], ["snapstilt", 20.0, 88.0], ["whirligig", 8.0, 102.0], ["whirligig", 36.0, 118.0]]},
		{"left": 1, "units": [["snapstilt", 30.0, 86.0], ["snapstilt", 10.0, 96.0], ["snapstilt", 38.0, 106.0], ["snapstilt", 18.0, 116.0], ["whirligig", 24.0, 88.0], ["whirligig", 40.0, 96.0]]}]},
	{"id": "lair_n", "at": Vector2(54.0, 112.0), "r": 18.0, "pool": 10.0, "ores": ["lair_n_1", "lair_n_2", "lair_n_3"], "squads": [
		{"after": 0.0, "units": [["crystalback", 54.0, 112.0]]},
		{"after": 9.0, "units": [["snapstilt", 66.5, 102.9], ["whirligig", 41.5, 121.1]]},
		{"boss_below": 0.5, "units": [["whirligig", 53.1, 96.5], ["snapstilt", 54.9, 127.5]]}]},
	{"id": "lair_w", "at": Vector2(-62.0, 68.0), "r": 18.0, "pool": 10.0, "ores": ["lair_w_1", "lair_w_2", "lair_w_3"], "squads": [
		{"after": 0.0, "units": [["crystalback", -62.0, 68.0]]},
		{"after": 9.0, "units": [["snapstilt", -49.9, 77.6], ["whirligig", -74.1, 58.4]]}]},
	{"id": "lair_s", "at": Vector2(-46.0, -80.0), "r": 17.0, "pool": 9.5, "ores": ["lair_s_1", "lair_s_2", "lair_s_3"], "squads": [
		{"after": 0.0, "units": [["crystalback", -46.0, -80.0]]},
		{"after": 9.0, "units": [["snapstilt", -41.0, -94.1], ["snapstilt", -51.0, -65.9]]},
		{"boss_below": 0.5, "units": [["whirligig", -55.2, -91.9]]}]},
	{"id": "mother", "at": Vector2(-10.0, 100.0), "r": 15.0, "ores": ["mother_a", "mother_b", "mother_c"], "squads": [
		{"after": 0.0, "units": [["snapstilt", -24.0, 96.0], ["snapstilt", 4.0, 96.0], ["snapstilt", -14.0, 86.0], ["whirligig", -4.0, 112.0]]},
		{"left": 1, "units": [["snapstilt", 2.0, 110.0], ["snapstilt", -22.0, 104.0], ["whirligig", -12.0, 88.0], ["whirligig", 6.0, 100.0]]}]},
	{"id": "lone_east", "at": Vector2(78.0, 80.0), "r": 10.0, "ores": ["lone_east"], "squads": [
		{"after": 0.0, "units": [["snapstilt", 70.0, 86.0], ["whirligig", 82.0, 72.0]]}]},
	{"id": "lone_north", "at": Vector2(40.0, 130.0), "r": 10.0, "ores": ["lone_north"], "squads": [
		{"after": 0.0, "units": [["snapstilt", 32.0, 124.0], ["snapstilt", 48.0, 136.0], ["whirligig", 40.0, 140.0]]}]},
]

## THE LOOP (2026-11-29, the user: "match the enemy encounters surrounding crystals", "a quality gameplay loop ... it needs GOOD feel"). As on Tabora, the guards are already there:
##   1 SEEN    a site's first squad stands round its deposit before you arrive (put out when you come within WAKE_R, in the mist and the dark): Snapstilts wading their beat,
##             Whirligigs idling over the crystals' glow (the swamp's plants feed on it, which is why they never leave it). You pick how you go in.
##   2 STIRRED it wakes when one of them sees you (and calls the rest), when one is hurt, when you walk into the site or the deposit is struck. Then they come all at once.
##   3 MORE    its other squads arrive where you can watch them come: a Snapstilt bubbles up and climbs out of the water or the mud (RISE, ~2 s from the first bubble),
##             a Whirligig comes down out of the canopy at full whine (DROP). Never out of thin air.
##   4 CLEAR   the last one down: the deposit rings and its glow swells, and what it holds is yours. A kill holds the frame for a beat (KILL_STOP), a big one longer.
## Nothing respawns: a site you clear stays clear (swFight_<id>). A site you leave before it wakes takes its guards back in (SLEEP_R) and puts them out again when you return.
## CALMER (2026-12-01, the user: the plants "were supposed to be around the crystals but they incessantly track you ... endlessly popping up", let me "enjoy the atmosphere"):
##   - they keep to their crystals: walk LEASH metres past a site's edge and its plants give up and go back to their posts (Snapstilts had no leash at all and ran faster than Prog);
##   - only the guard you see is the fight: the squads after it (MORE) are no longer sent, so nothing comes up out of the water or the canopy, and a lair is the Crystal-back alone;
##   - what you kill stays dead: a site you walk away from keeps its losses (until 12-01 a fight left behind started over with every plant back), and a pack's alarm stays in its own site.
const MORE := false                # send a site's squads after its guard (the 11-29 loop's step 3); the squads stay in the tables in case some come back
const LEASH := 10.0                # metres past a site's edge (its "r") before its plants give up on you
const WAKE_R := 85.0               # (115 at first: with the swamp's sites this close together, 60+ plants stood about at once and the frame went over 16 ms)
const SLEEP_R := 120.0
const GIVE_UP_R := 170.0           # a lair's fight left behind this far: its Crystal-back goes back under, whole again
const BUBBLE_T := 1.0              # the bubbling before a Snapstilt comes up
const DROP_H := 19.0               # how high over its hover a Whirligig starts coming down
const KILL_STOP := 0.05            # seconds of held frame when one dies (real time)
const BIG_STOP := 0.16             # ... when a Crystal-back does

class Site:
	var d: Dictionary
	var awake := false
	var done := false
	var out := false                  # its guards are standing there (not awake yet)
	var t := 0.0
	var next := 0                     # the next squad to send
	var squads: Array = []            # per squad sent: [Robot]
	var boss: Robot = null
	var dropped := false
	var pending: Array = []           # Snapstilts on their way up: [seconds of bubbling left, x, z, squad index]
	var bub_t := 0.0
	var unit: Dictionary = {}         # robot id -> its index in the guard squad
	var killed: Dictionary = {}       # guard index -> true: dead, and stays dead

var lv: SwampLevel
var sites: Array[Site] = []
var _stop_until := 0               # usec: the frame is held until then
var _stopping := false
var _seen_dead: Dictionary = {}    # robot id -> true: kills already counted for the held frame
var _tells: Dictionary = {}        # lair site id -> the glow drifting under its water while its Crystal-back lives (you can see a lair from a long way off)
var _tell_t := 0.0


func _init(level: SwampLevel) -> void:
	lv = level
	name = "Fights"
	for d: Dictionary in SITES + SwRegions.SITES:      # (2026-11-29: the new regions' fields)
		var s := Site.new()
		s.d = d
		sites.append(s)
		if d.has("pool"):
			_tells[d["id"]] = FxBeam.disc(CrystalbackView.PINK)


func _taken_all(s: Site) -> bool:
	var ores: Array = s.d["ores"]
	if ores.is_empty():
		return Game.story_get("swFight_" + String(s.d["id"]))
	for o: String in ores:
		if not lv.crystals.all_taken(o):
			return false
	return true


## the site's first squad stands guard (not at a lair: the Crystal-back is under the water until you come in)
func _has_guard(s: Site) -> bool:
	var first: Array = (s.d["squads"] as Array)[0]["units"]
	for u: Array in first:
		if u[0] == "crystalback" or u[0] == "dervish":
			return false
	return true


func update(dt: float) -> void:
	_hold()
	var P := Game.player
	if lv.crash.on:
		return
	_lair_tells(dt, P)
	for s: Site in sites:
		if s.done:
			continue
		var c: Vector2 = s.d["at"]
		var dist := Vector2(P.x - c.x, P.z - c.y).length()
		if not s.awake:
			if _taken_all(s):
				continue
			if not s.out and dist < WAKE_R and _has_guard(s):
				_put_out(s)
			elif s.out and dist > SLEEP_R:
				_take_in(s)
			var shot := s.out and _count_kills(s)      # (a guard picked off wakes the rest)
			if s.out and _guard_gone(s):
				_clear(s, c)
				continue
			if dist > float(s.d["r"]) + LEASH:      # past its ground: one that noticed you, or was shot from out here, goes back to its post
				if s.out:
					_settle(s)
				continue
			var near := dist < float(s.d["r"]) and P.y > float(s.d.get("above", -99.0))
			if near or shot or (s.out and _stirred(s)) or lv.crystals.struck(s.d["ores"]):
				_wake(s)
			else:
				continue
		if s.boss != null or s.d.has("pool"):
			if dist > GIVE_UP_R:
				_give_up(s)
				continue
		elif dist > float(s.d["r"]) + LEASH:
			_settle(s)
			continue
		s.t += dt
		_send(s)
		_bubble(s, dt)
		_boss(s)
		_count_kills(s)
		if s.next >= _squad_n(s) and s.pending.is_empty() and _alive(s) == 0 and (s.boss == null or s.dropped):
			_clear(s, c)


func _clear(s: Site, c: Vector2) -> void:
	s.done = true
	Game.story_set("swFight_" + String(s.d["id"]))
	lv.crystals.site_clear(s.d["ores"], Vector3(c.x, lv.ground.ground_y(c.x, c.y), c.y))


## how many of a site's squads are sent (MORE off: the guard, or a lair's Crystal-back, alone)
func _squad_n(s: Site) -> int:
	return (s.d["squads"] as Array).size() if MORE else 1


## every guard of a site that puts its guard out is dead (killed while it slept, or over several visits)
func _guard_gone(s: Site) -> bool:
	if not _has_guard(s) or MORE and (s.d["squads"] as Array).size() > 1:
		return false
	return s.killed.size() >= ((s.d["squads"] as Array)[0]["units"] as Array).size()


## you have left the site's ground: its plants stop hunting you and go back to their posts, and it sleeps until you come back in (what died stays dead)
func _settle(s: Site) -> void:
	s.awake = false
	s.pending = []
	for sq: Array in s.squads:
		for r: Robot in sq:
			if not is_instance_valid(r) or r.dead or r.gone or r is BlisterBloat:
				continue
			if r.state == &"idle" or r.state == &"return":
				continue
			r.known = null
			r.slot = &""
			r.set_(&"return")
			var W := r as Whirligig
			if W != null:
				W.lock_on = false
				W.mv = &""


## the lairs not yet cleared: a pink glow drifting slowly under the water, and now and then a ring of bubbles over it
func _lair_tells(dt: float, P: Player) -> void:
	_tell_t -= dt
	var puff := _tell_t <= 0.0
	if puff:
		_tell_t = 1.3
	var now := Time.get_ticks_msec() * 0.001
	for s: Site in sites:
		var m: MeshInstance3D = _tells.get(s.d["id"])
		if m == null:
			continue
		var c: Vector2 = s.d["at"]
		var dist := Vector2(P.x - c.x, P.z - c.y).length()
		if s.done or s.awake or dist > 140.0 or _taken_all(s):
			m.visible = false
			continue
		var k := float(s.d["at"].x) * 0.37
		var wr := _swim_r(s) * 0.7
		var at := Vector3(c.x + sin(now * 0.21 + k) * wr, SwGround.WATER_Y, c.y + cos(now * 0.17 + k * 1.3) * wr)
		FxBeam.place_puddle(m, at + Vector3(0.0, 0.04, 0.0), 4.2 + 0.6 * sin(now * 1.3 + k), 0.8 + 0.15 * sin(now * 2.1 + k))      # (flat on the water: a camera-facing glow was cut in half by it)
		if puff and dist < 70.0 and Game.fx != null:
			Game.fx.ripple(at.x, SwGround.WATER_Y, at.z, 1.4, 1.4, 0.18)
			Game.fx._spray(3, at.x, at.z, SwGround.WATER_Y, 0.8, 0.3, 0.4)


# ---- guards ------------------------------------------------------------------------------------------------------------------------------------------------------------------

func _put_out(s: Site) -> void:
	s.out = true
	var made: Array = []
	s.unit = {}
	var units: Array = (s.d["squads"] as Array)[0]["units"]
	for i in units.size():
		if s.killed.has(i):      # (killed on an earlier visit: stays dead)
			continue
		var u: Array = units[i]
		var r := _spawn(String(u[0]), float(u[1]), float(u[2]), s, &"guard")
		if r != null:
			made.append(r)
			s.unit[r.id] = i
	s.squads = [made]
	s.next = 1


func _take_in(s: Site) -> void:
	s.out = false
	for sq: Array in s.squads:
		for r: Robot in sq:
			if is_instance_valid(r) and not r.dead:
				Game.despawn_enemy(r)
	s.squads = []
	s.next = 0


## a fight walked away from: what is left of it goes back in, and the site is as it was (its kills are not kept: it puts its guard out again when you come back)
func _give_up(s: Site) -> void:
	for sq: Array in s.squads:
		for r: Robot in sq:
			if is_instance_valid(r) and not r.dead and not r.gone:
				Game.despawn_enemy(r)
	if s.boss != null and is_instance_valid(s.boss) and not s.boss.dead:
		Game.despawn_enemy(s.boss)
	s.boss = null
	s.dropped = false
	s.squads = []
	s.pending = []
	s.next = 0
	s.awake = false
	s.out = false
	s.t = 0.0


## one of the guards knows (a hurt one knows too: Robot.hurt alerts it). A kill is _count_kills' news; a hurt or dead one no longer stirs the site for ever (12-01: it went straight back to hunting you).
func _stirred(s: Site) -> bool:
	for sq: Array in s.squads:
		for r: Robot in sq:
			if not is_instance_valid(r) or r.gone or r.dead:
				continue
			if r.state != &"idle" and r.state != &"return":
				return true
	return false


func _wake(s: Site) -> void:
	s.awake = true
	s.t = 0.0
	var P := Game.player
	for sq: Array in s.squads:
		for r: Robot in sq:
			if not is_instance_valid(r) or r.dead or r.gone:
				continue
			if r is BlisterBloat:      # (the bloats only drift: they need no telling)
				continue
			if r is Snapstilt:
				(r as Snapstilt).wake(false)
			elif r.state == &"idle" or r.state == &"return":
				r._know(P.x, P.z)
				r.seen_t = 0.0
				r.alert_why = "called"
				r.set_(&"alert")


# ---- the squads after ----------------------------------------------------------------------------------------------------------------------------------------------------

func _alive(s: Site) -> int:
	var n := 0
	for sq: Array in s.squads:
		for r: Robot in sq:
			if is_instance_valid(r) and not r.dead and not r.gone:
				n += 1
	return n


func _alive_in(sq: Array) -> int:
	var n := 0
	for r: Robot in sq:
		if is_instance_valid(r) and not r.dead and not r.gone:
			n += 1
	return n


func _send(s: Site) -> void:
	var list: Array = s.d["squads"]
	if s.next >= _squad_n(s):
		return
	var q: Dictionary = list[s.next]
	var go := false
	if q.has("after"):
		go = s.t >= float(q["after"])
	if q.has("left") and not s.squads.is_empty():
		go = _alive_in(s.squads[s.squads.size() - 1]) <= int(q["left"]) and s.pending.is_empty()
	if q.has("boss_below"):
		go = s.boss != null and not s.boss.dead and s.boss.hp / s.boss.max < float(q["boss_below"])
	if not go:
		return
	var made: Array = []
	var first := s.next == 0      # (a lair's first squad is its Crystal-back, sent when you walk in)
	for u: Array in q["units"]:
		var kind := String(u[0])
		if kind == "snapstilt" and not first:
			s.pending.append([BUBBLE_T + randf_range(0.0, 0.5), float(u[1]), float(u[2]), s.squads.size()])
			continue
		var r := _spawn(kind, float(u[1]), float(u[2]), s, &"drop" if kind == "whirligig" and not first else &"now")
		if r != null:
			made.append(r)
	s.squads.append(made)
	s.next += 1


## the bubbling where a Snapstilt is coming up, then up it comes
func _bubble(s: Site, dt: float) -> void:
	if s.pending.is_empty():
		return
	s.bub_t -= dt
	var puff := s.bub_t <= 0.0
	if puff:
		s.bub_t = 0.14
	var keep: Array = []
	for p: Array in s.pending:
		p[0] = float(p[0]) - dt
		var x: float = p[1]
		var z: float = p[2]
		var gy := lv.ground.ground_y(x, z)
		var wet := gy < SwGround.WATER_Y - 0.05
		var top := SwGround.WATER_Y if wet else gy
		if float(p[0]) > 0.0:
			if puff and Game.fx != null:
				var k := 1.0 - float(p[0]) / BUBBLE_T
				var j := Vector2(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5))
				if wet:
					Game.fx.ripple(x + j.x, top, z + j.y, 0.5 + 0.9 * k, 0.7, 0.25 + 0.2 * k)
					Game.fx._spray(2 + int(4.0 * k), x + j.x, z + j.y, top, 0.8 + 1.6 * k, 0.25, 0.4)
				else:
					Game.fx.dust(Vector3(x + j.x, top + 0.05, z + j.y), 2 + int(3.0 * k), 0.6)
			keep.append(p)
			continue
		var r := _spawn("snapstilt", x, z, s, &"rise")
		if r != null:
			(s.squads[int(p[3])] as Array).append(r)
		if Game.fx != null:
			if wet:
				Game.fx._spray(26, x, z, top, 5.5, 1.4, 0.8)
				Game.fx.ripple(x, top, z, 2.8, 1.0, 0.35)
			else:
				Game.fx.dust(Vector3(x, top + 0.1, z), 14, 1.6)
		Game.sfx.play_at("splash" if wet else "land", x, top + 0.5, z, {"range": 45.0, "k": 0.7})
	s.pending = keep


func _spawn(kind: String, x: float, z: float, s: Site, how: StringName) -> Robot:
	var P := Game.player
	var gy := lv.ground.ground_y(x, z)
	var y := gy      # (a Snapstilt stands on the pool's floor and is told where the surface is)
	if kind == "whirligig" or kind == "spore":
		y = maxf(gy, SwGround.WATER_Y) + 4.0
	var o := {"kind": kind, "no_respawn": true}
	if kind == "snapstilt":
		o["water_y"] = SwGround.WATER_Y
	if kind == "crystalback":
		y = SwGround.WATER_Y
		o["water_y"] = SwGround.WATER_Y
		o["pool_r"] = _swim_r(s)
	var c: Vector2 = s.d["at"]
	var face := atan2(P.x - x, P.z - z) if how != &"guard" else atan2(c.x - x, c.y - z) + randf_range(-1.2, 1.2)
	var r := Game.spawn_enemy({"x": x, "y": y, "z": z, "yaw": face}, o)
	if r == null:
		return null
	r.zone = {"x": c.x, "z": c.y, "leash": float(s.d["r"]) + 14.0}
	if kind == "crystalback":
		var g := r as Crystalback
		if g != null:
			r.zone = {"x": c.x, "z": c.y, "leash": _swim_r(s), "swim": _swim_r(s)}
			g.ground_y = lv.ground.ground_y
			g.look_yaw = face
		s.boss = r
		return r
	match how:
		&"guard":
			pass      # standing its post: it finds you itself (or is told)
		&"rise":
			(r as Snapstilt).rise = Snapstilt.RISE_T
		&"drop":
			var W := r as Whirligig
			if W != null:
				W.y += DROP_H
				W.dropping = true
		_:
			if kind != "spore":
				r._know(P.x, P.z)
				r.seen_t = 0.0
				r.alert_why = "called"
				r.set_(&"alert")
	return r


## how far from its pool's middle a Crystal-back swims (the pool's flat deep floor: sw_ground.gd LAIRS)
func _swim_r(s: Site) -> float:
	return maxf(2.5, float(s.d.get("pool", 10.0)) - SwGround.LAIR_EDGE + 0.5)


func _boss(s: Site) -> void:
	if s.boss == null or s.dropped:
		return
	var g := s.boss as Crystalback
	if g != null and g.dead and g.dead_t > 2.6:      # (fallen across the water by now: crystalback_view.gd)
		s.dropped = true
		for id: String in s.d["ores"]:      # (its three crystals, spilled together where its head came down: crystals.drop spreads them)
			lv.crystals.drop(id, g.spill_at())


## the Crystal-back while it lives (for the boss bar and the music)
func boss_alive() -> Crystalback:
	for s: Site in sites:
		if s.boss != null and not s.boss.dead and s.awake:
			return s.boss as Crystalback
	return null


# ---- the held frame ----------------------------------------------------------------------------------------------------------------------------------------------------------

## the frame held for each new kill; a guard's death is kept (Site.killed). True when one died this frame.
func _count_kills(s: Site) -> bool:
	var any := false
	for sq: Array in s.squads:
		for r: Robot in sq:
			if not is_instance_valid(r) or not r.dead or _seen_dead.has(r.id):
				continue
			_seen_dead[r.id] = true
			any = true
			if s.unit.has(r.id):
				s.killed[s.unit[r.id]] = true
			var big := r is Crystalback
			_stop_until = maxi(_stop_until, Time.get_ticks_usec() + int((BIG_STOP if big else KILL_STOP) * 1e6))
			if Game.fx != null:
				Game.fx.shake = maxf(Game.fx.shake, 0.5 if big else 0.14)
	return any


## a kill holds the frame for a beat (real time: Game.time_scale near nothing, then back)
func _hold() -> void:
	if Time.get_ticks_usec() < _stop_until:
		if not _stopping and Game.time_scale == 1.0:
			_stopping = true
			Game.time_scale = 0.04
	elif _stopping:
		_stopping = false
		Game.time_scale = 1.0


func _exit_tree() -> void:
	if _stopping:
		Game.time_scale = 1.0
