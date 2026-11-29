extends FwSection
## FOINT WAREHOUSE's FREIGHT (new 2026-11-23): the third combat room and the biggest floor yet, at the bottom of the building's above-ground half. Shipping containers make the lanes
## and the cover (some stacked two high), a raised control room on the west wall gives height, and three loading-dock doors on the east wall are where the ENFORCERS (bigger,
## fan shots) first come in. Coming down the press line's stairs starts the lockdown. When it is down, the freight carriage at the north end is the way on: stand on it and it
## takes you down the shaft to the basement while drones dive at you. A short fight on the ride, never a wait.

const X0 := -30.0
const X1 := 30.0
const Z0 := 140.6
const Z1 := 196.0
const FY := -10.0
const CY := 8.0
const BOTTOM := -22.0             # the basement floor the carriage goes down to
const CAR := Rect2(-4.0, 184.0, 8.0, 8.0)

var lock: FwSecurity.Lockdown
var dock1: FwSecurity.Door
var dock2: FwSecurity.Door
var dock3: FwSecurity.Door
var d_west: FwSecurity.Door
var vent: FwSecurity.Door
var hatch: FwSecurity.Door
var car_node: Node3D
var car_solid: World.Solid
var car_y := FY
var car_going := false
var car_t := 0.0
var _car_drones := false
var _shaft_hatch: FwSecurity.Door


func _init(p_lv: FointWarehouseLevel) -> void:
	super(p_lv, "Freight")


func build() -> void:
	kit.hall(X0, X1, Z0, Z1, FY, CY, {"sides": "new", "bay": 8.0, "dado": 4.0, "clad": "clad_grey", "no_floor": true, "no_ceiling": true, "open": [
		{"side": "e", "c": 154.0, "w": 5.2, "h": 5.4}, {"side": "e", "c": 168.0, "w": 5.2, "h": 5.4}, {"side": "e", "c": 182.0, "w": 5.2, "h": 5.4},
		{"side": "w", "c": 176.0, "w": 4.8, "h": 5.0}, {"side": "n", "c": 14.0, "w": 1.9, "h": 1.3}]})
	_south_wall()
	ceiling(X0, X1, Z0, Z1, CY, [Rect2(8.7, 170.7, 2.6, 2.6), Rect2(-1.3, 186.7, 2.6, 2.6)])
	# the floor round the carriage's pit
	var b := kit.b
	b.box("floor", X0, X1, FY - 0.6, FY, Z0, CAR.position.y)
	b.box("floor", X0, CAR.position.x, FY - 0.6, FY, CAR.position.y, Z1)
	b.box("floor", CAR.end.x, X1, FY - 0.6, FY, CAR.position.y, Z1)
	b.box("floor", CAR.position.x, CAR.end.x, FY - 0.6, FY, CAR.end.y, Z1)
	# containers: the lanes and the cover
	_containers()
	# the control room up on the west wall, stairs to it
	kit.deck(X0, X0 + 7.0, 150.0, 166.0, FY + 4.2, {"rails": "e", "legs": FY, "thick": 0.4, "frame": "p_blue"})
	kit.stairs(Vector3(X0 + 8.2, FY, 164.5), "-x", 2.2, FY + 4.2)
	kit.bbox("p_blue", X0, X0 + 5.0, FY + 4.2, FY + 4.5, 151.0, 159.0, 0.03, false)
	kit.b.box("glass", X0 + 4.9, X0 + 5.0, FY + 5.3, FY + 7.0, 151.0, 159.0, false)
	kit.bbox("p_blue", X0, X0 + 5.0, FY + 7.0, FY + 7.4, 150.8, 159.2, 0.03, false)
	for zz: float in [151.0, 155.0, 159.0]:
		kit.bbox("p_dark", X0 + 4.85, X0 + 5.05, FY + 4.5, FY + 7.0, zz - 0.08, zz + 0.08, 0.01, false)
	kit.bbox("p_blue", X0 + 4.85, X0 + 5.05, FY + 4.5, FY + 5.3, 151.0, 159.0, 0.02)
	kit.lamp("tube", Vector3(X0 + 2.5, FY + 6.8, 155.0), "cool", {"energy": 0.8, "reach": 8.0})
	# the carriage and its shaft
	_carriage()
	bench(Vector3(X0 + 3.0, FY + 4.2, 156.0), PI * 0.5)
	bench(Vector3(-24.0, FY, 180.0), PI * 0.5)
	# security: three dock doors, a side door, a vent, a drone hatch
	dock1 = sec.door("shutter", Vector3(X1, FY, 154.0), Vector3.LEFT, {"w": 4.6, "h": 5.0, "label": "DOCK 1"})
	dock2 = sec.door("shutter", Vector3(X1, FY, 168.0), Vector3.LEFT, {"w": 4.6, "h": 5.0, "label": "DOCK 2"})
	dock3 = sec.door("shutter", Vector3(X1, FY, 182.0), Vector3.LEFT, {"w": 4.6, "h": 5.0, "label": "DOCK 3"})
	d_west = sec.door("shutter", Vector3(X0, FY, 176.0), Vector3.RIGHT, {"label": "SECURITY 6"})
	vent = sec.door("vent", Vector3(14.0, FY, Z1), Vector3.BACK * -1.0)
	hatch = sec.door("hatch", Vector3(10.0, CY, 172.0), Vector3.DOWN)
	kit.sign("FREIGHT", Vector3(0.0, CY - 2.0, Z1 - 0.32), PI, 1.6, Color(1.0, 0.62, 0.2), "p_dark", true)
	kit.sign("CARRIAGE  >  BASEMENT", Vector3(0.0, FY + 7.0, Z1 - 0.32), PI, 0.45, Color(1.0, 0.7, 0.3), "")
	# light: blue-white floods off the trusses, amber at the docks, the carriage's own
	for xx: float in [-18.0, 0.0, 18.0]:
		for zz: float in [148.0, 162.0, 176.0, 190.0]:
			var lit := (int(xx) / 18 + int(zz) / 14) % 2 == 0
			kit.lamp("bay", Vector3(xx, CY - 2.5, zz), "white", {"hang": CY, "energy": 1.1, "reach": 15.0, "shaft": 8.5 if lit else 0.0, "r0": 0.4, "r1": 3.0})
	for zz: float in [154.0, 168.0, 182.0]:
		kit.lamp("cage", Vector3(X1 - 0.3, FY + 6.4, zz + 3.4), "amber", {"face": Vector3.LEFT, "energy": 1.0, "reach": 10.0})
	for p: Vector3 in [Vector3(-14.0, FY + 4.0, 150.0), Vector3(12.0, FY + 4.0, 152.0), Vector3(-12.0, FY + 4.0, 172.0), Vector3(14.0, FY + 4.0, 176.0), Vector3(0.0, FY + 4.0, 162.0)]:
		kit.light(p, "white", 1.0, 13.0)
	kit.commit(node, "_freight")


