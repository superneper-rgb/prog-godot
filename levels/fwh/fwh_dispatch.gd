extends FwhSection
## FOINT WAREHOUSE (slice), DISPATCH: where FOINT dispatches. An upper deck of packing lines over a loading floor, and along the far side the breeches of four launch cannons that fire cargo pods
## over the city ("SAME-MINUTE DELIVERY"); their barrels run up over your head and out through the roof. The first fight: robots come out of the shutters, first on the deck, then below, and the last
## of them out of the big door in the east wall. That door is the way on.

const UP := 18.0
const LOW := 12.0
const CEIL := 30.0
const X0 := -26.0
const X1 := 26.0
const Z1 := 48.0
const CANNONS: Array[float] = [-10.5, -2.3, 5.9, 14.1]      # the four launch cannons' middles (tools/fwh/art_dispatch.py has the same)

var d_east: FwhDoors.Door       # upper deck, east wall
var d_north: FwhDoors.Door      # upper deck, north wall, west side
var d_under: FwhDoors.Door      # lower floor, under the deck
var d_west: FwhDoors.Door       # lower floor, west wall by the ramp's foot
var d_exit: FwhDoors.Door       # the way on

var fight: FwhFight
var phase := 0                  # 0 quiet, then the squad it is at (1, 2 the deck; 3, 4 the loading floor; 5 the door), 6 done
var _in_t := 0.0


## Everything small that stands here, one line each (FwhProps): delete or change a line and restart.
const PROPS: Array = [
	["crate_cream", -11.0, 18.0, 7.6, 0.0, 1.6],
	["crate_teal_s", -4.65, 18.0, 13.0, 90.0, 1.4],
	["crate_red_s", -3.35, 18.0, 13.0, 90.0, 1.4],
	["crate_red_s", 5.0, 18.0, 8.35, 0.0, 1.6],
	["crate_cream_s", 5.0, 18.0, 9.65, 0.0, 1.6],
	["crate_cream", -9.0, 18.0, 17.5, 90.0, 1.4],
	["crate_teal", -9.0, 19.4, 17.5, 0.0, 1.4],
	["crate_teal_s", 19.35, 18.0, 16.0, 90.0, 1.6],
	["crate_cream_s", 20.65, 18.0, 16.0, 90.0, 1.6],
	["crate_cream", 1.0, 18.0, 18.5, 90.0, 1.4],
	["crate_teal_s", -9.65, 12.0, 27.0, 90.0, 1.5],
	["crate_red_s", -8.35, 12.0, 27.0, 90.0, 1.5],
	["crate_red", 0.0, 12.0, 30.5, 90.0, 1.6],
	["crate_cream_s", 7.0, 12.0, 24.35, 0.0, 1.4],
	["crate_teal_s", 7.0, 12.0, 25.65, 0.0, 1.4],
	["crate_teal_s", 13.35, 12.0, 29.5, 90.0, 1.6],
	["crate_cream_s", 14.65, 12.0, 29.5, 90.0, 1.6],
	["crate_cream", 19.0, 12.0, 22.0, 0.0, 1.4],
	["crate_teal", 19.0, 13.4, 22.0, 90.0, 1.4],
	["crate_teal", -14.0, 12.0, 15.0, 90.0, 1.6],
	["crate_red_s", 9.35, 12.0, 16.0, 90.0, 1.5],
	["crate_cream_s", 10.65, 12.0, 16.0, 90.0, 1.5],
	["wrapper", -12.5, 18.0, 2.8, 0.0, 0.0],
	["wrapper", 7.5, 18.0, 15.2, 0.0, 0.0],
	["rack", -23.7, 18.0, 1.0, 0.0, 0.0],
	["scanner", 14.5, 18.0, 12.1, 0.0, 0.0],
	["locker_teal", -25.6, 18.0, 2.967, 0.0, 0.0],
	["locker_slate", -25.6, 18.0, 3.7, 0.0, 0.0],
	["locker_teal", -25.6, 18.0, 4.433, 0.0, 0.0],
	["locker_red", -25.6, 18.0, 5.167, 0.0, 0.0],
	["locker_teal", -25.6, 18.0, 5.9, 0.0, 0.0],
	["locker_slate", -25.6, 18.0, 6.633, 0.0, 0.0],
	["desk", 12.4, 18.0, 5.0, -90.0, 0.0],
	["desk", 12.4, 18.0, 10.0, -90.0, 0.0],
	["desk", 12.4, 18.0, 15.0, -90.0, 0.0],
]


