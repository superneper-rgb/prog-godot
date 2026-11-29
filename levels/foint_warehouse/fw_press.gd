extends FwSection
## FOINT WAREHOUSE's press line (new 2026-11-23): the machine hall between Sorting and Freight, the user's favourite from the original (its jumps and its crushing press), rebuilt to
## move fast and read at a glance. No floor, only machinery over a pit: a crane carriage across the first gap, three pistons pumping out of step down to the press line, TWO presses
## slamming onto a moving bed (green lamp: up and safe; red: coming down), a swinging pallet on a hook across the last gap, stairs down to Freight's door. A fall or a press puts you
## back on the last landing in a second, never costs health.

const X0 := -14.0
const X1 := 14.0
const Z0 := 86.6
const Z1 := 140.0
const PIT := -16.0
const CY := 14.0
const TOP := 4.0              # Sorting's floor, where the line starts
const BED := -3.0             # the press bed
const FREIGHT_Y := -10.0      # Freight's floor

var _press_lamps: Array = []  # [material, light, mover]
var _l2_pad: FwMachines.Pad
var _hook_rope: Array = []    # [node, pivot]


func _init(p_lv: FointWarehouseLevel) -> void:
	super(p_lv, "Press")


func build() -> void:
	kit.hall(X0, X1, Z0, Z1, PIT, CY, {"sides": "ew", "bay": 6.0, "dado": 10.0, "wall": "wall", "clad": "clad", "floor": "floor_dirty"})
	kit.b.box("void", X0, X1, PIT - 0.1, PIT + 0.02, Z0, Z1, false)
	# the south wall below Sorting's floor (Sorting's own wall stands above it)
	kit.b.box("wall", X0 - 0.6, X1 + 0.6, PIT, TOP, Z0 - 0.6, Z0)
	# ---- the way in, and the crane carriage ----
	kit.deck(-3.4, 3.4, Z0, 91.0, TOP, {"rails": "ew", "legs": PIT, "thick": 0.5})
	mach.pad(-3.4, 3.4, Z0, 90.8, TOP, 0.0)
	kit.sign("PRESS LINE 1", Vector3(-3.35, TOP + 3.0, 89.0), PI * 0.5, 0.36, Color(1.0, 0.6, 0.2), "p_dark", true)
	_crane(Vector3(0.0, 3.2, 92.6), Vector3(0.0, 0.0, 10.8), 7.6)
	kit.deck(-3.0, 3.0, 105.2, 109.0, 3.2, {"rails": "nw", "legs": PIT, "frame": "p_orange"})
	mach.pad(-3.0, 3.0, 105.2, 109.0, 3.2, -PI * 0.5)
	# ---- three pistons down to the press line ----
	_piston(Vector2(5.2, 107.1), 1.0, 3.6, 2.8, 0.0)
	_piston(Vector2(8.6, 109.6), -0.8, 1.8, 2.8, 0.33)
	_piston(Vector2(8.6, 113.2), -2.6, 0.2, 2.8, 0.66)
	kit.deck(6.6, 10.6, 115.0, 118.4, BED, {"rails": "e", "legs": PIT, "frame": "p_orange"})
	_l2_pad = mach.pad(6.6, 10.6, 115.0, 118.2, BED, 0.0)
	# ---- the press line: a bed that carries you in, two presses out of step ----
	_bed(Vector3(8.6, BED, 118.4), Vector3(8.6, BED, 129.0), 3.6, 1.3)
	_press(Vector3(8.6, BED, 121.5), 0.0)
	_press(Vector3(8.6, BED, 126.2), 0.5)
	kit.deck(6.6, 10.6, 129.0, 132.6, BED, {"rails": "ne", "legs": PIT, "frame": "p_orange"})
	mach.pad(6.6, 10.6, 129.2, 132.6, BED, -PI * 0.5)
	# ---- the swinging pallet west, the last landing, the stairs down to Freight ----
	_swing(Vector3(1.0, 6.0, 130.8), 10.0, 0.44, 4.2)
	kit.deck(-9.0, -5.0, 128.8, 132.8, -4.5, {"rails": "ws", "legs": PIT, "frame": "p_orange"})
	mach.pad(-9.0, -5.0, 128.8, 132.6, -4.5, 0.0)
	kit.stairs(Vector3(-7.0, FREIGHT_Y, 140.1), "-z", 2.6, -4.5)
	kit.deck(-8.4, -5.6, 140.0, 140.6, FREIGHT_Y, {"thick": 0.4})
	kit.bbox("p_dark", -8.5, -5.5, PIT, FREIGHT_Y - 0.3, 132.8, 140.4, 0.05, false)
	kit.sign("FREIGHT", Vector3(-7.0, -4.5 + 5.6, Z1 - 0.05), PI, 0.8, Color(1.0, 0.6, 0.2), "p_dark", true)
	# light: hot orange round the presses, cold above, red down in the pit
	kit.lamp("bay", Vector3(0.0, CY - 2.5, 98.0), "warm", {"hang": CY, "energy": 1.0, "reach": 13.0, "shaft": 7.0, "r1": 2.8})
	kit.lamp("bay", Vector3(7.0, CY - 2.5, 110.0), "warm", {"hang": CY, "energy": 1.0, "reach": 16.0, "shaft": 10.0, "r1": 3.0})
	kit.lamp("bay", Vector3(-4.0, CY - 2.5, 131.0), "warm", {"hang": CY, "energy": 0.9, "reach": 16.0, "shaft": 9.0, "r1": 2.8})
	for zz: float in [92.0, 104.0, 116.0, 128.0, 138.0]:
		kit.lamp("tube", Vector3(-10.0, CY - 1.5, zz), "cool", {"hang": CY, "energy": 0.7, "reach": 12.0})
	kit.light(Vector3(-2.0, TOP + 3.0, 98.0), "cool", 1.2, 12.0)
	kit.light(Vector3(5.0, 5.5, 110.5), "warm", 1.3, 11.0)
	kit.light(Vector3(4.0, 1.5, 130.5), "warm", 1.3, 12.0)
	kit.light(Vector3(-7.0, -1.0, 136.0), "cool", 1.1, 11.0)
	kit.light(Vector3(0.0, PIT + 2.0, 100.0), "red", 1.4, 18.0)
	kit.light(Vector3(4.0, PIT + 2.0, 124.0), "red", 1.6, 18.0)
	kit.light(Vector3(8.6, 1.2, 124.0), "amber", 1.4, 9.0)
	kit.commit(node, "_press")


