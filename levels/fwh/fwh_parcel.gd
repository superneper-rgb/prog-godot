extends FwhSection
## FOINT WAREHOUSE (slice), THE PARCEL LINE: a jumping course on conveyor belts round the sorter, a turning drum of pods in the middle of a deep hall. In from Dispatch at the south-west corner, round
## all four sides and back along the inside: three stopped belts (how far a jump goes), three that carry you, belts at different heights (double jumps), two fast ones with parcels riding ahead of you, then a run that mixes
## them. A missed jump costs a second: back on the last landing. Nothing here is fought and nothing is waited for. Ends at Sorting's door, which stays shut: the end of the slice.

## Everything small that stands here, one line each (FwhProps): delete or change a line and restart.
const PROPS: Array = [
	["crate_teal", 34.4, -3.4, -12.2, 72.811, 1.0],
	["crate_red", 42.0, -3.4, -11.8, 78.541, 1.0],
	["crate_cream", 49.6, -3.4, -12.2, 84.27, 1.0],
	["crate_teal", 57.2, -3.4, -11.8, 90.0, 1.0],
	["crate_red", 64.8, -3.4, -12.2, 95.73, 1.0],
	["crate_cream", 72.4, -3.4, -11.8, 101.459, 1.0],
	["crate_cream", 36.65, -3.4, -4.7, 72.811, 1.0],
	["crate_teal", 44.25, -3.4, -4.3, 78.541, 1.0],
	["crate_red", 51.85, -3.4, -4.7, 84.27, 1.0],
	["crate_cream", 59.45, -3.4, -4.3, 90.0, 1.0],
	["crate_teal", 67.05, -3.4, -4.7, 95.73, 1.0],
	["crate_red", 74.65, -3.4, -4.3, 101.459, 1.0],
	["crate_teal", 33.9, -3.4, 2.8, 72.811, 1.0],
	["crate_red", 41.5, -3.4, 3.2, 78.541, 1.0],
	["crate_cream", 49.1, -3.4, 2.8, 84.27, 1.0],
	["crate_teal", 56.7, -3.4, 3.2, 90.0, 1.0],
	["crate_red", 64.3, -3.4, 2.8, 95.73, 1.0],
	["crate_cream", 71.9, -3.4, 3.2, 101.459, 1.0],
	["crate_teal", 36.15, -3.4, 10.3, 72.811, 1.0],
	["crate_red", 43.75, -3.4, 10.7, 78.541, 1.0],
	["crate_cream", 51.35, -3.4, 10.3, 84.27, 1.0],
	["crate_teal", 58.95, -3.4, 10.7, 90.0, 1.0],
	["crate_red", 66.55, -3.4, 10.3, 95.73, 1.0],
	["crate_cream", 74.15, -3.4, 10.7, 101.459, 1.0],
	["crate_teal", 33.4, -3.4, 17.8, 72.811, 1.0],
	["crate_red", 41.0, -3.4, 18.2, 78.541, 1.0],
	["crate_cream", 48.6, -3.4, 17.8, 84.27, 1.0],
	["crate_teal", 56.2, -3.4, 18.2, 90.0, 1.0],
	["crate_red", 63.8, -3.4, 17.8, 95.73, 1.0],
	["crate_cream", 71.4, -3.4, 18.2, 101.459, 1.0],
	["crate_teal", 35.65, -3.4, 25.3, 72.811, 1.0],
	["crate_red", 43.25, -3.4, 25.7, 78.541, 1.0],
	["crate_cream", 50.85, -3.4, 25.3, 84.27, 1.0],
	["crate_teal", 58.45, -3.4, 25.7, 90.0, 1.0],
	["crate_red", 66.05, -3.4, 25.3, 95.73, 1.0],
	["crate_cream", 73.65, -3.4, 25.7, 101.459, 1.0],
	["crate_red", 29.4, 12.0, -14.4, 5.73, 1.3],
	["crate_cream", 31.2, 12.0, -14.6, -8.594, 1.3],
	["crate_teal", 76.4, 12.0, -14.2, 17.189, 1.3],
	["crate_cream", 76.6, 17.4, 28.4, 0.0, 1.3],
	["poster_belt", 35.0, 12.0, 23.6, -90.0, 0.0],
	["poster_against", 67.0, 17.4, 28.2, 90.0, 0.0],
]
const X0 := 28.0
const X1 := 78.0
const Z0 := -16.0
const Z1 := 30.0
const PIT := -4.0
const CEIL := 30.0
const DRUM := Vector3(53.0, 0.0, 7.0)
const DRUM_R := 7.0