## One launch cannon's working parts: its loader turns a parcel up to the breech, it charges, it fires, the sleeve kicks back.
class Cannon:
	var x := 0.0
	var loader: Node3D
	var turn := 0.0            # the loader's angle, and where it is turning to
	var goal := 0.0
	var sleeve: Node3D
	var kick := 0.0
	var t := 0.0               # seconds to the next shot
	var stage := 0             # 0 waiting, 1 loading, 2 charging
	var hot: OmniLight3D


class Shot:
	var node: Node3D
	var v := Vector3.ZERO
	var t := 0.0
	var puffed := 0.0


const BREECH := Vector3(0.0, 15.0, 38.5)       # (with a cannon's x)
const MUZZLE := Vector3(0.0, 44.0, -5.0)
var cannons_: Array[Cannon] = []
var shots: Array[Shot] = []
var flash_l: OmniLight3D                       # a shot's flash
var flash_r: OmniLight3D
var _flash := 0.0
var _flash_k := 0.0
var _hang: Array[FwhMachines.Mover] = []
var _clerk: Node3D
var _clerk_anim: AnimationPlayer
var _clerk_t := 6.0


func _init(p_lv: FwhLevel) -> void:
	super(p_lv, "Dispatch")


func build() -> void:
	lay.zone = "dispatch"
	# ---- the upper deck and the loading floor
	lay.slab("deck", X0, X1, 0.0, 22.0, UP, 0.8, {"id": "upper"})
	lay.slab("floor", X0, X1, 9.4, Z1, LOW, 1.0, {"id": "lower"})
	lay.ramp("ramp", X0, -17.0, 22.0, 36.0, LOW, UP, "-z", 0.8, {"id": "way"})
	lay.rail(Vector3(-17.0, UP, 21.9), Vector3(X1, UP, 21.9))
	lay.rail(Vector3(-17.0, UP, 22.0), Vector3(-17.0, LOW, 36.0))
	for x: float in [-12.0, 0.0, 12.0, 24.0]:
		lay.box("column", x - 0.7, x + 0.7, LOW, UP - 0.8, 20.0, 21.4, {"id": "deck"})
	# ---- the hall
	var t := 0.8
	# west wall, with a shutter at the ramp's foot
	lay.box("wall", X0 - t, X0, LOW - 1.0, CEIL, 0.0, 39.8)
	lay.box("wall", X0 - t, X0, LOW - 1.0, CEIL, 44.2, Z1)
	lay.box("wall", X0 - t, X0, LOW + 4.4, CEIL, 39.8, 44.2)
	# east wall: a shutter on the deck, the way on below
	lay.box("wall", X1, X1 + t, LOW - 1.0, CEIL, 0.0, 7.8)
	lay.box("wall", X1, X1 + t, LOW - 1.0, UP, 7.8, 12.2)
	lay.box("wall", X1, X1 + t, UP + 4.4, CEIL, 7.8, 12.2)
	lay.box("wall", X1, X1 + t, LOW - 1.0, CEIL, 12.2, 23.0)
	lay.box("wall", X1, X1 + t, LOW + 6.0, CEIL, 23.0, 29.0)
	lay.box("wall", X1, X1 + t, LOW - 1.0, CEIL, 29.0, Z1)
	# north wall: the lobby's opening, a shutter on its west side
	lay.box("wall", X0, -20.2, UP - 1.0, CEIL, -t, 0.0)
	lay.box("wall", -20.2, -15.8, UP + 4.4, CEIL, -t, 0.0)
	lay.box("wall", -15.8, -6.0, UP - 1.0, CEIL, -t, 0.0)
	lay.box("wall", 6.0, X1, UP - 1.0, CEIL, -t, 0.0)
	lay.box("wall", X0 - t, X1 + t, LOW - 1.0, CEIL, Z1, Z1 + t)
	lay.box("ceiling", X0 - t, X1 + t, CEIL, CEIL + 1.0, -t, Z1 + t)
	# under the deck: the wall the lower shutter is in
	lay.box("wall", X0, -0.2, LOW, UP - 0.8, 9.4, 10.0, {"id": "under"})
	lay.box("wall", 4.2, X1, LOW, UP - 0.8, 9.4, 10.0, {"id": "under"})
	lay.box("wall", -0.2, 4.2, LOW + 4.4, UP - 0.8, 9.4, 10.0, {"id": "under"})
	# ---- the doors
	d_east = doors.door("deck_e", Vector3(X1, UP, 10.0), Vector3.LEFT, node, {"near": 34.0})
	d_north = doors.door("deck_n", Vector3(-18.0, UP, 0.0), Vector3.BACK, node, {"near": 22.0})
	d_under = doors.door("under", Vector3(2.0, LOW, 10.0), Vector3.BACK, node, {"near": 26.0})
	d_west = doors.door("low_w", Vector3(X0, LOW, 42.0), Vector3.RIGHT, node, {"near": 16.0})
	d_exit = doors.door("exit", Vector3(X1, LOW, 26.0), Vector3.LEFT, node, {"w": 6.0, "h": 6.0, "depth": 4.6, "exit": true, "near": 24.0})
	for d: FwhDoors.Door in [d_east, d_north, d_under, d_west]:
		alcove(d)
		lv.curtains.add(d.pos - d.face * 4.2, d.face, d.w, d.h, Color(0.16, 0.012, 0.006))
	lv.curtains.add(Vector3(27.7, LOW, 26.0), Vector3.LEFT, 6.0, 6.0, Color(0.10, 0.085, 0.22))
	# ---- what stands on the deck: the packing line, the desks, stacks of pods
	lv.belt(Vector3(14.5, UP + 0.9, 1.0), Vector3(14.5, UP + 0.9, 21.0), 1.8, 1.4, {"id": "packing", "legs": UP})
	lay.box("booth", 19.0, X1, UP, UP + 3.4, 0.0, 5.0, {"id": "clerk"})
	# ---- the loading floor: the breeches along the south, their loading belt behind them, stacks for cover
	for x: float in CANNONS:
		lay.box("machine", x - 2.3, x + 2.3, LOW, LOW + 5.6, 35.0, 44.0, {"id": "breech"})
		lay.guard(x - 2.5, x + 2.5, LOW, LOW + 0.5, 34.2, 44.2, "machine")
	lv.belt(Vector3(-24.0, LOW + 1.0, 46.4), Vector3(24.0, LOW + 1.0, 46.4), 1.8, 1.6, {"id": "loading", "legs": LOW})
	# ---- the way through the east wall
	lay.slab("floor", X1, 28.0, 23.0, 29.0, LOW, 1.0, {"id": "pass"})
	mach.pad(X0, X1, 0.2, 21.5, UP, 0.0, {"x": 0.0, "y": UP + 0.05, "z": 2.5, "yaw": 0.0})
	FwhProps.build(lv, node, "dispatch", PROPS)
	_squads()
	_cannons()
	_carousel()
	_parcels()
	_booth()
	_lamps()
	lv.plate(Vector3(-8.0, UP + 1.5, 0.06), Vector2(0, 1), "strike", 0.24)
	lv.plate(Vector3(-11.6, UP + 1.5, 0.06), Vector2(0, 1), "shoot", 0.24)
	lv.plate(Vector3(8.6, UP + 1.5, 0.06), Vector2(0, 1), "strafe", 0.22)