## The crane carriage: a platform hung from a trolley on two overhead runway beams, running from `at` to at + travel and back.
func _crane(at: Vector3, travel: Vector3, period: float) -> void:
	var hw := 1.3
	var ry := CY - 1.4
	for s: float in [-1.0, 1.0]:
		kit.ibeam("p_yellow", Vector3(at.x + s * 1.6, ry, at.z - 2.5), Vector3(at.x + s * 1.6, ry, at.z + travel.z + 2.5), 0.5, 0.3)
		kit.bar("p_dark", Vector3(at.x + s * 1.6, ry, at.z - 2.5), Vector3(at.x + s * 1.6, CY, at.z - 2.5), 0.12)
		kit.bar("p_dark", Vector3(at.x + s * 1.6, ry, at.z + travel.z + 2.5), Vector3(at.x + s * 1.6, CY, at.z + travel.z + 2.5), 0.12)
	var n := Node3D.new()
	n.position = at
	node.add_child(n)
	var cb := kit.builder()
	kit.obbox("p_yellow", Transform3D(Basis.IDENTITY, Vector3(0, -0.14, 0)), Vector3(hw, 0.14, hw), 0.05, cb)
	kit.obbox("tread", Transform3D(Basis.IDENTITY, Vector3(0, 0.005, 0)), Vector3(hw - 0.06, 0.006, hw - 0.06), 0.0, cb)
	kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(0, ry - at.y + 0.1, 0)), Vector3(1.9, 0.3, 0.7), 0.04, cb)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		kit.bar("cable", Vector3(s.x * (hw - 0.1), 0.0, s.y * (hw - 0.1)), Vector3(s.x * 0.5, ry - at.y - 0.2, s.y * 0.3), 0.03, -1.0, Vector3.UP, cb, 0.0)
	kit.obbox("g_amber", Transform3D(Basis.IDENTITY, Vector3(0, ry - at.y - 0.25, 0.71)), Vector3(0.2, 0.06, 0.01), 0.0, cb)
	cb.commit(n)
	var s2 := kit.solid(at.x - hw, at.x + hw, at.y - 0.3, at.y, at.z - hw, at.z + hw, "crane")
	mach.mover(s2, n, FwMachines.pingpong(Vector3.ZERO, travel, period, 0.2))


