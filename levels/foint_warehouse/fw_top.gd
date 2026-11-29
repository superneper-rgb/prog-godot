extends FwSection
## FOINT WAREHOUSE's top (new 2026-11-23): THE ROOF in the rain (a warm-up over the roof plant, the first worker robots, RAILJACK at the freight hatch), THE RAFTERS inside the top of
## the Dispatch hall (the hatch ladder, a catwalk, the overhead cargo line's carriers to ride, the rack tops, a ladder down), and DISPATCH itself (the rack hall the workers run;
## touching its floor trips the alarm, the doors send security, the lockdown lifts when it is down and the north shutter opens on the way to Sorting).
## You see the whole room you will fight in from the rafters before anything starts.

# the hall
const X0 := -24.0
const X1 := 24.0
const Z0 := -60.0
const Z1 := -12.0
const FY := 14.0          # the hall's floor
const CY := 29.4          # its ceiling underside
const RY := 30.0          # the roof's top
const CAT_Y := 25.5       # the rafter catwalk's deck
const RACK_TOP := 22.4    # the wall racks' top deck
const CARRIER_Y := 24.4   # the overhead line's carriers (their deck)
const HATCH := Rect2(-1.6, -25.6, 3.2, 3.2)
const SPAWN := {"x": 0.0, "y": 30.05, "z": -57.5, "yaw": 0.0}

var hatch_open := false
var hatch_f := 0.0
var _leaves: Array[Node3D] = []
var _lid: World.Solid
var _terminal: MinigameDoor
var _fans: Array[Node3D] = []
var _beacons: Array[Node3D] = []
var _alarm_lights: Array[OmniLight3D] = []
var _work_lights: Array[OmniLight3D] = []
var lock: FwSecurity.Lockdown
var exit_door: FwSecurity.Door
var d_west: FwSecurity.Door
var d_east: FwSecurity.Door
var d_north: FwSecurity.Door
var _workers_up := false


func _init(p_lv: FointWarehouseLevel) -> void:
	super(p_lv, "Top")


func build() -> void:
	_roof()
	_rafters()
	_dispatch()
	# the Ticket Punches' benches (roof crew and Dispatch's third)
	bench(Vector3(10.0, RY, -40.2), PI)
	bench(Vector3(12.4, RY, -36.0), -PI * 0.5)
	bench(Vector3(-6.0, FY, -38.0), PI * 0.5)
	kit.commit(node, "_top")


# ======================================================================================================================================================================
# THE ROOF
# ======================================================================================================================================================================

