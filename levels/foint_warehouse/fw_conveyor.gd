extends FwSection
## FOINT WAREHOUSE's conveyor run (new 2026-11-23): the outbound parcel line between Dispatch and Sorting, the level's first real platforming. From Dispatch's way out you go down the
## gallery on the line's own machinery: a belt that carries you with parcels riding it and two kicker arms that sweep it (a lamp goes amber, then red, then the arm fires), a drop,
## two lift tables pumping out of step, a belt running against you with parcels coming at you, a shuttle across the last gap, and the drop to Sorting's door. Under it all a pit:
## a fall puts you back on the last landing you stood on, never costs health.

const X0 := -10.0
const X1 := 14.0
const Z0 := -11.4
const Z1 := 38.0
const PIT := -2.0          # the pit's floor (falls reset above it)
const CY := 22.0           # the gallery's ceiling
const TOP := 14.0          # Dispatch's floor, where the line starts
const END_Y := 4.0         # Sorting's floor, where it ends

var _kick_lamps: Array = []      # [material, mover, phase]
var _rollers: Array[Node3D] = []


func _init(p_lv: FointWarehouseLevel) -> void:
	super(p_lv, "Conveyor")


func build() -> void:
	var b := kit.b
	# the gallery: tall walls, the pit at the bottom, cold tubes overhead
	kit.hall(X0, X1, Z0, Z1, PIT, CY, {"sides": "new", "bay": 6.0, "dado": 6.0, "clad": "clad_blue", "floor": "floor_dirty", "open": [{"side": "n", "c": -1.5, "w": 6.6, "h": 6.0, "y": END_Y},
		{"side": "w", "c": -5.0, "w": 1.8, "h": 1.5, "y": TOP - 0.3}, {"side": "e", "c": 25.0, "w": 1.8, "h": 1.5, "y": 6.7}]})
	b.box("void", X0, X1, PIT - 0.1, PIT + 0.02, Z0, Z1, false)
	# the landing out of Dispatch (the short corridor through the wall)
	kit.deck(-3.4, 3.4, Z0, -7.0, TOP, {"rails": "ew", "thick": 0.4, "legs": PIT})
	kit.b.box("p_dark", -3.4, 3.4, TOP - 0.4, TOP, -12.0, Z0, false)
	kit.solid(-3.4, 3.4, TOP - 0.4, TOP, -12.0, Z0, "floor")
	mach.pad(-3.4, 3.4, Z0, -7.2, TOP, 0.0)
	kit.sign("OUTBOUND LINE 2", Vector3(-3.35, TOP + 3.2, -9.0), PI * 0.5, 0.32, Color(0.35, 0.95, 0.9), "p_dark", true)
	# ---- belt A: carries you north, parcels riding it, two kickers sweeping it ----
	var a_z0 := -7.0
	var a_z1 := 8.0
	belt(Vector3(0.0, TOP, a_z0), Vector3(0.0, TOP, a_z1), 2.4, 2.2, PIT)
	# the parcels come in from the west through a curtain in the wall on a short infeed, and join the belt
	belt(Vector3(X0 + 0.1, TOP, -5.0), Vector3(-1.25, TOP, -5.0), 1.4, 2.2, PIT)
	_strip_curtain_x(Vector3(X0 + 0.2, TOP, -5.0), 1.6)
	kit.b.box("void", X0 - 1.4, X0 - 0.6, TOP - 0.4, TOP + 1.3, -6.0, -4.0, false)
	var a_path: Array[Vector3] = [Vector3(X0 - 1.0, TOP, -5.0), Vector3(0.0, TOP, -5.0), Vector3(0.0, TOP, a_z1)]
	for k in 3:
		_parcel_on(a_path, 2.2, k, 3)
	_kicker(Vector3(0.0, TOP, -1.0), 1.0, 2.6, 0.0)
	_kicker(Vector3(0.0, TOP, 4.2), -1.0, 2.6, 0.5)
	# ---- the first drop, onto a landing, then two lift tables out of step ----
	kit.deck(-2.2, 2.2, 9.0, 12.4, 11.5, {"rails": "nw", "legs": PIT, "frame": "p_teal"})
	mach.pad(-2.2, 2.2, 9.0, 12.4, 11.5, PI * 0.5)
	_lift_table(Vector3(5.0, 0.0, 10.7), 9.2, 11.6, 3.4, 0.0)
	_lift_table(Vector3(8.6, 0.0, 10.7), 7.6, 10.0, 3.4, 0.5)
	# ---- belt C: against you, parcels coming at you, up the east side ----
	var c_z0 := 12.6
	var c_z1 := 27.6
	kit.deck(10.2, 12.8, 10.0, 12.6, 7.0, {"rails": "e", "legs": PIT, "frame": "p_teal"})
	mach.pad(10.2, 12.8, 10.0, 12.6, 7.0, 0.0)
	belt(Vector3(11.5, 7.0, c_z1), Vector3(11.5, 7.0, c_z0), 2.4, 3.2, PIT)
	belt(Vector3(X1 - 0.1, 7.0, 25.0), Vector3(12.75, 7.0, 25.0), 1.4, 3.2, PIT)
	_strip_curtain_x(Vector3(X1 - 0.2, 7.0, 25.0), 1.6)
	kit.b.box("void", X1 + 0.6, X1 + 1.4, 6.6, 8.3, 24.0, 26.0, false)
	var c_path: Array[Vector3] = [Vector3(X1 + 1.0, 7.0, 25.0), Vector3(11.5, 7.0, 25.0), Vector3(11.5, 7.0, c_z0)]
	for k in 3:
		_parcel_on(c_path, 3.2, k + 3, 3)
	kit.deck(9.0, 13.4, 27.8, 31.6, 7.0, {"rails": "ne", "legs": PIT, "frame": "p_teal"})
	mach.pad(9.0, 13.4, 27.8, 31.6, 7.0, -PI * 0.5)
	# ---- the shuttle west across the last gap, then down to Sorting's door ----
	_shuttle(Vector3(7.4, 6.2, 29.7), Vector3(-6.0, 0.0, 0.0), 4.6)
	kit.deck(-6.2, 1.2, 32.6, Z1, END_Y, {"rails": "", "legs": PIT, "thick": 0.4})
	kit.deck(-6.2, -2.6, 28.0, 32.6, END_Y, {"rails": "w", "legs": PIT})
	mach.pad(-6.2, 1.2, 32.6, Z1, END_Y, 0.0)
	kit.sign("SORTING", Vector3(-1.5, END_Y + 7.4, Z1 - 0.32), PI, 0.9, Color(0.35, 0.95, 0.9), "p_dark", true)
	# light: cold tubes along the gallery, amber over each machine, a teal wash from the pit
	for zz: float in [-6.0, 2.0, 10.0, 18.0, 26.0, 34.0]:
		for xx: float in [-4.0, 8.0]:
			kit.lamp("tube", Vector3(xx, CY - 2.2, zz), "cool", {"hang": CY, "energy": 0.85, "reach": 13.0, "light": (int(zz) / 8) % 2 == int(xx > 0.0)})
	kit.lamp("bay", Vector3(0.0, TOP + 6.5, -1.0), "warm", {"hang": CY, "energy": 0.9, "reach": 10.0, "shaft": 5.5, "r1": 2.4})
	kit.lamp("bay", Vector3(7.0, 15.0, 10.7), "warm", {"hang": CY, "energy": 0.9, "reach": 11.0, "shaft": 6.0, "r1": 2.6})
	kit.lamp("bay", Vector3(11.5, 13.0, 20.0), "warm", {"hang": CY, "energy": 0.9, "reach": 10.0, "shaft": 5.0, "r1": 2.4})
	kit.lamp("bay", Vector3(4.0, 11.5, 30.0), "warm", {"hang": CY, "energy": 0.9, "reach": 10.0, "shaft": 5.0, "r1": 2.4})
	# work lights down at the route, where the jumps are
	kit.light(Vector3(-4.0, TOP + 3.0, 0.0), "cool", 1.3, 12.0)
	kit.light(Vector3(5.0, 14.0, 10.5), "warm", 1.4, 11.0)
	kit.light(Vector3(9.0, 10.5, 19.0), "cool", 1.3, 12.0)
	kit.light(Vector3(5.0, 9.5, 31.0), "warm", 1.2, 11.0)
	kit.light(Vector3(-3.0, END_Y + 3.5, 35.0), "teal", 1.2, 10.0)
	kit.light(Vector3(2.0, PIT + 1.5, 10.0), "teal", 1.2, 16.0)
	kit.light(Vector3(4.0, PIT + 1.5, 28.0), "teal", 1.0, 14.0)
	# the pit's floor: dead belts and rollers down in the dark
	for zz: float in [-4.0, 6.0, 16.0, 26.0]:
		kit.bbox("p_dark", -8.0, 12.0, PIT, PIT + 0.6, zz - 1.2, zz + 1.2, 0.04, false)
	kit.commit(node, "_conveyor")


