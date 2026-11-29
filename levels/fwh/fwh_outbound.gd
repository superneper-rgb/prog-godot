extends FwhSection
## FOINT WAREHOUSE, OUTBOUND: the way up. A shaft round the parcel lift, everything he has learned, one after another: jumps, double jumps, two belts, pistons, a long leap. The Slag Compactor fills the shaft
## from wall to wall and comes up under him the whole way, faster the further he gets ahead. What it catches goes back to the last landing, and it starts again a few metres below.

const X0 := -34.0
const X1 := 2.0
const Z0 := 100.0
const Z1 := 136.0
const F := -22.0
const BASE := -44.0
const CEIL := 16.0
const LX0 := -20.0             # the parcel lift, up the middle
const LX1 := -12.0
const LZ0 := 114.0
const LZ1 := 122.0
## Everything small that stands here, one line each (FwhProps): delete or change a line and restart.
const PROPS: Array = [
	["crate_teal", -27.0, -22.0, 134.8, 8.0, 1.4],
	["bale_a", -17.0, -22.0, 134.8, 0.0, 0.0],
	["barrel_navy", -27.4, -22.0, 133.4, 0.0, 0.0],
	["crate_cream", -32.8, -10.2, 104.2, 0.0, 1.2],
	["barrel_teal", -33.0, -5.4, 130.2, 0.0, 0.0],
	["crate_teal", -32.8, 0.0, 102.0, 12.0, 1.4],
]
## The climb: [id, x0, x1, z0, z1, top, landing pad?]
const STEPS: Array = [
	["1", -12.8, -8.4, 127.6, 133.0, -20.9, false],
	["2", -5.6, -1.0, 127.0, 132.6, -19.8, false],
	["4", -4.0, 2.0, 100.8, 107.6, -17.4, true],
	["5", -11.4, -7.0, 101.4, 106.8, -15.2, false],
	["6", -18.8, -14.2, 101.6, 107.2, -14.0, false],
	["7", -26.4, -21.8, 101.6, 107.2, -11.8, false],
	["8", -34.0, -29.0, 102.6, 112.4, -10.2, true],
	["10", -33.4, -28.6, 121.8, 126.0, -6.6, false],
	["11", -34.0, -27.0, 129.0, 135.0, -5.4, true],
	["12", -21.8, -16.6, 128.6, 134.2, -4.8, false],
	["13", -13.2, -9.0, 128.4, 133.4, -2.8, false],
	["14", -5.6, -0.8, 126.2, 131.0, -1.8, true],
	["16", -4.2, 2.0, 100.8, 107.0, 0.0, true],
	["17", -13.4, -7.8, 101.4, 105.8, 0.0, false],
	["18", -25.4, -17.4, 101.4, 105.8, 0.0, false],
]

var d_yard: FwhDoors.Door
var comp: Node3D
var comp_y := BASE
var comp_on := false
var speed := 0.0
var caught := 0
var _glow: OmniLight3D
var _l0: FwhMachines.Pad
var _rumble := 0.0
var _said := false


func _init(p_lv: FwhLevel) -> void:
	super(p_lv, "Outbound")


