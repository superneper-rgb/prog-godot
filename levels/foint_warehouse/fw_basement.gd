extends FwSection
## FOINT WAREHOUSE's basement (new 2026-11-23): where the freight carriage lands. THE MAGNET YARD east of the shaft (platforming over the scrap pit: a plate hung from a travelling
## magnet, a stack of scrap bales, a jib crane that swings its plate round half a circle to the far landing) and RECLAMATION beyond it (the fourth combat room: scrap mounds and a
## baling press for cover, the first SECURITY MECHS breaking out of the big freight door). When Reclamation is clear, RAILJACK (harder than the roof's) cracks the Containment door.

const FY := -22.0
const PIT := -30.0
# the magnet yard
const MX0 := 4.6
const MX1 := 40.0
const MZ0 := 178.0
const MZ1 := 198.0
const MCY := -8.0
# Reclamation
const RX0 := 40.6
const RX1 := 88.0
const RZ0 := 166.0
const RZ1 := 212.0
const RCY := -6.0

var lock: FwSecurity.Lockdown
var big_door: FwSecurity.Door
var d_w: FwSecurity.Door
var d_e: FwSecurity.Door
var d_s: FwSecurity.Door
var vent1: FwSecurity.Door
var vent2: FwSecurity.Door
var hatch: FwSecurity.Door
var vault_door: MinigameDoor
var vault_open := false
var _jib: Node3D
var _jib_period := 7.2


func _init(p_lv: FointWarehouseLevel) -> void:
	super(p_lv, "Basement")


func build() -> void:
	_yard()
	_reclamation()
	kit.commit(node, "_basement")


# ======================================================================================================================================================================
# THE MAGNET YARD
# ======================================================================================================================================================================

func _yard() -> void:
	kit.hall(MX0, MX1, MZ0, MZ1, PIT, MCY, {"sides": "ns", "bay": 6.0, "dado": 8.0, "clad": "clad_grey", "floor": "floor_dirty"})
	kit.b.box("void", MX0, MX1, PIT - 0.1, PIT + 0.02, MZ0, MZ1, false)
	# the west end: the shaft's wall round its opening; the east end is Reclamation's west wall
	kit.b.box("wall", MX0 - 0.6, MX0, PIT, MCY, MZ0, 185.0)
	kit.b.box("wall", MX0 - 0.6, MX0, PIT, MCY, 191.0, MZ1)
	kit.b.box("wall", MX0 - 0.6, MX0, FY + 5.0, MCY, 185.0, 191.0)
	kit.b.box("wall", MX0 - 0.6, MX0, PIT, FY - 0.4, 185.0, 191.0)
	kit.b.box("wall", MX1, MX1 + 0.6, PIT, FY - 0.5, MZ0, MZ1)
	# scrap in the pit: a sea of junk down in the dark under it all
	var rng := RandomNumberGenerator.new()
	rng.seed = 501
	for i in 70:
		var p := Vector3(rng.randf_range(MX0 + 1.0, MX1 - 1.0), PIT, rng.randf_range(MZ0 + 1.0, MZ1 - 1.0))
		var sz := Vector3(rng.randf_range(0.6, 2.2), rng.randf_range(0.4, 1.8), rng.randf_range(0.6, 2.2))
		kit.obbox(["p_steel", "p_dark", "p_orange", "p_blue", "p_grey"][i % 5], Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.6, rng.randf() * 3.0, rng.randf() * 0.6)), p + Vector3(0, sz.y * 0.4, 0)), sz * 0.5, 0.04)
	# the landing out of the shaft
	kit.deck(MX0, 9.0, 185.0, 191.0, FY, {"rails": "ns", "legs": PIT, "thick": 0.5})
	kit.b.box("p_dark", 4.0, MX0, FY - 0.5, FY, 185.0, 191.0, false)
	kit.solid(3.9, MX0, FY - 0.5, FY, 185.0, 191.0, "floor")
	mach.pad(MX0, 9.0, 185.0, 191.0, FY, PI * 0.5)
	kit.sign("RECLAMATION  >", Vector3(MX0 + 0.05, FY + 3.4, 188.0), PI * 0.5, 0.5, Color(1.0, 0.55, 0.2), "p_dark", true)
	# a plate hung from a magnet on a travelling trolley
	_magnet_plate(Vector3(11.6, FY - 0.4, 188.0), Vector3(7.0, 0, 0), 4.4, 0.0)
	# scrap bales, stacked (a step up)
	for k in 3:
		var y0 := PIT + float(k) * 2.94
		kit.bbox("p_steel" if k % 2 == 0 else "p_orange", 20.6, 24.0, y0, minf(y0 + 2.9, FY + 0.8), 185.4, 190.6, 0.1, false)
	kit.solid(20.6, 24.0, PIT, FY + 0.8, 185.4, 190.6, "bales")
	for zz: float in [185.6, 186.9, 188.2, 189.5]:
		kit.bar("p_dark", Vector3(20.55, FY + 0.82, zz), Vector3(24.05, FY + 0.82, zz), 0.04)
	mach.pad(20.6, 24.0, 185.4, 190.6, FY + 0.8, PI * 0.5)
	# the jib crane: a mast in the pit, an arm that turns, a plate on its tip
	_jib_crane(Vector3(30.2, FY + 0.8, 188.0), 4.6)
	# the far landing, the door to Reclamation
	kit.deck(36.6, MX1, 185.0, 191.0, FY, {"rails": "ns", "legs": PIT, "thick": 0.5})
	mach.pad(36.6, MX1, 185.0, 191.0, FY, PI * 0.5)
	# light: magnet-crane floods, a hot glow from the pit
	kit.lamp("flood", Vector3(15.6, MCY - 1.0, 182.0), "warm", {"face": Vector3(0, -1, 0.5).normalized(), "energy": 1.4, "reach": 18.0, "shaft": 10.0, "r1": 3.0})
	kit.lamp("flood", Vector3(30.0, MCY - 1.0, 194.0), "warm", {"face": Vector3(0, -1, -0.5).normalized(), "energy": 1.4, "reach": 18.0, "shaft": 10.0, "r1": 3.0})
	kit.light(Vector3(7.0, FY + 3.0, 188.0), "cool", 1.1, 10.0)
	kit.light(Vector3(22.0, FY + 3.5, 188.0), "warm", 1.2, 11.0)
	kit.light(Vector3(37.0, FY + 3.0, 188.0), "cool", 1.1, 10.0)
	kit.light(Vector3(14.0, PIT + 2.0, 184.0), "amber", 1.6, 16.0)
	kit.light(Vector3(30.0, PIT + 2.0, 192.0), "red", 1.4, 16.0)


