extends FwhSection
## FOINT WAREHOUSE, CONTAINMENT: the deepest room, clean and cold, built round one round vault. Guards about; a harder RAILJACK at the vault's panel rolls its door aside; Batch 07 on its plinth. Taking it
## wakes everything FOINT has down here: the biggest fight, every kind of robot, and the last of them out of Outbound's door.

const X0 := -28.0
const X1 := 27.2
const Z0 := 142.0
const Z1 := 198.0
const F := -22.0
const G := -18.0
const CEIL := 2.0
const LIP := -9.5
const C := Vector3(-4.0, F, 170.0)         # the vault's middle
const R := 9.0
const TUBES: Array[Vector2] = [Vector2(12.0, 154.0), Vector2(12.0, 186.0), Vector2(-18.0, 154.0), Vector2(-18.0, 186.0)]
## Everything small that stands here, one line each (FwhProps): delete or change a line and restart.
const PROPS: Array = [
	["tank", 22.0, -22.0, 147.0, 0.0, 0.0],
	["tank", 18.6, -22.0, 147.0, 0.0, 0.0],
	["tank", 22.0, -22.0, 193.0, 0.0, 0.0],
	["tank", 18.6, -22.0, 193.0, 0.0, 0.0],
	["tank", -25.0, -22.0, 166.0, 0.0, 0.0],
	["tank", -25.0, -22.0, 174.0, 0.0, 0.0],
	["barrier", 12.0, -22.0, 162.0, 60.0, 0.0],
	["barrier", 12.0, -22.0, 178.0, -60.0, 0.0],
	["barrier", 16.0, -22.0, 170.0, 90.0, 0.0],
	["barrier", 6.0, -22.0, 154.6, 25.0, 0.0],
	["barrier", 6.0, -22.0, 185.4, -25.0, 0.0],
	["barrier", -6.0, -22.0, 154.0, 0.0, 0.0],
	["barrier", -6.0, -22.0, 186.4, 0.0, 0.0],
	["barrier", -17.6, -22.0, 160.0, -45.0, 0.0],
	["barrier", -17.6, -22.0, 180.0, 45.0, 0.0],
	["barrier", -20.0, -22.0, 150.4, 0.0, 0.0],
	["console", 8.4, -22.0, 158.4, -50.0, 0.0],
	["console", 8.4, -22.0, 181.6, 230.0, 0.0],
	["console", -14.6, -22.0, 157.0, 40.0, 0.0],
	["crate_teal", 20.6, -22.0, 157.0, 0.0, 1.5],
	["crate_cream", 20.6, -22.0, 183.0, 90.0, 1.5],
	["crate_red", 2.0, -22.0, 149.4, 0.0, 1.5],
	["crate_teal", -12.0, -22.0, 147.0, 90.0, 1.5],
	["crate_cream_s", -22.0, -22.0, 189.0, 0.0, 1.5],
	["crate_teal_s", -22.0, -22.0, 190.3, 0.0, 1.5],
	["crate_teal", 0.0, -18.0, 195.6, 0.0, 1.2],
	["crate_cream", -9.0, -18.0, 195.8, 14.0, 1.2],
	["locker_teal", 26.7, -22.0, 160.0, -90.0, 0.0],
	["locker_slate", 26.7, -22.0, 160.9, -90.0, 0.0],
	["locker_teal", 26.7, -22.0, 180.0, -90.0, 0.0],
	["locker_slate", 26.7, -22.0, 179.1, -90.0, 0.0],
]

var d_e1: FwhDoors.Door
var d_e2: FwhDoors.Door
var d_w1: FwhDoors.Door
var d_w2: FwhDoors.Door
var d_exit: FwhDoors.Door
var vents: Array[FwhDoors.Door] = []
var tubes: Array[FwhDoors.Door] = []
var drums: FwhDrums
var fight: FwhFight
var phase := 0                 # 0 quiet, 1 the guards, 2 the vault open, 3 Batch 07 taken and the squads, 9 over
var open_f := 0.0
var taken := false
var _open := false
var _terminal: MinigameDoor
var _leaf: Node3D
var _leaf_solid: World.Solid
var _batch: Node3D
var _batch_light: OmniLight3D
var _ring: OmniLight3D
var _clerk: FwhClerk