## The south wall, built here: Freight's own and the end of the press line's hall (taller, going down into its pit), with the door from the press line's stairs.
func _south_wall() -> void:
	var b := kit.b
	var z0 := Z0 - 0.6
	b.box("wall", X0 - 0.6, -9.2, FY, CY, z0, Z0)
	b.box("wall", -4.8, X1 + 0.6, FY, CY, z0, Z0)
	b.box("wall", -9.2, -4.8, FY + 5.6, CY, z0, Z0)
	b.box("clad", -14.6, 14.6, CY, 14.0, z0, Z0)
	b.box("wall", -14.6, 14.6, -16.0, FY, z0, Z0)
	kit.bbox("hazard", -9.5, -9.1, FY, FY + 5.9, Z0 - 0.1, Z0 + 0.15, 0.02, false)
	kit.bbox("hazard", -4.9, -4.5, FY, FY + 5.9, Z0 - 0.1, Z0 + 0.15, 0.02, false)
	kit.bbox("p_dark", -9.5, -4.5, FY + 5.6, FY + 6.0, Z0 - 0.1, Z0 + 0.2, 0.02, false)


## Shipping containers: corrugated steel boxes 6.1 x 2.6 x 2.44 in four colours, singly and stacked two high.
func _containers() -> void:
	var spots: Array = [
		[-17.0, 150.0, 0.0, 1, "cont_blue"], [-6.0, 158.0, PI * 0.5, 1, "cont_red"], [6.0, 151.0, 0.0, 2, "cont_green"], [18.0, 160.0, PI * 0.5, 1, "cont_orange"],
		[-18.0, 170.0, PI * 0.5, 2, "cont_red"], [-3.0, 172.0, 0.0, 1, "cont_orange"], [8.0, 166.0, PI * 0.5, 1, "cont_blue"], [20.0, 174.0, 0.0, 1, "cont_green"],
		[-20.0, 186.0, 0.0, 1, "cont_green"], [14.0, 188.0, PI * 0.5, 2, "cont_red"], [-12.0, 180.0, PI * 0.5, 1, "cont_blue"],
	]
	for c: Array in spots:
		var x: float = c[0]
		var z: float = c[1]
		var yaw: float = c[2]
		var h: int = c[3]
		var tag: String = c[4]
		for k in h:
			var y := FY + float(k) * 2.62
			var t2: String = tag if k == 0 else ["cont_blue", "cont_red", "cont_green", "cont_orange"][(int(x) + k) % 4]
			_container(Vector3(x, y, z), yaw + (0.04 if k == 1 else 0.0), t2)
		var hx := 3.05 if absf(sin(yaw)) < 0.5 else 1.22
		var hz := 1.22 if absf(sin(yaw)) < 0.5 else 3.05
		kit.solid(x - hx, x + hx, FY, FY + 2.6 * float(h), z - hz, z + hz, "container")


