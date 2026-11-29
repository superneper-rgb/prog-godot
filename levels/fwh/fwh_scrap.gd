extends FwhSection
## FOINT WAREHOUSE, THE SCRAP CRANES: where FOINT's mistakes go. No floor, only cranes over a shredder: two containers swinging on their hooks, a belt that carries him, a turning magnet, a zigzag over wrecks
## held up by claws, the way to Reclamation. Every move so far, faster; nothing is waited for and no fight. A missed jump costs a second: back on the last landing.

const X0 := 96.0
const X1 := 182.0
const Z0 := 137.0
const Z1 := 190.0
const PIT := -40.0
const CEIL := 12.0
const TOP := -10.0             # where he comes in
const LOW := -18.0             # where he leaves
## Everything small that stands here, one line each (FwhProps): delete or change a line and restart.
const PROPS: Array = [
	["bale_a", 144.8, -10.0, 137.9, 0.0, 0.0],
	["bale_b", 144.8, -10.0, 139.4, 90.0, 0.0],
	["bale_a", 144.9, -8.8, 138.6, 12.0, 0.0],
	["barrel_teal", 155.8, -10.0, 138.0, 0.0, 0.0],
	["barrel_navy", 155.0, -10.0, 137.8, 0.0, 0.0],
	["barrel_olive", 155.7, -10.0, 139.0, 0.0, 0.0],
	["bale_b", 155.4, -12.0, 173.6, 0.0, 0.0],
	["bale_a", 153.8, -12.0, 173.8, 90.0, 0.0],
	["bale_a", 155.2, -10.8, 173.7, 20.0, 0.0],
	["barrel_teal", 144.2, -12.0, 167.8, 0.0, 0.0],
	["barrel_olive", 145.0, -12.0, 167.6, 0.0, 0.0],
	["crate_teal", 162.6, -9.4, 154.4, 12.0, 1.4],
	["bale_b", 97.2, -18.0, 165.2, 0.0, 0.0],
	["bale_a", 97.2, -18.0, 175.0, 90.0, 0.0],
	["barrel_navy", 98.5, -18.0, 175.2, 0.0, 0.0],
	["poster_against", 144.4, -12.0, 173.8, 90.0, 0.0],
]
const HOOKS: Array = [[148.5, -10.6, 0.0], [159.5, -11.2, PI]]          # z, height, phase of the two swinging loads
const MAGNET := Vector3(118.4, -13.4, 171.0)
const MAGNET_R := 4.6
const WRECKS: Array = [[110.4, -14.6, 167.2], [106.4, -15.6, 173.2], [102.6, -16.8, 167.6]]

var d_reclaim: FwhDoors.Door
var _pads := {}
var _grabs: Array[Node3D] = []
var _hooks: Array[Node3D] = []
var _sweep := false            # whoever rode down with him and was left aboard: gone once he is across the first load


func _init(p_lv: FwhLevel) -> void:
	super(p_lv, "Scrap")


func build() -> void:
	lay.zone = "scrap"
	lay.hall(X0, X1, Z0, Z1, PIT, CEIL, {"n": [[147.0, 153.0, TOP, TOP + 4.8]], "w": [[167.0, 173.0, LOW, LOW + 6.0]]}, {"look": "pit", "floor": TOP})
	lay.slab("trench", X0, X1, Z0, Z1, PIT, 1.0, {"id": "pit"})
	lv.kills.append([X0 - 0.5, X1 + 0.5, Z0, Z1, -27.0])
	# ---- in, and the two loads on their hooks
	_land("S0", 143.0, 157.0, Z0 - 0.8, 141.0, TOP, "sew", {"x": 150.0, "y": TOP + 0.05, "z": 138.4, "yaw": 0.0})
	for h: Array in HOOKS:
		var z: float = h[0]
		var y: float = h[1]
		var ph: float = h[2]
		var n := lv.art.model("hook_load", node)
		n.position = Vector3(150.0, y, z)
		_hooks.append(n)
		var s := lv.world.add({"kind": "box", "cx": 150.0, "cz": z, "hx": 2.3, "hz": 3.5, "bottom": y - 2.8, "top": y, "tag": "container"})
		mach.mover(s, n, func(tt: float) -> Vector3: return Vector3(1.5 * sin(TAU * tt / 4.6 + ph), 0.0, 0.0))
	# (off the way: a crane driver's deck, from the first load)
	_land("pocket", 158.4, 164.0, 149.0, 155.6, -9.4, "nsew", {}, false)
	# ---- the sorting deck, the belt off it
	_land("S1", 143.0, 157.0, 167.0, 175.0, -12.0, "nse", {"x": 150.0, "y": -11.95, "z": 169.0, "yaw": -PI * 0.5})
	lv.belt(Vector3(142.8, -12.4, 171.0), Vector3(128.4, -12.4, 171.0), 4.4, 3.4, {"id": "scrap"})
	# ---- the magnet, the wrecks
	var g := lv.art.model("magnet", node)
	g.position = MAGNET
	mach.turner(lv.world.add({"kind": "disc", "cx": MAGNET.x, "cz": MAGNET.z, "r": MAGNET_R, "bottom": MAGNET.y - 1.6, "top": MAGNET.y, "tag": "magnet"}), g, 0.5)
	for i in WRECKS.size():
		var w: Array = WRECKS[i]
		var n := lv.art.model("wreck", node)
		n.position = Vector3(float(w[0]), float(w[1]), float(w[2]))
		n.rotation.y = 0.5 * float(i)
		lv.world.add({"kind": "box", "cx": float(w[0]), "cz": float(w[2]), "hx": 1.6, "hz": 1.6, "bottom": float(w[1]) - 2.0, "top": float(w[1]), "tag": "wreck"})
	_land("S3", X0, 99.4, 163.6, 176.4, LOW, "nse", {"x": 97.6, "y": LOW + 0.05, "z": 170.0, "yaw": -PI * 0.5})
	d_reclaim = way_on("reclaim", Vector3(X0, LOW, 170.0), Vector3.RIGHT, "to_reclaim", {"near": 14.0, "auto": true})
	# ---- what works for its own sake: two claws carrying wrecks to the shredder
	for k in 2:
		var c := lv.art.model("claw", node)
		_grabs.append(c)
	# ---- lamps for whoever crosses
	var cold := Color(0.8, 0.95, 1.0)
	for p: Array in [[150.0, -4.0, 129.0], [150.0, -4.0, 137.5], [150.0, -4.6, 148.0], [150.0, -5.2, 159.0], [150.0, -6.0, 171.0], [136.0, -6.4, 171.0], [126.0, -7.0, 171.0], [118.4, -7.0, 171.0], [108.6, -9.0, 170.0], [102.6, -10.0, 170.0], [98.0, -12.0, 170.0], [161.0, -4.0, 152.0]]:
		lv.lamp(Vector3(float(p[0]), float(p[1]), float(p[2])), cold, 2.3, 12.0, node)
	for p: Array in [[150.0, -18.0, 154.0], [134.0, -19.0, 171.0], [116.0, -20.0, 171.0], [104.0, -22.0, 170.0]]:
		lv.lamp(Vector3(float(p[0]), float(p[1]), float(p[2])), Color(0.2, 0.9, 1.0), 2.6, 15.0, node)
	FwhProps.build(lv, node, "scrap", PROPS)