## A piston: a square top on a ram out of a housing in the pit, pumping between y0 and y1 (its top).
func _piston(c: Vector2, y0: float, y1: float, period: float, phase: float) -> void:
	var hw := 1.1
	var n := Node3D.new()
	n.position = Vector3(c.x, y1, c.y)
	node.add_child(n)
	var pb := kit.builder()
	kit.obbox("p_orange", Transform3D(Basis.IDENTITY, Vector3(0, -0.2, 0)), Vector3(hw, 0.2, hw), 0.06, pb)
	kit.obbox("tread", Transform3D(Basis.IDENTITY, Vector3(0, 0.005, 0)), Vector3(hw - 0.08, 0.006, hw - 0.08), 0.0, pb)
	kit.obbox("hazard", Transform3D(Basis.IDENTITY, Vector3(0, -0.32, 0)), Vector3(hw + 0.01, 0.07, hw + 0.01), 0.0, pb)
	pb.ocyl("p_steel", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, -(y1 - PIT) * 0.5 - 0.3, 0)), 0.35, (y1 - PIT) * 0.5, 14, false)
	pb.commit(n)
	kit.b.ocyl("p_dark", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(c.x, PIT + 3.0, c.y)), 0.75, 3.0, 16, true)
	var s := kit.solid(c.x - hw, c.x + hw, y1 - 0.4, y1, c.y - hw, c.y + hw, "piston")
	mach.mover(s, n, FwMachines.pingpong(Vector3.ZERO, Vector3(0, y0 - y1, 0), period, 0.3, phase))


## The press bed: a belt carrying toward the presses.
func _bed(a: Vector3, b2: Vector3, w: float, speed: float) -> void:
	belt(a, b2, w, speed, PIT)


## A press over the bed at c: two columns and a crosshead, a heavy head that slams down onto the bed and rises; its lamp green while up, red when it is coming.
func _press(c: Vector3, phase: float) -> void:
	var hx := 2.0
	var hz := 1.3
	var up := 3.7             # head's bottom above the bed when up
	var period := 3.4
	for s: float in [-1.0, 1.0]:
		var x := c.x + s * (hx + 0.55)
		kit.bbox("p_red", x - 0.4, x + 0.4, PIT, c.y + up + 3.0, c.z - 0.6, c.z + 0.6, 0.06, true, null, "press")
		kit.bbox("hazard", x - 0.42, x + 0.42, c.y + 0.1, c.y + 1.2, c.z - 0.62, c.z + 0.62, 0.02, false)
	kit.bbox("p_red", c.x - hx - 1.0, c.x + hx + 1.0, c.y + up + 3.0, c.y + up + 4.2, c.z - 0.9, c.z + 0.9, 0.08, false)
	kit.b.ocyl("p_steel", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(c.x, c.y + up + 2.6, c.z)), 0.5, 1.2, 14, true)
	var n := Node3D.new()
	n.position = Vector3(c.x, c.y + up, c.z)
	node.add_child(n)
	var hb := kit.builder()
	kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0)), Vector3(hx, 1.0, hz), 0.08, hb)
	kit.obbox("hazard", Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0)), Vector3(hx + 0.02, 0.12, hz + 0.02), 0.02, hb)
	kit.obbox("p_steel", Transform3D(Basis.IDENTITY, Vector3(0, 2.6, 0)), Vector3(0.42, 0.6, 0.42), 0.03, hb)
	hb.commit(n)
	var s2 := kit.solid(c.x - hx, c.x + hx, c.y + up, c.y + up + 2.0, c.z - hz, c.z + hz, "press")
	var m := mach.mover(s2, n, func(t: float) -> Vector3:
		var u := fposmod(t / period + phase, 1.0)
		if u < 0.5:
			return Vector3.ZERO                                       # up: the way is clear
		if u < 0.58:
			return Vector3(0, -up * pow((u - 0.5) / 0.08, 2.0), 0)     # slam
		if u < 0.72:
			return Vector3(0, -up, 0)                                 # down
		return Vector3(0, -up * (1.0 - smoothstep(0.0, 1.0, (u - 0.72) / 0.28)), 0))      # rise
	m.carry = false
	m.hazard = func(P: Player) -> void: _caught(P)
	var lamp_m := StandardMaterial3D.new()
	lamp_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var lm := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.7, 0.3, 0.2)
	lm.mesh = bm
	lm.material_override = lamp_m
	lm.position = Vector3(c.x, c.y + up + 4.45, c.z - 0.9)
	node.add_child(lm)
	var lt := kit.light(Vector3(c.x, c.y + up + 3.4, c.z - 1.8), Color(0.3, 1.0, 0.4), 0.8, 7.0, node)
	_press_lamps.append([lamp_m, lt, period, phase])


## Caught under a press: back to the landing before the presses (no harm done).
func _caught(P: Player) -> void:
	if _l2_pad == null:
		return
	lv.world.spawn.merge(_l2_pad.spawn, true)
	mach.last_pad = _l2_pad
	P.reset()
	Game.rig.snap_to(P)
	if Game.fx != null and Game.fx.has_method(&"shake"):
		Game.fx.call(&"shake", 0.5)