func _container(at: Vector3, yaw: float, tag: String) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	kit.obbox(tag, xf * Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 0)), Vector3(3.05, 1.3, 1.22), 0.05)
	# corner posts and rails, darker
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		kit.obbox("p_dark", xf * Transform3D(Basis.IDENTITY, Vector3(s.x * 2.98, 1.3, s.y * 1.15)), Vector3(0.09, 1.31, 0.09), 0.01)
	for y: float in [0.06, 2.54]:
		for s: float in [-1.0, 1.0]:
			kit.obbox("p_dark", xf * Transform3D(Basis.IDENTITY, Vector3(0, y, s * 1.16)), Vector3(3.0, 0.07, 0.07), 0.0)
	# the door end: bars and handles
	for k in 4:
		kit.obbox("p_steel", xf * Transform3D(Basis.IDENTITY, Vector3(3.07, 1.3, -0.9 + float(k) * 0.6)), Vector3(0.025, 1.15, 0.025), 0.0)
	kit.obbox("p_white", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.7, 1.225)), Vector3(1.0, 0.18, 0.004), 0.0)


## The freight carriage: an 8 x 8 platform with a cage frame and a hazard edge in a pit in the floor, and the shaft under it down to the basement.
func _carriage() -> void:
	var c := Vector3(CAR.get_center().x, FY, CAR.get_center().y)
	var hw := CAR.size.x * 0.5
	# the shaft: four walls from the basement to Freight's floor, hazard paint round the top
	var b := kit.b
	b.box("wall", CAR.position.x - 0.6, CAR.end.x + 0.6, BOTTOM, FY - 0.6, CAR.position.y - 0.6, CAR.position.y)
	b.box("wall", CAR.position.x - 0.6, CAR.end.x + 0.6, BOTTOM, FY - 0.6, CAR.end.y, CAR.end.y + 0.6)
	b.box("wall", CAR.position.x - 0.6, CAR.position.x, BOTTOM, FY - 0.6, CAR.position.y, CAR.end.y)
	b.box("wall", CAR.end.x, CAR.end.x + 0.6, BOTTOM, FY - 0.6, CAR.position.y, 188.0 - 3.0)
	b.box("wall", CAR.end.x, CAR.end.x + 0.6, BOTTOM + 5.0, FY - 0.6, 185.0, 191.0)
	b.box("wall", CAR.end.x, CAR.end.x + 0.6, BOTTOM, FY - 0.6, 191.0, CAR.end.y)
	kit.bbox("hazard", CAR.position.x - 0.5, CAR.end.x + 0.5, FY - 0.02, FY + 0.02, CAR.position.y - 0.5, CAR.position.y, 0.0, false)
	kit.bbox("hazard", CAR.position.x - 0.5, CAR.end.x + 0.5, FY - 0.02, FY + 0.02, CAR.end.y, CAR.end.y + 0.5, 0.0, false)
	kit.bbox("hazard", CAR.position.x - 0.5, CAR.position.x, FY - 0.02, FY + 0.02, CAR.position.y, CAR.end.y, 0.0, false)
	kit.bbox("hazard", CAR.end.x, CAR.end.x + 0.5, FY - 0.02, FY + 0.02, CAR.position.y, CAR.end.y, 0.0, false)
	# guide rails in the shaft's corners
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		kit.ibeam("p_yellow", Vector3(c.x + s.x * (hw - 0.2), BOTTOM, c.z + s.y * (hw - 0.2)), Vector3(c.x + s.x * (hw - 0.2), CY, c.z + s.y * (hw - 0.2)), 0.3, 0.24, Vector3(s.x, 0, s.y).normalized())
	kit.lamp("cage", Vector3(CAR.position.x + 0.05, FY - 4.0, c.z), "amber", {"face": Vector3.RIGHT, "energy": 0.9, "reach": 8.0})
	kit.lamp("cage", Vector3(CAR.end.x - 0.05, FY - 9.0, c.z - 3.0), "amber", {"face": Vector3.LEFT, "energy": 0.9, "reach": 8.0})
	# the platform (a node: it moves)
	car_node = Node3D.new()
	car_node.position = c
	node.add_child(car_node)
	var cb := kit.builder()
	kit.obbox("p_yellow", Transform3D(Basis.IDENTITY, Vector3(0, -0.25, 0)), Vector3(hw - 0.1, 0.25, hw - 0.1), 0.06, cb)
	kit.obbox("tread", Transform3D(Basis.IDENTITY, Vector3(0, 0.005, 0)), Vector3(hw - 0.2, 0.006, hw - 0.2), 0.0, cb)
	for s: float in [-1.0, 1.0]:
		kit.obbox("hazard", Transform3D(Basis.IDENTITY, Vector3(0, 0.02, s * (hw - 0.25))), Vector3(hw - 0.2, 0.02, 0.15), 0.0, cb)
		kit.obbox("hazard", Transform3D(Basis.IDENTITY, Vector3(s * (hw - 0.25), 0.02, 0)), Vector3(0.15, 0.02, hw - 0.2), 0.0, cb)
	# the cage: corner posts, an overhead frame, rails on three sides (open to the south, the way you step on)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(s.x * (hw - 0.3), 2.4, s.y * (hw - 0.3))), Vector3(0.12, 2.4, 0.12), 0.02, cb)
	for s: float in [-1.0, 1.0]:
		kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(0, 4.8, s * (hw - 0.3))), Vector3(hw - 0.3, 0.12, 0.12), 0.02, cb)
		kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(s * (hw - 0.3), 4.8, 0)), Vector3(0.12, 0.12, hw - 0.3), 0.02, cb)
	kit.rail(Vector3(-hw + 0.3, 0.0, hw - 0.3), Vector3(hw - 0.3, 0.0, hw - 0.3), "p_yellow", false, cb)
	kit.rail(Vector3(-hw + 0.3, 0.0, -hw + 0.3), Vector3(-hw + 0.3, 0.0, hw - 0.3), "p_yellow", false, cb)
	kit.rail(Vector3(hw - 0.3, 0.0, -hw + 0.3), Vector3(hw - 0.3, 0.0, hw - 0.3), "p_yellow", false, cb)
	kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(hw - 1.2, 0.6, hw - 1.0)), Vector3(0.35, 0.6, 0.25), 0.03, cb)
	kit.obbox("g_green", Transform3D(Basis(Vector3.RIGHT, -0.4), Vector3(hw - 1.2, 1.25, hw - 1.25)), Vector3(0.25, 0.15, 0.01), 0.0, cb)
	cb.commit(car_node)
	var l := kit.light(Vector3(0, 3.8, 0), "white", 1.3, 12.0, car_node)
	l.position = Vector3(0, 3.8, 0)
	car_solid = kit.solid(CAR.position.x + 0.1, CAR.end.x - 0.1, FY - 0.5, FY, CAR.position.y + 0.1, CAR.end.y - 0.1, "carriage")
	# its rails keep you on it while it moves (only the south side is open, the way you came)
	kit.line_solid(Vector3(CAR.position.x + 0.3, 0, CAR.end.y - 0.3), Vector3(CAR.end.x - 0.3, 0, CAR.end.y - 0.3), BOTTOM, CY)
	_shaft_hatch = sec.door("hatch", Vector3(c.x, CY, c.z), Vector3.DOWN, {"w": 2.6})


