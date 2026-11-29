extends FwhSection
## FOINT WAREHOUSE, THE YARD: out of the shaft into the rain, the loading yard he saw from the roof, floodlit, container stacks round it, FOINT CITY behind. THE FOREMAN
## (fwh_foreman.gd, its look fwh_foreman_view.gd) stands between him and the van. Its arena (2026-11-25, after the original warehouse's export apron, which the user
## missed): a line of perches along each side with a traverse shuttling between them, boarding steps up to them, a lift deck at each end that rises out of the floor
## from phase 2 (a refuge from the pile driver's waves and the purge), three purge lanes across the yard, the crates the Foreman drops. The camera pulls back for the
## fight, the way back into the shaft shuts behind him, robots come out of the docks while its eye is open. When it goes down the gate rolls open; reaching the van ends
## the heist in three fixed shots and takes him back to the city.

const X0 := -112.0
const X1 := -42.0
const Z0 := 84.0
const Z1 := 152.0
const MID := 118.0
const VAN := Vector3(-121.0, 0.0, 118.0)
const HOME := Vector3(-88.0, 0.0, MID)
## Where the Foreman's middle may stand: the open middle of the yard, between the two perch lines.
const AREA := Rect2(-102.0, 104.0, 46.0, 28.0)
## The purge's floor lanes, across the yard (x, z): the one he stands in goes live, and the next one in phase 3. The gaps between them are safe.
const LANES: Array[Rect2] = [Rect2(-104.0, 92.0, 54.0, 16.0), Rect2(-104.0, 111.0, 54.0, 14.0), Rect2(-104.0, 128.0, 54.0, 16.0)]
## The traverses: the middle of each one's rail; each shuttles 2 m either side of it along x.
const TRAVERSES: Array[Vector3] = [Vector3(-72.0, 2.6, 97.0), Vector3(-79.0, 2.6, 139.0)]
## The lift decks: their middles; they rise 1.8 m out of the floor from phase 2.
const DECKS: Array[Vector3] = [Vector3(-91.0, 0.0, 100.0), Vector3(-60.0, 0.0, 136.0)]
const DECK_UP := 1.8
const DECK_REST := 0.06
const MOVE_SPEED := 4.5        # m/s: a machine switched on or off goes there no faster than this (it never jumps through him)
const SUPPORT_EVERY: Array[float] = [28.0, 23.0, 19.0]
const SUPPORT_CAP := 5
const SUPPORT: Array = [["robot", "robot"], ["robot", "spider", "drone"], ["robot", "robot", "spider", "drone"]]
const PULL_DIST := 11.5        # the camera for the fight (the original's): pulled back, wider
const PULL_FOV := 10.0
## Everything that stands here, one line each (FwhProps): delete or change a line and restart.
const PROPS: Array = [
	["cont_teal", -58.0, 0.0, 92.0, 0.0, 0.0],
	["cont_cream", -58.0, 3.0, 92.0, 0.0, 0.0],
	["cont_red", -66.4, 0.0, 91.4, 8.0, 0.0],
	["cont_orange", -58.0, 0.0, 144.0, 0.0, 0.0],
	["cont_teal", -58.0, 3.0, 144.0, 0.0, 0.0],
	["cont_cream", -67.0, 0.0, 145.0, -6.0, 0.0],
	["cont_red", -84.0, 0.0, 88.0, 0.0, 0.0],
	["cont_teal", -84.0, 3.0, 88.0, 0.0, 0.0],
	["cont_orange", -92.0, 0.0, 88.2, 0.0, 0.0],
	["cont_cream", -84.0, 0.0, 148.0, 0.0, 0.0],
	["cont_red", -92.0, 0.0, 148.0, 0.0, 0.0],
	["cont_teal", -92.0, 3.0, 148.0, 0.0, 0.0],
	["cont_teal", -108.6, 0.0, 100.0, 90.0, 0.0],
	["cont_cream", -108.6, 0.0, 136.0, 90.0, 0.0],
	["cont_orange", -108.6, 3.0, 136.0, 90.0, 0.0],
	["cont_red", -72.0, 0.0, 104.0, 60.0, 0.0],
	["cont_teal", -72.0, 0.0, 132.0, -60.0, 0.0],
	["crate_teal", -50.0, 0.0, 108.0, 10.0, 1.5],
	["crate_cream", -51.8, 0.0, 108.2, 0.0, 1.5],
	["crate_red", -50.4, 0.0, 128.6, 0.0, 1.5],
	["barrel_teal", -46.0, 0.0, 110.6, 0.0, 0.0],
	["barrel_olive", -45.0, 0.0, 110.2, 0.0, 0.0],
	["barrel_navy", -46.0, 0.0, 126.0, 0.0, 0.0],
	["bale_a", -100.0, 0.0, 90.0, 0.0, 0.0],
	["bale_b", -101.6, 0.0, 146.0, 0.0, 0.0],
	["flood", -46.0, 0.0, 88.0, 45.0, 0.0],
	["flood", -46.0, 0.0, 148.0, 135.0, 0.0],
	["flood", -109.0, 0.0, 87.0, -45.0, 0.0],
	["flood", -109.0, 0.0, 149.0, -135.0, 0.0],
	# ---- the Foreman's arena: the north line (east to west: step, perch, the traverse's rail, perch, step, the lift deck's pit)
	["fm_step", -59.0, 0.0, 100.0, 0.0, 0.0],
	["fm_perch", -64.0, 0.0, 97.0, 0.0, 0.0],
	["fm_rail", -72.0, 0.0, 97.0, 0.0, 0.0],
	["fm_perch", -80.0, 0.0, 97.0, 0.0, 0.0],
	["fm_step", -85.0, 0.0, 99.0, 0.0, 0.0],
	["fm_pit", -91.0, 0.0, 100.0, 0.0, 0.0],
	# ---- ... and the south line (east to west: the lift deck's pit, step, perch, rail, perch, step)
	["fm_pit", -60.0, 0.0, 136.0, 0.0, 0.0],
	["fm_step", -66.0, 0.0, 137.0, 0.0, 0.0],
	["fm_perch", -71.0, 0.0, 139.0, 0.0, 0.0],
	["fm_rail", -79.0, 0.0, 139.0, 0.0, 0.0],
	["fm_perch", -87.0, 0.0, 139.0, 0.0, 0.0],
	["fm_step", -92.0, 0.0, 137.0, 0.0, 0.0],
]

