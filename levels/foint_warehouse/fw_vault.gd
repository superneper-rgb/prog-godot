extends FwSection
## FOINT WAREHOUSE's CONTAINMENT and THE HOIST TOWER (new 2026-11-23). Containment is the vault behind RAILJACK's door: a clean ivory-and-gold room round the pod that holds
## BATCH 07, on a raised dais under its cables, a gallery ring above. Taking the cartridge (hold at the pod) seals the vault: the last and biggest lockdown, every kind of robot
## from every door. Then the north door opens on the hoist tower, the climb back up and out: a paternoster lift (open platforms always going up), a landing with a fight on it,
## a counterweight to ride, a second landing and fight, a last ladder, and the doors out into the rain on the export apron.

const X0 := 44.0
const X1 := 84.0
const Z0 := 212.6
const Z1 := 252.0
const FY := -22.0
const CY := -2.0
const POD := Vector3(64.0, -20.8, 232.0)      # the pod's base on the dais
const GAL := -16.6                            # the gallery ring's deck
# the hoist tower
const TX0 := 54.0
const TX1 := 74.0
const TZ0 := 252.6
const TZ1 := 268.0
const TOP := 0.0                              # the apron's ground
const LA := -14.0                             # landing A
const LB := -5.0                              # landing B

var lock: FwSecurity.Lockdown
var taken := false
var exit_door: FwSecurity.Door
var doors: Array[FwSecurity.Door] = []
var _cart: Node3D
var _pod_glass: Node3D
var _pod_light: OmniLight3D
var _vault_lights: Array[OmniLight3D] = []
var _red: Array[OmniLight3D] = []
var _clamps: Array[Node3D] = []
var _open_f := 0.0
var land_a: FwSecurity.Door
var land_b: FwSecurity.Door
var hatch_t: FwSecurity.Door
var lock_a: FwSecurity.Lockdown
var lock_b: FwSecurity.Lockdown
var top_door: FwSecurity.Door


func _init(p_lv: FointWarehouseLevel) -> void:
	super(p_lv, "Vault")


func build() -> void:
	_containment()
	_hoist()
	kit.commit(node, "_vault")


# ======================================================================================================================================================================
# CONTAINMENT
# ======================================================================================================================================================================