func _land(id: String, x0: float, x1: float, z0: float, z1: float, y: float, edges: String, spawn: Dictionary, pad: bool = true) -> void:
	landing(id, x0, x1, z0, z1, y, edges, {"base": PIT})
	if pad:
		_pads[id] = mach.pad(x0, x1, maxf(z0, Z0), z1, y, 0.0, spawn)


func tick(_dt: float, P: Player) -> void:
	if _sweep and P != null and P.z > 146.0 and P.x < 190.0:
		_sweep = false
		doors.drop_bots()
	if lv.zone != "scrap":
		return
	for k in _grabs.size():
		var u := mach.t * (0.16 + 0.05 * float(k)) + 2.0 * float(k)
		_grabs[k].position = Vector3(128.0 + 26.0 * sin(u) + 12.0 * float(k), -2.0 + 2.2 * sin(u * 2.3), 146.0 + 35.0 * float(k) + 3.0 * cos(u))
		_grabs[k].rotation.y = 0.3 * sin(u * 1.7)


func stages(bo: Blockout) -> void:
	bo.stage({"id": "scrap", "name": "SCRAP CRANES", "spawn": {"x": 150.0, "y": TOP + 0.05, "z": 130.0, "yaw": 0.0},
		"on_enter": func(_b: Blockout, o: Dictionary) -> void:
			lv.section("Roof").call(&"ensure_open")
			var fr := lv.section("Freight")
			if o.get("retry", false) or not bool(fr.get(&"done")) or fr.get(&"lift") < 30.0:
				doors.clear()
			fr.call(&"down")
			_sweep = true
			lv.alarm = false
			lv.snd.say("h_crane"),
		"objectives": [
			{"id": "hooks", "kind": "custom", "done": landed(_pads["S1"]), "text": "Cross the Scrap Cranes", "at": [150.0, -12.0, 171.0], "radius": 5.0, "guide": false},
			{"id": "magnet", "kind": "custom", "done": landed(_pads["S3"]), "text": "Cross the Scrap Cranes", "at": [98.0, LOW, 170.0], "radius": 4.0, "guide": false, "spawn": {"x": 150.0, "y": -11.95, "z": 169.0, "yaw": -PI * 0.5}},
			{"id": "out", "kind": "custom", "text": "Into Reclamation", "at": [X0, LOW, 170.0], "radius": 3.0, "guide": false, "spawn": {"x": 98.0, "y": LOW + 0.05, "z": 170.0, "yaw": -PI * 0.5},
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return P.x < X0 - 2.0 and P.z > 160.0},
		]})


func seen(z: String, cam: Vector3) -> void:
	var fr := lv.section("Freight")
	var on := z == "scrap" or (z == "freight" and bool(fr.get(&"done")) and float(fr.get(&"lift")) > 35.0) or (z == "reclaim" and d_reclaim.open_f > 0.0 and cam.x > 74.0)
	lv.art.show_zone("scrap", on)
	node.visible = on


func outside_at(cam: Vector3) -> float:
	return 0.0 if cam.x > X0 - 1.0 and cam.x < X1 + 1.0 and cam.z > 123.0 and cam.z < Z1 + 1.0 else -1.0