func _init(p_lv: FwhLevel) -> void:
	super(p_lv, "Vault")


func build() -> void:
	lay.zone = "vault"
	lay.hall(X0, X1, Z0, Z1, F - 1.0, CEIL, {
		"e": [[167.0, 173.0, F, F + 6.0], [149.8, 154.2, F, F + 4.4], [185.8, 190.2, F, F + 4.4]],
		"w": [[153.8, 158.2, F, F + 4.4], [183.8, 188.2, F, F + 4.4]],
		"n": [[-25.0, -19.0, F, F + 6.0], [10.8, 13.2, F, F + 1.3]],
		"s": [[14.8, 17.2, F, F + 1.3]]}, {"look": "vault", "floor": F})
	lay.slab("floor", X0, X1 + 0.8, Z0, Z1, F, 1.0, {"id": "main"})
	# ---- the south gallery, its two ramps
	landing("gallery", -14.0, 8.0, 192.0, Z1, G, "new", {"base": F, "legs": true})
	lay.ramp("ramp", 8.0, 21.0, 194.0, Z1, F, G, "-x", 0.8, {"id": "way"})
	lay.ramp("ramp", -27.0, -14.0, 194.0, Z1, F, G, "+x", 0.8, {"id": "way"})
	lay.rail(Vector3(8.0, G, 194.1), Vector3(21.0, F, 194.1))
	lay.rail(Vector3(-14.0, G, 194.1), Vector3(-27.0, F, 194.1))
	# ---- the vault: twelve walls, the one to the east its door
	lay.mark("vault", C, {"r": R})
	for k in range(1, 12):
		var a := TAU * float(k) / 12.0
		lv.world.add({"kind": "box", "cx": C.x + cos(a) * R, "cz": C.z + sin(a) * R, "hx": 0.6, "hz": 2.55, "yaw": -a, "bottom": F, "top": F + 8.0, "tag": "wall"})
	lv.world.add({"kind": "disc", "cx": C.x, "cz": C.z, "r": R + 0.6, "bottom": F + 8.0, "top": F + 9.4, "tag": "ceiling"})
	lv.world.add({"kind": "disc", "cx": C.x, "cz": C.z, "r": 1.3, "bottom": F, "top": F + 1.1, "tag": "plinth"})
	_leaf = lv.art.model("vault_leaf", node)
	_leaf.position = Vector3(C.x + R, F + 2.5, C.z)
	_leaf_solid = lv.world.add({"kind": "box", "cx": C.x + R, "cz": C.z, "hx": 0.6, "hz": 2.6, "bottom": F, "top": F + 8.0, "tag": "door"})
	lv.world.add({"kind": "box", "cx": C.x + R, "cz": C.z, "hx": 0.6, "hz": 2.6, "bottom": F + 4.8, "top": F + 8.0, "tag": "wall"})
	_batch = lv.art.model("batch", node)
	_batch.position = C + Vector3(0.0, 1.1, 0.0)
	_batch_light = lv.lamp(C + Vector3(0.0, 2.4, 0.0), Color(0.15, 0.95, 1.0), 2.6, 9.0, node)
	_ring = lv.lamp(C + Vector3(R + 2.2, 4.2, 0.0), Color(1.0, 0.2, 0.1), 2.0, 9.0, node)
	_terminal = lv.bo.minigame_door({"door": false, "title": "CONTAINMENT VAULT", "difficulty": 2, "length": 950, "seed": "fwh-vault", "panel": {"x": C.x + R + 1.0, "y": F, "z": C.z + 4.4, "yaw": PI * 0.5},
		"on_open": func(_quiet: bool) -> void: _unlock()})
	# ---- where they come from
	d_e1 = bay("shutter", "va_e1", Vector3(X1, F, 152.0), Vector3.LEFT, {"near": 62.0, "n": 1})
	d_e2 = bay("shutter", "va_e2", Vector3(X1, F, 188.0), Vector3.LEFT, {"near": 62.0, "n": 2})
	d_w1 = bay("shutter", "va_w1", Vector3(X0, F, 156.0), Vector3.RIGHT, {"near": 62.0, "n": 3})
	d_w2 = bay("shutter", "va_w2", Vector3(X0, F, 186.0), Vector3.RIGHT, {"near": 62.0, "n": 4})
	vents.append(bay("vent", "va_v0", Vector3(12.0, F, Z0), Vector3.BACK, {"near": 62.0}))
	vents.append(bay("vent", "va_v1", Vector3(16.0, F, Z1), Vector3.FORWARD, {"near": 62.0}))
	for p in TUBES:
		tubes.append(bay("tube", "va_t%d" % tubes.size(), Vector3(p.x, LIP, p.y), Vector3.DOWN, {"near": 80.0, "ceil": CEIL}))
	d_exit = way_on("outbound", Vector3(-22.0, F, Z0), Vector3.BACK, "to_outbound", {"depth": 4.6, "near": 70.0})
	lay.passage(-25.0, -19.0, 136.8, Z0 - 0.8, F, F + 6.0, "z", {"id": "to_outbound"})
	lv.curtains.add(Vector3(-22.0, F, 137.4), Vector3.BACK, 6.0, 6.0, Color(0.05, 0.14, 0.17), Color(0.06, 0.1, 0.13))
	mach.pad(20.0, X1, 166.0, 174.0, F, 0.0, {"x": 24.0, "y": F + 0.05, "z": 170.0, "yaw": -PI * 0.5})
	FwhProps.build(lv, node, "vault", PROPS)
	_squads()
	# ---- drums, the custodian, lamps
	drums = FwhDrums.new(lv)
	for p: Array in [[18.0, 162.0], [18.0, 178.4], [0.0, 152.0], [-16.0, 149.0], [-22.0, 162.6], [-22.0, 178.0], [2.0, 189.6], [-12.0, 189.4], [24.0, 164.0]]:
		drums.add("vault", Vector3(float(p[0]), F, float(p[1])), node)
	lay.box("booth", -8.0, 2.0, F + 5.4, F + 9.0, Z0, Z0 + 4.0, {"id": "custody", "f": 1})
	FwhClerk.pane(node, Vector3(-3.0, F + 7.5, Z0 + 3.94), Vector3.BACK, 9.4, 1.8)
	_clerk = FwhClerk.new(lv, node, "tvbot", Vector3(-3.0, F + 5.85, Z0 + 1.6), 0.0, ["u_form", "u_seven", "u_form", "u_hush"], ["u_sign", "u_hush", "u_insured", "u_sign"])
	_clerk.reach = 30.0
	lv.lamp(Vector3(-3.0, F + 8.2, Z0 + 2.0), Color(0.9, 0.97, 1.0), 2.2, 8.0, node)
	var cold := Color(0.84, 0.95, 1.0)
	for p: Array in [[22.0, F + 7.0, 170.0], [16.0, F + 7.0, 152.0], [16.0, F + 7.0, 188.0], [12.0, F + 6.0, 164.0], [12.0, F + 6.0, 176.0], [-2.0, F + 7.0, 152.0], [-2.0, F + 7.0, 188.0], [-16.0, F + 7.0, 150.0], [-16.0, F + 7.0, 190.0], [-22.0, F + 7.0, 160.0],
			[-22.0, F + 7.0, 178.0], [-22.0, F + 5.0, 146.0], [-4.0, G + 5.0, 195.0], [-4.0, F + 6.4, 165.0], [-4.0, F + 6.4, 175.0], [-22.0, F + 4.6, 139.0]]:
		lv.lamp(Vector3(float(p[0]), float(p[1]), float(p[2])), cold, 2.4, 14.0, node)
	for b: Array in [[X1 - 0.6, F + 7.4, 162.0], [X1 - 0.6, F + 7.4, 178.0], [X0 + 0.6, F + 7.0, 164.0], [X0 + 0.6, F + 7.0, 178.0], [8.0, F + 7.0, Z0 + 0.6], [6.0, F + 7.0, Z1 - 0.6]]:
		beacon(Vector3(float(b[0]), float(b[1]), float(b[2])))
		lay.mark("beacon", Vector3(float(b[0]), float(b[1]), float(b[2])))


