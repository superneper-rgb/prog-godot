extends FwhSection
## FOINT WAREHOUSE, FREIGHT: the dock where the goods come in, the biggest floor yet: container lanes under a travelling crane, dock shutters down both sides, volt drums standing about. The third fight, the
## first with FOINT's gun heavies. Its last wave comes up on the freight carriage, the thing you need: take it down. It stops politely at every floor on the way, and every floor's staff gets on.
## The ride: the carriage, with everyone on it, stays where it is; the shaft (and Freight above it) goes up past it. So nothing that stands, lies or is stuck on the carriage has to be moved with it.

const X0 := 118.0
const X1 := 182.0
const Z0 := 66.0
const Z1 := 130.0
const G := -4.2                # the gallery
const F := -10.0               # the dock
const CEIL := 14.0
const PX0 := 141.0             # the carriage's shaft
const PX1 := 159.0
const PZ0 := 105.0
const PZ1 := 123.0
const DEEP := 36.0             # how far down it goes
const LIP := 1.5
const TUBES: Array[Vector2] = [Vector2(136.0, 88.0), Vector2(164.0, 90.0), Vector2(133.0, 112.0), Vector2(167.0, 114.0)]
## Everything small that stands here, one line each (FwhProps): delete or change a line and restart.
const PROPS: Array = [
	["cont_red", 127.0, -10.0, 79.5, 0.0, 0.0],
	["cont_teal", 138.4, -10.0, 83.0, 90.0, 0.0],
	["cont_cream", 160.6, -10.0, 81.6, 90.0, 0.0],
	["cont_teal", 172.6, -10.0, 80.5, 0.0, 0.0],
	["cont_orange", 130.6, -10.0, 95.6, 90.0, 0.0],
	["cont_teal", 130.6, -7.0, 95.6, 90.0, 0.0],
	["cont_cream", 138.6, -10.0, 98.0, 0.0, 0.0],
	["cont_red", 169.0, -10.0, 94.0, 90.0, 0.0],
	["cont_cream", 169.0, -7.0, 94.0, 90.0, 0.0],
	["cont_teal", 160.4, -10.0, 98.6, 0.0, 0.0],
	["cont_cream", 126.0, -10.0, 121.0, 0.0, 0.0],
	["cont_teal", 173.4, -10.0, 122.4, 90.0, 0.0],
	["cont_orange", 173.4, -7.0, 122.4, 90.0, 0.0],
	["cont_teal", 124.6, -10.0, 105.0, 90.0, 0.0],
	["cont_orange", 176.0, -10.0, 106.6, 90.0, 0.0],
	["cont_red", 150.0, -10.0, 91.0, 0.0, 0.0],
	["crate_cream", 134.6, -10.0, 87.6, 0.0, 1.5],
	["crate_teal_s", 142.6, -10.0, 99.95, 0.0, 1.5],
	["crate_red_s", 142.6, -10.0, 101.25, 0.0, 1.5],
	["crate_red_s", 155.95, -10.0, 101.4, 90.0, 1.5],
	["crate_cream_s", 157.25, -10.0, 101.4, 90.0, 1.5],
	["crate_cream", 165.0, -10.0, 86.0, 90.0, 1.6],
	["crate_teal_s", 122.75, -10.0, 91.6, 90.0, 1.5],
	["crate_cream_s", 124.05, -10.0, 91.6, 90.0, 1.5],
	["crate_cream_s", 177.0, -10.0, 91.75, 0.0, 1.5],
	["crate_teal_s", 177.0, -10.0, 93.05, 0.0, 1.5],
	["crate_teal", 146.0, -10.0, 82.0, 0.0, 1.5],
	["crate_red", 154.4, -10.0, 84.0, 90.0, 1.5],
	["crate_cream_s", 121.4, -10.0, 111.35, 0.0, 1.6],
	["crate_teal_s", 121.4, -10.0, 112.65, 0.0, 1.6],
	["crate_teal_s", 177.75, -10.0, 114.0, 90.0, 1.5],
	["crate_cream_s", 179.05, -10.0, 114.0, 90.0, 1.5],
	["crate_cream_s", 135.55, -10.0, 127.0, 90.0, 1.5],
	["crate_teal_s", 136.85, -10.0, 127.0, 90.0, 1.5],
	["crate_teal", 163.4, -10.0, 126.6, 90.0, 1.4],
	["crate_red", 163.4, -8.6, 126.6, 0.0, 1.4],
	["crate_red", 134.4, -10.0, 103.0, 0.0, 1.5],
	["crate_cream", 166.0, -10.0, 104.0, 90.0, 1.5],
	["desk", 121.1, -10.0, 97.4, 90.0, 0.0],
	["desk", 121.1, -10.0, 101.4, 90.0, 0.0],
	["poster_flip", 145.0, -4.2, 72.6, 180.0, 0.0],
	["poster_volt", 155.0, -4.2, 72.6, 180.0, 0.0],
]
## The floors the carriage stops at: how far down, which doors, who gets on, how many drones come down the shaft.
const FLOORS: Array = [
	{"at": 9.0, "west": ["robot", "robot", "robot", "robot"], "east": [], "down": 0},
	{"at": 18.0, "west": ["spider", "spider", "spider"], "east": ["robot", "robot", "robot"], "down": 1},
	{"at": 27.0, "west": ["robot", "robot"], "east": ["gun", "robot", "robot", "robot"], "down": 1},
]

