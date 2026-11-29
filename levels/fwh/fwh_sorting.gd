extends FwhSection
## FOINT WAREHOUSE, SORTING: where FOINT decides what you get, and whether. A tower in the middle of a hall of black-green iron reads every parcel and sends it down one of four chutes (GOLD, STANDARD, LATE, and the one
## that ends in a furnace, LOST). You come in high, on a gallery over the whole floor, with the way on lit across from you. The second fight, twice the first: robots along the mezzanine and on the floor, a drone
## out of a ceiling tube here and there (aim up), a pair of spiders out of a wall vent (hammer fist), and the best mix of them out of the door you need.

const X0 := 82.0
const X1 := 138.0
const Z0 := -10.0
const Z1 := 46.0
const G := 8.5                 # the gallery and the mezzanine
const F := 3.0                 # the floor
const CEIL := 26.0
const TOWER := Vector3(112.0, 0.0, 18.0)
const DAIS := 4.2
const LIP := 15.0              # the drone tubes' ends
const TUBES: Array[Vector2] = [Vector2(101.0, 2.0), Vector2(126.0, 6.0), Vector2(99.0, 35.0), Vector2(126.0, 31.0)]

var d_mez: FwhDoors.Door       # mezzanine, north wall
var d_under: FwhDoors.Door     # floor, under the mezzanine
var d_east: FwhDoors.Door      # floor, east wall
var d_south: FwhDoors.Door     # floor, south wall
var d_exit: FwhDoors.Door      # the way on
var vents: Array[FwhDoors.Door] = []
var tubes: Array[FwhDoors.Door] = []

var fight: FwhFight
var phase := 0                 # 0 quiet, then the squad it is at (1, 2 the mezzanine; 3 the floor; 4 the dais; 5 the crossfire; 6 the door), 7 done
var _in_t := 0.0
var _head: Node3D
var _qa: FwhClerk
var _mm: Array[MultiMesh] = []
var _slide_t := 0.0


## Everything small that stands in the room, one line each (FwhProps): delete or change a line and restart.
const PROPS: Array = [
	["crate_cream", 94.0, 3.0, 31.5, 0.0, 1.6],
	["crate_teal_s", 104.6, 3.0, 35.85, 0.0, 1.5],
	["crate_red_s", 104.6, 3.0, 37.15, 0.0, 1.5],
	["crate_red_s", 120.35, 3.0, 30.0, 90.0, 1.5],
	["crate_cream_s", 121.65, 3.0, 30.0, 90.0, 1.5],
	["crate_cream", 130.0, 3.0, 38.6, 90.0, 1.4],
	["crate_teal", 130.0, 4.4, 38.6, 0.0, 1.4],
	["crate_teal_s", 132.6, 3.0, 13.35, 0.0, 1.6],
	["crate_cream_s", 132.6, 3.0, 14.65, 0.0, 1.6],
	["crate_cream_s", 123.35, 3.0, 0.5, 90.0, 1.5],
	["crate_teal_s", 124.65, 3.0, 0.5, 90.0, 1.5],
	["crate_teal", 108.0, 3.0, 4.0, 0.0, 1.6],
	["crate_red_s", 115.35, 3.0, 2.6, 90.0, 1.4],
	["crate_cream_s", 116.65, 3.0, 2.6, 90.0, 1.4],
	["crate_cream_s", 94.5, 3.0, 3.35, 0.0, 1.6],
	["crate_teal_s", 94.5, 3.0, 4.65, 0.0, 1.6],
	["crate_teal", 101.0, 3.0, -6.8, 90.0, 1.6],
	["crate_cream", 134.6, 3.0, 26.8, 0.0, 1.6],
	["crate_teal_s", 95.35, 3.0, 38.0, 90.0, 1.4],
	["crate_red_s", 96.65, 3.0, 38.0, 90.0, 1.4],
	["crate_red", 94.0, 8.5, -7.6, 0.0, 1.6],
	["crate_cream_s", 105.35, 8.5, -4.2, 90.0, 1.4],
	["crate_teal_s", 106.65, 8.5, -4.2, 90.0, 1.4],
	["crate_teal", 119.0, 8.5, -8.2, 0.0, 1.6],
	["crate_cream_s", 86.95, 8.5, -7.6, 90.0, 1.4],
	["crate_teal_s", 88.25, 8.5, -7.6, 90.0, 1.4],
	["crate_cream_s", 86.95, 9.9, -7.6, 90.0, 1.4],
	["crate_teal_s", 88.25, 9.9, -7.6, 90.0, 1.4],
	["crate_teal", 105.4, 4.2, 11.4, 0.0, 1.4],
	["crate_red", 118.6, 4.2, 11.4, 90.0, 1.4],
	["crate_cream", 105.4, 4.2, 24.6, 0.0, 1.4],
	["crate_teal", 118.6, 4.2, 24.6, 90.0, 1.4],
	["bin_yellow", 98.0, 8.5, -7.4, 0.0, 2.2],
	["bin_teal", 134.0, 3.0, 22.0, 0.0, 2.6],
	["bin_orange", 102.0, 3.0, 42.4, 0.0, 2.6],
	["carpet", 101.3, 8.5, -7.4, 0.0, 0.0],
	["arch", 129.0, 3.0, 18.0, 0.0, 0.0],
	["arch", 98.0, 3.0, 20.0, 0.0, 0.0],
	["poster_lookup", 89.2, 8.5, 11.0, -90.0, 0.0],
	["poster_pound", 89.2, 8.5, 24.0, -90.0, 0.0],
]