var foreman: FwhForeman
var view: FwhForemanView
var d_n: FwhDoors.Door
var d_s: FwhDoors.Door
var van: Node3D
var gate_f := 0.0
var gate_s: World.Solid
var escape := Escape.new()
var intro := Intro.new()
var _gates: Array[Node3D] = []
var _intro_t := -1.0
var _trav_x: Array[float] = [-2.0, -2.0]      # each traverse's offset along its rail now
var _deck_y: Array[float] = [0.0, 0.0]        # each deck's rise now
var _clock := 0.0
var _support_at := 0.0
var _support_n := 0
var _locked := false
var _shut: Array[Robot] = []        # its robots, shutting down one after another as it goes down
var _shut_t := 0.0


## Its entrance: one low shot as it powers up.
class Intro:
	var on := false
	var play := true
	var camera := View.Shot.new()


## The heist's last shots: the van leaves through the gate.
class Escape:
	extends Cutscene
	var play := false
	var t := 0.0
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
		var go := maxf(0.0, t - 1.4) * maxf(0.0, t - 1.4) * 3.2
		van.position = Vector3(VAN.x - go, VAN.y, VAN.z)
		var P := Game.player
		if P != null:      # he is in the van, out of sight
			P.x = van.position.x
			P.z = van.position.z
			P.y = 0.3
			P.vx = 0.0
			P.vy = 0.0
			P.vz = 0.0
		if t < 2.0:
			camera.pos = Vector3(-108.0, 1.6, 111.0)
			camera.look = Vector3(-121.0, 1.4, 118.0)
		elif t < 4.2:
			camera.pos = Vector3(-137.0, 0.7, 123.4)
			camera.look = Vector3(-126.0, 1.2, 118.0)
		else:
			camera.pos = Vector3(-76.0, 24.0, 118.0)
			camera.look = Vector3(-140.0, 2.0, 118.0)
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