## Rubber strip curtain in a wall opening a belt comes through (the opening runs along z, the belt along x).
func _strip_curtain_x(at: Vector3, w: float) -> void:
	kit.bbox("p_dark", at.x - 0.15, at.x + 0.15, at.y + 1.45, at.y + 1.7, at.z - w * 0.5 - 0.15, at.z + w * 0.5 + 0.15, 0.02, false)
	var n := 7
	for i in n:
		var z := at.z - w * 0.5 + w * (float(i) + 0.5) / float(n)
		kit.obbox("black", Transform3D(Basis.IDENTITY, Vector3(at.x, at.y + 0.76, z)), Vector3(0.006, 0.68, w / float(n) * 0.46), 0.0)


## Parcel k of `count` riding a line of belts (pts: in through the wall, along, to the far end) at `speed`; it tips off the end into the pit and comes round again out of sight.
func _parcel_on(pts: Array[Vector3], speed: float, k: int, count: int) -> void:
	var lens: Array[float] = []
	var L := 0.0
	for i in pts.size() - 1:
		lens.append(pts[i].distance_to(pts[i + 1]))
		L += lens[i]
	var a := pts[0]
	var last_dir := (pts[-1] - pts[-2]).normalized()
	var size := Vector3(0.95, 0.75, 0.95) if k % 2 == 0 else Vector3(1.05, 0.95, 0.85)
	var n := Node3D.new()
	n.position = a
	node.add_child(n)
	var pb := kit.builder()
	kit.obbox("card" if k % 3 != 1 else "card_dark", Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5, 0)), size * 0.5, 0.03, pb)
	kit.obbox("tape", Transform3D(Basis.IDENTITY, Vector3(0, size.y + 0.002, 0)), Vector3(0.06, 0.004, size.z * 0.5), 0.0, pb)
	kit.obbox("p_white", Transform3D(Basis.IDENTITY, Vector3(size.x * 0.5 + 0.002, size.y * 0.55, 0.1)), Vector3(0.002, 0.12, 0.18), 0.0, pb)
	pb.commit(n)
	var s := kit.solid(a.x - size.x * 0.5, a.x + size.x * 0.5, a.y, a.y + size.y, a.z - size.z * 0.5, a.z + size.z * 0.5, "parcel")
	var tail := 4.0      # metres of travel spent tipping off the end and out of sight
	var cycle := (L + tail) / speed
	var start := cycle * float(k % count) / float(count)
	mach.mover(s, n, func(t: float) -> Vector3:
		var u := fposmod(t + start, cycle) * speed
		if u <= L:
			var d := u
			for i in lens.size():
				if d <= lens[i]:
					return pts[i].lerp(pts[i + 1], d / maxf(lens[i], 0.001)) - a
				d -= lens[i]
			return pts[-1] - a
		var f := (u - L) / speed
		if f < 0.8:
			return pts[-1] - a + last_dir * (f * speed * 0.7) + Vector3(0, -9.8 * f * f, 0)
		return pts[0] - a + Vector3(-last_dir.x * 0.0, -40.0, 0))


