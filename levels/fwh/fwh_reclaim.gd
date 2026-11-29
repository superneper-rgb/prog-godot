extends FwhSection
## FOINT WAREHOUSE, RECLAMATION: what comes back is taken apart here. A gallery in, two reclaimers down the middle of the floor with a lane each side and one between them, so there is always a way round; up
## over their tops for whoever leaps. The fourth fight: FOINT's ramming heavies, beaten by not being where they run. The last squad walks out of Containment's door.

const X0 := 36.0
const X1 := 94.4
const Z0 := 140.0
const Z1 := 200.0
const G := -18.0               # the gallery
const F := -22.0               # the floor
const CEIL := 2.0
const LIP := -9.5
const TUBES: Array[Vector2] = [Vector2(58.0, 154.0), Vector2(74.0, 154.0), Vector2(58.0, 186.0), Vector2(74.0, 186.0)]
## Everything small that stands here, one line each (FwhProps): delete or change a line and restart.
const PROPS: Array = [
	["bale_a", 82.0, -22.0, 152.0, 0.0, 1.4],
	["bale_b", 80.2, -22.0, 152.2, 90.0, 1.4],
	["bale_b", 70.0, -22.0, 147.0, 12.0, 1.4],
	["bale_a", 68.2, -22.0, 147.4, 0.0, 1.4],
	["bale_a", 56.0, -22.0, 151.6, 90.0, 1.4],
	["bale_b", 45.0, -22.0, 148.4, 0.0, 1.4],
	["bale_a", 45.0, -20.6, 148.4, 20.0, 0.0],
	["bale_a", 82.0, -22.0, 188.0, 0.0, 1.4],
	["bale_b", 80.2, -22.0, 187.6, 90.0, 1.4],
	["bale_a", 69.4, -22.0, 193.0, 0.0, 1.4],
	["bale_b", 56.4, -22.0, 188.6, 90.0, 1.4],
	["bale_a", 54.8, -22.0, 188.4, 0.0, 1.4],
	["bale_b", 45.0, -22.0, 192.0, 0.0, 1.4],
	["cont_teal", 62.0, -22.0, 157.6, 0.0, 0.0],
	["cont_cream", 70.6, -22.0, 182.6, 0.0, 0.0],
	["cont_red", 88.6, -22.0, 145.0, 90.0, 0.0],
	["cont_orange", 88.6, -22.0, 195.6, 90.0, 0.0],
	["bin_teal", 42.0, -22.0, 160.0, 0.0, 2.2],
	["bin_yellow", 42.0, -22.0, 180.0, 0.0, 2.2],
	["bin_orange", 75.6, -22.0, 158.6, 0.0, 2.2],
	["bin_teal", 52.0, -22.0, 181.4, 0.0, 2.2],
	["barrel_teal", 83.6, -22.0, 148.4, 0.0, 0.0],
	["barrel_navy", 84.6, -22.0, 148.0, 0.0, 0.0],
	["barrel_olive", 48.4, -22.0, 154.4, 0.0, 0.0],
	["barrel_teal", 48.0, -22.0, 185.6, 0.0, 0.0],
	["barrel_navy", 48.9, -22.0, 186.2, 0.0, 0.0],
	["barrel_olive", 64.2, -22.0, 196.0, 0.0, 0.0],
	["desk", 74.0, -22.0, 198.2, 180.0, 0.0],
	["desk", 78.0, -22.0, 198.2, 180.0, 0.0],
	["crate_teal", 73.0, -18.0, 167.0, 8.0, 1.2],
	["crate_cream", 55.0, -18.0, 173.0, -12.0, 1.2],
	["poster_flip", 84.8, -18.0, 165.0, -90.0, 0.0],
]

var d_n1: FwhDoors.Door
var d_n2: FwhDoors.Door
var d_s1: FwhDoors.Door
var d_s2: FwhDoors.Door
var d_exit: FwhDoors.Door
var vents: Array[FwhDoors.Door] = []
var tubes: Array[FwhDoors.Door] = []
var drums: FwhDrums
var fight: FwhFight
var phase := 0
var _in_t := 0.0
var _clerk: FwhClerk
var _rolls: Array[Node3D] = []


func _init(p_lv: FwhLevel) -> void:
	super(p_lv, "Reclaim")