## A steel plate hanging under an electromagnet that rides a trolley from `at` to at + travel and back.
func _magnet_plate(at: Vector3, travel: Vector3, period: float, phase: float) -> void:
	var hw := 1.5
	var ry := MCY - 0.8
	kit.ibeam("p_yellow", Vector3(at.x - 2.0, ry, at.z), Vector3(at.x + travel.x + 2.0, ry, at.z), 0.5, 0.32)
	kit.bar("p_dark", Vector3(at.x - 2.0, ry, at.z), Vector3(at.x - 2.0, MCY, at.z), 0.12)
	kit.bar("p_dark", Vector3(at.x + travel.x + 2.0, ry, at.z), Vector3(at.x + travel.x + 2.0, MCY, at.z), 0.12)
	var n := Node3D.new()
	n.position = at
	node.add_child(n)
	var mb := kit.builder()
	kit.obbox("p_steel", Transform3D(Basis.IDENTITY, Vector3(0, -0.12, 0)), Vector3(hw, 0.12, hw), 0.06, mb)
	kit.obbox("rubber", Transform3D(Basis.IDENTITY, Vector3(0, 0.002, 0)), Vector3(hw - 0.2, 0.003, hw - 0.2), 0.0, mb)
	mb.ocyl("p_orange", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 3.0, 0)), 1.0, 0.35, 18, true)
	mb.ocyl("p_dark", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 3.5, 0)), 0.3, 0.2, 10, true)
	kit.obbox("g_amber", Transform3D(Basis.IDENTITY, Vector3(0, 2.7, 1.01)), Vector3(0.3, 0.06, 0.01), 0.0, mb)
	for s: Vector2 in [Vector2(-1, 0), Vector2(1, 0)]:
		kit.bar("cable", Vector3(s.x * 0.5, 3.6, 0), Vector3(s.x * 0.5, ry - at.y - 0.3, 0), 0.04, -1.0, Vector3.FORWARD, mb, 0.0)
	kit.obbox("p_yellow", Transform3D(Basis.IDENTITY, Vector3(0, ry - at.y - 0.2, 0)), Vector3(0.9, 0.25, 0.5), 0.04, mb)
	mb.commit(n)
	var s2 := kit.solid(at.x - hw, at.x + hw, at.y - 0.24, at.y, at.z - hw, at.z + hw, "plate")
	mach.mover(s2, n, FwMachines.pingpong(Vector3.ZERO, travel, period, 0.24, phase))