## A kicker arm by a belt at `at` (the belt's centre line): a paddle that waits outside the belt on the `from` side (x sign), lamp amber, then red, then sweeps across it and back.
func _kicker(at: Vector3, from: float, period: float, phase: float) -> void:
	var out := at + Vector3(from * 2.1, 0.0, 0.0)
	var n := Node3D.new()
	n.position = out
	node.add_child(n)
	var kb := kit.builder()
	kit.obbox("hazard", Transform3D(Basis.IDENTITY, Vector3(0, 0.62, 0)), Vector3(0.75, 0.56, 0.22), 0.04, kb)
	kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(from * 0.9, 0.62, 0)), Vector3(0.18, 0.3, 0.14), 0.02, kb)
	kit.bar("p_steel", Vector3(from * 0.9, 0.62, 0), Vector3(from * 2.6, 0.62, 0), 0.1, -1.0, Vector3.UP, kb)
	kb.commit(n)
	# the ram's housing, outside the belt, and its warning lamp
	var hx := at.x + from * 3.4
	kit.bbox("p_teal", hx - 0.55, hx + 0.55, at.y - 0.6, at.y + 1.5, at.z - 0.5, at.z + 0.5, 0.05, true, null, "kicker")
	var lamp_m := StandardMaterial3D.new()
	lamp_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp_m.albedo_color = Color(1.0, 0.55, 0.1)
	var lm := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.14
	sph.height = 0.28
	lm.mesh = sph
	lm.material_override = lamp_m
	lm.position = Vector3(hx, at.y + 1.7, at.z)
	node.add_child(lm)
	var lt := kit.light(Vector3(hx - from * 0.3, at.y + 1.9, at.z), Color(1.0, 0.55, 0.1), 0.5, 5.0, node)
	var s := kit.solid(out.x - 0.75, out.x + 0.75, at.y + 0.06, at.y + 1.18, out.z - 0.22, out.z + 0.22, "kicker")
	var reach := -from * 3.6
	var m := mach.mover(s, n, func(t: float) -> Vector3:
		var u := fposmod(t / period + phase, 1.0)
		if u < 0.62:
			return Vector3.ZERO
		if u < 0.72:
			return Vector3(reach * smoothstep(0.0, 1.0, (u - 0.62) / 0.1), 0, 0)
		if u < 0.8:
			return Vector3(reach, 0, 0)
		return Vector3(reach * (1.0 - smoothstep(0.0, 1.0, (u - 0.8) / 0.2)), 0, 0))
	m.push = Vector3(-from * 9.0, 0.0, 0.0)
	m.carry = false
	_kick_lamps.append([lamp_m, lt, period, phase])