func _containment() -> void:
	kit.hall(X0, X1, Z0, Z1, FY, CY, {"sides": "new", "bay": 8.0, "dado": 6.0, "wall": "p_cream", "clad": "p_white", "no_ceiling": true, "open": [
		{"side": "w", "c": 222.0, "w": 4.8, "h": 5.0}, {"side": "e", "c": 222.0, "w": 4.8, "h": 5.0},
		{"side": "w", "c": 244.0, "w": 4.8, "h": 5.0}, {"side": "e", "c": 244.0, "w": 4.8, "h": 5.0},
		{"side": "n", "c": 52.0, "w": 1.9, "h": 1.3}, {"side": "n", "c": 76.0, "w": 1.9, "h": 1.3},
		{"side": "n", "c": 64.0, "w": 6.6, "h": 6.0}]})
	ceiling(X0, X1, Z0, Z1, CY, [Rect2(50.7, 230.7, 2.6, 2.6), Rect2(74.7, 230.7, 2.6, 2.6)])
	# the floor's ring marking, gold trim at the dado
	for r: float in [7.6, 9.0]:
		for i in 48:
			var a0 := TAU * float(i) / 48.0
			var a1 := TAU * float(i + 1) / 48.0
			var p0 := Vector3(POD.x + cos(a0) * r, FY + 0.012, POD.z + sin(a0) * r)
			var p1 := Vector3(POD.x + cos(a1) * r, FY + 0.012, POD.z + sin(a1) * r)
			kit.bar("hazard" if r < 8.0 else "p_yellow", p0, p1, 0.12, 0.02)
	for side: Array in [[X0 + 0.05, Z0, X0 + 0.15, Z1], [X1 - 0.15, Z0, X1 - 0.05, Z1]]:
		kit.bbox("p_yellow", side[0], side[2], FY + 5.9, FY + 6.1, side[1], side[3], 0.02, false)
	# the dais: a round stepped platform (collision: two boxes and a ramp-free step up)
	kit.b.ocyl("p_cream", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(POD.x, FY + 0.3, POD.z)), 6.0, 0.3, 32, true)
	kit.b.ocyl("p_white", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(POD.x, FY + 0.9, POD.z)), 4.6, 0.3, 32, true)
	kit.b.ocyl("p_yellow", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(POD.x, FY + 1.21, POD.z)), 4.62, 0.012, 32, false)
	kit.solid(POD.x - 4.3, POD.x + 4.3, FY, FY + 0.6, POD.z - 4.3, POD.z + 4.3, "dais")
	kit.solid(POD.x - 3.2, POD.x + 3.2, FY, FY + 1.2, POD.z - 3.2, POD.z + 3.2, "dais")
	# the pod: a glass column in gold rings on a plinth, cables up to a crown in the ceiling, four clamps
	kit.b.ocyl("p_dark", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(POD.x, FY + 1.6, POD.z)), 1.5, 0.4, 24, true)
	kit.b.ocyl("p_yellow", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(POD.x, FY + 2.1, POD.z)), 1.25, 0.12, 24, true)
	kit.b.ocyl("p_yellow", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(POD.x, FY + 5.5, POD.z)), 1.25, 0.12, 24, true)
	kit.b.ocyl("p_cream", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(POD.x, FY + 6.2, POD.z)), 1.4, 0.6, 24, true, 1.0, 0.0, 0.8)
	kit.solid(POD.x - 1.5, POD.x + 1.5, FY, FY + 6.8, POD.z - 1.5, POD.z + 1.5, "pod")
	_pod_glass = Node3D.new()
	_pod_glass.position = Vector3(POD.x, FY + 3.8, POD.z)
	node.add_child(_pod_glass)
	var gb := kit.builder()
	gb.ocyl("glass", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), 1.15, 1.6, 24, false)
	gb.commit(_pod_glass)
	_cart = Node3D.new()
	_cart.position = Vector3(POD.x, FY + 3.4, POD.z)
	node.add_child(_cart)
	var cb := kit.builder()
	cb.ocyl("p_dark", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, 0)), 0.32, 0.55, 14, true)
	cb.ocyl("g_amber", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, 0)), 0.26, 0.42, 14, true)
	cb.ocyl("p_yellow", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.6, 0)), 0.34, 0.06, 14, true)
	cb.ocyl("p_yellow", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, -0.6, 0)), 0.34, 0.06, 14, true)
	cb.commit(_cart)
	_pod_light = kit.light(Vector3(POD.x, FY + 3.6, POD.z), "amber", 1.6, 10.0)
	for k in 4:
		var a := TAU * float(k) / 4.0 + PI * 0.25
		var cl := Node3D.new()
		cl.position = Vector3(POD.x + cos(a) * 1.9, FY + 3.8, POD.z + sin(a) * 1.9)
		cl.rotation.y = -a
		node.add_child(cl)
		var clb := kit.builder()
		kit.obbox("p_yellow", Transform3D(Basis.IDENTITY, Vector3(-0.35, 0, 0)), Vector3(0.45, 0.5, 0.25), 0.05, clb)
		kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(0.2, 0, 0)), Vector3(0.2, 0.32, 0.18), 0.03, clb)
		clb.commit(cl)
		_clamps.append(cl)
	for k in 6:
		var a := TAU * float(k) / 6.0
		var p := Vector3(POD.x + cos(a) * 0.9, FY + 6.8, POD.z + sin(a) * 0.9)
		kit.tube("cable", p, Vector3(POD.x + cos(a) * 2.6, CY, POD.z + sin(a) * 2.6), 0.07, 8)
	kit.b.ocyl("p_white", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(POD.x, CY - 0.4, POD.z)), 3.2, 0.4, 24, true)
	kit.sign("BATCH 07", Vector3(POD.x, FY + 1.6, POD.z - 1.52), PI, 0.3, Color(0.1, 0.08, 0.05), "")
	# low barriers and consoles round the dais (cover), coolant tanks along the walls
	for k in 6:
		var a := TAU * float(k) / 6.0 + 0.3
		var p := Vector3(POD.x + cos(a) * 11.0, FY, POD.z + sin(a) * 11.0)
		var xf := Transform3D(Basis(Vector3.UP, -a + PI * 0.5), p)
		kit.obbox("p_cream", xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0)), Vector3(1.6, 0.6, 0.35), 0.08)
		kit.obbox("p_yellow", xf * Transform3D(Basis.IDENTITY, Vector3(0, 1.22, 0)), Vector3(1.62, 0.03, 0.37), 0.01)
		kit.obbox("g_screen", xf * Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 1.3, -0.1)), Vector3(0.6, 0.02, 0.2), 0.0)
		kit.solid(p.x - 1.3, p.x + 1.3, FY, FY + 1.2, p.z - 1.3, p.z + 1.3, "console")
	for p: Vector2 in [Vector2(48.0, 216.5), Vector2(80.0, 216.5), Vector2(48.0, 248.0), Vector2(80.0, 248.0), Vector2(48.0, 233.0), Vector2(80.0, 233.0)]:
		kit.b.ocyl("p_white", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(p.x, FY + 2.0, p.y)), 1.3, 2.0, 18, true)
		kit.b.ocyl("p_yellow", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(p.x, FY + 3.2, p.y)), 1.32, 0.06, 18, false)
		kit.b.ocyl("p_teal", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(p.x, FY + 1.0, p.y)), 1.32, 0.15, 18, false)
		kit.solid(p.x - 1.3, p.x + 1.3, FY, FY + 4.0, p.y - 1.3, p.y + 1.3, "tank")
	# the gallery ring up on the walls (east and west), stairs
	kit.deck(X0, X0 + 4.0, Z0 + 2.0, Z1 - 2.0, GAL, {"rails": "e", "legs": FY, "thick": 0.4, "frame": "p_yellow", "rail_tag": "p_yellow"})
	kit.deck(X1 - 4.0, X1, Z0 + 2.0, Z1 - 2.0, GAL, {"rails": "w", "legs": FY, "thick": 0.4, "frame": "p_yellow", "rail_tag": "p_yellow"})
	kit.stairs(Vector3(X0 + 5.2, FY, 230.0), "-x", 2.2, GAL)
	kit.stairs(Vector3(X1 - 5.2, FY, 234.0), "+x", 2.2, GAL)
	# security everywhere
	doors = [sec.door("shutter", Vector3(X0, FY, 222.0), Vector3.RIGHT, {"label": "VAULT 1"}), sec.door("shutter", Vector3(X1, FY, 222.0), Vector3.LEFT, {"label": "VAULT 2"}),
		sec.door("shutter", Vector3(X0, FY, 244.0), Vector3.RIGHT, {"label": "VAULT 3"}), sec.door("shutter", Vector3(X1, FY, 244.0), Vector3.LEFT, {"label": "VAULT 4"}),
		sec.door("hatch", Vector3(52.0, CY, 232.0), Vector3.DOWN), sec.door("hatch", Vector3(76.0, CY, 232.0), Vector3.DOWN),
		sec.door("vent", Vector3(52.0, FY, Z1), Vector3.BACK * -1.0), sec.door("vent", Vector3(76.0, FY, Z1), Vector3.BACK * -1.0)]
	exit_door = sec.door("shutter", Vector3(64.0, FY, Z1), Vector3.BACK * -1.0, {"w": 6.2, "h": 5.6, "exit": true})
	kit.sign("HOIST  >  EXPORT APRON", Vector3(64.0, FY + 7.6, Z1 - 0.32), PI, 0.5, Color(0.95, 0.85, 0.6), "p_dark")
	# light: clean and cold round the room, warm gold on the pod; red ones waiting for the alarm
	for p: Vector3 in [Vector3(52.0, CY - 2.0, 218.0), Vector3(76.0, CY - 2.0, 218.0), Vector3(52.0, CY - 2.0, 246.0), Vector3(76.0, CY - 2.0, 246.0)]:
		kit.lamp("bay", p, "white", {"hang": CY, "energy": 1.0, "reach": 18.0, "shaft": 12.0, "r0": 0.5, "r1": 3.4})
	for p: Vector3 in [Vector3(56.0, FY + 5.0, 232.0), Vector3(72.0, FY + 5.0, 232.0), Vector3(64.0, FY + 5.0, 220.0), Vector3(64.0, FY + 5.0, 244.0)]:
		_vault_lights.append(kit.light(p, "white", 1.1, 14.0))
	kit.spot(Vector3(POD.x, CY - 0.6, POD.z), Vector3.DOWN, "warm", 1.6, 22.0, 30.0)
	kit.shaft(Vector3(POD.x, CY - 0.6, POD.z), 18.0, 2.0, 4.6, "warm")
	for p: Vector3 in [Vector3(48.0, FY + 8.0, 232.0), Vector3(80.0, FY + 8.0, 232.0), Vector3(64.0, FY + 8.0, 216.0), Vector3(64.0, FY + 8.0, 248.0)]:
		_red.append(kit.light(p, "red", 0.0, 20.0))