func _init(p_lv: FwhLevel) -> void:
	super(p_lv, "Yard")


func build() -> void:
	lay.zone = "yard"
	lay.slab("yard", X0 - 30.0, X1, Z0 - 8.0, Z1 + 8.0, 0.0, 1.0, {"id": "yard"})
	# ---- the plant's wall behind him: the way out of the shaft, two dock doors
	lay.mark("facade", Vector3(X1, 0.0, MID), {"z0": Z0 - 8.0, "z1": Z1 + 8.0, "h": 26.0})
	lay.guard(X1, X1 + 1.0, -1.0, 26.0, Z0 - 8.0, 97.8, "wall")
	lay.guard(X1, X1 + 1.0, 4.4, 26.0, 97.8, 102.2, "wall")
	lay.guard(X1, X1 + 1.0, -1.0, 26.0, 102.2, 115.0, "wall")
	lay.guard(X1, X1 + 1.0, 6.0, 26.0, 115.0, 121.0, "wall")
	lay.guard(X1, X1 + 1.0, -1.0, 26.0, 121.0, 133.8, "wall")
	lay.guard(X1, X1 + 1.0, 4.4, 26.0, 133.8, 138.2, "wall")
	lay.guard(X1, X1 + 1.0, -1.0, 26.0, 138.2, Z1 + 8.0, "wall")
	d_n = bay("shutter", "ya_n", Vector3(X1, 0.0, 100.0), Vector3.LEFT, {"near": 90.0, "n": 1})
	d_s = bay("shutter", "ya_s", Vector3(X1, 0.0, 136.0), Vector3.LEFT, {"near": 90.0, "n": 2})
	# ---- the fence, the gate
	for f: Array in [[X0, X1, Z0, Z0], [X0, X1, Z1, Z1], [X0, X0, Z0, 113.6], [X0, X0, 122.4, Z1]]:
		lay.pieces.append({"zone": "yard", "style": "fence", "kind": "fence", "p": [f[0], 0.0, f[2]], "q": [f[1], 0.0, f[3]], "o": {}})
		lay.guard(float(f[0]) - 0.2, float(f[1]) + 0.2, -1.0, 9.0, float(f[2]) - 0.2, float(f[3]) + 0.2, "fence")
	for s: float in [-1.0, 1.0]:
		var n := lv.art.model("yard_gate", node)
		n.position = Vector3(X0, 0.0, MID + s * 2.2)
		_gates.append(n)
	gate_s = lay.guard(X0 - 0.2, X0 + 0.2, 0.0, 9.0, 113.6, 122.4, "gate")
	van = (load("res://assets/objects/car_van.glb") as PackedScene).instantiate()
	van.position = VAN
	van.rotation.y = -PI * 0.5
	node.add_child(van)
	for c: Node in van.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	escape.van = van
	escape.done = func() -> void: _finish()
	# ---- the arena's moving parts: the two traverses, the two lift decks
	for i in TRAVERSES.size():
		var c := TRAVERSES[i]
		var n := lv.art.model("fm_traverse", node)
		n.position = c
		var s := lv.world.add({"kind": "box", "cx": c.x, "cz": c.z, "hx": 1.5, "hz": 2.0, "bottom": c.y - 0.3, "top": c.y, "tag": "plat"})
		var k := i
		mach.mover(s, n, func(_t: float) -> Vector3: return Vector3(_trav_x[k], 0.0, 0.0))
	for i in DECKS.size():
		var c := DECKS[i]
		var n := lv.art.model("fm_deck", node)
		n.position = c + Vector3(0.0, DECK_REST, 0.0)
		var s := lv.world.add({"kind": "box", "cx": c.x, "cz": c.z, "hx": 3.0, "hz": 3.0, "bottom": DECK_REST - 2.0, "top": DECK_REST, "tag": "plat"})
		var k := i
		mach.mover(s, n, func(_t: float) -> Vector3: return Vector3(0.0, _deck_y[k], 0.0))
	# ---- the Foreman
	foreman = FwhForeman.new(lv.world, HOME, PI * 0.5, AREA, LANES)
	foreman.on_phase = func(_ph: int) -> void: _support_at = minf(_support_at, _clock + 0.8)
	foreman.on_message = func(m: String) -> void: Game.hud.toast(m, 2.6)
	view = FwhForemanView.new(lv, foreman)
	node.add_child(view)
	view.build()
	mach.pad(X1 - 8.0, X1, 112.0, 124.0, 0.0, 0.0, {"x": X1 - 3.0, "y": 0.05, "z": MID, "yaw": -PI * 0.5})
	# ---- lamps: four floods, the docks, the gate, and one over each perch line
	for p: Array in [[-50.0, 11.0, 92.0], [-50.0, 11.0, 144.0], [-104.0, 11.0, 92.0], [-104.0, 11.0, 144.0], [-76.0, 12.0, 106.0], [-76.0, 12.0, 130.0], [-92.0, 12.0, 118.0], [-58.0, 10.0, 118.0], [-72.0, 9.0, 96.0], [-79.0, 9.0, 140.0]]:
		lv.lamp(Vector3(float(p[0]), float(p[1]), float(p[2])), Color(0.8, 0.95, 1.0), 4.2, 30.0, node)
	for p: Array in [[X1 - 2.6, 5.0, 100.0], [X1 - 2.6, 5.0, 136.0], [X1 - 3.0, 6.0, 118.0], [X0 + 2.0, 5.0, 118.0]]:
		lv.lamp(Vector3(float(p[0]), float(p[1]), float(p[2])), Color(0.4, 0.95, 1.0), 2.4, 12.0, node)
	lv.lamp(VAN + Vector3(0.0, 4.0, 0.0), Color(0.8, 0.95, 1.0), 2.6, 12.0, node)
	FwhProps.build(lv, node, "yard", PROPS)


