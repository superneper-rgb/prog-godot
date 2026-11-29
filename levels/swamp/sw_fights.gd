class_name SwFights
extends Node
## The swamp's fights (levels/swamp/swamp_level.gd): each crystal site has its guard, authored as squads that come in from a side you can see (wading up out of the pools, dropping
## out of the canopy), one squad at a time with a breath between, each bigger than the last you are likely to have met (memory: encounter-design-bar). The plants: Snapstilts (fodder,
## enemies/snapstilt.gd), Whirligigs (the air, enemies/whirligig.gd), Blisterbloats drifting in the extra-glowy hollow (enemies/blister_bloat.gd, kind "spore") and the Briar Dervish
## (enemies/briar_dervish.gd), who comes up out of the ground in the bramble ring and drops a crystal when it dies.
## A site wakes when you come near and its crystals are not all taken; it is done when everything it sent is dead. Nothing respawns.
## THE BALANCE (2026-11-28, the user: "make the encounters revolve around a similar balance" to Ratchet & Clank 2's Tabora). Tabora has three natives: spitting dune crawlers (a ground
## pack, short range, coming in numbers), mutant sandflies travelling with them (small fliers that make you look up), and desert dune monsters hiding under the sand that burst out when
## you come near, hover and sweep a beam, and drop a crystal (about a third of its crystals come from them). Here: the Snapstilts are the pack, the Whirligigs fly with them (nearly every
## squad past the first is mixed, two or three stilts to a flier), and the Briar Dervish is the one that bursts out of the ground: five bramble rings, three crystals each (15 of 44).
## The Blisterbloats stay what they were, the hazard drifting in the two extra-glowy floors (Glowhollow, the Glowmere), with a mixed squad to finish the site.