var d_w1: FwhDoors.Door
var d_w2: FwhDoors.Door
var d_e1: FwhDoors.Door
var d_e2: FwhDoors.Door
var d_s1: FwhDoors.Door
var d_s2: FwhDoors.Door
var vents: Array[FwhDoors.Door] = []
var tubes: Array[FwhDoors.Door] = []
var stops: Array = []          # a floor's doors: [west, east]
var d_scrap: FwhDoors.Door
var drums: FwhDrums
var ride_nav: FwhNav

var fight: FwhFight
var phase := 0                 # 0 quiet, then the squad it is at (1 the docks, 2 the first heavy, 3 crawlers, 4 both sides, 5 the docks again), 6 the carriage comes up, 7 ready
var phase_t := 0.0
var _in_t := 0.0
var car: Node3D                # the carriage
var car_solid: World.Solid
var car_y := F
var car_up := true
var gate := 0.0                # its gate: 0 shut .. 1 open
var _gates: Array[Node3D] = []
var _gate_solid: World.Solid
var _riders: Array[Robot] = []
var _rider_t := 0.0
var _to_make := 0
var riding := false
var lift := 0.0                # how far the shaft has gone up past him
var ride_t := 0.0
var _stop_i := 0
var _stop_t := 0.0
var _speed := 0.0
var _board_t := 0.0
var _shaft_solids: Array[World.Solid] = []
var _guards: Array[World.Solid] = []      # west, east: across the doorways while no floor is there
var _winch: Array[Node3D] = []
var _crane: Node3D
var _load: Node3D
var _clerk: FwhClerk
var _car_light: OmniLight3D
var _ring: StandardMaterial3D
var _faller: Array[Dictionary] = []       # drones coming down the shaft
var done := false
var _plug: World.Solid                    # the dock's wall, where the way to Scrap runs under the dock office
var _rail: Array[World.Solid] = []        # the rail round the pit on that side
var _scrap_guard: World.Solid             # the shaft's own door to Scrap
var _pass: Array[World.Solid] = []        # the passage behind it


func _init(p_lv: FwhLevel) -> void:
	super(p_lv, "Freight")