## The fight is on (the camera pulls back for it, the machines run, the way back is shut)
func fighting() -> bool:
	return foreman.mode == "intro" or foreman.mode == "fight" or foreman.mode == "transition" or foreman.mode == "dying"


func reset() -> void:
	doors.clear()
	doors.force = null
	doors.hover = 3.8
	doors.hover_floor = 0.0
	Config.ai_shot_slots = 2
	Config.ai_melee_slots = 2
	lv.alarm = false
	foreman.bind(false)
	foreman.reset()
	gate_f = 0.0
	gate_s.set_off(false)
	_intro_t = -1.0
	van.position = VAN
	_trav_x.fill(-2.0)
	_deck_y.fill(0.0)
	_support_n = 0
	_support_at = 0.0
	_lock(false)
	_shut.clear()
	lv.bo.boss_bar(null)
	view.update(0.0)


func _finish() -> void:
	lv.bo.complete_objective()
	Game.doors.travel({"id": "fwh_done", "label": "", "to": "hub", "spawn_at": "", "loading": "FOINT CITY", "before": func() -> void: pass})


func navs() -> Array[FwhNav]:
	return [FwhNav.new(lv.world, -112.0, -42.0, 84.0, 152.0, -1.0, 1.0)]


## The way back into the shaft: shut for the fight (the original's lockdown), open again after.
func _lock(on: bool) -> void:
	var d: FwhDoors.Door = lv.section("Outbound").get(&"d_yard")
	if d == null or on == _locked:
		return
	_locked = on
	d.auto = not on
	d.opened = not on


