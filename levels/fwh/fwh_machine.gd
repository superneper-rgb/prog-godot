extends FwhSection
## FOINT WAREHOUSE, THE MACHINE HALL: where the cargo pods are pressed. No floor, only machinery over a furnace: two long leaps, three pistons that never stop, a ride on a turning gear, along a pair of
## coupling rods, and a run down a belt under three presses that lift one after the other, as fast as he runs. Nothing is waited for: every machine can be stepped on whenever he gets there. A missed
## jump, or a press, costs a second: back on the last landing. No fight.

const X0 := 146.0
const X1 := 210.0
const Z0 := 0.0
const Z1 := 62.0
const PIT := -26.0
const CEIL := 22.0
## Everything small that stands here, one line each (FwhProps): delete or change a line and restart.
const PROPS: Array = [
	["crate_cream", 148.0, -4.2, 47.6, 0.0, 1.1],
	["crate_teal", 147.6, -4.2, 58.6, 5.73, 1.1],
	["crate_red", 147.6, -3.1, 58.6, 11.459, 1.1],
	["crate_cream", 147.6, -2.0, 58.6, 17.189, 1.1],
	["poster_leap", 148.4, 3.0, 36.9, -90.0, 0.0],
	["poster_against", 182.6, -4.2, 54.6, 90.0, 0.0],
]
const TOP := 3.0               # where he comes in
const LOW := -4.2              # the press line
const GEAR := Vector3(187.0, -1.4, 10.0)
const GEAR_R := 8.0
const ROD_R := 0.6
const ROD_T := 2.4
const RODS: Array = [[25.2, -2.6, 0.0], [37.2, -3.4, PI * 0.5]]        # z of the middle, height, phase
const PISTONS: Array = [[26.4, 1.5, 0.0], [21.4, 0.7, 0.36], [16.4, -0.1, 0.7]]      # z, mean height, phase
const PRESSES: Array[float] = [174.0, 167.0, 160.0]
const PRESS_T := 3.0
const PRESS_LAG := 0.85        # one press lifts this long after the one before: a run carries him through all three
const PRESS_UP := 3.6

var d_freight: FwhDoors.Door
var _pads := {}                # landing -> its pad
var _wheels: Array[Node3D] = []
var _fly: Array[Node3D] = []
var _lamps: Array = []         # [material, light, index]
var _before_presses: FwhMachines.Pad
var _slammed: Array[bool] = [false, false, false]
var _sweep := false            # Sorting's stragglers are still about: gone once he is across the first gap and cannot see them


func _init(p_lv: FwhLevel) -> void:
	super(p_lv, "Machine")