# ---- the cannons --------------------------------------------------------------------------------------------------------------------------------------------------------------

func _cannons() -> void:
	var d := (MUZZLE - BREECH).normalized()
	var side := Vector3.UP.cross(d).normalized()
	for i in CANNONS.size():
		var c := Cannon.new()
		c.x = CANNONS[i]
		c.loader = lv.art.model("loader", node)
		c.loader.position = Vector3(c.x, 13.25, 44.0)
		c.sleeve = lv.art.model("sleeve", node)
		c.sleeve.basis = Basis(side, d.cross(side), d)
		c.sleeve.position = Vector3(c.x, 0.0, 0.0) + BREECH + d * 2.7
		c.hot = lv.lamp(Vector3(c.x, 14.6, 41.0), Color(0.1, 0.9, 1.0), 0.9, 9.0, node)
		c.t = 3.0 + 2.6 * float((i * 3) % 4)
		cannons_.append(c)
	# the shot's flash: one for the painted surfaces (FlashLights falls off with the square of the distance, so it is strong), one for what moves
	flash_l = lv.lamp(MUZZLE, Color(1.0, 0.66, 0.34), 0.0, 90.0)
	flash_l.distance_fade_enabled = false
	flash_l.light_cull_mask = 0
	flash_l.add_to_group(FlashLights.GROUP)
	flash_r = lv.lamp(MUZZLE, Color(1.0, 0.66, 0.34), 0.0, 60.0)
	flash_r.distance_fade_enabled = false


