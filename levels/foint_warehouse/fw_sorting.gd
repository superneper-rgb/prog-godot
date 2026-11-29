extends FwSection
## FOINT WAREHOUSE's SORTING (new 2026-11-23): the second combat room, where the parcels from every line meet. Two giant hopper towers stand in the middle (landmarks you navigate by,
## cover you fight round), a mezzanine runs along each side with stairs up (height to take), and low belt lines cross the floor (half cover). The workers here sort at tables and
## shove cages. Walking in sets the lockdown off: drones drop out of two ceiling hatches and spiders scuttle out of three wall vents, the first time you meet either, with robots from
## two roll-up doors. When it is down the north shutter opens on the press line.

const X0 := -24.0
const X1 := 24.0
const Z0 := 38.6
const Z1 := 86.0
const FY := 4.0
const CY := 22.0
const MEZ := 8.4              # the mezzanines' deck

var lock: FwSecurity.Lockdown
var exit_door: FwSecurity.Door
var d_west: FwSecurity.Door
var d_east: FwSecurity.Door
var h1: FwSecurity.Door
var h2: FwSecurity.Door
var v_w: FwSecurity.Door
var v_e: FwSecurity.Door
var v_n: FwSecurity.Door
var _spin: Array[Node3D] = []


func _init(p_lv: FointWarehouseLevel) -> void:
	super(p_lv, "Sorting")