func _roof() -> void:
	var b := kit.b
	# the deck, with the freight hatch and three skylights let into it (glass you can walk on and see the hall through)
	var lights: Array[Rect2] = [Rect2(-3.0, -56.0, 6.0, 6.0), Rect2(-3.0, -42.0, 6.0, 6.0), Rect2(-3.0, -36.0 + 0.0, 0.0, 0.0)]
	var holes: Array[Rect2] = [HATCH, Rect2(-3.0, -56.0, 6.0, 5.0), Rect2(-3.0, -41.0, 6.0, 5.0), Rect2(-3.0, -35.0, 6.0, 4.0)]
	_slab(X0 - 0.6, X1 + 0.6, Z0 - 0.6, Z1 + 0.6, RY, holes)
	for i in range(1, holes.size()):
		var h := holes[i]
		b.box("glass", h.position.x, h.end.x, RY - 0.06, RY - 0.02, h.position.y, h.end.y, false)
		kit.solid(h.position.x, h.end.x, RY - 0.2, RY - 0.02, h.position.y, h.end.y, "glass")
		# the frame and its glazing bars, a little proud of the deck
		kit.bbox("p_grey", h.position.x - 0.12, h.end.x + 0.12, RY, RY + 0.1, h.position.y - 0.12, h.position.y, 0.02, false)
		kit.bbox("p_grey", h.position.x - 0.12, h.end.x + 0.12, RY, RY + 0.1, h.end.y, h.end.y + 0.12, 0.02, false)
		kit.bbox("p_grey", h.position.x - 0.12, h.position.x, RY, RY + 0.1, h.position.y, h.end.y, 0.02, false)
		kit.bbox("p_grey", h.end.x, h.end.x + 0.12, RY, RY + 0.1, h.position.y, h.end.y, 0.02, false)
		for k in range(1, 4):
			var x := lerpf(h.position.x, h.end.x, float(k) / 4.0)
			kit.bbox("p_grey", x - 0.03, x + 0.03, RY - 0.06, RY + 0.03, h.position.y, h.end.y, 0.0, false)
	lights.clear()
	# parapets with a coping, the edge you cannot go over
	var e := 0.6
	for r: Array in [[X0 - e - 0.4, X1 + e + 0.4, Z0 - e - 0.4, Z0 - e], [X0 - e - 0.4, X1 + e + 0.4, Z1 + e, Z1 + e + 0.4], [X0 - e - 0.4, X0 - e, Z0 - e, Z1 + e], [X1 + e, X1 + e + 0.4, Z0 - e, Z1 + e]]:
		b.box("wall", r[0], r[1], RY - 0.2, RY + 1.05, r[2], r[3])
		kit.bbox("p_grey", float(r[0]) - 0.05, float(r[1]) + 0.05, RY + 1.05, RY + 1.15, float(r[2]) - 0.05, float(r[3]) + 0.05, 0.02, false)
		kit.solid(r[0], r[1], RY + 1.05, RY + 2.6, r[2], r[3], "parapet")
	# the building goes on north under a lower roof (seen, not walked)
	b.box("roof", X0 - 1.0, X1 + 1.0, RY - 3.4, RY - 3.0, Z1 + 1.0, 70.0, false)
	b.box("wall", X0 - 1.0, X1 + 1.0, 0.0, RY - 3.4, Z1 + 1.0, Z1 + 1.4, false)
	b.box("clad", X0 - 1.0, X0 - 0.6, -10.0, RY - 3.4, Z1 + 1.0, 70.0, false)
	b.box("clad", X1 + 0.6, X1 + 1.0, -10.0, RY - 3.4, Z1 + 1.0, 70.0, false)
	b.box("clad", X0 - 1.0, X0 - 0.6, -10.0, RY, Z0 - 1.0, Z1 + 1.0, false)
	b.box("clad", X1 + 0.6, X1 + 1.0, -10.0, RY, Z0 - 1.0, Z1 + 1.0, false)
	b.box("clad", X0 - 1.0, X1 + 1.0, -10.0, RY, Z0 - 1.0, Z0 - 0.6, false)
	# where he came up: a fixed ladder's head over the south parapet
	kit.bbox("p_yellow", -1.0, -0.9, RY + 1.0, RY + 2.1, Z0 - 0.9, Z0 - 0.8, 0.01, false)
	kit.bbox("p_yellow", 0.9, 1.0, RY + 1.0, RY + 2.1, Z0 - 0.9, Z0 - 0.8, 0.01, false)
	kit.bar("p_yellow", Vector3(-0.95, RY + 2.1, Z0 - 0.85), Vector3(0.95, RY + 2.1, Z0 - 0.85), 0.06)
	# the big duct across the roof: climb it (a crate to step from, or a ledge to grab), drop off the far side
	var dz0 := -46.0
	var dz1 := -44.4
	b.box("clad_grey", X0, X1, RY + 0.5, RY + 2.8, dz0, dz1)
	kit.solid(X0, X1, RY, RY + 0.5, dz0, dz1, "duct")
	var x := X0 + 1.5
	while x < X1:
		kit.bbox("p_grey", x - 0.08, x + 0.08, RY + 0.42, RY + 2.88, dz0 - 0.08, dz1 + 0.08, 0.02, false)
		kit.bbox("p_dark", x - 0.5, x + 0.5, RY, RY + 0.5, dz0 + 0.2, dz1 - 0.2, 0.03, false)
		x += 3.0
	kit.bbox("plywood", -3.9, -2.3, RY, RY + 1.25, dz0 - 2.0, dz0 - 0.4, 0.05)
	kit.bbox("p_dark", -3.95, -2.25, RY + 1.0, RY + 1.08, dz0 - 2.05, dz0 - 0.35, 0.01, false)
	kit.sign("FREIGHT HATCH 4 >", Vector3(-6.0, RY + 1.7, dz0 - 0.02), PI, 0.32, Color(0.95, 0.78, 0.25), "")
	# roof plant: air handlers with turning fans, a pipe rack to hop, vent stacks, a water tank, the red aviation lamps
	for c: Vector2 in [Vector2(10.0, -38.0), Vector2(16.5, -38.0), Vector2(-14.0, -36.5), Vector2(-14.0, -53.0), Vector2(15.0, -54.0)]:
		_air_handler(c)
	var pz := -31.0
	for i in 3:
		var py := RY + 0.38 + float(i % 2) * 0.0
		var px := float(i) * 0.36 - 0.36
		kit.tube(["p_grey", "p_blue", "p_yellow"][i], Vector3(X0 + 0.5, py, pz + px), Vector3(16.0, py, pz + px), 0.16, 12)
	var sx := X0 + 1.5
	while sx < 16.0:
		kit.bbox("p_dark", sx - 0.06, sx + 0.06, RY, RY + 0.6, pz - 0.7, pz + 0.7, 0.01, false)
		kit.bar("p_dark", Vector3(sx, RY + 0.6, pz - 0.7), Vector3(sx, RY + 0.6, pz + 0.7), 0.08)
		sx += 2.5
	kit.solid(X0, 16.2, RY, RY + 0.95, pz - 0.7, pz + 0.7, "pipes")
	for c: Vector2 in [Vector2(-20.0, -20.0), Vector2(-9.0, -15.0), Vector2(20.0, -46.5)]:
		kit.tube("p_grey", Vector3(c.x, RY, c.y), Vector3(c.x, RY + 3.2, c.y), 0.32, 12)
		kit.tube("p_dark", Vector3(c.x, RY + 3.2, c.y), Vector3(c.x, RY + 3.6, c.y), 0.42, 12)
		kit.solid(c.x - 0.35, c.x + 0.35, RY, RY + 3.6, c.y - 0.35, c.y + 0.35, "stack")
	_water_tank(Vector2(17.0, -18.0))
	for c: Vector2 in [Vector2(X0 - 0.6, Z0 - 0.6), Vector2(X1 + 0.6, Z0 - 0.6), Vector2(X0 - 0.6, Z1 + 0.6), Vector2(X1 + 0.6, Z1 + 0.6)]:
		kit.tube("p_dark", Vector3(c.x, RY + 1.0, c.y), Vector3(c.x, RY + 3.4, c.y), 0.05, 6)
		kit.b.ocyl("g_red", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(c.x, RY + 3.55, c.y)), 0.12, 0.13, 10, true)
	# FOINT's own sign over the north parapet, facing the way you come, floodlit from below
	_foint_sign()
	# roof lamps: a few cold floods on the plant, warm at the hatch
	kit.lamp("flood", Vector3(-8.0, RY + 3.0, -12.4), "amber", {"face": Vector3(0, 0.45, -1).normalized(), "energy": 0.0, "light": false, "shaft": 7.0, "r0": 0.3, "r1": 3.0})
	kit.lamp("flood", Vector3(8.0, RY + 3.0, -12.4), "amber", {"face": Vector3(0, 0.45, -1).normalized(), "energy": 0.0, "light": false, "shaft": 7.0, "r0": 0.3, "r1": 3.0})
	kit.light(Vector3(0.0, RY + 5.0, -14.0), "amber", 2.4, 22.0)
	kit.light(Vector3(-14.0, RY + 4.0, -38.0), "cool", 1.0, 18.0)
	kit.light(Vector3(12.0, RY + 4.0, -50.0), "cool", 0.8, 18.0)
	# a lamp mast over the hatch: the warm pool you head for across the dark roof
	kit.tube("p_dark", Vector3(-3.6, RY, -27.6), Vector3(-3.6, RY + 5.2, -27.6), 0.08, 8)
	kit.bar("p_dark", Vector3(-3.6, RY + 5.2, -27.6), Vector3(-2.2, RY + 5.2, -26.4), 0.07)
	kit.lamp("flood", Vector3(-2.1, RY + 5.0, -26.3), "warm", {"face": Vector3(0.3, -1.0, 0.25).normalized(), "energy": 1.8, "reach": 12.0, "shaft": 5.2, "r0": 0.25, "r1": 2.4})
	kit.solid(-3.75, -3.45, RY, RY + 5.2, -27.75, -27.45, "mast")
	_hatch()


## A floor slab x0..x1 / z0..z1 with its top at y and rectangular holes left in it: cut into strips between the holes' edges. Top in "roof" (wet), underside in "clad_grey".
func _slab(x0: float, x1: float, z0: float, z1: float, y: float, holes: Array[Rect2]) -> void:
	var zs: Array[float] = [z0, z1]
	for h in holes:
		if h.size.x > 0.0:
			zs.append(h.position.y)
			zs.append(h.end.y)
	zs.sort()
	for i in zs.size() - 1:
		var za := zs[i]
		var zb := zs[i + 1]
		if zb - za < 0.01:
			continue
		var zm := (za + zb) * 0.5
		var xs: Array = [[x0, x1]]
		for h in holes:
			if h.size.x <= 0.0 or zm < h.position.y or zm > h.end.y:
				continue
			var nx: Array = []
			for seg: Array in xs:
				var s0: float = seg[0]
				var s1: float = seg[1]
				if h.end.x <= s0 or h.position.x >= s1:
					nx.append(seg)
					continue
				if h.position.x > s0:
					nx.append([s0, h.position.x])
				if h.end.x < s1:
					nx.append([h.end.x, s1])
			xs = nx
		for seg: Array in xs:
			kit.b.box("roof", seg[0], seg[1], y - 0.1, y, za, zb)
			kit.b.box("clad_grey", seg[0], seg[1], CY, y - 0.1, za, zb, false)