## A scissor lift table at c (x, z) pumping between y0 and y1: a deck on crossed arms over a base in the pit.
func _lift_table(c: Vector3, y0: float, y1: float, period: float, phase: float) -> void:
	var hw := 1.25
	var n := Node3D.new()
	n.position = Vector3(c.x, y1, c.z)
	node.add_child(n)
	var tb := kit.builder()
	kit.obbox("p_yellow", Transform3D(Basis.IDENTITY, Vector3(0, -0.12, 0)), Vector3(hw, 0.12, hw), 0.04, tb)
	kit.obbox("tread", Transform3D(Basis.IDENTITY, Vector3(0, 0.005, 0)), Vector3(hw - 0.06, 0.006, hw - 0.06), 0.0, tb)
	kit.obbox("hazard", Transform3D(Basis.IDENTITY, Vector3(0, -0.16, hw)), Vector3(hw, 0.08, 0.02), 0.0, tb)
	kit.obbox("hazard", Transform3D(Basis.IDENTITY, Vector3(0, -0.16, -hw)), Vector3(hw, 0.08, 0.02), 0.0, tb)
	# a ram column down to the pit (moves with the deck; its foot hides in the base)
	kit.obbox("p_steel", Transform3D(Basis.IDENTITY, Vector3(0, -(y1 - PIT) * 0.5 - 0.2, 0)), Vector3(0.22, (y1 - PIT) * 0.5, 0.22), 0.02, tb)
	tb.commit(n)
	kit.bbox("p_dark", c.x - 0.8, c.x + 0.8, PIT, PIT + 2.0, c.z - 0.8, c.z + 0.8, 0.05, false)
	var s := kit.solid(c.x - hw, c.x + hw, y1 - 0.4, y1, c.z - hw, c.z + hw, "lift")
	mach.mover(s, n, FwMachines.pingpong(Vector3.ZERO, Vector3(0, y0 - y1, 0), period, 0.28, phase))