func build() -> void:
	kit.hall(X0, X1, Z0, Z1, FY, CY, {"bay": 8.0, "dado": 4.4, "clad": "clad_grey", "no_ceiling": true, "open": [
		{"side": "s", "c": 2.0, "w": 25.2, "h": CY - FY},
		{"side": "n", "c": 0.0, "w": 6.6, "h": 6.0},
		{"side": "w", "c": 56.0, "w": 4.8, "h": 5.0}, {"side": "e", "c": 50.0, "w": 4.8, "h": 5.0},
		{"side": "w", "c": 70.0, "w": 1.9, "h": 1.3}, {"side": "e", "c": 78.0, "w": 1.9, "h": 1.3}, {"side": "n", "c": 13.0, "w": 1.9, "h": 1.3}]})
	# the ceiling (the hall() ceiling is a plain slab: hatches need holes, so it is built here round them)
	ceiling(X0, X1, Z0, Z1, CY, [Rect2(-7.3, 48.7, 2.6, 2.6), Rect2(6.7, 62.7, 2.6, 2.6)])
	# mezzanines: west the length of the hall, east the north half; stairs down at their ends
	kit.deck(X0, X0 + 8.0, 44.0, 82.0, MEZ, {"rails": "e", "legs": FY, "thick": 0.4, "frame": "p_teal"})
	kit.stairs(Vector3(X0 + 9.2, FY, 46.0), "-x", 2.0, MEZ)
	kit.stairs(Vector3(X0 + 9.2, FY, 80.0), "-x", 2.0, MEZ)
	kit.deck(X1 - 8.0, X1, 60.0, 84.0, MEZ, {"rails": "w", "legs": FY, "thick": 0.4, "frame": "p_teal"})
	kit.stairs(Vector3(X1 - 9.2, FY, 62.0), "+x", 2.0, MEZ)
	# the two hoppers in the middle
	_hopper(Vector2(-4.0, 57.0), 1)
	_hopper(Vector2(7.0, 71.0), 2)
	# low belt lines across the floor: half cover, with gaps to run through
	_floor_line(Vector3(-11.0, FY, 50.0), Vector3(-11.0, FY, 66.0))
	_floor_line(Vector3(13.0, FY, 54.0), Vector3(13.0, FY, 70.0))
	_floor_line(Vector3(-2.0, FY, 79.0), Vector3(14.0, FY, 79.0))
	# sorting tables and cages
	for p: Vector3 in [Vector3(-16.0, FY, 72.0), Vector3(-16.0, FY, 60.0), Vector3(17.0, FY, 46.0), Vector3(3.0, FY, 46.0)]:
		_table(p)
	for p: Vector3 in [Vector3(0.0, FY, 63.0), Vector3(-8.5, FY, 74.0), Vector3(18.5, FY, 56.0), Vector3(-17.5, FY, 49.0)]:
		_cage(p)
	# security
	d_west = sec.door("shutter", Vector3(X0, FY, 56.0), Vector3.RIGHT, {"label": "SECURITY 4"})
	d_east = sec.door("shutter", Vector3(X1, FY, 50.0), Vector3.LEFT, {"label": "SECURITY 5"})
	h1 = sec.door("hatch", Vector3(-6.0, CY, 50.0), Vector3.DOWN)
	h2 = sec.door("hatch", Vector3(8.0, CY, 64.0), Vector3.DOWN)
	v_w = sec.door("vent", Vector3(X0, FY, 70.0), Vector3.RIGHT)
	v_e = sec.door("vent", Vector3(X1, FY, 78.0), Vector3.LEFT)
	v_n = sec.door("vent", Vector3(13.0, FY, Z1), Vector3.BACK * -1.0)
	exit_door = sec.door("shutter", Vector3(0.0, FY, Z1), Vector3.BACK * -1.0, {"w": 6.2, "h": 5.6, "exit": true})
	kit.sign("PRESS LINE", Vector3(0.0, FY + 8.0, Z1 - 0.32), PI, 1.0, Color(0.35, 0.95, 0.9), "p_dark")
	kit.sign("SORTING", Vector3(X0 + 0.32, MEZ + 5.0, 64.0), PI * 0.5, 1.6, Color(0.35, 0.95, 0.85), "p_dark", true)
	# light: cool-white bays, teal accents from the sorters, amber on the hoppers
	for xx: float in [-12.0, 2.0, 16.0]:
		for zz: float in [46.0, 58.0, 70.0, 82.0]:
			var lit := (int(xx / 2.0) + int(zz)) % 2 == 0
			kit.lamp("bay", Vector3(xx, CY - 3.0, zz), "white", {"hang": CY, "energy": 0.95, "reach": 16.0, "shaft": 9.0 if lit else 0.0, "r0": 0.4, "r1": 3.0})
	for p: Vector3 in [Vector3(-10.0, FY + 4.5, 48.0), Vector3(8.0, FY + 4.5, 48.0), Vector3(-12.0, FY + 4.5, 66.0), Vector3(12.0, FY + 4.5, 62.0), Vector3(-2.0, FY + 4.5, 78.0), Vector3(16.0, FY + 4.5, 80.0)]:
		kit.light(p, "white", 1.1, 13.0)
	kit.light(Vector3(X0 + 4.0, MEZ + 3.0, 64.0), "teal", 1.1, 16.0)
	kit.light(Vector3(X1 - 4.0, MEZ + 3.0, 72.0), "teal", 1.0, 14.0)
	kit.commit(node, "_sorting")