func _air_handler(c: Vector2) -> void:
	var hx := 1.7
	var hz := 1.5
	kit.bbox("p_grey", c.x - hx, c.x + hx, RY + 0.3, RY + 2.4, c.y - hz, c.y + hz, 0.06, true, null, "plant")
	kit.bbox("p_dark", c.x - hx + 0.1, c.x + hx - 0.1, RY, RY + 0.3, c.y - hz + 0.1, c.y + hz - 0.1, 0.02, false)
	kit.solid(c.x - hx, c.x + hx, RY, RY + 0.3, c.y - hz, c.y + hz, "plant")
	for k in 7:      # louvres down both long sides
		var y := RY + 0.6 + float(k) * 0.22
		for s: float in [-1.0, 1.0]:
			kit.obbox("p_dark", Transform3D(Basis(Vector3.RIGHT, 0.5 * s), Vector3(c.x, y, c.y + s * (hz + 0.02))), Vector3(hx - 0.25, 0.05, 0.03), 0.0)
	kit.b.ocyl("p_dark", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(c.x, RY + 2.5, c.y)), 1.05, 0.12, 18, true)
	kit.lamp("cage", Vector3(c.x + 0.9, RY + 2.0, c.y - hz - 0.06), "warm", {"face": Vector3(0, 0, -1), "energy": 0.9, "reach": 9.0})
	var fan := Node3D.new()
	fan.position = Vector3(c.x, RY + 2.6, c.y)
	node.add_child(fan)
	var fb := kit.builder()
	for k in 5:
		var a := TAU * float(k) / 5.0
		kit.obbox("p_steel", Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.FORWARD, 0.35), Vector3(cos(a) * 0.45, 0.0, -sin(a) * 0.45)), Vector3(0.42, 0.012, 0.13), 0.0, fb)
	fb.ocyl("p_dark", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), 0.14, 0.06, 10, true)
	fb.commit(fan)
	_fans.append(fan)
	for k in 5:      # the guard grille over it
		var gx := c.x - 0.8 + float(k) * 0.4
		kit.bar("p_dark", Vector3(gx, RY + 2.72, c.y - 1.0), Vector3(gx, RY + 2.72, c.y + 1.0), 0.03)


func _water_tank(c: Vector2) -> void:
	for s: Vector2 in [Vector2(-1.4, -1.4), Vector2(1.4, -1.4), Vector2(1.4, 1.4), Vector2(-1.4, 1.4)]:
		kit.bar("p_dark", Vector3(c.x + s.x, RY, c.y + s.y), Vector3(c.x + s.x * 0.8, RY + 4.0, c.y + s.y * 0.8), 0.14, -1.0, Vector3.FORWARD)
		kit.solid(c.x + s.x - 0.12, c.x + s.x + 0.12, RY, RY + 4.0, c.y + s.y - 0.12, c.y + s.y + 0.12, "leg")
	kit.bar("p_dark", Vector3(c.x - 1.4, RY + 1.6, c.y - 1.4), Vector3(c.x + 1.4, RY + 1.6, c.y + 1.4), 0.06, -1.0, Vector3.UP)
	kit.bar("p_dark", Vector3(c.x + 1.4, RY + 1.6, c.y - 1.4), Vector3(c.x - 1.4, RY + 1.6, c.y + 1.4), 0.06, -1.0, Vector3.UP)
	kit.b.ocyl("p_cream", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(c.x, RY + 5.6, c.y)), 1.9, 1.6, 22, true)
	kit.b.ocyl("p_dark", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(c.x, RY + 7.5, c.y)), 2.0, 0.3, 22, true, 1.0, 0.0, 0.5)
	kit.sign("FOINT", Vector3(c.x, RY + 5.8, c.y - 1.92), PI, 0.7, Color(0.15, 0.12, 0.1), "")


func _foint_sign() -> void:
	var z := Z1 + 0.6
	var y0 := RY + 1.2
	for xx: float in [-12.0, -4.0, 4.0, 12.0]:
		kit.ibeam("p_dark", Vector3(xx, RY - 0.2, z + 0.3), Vector3(xx, y0 + 6.2, z + 0.3), 0.3, 0.22, Vector3.BACK)
	kit.ibeam("p_dark", Vector3(-13.0, y0 + 0.2, z + 0.3), Vector3(13.0, y0 + 0.2, z + 0.3), 0.3, 0.2)
	kit.ibeam("p_dark", Vector3(-13.0, y0 + 6.0, z + 0.3), Vector3(13.0, y0 + 6.0, z + 0.3), 0.3, 0.2)
	kit.bbox("p_dark", -13.0, 13.0, y0 + 0.4, y0 + 5.8, z + 0.36, z + 0.46, 0.0, false)
	var l := kit.sign("FOINT", Vector3(0.0, y0 + 3.2, z + 0.3), PI, 4.3, Color(1.0, 0.62, 0.2), "", true)
	l.outline_size = 0
	kit.sign("FULFILMENT  CENTRE  09", Vector3(0.0, y0 + 0.9, z + 0.3), PI, 0.55, Color(1.0, 0.72, 0.35), "", true)
	kit.light(Vector3(0.0, y0 + 3.0, z - 2.5), "amber", 1.6, 16.0)