func build() -> void:
	lay.zone = "freight"
	var t := 0.8
	# ---- the hall. North: the way in, up on the gallery
	lay.box("wall", X0 - t, 147.0, F - 1.0, CEIL, Z0 - t, Z0)
	lay.box("wall", 147.0, 153.0, F - 1.0, G, Z0 - t, Z0)
	lay.box("wall", 147.0, 153.0, G + 6.0, CEIL, Z0 - t, Z0)
	lay.box("wall", 153.0, X1 + t, F - 1.0, CEIL, Z0 - t, Z0)
	lay.slab("floor", 147.0, 153.0, 62.0, Z0, G, 1.0, {"id": "pass"})
	lay.box("wall", 146.2, 147.0, G, G + 6.0, 62.8, Z0 - t, {"id": "pass"})
	lay.box("wall", 153.0, 153.8, G, G + 6.0, 62.8, Z0 - t, {"id": "pass"})
	lay.box("ceiling", 146.2, 153.8, G + 6.0, G + 6.8, 62.8, Z0 - t, {"id": "pass"})
	for s: Array in [[X0 - t, X0], [X1, X1 + t]]:
		lay.box("wall", float(s[0]), float(s[1]), F - 1.0, CEIL, Z0, 83.8)
		lay.box("wall", float(s[0]), float(s[1]), F + 4.4, CEIL, 83.8, 88.2)
		lay.box("wall", float(s[0]), float(s[1]), F - 1.0, CEIL, 88.2, 101.8)
		lay.box("wall", float(s[0]), float(s[1]), F + 4.4, CEIL, 101.8, 106.2)
		lay.box("wall", float(s[0]), float(s[1]), F - 1.0, CEIL, 106.2, Z1)
	lay.box("wall", X0 - t, 125.8, F - 1.0, CEIL, Z1, Z1 + t)
	lay.box("wall", 125.8, 130.2, F + 4.4, CEIL, Z1, Z1 + t)
	lay.box("wall", 130.2, 147.0, F - 1.0, CEIL, Z1, Z1 + t)
	lay.box("wall", 147.0, 153.0, F + 4.8, CEIL, Z1, Z1 + t)
	lay.box("wall", 153.0, 169.8, F - 1.0, CEIL, Z1, Z1 + t)
	_plug = lay.guard(147.0, 153.0, F - 1.0, F + 4.8, Z1, Z1 + t, "wall")      # (the way to Scrap runs through here once the dock is far above)
	lay.box("wall", 169.8, 174.2, F + 4.4, CEIL, Z1, Z1 + t)
	lay.box("wall", 174.2, X1 + t, F - 1.0, CEIL, Z1, Z1 + t)
	lay.box("ceiling", X0 - t, X1 + t, CEIL, CEIL + 1.0, Z0 - t, Z1 + t)
	# ---- the dock, round the shaft
	lay.slab("floor", X0, X1, 74.0, PZ0, F, 1.0, {"id": "main"})
	lay.slab("floor", X0, PX0, PZ0, Z1, F, 1.0, {"id": "main"})
	lay.slab("floor", PX1, X1, PZ0, Z1, F, 1.0, {"id": "main"})
	lay.slab("floor", PX0, PX1, PZ1, Z1, F, 1.0, {"id": "main"})
	lay.slab("floor", X0, 134.0, Z0, 74.0, F, 1.0, {"id": "main"})
	lay.slab("floor", 166.0, X1, Z0, 74.0, F, 1.0, {"id": "main"})
	# ---- the gallery, its two ramps
	lay.slab("deck", 134.0, 166.0, Z0, 74.0, G, 0.8, {"id": "gallery"})
	lay.ramp("ramp", 121.0, 134.0, Z0, 74.0, F, G, "+x", 0.8, {"id": "gallery"})
	lay.ramp("ramp", 166.0, 179.0, Z0, 74.0, F, G, "-x", 0.8, {"id": "gallery"})
	lay.box("wall", 134.0, 138.8, F - 1.0, G - 0.8, Z0, 74.0, {"id": "plinth"})
	lay.box("wall", 138.8, 141.2, F + 1.3, G - 0.8, Z0, 74.0, {"id": "plinth"})
	lay.box("wall", 141.2, 158.8, F - 1.0, G - 0.8, Z0, 74.0, {"id": "plinth"})
	lay.box("wall", 158.8, 161.2, F + 1.3, G - 0.8, Z0, 74.0, {"id": "plinth"})
	lay.box("wall", 161.2, 166.0, F - 1.0, G - 0.8, Z0, 74.0, {"id": "plinth"})
	lay.slab("floor", 134.0, 166.0, 70.0, 74.0, F, 1.0, {"id": "main"})
	lay.rail(Vector3(134.0, G, 73.9), Vector3(166.0, G, 73.9))
	lay.rail(Vector3(134.0, G, 73.9), Vector3(121.0, F, 73.9))
	lay.rail(Vector3(166.0, G, 73.9), Vector3(179.0, F, 73.9))
	# ---- the dock office, up on the south wall
	lay.box("booth", 143.0, 157.0, F + 5.0, F + 9.0, 126.0, Z1, {"id": "office"})
	# ---- the shaft's towers and rails, its gate
	for s: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
		var cx := 150.0 + float(s[0]) * 10.4
		var cz := 114.0 + float(s[1]) * 10.4
		lay.box("tower", cx - 0.9, cx + 0.9, F, CEIL, cz - 0.9, cz + 0.9, {"id": "tower"})
	lay.rail(Vector3(PX0 - 0.5, F, PZ0 + 0.5), Vector3(PX0 - 0.5, F, PZ1 - 0.5))
	lay.rail(Vector3(PX1 + 0.5, F, PZ0 + 0.5), Vector3(PX1 + 0.5, F, PZ1 - 0.5))
	var n0 := lv.world.solids.size()
	lay.rail(Vector3(PX0 + 0.5, F, PZ1 + 0.5), Vector3(PX1 - 0.5, F, PZ1 + 0.5))
	_rail.assign(lv.world.solids.slice(n0))
	_gate_solid = lv.world.add({"kind": "box", "cx": 150.0, "cz": PZ0 - 0.3, "hx": 9.0, "hz": 0.18, "bottom": F, "top": F + 3.0, "tag": "door"})
	# ---- the doors
	d_w1 = doors.door("fr_w1", Vector3(X0, F, 86.0), Vector3.RIGHT, node, {"near": 46.0})
	d_e1 = doors.door("fr_e1", Vector3(X1, F, 86.0), Vector3.LEFT, node, {"near": 46.0})
	d_w2 = doors.door("fr_w2", Vector3(X0, F, 104.0), Vector3.RIGHT, node, {"near": 40.0})
	d_e2 = doors.door("fr_e2", Vector3(X1, F, 104.0), Vector3.LEFT, node, {"near": 40.0})
	d_s1 = doors.door("fr_s1", Vector3(128.0, F, Z1), Vector3.FORWARD, node, {"near": 50.0})
	d_s2 = doors.door("fr_s2", Vector3(172.0, F, Z1), Vector3.FORWARD, node, {"near": 50.0})
	for d: FwhDoors.Door in [d_w1, d_e1, d_w2, d_e2, d_s1, d_s2]:
		alcove(d)
		lv.curtains.add(d.pos - d.face * 4.2, d.face, d.w, d.h, Color(0.16, 0.012, 0.006))
	for x: float in [140.0, 160.0]:
		vents.append(doors.door("fr_v%d" % vents.size(), Vector3(x, F, 74.0), Vector3.BACK, node, {"kind": "vent", "near": 34.0}))
	for p in TUBES:
		tubes.append(doors.door("fr_t%d" % tubes.size(), Vector3(p.x, LIP, p.y), Vector3.DOWN, node, {"kind": "tube", "near": 60.0}))
	mach.pad(134.5, 165.5, Z0 + 0.2, 73.6, G, 0.0, {"x": 150.0, "y": G + 0.05, "z": 68.5, "yaw": 0.0})
	mach.pad(X0, X1, 74.2, PZ0 - 1.0, F, 0.0, {"x": 150.0, "y": F + 0.05, "z": 78.0, "yaw": 0.0})
	lv.kills.append([PX0 + 0.1, PX1 - 0.1, PZ0 + 0.1, PZ1 - 0.1, F - 4.0])
	FwhProps.build(lv, node, "freight", PROPS)
	_squads()
	_carriage()
	_shaft()
	_dressing()


# ---- the carriage and its shaft ------------------------------------------------------------------------------------------------------------------------------------------------