## A jib crane: a mast up from the pit with an arm that turns round it; a plate hangs level from the arm's tip `r` out, riding the circle (board it at the west, leave at the east).
func _jib_crane(pivot: Vector3, r: float) -> void:
	kit.b.ocyl("p_yellow", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(pivot.x, (PIT + pivot.y + 6.0) * 0.5, pivot.z)), 0.55, (pivot.y + 6.0 - PIT) * 0.5, 16, true)
	kit.solid(pivot.x - 0.55, pivot.x + 0.55, PIT, pivot.y + 6.0, pivot.z - 0.55, pivot.z + 0.55, "mast")
	_jib = Node3D.new()
	_jib.position = Vector3(pivot.x, pivot.y + 6.2, pivot.z)
	node.add_child(_jib)
	var jb := kit.builder()
	kit.ibeam("p_yellow", Vector3(-1.5, 0, 0), Vector3(r + 0.4, 0, 0), 0.6, 0.36, Vector3.UP, jb)
	kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(-1.9, 0, 0)), Vector3(0.6, 0.6, 0.6), 0.05, jb)
	kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(r, -0.5, 0)), Vector3(0.35, 0.25, 0.35), 0.03, jb)
	jb.commit(_jib)
	var hw := 1.4
	var n := Node3D.new()
	n.position = pivot + Vector3(-r, 0, 0)
	node.add_child(n)
	var pb := kit.builder()
	kit.obbox("p_steel", Transform3D(Basis.IDENTITY, Vector3(0, -0.12, 0)), Vector3(hw, 0.12, hw), 0.06, pb)
	kit.obbox("hazard", Transform3D(Basis.IDENTITY, Vector3(0, -0.14, hw)), Vector3(hw, 0.08, 0.02), 0.0, pb)
	kit.obbox("hazard", Transform3D(Basis.IDENTITY, Vector3(0, -0.14, -hw)), Vector3(hw, 0.08, 0.02), 0.0, pb)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		kit.bar("cable", Vector3(s.x * (hw - 0.1), 0.0, s.y * (hw - 0.1)), Vector3(0, 5.6, 0), 0.03, -1.0, Vector3.UP, pb, 0.0)
	pb.commit(n)
	var s2 := kit.solid(pivot.x - r - hw, pivot.x - r + hw, pivot.y - 0.24, pivot.y, pivot.z - hw, pivot.z + hw, "jib")
	var per := _jib_period
	mach.mover(s2, n, func(t: float) -> Vector3:
		var a := PI + TAU * t / per      # starts at the west point (angle PI from +x), turning anticlockwise seen from above
		return Vector3(cos(a) * r + r, 0.0, -sin(a) * r))


# ======================================================================================================================================================================
# RECLAMATION
# ======================================================================================================================================================================