var drum: Node3D
var _pads := {}                # landing -> its pad
var d_sorting: FwhDoors.Door


func _init(p_lv: FwhLevel) -> void:
	super(p_lv, "Parcel")


func build() -> void:
	lay.zone = "parcel"
	var t := 0.8
	# ---- the hall: four walls, the pit, the ceiling
	lay.box("wall2", X0 - t, X0, PIT, CEIL, Z0, 23.0)
	lay.box("wall2", X0 - t, X0, PIT, 12.0, 23.0, 29.0)
	lay.box("wall2", X0 - t, X0, 18.0, CEIL, 23.0, 29.0)
	lay.box("wall2", X0 - t, X0, PIT, CEIL, 29.0, Z1)
	lay.box("wall2", X0 - t, X1 + t, PIT, CEIL, Z0 - t, Z0)
	lay.box("wall2", X0 - t, X1 + t, PIT, CEIL, Z1, Z1 + t)
	lay.box("wall2", X1, X1 + t, PIT, CEIL, Z0, 15.0)
	lay.box("wall2", X1, X1 + t, PIT, 8.5, 15.0, 21.0)
	lay.box("wall2", X1, X1 + t, 14.5, CEIL, 15.0, 21.0)
	lay.box("wall2", X1, X1 + t, PIT, CEIL, 21.0, Z1)
	lay.box("ceiling", X0 - t, X1 + t, CEIL, CEIL + 1.0, Z0 - t, Z1 + t)
	lay.slab("trench", X0, X1, Z0, Z1, PIT, 1.0, {"id": "pit"})
	lv.kills.append([X0 - 0.5, X1 + 0.5, Z0, Z1, 3.0])
	# ---- L0: in from Dispatch
	_landing("L0", X0, 36.0, 22.0, Z1, 12.0, PI, "w", {"x": 32.0, "y": 12.05, "z": 26.0, "yaw": PI})
	# ---- 1: three stopped belts, 2.2 m gaps, heading north up the west side
	lv.belt(Vector3(32.0, 12.0, 19.8), Vector3(32.0, 12.0, 13.8), 3.4, 0.0, {"id": "s1"})
	lv.belt(Vector3(32.0, 12.0, 11.6), Vector3(32.0, 12.0, 5.6), 3.4, 0.0, {"id": "s1"})
	lv.belt(Vector3(32.0, 12.0, 3.4), Vector3(32.0, 12.0, -2.6), 3.4, 0.0, {"id": "s1"})
	_landing("L1", X0, 37.0, Z0, -4.8, 12.0, PI * 0.5, "", {"x": 32.0, "y": 12.05, "z": -8.0, "yaw": PI * 0.5})
	# ---- 2: the same jumps, the belts carrying you, along the north side
	lv.belt(Vector3(39.4, 12.0, -10.0), Vector3(45.4, 12.0, -10.0), 3.4, 1.8, {"id": "s2"})
	lv.belt(Vector3(47.8, 12.6, -10.0), Vector3(53.8, 12.6, -10.0), 3.4, 1.8, {"id": "s2"})
	lv.belt(Vector3(56.2, 12.0, -10.0), Vector3(62.2, 12.0, -10.0), 3.4, 1.8, {"id": "s2"})
	_landing("L2", 64.6, X1, Z0, -5.0, 12.0, 0.0, "", {"x": 72.0, "y": 12.05, "z": -9.0, "yaw": 0.0})
	# an optional shelf off the second belt, toward the drum: a stray parcel and a box of rounds
	lay.slab("landing", 48.5, 52.5, -3.8, -1.2, 14.0, 0.5, {"id": "pocket"})
	# ---- 3: up the east side, double jumps
	lv.belt(Vector3(72.0, 14.4, -2.4), Vector3(72.0, 14.4, 3.0), 3.4, 1.6, {"id": "s3"})
	lv.belt(Vector3(72.0, 16.6, 6.0), Vector3(72.0, 16.6, 12.0), 3.4, 1.6, {"id": "s3"})
	_landing("L3", 66.0, X1, 15.4, Z1, 17.4, -PI * 0.5, "", {"x": 70.0, "y": 17.45, "z": 24.0, "yaw": -PI * 0.5})
	# ---- 4: two fast belts carrying you along the south side, parcels riding them ahead of you (they ran against him: it broke the pace and made the jumps too easy. User, 2026-11-24)
	lv.belt(Vector3(63.4, 17.4, 24.5), Vector3(56.0, 17.4, 24.5), 3.6, 2.8, {"id": "s4"})
	lv.belt(Vector3(53.0, 17.4, 24.5), Vector3(45.6, 17.4, 24.5), 3.6, 3.2, {"id": "s4"})
	_landing("L4", 37.6, 43.2, 15.6, 28.0, 16.8, PI * 0.5, "", {"x": 40.4, "y": 16.85, "z": 18.5, "yaw": PI * 0.5})
	# ---- 5: the run: a fast belt, a double jump off it onto one crossing, one that carries you on, the last landing
	lv.belt(Vector3(45.6, 15.2, 18.5), Vector3(52.6, 15.2, 18.5), 3.4, 3.6, {"id": "s5"})
	lv.belt(Vector3(59.4, 13.2, 14.0), Vector3(59.4, 13.2, 23.4), 4.2, 2.2, {"id": "s5"})
	lv.belt(Vector3(63.8, 11.0, 18.0), Vector3(68.0, 11.0, 18.0), 3.4, 2.4, {"id": "s5"})
	_landing("L5", 70.6, X1, 13.0, 23.0, 8.5, PI * 0.5, "", {"x": 73.0, "y": 8.55, "z": 18.0, "yaw": PI * 0.5})
	# Sorting's door
	if not lv.next:
		lay.box("machine", X1, X1 + 0.8, 8.5, 14.5, 15.0, 21.0, {"id": "sorting_door"})
	# ---- the drum
	lv.world.add({"kind": "disc", "cx": DRUM.x, "cz": DRUM.z, "r": DRUM_R, "bottom": PIT, "top": 24.0, "tag": "drum"})
	drum = lv.art.model("drum", node)
	drum.position = Vector3(DRUM.x, 0.0, DRUM.z)
	# Sorting's door: the same as the one into here
	d_sorting = doors.door("sorting", Vector3(X1, 8.5, 18.0), Vector3.LEFT, node, {"w": 6.0, "h": 6.0, "exit": true, "auto": lv.next, "near": 11.0})
	lv.lamp(Vector3(X1 - 2.0, 12.0, 18.0), Color(0.45, 0.84, 1.0), 2.0, 11.0, node)
	_parcels()
	# lamps for whoever crosses
	var rose := Color(0.88, 0.90, 1.0)
	for p: Array in [[32.0, 17.5, 26.0], [32.0, 17.0, 13.0], [32.0, 17.0, 2.0], [33.0, 17.0, -10.0], [44.0, 17.5, -10.0], [55.0, 17.5, -10.0], [71.0, 17.0, -10.0], [72.0, 19.5, 0.0], [72.0, 21.0, 10.0], [72.0, 22.0, 23.0],
			[59.0, 22.0, 24.5], [49.0, 22.0, 24.5], [40.4, 21.6, 21.0], [50.0, 19.0, 18.5], [60.0, 18.0, 18.0], [67.0, 15.0, 18.0], [74.0, 13.5, 18.0]]:
		lv.lamp(Vector3(float(p[0]), float(p[1]), float(p[2])), rose, 2.2, 12.0, node)
	for k in 6:
		var a := TAU * float(k) / 6.0
		lv.lamp(Vector3(DRUM.x + 9.5 * cos(a), 2.0 + 9.0 * float(k % 2), DRUM.z + 9.5 * sin(a)), Color(0.52, 0.40, 0.98), 3.0, 14.0, node)
	FwhProps.build(lv, node, "parcel", PROPS)
	lv.plate(Vector3(35.0 - 0.07, 12.0 + 0.46, 23.6), Vector2(-1, 0), "jump")
	lv.plate(Vector3(67.0 + 0.07, 17.4 + 0.46, 28.2), Vector2(1, 0), "sprint")