func _cannon_tick(c: Cannon, dt: float) -> void:
	var d := (MUZZLE - BREECH).normalized()
	c.t -= dt
	var b := Vector3(c.x, 0.0, 0.0) + BREECH
	match c.stage:
		0:
			if c.t <= 0.0:
				c.stage = 1
				c.t = 1.5
				c.goal += TAU / 3.0
				lv.snd.loader(b - d * 4.0)
		1:
			if c.t <= 0.0:
				c.stage = 2
				c.t = 2.2
				lv.snd.charge(b)
		2:
			if c.t <= 0.0:
				c.stage = 0
				c.t = 10.4
				_fire(c, b, d)
	c.turn = move_toward(c.turn, c.goal, dt * 1.9)
	c.loader.rotation.x = -c.turn
	c.kick = move_toward(c.kick, 0.0, dt * 1.1)
	c.sleeve.position = b + d * (2.7 - c.kick)
	var heat := 1.0 - clampf(c.t / 2.2, 0.0, 1.0) if c.stage == 2 else 0.0
	c.hot.light_energy = 0.9 + 3.2 * heat * heat


func _fire(c: Cannon, b: Vector3, d: Vector3) -> void:
	c.kick = 1.1
	var m := Vector3(c.x, 0.0, 0.0) + MUZZLE
	var out := lv.zone == "roof"
	lv.snd.boom(m if out else b, 0.95 if out else 0.62)
	if Game.fx != null and lv.zone != "parcel":
		Game.fx.shake = maxf(Game.fx.shake, 0.3 if out else 0.2)
	if out:
		flash_l.position = m + d * 6.0
		flash_r.position = flash_l.position
		_flash = 1.0
		_flash_k = 560.0
		lv.puffs.gun(m, d)
	elif lv.zone == "dispatch":
		flash_l.position = b - d * 5.0
		flash_r.position = flash_l.position
		_flash = 1.0
		_flash_k = 60.0
		lv.puffs.vent(b - d * 3.9 + Vector3(-2.0, 0.4, 0.0), Vector3(-0.8, 0.5, 0.2))
		lv.puffs.vent(b - d * 3.9 + Vector3(2.0, 0.4, 0.0), Vector3(0.8, 0.5, 0.2))
	var s := Shot.new()
	s.node = Node3D.new()
	lv.add_child(s.node)
	var mi := lv.art.model(["parcel_a", "parcel_b", "parcel_c"][randi() % 3], s.node)
	mi.scale = Vector3(1.6, 1.6, 1.6)
	s.node.position = m
	s.v = d * 95.0 + Vector3(randf_range(-5.0, 5.0), 0.0, 0.0)
	shots.append(s)


func _shots_tick(dt: float) -> void:
	_flash = move_toward(_flash, 0.0, dt / 0.3)
	flash_l.light_energy = _flash_k * _flash * _flash
	flash_r.light_energy = minf(_flash_k * 0.02, 9.0) * _flash * _flash
	for i in range(shots.size() - 1, -1, -1):
		var s := shots[i]
		s.t += dt
		s.v.y -= 9.0 * dt
		var a := s.node.position
		s.node.position += s.v * dt
		s.node.rotation += Vector3(3.0, 2.0, 0.0) * dt
		if lv.zone == "roof" and s.t < 1.8 and s.t - s.puffed > 0.02:
			s.puffed = s.t
			lv.puffs.trail(a, s.node.position, s.t)
		if s.t > 5.0:
			s.node.queue_free()
			shots.remove_at(i)


# ---- parcels --------------------------------------------------------------------------------------------------------------------------------------------------------------------