func tick(dt: float, P: Player) -> void:
	_clock += dt
	foreman.update(dt, P)
	view.update(dt)
	var on := fighting()
	if on and P != null and P.x < X1 - 4.0:
		_lock(true)
	elif not on and _locked:
		_lock(false)
	# the camera: pulled back and wider for the fight
	var rig := Game.rig
	rig.pull_t = 1.0 if on else 0.0
	if on:
		rig.pull_dist = PULL_DIST
		rig.pull_fov = PULL_FOV
	_machines(dt)
	_support(P)
	if foreman.mode == "fight" or foreman.mode == "transition" or foreman.mode == "intro":
		lv.bo.boss_bar({"name": "THE FOREMAN", "f": foreman.hp / FwhForeman.HP, "label": "PHASE %d · %s" % [foreman.phase, foreman.label], "hot": foreman.exposed})
	elif foreman.mode == "dying":
		lv.bo.boss_bar(null)
	if _intro_t >= 0.0:
		_intro_t += dt
		if _intro_t > 2.2:
			_intro_t = -1.0
	if foreman.dead:
		gate_f = move_toward(gate_f, 1.0, dt * 0.4)
	_shutdown(dt, P)
	for i in 2:
		_gates[i].position.z = MID + (-1.0 if i == 0 else 1.0) * (2.2 + 4.3 * gate_f)
	if escape.on:
		escape.update(dt)


## The traverses run back and forth while it fights; the decks rise from phase 2: up and held while its waves, its purge or its open eye are on, down for its cargo,
## otherwise in turns (the original's _foreman_deck_height). Switched on or off they go there at MOVE_SPEED, never in one jump.
func _machines(dt: float) -> void:
	var live := foreman.mode == "fight" or foreman.mode == "transition"
	for i in TRAVERSES.size():
		var want := -2.0
		if live:
			want = -2.0 + 4.0 * FwhMachines.swing(_clock, 7.0, 0.22, 0.5 * float(i))
		_trav_x[i] = move_toward(_trav_x[i], want, MOVE_SPEED * dt)
	for i in DECKS.size():
		var want := 0.0
		if live and foreman.phase >= 2:
			var mv := foreman.move
			if mv == "pound" or mv == "purge" or mv == "recover":
				want = DECK_UP
			elif mv == "drop":
				want = 0.0
			else:
				want = DECK_UP * FwhMachines.swing(_clock, 6.0 if foreman.phase == 3 else 8.0, 0.28, 0.5 * float(i))
		_deck_y[i] = move_toward(_deck_y[i], want, MOVE_SPEED * dt)


## When it goes down its robots go with it, one after another (they are its support, run off the loader), and nothing more comes out of the docks.
func _shutdown(dt: float, P: Player) -> void:
	if foreman.mode == "dying" and foreman.mt < dt * 1.5:
		_shut.clear()
		for r in doors.bots:
			if not r.dead and not r.gone:
				_shut.append(r)
		for d in [d_n, d_s]:
			d.queue.clear()
		_shut_t = 0.6
	if _shut.is_empty() or P == null:
		return
	_shut_t -= dt
	if _shut_t <= 0.0:
		_shut_t = 0.22
		var r: Robot = _shut.pop_front()
		if not r.dead and not r.gone:
			Game.combat.damage(r, r.hp + 999.0, P)


