extends FwSection
## FOINT WAREHOUSE's EXPORT APRON (new 2026-11-23): out of the hoist tower into the rain, the plant's loading yard at night, floodlit, fenced, FOINT CITY all round, the van waiting
## beyond the gate. THE FOREMAN (fw_foreman.gd) guards it: the boss. When it goes down the gate rolls open, and reaching the van ends the heist in a few fixed shots (the user's
## rule for cutscenes: locked cinematic angles, little screen time on the walk) and takes you back to the city.

const X0 := 24.0
const X1 := 104.0
const Z0 := 268.6
const Z1 := 330.0
const FY := 0.0
const VAN := Vector3(64.0, 0.0, 337.0)

var foreman: FwForeman
var dock_w: FwSecurity.Door
var dock_e: FwSecurity.Door
var gate_l: Node3D
var gate_r: Node3D
var gate_s: World.Solid
var gate_f := 0.0
var van: Node3D
var cine: FwEscape
var _intro_t := -1.0


## The heist's last shots: the van pulls out of the gate into the city.
class FwEscape:
	extends Cutscene
	var play := false
	var t := 0.0
	var sec: Node3D
	var van: Node3D
	var done: Callable

	func begin() -> void:
		on = true
		t = 0.0
		enter_cine(true)
		Game.input_dead = true

	func update(dt: float) -> void:
		if not on:
			return
		t += dt
		# three locked set-ups, cut together: the van's doors from the yard, the van past a low camera at the gate, the wide over the yard as it goes into the city
		var vz := VAN.z + maxf(0.0, t - 1.4) * maxf(0.0, t - 1.4) * 3.2
		van.position = Vector3(VAN.x, VAN.y, vz)
		var P := Game.player
		if P != null:      # he is in the van: held inside its body, out of sight
			P.x = van.position.x
			P.z = van.position.z
			P.y = 0.3
			P.vx = 0.0
			P.vy = 0.0
			P.vz = 0.0
		if t < 2.0:
			camera.pos = Vector3(57.0, 1.6, 324.0)
			camera.look = Vector3(64.0, 1.4, 337.0)
		elif t < 4.2:
			camera.pos = Vector3(69.5, 0.7, 352.0)
			camera.look = Vector3(64.0, 1.2, 342.0)
		else:
			camera.pos = Vector3(64.0, 22.0, 296.0)
			camera.look = Vector3(64.0, 2.0, 350.0)
		camera.fov = 0.0
		if t > 6.6:
			on = false
			leave_cine()
			Game.input_dead = false
			if done.is_valid():
				done.call()

	func skip() -> void:
		t = 100.0
		update(0.0)


func _init(p_lv: FointWarehouseLevel) -> void:
	super(p_lv, "Apron")