## The overhead line's loop, the same stadium as the art's rail (tools/fwh/art_dispatch.py carousel_path): metres along it -> x, z and heading.
static func loop_at(s: float) -> Vector3:
	var x0 := -21.0
	var x1 := 12.0
	var z0 := 3.2
	var z1 := 9.8
	var r := (z1 - z0) * 0.5
	var L := x1 - x0 - 2.0 * r
	s = fposmod(s, 2.0 * L + TAU * r)
	if s < L:
		return Vector3(x0 + r + s, PI * 0.5, z0)
	if s < L + PI * r:
		var a := (s - L) / r
		return Vector3(x1 - r + r * sin(a), PI * 0.5 - a, z0 + r - r * cos(a))
	if s < 2.0 * L + PI * r:
		return Vector3(x1 - r - (s - L - PI * r), -PI * 0.5, z1)
	var a := (s - 2.0 * L - PI * r) / r
	return Vector3(x0 + r - r * sin(a), -PI * 0.5 - a, z1 - r + r * cos(a))


func _carousel() -> void:
	var total := 2.0 * (33.0 - 6.6) + TAU * 3.3
	var n := 12
	for i in n:
		var start := total * float(i) / float(n)
		var at := Vector3(0.0, 24.95, 0.0)
		var nd := Node3D.new()
		nd.position = at
		node.add_child(nd)
		lv.art.model(["hang_a", "hang_b", "hang_c"][(i * 2) % 3], nd)
		var s := lv.world.add({"kind": "box", "cx": 0.0, "cz": 0.0, "hx": 0.9, "hz": 0.9, "bottom": 21.35, "top": 22.85, "tag": "parcel"})
		var m := mach.mover(s, nd, func(t: float) -> Vector3:
			var q := loop_at(start + t * 1.5)
			nd.rotation.y = q.y
			return Vector3(q.x, 0.0, q.z))
		_hang.append(m)


func _parcels() -> void:
	# the packing line: in through the hatch in the north wall, along the belt, off the deck's edge down the chute
	for k in 5:
		var nm: String = ["parcel_a", "parcel_b", "parcel_c", "parcel_a", "parcel_b"][k]
		var start := float(k) * 4.6
		lv.parcel(nm, Vector3(1.3, 0.95, 1.3), Vector3(14.5, UP + 0.9, 0.2), node, func(t: float) -> Vector3:
			var u := fposmod(t * 1.4 + start, 23.0)
			if u < 21.0:
				return Vector3(0.0, 0.0, u)
			var f := (u - 21.0) / 1.4
			return Vector3(0.0, -0.9 * f * 2.2 - 2.0 * f * f, 21.0 + f * 1.9))
	# the loading line behind the cannons: past your reach, so no colliders
	for k in 11:
		var nm: String = ["parcel_c", "parcel_a", "parcel_b"][k % 3]
		var start := float(k) * 4.5
		lv.parcel(nm, Vector3(1.2, 0.9, 1.2), Vector3(-24.0, LOW + 1.0, 46.4), node, func(t: float) -> Vector3: return Vector3(fposmod(t * 1.6 + start, 48.0), 0.0, 0.0), false)


# ---- the complaints booth ---------------------------------------------------------------------------------------------------------------------------------------------------------

func _booth() -> void:
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.55, 0.75, 0.82, 0.16)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.roughness = 0.1
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	for q: Array in [[Vector3(22.5, UP + 2.1, 4.92), Vector2(6.9, 1.7), 0.0], [Vector3(19.08, UP + 2.1, 2.5), Vector2(4.8, 1.7), PI * 0.5]]:
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = q[1]
		mi.mesh = qm
		mi.material_override = g
		mi.position = q[0]
		mi.rotation.y = q[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)
	var ps: PackedScene = load("res://assets/folk/accountant/accountant.gltf")
	if ps != null:
		_clerk = ps.instantiate()
		_clerk.position = Vector3(21.6, UP + 0.06, 1.9)
		node.add_child(_clerk)
		for c: Node in _clerk.find_children("*", "GeometryInstance3D", true, false):
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ap := _clerk.find_children("*", "AnimationPlayer", true, false)
		if not ap.is_empty():
			_clerk_anim = ap[0]
			for nm: String in _clerk_anim.get_animation_list():
				if nm.contains("idle"):
					_clerk_anim.get_animation(nm).loop_mode = Animation.LOOP_LINEAR
					_clerk_anim.play(nm)
					break
	lv.lamp(Vector3(22.0, UP + 2.6, 2.6), Color(1.0, 0.95, 0.85), 2.2, 6.5, node)