func _reclamation() -> void:
	kit.hall(RX0, RX1, RZ0, RZ1, FY, RCY, {"bay": 8.0, "dado": 4.6, "clad": "clad", "floor": "floor_dirty", "no_ceiling": true, "open": [
		{"side": "w", "c": 188.0, "w": 6.0, "h": 5.0},
		{"side": "e", "c": 186.0, "w": 7.4, "h": 7.0},
		{"side": "s", "c": 52.0, "w": 4.8, "h": 5.0}, {"side": "w", "c": 204.0, "w": 4.8, "h": 5.0}, {"side": "e", "c": 202.0, "w": 4.8, "h": 5.0},
		{"side": "s", "c": 76.0, "w": 1.9, "h": 1.3}, {"side": "w", "c": 172.0, "w": 1.9, "h": 1.3},
		{"side": "n", "c": 64.0, "w": 8.6, "h": 7.4}]})
	ceiling(RX0, RX1, RZ0, RZ1, RCY, [Rect2(60.7, 180.7, 2.6, 2.6)])
	# scrap mounds (low, irregular cover you can climb), bale walls, the baling press
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for c: Vector3 in [Vector3(52.0, 0, 178.0), Vector3(76.0, 0, 176.0), Vector3(50.0, 0, 200.0), Vector3(78.0, 0, 198.0), Vector3(64.0, 0, 194.0)]:
		_mound(c, rng)
	for c: Vector3 in [Vector3(58.0, 0, 172.0), Vector3(70.0, 0, 186.0), Vector3(56.0, 0, 188.0), Vector3(72.0, 0, 206.0)]:
		_bales(c, rng)
	_baler(Vector3(64.0, FY, 176.0))
	bench(Vector3(62.0, FY, 180.0), PI)
	bench(Vector3(46.0, FY + 4.4, 210.0), PI)
	# a gantry walkway along the north wall (height, and the way to see the vault door)
	kit.deck(RX0, RX0 + 14.0, RZ1 - 4.0, RZ1, FY + 4.4, {"rails": "s", "legs": FY, "thick": 0.4, "frame": "p_red"})
	kit.stairs(Vector3(RX0 + 15.2, FY, RZ1 - 2.0), "-x", 2.2, FY + 4.4)
	kit.deck(RX1 - 14.0, RX1, RZ1 - 4.0, RZ1, FY + 4.4, {"rails": "s", "legs": FY, "thick": 0.4, "frame": "p_red"})
	kit.stairs(Vector3(RX1 - 15.2, FY, RZ1 - 2.0), "+x", 2.2, FY + 4.4)
	# security: the big freight door the mechs come out of, side doors, vents, a hatch
	big_door = sec.door("shutter", Vector3(RX1, FY, 186.0), Vector3.LEFT, {"w": 7.0, "h": 6.6, "depth": 7.0, "label": "HEAVY FREIGHT"})
	d_w = sec.door("shutter", Vector3(RX0, FY, 204.0), Vector3.RIGHT, {"label": "SECURITY 7"})
	d_e = sec.door("shutter", Vector3(RX1, FY, 202.0), Vector3.LEFT, {"label": "SECURITY 8"})
	d_s = sec.door("shutter", Vector3(52.0, FY, RZ0), Vector3.BACK, {"label": "SECURITY 9"})
	vent1 = sec.door("vent", Vector3(76.0, FY, RZ0), Vector3.BACK)
	vent2 = sec.door("vent", Vector3(RX0, FY, 172.0), Vector3.RIGHT)
	hatch = sec.door("hatch", Vector3(62.0, RCY, 182.0), Vector3.DOWN)
	# the Containment door: RAILJACK at its terminal (harder than the roof's)
	vault_door = lv.bo.minigame_door({"title": "CONTAINMENT", "difficulty": 2, "seed": "fw-containment", "door": {"x": 64.0, "y": FY, "z": RZ1, "width": 8.0, "height": 7.0, "thick": 0.6},
		"panel": {"x": 70.2, "y": FY, "z": RZ1 - 1.8, "yaw": PI}, "on_open": func(_quiet: bool) -> void: vault_open = true})
	kit.sign("CONTAINMENT", Vector3(64.0, FY + 8.6, RZ1 - 0.32), PI, 1.1, Color(0.95, 0.85, 0.6), "p_dark", true)
	kit.sign("BATCH STORAGE  -  AUTHORISED UNITS ONLY", Vector3(64.0, FY + 7.7, RZ1 - 0.32), PI, 0.3, Color(0.95, 0.85, 0.6), "")
	# light: rusty orange work lights, sparks of red, the vault door lit cold
	for xx: float in [50.0, 64.0, 78.0]:
		for zz: float in [172.0, 186.0, 200.0]:
			var lit := (int(xx) / 14 + int(zz) / 14) % 2 == 0
			kit.lamp("bay", Vector3(xx, RCY - 2.6, zz), "warm", {"hang": RCY, "energy": 1.1, "reach": 15.0, "shaft": 8.0 if lit else 0.0, "r0": 0.4, "r1": 3.0})
	for p: Vector3 in [Vector3(48.0, FY + 4.0, 186.0), Vector3(80.0, FY + 4.0, 186.0), Vector3(64.0, FY + 4.0, 166.5 + 4.0), Vector3(64.0, FY + 4.0, 200.0)]:
		kit.light(p, "warm", 1.0, 13.0)
	kit.lamp("flood", Vector3(58.0, FY + 9.5, RZ1 - 1.2), "cool", {"face": Vector3(0.3, -0.8, 0.5).normalized(), "energy": 1.3, "reach": 12.0})
	kit.lamp("flood", Vector3(70.0, FY + 9.5, RZ1 - 1.2), "cool", {"face": Vector3(-0.3, -0.8, 0.5).normalized(), "energy": 1.3, "reach": 12.0})