## A shuttle platform at `at` (its deck top) running to at + travel and back, a carriage on a rail.
func _shuttle(at: Vector3, travel: Vector3, period: float) -> void:
	var hw := 1.3
	var n := Node3D.new()
	n.position = at
	node.add_child(n)
	var sb := kit.builder()
	kit.obbox("p_orange", Transform3D(Basis.IDENTITY, Vector3(0, -0.15, 0)), Vector3(hw, 0.15, hw), 0.05, sb)
	kit.obbox("tread", Transform3D(Basis.IDENTITY, Vector3(0, 0.005, 0)), Vector3(hw - 0.08, 0.006, hw - 0.08), 0.0, sb)
	kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)), Vector3(0.4, 0.2, 0.4), 0.03, sb)
	kit.obbox("g_amber", Transform3D(Basis.IDENTITY, Vector3(hw + 0.01, -0.15, 0)), Vector3(0.01, 0.06, 0.3), 0.0, sb)
	kit.obbox("g_amber", Transform3D(Basis.IDENTITY, Vector3(-hw - 0.01, -0.15, 0)), Vector3(0.01, 0.06, 0.3), 0.0, sb)
	sb.commit(n)
	# its rail under it, end to end
	var a := at + Vector3(0, -0.8, 0)
	kit.ibeam("p_dark", a - travel.normalized() * 1.5, a + travel + travel.normalized() * 1.5, 0.4, 0.3)
	var s := kit.solid(at.x - hw, at.x + hw, at.y - 0.3, at.y, at.z - hw, at.z + hw, "shuttle")
	mach.mover(s, n, FwMachines.pingpong(Vector3.ZERO, travel, period, 0.22))


func stages(bo: Blockout) -> void:
	bo.stage({"id": "conveyor", "name": "OUTBOUND LINE", "spawn": {"x": 0.0, "y": TOP + 0.05, "z": -9.5, "yaw": 0.0},
		"on_enter": func(_b: Blockout, _o: Dictionary) -> void:
			lv.world.fall_reset_y = PIT + 2.5
			# Dispatch's stragglers go; Sorting's shift is already at work through the door ahead
			sec.clear()
			var so := lv.section_named("Sorting")
			if so != null:
				so.call(&"_crew", false),
		"objectives": [
			{"id": "belt", "kind": "reach", "text": "Ride the parcel line down", "at": [0.0, 11.5, 10.7], "radius": 2.4},
			{"id": "tables", "kind": "reach", "text": "Jump the lift tables", "at": [11.5, 7.0, 11.3], "radius": 1.8},
			{"id": "uphill", "kind": "reach", "text": "Run up the belt", "at": [11.2, 7.0, 29.7], "radius": 2.2},
			{"id": "shuttle", "kind": "reach", "text": "Take the shuttle across", "at": [-1.5, END_Y, 35.5], "radius": 2.6},
		]})


func tick(_dt: float, _P: Player) -> void:
	# the kickers' lamps: amber at rest, red just before they fire and while they are out
	for k: Array in _kick_lamps:
		var u := fposmod(mach.t / float(k[2]) + float(k[3]), 1.0)
		var hot := u > 0.5 and u < 0.82
		var m: StandardMaterial3D = k[0]
		m.albedo_color = Color(1.0, 0.1, 0.05) if hot else Color(1.0, 0.55, 0.1)
		var l: OmniLight3D = k[1]
		l.light_color = m.albedo_color
		l.light_energy = (1.4 if hot else 0.5) * FwKit.LIGHT_GAIN


func outside_at(cam: Vector3) -> float:
	if cam.x > X0 and cam.x < X1 and cam.z > Z0 and cam.z < Z1:
		return 0.0
	return -1.0