func _clerk_tick(dt: float) -> void:
	_clerk_t -= dt
	if _clerk_t > 0.0:
		return
	_clerk_t = randf_range(7.0, 12.0)
	var at := Vector3(21.6, UP + 1.4, 2.4)
	var P := Game.player
	if P == null or P.y < UP - 1.0 or P.x > 27.0:
		return
	lv.snd.stamp(at)
	if lv.alarm:
		lv.snd.clerk(["c_noise", "c_next", "c_form", "c_next"][randi() % 4], at)
	else:
		lv.snd.clerk(["c_next", "c_number", "c_form", "c_next"][randi() % 4], at)


# ---- light ----------------------------------------------------------------------------------------------------------------------------------------------------------------------

func _lamps() -> void:
	var gold := Color(0.86, 0.96, 1.0)
	for p: Array in [[-20.0, 22.6, 6.0], [-10.5, 22.6, 14.5], [0.0, 22.6, 14.5], [10.5, 22.6, 14.5], [21.0, 22.6, 14.5], [10.5, 22.6, 4.0], [-8.0, 22.6, 4.0], [0.0, 22.0, 3.0]]:
		lv.lamp(Vector3(float(p[0]), float(p[1]), float(p[2])), gold, 1.3, 13.0, node)
	for p: Array in [[-21.0, 17.5, 27.6], [-9.4, 17.5, 27.6], [0.0, 17.5, 27.6], [9.4, 17.5, 27.6], [21.0, 17.5, 27.6], [-21.0, 17.0, 41.0], [20.0, 17.0, 41.0]]:
		lv.lamp(Vector3(float(p[0]), float(p[1]), float(p[2])), gold, 1.4, 13.0, node)
	for x: float in [-19.0, -7.0, 5.0, 17.0]:
		lv.lamp(Vector3(x, 15.8, 16.0), gold, 1.0, 9.0, node)
	lv.lamp(Vector3(22.5, 15.0, 26.0), Color(0.42, 0.82, 1.0), 2.0, 11.0, node)
	# the alarm's beacons
	for b: Array in [[-25.0, UP + 5.2, 18.0], [25.0, UP + 5.2, 18.0], [-25.0, LOW + 5.6, 34.0], [25.0, LOW + 5.6, 36.0], [0.0, UP - 1.6, 16.0], [-10.0, UP - 1.6, 20.5], [12.0, UP - 1.6, 20.5]]:
		beacon(Vector3(float(b[0]), float(b[1]), float(b[2])))


func _crew() -> void:
	for z: float in [5.0, 10.0, 15.0]:
		doors.spawn("worker_punch", Vector3(11.2, UP, z), PI * 0.5, {"work": {"mode": "punch", "desk_y": 0.72}})
	doors.spawn("worker_jack", Vector3(-8.0, UP, 4.0), 0.0, {"work": {"mode": "carry", "a": [-8.0, 4.0], "b": [-8.0, 18.0]}})
	doors.spawn("worker_bumper", Vector3(-18.0, LOW, 18.0), 0.0, {"work": {"mode": "push", "a": [-18.0, 14.0], "b": [-4.0, 14.0]}})
	doors.spawn("worker_bumper", Vector3(6.0, LOW, 33.0), 0.0, {"work": {"mode": "push", "a": [-10.0, 33.0], "b": [10.0, 33.0]}})
	doors.spawn("worker_jack", Vector3(16.0, LOW, 18.0), 0.0, {"work": {"mode": "carry", "a": [6.0, 19.0], "b": [20.0, 19.0]}})


func reset() -> void:
	phase = 0
	_in_t = 0.0
	lv.alarm = false
	doors.clear()
	fight.reset()
	Config.ai_shot_slots = 2
	Config.ai_melee_slots = 2
	_crew()


func _low(P: Player) -> bool:
	return P.y < LOW + 2.5 and P.z > 20.0