## Robots out of the docks while its eye is open or it shifts up a gear, while few of his are left (the original's support waves).
func _support(_P: Player) -> void:
	if foreman.mode != "fight" and foreman.mode != "transition":
		return
	if not (foreman.mode == "transition" or foreman.move == "recover") or _clock < _support_at:
		return
	var alive := doors.left("yard")
	if alive > 2:
		return
	var ph := foreman.phase - 1
	var kinds: Array = []
	var wave: Array = SUPPORT[ph]
	for k in mini(wave.size(), SUPPORT_CAP - alive):
		kinds.append(wave[k])
	if kinds.is_empty():
		return
	_support_n += 1
	doors.send(d_n if _support_n % 2 == 1 else d_s, kinds, "yard", 0.4)
	_support_at = _clock + SUPPORT_EVERY[ph]


## The level's cine slot (core/view.gd): the escape, or the Foreman's entrance.
func cine() -> Variant:
	if escape.on:
		return escape
	if _intro_t >= 0.0:
		intro.on = true
		intro.camera.pos = Vector3(foreman.x + 12.0, 1.3, foreman.z - 9.0)
		intro.camera.look = Vector3(foreman.x, 6.0, foreman.z)
		return intro
	intro.on = false
	return null


func stages(bo: Blockout) -> void:
	bo.stage({"id": "yard", "name": "THE YARD", "spawn": {"x": X1 - 3.0, "y": 0.05, "z": MID, "yaw": -PI * 0.5},
		"on_enter": func(_b: Blockout, _o: Dictionary) -> void:
			lv.section("Roof").call(&"ensure_open")
			lv.section("Freight").call(&"down")
			reset()
			(lv.section("Outbound").get(&"d_yard") as FwhDoors.Door).opened = true
			lv.snd.say("h_yard"),
		"objectives": [
			{"id": "in", "kind": "custom", "text": "Get to the van", "at": [-52.0, 0.0, MID], "radius": 3.0, "guide": false,
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return P.x < -50.0,
				"on_done": func(_b: Blockout) -> void:
					foreman.start()
					_intro_t = 0.0
					_support_at = _clock + 6.0
					lv.alarm = true
					lv.snd.say("p_loader")
					lv.snd.say("h_invoice")},
			{"id": "boss", "kind": "custom", "text": "THE FOREMAN: shoot its eye when it opens", "radius": 1.0, "guide": false, "spawn": {"x": -52.0, "y": 0.05, "z": MID, "yaw": -PI * 0.5},
				"on_start": func(_b: Blockout, o: Dictionary) -> void:
					if o.get("retry", false):
						reset()
						lv.alarm = true
						foreman.start()
						_support_at = _clock + 6.0,
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return foreman.dead,
				"on_done": func(_b: Blockout) -> void:
					lv.alarm = false
					gate_s.set_off(true)
					lv.snd.say("h_down")},
			{"id": "van", "kind": "custom", "text": "The gate is open: the van", "at": [VAN.x + 4.0, 0.0, MID], "radius": 3.0, "guide": false, "spawn": {"x": -96.0, "y": 0.05, "z": MID, "yaw": -PI * 0.5},
				"on_start": func(_b: Blockout, o: Dictionary) -> void:
					if o.get("retry", false):
						reset()
						foreman.mode = "dead"
						foreman.dead = true
						foreman.hp = 0.0
						foreman.feet[0].p.y = 0.0
						foreman.feet[1].p.y = 0.0
						gate_s.set_off(true),
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return U.hyp(P.x - VAN.x, P.z - VAN.z) < 4.4,
				"on_done": func(_b: Blockout) -> void: escape.begin()},
			{"id": "away", "kind": "custom", "text": "", "radius": 1.0, "guide": false, "done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return false},
		]})


func leave() -> void:
	foreman.bind(false)
	Game.rig.pull_t = 0.0


func seen(z: String, cam: Vector3) -> void:
	var o: FwhDoors.Door = lv.section("Outbound").get(&"d_yard")
	var on := z == "yard" or (z == "outbound" and o.open_f > 0.0 and cam.y > -6.0)
	lv.art.show_zone("yard", on)
	node.visible = on


func outside_at(cam: Vector3) -> float:
	return 1.0 if cam.x < X1 - 0.2 and cam.z > 70.0 else -1.0