func _hatch() -> void:
	var h := HATCH
	var c := 0.4
	# the curb round the opening, hazard paint
	kit.bbox("hazard", h.position.x - c, h.end.x + c, RY, RY + 0.4, h.position.y - c, h.position.y, 0.03)
	kit.bbox("hazard", h.position.x - c, h.end.x + c, RY, RY + 0.4, h.end.y, h.end.y + c, 0.03)
	kit.bbox("hazard", h.position.x - c, h.position.x, RY, RY + 0.4, h.position.y, h.end.y, 0.03)
	kit.bbox("hazard", h.end.x, h.end.x + c, RY, RY + 0.4, h.position.y, h.end.y, 0.03)
	# the shaft's lining down through the slab
	kit.b.box("p_dark", h.position.x - 0.05, h.end.x + 0.05, CY - 0.1, RY - 0.1, h.position.y - 0.05, h.position.y, false)
	kit.b.box("p_dark", h.position.x - 0.05, h.end.x + 0.05, CY - 0.1, RY - 0.1, h.end.y, h.end.y + 0.05, false)
	# two leaves, hinged on the curb's long sides
	for s: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(s * (h.size.x * 0.5), RY + 0.42, h.get_center().y)
		node.add_child(hinge)
		var lb := kit.builder()
		kit.obbox("p_yellow", Transform3D(Basis.IDENTITY, Vector3(-s * h.size.x * 0.25, 0.04, 0.0)), Vector3(h.size.x * 0.25 - 0.01, 0.04, h.size.y * 0.5 + 0.1), 0.02, lb)
		for k in 3:
			kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(-s * h.size.x * 0.25, 0.1, -1.0 + float(k))), Vector3(h.size.x * 0.22, 0.025, 0.05), 0.0, lb)
		lb.commit(hinge)
		_leaves.append(hinge)
	_lid = kit.solid(h.position.x, h.end.x, RY + 0.3, RY + 0.5, h.position.y, h.end.y, "hatch")
	# RAILJACK at the hatch's console (the shared minigame door, terminal only: winning opens our leaves)
	_terminal = lv.bo.minigame_door({"door": false, "title": "FREIGHT HATCH 4", "difficulty": 1, "seed": "fw-roof-hatch",
		"panel": {"x": 3.9, "y": RY, "z": -24.0, "yaw": -PI * 0.5}, "on_open": func(_quiet: bool) -> void: _open_hatch()})
	kit.lamp("cage", Vector3(3.95, RY + 2.0, -25.1), "warm", {"face": Vector3.LEFT, "energy": 0.8, "reach": 7.0})
	# the ladder down: rungs on the shaft's south wall, the climber facing them
	kit.ladder(Vector3(0.0, CAT_Y, h.position.y + 0.3), Vector3(0.0, 0.0, -1.0), RY + 0.4)


func _open_hatch() -> void:
	hatch_open = true
	if _lid != null:
		_lid.set_off(true)


# ======================================================================================================================================================================
# THE RAFTERS
# ======================================================================================================================================================================

func _rafters() -> void:
	# the landing under the hatch and the catwalk west along the line of the trusses
	kit.deck(-1.9, 1.9, -26.6, -21.4, CAT_Y, {"rails": "nse"})
	kit.rail(Vector3(-1.85, CAT_Y, -26.55), Vector3(-1.85, CAT_Y, -24.85))
	kit.rail(Vector3(-1.85, CAT_Y, -23.15), Vector3(-1.85, CAT_Y, -21.45))
	kit.deck(-13.0, -1.9, -24.8, -23.2, CAT_Y, {"rails": "ns"})
	kit.bbox("hazard", -13.06, -13.0, CAT_Y - 0.2, CAT_Y + 0.02, -24.8, -23.2, 0.0, false)
	for xx: float in [-12.4, -8.0, -4.0, 0.0]:      # hangers to the trusses
		kit.bar("p_dark", Vector3(xx, CAT_Y - 0.15, -24.85), Vector3(xx, CY, -24.85), 0.05)
		kit.bar("p_dark", Vector3(xx, CAT_Y - 0.15, -23.15), Vector3(xx, CY, -23.15), 0.05)
	kit.lamp("cage", Vector3(-12.6, CAT_Y + 1.6, -23.2), "amber", {"face": Vector3.FORWARD, "energy": 0.7, "reach": 6.0})
	# the overhead cargo line: a loop of rail under the trusses, three carriers round it at walking pace, always one coming
	var rail_y := 28.5
	var loop: Array[Vector3] = [Vector3(0, 0, 0), Vector3(0, 0, -21.5), Vector3(-3.8, 0, -21.5), Vector3(-3.8, 0, 0)]
	var corners: Array[Vector3] = []
	for p in loop:
		corners.append(Vector3(-15.4, rail_y, -24.0) + p)
	for i in 4:
		kit.ibeam("p_yellow", corners[i], corners[(i + 1) % 4], 0.34, 0.2)
	for p in corners:
		kit.bar("p_dark", p, Vector3(p.x, CY, p.z), 0.08)
	kit.sign("CARGO LINE B", Vector3(-17.3, rail_y - 0.55, -23.8), 0.0, 0.26, Color(0.1, 0.08, 0.05), "")
	var start := 0.0
	# they come up the east leg to the catwalk's end, turn west and run south beside the wall racks: board one as it passes, step off onto the racks
	var round_: Array[Vector3] = [Vector3(0, 0, 0), Vector3(-3.8, 0, 0), Vector3(-3.8, 0, -21.5), Vector3(0, 0, -21.5)]
	for i in 3:
		_carrier(round_, start + float(i) * 50.6 / 3.0, rail_y)
	# the wall racks' top decks are the way on; their ladders go down to the floor
	kit.ladder(Vector3(-22.4, FY, -58.45), Vector3(0.0, 0.0, 1.0), RACK_TOP)
	kit.ladder(Vector3(-22.4, FY, -13.55), Vector3(0.0, 0.0, -1.0), RACK_TOP)
	kit.lamp("cage", Vector3(-21.0, RACK_TOP + 1.4, -59.6), "warm", {"face": Vector3.BACK, "energy": 0.9, "reach": 8.0})


## One carrier of the cargo line: a steel pallet frame on four hangers from a trolley that rides the rail. It runs round `pts` (offsets from the NW corner) at 3 m/s.
func _carrier(pts: Array[Vector3], start: float, rail_y: float) -> void:
	var rest := Vector3(-15.4, CARRIER_Y, -24.0)
	var n := Node3D.new()
	n.position = rest
	node.add_child(n)
	var cb := kit.builder()
	kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(0.0, -0.11, 0.0)), Vector3(1.2, 0.1, 1.2), 0.03, cb)
	kit.obbox("plywood", Transform3D(Basis.IDENTITY, Vector3(0.0, -0.01, 0.0)), Vector3(1.12, 0.012, 1.12), 0.0, cb)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		kit.obbox("hazard", Transform3D(Basis.IDENTITY, Vector3(s.x * 1.12, 0.02, s.y * 1.12)), Vector3(0.09, 0.03, 0.09), 0.01, cb)
		kit.bar("p_dark", Vector3(s.x * 1.1, 0.0, s.y * 1.1), Vector3(s.x * 0.25, rail_y - CARRIER_Y - 0.35, s.y * 0.25), 0.035, -1.0, Vector3.UP, cb, 0.0)
	kit.obbox("p_yellow", Transform3D(Basis.IDENTITY, Vector3(0.0, rail_y - CARRIER_Y - 0.25, 0.0)), Vector3(0.35, 0.18, 0.5), 0.04, cb)
	kit.obbox("g_amber", Transform3D(Basis.IDENTITY, Vector3(0.0, rail_y - CARRIER_Y - 0.25, 0.51)), Vector3(0.12, 0.05, 0.01), 0.0, cb)
	cb.commit(n)
	var s := kit.solid(rest.x - 1.2, rest.x + 1.2, CARRIER_Y - 0.25, CARRIER_Y, rest.z - 1.2, rest.z + 1.2, "carrier")
	mach.mover(s, n, FwMachines.loop(pts, 3.0, start))