## A squad: when it comes (after the site wakes, or when the squad before is down to `left`), what, and from where.
## A ring site lists its Dervish's crystals in "ores" (dropped together when it dies).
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
		{"after": 0.0, "units": [["snapstilt", 32.0, 46.0], ["snapstilt", 60.0, 30.0], ["snapstilt", 58.0, 50.0], ["whirligig", 36.0, 26.0]]},
		{"left": 2, "units": [["whirligig", 46.0, 52.0], ["whirligig", 40.0, 24.0], ["snapstilt", 62.0, 42.0], ["snapstilt", 30.0, 36.0]]},
		{"left": 1, "units": [["snapstilt", 46.0, 60.0], ["snapstilt", 60.0, 22.0], ["snapstilt", 28.0, 44.0], ["whirligig", 56.0, 44.0]]}]},
	{"id": "cypress", "at": Vector2(66.0, 2.0), "r": 14.0, "ores": ["cypress_top"], "above": 3.5, "squads": [
		{"after": 0.0, "units": [["whirligig", 60.0, 8.0], ["whirligig", 72.0, -4.0]]}]},
	{"id": "ring", "at": Vector2(-8.0, 52.0), "r": 11.0, "ores": ["ring_dervish", "ring_dervish_2", "ring_dervish_3"], "squads": [
		{"after": 0.0, "units": [["dervish", -8.0, 52.0]]},
		{"after": 6.0, "units": [["snapstilt", -24.0, 44.0], ["snapstilt", 8.0, 62.0], ["whirligig", -20.0, 64.0]]},
		{"boss_below": 0.5, "units": [["snapstilt", 6.0, 42.0], ["snapstilt", -24.0, 56.0], ["whirligig", -8.0, 68.0], ["whirligig", -8.0, 36.0]]}]},
	# ---- 2026-11-28: the rest of the swamp ----
	{"id": "reeds", "at": Vector2(4.0, 6.0), "r": 16.0, "ores": ["reeds_a", "reeds_b", "reeds_c"], "squads": [
		{"after": 0.0, "units": [["snapstilt", -8.0, 14.0], ["snapstilt", 16.0, -2.0], ["whirligig", 4.0, 20.0]]},     # (they wade up out of the shallows either side of the reeds)
		{"left": 1, "units": [["snapstilt", 14.0, 16.0], ["snapstilt", -6.0, -4.0], ["whirligig", 18.0, 8.0]]}]},
	{"id": "drowned", "at": Vector2(24.0, 58.0), "r": 16.0, "ores": ["drowned_a", "drowned_b"], "squads": [
		{"after": 0.0, "units": [["snapstilt", 18.0, 62.0], ["snapstilt", 30.0, 54.0], ["snapstilt", 24.0, 66.0], ["snapstilt", 22.0, 50.0]]},      # (up out of the pool itself)
		{"left": 1, "units": [["snapstilt", 34.0, 60.0], ["whirligig", 14.0, 58.0], ["whirligig", 26.0, 70.0]]}]},
	{"id": "ring_e", "at": Vector2(74.0, 20.0), "r": 10.0, "ores": ["ring_e_1", "ring_e_2", "ring_e_3"], "squads": [
		{"after": 0.0, "units": [["dervish", 74.0, 20.0]]},
		{"after": 6.0, "units": [["snapstilt", 62.0, 14.0], ["snapstilt", 80.0, 30.0], ["whirligig", 70.0, 34.0]]},
		{"boss_below": 0.5, "units": [["snapstilt", 64.0, 28.0], ["whirligig", 82.0, 10.0]]}]},
	{"id": "fen", "at": Vector2(78.0, -44.0), "r": 14.0, "ores": ["fen_a", "fen_b"], "squads": [
		{"after": 0.0, "units": [["snapstilt", 70.0, -36.0], ["snapstilt", 84.0, -52.0], ["snapstilt", 70.0, -52.0], ["whirligig", 80.0, -32.0]]}]},
	{"id": "glowmere", "at": Vector2(60.0, 92.0), "r": 18.0, "ores": ["glowmere_a", "glowmere_b", "glowmere_c"], "squads": [
		{"after": 0.0, "units": [["spore", 56.0, 86.0], ["spore", 64.0, 90.0], ["spore", 58.0, 98.0], ["spore", 66.0, 98.0], ["spore", 52.0, 94.0], ["spore", 62.0, 84.0]]},
		{"left": 3, "units": [["snapstilt", 48.0, 92.0], ["snapstilt", 72.0, 88.0], ["snapstilt", 60.0, 106.0], ["whirligig", 60.0, 80.0]]}]},
	{"id": "ship", "at": Vector2(24.0, 102.0), "r": 22.0, "ores": ["ship_a", "ship_b", "ship_c"], "squads": [      # (the biggest pack and the most fliers: the ship is the swamp's centre)
		{"after": 0.0, "units": [["snapstilt", 10.0, 92.0], ["snapstilt", 38.0, 112.0], ["snapstilt", 36.0, 92.0], ["whirligig", 24.0, 116.0]]},
		{"left": 1, "units": [["snapstilt", 12.0, 112.0], ["snapstilt", 40.0, 100.0], ["snapstilt", 20.0, 88.0], ["whirligig", 8.0, 102.0], ["whirligig", 36.0, 118.0]]},
		{"left": 1, "units": [["snapstilt", 30.0, 86.0], ["snapstilt", 10.0, 96.0], ["snapstilt", 38.0, 106.0], ["snapstilt", 18.0, 116.0], ["whirligig", 24.0, 88.0], ["whirligig", 40.0, 96.0]]}]},
	{"id": "ring_n", "at": Vector2(54.0, 112.0), "r": 10.0, "ores": ["ring_n_1", "ring_n_2", "ring_n_3"], "squads": [
		{"after": 0.0, "units": [["dervish", 54.0, 112.0]]},
		{"after": 6.0, "units": [["snapstilt", 42.0, 118.0], ["snapstilt", 64.0, 104.0], ["snapstilt", 60.0, 122.0], ["whirligig", 48.0, 100.0]]},
		{"boss_below": 0.5, "units": [["whirligig", 66.0, 116.0], ["whirligig", 44.0, 108.0], ["snapstilt", 54.0, 124.0], ["snapstilt", 46.0, 100.0]]}]},
	{"id": "ring_w", "at": Vector2(-62.0, 68.0), "r": 10.0, "ores": ["ring_w_1", "ring_w_2", "ring_w_3"], "squads": [
		{"after": 0.0, "units": [["dervish", -62.0, 68.0]]},
		{"after": 6.0, "units": [["snapstilt", -50.0, 62.0], ["snapstilt", -72.0, 78.0], ["whirligig", -62.0, 82.0], ["whirligig", -74.0, 60.0]]}]},
	{"id": "ring_s", "at": Vector2(-46.0, -80.0), "r": 9.0, "ores": ["ring_s_1", "ring_s_2", "ring_s_3"], "squads": [
		{"after": 0.0, "units": [["dervish", -46.0, -80.0]]},
		{"after": 6.0, "units": [["snapstilt", -34.0, -74.0], ["snapstilt", -56.0, -88.0], ["snapstilt", -54.0, -70.0]]},
		{"boss_below": 0.5, "units": [["whirligig", -40.0, -92.0], ["whirligig", -58.0, -78.0]]}]},
	{"id": "mother", "at": Vector2(-10.0, 100.0), "r": 15.0, "ores": ["mother_a", "mother_b", "mother_c"], "squads": [
		{"after": 0.0, "units": [["snapstilt", -24.0, 96.0], ["snapstilt", 4.0, 96.0], ["snapstilt", -14.0, 86.0], ["whirligig", -4.0, 112.0]]},
		{"left": 1, "units": [["snapstilt", 2.0, 110.0], ["snapstilt", -22.0, 104.0], ["whirligig", -12.0, 88.0], ["whirligig", 6.0, 100.0]]}]},
	{"id": "lone_east", "at": Vector2(78.0, 80.0), "r": 10.0, "ores": ["lone_east"], "squads": [
		{"after": 0.0, "units": [["snapstilt", 70.0, 86.0], ["whirligig", 82.0, 72.0]]}]},
	{"id": "lone_north", "at": Vector2(40.0, 130.0), "r": 10.0, "ores": ["lone_north"], "squads": [
		{"after": 0.0, "units": [["snapstilt", 32.0, 124.0], ["snapstilt", 48.0, 136.0], ["whirligig", 40.0, 140.0]]}]},
]