func build() -> void:
	lay.zone = "reclaim"
	lay.hall(X0, X1, Z0, Z1, F - 1.0, CEIL, {
		"e": [[167.0, 173.0, G, G + 6.0]], "w": [[167.0, 173.0, F, F + 6.0]],
		"n": [[45.8, 50.2, F, F + 4.4], [73.8, 78.2, F, F + 4.4], [60.8, 63.2, F, F + 1.3]],
		"s": [[45.8, 50.2, F, F + 4.4], [81.8, 86.2, F, F + 4.4], [60.8, 63.2, F, F + 1.3]]}, {"look": "works", "floor": F})
	lay.slab("floor", X0 - 0.8, X1, Z0, Z1, F, 1.0, {"id": "main"})
	lay.slab("floor", X1, X1 + 0.8, 167.0, 173.0, G, 1.0, {"id": "sill"})
	# ---- the gallery, its ramps
	landing("gallery", 84.0, X1, 163.0, 177.0, G, "nsw", {"base": F, "solid": true})
	lay.guard(84.0, X1, F, G - 0.8, 163.0, 177.0, "wall")
	lay.ramp("ramp", 88.4, X1, 150.0, 163.0, F, G, "+z", 0.8, {"id": "way"})
	lay.ramp("ramp", 88.4, X1, 177.0, 190.0, F, G, "-z", 0.8, {"id": "way"})
	lay.rail(Vector3(88.4, F, 150.0), Vector3(88.4, G, 163.0))
	lay.rail(Vector3(88.4, G, 177.0), Vector3(88.4, F, 190.0))
	lay.rail(Vector3(84.0, G, 163.1), Vector3(88.4, G, 163.1))
	lay.rail(Vector3(84.0, G, 176.9), Vector3(88.4, G, 176.9))
	# ---- the two reclaimers
	for b: Array in [[66.6, 79.0], [49.6, 62.0]]:
		lay.box("reclaimer", float(b[0]), float(b[1]), F, G, 165.0, 175.0, {"id": "reclaimer"})
		for x: float in [float(b[0]) + 3.4, float(b[1]) - 3.4]:
			for s: float in [-1.0, 1.0]:
				var n := lv.art.model("shred_roll", node)
				n.position = Vector3(x, F + 1.7, 170.0 + s * 5.0)
				n.set_meta(&"s", s)
				_rolls.append(n)
	# ---- where they come from
	d_n1 = bay("shutter", "rc_n1", Vector3(76.0, F, Z0), Vector3.BACK, {"near": 62.0, "n": 1})
	d_n2 = bay("shutter", "rc_n2", Vector3(48.0, F, Z0), Vector3.BACK, {"near": 62.0, "n": 2})
	d_s1 = bay("shutter", "rc_s1", Vector3(84.0, F, Z1), Vector3.FORWARD, {"near": 62.0, "n": 3})
	d_s2 = bay("shutter", "rc_s2", Vector3(48.0, F, Z1), Vector3.FORWARD, {"near": 62.0, "n": 4})
	vents.append(bay("vent", "rc_v0", Vector3(62.0, F, Z0), Vector3.BACK, {"near": 62.0}))
	vents.append(bay("vent", "rc_v1", Vector3(62.0, F, Z1), Vector3.FORWARD, {"near": 62.0}))
	for p in TUBES:
		tubes.append(bay("tube", "rc_t%d" % tubes.size(), Vector3(p.x, LIP, p.y), Vector3.DOWN, {"near": 70.0, "ceil": CEIL}))
	d_exit = way_on("vault", Vector3(X0, F, 170.0), Vector3.RIGHT, "to_contain", {"depth": 4.6, "near": 60.0})
	lay.passage(28.0, X0 - 0.8, 167.0, 173.0, F, F + 6.0, "x", {"id": "to_vault"})
	lv.curtains.add(Vector3(28.6, F, 170.0), Vector3.RIGHT, 6.0, 6.0, Color(0.05, 0.12, 0.15), Color(0.06, 0.1, 0.13))
	mach.pad(84.4, X1, 163.4, 176.6, G, 0.0, {"x": 91.0, "y": G + 0.05, "z": 170.0, "yaw": -PI * 0.5})
	FwhProps.build(lv, node, "reclaim", PROPS)
	_squads()
	# ---- volt drums, the inspector, lamps
	drums = FwhDrums.new(lv)
	for p: Array in [[72.0, 162.4], [56.0, 162.2], [72.4, 178.0], [56.4, 178.2], [64.3, 170.0], [80.4, 146.6], [80.0, 193.6], [44.0, 154.0], [44.0, 186.6], [64.6, 144.4], [66.0, 188.6]]:
		drums.add("reclaim", Vector3(float(p[0]), F, float(p[1])), node)
	lay.box("booth", 57.0, 67.0, F + 5.6, F + 9.2, 140.0, 144.0, {"id": "inspect", "f": 1})
	FwhClerk.pane(node, Vector3(62.0, F + 7.7, 143.94), Vector3.BACK, 9.4, 1.8)
	_clerk = FwhClerk.new(lv, node, "twohead", Vector3(62.0, F + 6.05, 141.6), 0.0, ["r_back", "r_bin", "r_receipt", "r_bin"], ["r_you", "r_bin", "r_dent", "r_receipt"])
	_clerk.reach = 30.0
	lv.lamp(Vector3(62.0, F + 8.4, 142.0), Color(0.9, 0.97, 1.0), 2.2, 8.0, node)
	var cold := Color(0.84, 0.95, 1.0)
	for p: Array in [[90.0, G + 6.0, 170.0], [88.0, F + 7.0, 156.0], [88.0, F + 7.0, 184.0], [78.0, F + 7.0, 148.0], [78.0, F + 7.0, 192.0], [64.0, F + 7.0, 150.0], [64.0, F + 7.0, 190.0], [50.0, F + 7.0, 150.0], [50.0, F + 7.0, 190.0], [72.8, G + 6.0, 170.0], [55.8, G + 6.0, 170.0],
			[64.3, F + 6.0, 170.0], [42.0, F + 7.0, 162.0], [42.0, F + 7.0, 178.0], [72.0, F + 7.0, 160.0], [72.0, F + 7.0, 180.0], [32.0, F + 4.6, 170.0]]:
		lv.lamp(Vector3(float(p[0]), float(p[1]), float(p[2])), cold, 2.4, 14.0, node)
	for b: Array in [[X1 - 0.6, F + 7.0, 152.0], [X1 - 0.6, F + 7.0, 188.0], [X0 + 0.6, F + 7.4, 156.0], [X0 + 0.6, F + 7.4, 184.0], [66.0, F + 6.6, Z1 - 0.6], [52.6, F + 6.6, Z0 + 0.6]]:
		beacon(Vector3(float(b[0]), float(b[1]), float(b[2])))
		lay.mark("beacon", Vector3(float(b[0]), float(b[1]), float(b[2])))
	lv.plate(Vector3(84.8 - 0.07, G + 0.46, 165.0), Vector2(-1, 0), "flip")