func _crew(awake: bool) -> void:
	var crew: Array[Robot] = []
	crew.append(sec.spawn("worker_jack", Vector3(-10.0, FY, 150.0), 0.0, {"work": {"mode": "carry", "a": [-10.0, 150.0], "b": [-10.0, 168.0]}}))
	crew.append(sec.spawn("worker_jack", Vector3(14.0, FY, 168.0), PI * 0.5, {"work": {"mode": "carry", "a": [12.0, 172.0], "b": [24.0, 172.0]}}))
	crew.append(sec.spawn("worker_bumper", Vector3(0.0, FY, 164.0), PI * 0.5, {"work": {"mode": "push", "a": [-4.0, 164.0], "b": [12.0, 164.0]}}))
	crew.append(sec.spawn("worker_bumper", Vector3(22.0, FY, 186.0), PI, {"work": {"mode": "push", "a": [24.0, 190.0], "b": [24.0, 150.0]}}))
	crew.append(sec.spawn("worker_punch", Vector3(X0 + 3.0, FY + 4.2, 156.0), PI * 0.5, {"work": {"mode": "punch", "desk_y": 0.72}}))
	crew.append(sec.spawn("worker_punch", Vector3(-24.0, FY, 180.0), PI * 0.5, {"work": {"mode": "punch", "desk_y": 0.72}}))
	if awake:
		for r in crew:
			_wake(r)