func _start_lockdown() -> void:
	var d := doors
	lock = sec.lockdown([
		[[d[0], ["robot", "robot", "guard"]], [d[1], ["robot", "robot"]], [d[4], ["drone", "drone"]]],
		[[d[2], ["guard", "robot", "robot"]], [d[6], ["spider", "spider"]], [d[7], ["spider", "spider"]], [d[5], ["drone"]]],
		[[d[3], ["mech"]], [d[0], ["robot", "robot"]], [d[1], ["guard"]], [d[4], ["drone", "drone"]]],
		[[d[1], ["mech", "robot"]], [d[2], ["guard", "guard"]], [d[6], ["spider", "spider"]], [d[5], ["drone", "drone"]]],
		[[d[0], ["robot", "robot", "robot"]], [d[3], ["robot", "guard", "mech"]], [d[7], ["spider", "spider"]]],
	], 3)
	sec.start(lock)


# ======================================================================================================================================================================
# THE HOIST TOWER
# ======================================================================================================================================================================

func _hoist() -> void:
	kit.hall(TX0, TX1, TZ0, TZ1, FY, TOP + 8.0, {"sides": "ewn", "bay": 6.0, "dado": 3.0, "clad": "clad_grey", "open": [
		{"side": "n", "c": 64.0, "w": 6.0, "h": 6.0, "y": TOP},
		{"side": "w", "c": 259.0, "w": 4.8, "h": 5.0, "y": LA}, {"side": "w", "c": 259.0, "w": 4.8, "h": 5.0, "y": LB}]})
	# the south wall above Containment's (Containment's wall stops at its ceiling)
	kit.b.box("clad_grey", TX0 - 0.6, TX1 + 0.6, CY, TOP + 8.0, Z1, TZ0)
	kit.deck(TX0, 65.2, TZ0, 262.0, FY, {"rails": "", "thick": 0.3})
	mach.pad(TX0, 65.2, TZ0, 262.0, FY, PI * 0.5)
	# the paternoster: open platforms on a loop, up the west column (by the landings), over, down the east one; always one coming
	var up_x := 66.6
	var dn_x := 70.4
	var y0 := FY - 1.0
	var y1 := TOP + 1.6
	var pts: Array[Vector3] = [Vector3(0, 0, 0), Vector3(0, y1 - y0, 0), Vector3(dn_x - up_x, y1 - y0, 0), Vector3(dn_x - up_x, 0, 0)]
	var L := 2.0 * ((y1 - y0) + (dn_x - up_x))
	for k in 8:
		_paternoster_car(Vector3(up_x, y0, 260.0), pts, L * float(k) / 8.0)
	for x: float in [up_x - 1.5, dn_x + 1.5]:
		kit.ibeam("p_yellow", Vector3(x, FY - 1.0, 258.4), Vector3(x, TOP + 3.0, 258.4), 0.36, 0.26, Vector3.FORWARD)
		kit.ibeam("p_yellow", Vector3(x, FY - 1.0, 261.6), Vector3(x, TOP + 3.0, 261.6), 0.36, 0.26, Vector3.FORWARD)
	kit.b.ocyl("p_dark", Transform3D(Basis(Vector3.UP, 0.0), Vector3((up_x + dn_x) * 0.5, TOP + 2.6, 260.0)), 2.3, 1.8, 16, true)
	kit.sign("PATERNOSTER  -  STEP ON, STEP OFF", Vector3(60.0, FY + 3.2, 262.0 - 0.05), PI, 0.28, Color(0.95, 0.75, 0.3), "p_dark")
	# landing A on the west wall, its door (a fight comes out of it); landing B the same, higher; both step off the paternoster
	kit.deck(TX0, 65.0, 256.0, 262.0, LA, {"rails": "ns", "legs": FY, "thick": 0.4, "frame": "p_blue"})
	mach.pad(TX0, 65.0, 256.0, 262.0, LA, PI * 0.5)
	land_a = sec.door("shutter", Vector3(TX0, LA, 259.0), Vector3.RIGHT, {"label": "HOIST 1"})
	kit.deck(TX0, 65.0, 256.0, 262.0, LB, {"rails": "s", "legs": LA, "thick": 0.4, "frame": "p_blue"})
	mach.pad(TX0, 65.0, 256.0, 262.0, LB, PI * 0.5)
	land_b = sec.door("shutter", Vector3(TX0, LB, 259.0), Vector3.RIGHT, {"label": "HOIST 2"})
	hatch_t = sec.door("hatch", Vector3(60.0, TOP + 8.0, 259.0), Vector3.DOWN)
	# from B: the last ladder up to the top deck, and the doors out
	kit.ladder(Vector3(57.0, LB, 262.15), Vector3(0, 0, 1), TOP)
	kit.deck(TX0, TX1, 262.5, TZ1, TOP, {"rails": "", "thick": 0.4})
	kit.rail(Vector3(59.0, TOP, 262.55), Vector3(TX1 - 0.1, TOP, 262.55))
	top_door = sec.door("shutter", Vector3(64.0, TOP, TZ1), Vector3.BACK * -1.0, {"w": 5.6, "h": 5.4, "exit": true})
	kit.sign("EXPORT APRON", Vector3(64.0, TOP + 6.6, TZ1 - 0.32), PI, 0.7, Color(1.0, 0.6, 0.2), "p_dark", true)
	# light: a cold shaft of light from the top, warm landings
	kit.lamp("bay", Vector3(64.0, TOP + 6.0, 260.0), "white", {"hang": TOP + 8.0, "energy": 1.2, "reach": 30.0, "shaft": 22.0, "r0": 0.6, "r1": 5.0})
	kit.light(Vector3(58.0, LA + 3.0, 259.0), "warm", 1.1, 10.0)
	kit.light(Vector3(58.0, LB + 3.0, 259.0), "warm", 1.1, 10.0)
	kit.light(Vector3(68.5, FY + 4.0, 260.0), "amber", 1.0, 10.0)
	kit.light(Vector3(68.5, LA + 2.0, 260.0), "amber", 1.0, 10.0)
	kit.light(Vector3(64.0, TOP + 3.0, 266.0), "cool", 1.0, 10.0)