func build() -> void:
	var b := kit.b
	# the yard: wet concrete with bay lines, a kerb round it
	b.tex("apron", "concrete_floor_worn_001", {"tile": 5.0, "tint": Color(0.5, 0.52, 0.56), "growth": 0.0, "puddles": 0.9})
	b.box("apron", X0 - 30.0, X1 + 30.0, FY - 0.6, FY, Z0 - 0.6, Z1 + 40.0)
	for xx: float in [36.0, 48.0, 80.0, 92.0]:
		b.box("p_yellow", xx - 0.08, xx + 0.08, FY, FY + 0.01, Z0 + 2.0, Z0 + 14.0, false)
	for zz: float in [290.0, 310.0]:
		b.box("p_yellow", X0 + 4.0, X1 - 4.0, FY, FY + 0.01, zz - 0.08, zz + 0.08, false)
	b.box("hazard", 58.0, 70.0, FY, FY + 0.012, Z1 - 1.6, Z1 - 0.4, false)
	# the plant's loading face behind you: the hoist's doors, two dock doors, the FOINT sign high up
	b.box("clad", X0 - 1.0, 53.4, FY, 30.0, Z0 - 0.6, Z0)
	b.box("clad", 74.6, X1 + 1.0, FY, 30.0, Z0 - 0.6, Z0)
	b.box("clad", 53.4, 74.6, 8.0, 30.0, Z0 - 0.6, Z0)
	b.box("wall", X0 - 1.0, X1 + 1.0, FY, 3.5, Z0 - 0.62, Z0 - 0.58, false)
	dock_w = sec.door("shutter", Vector3(36.0, FY, Z0), Vector3.BACK, {"w": 4.8, "h": 5.0, "label": "EXPORT 1"})
	dock_e = sec.door("shutter", Vector3(92.0, FY, Z0), Vector3.BACK, {"w": 4.8, "h": 5.0, "label": "EXPORT 2"})
	var l := kit.sign("FOINT", Vector3(64.0, 20.0, Z0 + 0.1), 0.0, 5.0, Color(1.0, 0.62, 0.2), "", true)
	l.outline_size = 0
	kit.sign("EXPORT", Vector3(64.0, 15.6, Z0 + 0.1), 0.0, 1.0, Color(1.0, 0.72, 0.35), "", true)
	kit.light(Vector3(64.0, 17.0, Z0 + 4.0), "amber", 1.6, 18.0)
	# fences east, west and north with the gate; floodlight masts at the corners
	for side: Array in [[Vector3(X0, 0, Z0), Vector3(X0, 0, Z1)], [Vector3(X1, 0, Z0), Vector3(X1, 0, Z1)], [Vector3(X0, 0, Z1), Vector3(58.0, 0, Z1)], [Vector3(70.0, 0, Z1), Vector3(X1, 0, Z1)]]:
		_fence(side[0], side[1])
	_gate()
	for c: Vector2 in [Vector2(X0 + 1.5, Z0 + 4.0), Vector2(X1 - 1.5, Z0 + 4.0), Vector2(X0 + 1.5, Z1 - 1.5), Vector2(X1 - 1.5, Z1 - 1.5)]:
		_mast(c)
	# containers for cover round the edges, the middle left open for the fight
	var spots: Array = [[40.0, 284.0, 0.0, 2, "cont_blue"], [88.0, 284.0, 0.0, 2, "cont_red"], [36.0, 314.0, PI * 0.5, 1, "cont_green"], [92.0, 314.0, PI * 0.5, 1, "cont_orange"],
		[50.0, 300.0, 0.6, 1, "cont_red"], [78.0, 300.0, -0.6, 1, "cont_blue"], [46.0, 324.0, 0.0, 1, "cont_orange"], [82.0, 324.0, 0.0, 1, "cont_green"]]
	var fr := lv.section_named("Freight")
	for c: Array in spots:
		for k in int(c[3]):
			if fr != null:
				fr.call(&"_container", Vector3(float(c[0]), FY + float(k) * 2.62, float(c[1])), float(c[2]), String(c[4]) if k == 0 else "cont_green")
		var yaw: float = c[2]
		var ex := absf(cos(yaw)) * 3.05 + absf(sin(yaw)) * 1.22
		var ez := absf(sin(yaw)) * 3.05 + absf(cos(yaw)) * 1.22
		kit.solid(float(c[0]) - ex * 0.85, float(c[0]) + ex * 0.85, FY, FY + 2.6 * float(c[3]), float(c[1]) - ez * 0.85, float(c[1]) + ez * 0.85, "container")
	# the van outside the gate
	_van()
	# the Foreman
	foreman = FwForeman.new(lv, Vector3(64.0, 0.0, 312.0), Rect2(X0 + 1.0, Z0 + 1.0, (X1 - X0) - 2.0, (Z1 - Z0) - 2.0))
	foreman.on_phase = func(ph: int) -> void: _support(ph)
	cine = FwEscape.new()
	cine.van = van
	cine.done = func() -> void: _finish()
	kit.commit(node, "_apron")


func _fence(a: Vector3, b2: Vector3) -> void:
	var L := a.distance_to(b2)
	var dir := (b2 - a) / L
	var n := maxi(1, ceili(L / 3.0))
	for i in n + 1:
		var p := a + dir * (L * float(i) / float(n))
		kit.bar("p_grey", p, p + Vector3(0, 4.2, 0), 0.08, -1.0, Vector3.FORWARD)
	for y: float in [0.1, 2.1, 4.1]:
		kit.bar("p_grey", a + Vector3(0, y, 0), b2 + Vector3(0, y, 0), 0.05)
	# the mesh: a dark see-through panel
	var side := Vector3(dir.z, 0, -dir.x)
	kit.obbox("glass", Transform3D(Basis(side, Vector3.UP, dir), (a + b2) * 0.5 + Vector3(0, 2.1, 0)), Vector3(0.01, 2.0, L * 0.5), 0.0)
	kit.line_solid(a, b2, FY, FY + 5.0, 0.1)