func navs() -> Array[FwhNav]:
	return [FwhNav.new(lv.world, -28.0, 26.0, 142.0, 198.0, F - 1.0, G + 1.0)]


func _crew() -> void:
	doors.spawn("worker_bumper", Vector3(14.0, F, 158.0), 0.0, {"work": {"mode": "push", "a": [15.0, 156.0], "b": [15.0, 166.0]}})
	doors.spawn("worker_bumper", Vector3(-16.0, F, 184.0), 0.0, {"work": {"mode": "push", "a": [-15.0, 188.0], "b": [10.0, 188.6]}})
	doors.spawn("worker_jack", Vector3(-22.0, F, 154.0), 0.0, {"work": {"mode": "carry", "a": [-21.0, 150.0], "b": [-21.0, 176.0]}})
	doors.spawn("worker_jack", Vector3(4.0, F, 150.0), PI * 0.5, {"work": {"mode": "carry", "a": [-10.0, 151.0], "b": [18.0, 151.0]}})


func _wake_all() -> void:
	for r in doors.bots:
		if r is WorkerBot and not r.dead:
			(r as WorkerBot).wake()


## The first squad is the guard on the floor when he comes in; the others are what taking Batch 07 wakes: each of everything, from all four sides, and the door out last.
func _squads() -> void:
	fight = FwhFight.new(doors)
	fight.squad("guard", [[d_e1, ["robot", "robot", "robot"], 0.4], [d_w1, ["robot", "robot", "gun", "robot"], 1.6]], {"rest": 0.0})
	fight.squad("seven", [[d_e1, ["robot", "robot", "robot", "robot", "robot"], 0.4], [d_e2, ["robot", "robot", "robot", "robot", "robot"], 1.6], [tubes[0], ["drone"], 3.0]], {"rest": 0.0, "cue": func() -> void:
		lv.alarm = true
		lv.snd.alarm()})
	fight.squad("rams", [[d_w1, ["ram", "robot", "robot", "robot", "robot"], 0.5], [d_w2, ["robot", "robot", "robot"], 2.0], [vents[0], ["spider", "spider", "spider"], 3.4]], {"after": 3})
	fight.squad("guns", [[d_e2, ["robot", "robot", "gun", "robot", "robot"], 0.5], [d_e1, ["robot", "robot", "robot"], 2.0], [tubes[2], ["drone"], 3.0], [tubes[3], ["drone"], 5.0]], {"after": 3, "rest": 1.6})
	fight.squad("all", [[d_w2, ["ram", "robot", "robot", "robot", "robot"], 0.5], [d_e1, ["gun", "robot", "robot", "robot", "robot"], 2.4], [vents[1], ["spider", "spider"], 3.4], [vents[0], ["spider", "spider"], 5.0], [tubes[1], ["drone"], 6.0]], {"after": 3, "rest": 1.8})
	fight.squad("last", [[d_exit, ["robot", "robot", "robot", "robot", "ram", "robot", "robot", "gun", "robot", "robot", "robot", "robot", "ram", "robot", "robot"], 1.0], [tubes[2], ["drone"], 4.0], [tubes[0], ["drone"], 6.0], [vents[0], ["spider", "spider", "spider"], 5.0]], {"after": 3, "rest": 2.2, "cue": func() -> void: lv.snd.say("h_vdoor")})