func navs() -> Array[FwhNav]:
	return [FwhNav.new(lv.world, 36.0, 94.0, 140.0, 200.0, F - 1.0, G + 1.0)]


func _crew() -> void:
	for x: float in [74.0, 78.0]:
		doors.spawn("worker_punch", Vector3(x, F, 197.0), 0.0, {"work": {"mode": "punch", "desk_y": 0.72}})
	doors.spawn("worker_jack", Vector3(52.0, F, 158.0), PI * 0.5, {"work": {"mode": "carry", "a": [46.0, 160.0], "b": [72.0, 160.6]}})
	doors.spawn("worker_jack", Vector3(60.0, F, 184.0), PI * 0.5, {"work": {"mode": "carry", "a": [56.0, 184.0], "b": [80.0, 184.6]}})
	doors.spawn("worker_bumper", Vector3(66.0, F, 152.0), PI * 0.5, {"work": {"mode": "push", "a": [60.0, 152.6], "b": [78.0, 155.6]}})
	doors.spawn("worker_bumper", Vector3(40.0, F, 170.0), 0.0, {"work": {"mode": "push", "a": [40.4, 164.0], "b": [40.4, 176.0]}})
	doors.spawn("worker_bumper", Vector3(74.0, F, 190.0), PI * 0.5, {"work": {"mode": "push", "a": [60.0, 192.0], "b": [80.0, 190.0]}})


func _wake_all() -> void:
	for r in doors.bots:
		if r is WorkerBot and not r.dead:
			(r as WorkerBot).wake()