## The first fight: robots only (and the staff), four to eight at a time. Two squads on the deck, two that come at the ramp's foot from both sides, and eight out of the door you need.
func _squads() -> void:
	fight = FwhFight.new(doors)
	fight.squad("deck_a", [[d_east, ["robot", "robot", "robot", "robot"], 1.2]], {"rest": 0.0, "cue": func() -> void:
		lv.alarm = true
		lv.snd.say("h_alarm")
		lv.snd.alarm()})                    # (soft chimes: the siren was too harsh. User, 2026-11-24)
	fight.squad("deck_b", [[d_north, ["robot", "robot", "robot", "robot", "robot"], 0.6]], {"after": 2, "patience": 10.0, "skip": _low})
	fight.squad("low_a", [[d_under, ["robot", "robot", "robot"], 0.6], [d_west, ["robot", "robot"], 1.4]], {"after": 9, "rest": 0.0, "when": _low, "cue": func() -> void: _wake_all(Game.player)})
	fight.squad("low_b", [[d_under, ["robot", "robot"], 0.8], [d_west, ["robot", "robot"], 2.4]], {"after": 2})
	fight.squad("last", [[d_exit, ["robot", "robot", "robot", "robot", "robot", "robot", "robot", "robot"], 0.8]], {"after": 2, "rest": 1.6})


func _wake_all(P: Player) -> void:
	for r in doors.bots:
		if r is WorkerBot and not r.dead and absf(r.y - P.y) < 3.0 and U.hyp(r.x - P.x, r.z - P.z) < 18.0:
			(r as WorkerBot).wake()


func tick(dt: float, P: Player) -> void:
	for c in cannons_:
		_cannon_tick(c, dt)
	_shots_tick(dt)
	_clerk_tick(dt)
	if phase == 5 and d_exit.opened:
		lv.snd.say("h_door")
	alarm_tick("dispatch", dt)
	if P == null or P.dead:
		return
	if lv.bo.cur().get("id", "") != "dispatch":
		return
	if phase == 0:
		if P.z > 1.0 and P.y < UP + 4.0:
			_in_t += dt
		var hurt := false
		for r in doors.bots:
			if r is WorkerBot and r.get(&"working") == false and r.y > UP - 2.0:
				hurt = true
		if (_in_t > 0.0 and P.z > 11.0) or _in_t > 14.0 or (hurt and P.z > 0.0) or _low(P):
			fight.start(0)
			phase = 1
			_wake_all(P)
		return
	fight.tick(dt, P)
	if phase < 6:
		phase = fight.at
		if fight.last_down():
			phase = 6
			lv.alarm = false


func navs() -> Array[FwhNav]:
	return [FwhNav.new(lv.world, -32.0, 34.0, -2.0, 48.0, 11.0, 25.0)]


func stages(bo: Blockout) -> void:
	bo.stage({"id": "dispatch", "name": "DISPATCH", "spawn": {"x": 0.0, "y": 24.05, "z": -12.6, "yaw": 0.0},
		"on_enter": func(_b: Blockout, _o: Dictionary) -> void:
			lv.section("Roof").call(&"ensure_open")
			lv.snd.hush()
			reset(),
		"objectives": [
			{"id": "down", "kind": "custom", "text": "Down to the loading floor", "at": [-21.5, LOW, 37.5], "radius": 3.0, "guide": false,
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return P.y < LOW + 1.5 and P.grounded and P.z > 10.0},
			{"id": "exit", "kind": "custom", "text": "Get to the Parcel Line", "at": [X1, LOW, 26.0], "radius": 3.0, "guide": false, "spawn": {"x": -21.5, "y": LOW + 0.05, "z": 37.0, "yaw": PI * 0.5},
				"on_start": func(_b: Blockout, o: Dictionary) -> void:
					if o.get("retry", false):
						reset()
						lv.alarm = true
						fight.at = 2
						fight.t = 9.0
						phase = 2,
				"done": func(_b: Blockout, P: Player, _C: Combat) -> bool: return P.x > X1 + 1.4 and P.y < LOW + 4.0},
		]})


func outside_at(cam: Vector3) -> float:
	if cam.x > X0 - 1.0 and cam.x < X1 + 1.0 and cam.z > -13.0 and cam.z < Z1 + 1.0 and cam.y < CEIL + 1.0:
		return 0.0
	return -1.0