## One car of the paternoster: an open steel platform with a hand rail at its back, going round the loop.
func _paternoster_car(rest: Vector3, pts: Array[Vector3], start: float) -> void:
	var n := Node3D.new()
	n.position = rest
	node.add_child(n)
	var pb := kit.builder()
	kit.obbox("p_yellow", Transform3D(Basis.IDENTITY, Vector3(0, -0.1, 0)), Vector3(1.2, 0.1, 1.4), 0.04, pb)
	kit.obbox("tread", Transform3D(Basis.IDENTITY, Vector3(0, 0.004, 0)), Vector3(1.12, 0.005, 1.32), 0.0, pb)
	kit.obbox("hazard", Transform3D(Basis.IDENTITY, Vector3(-1.2, -0.1, 0)), Vector3(0.02, 0.08, 1.4), 0.0, pb)
	kit.bar("p_yellow", Vector3(1.15, 0.0, -1.35), Vector3(1.15, 1.0, -1.35), 0.05, -1.0, Vector3.FORWARD, pb)
	kit.bar("p_yellow", Vector3(1.15, 0.0, 1.35), Vector3(1.15, 1.0, 1.35), 0.05, -1.0, Vector3.FORWARD, pb)
	kit.bar("p_yellow", Vector3(1.15, 1.0, -1.35), Vector3(1.15, 1.0, 1.35), 0.05, -1.0, Vector3.UP, pb)
	pb.commit(n)
	var s := kit.solid(rest.x - 1.2, rest.x + 1.2, rest.y - 0.2, rest.y, rest.z - 1.4, rest.z + 1.4, "paternoster")
	mach.mover(s, n, FwMachines.loop(pts, 1.7, start))