func _wake(r: Robot) -> void:
	if r == null or r.dead:
		return
	if r.has_method(&"wake"):
		r.call(&"wake")
	elif Game.player != null:
		FwSecurity.alert(r, Game.player.x, Game.player.z)


func _start_lockdown() -> void:
	for r in sec.spawned:
		if not r.dead and r.y < FY + 6.0 and r.y > FY - 1.0:
			_wake(r)
	lock = sec.lockdown([
		[[dock2, ["guard", "robot", "robot"]]],
		[[dock1, ["robot", "robot", "robot"]], [dock3, ["guard"]], [hatch, ["drone", "drone"]]],
		[[d_west, ["robot", "robot"]], [vent, ["spider", "spider"]], [dock2, ["guard", "guard"]]],
		[[dock1, ["robot", "robot"]], [dock3, ["robot", "robot", "guard"]], [hatch, ["drone", "drone"]]],
	], 2)
	sec.start(lock)


func _reset_carriage() -> void:
	car_y = FY
	car_going = false
	car_t = 0.0
	_car_drones = false
	_pose_carriage(null)


func _pose_carriage(P: Player) -> void:
	var dy := car_y - car_solid.top
	var riding := P != null and not P.dead and P.grounded and absf(P.y - car_solid.top) < 0.2 and car_solid.top_at(P.x, P.z) != null
	car_solid.set_span(car_y - 0.5, car_y)
	car_node.position.y = car_y
	if riding:
		P.y += dy


func _on_car(P: Player) -> bool:
	return P != null and not P.dead and P.x > CAR.position.x + 0.4 and P.x < CAR.end.x - 0.4 and P.z > CAR.position.y + 0.4 and P.z < CAR.end.y - 0.4 and absf(P.y - car_y) < 0.6


func stages(bo: Blockout) -> void:
	bo.stage({"id": "freight", "name": "FREIGHT", "spawn": {"x": -7.0, "y": FY + 0.05, "z": 142.5, "yaw": 0.0},
		"on_enter": func(_b: Blockout, o: Dictionary) -> void:
			lv.world.fall_reset_y = -80.0
			_reset_carriage()
			sec.clear()
			_crew(o.get("retry", false))
			lock = null
			if o.get("retry", false):
				_start_lockdown(),
		"objectives": [
			{"id": "enter", "kind": "reach", "text": "Into Freight", "at": [-7.0, FY, 145.0], "radius": 3.0,
				"on_done": func(_b: Blockout) -> void:
					if lock == null:
						_start_lockdown()},
			{"id": "lockdown", "kind": "custom", "text": "Lockdown: take out Freight security", "radius": 1.0,
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return lock != null and lock.done},
			{"id": "carriage", "kind": "custom", "text": "Take the carriage down", "at": [0.0, FY, 188.0], "radius": 3.6,
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return _on_car(P) or car_going,
				"on_done": func(_b: Blockout) -> void:
					car_going = true
					car_t = 0.0},
			{"id": "ride", "kind": "custom", "text": "Hold on", "radius": 1.0,
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return car_y <= BOTTOM + 0.01},
		]})


func tick(dt: float, P: Player) -> void:
	if car_going and car_y > BOTTOM:
		car_t += dt
		if car_t > 0.8:
			# down at 1.6 m/s with a judder; drones come down the shaft after you halfway
			car_y = maxf(BOTTOM, car_y - dt * 1.6)
			if not _car_drones and car_y < FY - 3.0:
				_car_drones = true
				sec.send(_shaft_hatch, ["drone", "drone", "drone"], {"hold": 2.0})
		_pose_carriage(P)
		if P != null and not P.dead and Game.fx != null and Game.fx.has_method(&"shake") and car_t < 1.0:
			Game.fx.call(&"shake", 0.15)


func outside_at(cam: Vector3) -> float:
	if cam.x > X0 and cam.x < X1 and cam.z > Z0 and cam.z < Z1 and cam.y > BOTTOM:
		return 0.0
	return -1.0