## The four chutes as curves (tools/fwh/art_sorting.py has the same numbers): tower, two control points, the bin.
static func chutes() -> Array:
	var out: Array = []
	for e: Array in [[Vector3(98.0, 11.4, -7.4), 0.55], [Vector3(134.0, 6.2, 22.0), -0.5], [Vector3(102.0, 6.2, 42.4), 0.5], [Vector3(126.0, 7.6, 43.6), -0.55]]:
		var end: Vector3 = e[0]
		var d := Vector3(end.x - TOWER.x, 0.0, end.z - TOWER.z).normalized()
		var s := d.rotated(Vector3.UP, float(e[1]))
		out.append([TOWER + d * 4.4 + Vector3(0.0, 16.0, 0.0), TOWER + s * 12.0 + Vector3(0.0, 14.6, 0.0), end - d * 5.0 + Vector3(0.0, 2.0, 0.0), end])
	return out


func _init(p_lv: FwhLevel) -> void:
	super(p_lv, "Sorting")


func build() -> void:
	lay.zone = "sorting"
	var t := 0.8
	# ---- the hall. West: the way in, up on the gallery
	lay.box("wall", X0 - t, X0, F - 1.0, CEIL, Z0, 15.0)
	lay.box("wall", X0 - t, X0, F - 1.0, G, 15.0, 21.0)
	lay.box("wall", X0 - t, X0, G + 6.0, CEIL, 15.0, 21.0)
	lay.box("wall", X0 - t, X0, F - 1.0, CEIL, 21.0, Z1)
	lay.slab("floor", 78.0, X0, 15.0, 21.0, G, 1.0, {"id": "pass"})
	lay.box("wall", 78.8, X0 - t, G, G + 6.0, 14.2, 15.0, {"id": "pass"})
	lay.box("wall", 78.8, X0 - t, G, G + 6.0, 21.0, 21.8, {"id": "pass"})
	lay.box("ceiling", 78.8, X0 - t, G + 6.0, G + 6.8, 14.2, 21.8, {"id": "pass"})
	# east: a shutter, a vent, the way on
	lay.box("wall", X1, X1 + t, F - 1.0, CEIL, Z0, -0.2)
	lay.box("wall", X1, X1 + t, F + 4.4, CEIL, -0.2, 4.2)
	lay.box("wall", X1, X1 + t, F - 1.0, CEIL, 4.2, 14.8)
	lay.box("wall", X1, X1 + t, F + 1.3, CEIL, 14.8, 17.2)
	lay.box("wall", X1, X1 + t, F - 1.0, CEIL, 17.2, 31.0)
	lay.box("wall", X1, X1 + t, F + 6.0, CEIL, 31.0, 37.0)
	lay.box("wall", X1, X1 + t, F - 1.0, CEIL, 37.0, Z1)
	# north: one shutter over the other
	lay.box("wall", X0 - t, 109.8, F - 1.0, CEIL, Z0 - t, Z0)
	lay.box("wall", 109.8, 114.2, F + 4.4, G, Z0 - t, Z0)
	lay.box("wall", 109.8, 114.2, G + 4.4, CEIL, Z0 - t, Z0)
	lay.box("wall", 114.2, X1 + t, F - 1.0, CEIL, Z0 - t, Z0)
	# south: a shutter
	lay.box("wall", X0 - t, 92.8, F - 1.0, CEIL, Z1, Z1 + t)
	lay.box("wall", 92.8, 97.2, F + 4.4, CEIL, Z1, Z1 + t)
	lay.box("wall", 97.2, X1 + t, F - 1.0, CEIL, Z1, Z1 + t)
	lay.box("ceiling", X0 - t, X1 + t, CEIL, CEIL + 1.0, Z0 - t, Z1 + t)
	# ---- floors
	lay.slab("floor", X0, X1, Z0, Z1, F, 1.0, {"id": "main"})
	lay.slab("deck", X0, 90.0, Z0, 26.0, G, 0.8, {"id": "gallery"})
	lay.slab("deck", 90.0, 122.0, Z0, -3.0, G, 0.8, {"id": "mezz"})
	lay.ramp("ramp", 122.0, 135.0, Z0, -3.0, F, G, "-x", 0.8, {"id": "mezz"})
	lay.ramp("ramp", X0, 90.0, 26.0, 39.0, F, G, "-z", 0.8, {"id": "way"})
	# under the gallery it is solid, two vents in its face
	lay.box("wall", X0, 90.0, F, G - 0.8, Z0, 6.8, {"id": "plinth"})
	lay.box("wall", X0, 90.0, F + 1.3, G - 0.8, 6.8, 9.2, {"id": "plinth"})
	lay.box("wall", X0, 90.0, F, G - 0.8, 9.2, 18.8, {"id": "plinth"})
	lay.box("wall", X0, 90.0, F + 1.3, G - 0.8, 18.8, 21.2, {"id": "plinth"})
	lay.box("wall", X0, 90.0, F, G - 0.8, 21.2, 26.0, {"id": "plinth"})
	for x: float in [96.0, 104.0, 120.0]:
		lay.box("column", x - 0.6, x + 0.6, F, G - 0.8, -4.2, -3.0, {"id": "mezz"})
	# rails
	lay.rail(Vector3(90.0, G, -3.0), Vector3(90.0, G, 26.0))
	lay.rail(Vector3(90.0, G, -3.1), Vector3(122.0, G, -3.1))
	lay.rail(Vector3(90.0, G, 26.0), Vector3(90.0, F, 39.0))
	lay.rail(Vector3(122.0, G, -3.1), Vector3(135.0, F, -3.1))
	# ---- the dais, the tower on it
	lay.slab("deck", 104.0, 120.0, 10.0, 26.0, DAIS, 1.4, {"id": "dais"})
	lay.ramp("ramp", 101.0, 104.0, 15.0, 21.0, F, DAIS, "+x", 0.2, {"id": "dais"})
	lay.ramp("ramp", 120.0, 123.0, 15.0, 21.0, F, DAIS, "-x", 0.2, {"id": "dais"})
	lv.world.add({"kind": "disc", "cx": TOWER.x, "cz": TOWER.z, "r": 4.2, "bottom": F, "top": CEIL, "tag": "tower"})
	# the bins the chutes end in
	lay.box("machine", 121.0, 131.0, F, F + 6.4, 42.0, Z1, {"id": "lost"})
	# ---- the booth
	lay.box("booth", 108.0, 118.0, F, F + 3.4, 41.0, Z1, {"id": "qa"})
	# ---- sorting lines: low conveyors, cover you can ride
	lv.belt(Vector3(129.0, F + 0.9, 8.0), Vector3(129.0, F + 0.9, 28.0), 1.8, 1.4, {"id": "line", "legs": F})
	lv.belt(Vector3(98.0, F + 0.9, 30.0), Vector3(98.0, F + 0.9, 10.0), 1.8, 1.4, {"id": "line", "legs": F})
	# ---- the way out
	lay.slab("floor", X1, 146.0, 31.0, 37.0, F, 1.0, {"id": "pass2"})
	lay.box("wall", X1 + t, 146.0, F, F + 6.0, 30.2, 31.0, {"id": "pass2"})
	lay.box("wall", X1 + t, 146.0, F, F + 6.0, 37.0, 37.8, {"id": "pass2"})
	lay.box("ceiling", X1 + t, 146.0, F + 6.0, F + 6.8, 30.2, 37.8, {"id": "pass2"})
	# ---- the doors
	d_mez = doors.door("sort_mez", Vector3(112.0, G, Z0), Vector3.BACK, node, {"near": 48.0, "storey": 9.0})
	d_under = doors.door("sort_under", Vector3(112.0, F, Z0), Vector3.BACK, node, {"near": 30.0})
	d_east = doors.door("sort_e", Vector3(X1, F, 2.0), Vector3.LEFT, node, {"near": 30.0})
	d_south = doors.door("sort_s", Vector3(95.0, F, Z1), Vector3.FORWARD, node, {"near": 26.0})
	d_exit = doors.door("sort_exit", Vector3(X1, F, 34.0), Vector3.LEFT, node, {"w": 6.0, "h": 6.0, "depth": 4.6, "exit": true, "near": 32.0})
	for d: FwhDoors.Door in [d_mez, d_under, d_east, d_south]:
		alcove(d)
		lv.curtains.add(d.pos - d.face * 4.2, d.face, d.w, d.h, Color(0.16, 0.012, 0.006))
	lv.curtains.add(Vector3(145.6, F, 34.0), Vector3.LEFT, 6.0, 6.0, Color(0.055, 0.02, 0.011), Color(0.07, 0.10, 0.15))
	lv.curtains.add(Vector3(79.6, G, 18.0), Vector3.LEFT, 6.0, 6.0, Color(0.08, 0.12, 0.18), Color(0.09, 0.07, 0.18))
	for v: Array in [[Vector3(90.0, F, 8.0), Vector3.RIGHT], [Vector3(90.0, F, 20.0), Vector3.RIGHT], [Vector3(X1, F, 16.0), Vector3.LEFT]]:
		vents.append(doors.door("sort_v%d" % vents.size(), v[0], v[1], node, {"kind": "vent", "near": 24.0}))
	lay.guard(X1 + 3.8, X1 + 4.2, F, F + 1.5, 14.6, 17.4, "void")
	for p in TUBES:
		tubes.append(doors.door("sort_t%d" % tubes.size(), Vector3(p.x, LIP, p.y), Vector3.DOWN, node, {"kind": "tube", "near": 60.0}))
	FwhProps.build(lv, node, "sorting", PROPS)
	_squads()
	mach.pad(X0 + 0.5, 89.5, 12.0, 24.0, G, 0.0, {"x": 84.5, "y": G + 0.05, "z": 18.0, "yaw": PI * 0.5})
	# ---- what moves
	_head = lv.art.model("sorter_head", node)
	_head.position = Vector3(TOWER.x, 12.2, TOWER.z)
	for nm: String in ["parcel_a", "parcel_b", "parcel_c"]:
		_mm.append(lv.art.many(nm, 8, node))
	for k in 4:
		var start := float(k) * 5.0
		lv.parcel(["parcel_a", "parcel_b", "parcel_c", "parcel_a"][k], Vector3(1.2, 0.9, 1.2), Vector3(129.0, F + 0.9, 8.0), node, func(tt: float) -> Vector3: return Vector3(0.0, 0.0, fposmod(tt * 1.4 + start, 20.0)))
		lv.parcel(["parcel_c", "parcel_a", "parcel_b", "parcel_c"][k], Vector3(1.2, 0.9, 1.2), Vector3(98.0, F + 0.9, 30.0), node, func(tt: float) -> Vector3: return Vector3(0.0, 0.0, -fposmod(tt * 1.4 + start + 2.0, 20.0)))
	# ---- quality assurance
	FwhClerk.pane(node, Vector3(113.0, F + 2.1, 41.06), Vector3.FORWARD, 9.6, 1.7)
	_qa = FwhClerk.new(lv, node, "cyclops", Vector3(113.0, F + 0.5, 43.3), PI, ["q_lost", "q_lost2", "q_gold", "q_lost"], ["q_lost", "q_shoot", "q_lost2", "q_you"], 1.15)
	lv.lamp(Vector3(113.0, F + 2.8, 43.0), Color(1.0, 0.95, 0.85), 2.2, 7.0, node)
	# ---- lamps for whoever fights here
	var pale := Color(0.86, 0.93, 1.0)
	for p: Array in [[86.0, 13.5, -5.0], [86.0, 13.5, 7.0], [86.0, 13.5, 19.0], [100.0, 13.5, -6.0], [114.0, 13.5, -6.0], [94.0, 9.0, 34.0], [94.0, 9.0, 14.0], [104.0, 10.0, 30.0], [120.0, 10.0, 30.0], [132.0, 9.5, 34.0], [132.0, 9.5, 18.0],
			[130.0, 9.5, 4.0], [112.0, 9.5, 5.0], [100.0, 9.5, 5.0], [96.0, 9.0, 42.0], [113.0, 9.0, 38.0]]:
		lv.lamp(Vector3(float(p[0]), float(p[1]), float(p[2])), pale, 2.3, 13.0, node)
	for p: Array in [[106.0, 6.6, 18.0], [118.0, 6.6, 18.0], [112.0, 6.6, 12.0], [112.0, 6.6, 24.0]]:
		lv.lamp(Vector3(float(p[0]), float(p[1]), float(p[2])), Color(0.45, 0.80, 0.95), 1.6, 8.0, node)
	for x: float in [94.0, 108.0, 117.0]:
		lv.lamp(Vector3(x, F + 3.6, -6.6), Color(1.0, 0.8, 0.5), 1.6, 8.0, node)
	lv.lamp(Vector3(126.0, F + 3.0, 40.6), Color(1.0, 0.42, 0.12), 3.0, 11.0, node)
	lv.lamp(Vector3(X1 - 2.6, F + 3.4, 34.0), Color(0.42, 0.82, 1.0), 2.0, 11.0, node)
	lv.lamp(Vector3(142.0, F + 4.4, 34.0), Color(0.95, 0.8, 0.68), 1.6, 9.0, node)
	for b: Array in [[82.6, G + 5.0, -2.0], [X1 - 0.6, F + 6.0, 10.0], [X1 - 0.6, F + 6.0, 26.0], [104.0, F + 6.2, Z1 - 0.6], [100.0, F + 4.0, -9.4], [86.4, F + 3.4, 45.4]]:
		beacon(Vector3(float(b[0]), float(b[1]), float(b[2])))
	lv.plate(Vector3(89.2 - 0.07, G + 0.46, 11.0), Vector2(-1, 0), "shoot")
	lv.plate(Vector3(89.2 - 0.07, G + 0.46, 24.0), Vector2(-1, 0), "slam")