func stages(bo: Blockout) -> void:
	bo.stage({"id": "containment", "name": "CONTAINMENT", "spawn": {"x": 64.0, "y": FY + 0.05, "z": Z0 + 1.5, "yaw": 0.0},
		"on_enter": func(_b: Blockout, o: Dictionary) -> void:
			lv.world.fall_reset_y = -80.0
			sec.clear()
			lock = null
			if o.get("retry", false):
				_reset_pod(),
		"objectives": [
			{"id": "take", "kind": "hold", "text": "Take BATCH 07 (hold at the pod)", "at": [POD.x, FY + 1.2, POD.z - 2.6], "radius": 2.0, "hold": 1.6,
				"on_done": func(_b: Blockout) -> void:
					taken = true
					lv.carrying = true
					_start_lockdown()},
			{"id": "lockdown", "kind": "custom", "text": "Containment sealed: fight your way out", "radius": 1.0,
				"on_start": func(_b: Blockout, o: Dictionary) -> void:
					if o.get("retry", false) or lock == null:
						sec.clear()
						taken = true
						lv.carrying = true
						_start_lockdown(),
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return lock != null and lock.done,
				"on_done": func(_b: Blockout) -> void: exit_door.hold = 1e9},
			{"id": "out", "kind": "reach", "text": "Up the hoist tower", "at": [64.0, FY, Z1 + 3.0], "radius": 2.8,
				"on_start": func(_b: Blockout, _o: Dictionary) -> void: exit_door.hold = 1e9},
		]})
	bo.stage({"id": "hoist", "name": "THE HOIST TOWER", "spawn": {"x": 62.0, "y": FY + 0.05, "z": 254.0, "yaw": 0.0},
		"on_enter": func(_b: Blockout, _o: Dictionary) -> void:
			lv.world.fall_reset_y = FY - 6.0
			lv.carrying = true
			exit_door.hold = 1e9
			sec.clear()
			lock_a = null
			lock_b = null,
		"objectives": [
			{"id": "ride", "kind": "reach", "text": "Ride the paternoster up", "at": [60.0, LA, 259.0], "radius": 2.6,
				"on_done": func(_b: Blockout) -> void:
					lock_a = sec.lockdown([[[land_a, ["robot", "robot", "worker_punch"]]], [[land_a, ["guard", "robot"]]]], 1)
					sec.start(lock_a)},
			{"id": "fight_a", "kind": "custom", "text": "Clear the landing", "radius": 1.0,
				"on_start": func(_b: Blockout, o: Dictionary) -> void:
					if o.get("retry", false) or lock_a == null:
						lock_a = sec.lockdown([[[land_a, ["robot", "robot", "worker_punch"]]], [[land_a, ["guard", "robot"]]]], 1)
						sec.start(lock_a),
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return lock_a != null and lock_a.done},
			{"id": "weight", "kind": "reach", "text": "Back on the paternoster, up to the next landing", "at": [60.0, LB, 259.0], "radius": 2.6,
				"on_done": func(_b: Blockout) -> void:
					lock_b = sec.lockdown([[[land_b, ["robot", "guard"]], [hatch_t, ["drone", "drone"]]], [[land_b, ["mech"]]]], 1)
					sec.start(lock_b)},
			{"id": "fight_b", "kind": "custom", "text": "Clear the landing", "radius": 1.0,
				"on_start": func(_b: Blockout, o: Dictionary) -> void:
					if o.get("retry", false) or lock_b == null:
						lock_b = sec.lockdown([[[land_b, ["robot", "guard"]], [hatch_t, ["drone", "drone"]]], [[land_b, ["mech"]]]], 1)
						sec.start(lock_b),
				"done": func(_b: Blockout, _P: Player, _C: Combat) -> bool: return lock_b != null and lock_b.done,
				"on_done": func(_b: Blockout) -> void: top_door.hold = 1e9},
			{"id": "top", "kind": "reach", "text": "Up and out", "at": [64.0, TOP, TZ1 + 2.0], "radius": 3.0,
				"on_start": func(_b: Blockout, _o: Dictionary) -> void: top_door.hold = 1e9},
		]})