## A sorting hopper tower: a drum on four legs with a cone below discharging into a bin, a ladder up its side, a turning distributor on top. A landmark and solid cover.
func _hopper(c: Vector2, n: int) -> void:
	var r := 2.6
	var y_drum := FY + 6.0
	kit.b.ocyl("p_orange" if n == 1 else "p_yellow", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(c.x, y_drum + 3.5, c.y)), r, 3.5, 24, true)
	kit.b.ocyl("p_dark", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(c.x, y_drum - 1.2, c.y)), 0.6, 1.2, 20, true, 1.0, 0.0, r)
	for k in 3:
		kit.b.ocyl("p_dark", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(c.x, y_drum + 0.8 + float(k) * 2.4, c.y)), r + 0.06, 0.08, 24, false)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p := Vector3(c.x + s.x * (r - 0.4), FY, c.y + s.y * (r - 0.4))
		kit.ibeam("p_blue", p, p + Vector3(0, y_drum + 0.2 - FY, 0), 0.34, 0.3, Vector3(s.x, 0, s.y).normalized())
		kit.solid(p.x - 0.22, p.x + 0.22, FY, y_drum, p.z - 0.22, p.z + 0.22, "leg")
	kit.bbox("p_teal", c.x - 1.4, c.x + 1.4, FY, FY + 1.6, c.y - 1.4, c.y + 1.4, 0.06, true, null, "bin")
	kit.bbox("p_dark", c.x - 1.45, c.x + 1.45, FY + 1.5, FY + 1.7, c.y - 1.45, c.y + 1.45, 0.02, false)
	kit.solid(c.x - r, c.x + r, y_drum - 2.4, y_drum + 7.0, c.y - r, c.y + r, "hopper")
	kit.sign("HOPPER %d" % n, Vector3(c.x, y_drum + 4.2, c.y - r - 0.04), PI, 0.8, Color(0.08, 0.07, 0.06), "")
	kit.lamp("cage", Vector3(c.x + r + 0.05, y_drum + 1.0, c.y), "amber", {"face": Vector3.RIGHT, "energy": 1.1, "reach": 10.0})
	kit.lamp("cage", Vector3(c.x - r - 0.05, y_drum + 1.0, c.y), "amber", {"face": Vector3.LEFT, "energy": 0.0, "light": false})
	# the distributor on top turns slowly
	var top := Node3D.new()
	top.position = Vector3(c.x, y_drum + 7.1, c.y)
	node.add_child(top)
	var tb := kit.builder()
	tb.ocyl("p_dark", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.4, 0)), 0.6, 0.4, 14, true)
	kit.obbox("p_steel", Transform3D(Basis.IDENTITY, Vector3(1.2, 0.6, 0)), Vector3(1.2, 0.15, 0.3), 0.03, tb)
	tb.commit(top)
	_spin.append(top)
	# a feed chute from the hall's upper line into it
	kit.bar("p_grey", Vector3(c.x, y_drum + 7.8, c.y), Vector3(c.x + 6.0, CY - 1.0, c.y + 4.0), 0.9, 0.7)


## A low belt line along the floor (a waist-high conveyor, half cover), from a to b, legs and all, parcels standing on it.
func _floor_line(a: Vector3, b2: Vector3) -> void:
	var dir := (b2 - a).normalized()
	var L := a.distance_to(b2)
	var side := Vector3(dir.z, 0, -dir.x)
	var bas := Basis(side, Vector3.UP, dir)
	var mid := (a + b2) * 0.5
	kit.obbox("p_teal", Transform3D(bas, mid + Vector3(0, 0.8, 0)), Vector3(0.75, 0.16, L * 0.5), 0.03)
	kit.obbox("rubber", Transform3D(bas, mid + Vector3(0, 0.97, 0)), Vector3(0.6, 0.012, L * 0.5), 0.0)
	var n := maxi(1, floori(L / 2.5))
	for i in n + 1:
		var p := a + dir * (L * float(i) / float(n))
		for s: float in [-1.0, 1.0]:
			kit.bar("p_dark", p + side * s * 0.65, p + side * s * 0.65 + Vector3(0, 0.7, 0), 0.08)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a.x * 7.0 + a.z)
	var d := 1.0
	while d < L - 1.0:
		var p := a + dir * d + Vector3(0, 0.98, 0)
		var sz := Vector3(rng.randf_range(0.35, 0.6), rng.randf_range(0.25, 0.5), rng.randf_range(0.35, 0.6))
		kit.obbox("card" if rng.randf() < 0.6 else "card_dark", Transform3D(Basis(Vector3.UP, rng.randf() * 0.4), p + Vector3(0, sz.y * 0.5, 0)), sz * 0.5, 0.02)
		d += rng.randf_range(1.2, 2.6)
	var xs := [a.x - absf(side.x) * 0.8, b2.x + absf(side.x) * 0.8, a.x + absf(side.x) * 0.8, b2.x - absf(side.x) * 0.8]
	var zs := [a.z - absf(side.z) * 0.8, b2.z + absf(side.z) * 0.8, a.z + absf(side.z) * 0.8, b2.z - absf(side.z) * 0.8]
	kit.solid(xs.min(), xs.max(), FY, FY + 1.05, zs.min(), zs.max(), "line")