func navs() -> Array[FwhNav]:
	return [FwhNav.new(lv.world, 82.0, 140.0, -10.0, 46.0, 2.5, 9.0)]


func _crew() -> void:
	doors.spawn("worker_jack", Vector3(92.4, F, 12.0), 0.0, {"work": {"mode": "carry", "a": [92.6, 0.0], "b": [92.6, 24.0]}})
	doors.spawn("worker_jack", Vector3(125.4, F, 34.0), PI * 0.5, {"work": {"mode": "carry", "a": [110.0, 38.4], "b": [128.0, 34.6]}})
	doors.spawn("worker_bumper", Vector3(110.0, F, 7.0), PI * 0.5, {"work": {"mode": "push", "a": [98.0, 7.4], "b": [122.0, 7.4]}})
	doors.spawn("worker_bumper", Vector3(126.0, F, 20.0), 0.0, {"work": {"mode": "push", "a": [125.6, 6.0], "b": [125.6, 28.0]}})
	doors.spawn("worker_bumper", Vector3(96.0, G, -5.6), PI * 0.5, {"work": {"mode": "push", "a": [93.0, -5.4], "b": [116.0, -5.4]}})


func reset() -> void:
	phase = 0
	_in_t = 0.0
	lv.alarm = false
	doors.clear()
	fight.reset()
	doors.hover = 4.6
	doors.hover_floor = F
	Config.ai_shot_slots = 3
	Config.ai_melee_slots = 2
	_crew()