func _reset_pod() -> void:
	taken = false
	lv.carrying = false
	_open_f = 0.0


func tick(dt: float, _P: Player) -> void:
	# the pod opens, the cartridge lifts out and goes dark in its cradle (it is on you now)
	_open_f = move_toward(_open_f, 1.0 if taken else 0.0, dt * 0.8)
	if _pod_glass != null:
		_pod_glass.position.y = FY + 3.8 + _open_f * 3.2
	if _cart != null:
		_cart.visible = _open_f < 0.98
		_cart.position.y = FY + 3.4 + _open_f * 1.2
		_cart.rotation.y += dt * (0.6 + _open_f * 4.0)
	for i in _clamps.size():
		var a := TAU * float(i) / 4.0 + PI * 0.25
		_clamps[i].position = Vector3(POD.x + cos(a) * (1.9 + _open_f * 0.8), FY + 3.8, POD.z + sin(a) * (1.9 + _open_f * 0.8))
	if _pod_light != null:
		_pod_light.light_energy = (1.6 - _open_f * 1.2) * FwKit.LIGHT_GAIN
	var alarm := taken and lock != null and not lock.done
	for l in _red:
		l.light_energy = (1.0 + 0.8 * sin(Game.time * 5.0)) * FwKit.LIGHT_GAIN if alarm else 0.0
	for l in _vault_lights:
		l.light_energy = (0.45 if alarm else 1.1) * FwKit.LIGHT_GAIN


func outside_at(cam: Vector3) -> float:
	if cam.x > X0 and cam.x < X1 and cam.z > Z0 and cam.z < TZ1 and cam.y < TOP + 8.0:
		return 0.0
	return -1.0