func _carriage() -> void:
	car = Node3D.new()
	car.name = "Carriage"
	car.position = Vector3(150.0, F, 114.0)
	lv.add_child(car)          # (not under the section's node: that one goes up with the shaft)
	lv.art.model("carriage", car)
	car_solid = lv.world.add({"kind": "box", "cx": 150.0, "cz": 114.0, "hx": 8.9, "hz": 8.9, "bottom": F - 1.2, "top": F, "tag": "carriage"})
	for s: float in [-1.0, 1.0]:
		var n := lv.art.model("car_gate", node)
		n.position = Vector3(150.0 + s * 4.5, F, PZ0 - 0.3)
		_gates.append(n)
	_ring = StandardMaterial3D.new()
	_ring.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for q: Array in [[Vector3(0.0, 0.09, -8.45), Vector3(14.0, 0.05, 0.16)], [Vector3(0.0, 0.09, 8.45), Vector3(14.0, 0.05, 0.16)], [Vector3(-8.45, 0.09, 0.0), Vector3(0.16, 0.05, 14.0)], [Vector3(8.45, 0.09, 0.0), Vector3(0.16, 0.05, 14.0)]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = q[1]
		mi.mesh = bm
		mi.material_override = _ring
		mi.position = q[0]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		car.add_child(mi)
	_car_light = lv.lamp(Vector3(0.0, 5.5, 0.0), Color(0.85, 0.92, 1.0), 3.0, 17.0, car)
	for s: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
		lv.lamp(Vector3(float(s[0]) * 7.4, 4.4, float(s[1]) * 7.4), Color(1.0, 0.76, 0.4), 2.0, 11.0, car)
	for x: float in [-6.0, 6.0]:
		var w := lv.art.model("winch", node)
		w.position = Vector3(150.0 + x, 9.6, 114.0)
		_winch.append(w)


func _shaft() -> void:
	lay.zone = "shaft"
	var wall := func(x0: float, x1: float, z0: float, z1: float) -> void:
		_shaft_solids.append(lay.guard(x0, x1, F, F + 24.0, z0, z1, "shaft"))
	wall.call(PX0 - 0.8, PX0, PZ0 - 0.8, 111.8)
	wall.call(PX0 - 0.8, PX0, 116.2, PZ1 + 0.8)
	wall.call(PX1, PX1 + 0.8, PZ0 - 0.8, 111.8)
	wall.call(PX1, PX1 + 0.8, 116.2, PZ1 + 0.8)
	wall.call(PX0 - 0.8, PX1 + 0.8, PZ0 - 0.8, PZ0)
	wall.call(PX0 - 0.8, 147.0, PZ1, PZ1 + 0.8)
	wall.call(153.0, PX1 + 0.8, PZ1, PZ1 + 0.8)
	_shaft_solids.append(lay.guard(147.0, 153.0, F + 6.0, F + 24.0, PZ1, PZ1 + 0.8, "shaft"))
	_scrap_guard = lay.guard(147.0, 153.0, F, F + 6.0, PZ1, PZ1 + 0.8, "shaft")
	lay.zone = "scrap"
	_pass = lay.passage(147.0, 153.0, PZ1 + 0.8, 136.2, F, F + 4.8, "z", {"id": "from_shaft"})
	lay.zone = "shaft"
	# over the doorways, and the little rooms behind them
	for s: float in [-1.0, 1.0]:
		var xa := 150.0 + s * 9.0
		var xb := 150.0 + s * 9.8
		var xc := 150.0 + s * 15.4
		_shaft_solids.append(lay.guard(minf(xa, xb), maxf(xa, xb), F + 4.4, F + 24.0, 111.8, 116.2, "shaft"))
		_shaft_solids.append(lay.guard(minf(xb, xc), maxf(xb, xc), F, F + 5.0, 111.4, 111.8, "shaft"))
		_shaft_solids.append(lay.guard(minf(xb, xc), maxf(xb, xc), F, F + 5.0, 116.2, 116.6, "shaft"))
		_shaft_solids.append(lay.guard(minf(xc, xc + s * 0.4), maxf(xc, xc + s * 0.4), F, F + 5.0, 111.4, 116.6, "shaft"))
		_guards.append(lay.guard(minf(xa, xb), maxf(xa, xb), F, F + 4.4, 111.8, 116.2, "shaft"))
	for f: Dictionary in FLOORS:
		var dy := -float(f.at)
		var pair := []
		pair.append(doors.door("ride_w%d" % int(f.at), Vector3(PX0, F, 114.0), Vector3.RIGHT, node, {"solid": false, "dy": dy, "near": -1.0, "every": 0.8}) if not (f.west as Array).is_empty() else null)
		pair.append(doors.door("ride_e%d" % int(f.at), Vector3(PX1, F, 114.0), Vector3.LEFT, node, {"solid": false, "dy": dy, "near": -1.0, "every": 0.8}) if not (f.east as Array).is_empty() else null)
		stops.append(pair)
	d_scrap = doors.door("scrap", Vector3(150.0, F, PZ1), Vector3.FORWARD, node, {"w": 6.0, "h": 6.0, "exit": true, "solid": false, "dy": -DEEP, "near": -1.0})
	_set_shaft(false)
	lay.zone = "freight"


func _set_shaft(on: bool) -> void:
	for s in _shaft_solids:
		s.set_off(not on)
	for s in _guards:
		s.set_off(not on)
	_scrap_guard.set_off(not on)
	_plug.set_off(false)
	for s in _rail:
		s.set_off(false)
	for s in _pass:
		s.set_off(true)


## The carriage is down: the way to Scrap is open, the dock far above.
func down() -> void:
	riding = false
	done = true
	phase = 0
	lift = DEEP
	car_up = true
	car_y = F
	gate = 0.0
	doors.force = null
	_set_shaft(true)
	_scrap_guard.set_off(true)
	_plug.set_off(true)
	for s in _rail:
		s.set_off(true)
	for s in _pass:
		s.set_off(false)
	drums.arm("hall", false)
	d_scrap.opened = true
	lv.snd.motor(false)
	_pose()


func navs() -> Array[FwhNav]:
	var hall := FwhNav.new(lv.world, 118.0, 182.0, 66.0, 130.0, -11.0, -3.0)
	for s in _shaft_solids:
		s.set_off(false)
	ride_nav = FwhNav.new(lv.world, 142.0, 158.0, 106.0, 122.0, -11.0, -9.0)
	_set_shaft(false)
	return [hall]


func _dressing() -> void:
	drums = FwhDrums.new(lv)
	for p: Array in [[121.6, 82.4], [121.2, 90.0], [178.6, 82.0], [178.8, 90.4], [143.4, 87.4], [157.4, 89.6], [124.6, 99.4], [176.0, 99.6], [134.0, 120.0], [166.6, 119.4], [146.4, 99.2], [146.0, 78.2], [130.8, 126.0], [169.0, 125.6]]:
		drums.add("hall", Vector3(float(p[0]), F, float(p[1])), node)
	for p: Array in [[143.6, 107.6], [156.4, 107.6], [143.6, 120.4], [156.4, 120.4]]:
		drums.add("ride", Vector3(float(p[0]), F, float(p[1])), lv)
	_crane = lv.art.model("crane", node)
	_crane.position = Vector3(150.0, 9.0, 92.0)
	_load = lv.art.model("crane_load", node)
	FwhClerk.pane(node, Vector3(150.0, F + 7.2, 125.94), Vector3.FORWARD, 12.6, 2.4)
	_clerk = FwhClerk.new(lv, node, "snakeneck", Vector3(150.0, F + 5.45, 127.6), PI, ["f_sign", "f_late", "f_sign", "f_next"], ["f_break", "f_late", "f_dent", "f_next"])
	_clerk.reach = 30.0
	lv.lamp(Vector3(150.0, F + 8.2, 127.6), Color(1.0, 0.95, 0.85), 2.4, 9.0, node)
	var cold := Color(0.88, 0.94, 1.0)
	for p: Array in [[150.0, 1.5, 70.0], [138.0, 1.0, 70.5], [162.0, 1.0, 70.5], [124.0, -3.0, 70.5], [176.0, -3.0, 70.5], [128.0, -2.5, 86.0], [142.0, -2.5, 86.0], [158.0, -2.5, 86.0], [172.0, -2.5, 86.0], [126.0, -2.5, 100.0],
			[140.0, -2.5, 99.0], [160.0, -2.5, 99.0], [174.0, -2.5, 100.0], [126.0, -2.5, 116.0], [174.0, -2.5, 116.0], [136.0, -2.5, 126.0], [164.0, -2.5, 126.0], [150.0, -2.5, 93.0]]:
		lv.lamp(Vector3(float(p[0]), float(p[1]), float(p[2])), cold, 2.3, 14.0, node)
	for p: Array in [[121.0, F + 5.6, 86.0], [121.0, F + 5.6, 104.0], [179.0, F + 5.6, 86.0], [179.0, F + 5.6, 104.0], [128.0, F + 5.6, 127.0], [172.0, F + 5.6, 127.0]]:
		lv.lamp(Vector3(float(p[0]), float(p[1]), float(p[2])), Color(1.0, 0.66, 0.3), 1.8, 9.0, node)
	for b: Array in [[X0 + 0.6, F + 6.4, 94.0], [X1 - 0.6, F + 6.4, 94.0], [139.0, F + 6.0, 74.6], [161.0, F + 6.0, 74.6], [X0 + 0.6, F + 6.4, 118.0], [X1 - 0.6, F + 6.4, 118.0], [139.6, F + 6.6, 103.2], [160.4, F + 6.6, 103.2]]:
		beacon(Vector3(float(b[0]), float(b[1]), float(b[2])))
	lv.plate(Vector3(145.0, G + 0.46, 72.6 - 0.07), Vector2(0, -1), "flip")
	lv.plate(Vector3(155.0, G + 0.46, 72.6 - 0.07), Vector2(0, -1), "shoot")


# ---- the fight -----------------------------------------------------------------------------------------------------------------------------------------------------------------

func _crew() -> void:
	for z: float in [97.4, 101.4]:
		doors.spawn("worker_punch", Vector3(122.4, F, z), -PI * 0.5, {"work": {"mode": "punch", "desk_y": 0.72}})
	doors.spawn("worker_jack", Vector3(146.0, F, 88.0), 0.0, {"work": {"mode": "carry", "a": [146.4, 85.0], "b": [146.4, 102.0]}})
	doors.spawn("worker_jack", Vector3(171.0, F, 86.0), PI * 0.5, {"work": {"mode": "carry", "a": [165.0, 88.6], "b": [177.0, 87.4]}})
	doors.spawn("worker_bumper", Vector3(153.6, F, 96.0), 0.0, {"work": {"mode": "push", "a": [153.6, 86.6], "b": [153.6, 102.6]}})
	doors.spawn("worker_bumper", Vector3(132.0, F, 90.0), PI * 0.5, {"work": {"mode": "push", "a": [122.0, 88.0], "b": [136.0, 90.6]}})
	doors.spawn("worker_bumper", Vector3(140.0, F, 93.0), PI * 0.5, {"work": {"mode": "push", "a": [135.0, 93.6], "b": [145.0, 93.6]}})
	doors.spawn("worker_jack", Vector3(162.0, F, 93.0), PI * 0.5, {"work": {"mode": "carry", "a": [156.0, 94.4], "b": [166.0, 94.4]}})


func _wake_all() -> void:
	for r in doors.bots:
		if r is WorkerBot and not r.dead:
			(r as WorkerBot).wake()


func reset() -> void:
	phase = 0
	phase_t = 0.0
	_in_t = 0.0
	lv.alarm = false
	doors.clear()
	fight.reset()
	doors.hover = 3.8
	doors.hover_floor = F
	Config.ai_shot_slots = 4
	Config.ai_melee_slots = 3
	doors.force = null
	_riders.clear()
	_to_make = 0
	_faller.clear()
	riding = false
	done = false
	lift = 0.0
	ride_t = 0.0
	_stop_i = 0
	_stop_t = 0.0
	_speed = 0.0
	_board_t = 0.0
	car_up = false
	car_y = F - DEEP
	gate = 0.0
	_set_shaft(false)
	_pose()
	drums.arm("hall")
	drums.arm("ride", false)
	_crew()


## Five squads on the dock, each from a side he has not been shot at from yet, then the carriage's own. The first heavy comes with four robots and nothing else to look at; spiders crawl out behind him once he
## is in among the containers; a drone or two keeps him off the container tops.
func _squads() -> void:
	fight = FwhFight.new(doors)
	var low := func(P: Player) -> bool: return P.y < F + 3.0
	fight.squad("docks", [[d_w1, ["robot", "robot", "robot", "robot"], 0.4], [d_e1, ["robot", "robot", "robot", "robot"], 2.4]], {"rest": 0.0, "cue": func() -> void:
		lv.alarm = true
		lv.snd.alarm()})
	fight.squad("heavy", [[d_s1, ["robot", "robot", "gun", "robot", "robot"], 0.5], [tubes[0], ["drone"], 4.0]], {"after": 3, "when": low, "cue": func() -> void: lv.snd.say("h_heavy")})
	fight.squad("crawl", [[d_w2, ["robot", "robot", "robot", "robot"], 0.5], [vents[0], ["spider", "spider"], 2.4], [vents[1], ["spider", "spider"], 4.4]], {"after": 3, "when": low})
	fight.squad("both", [[d_e2, ["robot", "robot", "gun", "robot", "robot"], 0.5], [d_s2, ["robot", "robot", "robot"], 2.2], [tubes[2], ["drone"], 3.2], [tubes[3], ["drone"], 5.4]], {"rest": 1.8, "when": low})
	fight.squad("again", [[d_w1, ["robot", "robot", "robot"], 0.5], [d_e1, ["robot", "robot", "robot"], 1.4], [vents[1], ["spider", "spider", "spider"], 3.0], [tubes[1], ["drone"], 4.4]], {"after": 3, "when": low})


func _start() -> void:
	phase = 1
	phase_t = 0.0
	fight.start(0)


## The last wave: the carriage comes up out of the shaft with them standing on it (they are made one a frame, down in the dark).
func _send_up() -> void:
	car_y = F - DEEP
	_riders.clear()
	_rider_t = 0.0
	_to_make = 10
	lv.snd.motor(true)


func _make_rider() -> void:
	_to_make -= 1
	var row := _to_make / 4
	var c := _to_make % 4
	var kind := "gun" if row == 2 else "robot"           # (eight robots in front, the two heavies at the back)
	var r := doors.spawn(kind, Vector3(150.0 - 5.4 + 3.6 * float(c) + (3.6 if row == 2 else 0.0), car_y, 108.4 + 3.6 * float(row)), PI)
	if r == null:
		return
	r.set_meta(&"wave", "last")
	r.y = car_y
	r.yaw = PI
	FwhDoors.set_arriving(r, true, 0.0)
	_riders.append(r)


## The two ammo pods that stand on the carriage are there only when it is.
func _pods() -> void:
	for p in Game.combat.pickups:
		if p.y < F + 0.5 and p.x > PX0 and p.x < PX1 and p.z > PZ0 and p.z < PZ1:
			if not car_up:
				p.cd = 1e6
			elif p.cd > 1e5:
				p.cd = 0.0


func _pose() -> void:
	car.position.y = car_y
	car_solid.set_span(car_y - 1.2, car_y)
	_gate_solid.set_off(gate > 0.6)
	var e := gate * gate * (3.0 - 2.0 * gate)
	for i in 2:
		_gates[i].position.x = 150.0 + (-1.0 if i == 0 else 1.0) * (4.5 + 8.6 * e)
	node.position.y = lift
	for z: String in ["freight", "shaft"]:
		var q: FwhArt.Zone = lv.art.zones.get(z)
		if q != null:
			q.node.position.y = lift


func _on_car(P: Player) -> bool:
	return P != null and not P.dead and P.x > PX0 + 1.2 and P.x < PX1 - 1.2 and P.z > PZ0 + 1.4 and P.z < PZ1 - 1.0 and absf(P.y - F) < 1.4


func tick(dt: float, P: Player) -> void:
	alarm_tick("freight", dt)
	drums.update(dt, P)
	if lv.zone == "freight":
		_crane_tick()
	_clerk.tick(dt, P, lv.zone == "freight" and not riding)
	var c := Color(0.15, 0.85, 1.0) * (0.6 + 0.4 * sin(Game.time * 4.0)) if gate > 0.5 and not riding else (Color(1.0, 0.6, 0.12) if riding or phase == 6 else Color(0.5, 0.04, 0.02))
	_ring.albedo_color = c
	if P == null:
		return
	if lv.bo.cur().get("id", "") == "freight" and not P.dead and not riding and not done:
		_fight(dt, P)
	_arrive(dt)
	if riding:
		_ride(dt, P)
	_fall(dt)
	_pods()
	_pose()


func _fight(dt: float, P: Player) -> void:
	phase_t += dt
	var low := P.y < F + 3.0
	if phase == 0:
		if P.z > 66.0:
			_in_t += dt
		if (_in_t > 1.2 and P.z > 70.0) or _in_t > 5.0 or low:
			_start()
			_wake_all()
	elif phase < 6:
		fight.tick(dt, P)
		phase = fight.at
		if fight.over() and fight.t > 8.0 and (fight.alive() <= 2 or (fight.t > 24.0 and fight.alive() <= 6)):
			phase = 6
			phase_t = 0.0
			_send_up()
			lv.snd.say("h_car")
	elif phase == 6:
		if car_up and gate >= 1.0 and _riders.is_empty() and phase_t > 10.0:
			phase = 7
	elif doors.left("last") == 0 and lv.alarm:
		lv.alarm = false
	if phase >= 6 and car_up and gate >= 1.0:
		_board_t = _board_t + dt if _on_car(P) and _riders.is_empty() else 0.0
		if _board_t > 0.9:
			_depart(P)


## The carriage on its way up with the last wave, its gate, and the walk off it.
func _arrive(dt: float) -> void:
	if phase < 6 or riding:
		return
	if not car_up:
		if _to_make > 0:
			_make_rider()
		car_y = minf(F, car_y + dt * clampf((F - car_y) * 1.6, 1.2, 8.0))
		for r in _riders:
			r.y = car_y
		if car_y >= F - 0.005:
			car_y = F
			car_up = true
			Game.fx.shake = maxf(Game.fx.shake, 0.35)
			lv.snd.motor(false)
			lv.snd.ding(Vector3(150.0, F + 3.0, PZ0))
			drums.arm("ride")
		return
	_rider_t += dt
	if _rider_t > 0.4:
		gate = minf(1.0, gate + dt / 0.9)
	for i in range(_riders.size() - 1, -1, -1):
		var r := _riders[i]
		if r.dead or r.gone:
			_riders.remove_at(i)
			continue
		if _rider_t > 1.1 + 0.25 * float(i % 4):
			FwhDoors.set_arriving(r, true, FwhDoors.WALK, Vector3.FORWARD)
			r.z -= FwhDoors.WALK * dt
			r.yaw = PI
			if r.z < PZ0 - 2.2 - float(i % 3) or _rider_t > 7.0:
				doors._release(r)
				_riders.remove_at(i)


# ---- the ride -----------------------------------------------------------------------------------------------------------------------------------------------------------------

func _depart(_P: Player) -> void:
	riding = true
	ride_t = 0.0
	_stop_i = 0
	_stop_t = 0.0
	_speed = 0.0
	lv.alarm = false
	_set_shaft(true)
	doors.force = ride_nav
	lv.snd.motor(true)
	lv.snd.say("h_ride")
	if lv.bo.cur_obj().get("id", "") == "carriage":
		lv.bo.complete_objective()
	# whoever is not aboard is left behind
	for r in doors.bots:
		if not r.dead and not _aboard(r):
			r.set_meta(&"left", true)


func _aboard(r: Robot) -> bool:
	return r.x > PX0 - 6.5 and r.x < PX1 + 6.5 and r.z > PZ0 and r.z < PZ1


func _ride(dt: float, P: Player) -> void:
	ride_t += dt
	gate = maxf(0.0, gate - dt / 0.8)
	if gate > 0.0:
		return
	# Freight is gone above: its stragglers with it
	if lift > 3.0:
		for r in doors.bots.duplicate():
			if r.has_meta(&"left"):
				doors.bots.erase(r)
				Game.despawn_enemy(r)
		if drums != null and lift < 4.0:
			drums.arm("hall", false)
	var next: float = float((FLOORS[_stop_i] as Dictionary).at) if _stop_i < FLOORS.size() else DEEP
	if _stop_t > 0.0:
		_stop_t -= dt
		_speed = 0.0
		var pair: Array = stops[_stop_i]
		var waiting := false
		for d: Variant in pair:
			if d != null and not (d as FwhDoors.Door).queue.is_empty():
				waiting = true
		if _stop_t <= 0.0 and not waiting and _clear_doorways(P, dt):
			_stop_i += 1
			_shut_guards(true)
			lv.snd.motor(true)
			return
		_stop_t = maxf(_stop_t, 1e-5)
		return
	if lift < DEEP:
		# it eases into every floor
		var want := clampf((next - lift) * 1.4, 0.35, 1.7)
		_speed = move_toward(_speed, want, dt * 1.6)
		lift = minf(next, lift + _speed * dt)
		for w in _winch:
			w.rotation.x += _speed * dt * 0.9
		Game.fx.shake = maxf(Game.fx.shake, 0.035)
		if lift >= next - 0.002:
			lift = next
			lv.snd.motor(false)
			lv.snd.ding(Vector3(150.0, F + 3.0, 114.0))
			if _stop_i < FLOORS.size():
				_arrive_floor()
			else:
				done = true
				lv.snd.say("h_scrap")
				down()
				doors.force = ride_nav      # (whoever is still aboard fights on)


## A floor: its doors open and its staff gets on.
func _arrive_floor() -> void:
	var f: Dictionary = FLOORS[_stop_i]
	_stop_t = 2.6
	_shut_guards(false)
	var pair: Array = stops[_stop_i]
	for i in 2:
		var d: Variant = pair[i]
		if d == null:
			continue
		var dd: FwhDoors.Door = d
		doors.send(dd, f.west if i == 0 else f.east, "ride", 0.2)
		dd.opened = true
	for k in int(f.down):
		_faller.append({"t": 0.5 + 0.5 * float(k), "r": null, "x": 150.0 + randf_range(-5.0, 5.0), "z": 114.0 + randf_range(-5.0, 5.0)})
	lv.snd.say(["h_b1", "h_b2", "h_b3"][_stop_i])


func _shut_guards(on: bool) -> void:
	for s in _guards:
		s.set_off(not on)


## Nobody, he least of all, is left standing in a doorway when it moves off: a robot still in one is made to step aboard.
func _clear_doorways(P: Player, dt: float) -> bool:
	var ok := P == null or P.dead or (P.x > PX0 + 0.5 and P.x < PX1 - 0.5)
	for r in doors.bots:
		if not r.dead and not r.gone and absf(r.z - 114.0) < 4.0 and (r.x < PX0 + 0.8 or r.x > PX1 - 0.8):
			r.x += 4.5 * dt * (1.0 if r.x < 150.0 else -1.0)
			ok = false
	return ok


## Drones that come down the shaft after him.
func _fall(dt: float) -> void:
	for i in range(_faller.size() - 1, -1, -1):
		var f := _faller[i]
		f.t = float(f.t) - dt
		if float(f.t) > 0.0:
			continue
		if f.r == null:
			var r := doors.spawn("drone", Vector3(float(f.x), F + 26.0, float(f.z)), randf() * TAU)
			if r == null:
				_faller.remove_at(i)
				continue
			r.set_meta(&"wave", "ride")
			FwhDoors.set_arriving(r, true, 0.0)
			f.r = r
		var q: Robot = f.r
		q.y -= 10.0 * dt
		if q.dead or q.y < F + 6.0:
			doors._release(q)
			_faller.remove_at(i)


func _crane_tick() -> void:
	var u := mach.t * 0.05
	var x := 150.0 + 22.0 * sin(u)
	var z := 80.5 + 4.0 * sin(u * 0.7)
	_crane.position.z = z
	_load.position = Vector3(x, 9.0, z)


func stages(bo: Blockout) -> void:
	bo.stage({"id": "freight", "name": "FREIGHT", "spawn": {"x": 150.0, "y": G + 0.05, "z": 67.0, "yaw": 0.0},
		"on_enter": func(_b: Blockout, _o: Dictionary) -> void:
			lv.section("Roof").call(&"ensure_open")
			lv.snd.hush()
			reset()
			(lv.section("Machine").get(&"d_freight") as FwhDoors.Door).opened = true
			lv.snd.say("h_freight"),
		"objectives": [
			{"id": "down", "kind": "custom", "text": "Down to the dock", "at": [128.0, F, 70.0], "radius": 3.0, "guide": false,
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return P.y < F + 2.0 and P.grounded and P.z > 66.0},
			{"id": "carriage", "kind": "custom", "text": "Take the freight carriage down", "at": [150.0, F, 108.0], "radius": 3.0, "guide": false, "spawn": {"x": 150.0, "y": F + 0.05, "z": 77.0, "yaw": 0.0},
				"on_start": func(_b: Blockout, o: Dictionary) -> void:
					if o.get("retry", false):
						reset()
						_start()
						_wake_all(),
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return riding},
			{"id": "ride", "kind": "custom", "text": "Ride it down", "at": [150.0, F, 114.0], "radius": 8.0, "guide": false, "spawn": {"x": 150.0, "y": F + 0.05, "z": 116.0, "yaw": PI},
				"on_start": func(_b: Blockout, o: Dictionary) -> void:
					if o.get("retry", false):
						reset()
						doors.drop_bots()
						phase = 7
						car_up = true
						car_y = F
						drums.arm("hall", false)
						drums.arm("ride")
						_depart(null),
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return done and P.z > PZ1 + 1.0},
		]})


func leave() -> void:
	drums.dispose()


func seen(z: String, cam: Vector3) -> void:
	var on := z == "freight" or (z == "machine" and (lv.section("Machine").get(&"d_freight") as FwhDoors.Door).open_f > 0.0 and cam.z > 30.0)
	var from_scrap := z == "scrap" and done and cam.z < 150.0
	lv.art.show_zone("freight", on and lift < 30.0)
	lv.art.show_zone("shaft", z == "freight" or from_scrap)
	node.visible = on or from_scrap
	car.visible = on or from_scrap


func outside_at(cam: Vector3) -> float:
	if cam.x > X0 - 1.0 and cam.x < X1 + 1.0 and cam.z > 62.0 and cam.z < Z1 + 1.0:
		return 0.0
	return -1.0
