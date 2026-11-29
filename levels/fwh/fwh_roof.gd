extends FwhSection
## FOINT WAREHOUSE (slice), THE ROOF: night, rain, FOINT CITY all round, the yard and the Foreman far below the west parapet. A warm-up over the roof plant (a jump, a double jump up, a double jump
## across), the first worker robots, RAILJACK at the security door, and the ramp down into Dispatch. Falls here are soft: every trench has a way back up.

## Everything small that stands here, one line each (FwhProps): delete or change a line and restart.
const PROPS: Array = [
	["crate_teal", -11.2, 24.0, -16.6, 11.459, 1.3],
	["crate_cream", -13.2, 24.0, -16.9, -5.73, 1.3],
	["poster_jump", -11.6, 24.0, -58.4, 180.0, 0.0],
	["poster_jump2", -12.6, 25.1, -47.2, 180.0, 0.0],
	["vent_slate", -14.0, 24.3, -30.9, 0.0, 0.0],
	["vent_slate", -14.0, 24.3, -29.0, 0.0, 0.0],
	["vent_orange", -13.8, 24.3, -27.7, 0.0, 0.0],
	["vent_teal", 12.5, 24.0, -24.0, 0.0, 1.5],
	["vent_teal", 14.6, 24.0, -22.6, 0.0, 1.2],
	["vent_teal", 15.0, 24.0, -17.6, 0.0, 1.3],
	["vent_teal", -15.4, 24.0, -18.0, 0.0, 1.4],
]
const Y := 24.0
const SPAWN := {"x": -9.4, "y": 24.05, "z": -60.8, "yaw": 0.0}

var door_open := false
var _door_f := 0.0
var _leaves: Array[Node3D] = []
var _leaf_solids: Array[World.Solid] = []
var _terminal: MinigameDoor
var _fans: Array[Node3D] = []
var _yard: FwhYard
var _lock: OmniLight3D


func _init(p_lv: FwhLevel) -> void:
	super(p_lv, "Roof")