## A mound of scrap: a low heap of wrecked parts you can climb onto (a ramp of collision under a pile of junk).
func _mound(c: Vector3, rng: RandomNumberGenerator) -> void:
	var w := rng.randf_range(5.0, 7.0)
	var h := rng.randf_range(1.6, 2.4)
	for i in 26:
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf()) * w * 0.45
		var y := FY + (1.0 - rr / (w * 0.45)) * h * 0.8
		var sz := Vector3(rng.randf_range(0.5, 1.6), rng.randf_range(0.3, 0.9), rng.randf_range(0.5, 1.6))
		kit.obbox(["p_steel", "p_dark", "p_orange", "p_blue", "p_grey", "p_red"][i % 6], Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.7, rng.randf() * 3.0, rng.randf() * 0.7)), Vector3(c.x + cos(a) * rr, y, c.z + sin(a) * rr)), sz * 0.5, 0.04)
	# collision: a stepped heap (three boxes, each a climb)
	for k in 3:
		var f := 1.0 - float(k) * 0.3
		kit.solid(c.x - w * 0.3 * f, c.x + w * 0.3 * f, FY, FY + h * (float(k) + 1.0) / 3.0, c.z - w * 0.3 * f, c.z + w * 0.3 * f, "scrap")


## A wall of scrap bales (2.2 x 1.4 x 1.4 each), two high.
func _bales(c: Vector3, rng: RandomNumberGenerator) -> void:
	var along_x := rng.randf() < 0.5
	for i in 3:
		for k in 2 if i != 1 else 1:
			var off := (float(i) - 1.0) * 2.25
			var p := Vector3(c.x + (off if along_x else 0.0), FY + float(k) * 1.42, c.z + (0.0 if along_x else off))
			var hx := 1.1 if along_x else 0.7
			var hz := 0.7 if along_x else 1.1
			kit.bbox(["p_steel", "p_orange", "p_blue"][(i + k) % 3], p.x - hx, p.x + hx, p.y, p.y + 1.4, p.z - hz, p.z + hz, 0.12, true, null, "bale")
			kit.bar("p_dark", Vector3(p.x - hx - 0.01, p.y + 0.7, p.z - hz * 0.4), Vector3(p.x + hx + 0.01, p.y + 0.7, p.z - hz * 0.4), 0.03)


## The baling press: a big red machine with a feed hopper on top and bales coming out of its mouth. A landmark and hard cover.
func _baler(c: Vector3) -> void:
	kit.bbox("p_red", c.x - 4.0, c.x + 4.0, FY, FY + 4.5, c.z - 2.2, c.z + 2.2, 0.15, true, null, "baler")
	kit.bbox("p_dark", c.x - 4.1, c.x + 4.1, FY, FY + 0.6, c.z - 2.3, c.z + 2.3, 0.04, false)
	kit.bbox("hazard", c.x - 4.05, c.x + 4.05, FY + 4.3, FY + 4.6, c.z - 2.25, c.z + 2.25, 0.03, false)
	kit.b.ocyl("p_dark", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(c.x, FY + 5.8, c.z)), 1.0, 1.3, 16, true, 1.0, 0.0, 2.6)
	kit.bbox("void", c.x - 1.8, c.x + 1.8, FY + 0.6, FY + 2.4, c.z + 2.15, c.z + 2.25, 0.0, false)
	kit.bbox("p_steel", c.x - 1.4, c.x + 1.4, FY, FY + 1.4, c.z + 2.3, c.z + 4.0, 0.1, true, null, "bale")
	kit.sign("BALER 2", Vector3(c.x, FY + 3.4, c.z - 2.25), PI, 0.7, Color(0.95, 0.9, 0.8), "")
	kit.lamp("cage", Vector3(c.x + 4.05, FY + 3.6, c.z), "red", {"face": Vector3.RIGHT, "energy": 0.8, "reach": 8.0})