## Bigger than Freight's, and the rammers are what is new: the first comes alone with its escort, later ones while he is busy elsewhere.
func _squads() -> void:
	fight = FwhFight.new(doors)
	var low := func(P: Player) -> bool: return P.y < F + 3.0 or P.x < 82.0
	fight.squad("in", [[d_n1, ["robot", "robot", "robot", "robot"], 0.4], [d_s1, ["robot", "robot", "robot", "robot"], 2.2]], {"rest": 0.0, "cue": func() -> void:
		lv.alarm = true
		lv.snd.alarm()})
	fight.squad("ram", [[d_s1, ["robot", "robot", "ram", "robot", "robot"], 0.5], [tubes[1], ["drone"], 4.0]], {"after": 3, "when": low, "cue": func() -> void: lv.snd.say("h_ram")})
	fight.squad("crawl", [[d_n2, ["robot", "robot", "robot", "robot", "robot"], 0.5], [vents[0], ["spider", "spider"], 2.4], [vents[1], ["spider", "spider"], 4.4]], {"after": 3, "when": low})
	fight.squad("both", [[d_n1, ["robot", "robot", "gun", "robot"], 0.5], [d_s2, ["robot", "robot", "ram", "robot"], 2.4], [tubes[3], ["drone"], 3.4], [tubes[0], ["drone"], 5.4]], {"after": 3, "rest": 1.6, "when": low})
	fight.squad("pair", [[d_n2, ["ram", "robot", "robot", "robot", "robot"], 0.5], [d_s1, ["ram", "robot", "robot", "robot", "robot"], 3.0], [vents[1], ["spider", "spider", "spider"], 5.0]], {"after": 3, "rest": 1.8, "when": low})
	fight.squad("last", [[d_exit, ["robot", "robot", "robot", "robot", "gun", "robot", "robot", "ram", "robot", "robot", "robot", "robot"], 1.0], [tubes[2], ["drone"], 4.0], [tubes[0], ["drone"], 6.4]], {"after": 3, "rest": 2.0})


func reset() -> void:
	phase = 0
	_in_t = 0.0
	lv.alarm = false
	doors.clear()
	doors.force = null
	fight.reset()
	doors.hover = 3.8
	doors.hover_floor = F
	Config.ai_shot_slots = 4
	Config.ai_melee_slots = 3
	drums.arm("reclaim")
	_crew()


func tick(dt: float, P: Player) -> void:
	alarm_tick("reclaim", dt)
	drums.update(dt, P)
	if lv.zone == "reclaim":
		for n in _rolls:
			n.rotation.x += dt * (2.4 if lv.alarm else 1.2) * float(n.get_meta(&"s"))
	_clerk.tick(dt, P, lv.zone == "reclaim")
	if P == null or P.dead or lv.bo.cur().get("id", "") != "reclaim":
		return
	if phase == 0:
		if P.x < X1 - 1.0:
			_in_t += dt
		if (_in_t > 1.4 and P.x < 88.0) or _in_t > 5.0 or P.y < F + 2.4:
			fight.start(0)
			phase = 1
			_wake_all()
		return
	fight.tick(dt, P)
	if phase < 7:
		phase = fight.at
		if fight.last_down():
			phase = 7
			lv.alarm = false


func stages(bo: Blockout) -> void:
	bo.stage({"id": "reclaim", "name": "RECLAMATION", "spawn": {"x": 91.0, "y": G + 0.05, "z": 170.0, "yaw": -PI * 0.5},
		"on_enter": func(_b: Blockout, _o: Dictionary) -> void:
			lv.section("Roof").call(&"ensure_open")
			lv.section("Freight").call(&"down")
			lv.snd.hush()
			reset()
			(lv.section("Scrap").get(&"d_reclaim") as FwhDoors.Door).opened = true
			lv.snd.say("h_recl"),
		"objectives": [
			{"id": "down", "kind": "custom", "text": "Down to the reclaimers", "at": [86.0, F, 156.0], "radius": 3.0, "guide": false,
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return (P.y < F + 2.0 and P.grounded) or P.x < 80.0},
			{"id": "exit", "kind": "custom", "text": "Get to Containment", "at": [X0, F, 170.0], "radius": 3.0, "guide": false, "spawn": {"x": 86.0, "y": F + 0.05, "z": 156.0, "yaw": -PI * 0.5},
				"on_start": func(_b: Blockout, o: Dictionary) -> void:
					if o.get("retry", false):
						reset()
						fight.start(0)
						phase = 1
						_wake_all(),
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return P.x < X0 - 3.0 and P.z > 160.0},
		]})


func leave() -> void:
	drums.dispose()


func seen(z: String, cam: Vector3) -> void:
	var sc: FwhDoors.Door = lv.section("Scrap").get(&"d_reclaim")
	var on := z == "reclaim" or (z == "scrap" and sc.open_f > 0.0 and cam.x < 128.0) or (z == "vault" and d_exit.open_f > 0.0 and cam.x > 8.0)
	lv.art.show_zone("reclaim", on)
	node.visible = on


func outside_at(cam: Vector3) -> float:
	return 0.0 if cam.x > 28.0 and cam.x < X1 + 1.0 and cam.z > Z0 - 1.0 and cam.z < Z1 + 1.0 else -1.0