func build() -> void:
	lay.zone = "machine"
	var t := 0.8
	# ---- the hall
	lay.box("wallm", X0 - t, X0, PIT, CEIL, Z0, 31.0)
	lay.box("wallm", X0 - t, X0, PIT, TOP, 31.0, 37.0)
	lay.box("wallm", X0 - t, X0, TOP + 6.0, CEIL, 31.0, 37.0)
	lay.box("wallm", X0 - t, X0, PIT, CEIL, 37.0, Z1)
	lay.box("wallm", X1, X1 + t, PIT, CEIL, Z0, Z1)
	lay.box("wallm", X0 - t, X1 + t, PIT, CEIL, Z0 - t, Z0)
	lay.box("wallm", X0 - t, 147.0, PIT, CEIL, Z1, Z1 + t)
	lay.box("wallm", 147.0, 153.0, PIT, LOW, Z1, Z1 + t)
	lay.box("wallm", 147.0, 153.0, LOW + 6.0, CEIL, Z1, Z1 + t)
	lay.box("wallm", 153.0, X1 + t, PIT, CEIL, Z1, Z1 + t)
	lay.box("ceiling", X0 - t, X1 + t, CEIL, CEIL + 1.0, Z0 - t, Z1 + t)
	lay.slab("trench", X0, X1, Z0, Z1, PIT, 1.0, {"id": "pit"})
	lv.kills.append([X0 - 0.5, X1 + 0.5, Z0, Z1, -13.0])
	# ---- 1: the long leaps
	_landing("M0", X0, 149.4, 30.0, 38.0, TOP, {"x": 147.4, "y": TOP + 0.05, "z": 34.0, "yaw": PI * 0.5})
	# (8 m of it: the leap takes a second to come back after landing, and he must be able to run straight into the next)
	mach.pad(157.0, 163.6, 41.6, 45.4, 3.2, PI)
	_landing("P1", 154.2, 162.2, 31.0, 37.0, TOP, {"x": 160.0, "y": TOP + 0.05, "z": 34.0, "yaw": PI * 0.5})
	_landing("P2", 167.4, 172.6, 30.0, 38.0, 2.2, {"x": 170.0, "y": 2.25, "z": 34.5, "yaw": PI})
	# (off the way: a control cabin's roof, a leap across from the first plinth)
	lay.slab("landing", 157.0, 163.6, 41.6, 45.4, 3.2, 0.5, {"id": "pocket"})
	# ---- 2: three pistons
	for p: Array in PISTONS:
		var z: float = p[0]
		var y: float = p[1]
		var ph: float = p[2]
		var n := lv.art.model("piston", node)
		n.position = Vector3(170.0, y, z)
		var s := lv.world.add({"kind": "box", "cx": 170.0, "cz": z, "hx": 1.4, "hz": 1.4, "bottom": y - 0.6, "top": y, "tag": "piston"})
		mach.mover(s, n, func(tt: float) -> Vector3: return Vector3(0.0, 0.5 * sin(TAU * (tt / 2.4 + ph)), 0.0))
		lay.pieces.append({"zone": "machine", "style": "piston", "kind": "piston", "at": [170.0, y, z], "o": {}})
	_landing("M1", 164.0, 176.4, 5.6, 12.8, -0.6, {"x": 170.0, "y": -0.55, "z": 9.4, "yaw": PI * 0.5})
	# ---- 3: the gear
	var g := lv.art.model("gear", node)
	g.position = GEAR
	var gs := lv.world.add({"kind": "disc", "cx": GEAR.x, "cz": GEAR.z, "r": GEAR_R, "bottom": GEAR.y - 1.2, "top": GEAR.y, "tag": "gear"})
	mach.turner(gs, g, 0.42)
	lv.world.add({"kind": "disc", "cx": GEAR.x, "cz": GEAR.z, "r": 2.2, "bottom": GEAR.y, "top": GEAR.y + 2.6, "tag": "gear_hub"})
	# ---- 4: the coupling rods
	for r: Array in RODS:
		var z: float = r[0]
		var y: float = r[1]
		var ph: float = r[2]
		var n := lv.art.model("rod", node)
		n.position = Vector3(187.0, y, z)
		var s := lv.world.add({"kind": "box", "cx": 187.0, "cz": z, "hx": 1.4, "hz": 4.8, "bottom": y - 0.7, "top": y, "tag": "rod"})
		mach.mover(s, n, func(tt: float) -> Vector3:
			var a := TAU * tt / ROD_T + ph
			return Vector3(0.0, ROD_R * sin(a), ROD_R * cos(a)))
		for wz: float in [z - 2.9, z + 2.9]:
			for sx: float in [-1.0, 1.0]:
				var w := lv.art.model("drive_wheel", node)
				w.position = Vector3(187.0 + sx * 2.35, y - 0.45, wz)
				w.set_meta(&"ph", ph)
				w.set_meta(&"sx", sx)
				if sx < 0.0:
					w.scale = Vector3(-1.0, 1.0, 1.0)
				_wheels.append(w)
				lay.guard(187.0 + sx * 2.35 - 0.28, 187.0 + sx * 2.35 + 0.28, y - 2.4, y + 1.6, wz - 1.6, wz + 1.6, "wheel")
	_landing("M2", 180.5, 194.0, 44.4, 56.0, LOW, {"x": 186.0, "y": LOW + 0.05, "z": 50.0, "yaw": -PI * 0.5})
	_before_presses = mach.pads[mach.pads.size() - 1]
	# ---- 5: the presses
	lv.belt(Vector3(180.4, LOW, 50.0), Vector3(154.8, LOW, 50.0), 4.4, 2.2, {"id": "press"})
	for k in PRESSES.size():
		_press(k)
	_landing("M3", X0, 154.6, 46.0, Z1, LOW, {"x": 150.0, "y": LOW + 0.05, "z": 52.0, "yaw": 0.0})
	d_freight = doors.door("freight", Vector3(150.0, LOW, Z1), Vector3.FORWARD, node, {"w": 6.0, "h": 6.0, "exit": true, "auto": true, "near": 10.0})
	lv.curtains.add(Vector3(150.0, LOW, 65.6), Vector3.FORWARD, 6.0, 6.0, Color(0.09, 0.12, 0.18), Color(0.06, 0.05, 0.075))
	# ---- what turns for its own sake
	for f: Array in [[158.0, 2.0, 18.0, 1.0], [203.0, 0.0, 34.0, 1.15]]:
		var w := lv.art.model("flywheel", node)
		w.position = Vector3(float(f[0]), float(f[1]), float(f[2]))
		w.scale = Vector3.ONE * float(f[3])
		_fly.append(w)
	# ---- lamps for whoever crosses
	var cold := Color(0.78, 0.86, 1.0)
	for p: Array in [[148.5, 8.5, 34.0], [158.0, 8.5, 34.0], [170.0, 8.0, 33.0], [170.0, 7.0, 22.0], [170.0, 6.0, 10.0], [182.0, 5.0, 10.0], [191.0, 5.0, 12.0], [187.0, 4.0, 24.0], [187.0, 3.5, 36.0], [187.0, 2.5, 50.0],
			[177.0, 2.0, 50.0], [163.5, 2.0, 50.0], [150.0, 2.0, 50.0], [150.0, 2.0, 58.0], [160.0, 8.0, 43.5]]:
		lv.lamp(Vector3(float(p[0]), float(p[1]), float(p[2])), cold, 2.2, 12.0, node)
	for p: Array in [[151.8, -3.0, 34.0], [165.0, -3.0, 34.0], [170.0, -6.0, 20.0], [187.0, -8.0, 12.0], [187.0, -9.0, 31.0], [170.0, -9.0, 50.0], [200.0, -10.0, 50.0]]:
		lv.lamp(Vector3(float(p[0]), float(p[1]), float(p[2])), Color(1.0, 0.38, 0.12), 3.2, 15.0, node)
	FwhProps.build(lv, node, "machine", PROPS)
	lv.plate(Vector3(148.4 - 0.07, TOP + 0.46, 36.9), Vector2(-1, 0), "leap")
	lv.plate(Vector3(182.6 + 0.07, LOW + 0.46, 54.6), Vector2(1, 0), "sprint")