func _unlock() -> void:
	_open = true
	lv.snd.say("h_vopen")


func reset() -> void:
	phase = 0
	lv.alarm = false
	doors.clear()
	doors.force = null
	fight.reset()
	doors.hover = 3.8
	doors.hover_floor = F
	Config.ai_shot_slots = 4
	Config.ai_melee_slots = 3
	taken = false
	_batch.visible = true
	_batch_light.visible = true
	drums.arm("vault")
	_crew()


## From a checkpoint past the panel: the vault stands open.
func _opened() -> void:
	if not _open:
		_open = true
		_terminal.open(true)
	open_f = 1.0


func _take() -> void:
	taken = true
	phase = 3
	_batch.visible = false
	_batch_light.visible = false
	Game.hud.toast("BATCH 07", 2.4)
	Game.fx.sparks(C + Vector3(0.0, 1.8, 0.0), 30, 5.0, null, 0x40f0ff)
	lv.snd.say("p_got")
	lv.snd.say("h_dont")
	fight.start(1)
	_wake_all()


func tick(dt: float, P: Player) -> void:
	alarm_tick("vault", dt)
	drums.update(dt, P)
	_clerk.tick(dt, P, lv.zone == "vault")
	if _open and open_f < 1.0:
		open_f = minf(1.0, open_f + dt / 2.2)
		Game.fx.shake = maxf(Game.fx.shake, 0.06)
	var e := open_f * open_f * (3.0 - 2.0 * open_f)
	_leaf.position.z = C.z + 5.4 * e
	_leaf.rotation.x = 2.2 * e
	_leaf_solid.set_off(open_f > 0.55)
	_ring.light_color = Color(0.2, 0.95, 1.0) if _open else Color(1.0, 0.2, 0.1)
	if lv.zone == "vault":
		_batch.rotation.y += dt * 0.6
		_batch.position.y = F + 1.16 + 0.05 * sin(Game.time * 1.6)
	if P == null or P.dead or lv.bo.cur().get("id", "") != "vault":
		return
	if phase == 0:
		if P.x < 20.0:
			fight.start(0)
			phase = 1
			lv.snd.say("h_vault2")
	elif phase >= 3:
		fight.tick(dt, P)
		if phase == 3 and fight.last_down():
			phase = 9
			lv.alarm = false