## What rides the belts: parcels on the two fast ones, dropped from the tubes over their near ends and carried along ahead of you.
func _parcels() -> void:
	for b: Array in [[61.6, 2.8, 0.0], [51.2, 3.2, 0.4]]:
		var x0: float = b[0]
		var speed: float = b[1]
		for k in 2:
			var start := float(b[2]) + float(k) * 0.5
			var period := 5.4
			var m: FwhMachines.Mover = null
			var at := Vector3(x0, 17.4, 24.5)
			m = lv.parcel(["parcel_a", "parcel_c"][k], Vector3(1.2, 0.92, 1.3), at, node, func(t: float) -> Vector3:
				var u := fposmod(t / period + start, 1.0) * period
				if u < 0.5:
					return Vector3(0.0, 5.0 - 20.0 * u * u, 0.0)          # out of the tube, down onto the belt
				var d := (u - 0.5) * speed
				if d < 5.3:
					return Vector3(-d, 0.0, 0.0)
				var f := (d - 5.3) / speed                                   # and off the far end
				return Vector3(-5.3 - f * speed * 0.8, -9.0 * f * f, 0.0) if f < 1.2 else Vector3(-5.3, -60.0, 0.0))
			m.solid.set_off(true)
			_drops.append({"m": m, "start": start, "period": period, "speed": speed, "down": false})