## A pallet swinging on a hook from `pivot` (rope `rope` long) across the gap along x: `amp` radians each way, `period` seconds a full swing.
func _swing(pivot: Vector3, rope: float, amp: float, period: float) -> void:
	var hw := 1.1
	var bottom := pivot - Vector3(0, rope, 0)
	var n := Node3D.new()
	n.position = bottom
	node.add_child(n)
	var sb := kit.builder()
	kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(0, -0.1, 0)), Vector3(hw, 0.1, hw), 0.03, sb)
	kit.obbox("plywood", Transform3D(Basis.IDENTITY, Vector3(0, 0.005, 0)), Vector3(hw - 0.06, 0.008, hw - 0.06), 0.0, sb)
	kit.obbox("hazard", Transform3D(Basis.IDENTITY, Vector3(0, -0.12, hw)), Vector3(hw, 0.06, 0.02), 0.0, sb)
	kit.obbox("hazard", Transform3D(Basis.IDENTITY, Vector3(0, -0.12, -hw)), Vector3(hw, 0.06, 0.02), 0.0, sb)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		kit.bar("cable", Vector3(s.x * (hw - 0.08), 0.0, s.y * (hw - 0.08)), Vector3(0, 2.2, 0), 0.025, -1.0, Vector3.UP, sb, 0.0)
	kit.obbox("p_yellow", Transform3D(Basis.IDENTITY, Vector3(0, 2.4, 0)), Vector3(0.2, 0.25, 0.12), 0.03, sb)
	sb.commit(n)
	# the rope from the hook to the pivot is its own node, turned each frame
	var rope_n := Node3D.new()
	rope_n.position = pivot
	node.add_child(rope_n)
	var rb := kit.builder()
	kit.bar("cable", Vector3(0, 0, 0), Vector3(0, -(rope - 2.6), 0), 0.045, -1.0, Vector3.FORWARD, rb, 0.0)
	rb.commit(rope_n)
	_hook_rope.append([rope_n, amp, period])
	kit.ibeam("p_yellow", pivot + Vector3(-2.0, 0.3, 0), pivot + Vector3(2.0, 0.3, 0), 0.4, 0.26)
	kit.bar("p_dark", pivot + Vector3(-2.0, 0.3, 0), Vector3(pivot.x - 2.0, CY, pivot.z), 0.14)
	kit.bar("p_dark", pivot + Vector3(2.0, 0.3, 0), Vector3(pivot.x + 2.0, CY, pivot.z), 0.14)
	var s2 := kit.solid(bottom.x - hw, bottom.x + hw, bottom.y - 0.2, bottom.y, bottom.z - hw, bottom.z + hw, "swing")
	mach.mover(s2, n, func(t: float) -> Vector3:
		var th := amp * sin(TAU * t / period)
		return Vector3(rope * sin(th), rope * (1.0 - cos(th)), 0.0))


func stages(bo: Blockout) -> void:
	bo.stage({"id": "press", "name": "PRESS LINE", "spawn": {"x": 0.0, "y": TOP + 0.05, "z": 88.5, "yaw": 0.0},
		"on_enter": func(_b: Blockout, _o: Dictionary) -> void:
			lv.world.fall_reset_y = PIT + 4.0
			sec.clear(),
		"objectives": [
			{"id": "crane", "kind": "reach", "text": "Ride the crane across", "at": [0.0, 3.2, 107.0], "radius": 2.4},
			{"id": "pistons", "kind": "reach", "text": "Down the pistons", "at": [8.6, BED, 116.6], "radius": 1.8},
			{"id": "presses", "kind": "reach", "text": "Under the presses while they are up", "at": [8.6, BED, 131.0], "radius": 1.8},
			{"id": "hook", "kind": "reach", "text": "Swing across on the hook", "at": [-7.0, -4.5, 130.8], "radius": 2.0},
			{"id": "down", "kind": "reach", "text": "Down to Freight", "at": [-7.0, FREIGHT_Y, 141.5], "radius": 2.0},
		]})


func tick(_dt: float, _P: Player) -> void:
	for k: Array in _press_lamps:
		var u := fposmod(mach.t / float(k[2]) + float(k[3]), 1.0)
		var safe := u < 0.4 or u > 0.9
		var m: StandardMaterial3D = k[0]
		m.albedo_color = Color(0.25, 1.0, 0.4) if safe else Color(1.0, 0.1, 0.05)
		var l: OmniLight3D = k[1]
		l.light_color = m.albedo_color
		l.light_energy = 1.2 * FwKit.LIGHT_GAIN
	for k: Array in _hook_rope:
		var nd: Node3D = k[0]
		nd.rotation.z = float(k[1]) * sin(TAU * mach.t / float(k[2]))


func outside_at(cam: Vector3) -> float:
	if cam.x > X0 and cam.x < X1 and cam.z > Z0 and cam.z < Z1:
		return 0.0
	return -1.0