func build() -> void:
	lay.zone = "outbound"
	lay.hall(X0, X1, Z0, Z1, BASE, CEIL, {"s": [[-25.0, -19.0, F, F + 6.0]], "w": [[115.0, 121.0, 0.0, 6.0]]}, {"look": "shaft", "floor": F, "base2": 0.0})
	lay.guard(X0 - 0.8, X1 + 0.8, BASE - 1.0, BASE, Z0 - 0.8, Z1 + 0.8, "floor")
	# ---- the parcel lift
	lay.box("lift", LX0, LX1, BASE, CEIL, LZ0, LZ1, {"id": "lift"})
	# ---- the climb
	landing("L0", -28.0, -15.4, 127.6, Z1 + 0.8, F, "new", {"base": BASE, "hang": true})
	_l0 = mach.pad(-28.0, -15.4, 127.6, Z1, F, 0.0, {"x": -22.0, "y": F + 0.05, "z": 132.6, "yaw": PI * 0.5})
	for s: Array in STEPS:
		landing("O" + String(s[0]), float(s[1]), float(s[2]), float(s[3]), float(s[4]), float(s[5]), "nsew", {"base": BASE, "hang": true})
		if bool(s[6]):
			var cx := (float(s[1]) + float(s[2])) * 0.5
			var cz := (float(s[3]) + float(s[4])) * 0.5
			var yaw: float = {"4": -PI * 0.5, "8": 0.0, "11": PI * 0.5, "14": PI, "16": -PI * 0.5}.get(String(s[0]), 0.0)
			mach.pad(float(s[1]), float(s[2]), float(s[3]), float(s[4]), float(s[5]), yaw, {"x": cx, "y": float(s[5]) + 0.05, "z": cz, "yaw": yaw})
	lv.belt(Vector3(-1.0, -18.9, 125.2), Vector3(-1.0, -18.9, 111.6), 4.4, 3.4, {"id": "out_a"})
	lv.belt(Vector3(-3.2, -1.2, 123.6), Vector3(-3.2, -1.2, 110.0), 4.4, 3.8, {"id": "out_b"})
	# pistons at the west wall: never far from where he needs them
	for q: Array in [[-31.0, 117.2, -8.6, 0.0]]:
		var n := lv.art.model("piston", node)
		n.position = Vector3(float(q[0]), float(q[2]), float(q[1]))
		var so := lv.world.add({"kind": "box", "cx": float(q[0]), "cz": float(q[1]), "hx": 1.4, "hz": 1.4, "bottom": float(q[2]) - 0.6, "top": float(q[2]), "tag": "piston"})
		mach.mover(so, n, func(tt: float) -> Vector3: return Vector3(0.0, 0.5 * sin(TAU * tt / 2.2), 0.0))
		lay.pieces.append({"zone": "outbound", "style": "piston", "kind": "piston", "at": [float(q[0]), float(q[2]), float(q[1])], "o": {}})
	landing("top", X0, -29.0, 100.8, 122.4, 0.0, "se", {"base": BASE, "hang": true})
	mach.pad(X0, -29.0, 100.8, 122.4, 0.0, 0.0, {"x": -31.4, "y": 0.05, "z": 110.0, "yaw": 0.0})
	lay.rail(Vector3(-29.1, 0.0, 107.0), Vector3(-29.1, 0.0, 122.3))
	lay.rail(Vector3(-33.9, 0.0, 122.3), Vector3(-29.1, 0.0, 122.3))
	d_yard = way_on("yard", Vector3(X0, 0.0, 118.0), Vector3.RIGHT, "to_yard", {"near": 12.0, "auto": true})
	lay.passage(-42.0, X0 - 0.8, 115.0, 121.0, 0.0, 6.0, "x", {"id": "to_yard"})
	# ---- the Compactor
	comp = lv.art.model("compactor", node)
	comp.position = Vector3((X0 + X1) * 0.5, comp_y, (Z0 + Z1) * 0.5)
	_glow = lv.lamp(Vector3(0.0, 3.2, 0.0), Color(1.0, 0.16, 0.08), 0.0, 26.0, comp)
	# ---- lamps
	var cold := Color(0.8, 0.95, 1.0)
	for p: Array in [[-22.0, -17.0, 132.0], [-8.0, -15.0, 130.0], [-1.0, -14.0, 120.0], [-1.0, -12.0, 104.0], [-14.0, -9.0, 104.0], [-25.0, -6.0, 104.0], [-31.0, -4.0, 110.0], [-31.0, -2.0, 120.0], [-30.0, 0.0, 132.0], [-18.0, 1.0, 131.0], [-8.0, 2.0, 130.0], [-3.0, 4.0, 118.0],
			[-2.0, 5.0, 104.0], [-14.0, 5.0, 103.6], [-24.0, 5.0, 103.6], [-31.4, 5.0, 110.0], [-38.0, 4.6, 118.0]]:
		lv.lamp(Vector3(float(p[0]), float(p[1]), float(p[2])), cold, 2.4, 13.0, node)
	for b: Array in [[X0 + 0.6, -14.0, 124.0], [X1 - 0.6, -10.0, 112.0], [-16.0, -4.0, Z0 + 0.6], [X1 - 0.6, 4.0, 126.0], [-20.0, 6.0, Z1 - 0.6], [X0 + 0.6, 7.6, 108.0]]:
		beacon(Vector3(float(b[0]), float(b[1]), float(b[2])))
		lay.mark("beacon", Vector3(float(b[0]), float(b[1]), float(b[2])))
	FwhProps.build(lv, node, "outbound", PROPS)