func build() -> void:
	lay.zone = "roof"
	# ---- the start: where the window-cleaners' lift put him, at the west parapet over the yard
	lay.slab("roof", -17.0, 3.0, -66.0, -57.0, Y, 3.0)
	lay.box("plant", 3.0, 9.0, -66.6, -57.0, 21.0, 28.0, {"id": "chiller"})
	lay.box("parapet", -17.6, 9.0, 23.0, 25.0, -66.6, -66.0)
	lay.box("parapet", -17.6, -17.0, 23.0, 25.0, -66.0, -14.0, {"id": "west"})
	# ---- gap 1: a cable trench, one jump across (2.2 m), a ramp out of it for whoever misses
	lay.slab("trench", -17.0, 9.0, -57.0, -54.8, 22.0, 1.0)
	lay.ramp("ramp", 5.0, 8.5, -54.8, -50.0, 22.0, Y, "+z", 1.0)
	lay.slab("roof", -17.0, 5.0, -54.8, -43.5, Y, 3.0)
	lay.slab("roof", 5.0, 8.5, -50.0, -43.5, Y, 3.0)
	lay.box("plant", 8.5, 10.5, 21.0, 28.0, -57.0, -35.4, {"id": "wall"})
	# ---- a step (one jump, 1.1 m), then the air main (a double jump, 2.6 m)
	lay.box("plant", -17.0, 8.5, Y, 25.1, -49.5, -46.0, {"id": "plinth"})
	lay.box("duct", -17.0, 8.5, Y, 27.7, -46.0, -43.5, {"id": "main"})
	# ---- gap 2: the skylight, a double jump across (4.6 m); its glass holds him, a ramp takes him back
	lay.slab("roof", -17.0, 8.5, -43.5, -40.0, Y, 3.0)
	lay.slab("glass", -17.0, 6.0, -40.0, -35.4, 21.4, 0.4)
	lay.ramp("ramp", 6.0, 8.5, -40.0, -35.4, 21.4, Y, "-z", 1.0)
	# ---- the far deck: the workers, the console, the door
	lay.slab("roof", -17.0, 17.0, -35.4, -14.0, Y, 3.0)
	lay.box("parapet", 17.0, 17.6, 23.0, 25.0, -36.0, -14.0)
	lay.box("parapet", 10.5, 17.6, 23.0, 25.0, -36.0, -35.4)
	lay.box("plant", 10.5, 16.0, Y, 26.2, -34.0, -30.0, {"id": "fans"})
	lay.box("plant", -15.5, -12.5, Y, 24.3, -32.0, -27.0, {"id": "vents"})
	# the facade: Dispatch's hall stands up out of the roof, its security door in the middle
	lay.box("facade", -30.0, -5.2, 21.0, 33.0, -14.0, -12.6)
	lay.box("facade", 5.2, 30.0, 21.0, 33.0, -14.0, -12.6)
	lay.box("facade", -5.2, 5.2, 31.0, 33.0, -14.0, -12.6, {"id": "lintel"})
	# the way in: a landing, then the ramp down to Dispatch's upper deck
	lay.slab("floor", -6.0, 6.0, -14.0, -11.5, Y, 1.0)
	lay.ramp("ramp", -6.0, 6.0, -11.5, 0.0, 18.0, Y, "-z", 1.0)
	lay.box("wall", -6.8, -6.0, 17.0, 31.0, -12.6, 0.0, {"id": "lobby"})
	lay.box("wall", 6.0, 6.8, 17.0, 31.0, -12.6, 0.0, {"id": "lobby"})
	lay.box("ceiling", -6.8, 6.8, 30.0, 31.0, -12.6, 0.0, {"id": "lobby"})
	# the door's two leaves
	for s: float in [-1.0, 1.0]:
		var n := Node3D.new()
		n.position = Vector3(s * 2.6, Y, -13.3)
		node.add_child(n)
		lv.art.model("roof_leaf_l" if s < 0.0 else "roof_leaf_r", n)
		_leaves.append(n)
		_leaf_solids.append(lv.world.add({"kind": "box", "cx": s * 2.6, "cz": -13.3, "hx": 2.6, "hz": 0.3, "bottom": Y, "top": 31.0, "tag": "door"}))
	_lock = lv.lamp(Vector3(0.0, 27.5, -15.4), Color(1.0, 0.2, 0.1), 1.6, 9.0, node)
	# what turns, what is seen from here
	for f: Array in [[6.0, 28.2, -64.2, 2.0], [6.0, 28.2, -59.4, 2.0], [11.875, 26.4, -32.0, 1.36], [14.625, 26.4, -32.0, 1.36]]:
		var fn := lv.art.model("fan", node)
		fn.position = Vector3(float(f[0]), float(f[1]), float(f[2]))
		fn.scale = Vector3(float(f[3]), 1.0, float(f[3]))
		_fans.append(fn)
	_yard = FwhYard.new(lv, node, Vector3(-58.0, 0.0, -38.0), 1.25)
	_van(Vector3(-40.0, 0.0, -14.0), 2.3)
	# the safety posters' plates
	FwhProps.build(lv, node, "roof", PROPS)
	lv.plate(Vector3(-11.6, Y + 0.46, -58.4 - 0.07), Vector2(0, -1), "jump")
	lv.plate(Vector3(-12.6, 25.1 + 0.46, -47.2 - 0.07), Vector2(0, -1), "jump2")
	lv.plate(Vector3(-10.4, 25.02, -14.06), Vector2(0, -1), "strike", 0.24)
	lv.plate(Vector3(10.4, 25.02, -14.06), Vector2(0, -1), "hack", 0.24)
	# lamps for whoever walks here (the surfaces carry theirs)
	lv.lamp(Vector3(-7.0, 29.5, -17.5), Color(1.0, 0.7, 0.4), 3.4, 17.0, node)
	lv.lamp(Vector3(7.0, 29.5, -17.5), Color(1.0, 0.7, 0.4), 3.4, 17.0, node)
	lv.lamp(Vector3(0.0, 27.0, -15.6), Color(0.3, 0.9, 1.0), 1.4, 10.0, node)
	lv.lamp(Vector3(-6.0, 23.2, -37.7), Color(1.0, 0.6, 0.28), 2.4, 11.0, node)
	lv.lamp(Vector3(-11.6, 26.6, -59.4), Color(1.0, 0.74, 0.44), 1.6, 8.0, node)
	lv.lamp(Vector3(-5.0, 24.3, -50.4), Color(1.0, 0.6, 0.25), 1.2, 8.0, node)
	lv.lamp(Vector3(-15.5, 36.0, -8.0), Color(1.0, 0.4, 0.3), 3.0, 26.0, node)
	lv.lamp(Vector3(0.0, 27.4, -8.0), Color(0.7, 0.82, 1.0), 2.0, 12.0, node)
	lv.lamp(Vector3(0.0, 24.0, -3.0), Color(1.0, 0.76, 0.46), 2.0, 11.0, node)
	_terminal = lv.bo.minigame_door({"door": false, "title": "DISPATCH SECURITY DOOR", "difficulty": 1, "length": 650, "seed": "fwh-roof", "panel": {"x": 7.6, "y": Y, "z": -17.0, "yaw": PI},
		"on_open": func(_quiet: bool) -> void: _open()})
	lv.kills.append([-60.0, 40.0, -90.0, -14.0, 16.0])
	mach.pad(-17.0, 3.0, -66.0, -57.2, Y, 0.0, SPAWN)
	mach.pad(-17.0, 5.0, -54.6, -49.6, Y, 0.0, {"x": -8.0, "y": Y + 0.05, "z": -53.4, "yaw": 0.0})
	mach.pad(-17.0, 8.5, -43.4, -40.1, Y, 0.0, {"x": -8.0, "y": Y + 0.05, "z": -42.4, "yaw": 0.0})
	mach.pad(-17.0, 17.0, -35.0, -14.2, Y, 0.0, {"x": -4.0, "y": Y + 0.05, "z": -33.0, "yaw": 0.0})