## A sorting table: a steel bench with a lamp over it and parcels on it (where a Ticket Punch stands).
func _table(p: Vector3) -> void:
	kit.bbox("p_grey", p.x - 1.4, p.x + 1.4, FY + 0.64, FY + 0.72, p.z - 0.6, p.z + 0.6, 0.02, true, null, "table")
	for s: Vector2 in [Vector2(-1.3, -0.5), Vector2(1.3, -0.5), Vector2(1.3, 0.5), Vector2(-1.3, 0.5)]:
		kit.bar("p_dark", Vector3(p.x + s.x, FY, p.z + s.y), Vector3(p.x + s.x, FY + 0.64, p.z + s.y), 0.06)
	kit.solid(p.x - 1.4, p.x + 1.4, FY, FY + 0.64, p.z - 0.6, p.z + 0.6, "table")
	kit.obbox("card", Transform3D(Basis(Vector3.UP, 0.3), Vector3(p.x - 0.8, FY + 0.9, p.z + 0.2)), Vector3(0.25, 0.18, 0.2), 0.02)
	kit.obbox("card_dark", Transform3D(Basis(Vector3.UP, -0.2), Vector3(p.x + 0.8, FY + 0.84, p.z + 0.25)), Vector3(0.3, 0.12, 0.22), 0.02)
	kit.lamp("tube", Vector3(p.x, FY + 3.0, p.z), "cool", {"hang": CY, "energy": 0.0, "light": false})


## A roll cage of parcels: chest-high cover on castors.
func _cage(p: Vector3) -> void:
	kit.bbox("p_dark", p.x - 0.7, p.x + 0.7, FY + 0.12, FY + 0.22, p.z - 0.5, p.z + 0.5, 0.01, false)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		kit.bar("p_steel", Vector3(p.x + s.x * 0.66, FY + 0.12, p.z + s.y * 0.46), Vector3(p.x + s.x * 0.66, FY + 1.7, p.z + s.y * 0.46), 0.035)
	for y: float in [0.6, 1.15, 1.68]:
		for s: float in [-1.0, 1.0]:
			kit.bar("p_steel", Vector3(p.x - 0.66, FY + y, p.z + s * 0.46), Vector3(p.x + 0.66, FY + y, p.z + s * 0.46), 0.02)
	kit.obbox("card", Transform3D(Basis.IDENTITY, Vector3(p.x - 0.25, FY + 0.5, p.z)), Vector3(0.35, 0.28, 0.4), 0.02)
	kit.obbox("card_dark", Transform3D(Basis(Vector3.UP, 0.2), Vector3(p.x + 0.3, FY + 0.45, p.z)), Vector3(0.3, 0.23, 0.36), 0.02)
	kit.obbox("card", Transform3D(Basis(Vector3.UP, -0.15), Vector3(p.x, FY + 1.0, p.z)), Vector3(0.5, 0.22, 0.4), 0.02)
	kit.solid(p.x - 0.7, p.x + 0.7, FY, FY + 1.7, p.z - 0.5, p.z + 0.5, "cage")