func _low(P: Player) -> bool:
	return P.y < F + 3.2


## Six squads, each a mix: robots do the fighting, spiders come in pairs, a drone at a time makes him look up. On the gallery, along the mezzanine; then on the floor, each from further in than the last (and
## a pair of spiders from behind), and the door he needs last.
func _squads() -> void:
	fight = FwhFight.new(doors)
	fight.squad("mezz_a", [[d_mez, ["robot", "robot", "robot", "robot", "robot"], 0.6], [tubes[0], ["drone"], 3.2]], {"rest": 0.0, "cue": func() -> void:
		lv.alarm = true
		lv.snd.alarm()})
	fight.squad("mezz_b", [[d_mez, ["robot", "robot", "robot"], 0.6], [tubes[2], ["drone"], 1.6]], {"after": 2, "skip": _low})
	# (once he is out on the floor: at the ramp's foot they pinned him in the corner)
	fight.squad("floor", [[d_south, ["robot", "robot", "robot", "robot", "robot"], 0.5], [vents[1], ["spider", "spider"], 2.6]], {"after": 5, "rest": 0.3, "when": func(P: Player) -> bool: return _low(P) and P.x > 91.0, "cue": func() -> void:
		_wake_all(Game.player)
		lv.snd.say("h_crawl")})
	fight.squad("dais", [[d_under, ["robot", "robot", "robot", "robot", "robot"], 0.5], [tubes[1], ["drone"], 2.2], [vents[0], ["spider", "spider"], 5.0]], {"after": 3, "when": func(P: Player) -> bool: return _low(P)})
	fight.squad("cross", [[d_east, ["robot", "robot", "robot", "robot"], 0.5], [tubes[3], ["drone"], 2.0], [d_south, ["robot", "robot", "robot"], 4.0]], {"after": 3, "rest": 1.6, "when": func(P: Player) -> bool: return _low(P)})
	fight.squad("last", [[d_exit, ["robot", "robot", "robot", "robot", "robot", "robot", "robot", "robot"], 1.0], [vents[2], ["spider", "spider", "spider"], 3.4], [tubes[1], ["drone"], 5.0], [tubes[3], ["drone"], 7.4]], {"after": 2, "rest": 2.0})