## The gate: two leaves that slide apart once the Foreman is down
func _gate() -> void:
	for s: float in [-1.0, 1.0]:
		var g := Node3D.new()
		g.position = Vector3(64.0 + s * 3.0, FY, Z1)
		node.add_child(g)
		var gb := kit.builder()
		kit.obbox("p_yellow", Transform3D(Basis.IDENTITY, Vector3(0, 2.2, 0)), Vector3(3.0, 0.08, 0.08), 0.02, gb)
		kit.obbox("p_yellow", Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0)), Vector3(3.0, 0.08, 0.08), 0.02, gb)
		kit.obbox("p_yellow", Transform3D(Basis.IDENTITY, Vector3(0, 4.0, 0)), Vector3(3.0, 0.08, 0.08), 0.02, gb)
		for k in 9:
			kit.obbox("p_yellow", Transform3D(Basis.IDENTITY, Vector3(-2.9 + float(k) * 0.725, 2.1, 0)), Vector3(0.04, 2.0, 0.04), 0.0, gb)
		kit.obbox("hazard_red", Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 0.05)), Vector3(1.2, 0.35, 0.01), 0.0, gb)
		gb.commit(g)
		if s < 0.0:
			gate_l = g
		else:
			gate_r = g
	gate_s = kit.solid(58.0, 70.0, FY, FY + 5.0, Z1 - 0.15, Z1 + 0.15, "gate")
	for s: float in [-1.0, 1.0]:
		kit.bbox("p_dark", 64.0 + s * 6.3 - 0.25, 64.0 + s * 6.3 + 0.25, FY, FY + 5.0, Z1 - 0.25, Z1 + 0.25, 0.04)
		kit.lamp("cage", Vector3(64.0 + s * 6.3, FY + 5.3, Z1 - 0.3), "amber", {"face": Vector3.FORWARD * -1.0, "energy": 0.7, "reach": 8.0})


## A floodlight mast: a lattice pole with a head of floods aimed into the yard, haze in the rain under them
func _mast(c: Vector2) -> void:
	var top := 16.0
	kit.tube("p_grey", Vector3(c.x, FY, c.y), Vector3(c.x, top, c.y), 0.22, 10)
	kit.solid(c.x - 0.3, c.x + 0.3, FY, top, c.y - 0.3, c.y + 0.3, "mast")
	kit.bbox("p_dark", c.x - 1.4, c.x + 1.4, top, top + 0.2, c.y - 0.4, c.y + 0.4, 0.03, false)
	var to := Vector3(64.0, 0.0, 300.0)
	var dir := (to - Vector3(c.x, top, c.y)).normalized()
	for k in 3:
		var p := Vector3(c.x - 1.0 + float(k), top + 0.6, c.y)
		kit.lamp("flood", p, "white", {"face": dir, "energy": 1.8 if k == 1 else 0.0, "light": false, "shaft": 18.0 if k == 1 else 0.0, "r0": 0.3, "r1": 4.5})
	kit.spot(Vector3(c.x, top + 0.4, c.y), dir, "white", 2.2, 60.0, 38.0)


func _van() -> void:
	van = Node3D.new()
	van.position = VAN
	node.add_child(van)
	var vb := kit.builder()
	kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(0, 1.45, 0)), Vector3(1.05, 1.0, 2.6), 0.12, vb)
	kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 2.95)), Vector3(1.03, 0.5, 0.5), 0.15, vb)
	kit.obbox("glass", Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 1.75, 2.75)), Vector3(0.95, 0.35, 0.02), 0.0, vb)
	kit.obbox("g_red", Transform3D(Basis.IDENTITY, Vector3(-0.8, 1.0, -2.62)), Vector3(0.12, 0.08, 0.02), 0.0, vb)
	kit.obbox("g_red", Transform3D(Basis.IDENTITY, Vector3(0.8, 1.0, -2.62)), Vector3(0.12, 0.08, 0.02), 0.0, vb)
	kit.obbox("g_white", Transform3D(Basis.IDENTITY, Vector3(-0.75, 0.9, 3.46)), Vector3(0.14, 0.08, 0.02), 0.0, vb)
	kit.obbox("g_white", Transform3D(Basis.IDENTITY, Vector3(0.75, 0.9, 3.46)), Vector3(0.14, 0.08, 0.02), 0.0, vb)
	for s: Vector2 in [Vector2(-1, -1.8), Vector2(1, -1.8), Vector2(-1, 2.3), Vector2(1, 2.3)]:
		vb.ocyl("rubber", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s.x * 1.0, 0.38, s.y)), 0.38, 0.14, 12, true)
	vb.commit(van)
	kit.light(VAN + Vector3(0, 0.9, 4.5), Color(0.9, 0.92, 1.0), 1.2, 10.0, van).position = Vector3(0, 0.9, 4.5)