func _landing(id: String, x0: float, x1: float, z0: float, z1: float, y: float, spawn: Dictionary) -> void:
	lay.slab("landing", x0, x1, z0, z1, y, 0.8, {"id": id})
	_pads[id] = mach.pad(x0, x1, z0, z1, y, 0.0, spawn)


## One press over the belt: a head that slams down and lifts again, its lamp green while the way under it is clear.
func _press(k: int) -> void:
	var x: float = PRESSES[k]
	var lag := PRESS_LAG * float(k)
	for s: float in [-1.0, 1.0]:
		lay.box("press", x - 1.2, x + 1.2, LOW - 1.2, LOW + 9.4, 50.0 + s * 3.4 - 0.9, 50.0 + s * 3.4 + 0.9, {"id": "press"})
	var n := lv.art.model("press_head", node)
	n.position = Vector3(x, LOW + PRESS_UP, 50.0)
	var so := lv.world.add({"kind": "box", "cx": x, "cz": 50.0, "hx": 1.9, "hz": 2.3, "bottom": LOW + PRESS_UP, "top": LOW + PRESS_UP + 2.4, "tag": "press"})
	var m := mach.mover(so, n, func(tt: float) -> Vector3: return Vector3(0.0, -PRESS_UP * FwhMachinePress.down(tt - lag), 0.0))
	m.carry = false
	m.hazard = func(P: Player) -> void: _caught(P)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for sx: float in [-1.0, 1.0]:
		var lm := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 0.4, 1.8)
		lm.mesh = bm
		lm.material_override = mt
		lm.position = Vector3(x + sx * 1.48, LOW + 7.0, 50.0)
		lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(lm)
	var l := lv.lamp(Vector3(x + 2.4, LOW + 6.2, 50.0), Color.GREEN, 1.6, 8.0, node)
	_lamps.append([mt, l, k])


## Under a press: back on the landing before them.
func _caught(P: Player) -> void:
	lv.world.spawn.merge(_before_presses.spawn, true)
	mach.last_pad = _before_presses
	lv.fall_back(P)
	Game.fx.shake = maxf(Game.fx.shake, 0.5)