func _wake_all(P: Player) -> void:
	for r in doors.bots:
		if r is WorkerBot and not r.dead and U.hyp(r.x - P.x, r.z - P.z) < 46.0:
			(r as WorkerBot).wake()


func tick(dt: float, P: Player) -> void:
	alarm_tick("sorting", dt)
	if lv.zone == "sorting":
		_head.rotation.y += dt * (0.5 + 1.1 * _pulse)
		_slide(dt)
	_qa.tick(dt, P, lv.zone == "sorting" and P != null and P.x > 88.0)
	if P == null or P.dead or lv.bo.cur().get("id", "") != "sorting":
		return
	if phase == 0:
		if P.x > 83.5:
			_in_t += dt
		if (_in_t > 1.2 and P.x > 86.0) or _in_t > 4.0 or _low(P):
			fight.start(0)
			phase = 1
			_wake_all(P)
		return
	fight.tick(dt, P)
	if phase == 6 and d_exit.opened:
		lv.snd.say("h_sdoor")
	if phase < 7:
		phase = fight.at
		if fight.last_down():
			phase = 7
			lv.alarm = false


## Parcels sliding down the chutes.
func _slide(dt: float) -> void:
	_slide_t += dt
	var cs := chutes()
	for m in 3:
		for i in 8:
			var c: Array = cs[i % 4]
			var u := fposmod(_slide_t * 0.22 + float(i) * 0.137 + float(m) * 0.31, 1.0)
			u = u * u * 0.35 + u * 0.65
			var a: Vector3 = c[0]
			var b: Vector3 = c[1]
			var d: Vector3 = c[2]
			var e: Vector3 = c[3]
			var at := a.bezier_interpolate(b, d, e, u)
			var to := a.bezier_derivative(b, d, e, u).normalized()
			_mm[m].set_instance_transform(i, Transform3D(Basis.looking_at(-to, Vector3.UP).scaled(Vector3.ONE * 0.8), at + Vector3(0.0, 0.05, 0.0)))