class Site:
	var d: Dictionary
	var awake := false
	var done := false
	var t := 0.0
	var next := 0                     # the next squad to send
	var squads: Array = []            # per squad sent: [Robot]
	var boss: Robot = null
	var dropped := false

var lv: SwampLevel
var sites: Array[Site] = []


func _init(level: SwampLevel) -> void:
	lv = level
	name = "Fights"
	for d: Dictionary in SITES:
		var s := Site.new()
		s.d = d
		sites.append(s)


func _taken_all(s: Site) -> bool:
	var ores: Array = s.d["ores"]
	if ores.is_empty():
		return Game.story_get("swFight_" + String(s.d["id"]))
	for o: String in ores:
		if not Game.story_get("swCry_" + o):
			return false
	return true


func update(dt: float) -> void:
	var P := Game.player
	if lv.crash.on:
		return
	for s: Site in sites:
		if s.done:
			continue
		var c: Vector2 = s.d["at"]
		var near := Vector2(P.x - c.x, P.z - c.y).length() < float(s.d["r"]) and P.y > float(s.d.get("above", -99.0))
		if not s.awake:
			if near and not _taken_all(s):
				s.awake = true
				s.t = 0.0
			else:
				continue
		s.t += dt
		_send(s)
		_boss(s)
		if s.next >= (s.d["squads"] as Array).size() and _alive(s) == 0 and (s.boss == null or s.dropped):
			s.done = true
			Game.story_set("swFight_" + String(s.d["id"]))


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
	if s.next >= list.size():
		return
	var q: Dictionary = list[s.next]
	var go := false
	if q.has("after"):
		go = s.t >= float(q["after"])
	if q.has("left") and not s.squads.is_empty():
		go = _alive_in(s.squads[s.squads.size() - 1]) <= int(q["left"])
	if q.has("boss_below"):
		go = s.boss != null and not s.boss.dead and s.boss.hp / s.boss.max < float(q["boss_below"])
	if not go:
		return
	var made: Array = []
	for u: Array in q["units"]:
		var r := _spawn(String(u[0]), float(u[1]), float(u[2]), s)
		if r != null:
			made.append(r)
	s.squads.append(made)
	s.next += 1


func _spawn(kind: String, x: float, z: float, s: Site) -> Robot:
	var P := Game.player
	var gy := lv.ground.ground_y(x, z)
	var y := gy      # (a Snapstilt stands on the pool's floor and is told where the surface is)
	if kind == "whirligig" or kind == "spore":
		y = maxf(gy, SwGround.WATER_Y) + 4.0
	var o := {"kind": kind, "no_respawn": true}
	if kind == "snapstilt":
		o["water_y"] = SwGround.WATER_Y
	var r := Game.spawn_enemy({"x": x, "y": y, "z": z, "yaw": atan2(P.x - x, P.z - z)}, o)
	if r == null:
		return null
	var c: Vector2 = s.d["at"]
	r.zone = {"x": c.x, "z": c.y, "leash": float(s.d["r"]) + 14.0}
	if kind == "dervish":
		_dervish_up(r, c)
		s.boss = r
	elif kind != "spore":
		r._know(P.x, P.z)
		r.seen_t = 0.0
		r.alert_why = "called"
		r.set_(&"alert")
	return r


## the Dervish starts under the ring's edge and tunnels to the middle, where it bursts up (its BURROW move, briar_dervish.gd)
func _dervish_up(r: Robot, c: Vector2) -> void:
	var d := r as BriarDervish
	if d == null:
		return
	d.zone = {"x": c.x, "z": c.y, "leash": 12.0}
	var from := c + Vector2(-9.0, -6.0)
	d.x = from.x
	d.z = from.y
	d.bx = from.x
	d.bz = from.y
	d.under = true
	d.burrow_to = c
	d.mv = &"tunnel"
	d.mt = 0.0


func _boss(s: Site) -> void:
	if s.boss == null or s.dropped:
		return
	var d := s.boss as BriarDervish
	if d != null and d.dead and d.dead_t > 2.6:
		s.dropped = true
		for id: String in s.d["ores"]:      # (its three crystals, thrown out together: crystals.drop spreads them)
			lv.crystals.drop(id, Vector3(d.x, lv.ground.ground_y(d.x, d.z) + 1.2, d.z))


## the Dervish while it lives (for the boss bar)
func boss_alive() -> BriarDervish:
	for s: Site in sites:
		if s.boss != null and not s.boss.dead and s.awake:
			return s.boss as BriarDervish
	return null