func tick(dt: float, P: Player) -> void:
	if lv.zone != "machine":
		return
	if _sweep and P != null and P.x > 153.5:
		_sweep = false
		doors.drop_bots()
	for w in _wheels:
		w.rotation.x = -(TAU * mach.t / ROD_T + float(w.get_meta(&"ph")))
	for i in _fly.size():
		_fly[i].rotation.x += dt * (1.6 if i == 0 else -1.1)
	for q: Array in _lamps:
		var k: int = q[2]
		var u := FwhMachinePress.phase(mach.t - PRESS_LAG * float(k))
		var safe := u < 0.48 or u > 0.86
		var c := Color(0.4, 0.85, 1.0) if safe else Color(1.0, 0.1, 0.05)
		(q[0] as StandardMaterial3D).albedo_color = c
		(q[1] as OmniLight3D).light_color = c
		var hit := u > 0.6 and u < 0.7
		if hit and not _slammed[k]:
			lv.snd.press(Vector3(PRESSES[k], LOW, 50.0))
			lv.puffs.vent(Vector3(PRESSES[k], LOW + 0.4, 52.6), Vector3(0.0, 0.3, 1.0))
			lv.puffs.vent(Vector3(PRESSES[k], LOW + 0.4, 47.4), Vector3(0.0, 0.3, -1.0))
			if P != null and absf(P.x - PRESSES[k]) < 14.0 and absf(P.z - 50.0) < 8.0:
				Game.fx.shake = maxf(Game.fx.shake, 0.18)
		_slammed[k] = hit


func stages(bo: Blockout) -> void:
	bo.stage({"id": "machine", "name": "MACHINE HALL", "spawn": {"x": 147.0, "y": TOP + 0.05, "z": 34.0, "yaw": PI * 0.5},
		"on_enter": func(_b: Blockout, o: Dictionary) -> void:
			lv.section("Roof").call(&"ensure_open")
			if o.get("retry", false):
				doors.clear()
			else:
				_sweep = true
			lv.alarm = false
			(lv.section("Sorting").get(&"d_exit") as FwhDoors.Door).opened = true
			lv.snd.say("h_mach"),
		"objectives": [
			{"id": "leaps", "kind": "custom", "done": landed(_pads["P2"]), "text": "Cross the Machine Hall", "at": [170.0, 2.2, 34.0], "radius": 3.4, "guide": false},
			{"id": "pistons", "kind": "custom", "done": landed(_pads["M1"]), "text": "Cross the Machine Hall", "at": [170.0, -0.6, 9.2], "radius": 4.6, "guide": false, "spawn": {"x": 170.0, "y": 2.25, "z": 34.5, "yaw": PI}},
			{"id": "gear", "kind": "custom", "done": landed(_pads["M2"]), "text": "Cross the Machine Hall", "at": [187.0, LOW, 50.0], "radius": 5.6, "guide": false, "spawn": {"x": 170.0, "y": -0.55, "z": 9.4, "yaw": PI * 0.5}},
			{"id": "presses", "kind": "custom", "done": landed(_pads["M3"]), "text": "Under the presses", "at": [150.0, LOW, 52.0], "radius": 5.0, "guide": false, "spawn": {"x": 186.0, "y": LOW + 0.05, "z": 50.0, "yaw": -PI * 0.5}},
			{"id": "out", "kind": "custom", "text": "Into Freight", "at": [150.0, LOW, Z1], "radius": 3.0, "guide": false, "spawn": {"x": 150.0, "y": LOW + 0.05, "z": 52.0, "yaw": 0.0},
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return P.z > Z1 + 2.6 and P.x > 140.0},
		]})


func seen(z: String, cam: Vector3) -> void:
	var s := lv.section("Sorting")
	var on := z == "machine" or (z == "sorting" and (s.get(&"d_exit") as FwhDoors.Door).open_f > 0.0 and cam.x > 108.0) or (z == "freight" and d_freight.open_f > 0.0 and cam.z < 84.0)
	lv.art.show_zone("machine", on)
	node.visible = on


func outside_at(cam: Vector3) -> float:
	if cam.x > X0 - 1.0 and cam.x < X1 + 1.0 and cam.z > Z0 - 1.0 and cam.z < Z1 + 1.0:
		return 0.0
	return -1.0