func stages(bo: Blockout) -> void:
	bo.stage({"id": "sorting", "name": "SORTING", "spawn": {"x": 84.0, "y": G + 0.05, "z": 18.0, "yaw": PI * 0.5},
		"on_enter": func(_b: Blockout, _o: Dictionary) -> void:
			lv.section("Roof").call(&"ensure_open")
			lv.snd.hush()
			reset()
			(lv.section("Parcel").get(&"d_sorting") as FwhDoors.Door).opened = true
			lv.snd.say("h_sort"),
		"objectives": [
			{"id": "down", "kind": "custom", "text": "Down to the sorting floor", "at": [86.0, F, 40.0], "radius": 3.0, "guide": false,
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return P.y < F + 2.0 and P.grounded},
			{"id": "exit", "kind": "custom", "text": "Get to the Machine Hall", "at": [X1, F, 34.0], "radius": 3.0, "guide": false, "spawn": {"x": 86.0, "y": F + 0.05, "z": 40.6, "yaw": PI * 0.5},
				"on_start": func(_b: Blockout, o: Dictionary) -> void:
					if o.get("retry", false):
						reset()
						fight.start(0)
						fight.at = 2             # (down on the floor: the mezzanine's squads are behind him)
						doors.drop_bots()
						_crew()
						fight.t = 9.0
						phase = 2,
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return P.x > X1 + 3.0 and P.z > 30.0},
		]})


func seen(z: String, cam: Vector3) -> void:
	var par := (lv.section("Parcel").get(&"d_sorting") as FwhDoors.Door).open_f > 0.0
	var on := z == "sorting" or (z == "parcel" and par) or (z == "machine" and d_exit.open_f > 0.0 and cam.x < 172.0 and cam.z < 46.0)
	lv.art.show_zone("sorting", on)
	node.visible = on


func outside_at(cam: Vector3) -> float:
	if cam.x > X0 - 4.0 and cam.x < X1 + 8.0 and cam.z > Z0 - 1.0 and cam.z < Z1 + 1.0:
		return 0.0
	return -1.0