# ======================================================================================================================================================================
# DISPATCH
# ======================================================================================================================================================================

func _dispatch() -> void:
	kit.hall(X0, X1, Z0, Z1, FY, CY, {"no_ceiling": true, "bay": 8.0, "dado": 4.2, "open": [
		{"side": "n", "c": 0.0, "w": 6.6, "h": 6.0}, {"side": "n", "c": -14.0, "w": 4.8, "h": 5.0},
		{"side": "w", "c": -35.0, "w": 4.8, "h": 5.0}, {"side": "e", "c": -35.0, "w": 4.8, "h": 5.0}]})
	# racks: double-deep pallet racking along both walls (the west tops are the rafters' way down), two shorter runs in the middle making the aisles
	_rack(-23.6, -21.2, -58.2, -38.2, RACK_TOP, true, [Vector2(-49.6, -47.8), Vector2(-55.0, -53.2)])
	_rack(-23.6, -21.2, -31.8, -13.6, RACK_TOP, true, [])
	_rack(21.2, 23.6, -58.2, -38.2, RACK_TOP, false, [])
	_rack(21.2, 23.6, -31.8, -13.6, RACK_TOP, false, [])
	_rack(-12.2, -9.8, -52.0, -30.4, FY + 6.2, false, [])
	_rack(9.8, 12.2, -52.0, -30.4, FY + 6.2, false, [])
	# the floor's painted lanes: walkways along the racks, the dispatch bays
	for xx: float in [-20.6, -13.0, -9.2, 9.2, 13.0, 20.6]:
		kit.b.box("p_yellow", xx - 0.06, xx + 0.06, FY, FY + 0.01, -58.5, -14.5, false)
	for zz: float in [-26.0, -20.0]:
		kit.b.box("p_yellow", -8.5, 8.5, FY, FY + 0.01, zz - 0.06, zz + 0.06, false)
	kit.b.box("hazard", -3.4, 3.4, FY, FY + 0.012, Z1 - 1.6, Z1 - 0.2, false)
	# cover: pallet stacks, crate piles, the dispatch desk, carts
	_floor_cargo()
	_desk(Vector3(0.0, FY, -21.0))
	# security: three roll-up doors and the way on
	d_west = sec.door("shutter", Vector3(X0, FY, -35.0), Vector3.RIGHT, {"label": "SECURITY 1"})
	d_east = sec.door("shutter", Vector3(X1, FY, -35.0), Vector3.LEFT, {"label": "SECURITY 2"})
	d_north = sec.door("shutter", Vector3(-14.0, FY, Z1), Vector3.FORWARD * -1.0, {"label": "SECURITY 3"})
	exit_door = sec.door("shutter", Vector3(0.0, FY, Z1), Vector3.FORWARD * -1.0, {"w": 6.2, "h": 5.6, "exit": true})
	kit.sign("SORTING", Vector3(0.0, FY + 8.0, Z1 - 0.32), PI, 1.1, Color(0.96, 0.82, 0.35), "p_dark")
	kit.sign("> > >", Vector3(0.0, FY + 6.95, Z1 - 0.32), PI, 0.5, Color(0.96, 0.82, 0.35), "")
	# light: high-bay lamps in rows with haze under them, cooler tubes over the desk, red beacons that wake with the alarm
	for xx: float in [-6.0, 6.0, 16.5]:
		for zz: float in [-54.0, -42.0, -30.0, -18.0]:
			var lit := (int(xx) + int(zz)) % 2 == 0
			var l := kit.lamp("bay", Vector3(xx, 25.6, zz), "warm", {"hang": CY, "energy": 1.1, "reach": 16.0, "light": true, "shaft": 10.5 if lit else 0.0, "r0": 0.4, "r1": 3.4})
			if l != null:
				_work_lights.append(l)
	for p: Vector3 in [Vector3(-15.0, FY + 4.5, -50.0), Vector3(15.0, FY + 4.5, -50.0), Vector3(0.0, FY + 4.5, -44.0), Vector3(-15.0, FY + 4.5, -24.0), Vector3(15.0, FY + 4.5, -24.0)]:
		kit.light(p, "warm", 0.9, 13.0)
	kit.light(Vector3(-17.0, 21.0, -40.0), "warm", 0.9, 16.0)
	kit.light(Vector3(-17.0, 21.0, -24.0), "cool", 0.6, 14.0)
	for zz: float in [-36.0, -18.0]:
		kit.lamp("tube", Vector3(-3.0, FY + 3.4, zz + 15.0), "cool", {"hang": FY + 5.0, "energy": 0.5, "reach": 7.0, "light": zz == -36.0})
	for p: Vector3 in [Vector3(X0 + 0.25, FY + 7.5, -46.0), Vector3(X1 - 0.25, FY + 7.5, -46.0), Vector3(X0 + 0.25, FY + 7.5, -24.0), Vector3(X1 - 0.25, FY + 7.5, -24.0)]:
		_alarm_beacon(p)