func reset() -> void:
	doors.clear()
	comp_on = false
	comp_y = -34.0
	speed = 0.0
	lv.alarm = true
	_said = false


func tick(dt: float, P: Player) -> void:
	alarm_tick("outbound", dt)
	comp.position.y = comp_y
	_glow.light_energy = (5.0 + 1.6 * sin(Game.time * 9.0)) if comp_on else 0.0
	if P == null or P.dead or lv.bo.cur().get("id", "") != "outbound":
		return
	if P.y < comp_y + 0.3 and P.x > X0 and P.x < X1 and P.z > Z0 and P.z < Z1:
		_crush(P)
		return
	if not comp_on:
		if P.y > F + 0.6 or (P.z < 130.0 and P.y > F - 2.0):
			comp_on = true
			lv.snd.say("h_comp")
			lv.snd.press(Vector3(P.x, comp_y, P.z))
		return
	# it gains on him when he is far ahead and never quite lets up when he is not
	var ahead := P.y - comp_y
	var want := clampf((ahead - 4.5) * 0.36, 0.55, 3.2)
	speed = move_toward(speed, want, dt * 1.6)
	if comp_y < -3.4:
		comp_y = minf(-3.4, comp_y + speed * dt)
	_rumble -= dt
	if _rumble <= 0.0:
		_rumble = 0.55
		lv.snd.press(Vector3((X0 + X1) * 0.5, comp_y, (Z0 + Z1) * 0.5))
	Game.fx.shake = maxf(Game.fx.shake, 0.05 + 0.1 * clampf(1.0 - (ahead - 3.0) / 8.0, 0.0, 1.0))


## Caught (or fallen into it): back on the last landing, and it drops back a few metres.
func _crush(P: Player) -> void:
	caught += 1
	var y := F
	if mach.last_pad != null and mach.last_pad.z0 >= Z0 - 1.0 and mach.last_pad.x0 < X1 and mach.last_pad.z1 < Z1 + 1.0:
		y = mach.last_pad.y
	else:
		mach.last_pad = _l0
		lv.world.spawn.merge(_l0.spawn, true)
	comp_y = minf(comp_y, y - 8.0) if comp_on else comp_y
	speed = 0.4
	lv.fall_back(P)
	Game.fx.shake = maxf(Game.fx.shake, 0.5)


func stages(bo: Blockout) -> void:
	bo.stage({"id": "outbound", "name": "OUTBOUND", "spawn": {"x": -22.0, "y": F + 0.05, "z": 133.0, "yaw": PI},
		"on_enter": func(_b: Blockout, _o: Dictionary) -> void:
			lv.section("Roof").call(&"ensure_open")
			lv.section("Freight").call(&"down")
			reset()
			(lv.section("Vault").get(&"d_exit") as FwhDoors.Door).opened = true
			lv.snd.say("h_outb"),
		"objectives": [
			{"id": "climb", "kind": "custom", "text": "Climb out, ahead of the Compactor", "at": [-31.4, 0.0, 110.0], "radius": 4.0, "guide": false,
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return P.grounded and P.y > -0.5 and P.x < -29.0 and P.z > 100.0},
			{"id": "out", "kind": "custom", "text": "Out to the Yard", "at": [X0, 0.0, 118.0], "radius": 3.0, "guide": false, "spawn": {"x": -31.4, "y": 0.05, "z": 108.0, "yaw": 0.0},
				"on_start": func(_b: Blockout, o: Dictionary) -> void:
					if o.get("retry", false):
						comp_y = -5.0,
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return P.x < -37.0 and P.z > 80.0},
		]})


func seen(z: String, cam: Vector3) -> void:
	var va: FwhDoors.Door = lv.section("Vault").get(&"d_exit")
	var on := z == "outbound" or (z == "vault" and va.open_f > 0.0 and cam.x < 0.0 and cam.z < 172.0) or z == "yard"      # (its doorway is seen right across the Yard)
	lv.art.show_zone("outbound", on)
	node.visible = on


func outside_at(cam: Vector3) -> float:
	return 0.0 if cam.x > -42.0 and cam.x < X1 + 1.0 and cam.z > Z0 - 1.0 and cam.z < 141.0 else -1.0