func _crew(awake: bool) -> void:
	var crew: Array[Robot] = []
	crew.append(sec.spawn("worker_punch", Vector3(-16.0, FY, 71.15), 0.0, {"work": {"mode": "punch", "desk_y": 0.72}}))
	crew.append(sec.spawn("worker_punch", Vector3(-16.0, FY, 59.15), 0.0, {"work": {"mode": "punch", "desk_y": 0.72}}))
	crew.append(sec.spawn("worker_punch", Vector3(17.0, FY, 45.15), 0.0, {"work": {"mode": "punch", "desk_y": 0.72}}))
	crew.append(sec.spawn("worker_punch", Vector3(3.0, FY, 45.15), 0.0, {"work": {"mode": "punch", "desk_y": 0.72}}))
	crew.append(sec.spawn("worker_jack", Vector3(-6.0, FY, 76.0), PI * 0.5, {"work": {"mode": "carry", "a": [-6.0, 76.0], "b": [10.0, 76.0]}}))
	crew.append(sec.spawn("worker_jack", Vector3(18.0, FY, 66.0), PI, {"work": {"mode": "carry", "a": [18.0, 66.0], "b": [18.0, 44.0]}}))
	crew.append(sec.spawn("worker_bumper", Vector3(3.0, FY, 52.0), PI * 0.5, {"work": {"mode": "push", "a": [-6.0, 52.0], "b": [10.0, 52.0]}}))
	crew.append(sec.spawn("worker_bumper", Vector3(-19.0, MEZ, 70.0), PI, {"work": {"mode": "push", "a": [-19.0, 76.0], "b": [-19.0, 50.0]}}))
	if awake:
		for r in crew:
			if r != null and r.has_method(&"wake"):
				r.call(&"wake")
			elif r != null and Game.player != null:
				FwSecurity.alert(r, Game.player.x, Game.player.z)


func _start_lockdown() -> void:
	for r in sec.spawned:
		if not r.dead and r.z > Z0 and r.z < Z1:
			if r.has_method(&"wake"):
				r.call(&"wake")
			elif Game.player != null:
				FwSecurity.alert(r, Game.player.x, Game.player.z)
	lock = sec.lockdown([
		[[h1, ["drone", "drone"]], [d_east, ["robot", "robot"]]],
		[[v_w, ["spider", "spider"]], [v_e, ["spider", "spider"]], [d_west, ["robot", "robot"]]],
		[[h2, ["drone", "drone"]], [d_east, ["robot", "robot"]], [v_n, ["spider", "spider"]]],
		[[d_west, ["robot", "robot"]], [d_east, ["robot"]], [h1, ["drone"]], [v_w, ["spider"]]],
	], 2)
	sec.start(lock)


func stages(bo: Blockout) -> void:
	bo.stage({"id": "sorting", "name": "SORTING", "spawn": {"x": -1.5, "y": FY + 0.05, "z": 36.0, "yaw": 0.0},
		"on_enter": func(_b: Blockout, o: Dictionary) -> void:
			lv.world.fall_reset_y = -80.0
			if o.get("retry", false) or not _has_crew():
				sec.clear()
				_crew(false)
			lock = null,
		"objectives": [
			{"id": "enter", "kind": "reach", "text": "Into Sorting", "at": [-1.5, FY, Z0 + 3.0], "radius": 3.5,
				"on_done": func(_b: Blockout) -> void: _start_lockdown()},
			{"id": "lockdown", "kind": "custom", "text": "Lockdown: take out Sorting security", "radius": 1.0,
				"on_start": func(_b: Blockout, o: Dictionary) -> void:
					if o.get("retry", false) or lock == null:
						sec.clear()
						_crew(true)
						_start_lockdown(),
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return lock != null and lock.done,
				"on_done": func(_b: Blockout) -> void: exit_door.hold = 1e9},
			{"id": "exit", "kind": "reach", "text": "Down to the press line", "at": [0.0, FY, Z1 + 1.5], "radius": 2.6,
				"on_start": func(_b: Blockout, _o: Dictionary) -> void: exit_door.hold = 1e9},
		]})


## Is Sorting's own crew among the living (they were made when the conveyor stage began)?
func _has_crew() -> bool:
	for r in sec.spawned:
		if not r.dead and r.z > Z0 and r.z < Z1:
			return true
	return false


func tick(dt: float, _P: Player) -> void:
	for t in _spin:
		t.rotation.y += dt * 0.6


func outside_at(cam: Vector3) -> float:
	if cam.x > X0 and cam.x < X1 and cam.z > Z0 and cam.z < Z1:
		return 0.0
	return -1.0