## The Foreman calls the docks: a few robots out of the plant's export doors when it changes phase
func _support(ph: int) -> void:
	if ph == 2:
		sec.send(dock_w, ["robot", "robot"])
		sec.send(dock_e, ["guard"])
	elif ph == 3:
		sec.send(dock_e, ["robot", "robot"])
		sec.send(dock_w, ["drone", "drone"])


func _finish() -> void:
	lv.bo.complete_objective()
	Game.doors.travel({"id": "fw_done", "label": "", "to": "hub", "spawn_at": "", "loading": "FOINT CITY", "before": func() -> void: pass})


func stages(bo: Blockout) -> void:
	bo.stage({"id": "apron", "name": "EXPORT APRON", "spawn": {"x": 64.0, "y": FY + 0.05, "z": Z0 + 2.0, "yaw": 0.0},
		"on_enter": func(_b: Blockout, _o: Dictionary) -> void:
			lv.world.fall_reset_y = -80.0
			lv.carrying = true
			sec.clear()
			foreman.bind(false)
			foreman.reset()
			gate_f = 0.0
			gate_s.set_off(false)
			_intro_t = -1.0,
		"objectives": [
			{"id": "out", "kind": "reach", "text": "Out onto the apron", "at": [64.0, FY, Z0 + 8.0], "radius": 4.0,
				"on_done": func(_b: Blockout) -> void:
					foreman.start()
					_intro_t = 0.0},
			{"id": "boss", "kind": "custom", "text": "THE FOREMAN: shoot its eye when it opens", "radius": 1.0,
				"on_start": func(_b: Blockout, o: Dictionary) -> void:
					if o.get("retry", false):
						sec.clear()
						foreman.bind(false)
						foreman.reset()
						foreman.start(),
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return foreman.dead,
				"on_done": func(_b: Blockout) -> void: gate_s.set_off(true)},
			{"id": "van", "kind": "custom", "text": "Gate's open: get to the van", "at": [VAN.x, FY, VAN.z - 3.6], "radius": 2.6,
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return P != null and Vector2(P.x - VAN.x, P.z - (VAN.z - 3.6)).length() < 2.6,
				"on_done": func(_b: Blockout) -> void: cine.begin()},
			{"id": "away", "kind": "custom", "text": "", "radius": 1.0,
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return false},
		]})


func tick(dt: float, P: Player) -> void:
	if foreman == null:
		return
	foreman.update(dt, P)
	# the boss's entrance: a short low look at it as it powers up (fixed angle, two seconds)
	if _intro_t >= 0.0:
		_intro_t += dt
		if _intro_t > 2.2:
			_intro_t = -1.0
	if foreman.dead:
		gate_f = move_toward(gate_f, 1.0, dt * 0.4)
	gate_l.position.x = 64.0 - 3.0 - gate_f * 5.6
	gate_r.position.x = 64.0 + 3.0 + gate_f * 5.6
	if cine.on:
		cine.update(dt)


## The level's cine slot (core/view.gd reads lv.cine): the escape, or the Foreman's entrance.
var intro := IntroShot.new()


class IntroShot:
	var on := false
	var play := true
	var camera := View.Shot.new()


func current_cine() -> Variant:
	if cine != null and cine.on:
		return cine
	if _intro_t >= 0.0 and foreman != null:
		intro.on = true
		intro.camera.pos = Vector3(foreman.x - 7.0, 1.3, foreman.z - 11.0)
		intro.camera.look = Vector3(foreman.x, 5.5, foreman.z)
		return intro
	intro.on = false
	return null


func outside_at(cam: Vector3) -> float:
	if cam.z > Z0 - 0.2 and cam.y > -1.0:
		return 1.0
	return -1.0