func stages(bo: Blockout) -> void:
	bo.stage({"id": "vault", "name": "CONTAINMENT", "spawn": {"x": 24.0, "y": F + 0.05, "z": 170.0, "yaw": -PI * 0.5},
		"on_enter": func(_b: Blockout, o: Dictionary) -> void:
			lv.section("Roof").call(&"ensure_open")
			lv.section("Freight").call(&"down")
			lv.snd.hush()
			reset()
			if int(o.get("objective", 0)) > 0:
				_opened()
			(lv.section("Reclaim").get(&"d_exit") as FwhDoors.Door).opened = true
			lv.snd.say("h_vault"),
		"objectives": [
			{"id": "hack", "kind": "custom", "text": "Jack into the vault", "at": [C.x + R + 2.4, F, C.z + 4.4], "radius": 2.0, "guide": false,
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return _open},
			{"id": "take", "kind": "hold", "text": "Take Batch 07 (hold E, or B on a pad)", "at": [C.x, F + 0.1, C.z], "radius": 2.8, "hold": 1.2, "guide": false, "spawn": {"x": C.x + R + 4.0, "y": F + 0.05, "z": C.z, "yaw": -PI * 0.5},
				"on_start": func(_b: Blockout, o: Dictionary) -> void:
					if o.get("retry", false):
						phase = 2
						_opened(),
				"on_done": func(_b: Blockout) -> void: _take()},
			{"id": "out", "kind": "custom", "text": "Get to Outbound", "at": [-22.0, F, Z0], "radius": 3.0, "guide": false, "spawn": {"x": C.x + R + 4.0, "y": F + 0.05, "z": C.z, "yaw": PI * 0.5},
				"on_start": func(_b: Blockout, o: Dictionary) -> void:
					if o.get("retry", false):
						_opened()
						_take(),
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return P.z < Z0 - 2.0 and P.x < -16.0},
		]})


func leave() -> void:
	drums.dispose()


func seen(z: String, cam: Vector3) -> void:
	var rc: FwhDoors.Door = lv.section("Reclaim").get(&"d_exit")
	var on := z == "vault" or (z == "reclaim" and rc.open_f > 0.0 and cam.x < 68.0) or (z == "outbound" and d_exit.open_f > 0.0 and cam.y < -8.0)
	lv.art.show_zone("vault", on)
	node.visible = on


func outside_at(cam: Vector3) -> float:
	return 0.0 if cam.x > X0 - 1.0 and cam.x < 28.0 and cam.z > 136.0 and cam.z < Z1 + 1.0 else -1.0