## A run of double-deep pallet racking x0..x1 / z0..z1 up to `top`. deck: a walkable top (with `gaps` along z left open as jumps). Loaded with pallets of cargo.
func _rack(x0: float, x1: float, z0: float, z1: float, top: float, deck: bool, gaps: Array) -> void:
	var levels: Array[float] = []
	var lv_y := FY + 2.05
	while lv_y < top - 0.5:
		levels.append(lv_y)
		lv_y += 2.05
	var bays := maxi(1, roundi((z1 - z0) / 2.7))
	var bw := (z1 - z0) / float(bays)
	var cargo: Array[Transform3D] = []
	var cargo2: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x0 * 13.0 + z0 * 7.0)
	for i in bays + 1:
		var z := z0 + bw * float(i)
		for xx: float in [x0 + 0.06, x1 - 0.06]:
			kit.bbox("p_blue", xx - 0.05, xx + 0.05, FY, top, z - 0.05, z + 0.05, 0.012, false)
		# the frame's bracing between front and back uprights
		var yb := FY + 0.4
		while yb < top - 1.0:
			kit.bar("p_blue", Vector3(x0 + 0.06, yb, z), Vector3(x1 - 0.06, yb + 0.9, z), 0.035, -1.0, Vector3.FORWARD, null, 0.0)
			yb += 1.8
		kit.bbox("p_dark", x0 - 0.02, x0 + 0.14, FY, FY + 0.12, z - 0.12, z + 0.12, 0.01, false)
		kit.bbox("p_dark", x1 - 0.14, x1 + 0.02, FY, FY + 0.12, z - 0.12, z + 0.12, 0.01, false)
	for y in levels + [top - 0.08]:
		for xx: float in [x0 + 0.06, x1 - 0.06]:
			kit.bbox("p_orange", xx - 0.04, xx + 0.04, y - 0.16, y, z0, z1, 0.01, false)
	for i in bays:
		var zc := z0 + bw * (float(i) + 0.5)
		var gap := false
		for g: Vector2 in gaps:
			if zc > g.x and zc < g.y:
				gap = true
		for y in [FY] + levels:
			if gap and y > FY + 0.1:
				continue
			for k in 2:
				var xc := lerpf(x0, x1, 0.25 + 0.5 * float(k))
				if rng.randf() < 0.12:
					continue
				var xf := Transform3D(Basis(Vector3.UP, (rng.randf() - 0.5) * 0.06), Vector3(xc, y + 0.01, zc + (rng.randf() - 0.5) * 0.2))
				if rng.randf() < 0.5:
					cargo.append(xf)
				else:
					cargo2.append(xf)
	kit.props("pallet_a", _pallet_a, cargo, node)
	kit.props("pallet_b", _pallet_b, cargo2, node)
	# collision: the whole rack is solid; a deck's gaps are open bays you can fall through
	if deck:
		var segs: Array = [[z0, z1]]
		for g: Vector2 in gaps:
			var nx: Array = []
			for sgm: Array in segs:
				if g.y <= float(sgm[0]) or g.x >= float(sgm[1]):
					nx.append(sgm)
				else:
					if g.x > float(sgm[0]):
						nx.append([sgm[0], g.x])
					if g.y < float(sgm[1]):
						nx.append([g.y, sgm[1]])
			segs = nx
		for sgm: Array in segs:
			kit.b.box("tread", x0 + 0.02, x1 - 0.02, top - 0.06, top, sgm[0], sgm[1], false)
			kit.bbox("hazard", x0, x1, top - 0.08, top + 0.01, float(sgm[0]), float(sgm[0]) + 0.1, 0.0, false)
			kit.bbox("hazard", x0, x1, top - 0.08, top + 0.01, float(sgm[1]) - 0.1, float(sgm[1]), 0.0, false)
			kit.solid(x0, x1, FY, top, sgm[0], sgm[1], "rack")
		for g: Vector2 in gaps:
			kit.solid(x0, x1, FY, FY + 1.6, g.x, g.y, "rack")
	else:
		kit.solid(x0, x1, FY, top, z0, z1, "rack")


## A pallet of brown boxes, shrink-wrapped, 1.1 x 1.1 x ~1.3 (foot at 0)
func _pallet_a(bd: UfBuild) -> void:
	_pallet_base(bd)
	kit.obbox("card", Transform3D(Basis.IDENTITY, Vector3(-0.27, 0.48, -0.27)), Vector3(0.26, 0.33, 0.26), 0.02, bd)
	kit.obbox("card_dark", Transform3D(Basis.IDENTITY, Vector3(0.27, 0.48, -0.27)), Vector3(0.26, 0.33, 0.26), 0.02, bd)
	kit.obbox("card", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.48, 0.27)), Vector3(0.53, 0.33, 0.26), 0.02, bd)
	kit.obbox("card_dark", Transform3D(Basis.IDENTITY, Vector3(-0.2, 1.06, 0.0)), Vector3(0.32, 0.25, 0.5), 0.02, bd)
	kit.obbox("tape", Transform3D(Basis.IDENTITY, Vector3(-0.2, 1.31, 0.0)), Vector3(0.05, 0.005, 0.5), 0.0, bd)
	kit.obbox("wrap", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5, 0.0)), Vector3(0.545, 0.16, 0.545), 0.0, bd)


## A pallet of drums and a crate, 1.1 x 1.1 x ~1.2
func _pallet_b(bd: UfBuild) -> void:
	_pallet_base(bd)
	for p: Vector2 in [Vector2(-0.27, -0.27), Vector2(0.27, -0.27)]:
		bd.ocyl("p_blue", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(p.x, 0.58, p.y)), 0.25, 0.42, 14, true)
		bd.ocyl("p_dark", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(p.x, 0.62, p.y)), 0.258, 0.02, 14, false)
	kit.obbox("plywood", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5, 0.27)), Vector3(0.52, 0.34, 0.25), 0.03, bd)
	kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5, 0.27)), Vector3(0.53, 0.04, 0.26), 0.0, bd)


func _pallet_base(bd: UfBuild) -> void:
	for k in 3:
		kit.obbox("plywood", Transform3D(Basis.IDENTITY, Vector3(-0.45 + 0.45 * float(k), 0.05, 0.0)), Vector3(0.05, 0.05, 0.55), 0.0, bd)
	for k in 5:
		kit.obbox("plywood", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.125, -0.48 + 0.24 * float(k))), Vector3(0.55, 0.012, 0.06), 0.0, bd)


func _floor_cargo() -> void:
	var stacks: Array[Transform3D] = []
	var big: Array[Vector3] = []
	# low cover (a pallet, 1.3 m) in the open floor, and taller piles (two high) at the edges of the fight
	for p: Vector3 in [Vector3(-5.5, 0, -48.0), Vector3(-4.3, 0, -48.0), Vector3(5.0, 0, -44.0), Vector3(-6.0, 0, -36.0), Vector3(6.5, 0, -33.0), Vector3(-2.0, 0, -29.0),
			Vector3(3.0, 0, -52.5), Vector3(16.0, 0, -44.0), Vector3(-16.5, 0, -46.0), Vector3(15.5, 0, -27.0), Vector3(-15.5, 0, -30.0), Vector3(1.5, 0, -40.5)]:
		stacks.append(Transform3D(Basis(Vector3.UP, p.x * 0.07), Vector3(p.x, FY, p.z)))
		kit.solid(p.x - 0.58, p.x + 0.58, FY, FY + 1.3, p.z - 0.58, p.z + 0.58, "cargo")
	for p: Vector3 in [Vector3(-7.0, 0, -42.0), Vector3(7.5, 0, -50.0), Vector3(7.0, 0, -26.0), Vector3(-7.5, 0, -24.5)]:
		big.append(p)
		stacks.append(Transform3D(Basis(Vector3.UP, 0.04), Vector3(p.x - 0.6, FY, p.z)))
		stacks.append(Transform3D(Basis(Vector3.UP, -0.05), Vector3(p.x + 0.6, FY, p.z)))
		stacks.append(Transform3D(Basis(Vector3.UP, 0.08), Vector3(p.x, FY + 1.32, p.z)))
		kit.solid(p.x - 1.2, p.x + 1.2, FY, FY + 1.3, p.z - 0.6, p.z + 0.6, "cargo")
		kit.solid(p.x - 0.6, p.x + 0.6, FY + 1.3, FY + 2.6, p.z - 0.6, p.z + 0.6, "cargo")
	kit.props("pallet_a", _pallet_a, stacks, node)
	# a parked reach truck by the east racks, a cage of empty pallets by the west
	_truck(Vector3(17.0, FY, -36.0), PI * 0.5)
	var empties: Array[Transform3D] = []
	for k in 6:
		empties.append(Transform3D(Basis.IDENTITY, Vector3(-17.5, FY + 0.15 * float(k), -54.5)))
	kit.props("pallet_empty", func(bd: UfBuild) -> void: _pallet_base(bd), empties, node)
	kit.solid(-18.1, -16.9, FY, FY + 0.9, -55.1, -53.9, "cargo")