## The van that brought him, waiting by the gate.
func _van(at: Vector3, yaw: float) -> void:
	var v: Node3D = (load("res://assets/objects/car_van.glb") as PackedScene).instantiate()
	v.position = at
	v.rotation.y = yaw
	node.add_child(v)
	for c: Node in v.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lv.lamp(at + Vector3(0.0, 5.0, 3.0), Color(1.0, 0.76, 0.46), 3.0, 14.0, node)


func _open() -> void:
	door_open = true
	for s in _leaf_solids:
		s.set_off(true)


func ensure_open() -> void:
	if not door_open:
		_open()
		_terminal.open(true)
		_door_f = 1.0


func _crew() -> void:
	var d := doors
	d.spawn("worker_punch", Vector3(-9.0, Y, -24.0), -PI * 0.5, {"work": {"mode": "punch"}})
	d.spawn("worker_bumper", Vector3(4.0, Y, -27.0), PI * 0.5, {"work": {"mode": "push", "a": [2.0, -27.0], "b": [13.0, -27.0]}})
	d.spawn("worker_jack", Vector3(-2.0, Y, -21.0), 0.0, {"work": {"mode": "carry", "a": [-6.0, -20.0], "b": [10.0, -20.0]}})


func stages(bo: Blockout) -> void:
	bo.stage({"id": "roof", "name": "THE ROOF", "spawn": SPAWN,
		"on_enter": func(_b: Blockout, _o: Dictionary) -> void:
			doors.clear()
			_crew()
			lv.alarm = false
			lv.snd.fresh()
			lv.snd.say("h_job")
			lv.snd.say("p_out")
			lv.snd.say("h_out"),
		"objectives": [
			{"id": "over", "kind": "reach", "text": "Get across the roof", "at": [-2.0, Y, -31.0], "radius": 9.0, "guide": false},
			{"id": "hack", "kind": "custom", "text": "Jack into the security door", "at": [7.6, Y, -18.5], "radius": 1.6, "guide": false, "spawn": {"x": -4.0, "y": Y + 0.05, "z": -33.0, "yaw": 0.0},
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return door_open},
		]})


func tick(dt: float, _P: Player) -> void:
	if door_open and _door_f < 1.0:
		_door_f = minf(1.0, _door_f + dt / 1.8)
	var e := _door_f * _door_f * (3.0 - 2.0 * _door_f)
	for i in 2:
		_leaves[i].position.x = (-1.0 if i == 0 else 1.0) * (2.6 + 5.1 * e)
	_lock.light_color = Color(0.3, 1.0, 0.95) if door_open else Color(1.0, 0.2, 0.1)
	if lv.zone != "roof":
		return
	for f in _fans:
		f.rotation.y += dt * 5.5
	_yard.update(dt)


func outside_at(cam: Vector3) -> float:
	return 1.0 if cam.z < -13.0 else -1.0