var _drops: Array[Dictionary] = []


## A landing x0..x1 / z0..z1 at y: a slab, its safe pad and where it puts him back.
func _landing(id: String, x0: float, x1: float, z0: float, z1: float, y: float, yaw: float, _rails: String, spawn: Dictionary) -> void:
	lay.slab("landing", x0, x1, z0, z1, y, 0.8, {"id": id})
	_pads[id] = mach.pad(x0, x1, z0, z1, y, yaw, spawn)


func stages(bo: Blockout) -> void:
	bo.stage({"id": "parcel", "name": "PARCEL LINE", "spawn": {"x": 31.0, "y": 12.05, "z": 26.0, "yaw": PI * 0.5},
		"on_enter": func(_b: Blockout, o: Dictionary) -> void:
			lv.section("Roof").call(&"ensure_open")
			if o.get("retry", false) or lv.bo.state.time < 1.0:
				doors.clear()
			lv.alarm = false
			(lv.section("Dispatch").get(&"d_exit") as FwhDoors.Door).opened = true
			lv.snd.say("h_line")
			lv.snd.say("p_who")
			lv.snd.say("h_share"),
		"objectives": [
			{"id": "stopped", "kind": "custom", "done": landed(_pads["L1"]), "text": "Cross the Parcel Line", "at": [33.0, 12.0, -9.0], "radius": 4.5, "guide": false},
			{"id": "moving", "kind": "custom", "done": landed(_pads["L2"]), "text": "Cross the Parcel Line", "at": [71.0, 12.0, -10.0], "radius": 5.5, "guide": false, "spawn": {"x": 32.0, "y": 12.05, "z": -8.0, "yaw": PI * 0.5}},
			{"id": "heights", "kind": "custom", "done": landed(_pads["L3"]), "text": "Cross the Parcel Line", "at": [71.5, 17.4, 23.0], "radius": 6.0, "guide": false, "spawn": {"x": 72.0, "y": 12.05, "z": -9.0, "yaw": 0.0}},
			{"id": "against", "kind": "custom", "done": landed(_pads["L4"]), "text": "Cross the Parcel Line", "at": [40.4, 16.8, 21.0], "radius": 4.5, "guide": false, "spawn": {"x": 70.0, "y": 17.45, "z": 24.0, "yaw": -PI * 0.5}},
			{"id": "run", "kind": "custom", "done": landed(_pads["L5"]), "text": "Cross the Parcel Line", "at": [74.0, 8.5, 18.0], "radius": 3.6, "guide": false, "spawn": {"x": 40.4, "y": 16.85, "z": 18.5, "yaw": PI * 0.5}},
		]})


func tick(dt: float, P: Player) -> void:
	if lv.zone != "parcel":
		return
	drum.rotation.y += dt * 0.3
	for d in _drops:
		var u := fposmod(mach.t / float(d.period) + float(d.start), 1.0) * float(d.period)
		var m: FwhMachines.Mover = d.m
		var riding := u >= 0.5 and (u - 0.5) * float(d.speed) < 5.7
		# it is solid while it rides; it never comes down on his head (then it stays a picture for that trip)
		if riding and not bool(d.down):
			d.down = true
			lv.snd.drop(Vector3(m.solid.cx, 17.4, m.solid.cz))
			var under := P != null and absf(P.x - m.solid.cx) < 1.1 and absf(P.z - m.solid.cz) < 1.1 and P.y < 18.4 and P.y > 17.0
			m.solid.set_off(under)
		elif not riding and bool(d.down):
			d.down = false
			m.solid.set_off(true)


func outside_at(cam: Vector3) -> float:
	if cam.x > X0 - 2.0 and cam.x < X1 + 1.0 and cam.z > Z0 - 1.0 and cam.z < Z1 + 1.0:
		return 0.0
	return -1.0