## A reach truck (the factory's forklift), parked: chassis, mast, forks, the cage over the seat.
func _truck(at: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	kit.obbox("p_orange", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.55, 0.0)), Vector3(0.6, 0.45, 1.0), 0.08)
	kit.obbox("p_dark", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.18, 0.0)), Vector3(0.62, 0.18, 1.02), 0.04)
	for s: float in [-0.5, 0.5]:
		kit.bar("p_dark", xf * Vector3(s, 1.0, -0.6), xf * Vector3(s, 2.1, -0.6), 0.06)
		kit.bar("p_dark", xf * Vector3(s, 1.0, 0.3), xf * Vector3(s, 2.1, 0.3), 0.06)
		kit.bar("p_grey", xf * Vector3(s * 0.7, 0.0, 1.05), xf * Vector3(s * 0.7, 3.2, 1.05), 0.1, -1.0, Vector3.FORWARD)
		kit.bar("p_steel", xf * Vector3(s * 0.35, 0.08, 1.15), xf * Vector3(s * 0.35, 0.08, 2.2), 0.1, 0.04)
	kit.obbox("p_dark", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.12, -0.15)), Vector3(0.55, 0.03, 0.5), 0.01)
	kit.obbox("g_amber", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.2, -0.15)), Vector3(0.06, 0.05, 0.06), 0.0)
	var c := xf * Vector3(0.0, 0.0, 0.6)
	kit.solid(c.x - 1.1, c.x + 1.1, FY, FY + 1.1, c.z - 1.1, c.z + 1.1, "truck")


## The dispatch desk: a counter round three sides with terminals on it, where the Ticket Punches work.
func _desk(c: Vector3) -> void:
	var w := 4.2
	var d := 1.6
	kit.bbox("p_teal", c.x - w, c.x + w, FY, FY + 0.68, c.z - 0.3, c.z + 0.6, 0.04)
	kit.bbox("p_teal", c.x - w, c.x - w + 0.6, FY, FY + 0.68, c.z, c.z + d * 2.0, 0.04)
	kit.bbox("p_teal", c.x + w - 0.6, c.x + w, FY, FY + 0.68, c.z, c.z + d * 2.0, 0.04)
	kit.bbox("p_cream", c.x - w - 0.05, c.x + w + 0.05, FY + 0.68, FY + 0.74, c.z - 0.4, c.z + 0.7, 0.02, false)
	for k in 3:
		var x := c.x - 2.6 + float(k) * 2.6
		kit.obbox("p_dark", Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(x + 0.9, FY + 1.02, c.z - 0.1)), Vector3(0.36, 0.26, 0.1), 0.03)
		kit.obbox("g_screen", Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(x + 0.9, FY + 1.02, c.z - 0.21)), Vector3(0.3, 0.2, 0.01), 0.0)
		kit.obbox("tape", Transform3D(Basis(Vector3.UP, 0.2 * float(k - 1)), Vector3(x - 0.5, FY + 0.76, c.z + 0.3)), Vector3(0.12, 0.02, 0.17), 0.0)
	kit.sign("DISPATCH", Vector3(c.x, FY + 1.9 + 1.0, c.z + 0.02), PI, 0.42, Color(0.3, 1.0, 0.5), "p_dark", true)
	kit.bar("p_dark", Vector3(c.x - 1.6, FY + 2.5, c.z), Vector3(c.x - 1.6, CY, c.z), 0.04)
	kit.bar("p_dark", Vector3(c.x + 1.6, FY + 2.5, c.z), Vector3(c.x + 1.6, CY, c.z), 0.04)
	kit.light(Vector3(c.x, FY + 2.6, c.z - 1.5), "green", 0.35, 6.0)


## A wall-mounted alarm beacon: a red rotating lamp (dark until the alarm) and the light it sweeps.
func _alarm_beacon(p: Vector3) -> void:
	var inward := Vector3(-signf(p.x), 0.0, 0.0)
	kit.bbox("p_dark", p.x - 0.18 + inward.x * 0.1, p.x + 0.18 + inward.x * 0.1, p.y - 0.25, p.y - 0.1, p.z - 0.18, p.z + 0.18, 0.02, false)
	var n := Node3D.new()
	n.position = p + inward * 0.15
	node.add_child(n)
	var lb := kit.builder()
	lb.ocyl("g_red", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), 0.13, 0.14, 12, true)
	kit.obbox("black", Transform3D(Basis.IDENTITY, Vector3.ZERO), Vector3(0.14, 0.12, 0.025), 0.0, lb)
	lb.commit(n)
	n.visible = false
	_beacons.append(n)
	var l := kit.light(p + inward * 1.2, "red", 0.0, 22.0)
	_alarm_lights.append(l)


# ======================================================================================================================================================================
# the people at work, and the lockdown
# ======================================================================================================================================================================

## The roof's maintenance crew: two Ticket Punches at an air handler, a Bumper shoving a cart along the walkway.
func _roof_crew() -> void:
	sec.spawn("worker_punch", Vector3(10.0, RY, -40.2), PI, {"work": {"mode": "punch", "desk_y": 0.72}})
	sec.spawn("worker_punch", Vector3(12.4, RY, -36.0), -PI * 0.5, {"work": {"mode": "punch", "desk_y": 0.72}})
	sec.spawn("worker_bumper", Vector3(-7.0, RY, -40.0), 0.0, {"work": {"mode": "push", "a": [-7.0, -40.0], "b": [-7.0, -33.0]}})