func _crew(awake: bool) -> void:
	var crew: Array[Robot] = []
	crew.append(sec.spawn("worker_jack", Vector3(58.0, FY, 196.0), 0.0, {"work": {"mode": "carry", "a": [58.0, 196.0], "b": [70.0, 196.0]}}))
	crew.append(sec.spawn("worker_bumper", Vector3(66.0, FY, 168.5), PI * 0.5, {"work": {"mode": "push", "a": [46.0, 168.5], "b": [84.0, 168.5]}}))
	crew.append(sec.spawn("worker_bumper", Vector3(84.0, FY, 180.0), PI, {"work": {"mode": "push", "a": [84.0, 196.0], "b": [84.0, 172.0]}}))
	crew.append(sec.spawn("worker_punch", Vector3(62.0, FY, 180.0), PI, {"work": {"mode": "punch", "desk_y": 0.72}}))
	crew.append(sec.spawn("worker_punch", Vector3(46.0, FY + 4.4, 210.0), PI, {"work": {"mode": "punch", "desk_y": 0.72}}))
	if awake:
		for r in crew:
			if r != null and r.has_method(&"wake"):
				r.call(&"wake")
			elif r != null and Game.player != null:
				FwSecurity.alert(r, Game.player.x, Game.player.z)


func _start_lockdown() -> void:
	for r in sec.spawned:
		if not r.dead and r.x > RX0 - 1.0:
			if r.has_method(&"wake"):
				r.call(&"wake")
			elif Game.player != null:
				FwSecurity.alert(r, Game.player.x, Game.player.z)
	lock = sec.lockdown([
		[[big_door, ["mech"]], [d_w, ["robot", "robot"]]],
		[[d_e, ["guard", "robot", "robot"]], [vent1, ["spider", "spider"]], [hatch, ["drone", "drone"]]],
		[[big_door, ["mech", "robot", "robot"]], [d_s, ["guard", "guard"]], [vent2, ["spider", "spider"]]],
		[[d_w, ["robot", "robot", "guard"]], [d_e, ["robot", "robot"]], [hatch, ["drone", "drone"]], [big_door, ["mech"]]],
	], 2)
	sec.start(lock)


func stages(bo: Blockout) -> void:
	bo.stage({"id": "yard", "name": "THE MAGNET YARD", "spawn": {"x": 6.5, "y": FY + 0.05, "z": 188.0, "yaw": PI * 0.5},
		"on_enter": func(_b: Blockout, _o: Dictionary) -> void:
			lv.world.fall_reset_y = PIT + 3.0
			sec.clear()
			_crew(false),
		"objectives": [
			{"id": "plate", "kind": "reach", "text": "Ride the magnet plate", "at": [22.3, FY + 0.8, 188.0], "radius": 2.0},
			{"id": "jib", "kind": "reach", "text": "Catch the jib crane round", "at": [38.0, FY, 188.0], "radius": 2.0},
		]})
	bo.stage({"id": "reclamation", "name": "RECLAMATION", "spawn": {"x": 38.5, "y": FY + 0.05, "z": 188.0, "yaw": PI * 0.5},
		"on_enter": func(_b: Blockout, o: Dictionary) -> void:
			lv.world.fall_reset_y = -80.0
			if o.get("retry", false):
				sec.clear()
				_crew(false)
			lock = null,
		"objectives": [
			{"id": "enter", "kind": "reach", "text": "Into Reclamation", "at": [43.0, FY, 188.0], "radius": 3.0,
				"on_done": func(_b: Blockout) -> void: _start_lockdown()},
			{"id": "lockdown", "kind": "custom", "text": "Lockdown: take out Reclamation security", "radius": 1.0,
				"on_start": func(_b: Blockout, o: Dictionary) -> void:
					if o.get("retry", false) or lock == null:
						sec.clear()
						_crew(true)
						_start_lockdown(),
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return lock != null and lock.done},
			{"id": "railjack", "kind": "custom", "text": "Crack the Containment door", "at": [70.2, FY, RZ1 - 2.6], "radius": 1.6,
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return vault_open},
			{"id": "in", "kind": "reach", "text": "Into Containment", "at": [64.0, FY, RZ1 + 3.0], "radius": 3.0},
		]})


func tick(_dt: float, _P: Player) -> void:
	if _jib != null:
		_jib.rotation.y = PI + TAU * mach.t / _jib_period


func outside_at(cam: Vector3) -> float:
	if cam.y < MCY and cam.x > MX0 - 1.0 and cam.x < RX1 and cam.z > RZ0 and cam.z < RZ1:
		return 0.0
	return -1.0