## Dispatch's shift: Pallet Jacks carrying down the aisles, Ticket Punches at the desk, Bumpers shoving carts. awake: they start fighting (a retry after the alarm).
func _dispatch_crew(awake: bool) -> void:
	var crew: Array[Robot] = []
	crew.append(sec.spawn("worker_jack", Vector3(-4.0, FY, -50.0), 0.0, {"work": {"mode": "carry", "a": [-4.0, -50.0], "b": [-4.0, -32.0]}}))
	crew.append(sec.spawn("worker_jack", Vector3(4.5, FY, -30.0), PI, {"work": {"mode": "carry", "a": [4.5, -30.0], "b": [4.5, -47.0]}}))
	crew.append(sec.spawn("worker_jack", Vector3(-16.0, FY, -24.0), PI, {"work": {"mode": "carry", "a": [-16.0, -24.0], "b": [-16.0, -50.0]}}))
	crew.append(sec.spawn("worker_punch", Vector3(-2.6, FY, -20.2), PI, {"work": {"mode": "punch", "desk_y": 0.72}}))
	crew.append(sec.spawn("worker_punch", Vector3(2.6, FY, -20.2), PI, {"work": {"mode": "punch", "desk_y": 0.72}}))
	crew.append(sec.spawn("worker_punch", Vector3(-6.0, FY, -38.0), PI * 0.5, {"work": {"mode": "punch", "desk_y": 0.72}}))
	crew.append(sec.spawn("worker_bumper", Vector3(16.0, FY, -50.0), 0.0, {"work": {"mode": "push", "a": [16.0, -50.0], "b": [16.0, -22.0]}}))
	crew.append(sec.spawn("worker_bumper", Vector3(0.0, FY, -36.0), PI * 0.5, {"work": {"mode": "push", "a": [-2.0, -36.0], "b": [6.0, -36.0]}}))
	if awake:
		for r in crew:
			_wake(r)


func _wake(r: Robot) -> void:
	if r == null or r.dead:
		return
	if r.has_method(&"wake"):
		r.call(&"wake")
	else:
		var P := Game.player
		if P != null:
			FwSecurity.alert(r, P.x, P.z)


func _alarm_on() -> void:
	lv.sound_alarm()
	for r in sec.spawned:
		if not r.dead and r.y > FY - 1.0 and r.y < FY + 3.0:
			_wake(r)
	if lock == null:
		lock = sec.lockdown([
			[[d_west, ["robot", "robot"]], [d_east, ["robot", "robot"]]],
			[[d_north, ["robot", "robot", "robot"]], [d_west, ["robot"]]],
			[[d_west, ["robot", "robot"]], [d_east, ["robot", "robot"]], [d_north, ["robot"]]],
		], 2)
	sec.start(lock)


# ======================================================================================================================================================================
# stages
# ======================================================================================================================================================================

func stages(bo: Blockout) -> void:
	bo.stage({"id": "roof", "name": "THE ROOF", "spawn": SPAWN,
		"on_enter": func(_b: Blockout, o: Dictionary) -> void:
			sec.clear()
			_roof_crew()
			if not o.get("retry", false):
				pass,
		"objectives": [
			{"id": "hatch", "kind": "custom", "text": "Jack into the hatch console", "at": [3.0, RY, -24.0], "radius": 1.6,
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return hatch_open},
			{"id": "drop", "kind": "reach", "text": "Climb down the hatch", "at": [0.0, CAT_Y, -24.0], "radius": 2.2},
		]})
	bo.stage({"id": "rafters", "name": "THE RAFTERS", "spawn": {"x": 0.0, "y": CAT_Y + 0.05, "z": -24.0, "yaw": -PI * 0.5},
		"on_enter": func(_b: Blockout, _o: Dictionary) -> void:
			_ensure_hatch_open()
			sec.clear()
			_dispatch_crew(false),
		"objectives": [
			{"id": "line", "kind": "reach", "text": "Ride the cargo line", "at": [-17.3, CARRIER_Y, -34.0], "radius": 3.2},
			{"id": "racks", "kind": "reach", "text": "Cross the rack tops", "at": [-22.4, RACK_TOP, -57.2], "radius": 1.8},
			{"id": "floor", "kind": "custom", "text": "Climb down to the floor", "at": [-22.4, FY, -59.0], "radius": 1.5,
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return _on_floor(P),
				"on_done": func(_b: Blockout) -> void: _alarm_on()},
		]})
	bo.stage({"id": "dispatch", "name": "DISPATCH", "spawn": {"x": -21.0, "y": FY + 0.05, "z": -57.0, "yaw": 0.0},
		"on_enter": func(_b: Blockout, o: Dictionary) -> void:
			_ensure_hatch_open()
			if o.get("retry", false):
				sec.clear()
				_dispatch_crew(true)
				lock = null
				_alarm_on(),
		"objectives": [
			{"id": "lockdown", "kind": "custom", "text": "Lockdown: take out Dispatch security", "radius": 1.0,
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return lock != null and lock.done,
				"on_done": func(_b: Blockout) -> void: exit_door.hold = 1e9},
			{"id": "exit", "kind": "reach", "text": "Out to the parcel line", "at": [0.0, FY, Z1 + 1.5], "radius": 2.6,
				"on_start": func(_b: Blockout, _o: Dictionary) -> void: exit_door.hold = 1e9},
		]})


func _ensure_hatch_open() -> void:
	if not hatch_open:
		_open_hatch()
		if _terminal != null:
			_terminal.open(true)
		hatch_f = 1.0


func _on_floor(P: Player) -> bool:
	return P != null and P.grounded and P.y < FY + 1.0 and P.x > X0 and P.x < X1 and P.z > Z0 and P.z < Z1


func tick(dt: float, P: Player) -> void:
	# the hatch's leaves swing open
	if hatch_open and hatch_f < 1.0:
		hatch_f = minf(1.0, hatch_f + dt * 0.7)
	for i in _leaves.size():
		var s := -1.0 if i == 0 else 1.0
		_leaves[i].rotation.z = s * -smoothstep(0.0, 1.0, hatch_f) * 1.95
	for f in _fans:
		f.rotation.y += dt * 5.0
	# falling (or dropping) into the hall at any point in the rafters starts Dispatch
	var st := lv.bo.cur()
	if st.get("id", "") == "rafters" and _on_floor(P):
		for k in 4:
			if lv.bo.cur().get("id", "") != "rafters":
				break
			lv.bo.complete_objective()
	# the alarm's beacons and the red wash
	var on := lv.alarm
	for i in _beacons.size():
		_beacons[i].visible = on
		if on:
			_beacons[i].rotation.y += dt * 6.0
	for l in _alarm_lights:
		l.light_energy = (0.9 + 0.7 * sin(Game.time * 6.0)) * FwKit.LIGHT_GAIN if on else 0.0


func outside_at(cam: Vector3) -> float:
	if cam.x > X0 - 3.0 and cam.x < X1 + 3.0 and cam.z > Z0 - 3.0 and cam.z < Z1 + 3.0:
		return 1.0 if cam.y > RY - 0.2 else 0.0
	return -1.0
