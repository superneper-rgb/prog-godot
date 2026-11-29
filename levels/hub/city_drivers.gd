class_name CityDrivers
extends RefCounted
## FOINT CITY drivers (JS levels/hub/city-drivers.js, city-pilots.js): the townsfolk at the wheel of the cars nearest the camera, and the ones who got out.
## The drivers are the city's new species (tools/folk, levels/hub/folk_skin.gd), the ones whose bodies can sit and steer (CarPose.DRIVERS), each car its own one of those that
## fits under its roof. Seated, steering and climbing out are a pose clip baked into the species' bone texture (levels/hub/car_pose.gd); this script carries the body: on the
## seat, turned to the door, over the sill and out to the road, growing back from the cabin's scale to its own. Out, the same instance walks (or runs, frightened) off on the
## species' own walk and run cycles, stops where something is in its way, and is only taken away once you are not looking.
## (2026-11-22, user: they were still the old JS folk-kit people; they slid out of the door in a sitting pose; a car's people vanished when it was shot; and nobody ever got out
## of the bus, so you could not take it: the exit waited for a door to shut behind him and the bus has none.)
## The saucers are flown by the aliens: the real grey and green models (enemies/gray_alien_npc.gd), standing at the controls under the dome and grumbling at the traffic;
## taken over, the pilot climbs out on the kerb side and waddles off. JS quirk kept: its view resets the scale it was given, so they stand at full size.

const MAX := 10                   # seated drivers drawn: the nearest cars
const SEAT_NEAR := 42.0
const CAP := 6                    # one species drawn at once (seated and walking off)
const MIN_SCALE := 0.6            # a species shrunk more than this to sit in a car type does not drive it
const SPOT := {&"saucerG": {"gray": true, "x": -0.05, "y": 0.55, "s": 0.75}, &"saucerN": {"gray": false, "x": 0.35, "y": 0.62, "s": 0.72}}      # where each faction's pilot stands in its ride (car-local: x forward, feet height above the road) and how big he is drawn
const NEAR := 55.0
const FLEE_RATE := 1.6            # a fright (a crash, gunfire, a fire) plays the getting out this much faster
const WALK_T := 7.0               # how long one who got out walks before he stands about (a fright: runs, then walks)
const RUN_T := 4.5


## one species at the wheel
class Kind:
	var id := ""
	var skin: FolkSkin
	var pose: CarPose
	var mm: MultiMesh
	var mi: MultiMeshInstance3D
	var buf := PackedFloat32Array()
	var n := 0
	var fit: Dictionary = {}      # car kind -> its scale in that seat (0: does not fit)


## one getting-out (JS car.exit)
class Exit:
	var t := 0.0
	var walker: Variant = null    # (an alien pilot's: {}, he walks on his own)
	var done := false
	var shut := false
	var flee := false
	var rate := 1.0
	var fx := 0.0
	var fz := 0.0
	var alien := false


## one who got out
class Walker:
	var k: Kind
	var x := 0.0
	var y := 0.0
	var z := 0.0
	var hx := 0.0                 # facing
	var hz := 1.0
	var dx := 0.0                 # where he is going
	var dz := 1.0
	var t := 0.0
	var v := 0.0
	var vmax := 1.35
	var cyc := 0.0
	var flee := false
	var hue := 0.0
	var val := 1.0
	var seed_ := 0.0


var traffic: CityTraffic
var kinds: Array[Kind] = []
var pilots: Array = []        # { "car", "a", "S", "out", "talk_t", "talking" }
var walkers: Array[Walker] = []
var _kind_of: Dictionary = {}     # car id -> Kind (null: nobody fits)
var _group: Node3D = null


func _init(level: ExportedLevel, tr: CityTraffic, crowd: CityCrowd, gray: Mesh, green: Mesh) -> void:
	traffic = tr
	var group := Node3D.new()
	_group = group
	group.name = "Drivers"
	var dn: Array = level.node_named("FointDistrict")
	(dn[0] if not dn.is_empty() else level.scene_root).add_child(group)      # (hidden with the district from the hub street)
	for sid: String in CarPose.DRIVERS:
		if not FolkSkin.available(sid):
			continue
		var k := Kind.new()
		k.id = sid
		var b: Variant = crowd.batches.get(StringName("new:" + sid)) if crowd != null else null
		if b != null and crowd.car_poses.has(sid) and (b as CityCrowd.Batch).skin != null and (b as CityCrowd.Batch).skin.pose_rows == CarPose.ROWS:      # (the crowd baked it with the seat in)
			k.skin = (b as CityCrowd.Batch).skin
			k.pose = crowd.car_poses[sid]
		else:
			k.pose = CarPose.new(sid)
			k.skin = FolkSkin.make(sid, group, Callable(), 0.0, 0, k.pose.sample, CarPose.ROWS)
		if k.pose.hip_sit <= 0.0 or k.pose.top <= 0.0:
			continue
		k.mm = MultiMesh.new()
		k.mm.transform_format = MultiMesh.TRANSFORM_3D
		k.mm.use_colors = true
		k.mm.use_custom_data = true
		k.mm.mesh = k.skin.mesh
		k.mm.instance_count = CAP
		k.mm.visible_instance_count = 0
		k.mm.custom_aabb = AABB(Vector3(-4000, -100, -4000), Vector3(8000, 300, 8000))
		k.buf.resize(CAP * 20)
		k.mi = MultiMeshInstance3D.new()
		k.mi.name = "Driver_" + sid
		k.mi.multimesh = k.mm
		k.mi.material_override = k.skin.pose_material()
		k.mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k.mi.visible = false
		group.add_child(k.mi)
		kinds.append(k)
	for car in traffic.cars:
		if SPOT.has(car.kind):
			var S: Dictionary = SPOT[car.kind]
			var a := GrayAlienNpc.new({"green": not S.gray, "pose": &"idle"})
			a.name = "Pilot"
			group.add_child(a)
			a.set_shown(false)
			pilots.append({"car": car, "a": a, "S": S, "out": -1.0, "talk_t": randf() * 4.0, "talking": false})


func piloted(car: CityTraffic.Car) -> bool:
	return SPOT.has(car.kind)


## how big a species sits in a car type: as large as the roof over the seat lets it, never above its own size (0: it would have to shrink too far)
func _scale(k: Kind, ty: CityTraffic.CarType) -> float:
	if k.fit.has(ty.kind):
		return k.fit[ty.kind]
	var s: Dictionary = ty.seat["seat"]
	var room := float(s.get("roof", ty.h)) - 0.06 - float(s["y"])
	var sc := minf(1.0, room / k.pose.top)
	k.fit[ty.kind] = sc if sc >= MIN_SCALE else 0.0
	return k.fit[ty.kind]


## who drives this car: one of the species that fit its seat, the same one every time
func _kind_for(car: CityTraffic.Car) -> Kind:
	if _kind_of.has(car.id):
		return _kind_of[car.id]
	var fits: Array[Kind] = []
	for k in kinds:
		if _scale(k, car.t) > 0.0:
			fits.append(k)
	var k: Kind = fits[(car.id * 7 + 3) % fits.size()] if not fits.is_empty() else null
	_kind_of[car.id] = k
	return k


## a car's driver's own colouring (CityCrowd's tint: hue turned a little, brightness), the same every time
static func _tint(id: int, sid: String) -> Vector2:
	var h := fposmod(sin(float(id) * 12.9898) * 43758.5453, 1.0)
	var v := fposmod(sin(float(id) * 78.233) * 12543.137, 1.0)
	return Vector2(0.0 if CityCrowd.KEEP_HUE.has(sid) else (h * 2.0 - 1.0) * CityCrowd.TINT, 0.85 + 0.3 * v)


## the car's driver gets out: car.exit.done turns true once he is clear of the car. opts.flee: a crash or gunfire, not a hand-over: he scrambles out faster and runs off, away from opts.from (the player)
func begin_exit(car: CityTraffic.Car, opts: Dictionary = {}) -> void:
	if car.exit != null:
		return
	var ex := Exit.new()
	if piloted(car):      # JS city-pilots.js beginExit: he climbs out on the kerb side and walks clear
		for p: Dictionary in pilots:
			if p.car == car:
				var rx := -car.hz
				var rz := car.hx
				var x := car.x + rx * (car.t.w + 0.5)
				var z := car.z + rz * (car.t.w + 0.5)
				ex.alien = true
				ex.walker = {}      # (JS car.exit.walker: true: nobody draws him seated)
				car.exit = ex
				var a: GrayAlienNpc = p.a
				a.place(x, car.y, z, atan2(rx, rz))
				a.look_away()
				p.out = 0.0
				a.move_to(x + rx * 3.5 + car.hx * 1.5, z + rz * 3.5 + car.hz * 1.5, 1.4, func() -> void:
					if car.exit != null:
						car.exit.done = true)
		return
	ex.flee = opts.get("flee", false)
	ex.rate = FLEE_RATE if ex.flee else 1.0
	var from: Variant = opts.get("from")
	ex.fx = from.x if from != null else car.x
	ex.fz = from.z if from != null else car.z
	car.exit = ex


## the car's frame as the street draws it (x forward, y up, z right; origin on the road under its middle): the vehicle's body once it is one, lean and dents and all
func _body(car: CityTraffic.Car) -> Transform3D:
	if car.veh != null:
		var fx_n := (car.veh.model.chassis as Node3D).get_node_or_null(^"Fix") as Node3D
		if fx_n != null:
			return fx_n.global_transform
	# (JS: Y rotation by yaw, then Z rotation by -pitch, as the car)
	var yaw := atan2(-car.hz, car.hx)
	var c := cos(yaw)
	var s := sin(yaw)
	var cb := cos(-car.pitch)
	var sb := sin(-car.pitch)
	return Transform3D(Vector3(c * cb, sb, -s * cb), Vector3(-c * sb, cb, s * sb), Vector3(s, 0.0, c), Vector3(car.x, car.y, car.z))


## where the driver's feet-point sits in the car's frame while he drives: hips on the seat, as far forward as puts his hands on the wheel (within reason)
func _seat_root(k: Kind, ty: CityTraffic.CarType, sc: float) -> Vector3:
	var s: Dictionary = ty.seat["seat"]
	var w: Dictionary = ty.seat["wheel"]
	var x := clampf(float(w["x"]) - k.pose.wheel_at.z * sc, float(s["x"]) - 0.15, float(s["x"]) + 0.15)
	return Vector3(x, float(s["y"]) - k.pose.hip_sit * sc, float(s["z"]))


## getting out, u of the way (CarPose's clip runs alongside): his body's place in the car's frame, how far it has turned toward the door (he sits on the left, -z) and its scale
func _exit_root(k: Kind, car: CityTraffic.Car, u: float) -> Array:
	var sc0 := _scale(k, car.t)
	var s: Dictionary = car.t.seat["seat"]
	var b := smoothstep(0.12, 0.55, u)
	var c := smoothstep(0.5, 0.86, u)
	var sc := lerpf(sc0, 1.0, smoothstep(0.2, 0.8, u))
	var p0 := _seat_root(k, car.t, sc0)
	var w := car.t.w
	var x := lerpf(p0.x, p0.x - 0.08, b)
	var z := lerpf(lerpf(p0.z, -(w - 0.2), b), -(w + 0.34), c)
	var y := lerpf(float(s["y"]) - k.pose.hip_sit * sc, 0.0, c)
	return [Vector3(x, y, z), b * PI * 0.5, sc]


## the walker is outside the arc the car's driver door sweeps (door info is in the controller's axes: x left, z forward). A car with no door (the bus) has nothing to wait for.
func _clear_of_door(car: CityTraffic.Car, w: Walker) -> bool:
	if w == null:
		return false
	var DI: Variant = car.veh.model.door_info
	if DI == null:
		return true
	var rx := -car.hz
	var rz := car.hx
	var dx: float = w.x - car.x
	var dz: float = w.z - car.z
	var fwd := dx * car.hx + dz * car.hz
	var left := -(dx * rx + dz * rz)
	return fwd > float(DI.z1) + 0.35 or U.hyp(left - float(DI.x), fwd - float(DI.z1)) > float(DI.z1) - float(DI.z0) + 0.45 or w.t > 4.0


## the exits: the clock, the door, and the walker taking over when he is up beside the car
func _exits(dt: float) -> void:
	for car: CityTraffic.Car in traffic.cars:
		var ex: Exit = car.exit
		if ex == null:
			continue
		ex.t += dt * ex.rate
		if ex.alien:      # (his walk says when he is clear)
			continue
		var k := _kind_for(car)
		if k == null:      # (nobody fits in it: nobody to wait for)
			ex.done = true
			continue
		if car.veh != null and not ex.shut:      # his door: open as he turns, shut behind him once he is out of its arc (left hanging open when he runs)
			car.veh.door_want = 1.0
			if not ex.flee and ex.walker != null and _clear_of_door(car, ex.walker):
				ex.shut = true
				car.veh.door_want = 0.0
		if ex.walker == null and ex.t >= CarPose.EXIT_LEN:      # he is up beside the door: he walks from here, same spot, same pose
			var R := _exit_root(k, car, 1.0)
			var body := _body(car)
			var p: Vector3 = body * (R[0] as Vector3)
			var face := body.basis * Vector3(0.0, 0.0, -1.0)      # (out of the door: the car's left)
			face.y = 0.0
			face = face.normalized() if face.length() > 0.01 else Vector3(car.hz, 0.0, -car.hx)
			var w := Walker.new()
			w.k = k
			w.x = p.x
			w.y = car.y
			w.z = p.z
			w.hx = face.x
			w.hz = face.z
			w.dx = face.x * 0.75 - car.hx * 0.66      # out and back along the car
			w.dz = face.z * 0.75 - car.hz * 0.66
			if ex.flee:      # (runs off away from whoever hit him, never back across the car)
				var ax := w.x - ex.fx
				var az := w.z - ex.fz
				var al := U.hyp(ax, az)
				if al == 0.0:
					al = 1.0
				w.dx = face.x * 0.8 + ax / al * 0.9
				w.dz = face.z * 0.8 + az / al * 0.9
			var l := U.hyp(w.dx, w.dz)
			w.dx /= l
			w.dz /= l
			w.flee = ex.flee
			w.vmax = 3.6 if ex.flee else 1.35 * k.skin.speed
			var tn := _tint(car.id, k.id)
			w.hue = tn.x
			w.val = tn.y
			w.seed_ = float(car.id) * 1.7
			ex.walker = w
			walkers.append(w)
		if ex.walker != null and (ex.shut or ex.flee or car.veh == null) and (ex.walker as Walker).t > 0.5 and U.hyp((ex.walker as Walker).x - car.x, (ex.walker as Walker).z - car.z) > car.t.w + 0.9:
			ex.done = true


## the ones who got out: walk (or run) off, keep to the ground, stop at what is in the way, stand about; taken away only once out of sight
func _walk(dt: float, cam: Vector3, t: float) -> void:
	var view := Game.get_viewport().get_camera_3d() if Game.get_viewport() != null else null
	var world := traffic.world
	for i in range(walkers.size() - 1, -1, -1):
		var w := walkers[i]
		w.t += dt
		var d := U.hyp(w.x - cam.x, w.z - cam.z)
		var seen := view != null and view.is_position_in_frustum(Vector3(w.x, w.y + 1.0, w.z))
		if (w.t > 3.0 and (d > 34.0 or (not seen and d > 5.0))) or w.t > 90.0 or (walkers.size() > 10 and not seen):
			walkers.remove_at(i)
			continue
		var want := w.vmax
		if w.flee and w.t > RUN_T:      # (the fright wears off: he walks, then stops)
			want = 1.35 * w.k.skin.speed if w.t < RUN_T + WALK_T * 0.6 else 0.0
		elif not w.flee and w.t > WALK_T:
			want = 0.0
		w.v = move_toward(w.v, want, dt * (5.0 if w.flee else 2.2))
		if w.v > 0.01:
			var nx := w.x + w.dx * w.v * dt
			var nz := w.z + w.dz * w.v * dt
			var gy := world.ground_height(nx, nz, 0.15, w.y + 0.5)
			if not is_finite(gy) or absf(gy - w.y) > 0.45 or world.blocked(nx + w.dx * 0.3, nz + w.dz * 0.3, w.y, 1.6, 0.22, 0.4):
				var turned := false      # something in the way: try a little either side of it, else stop there
				for a: float in [0.6, -0.6, 1.2, -1.2]:
					var rx := w.dx * cos(a) - w.dz * sin(a)
					var rz := w.dx * sin(a) + w.dz * cos(a)
					if not world.blocked(w.x + rx * 0.5, w.z + rz * 0.5, w.y, 1.6, 0.22, 0.4):
						w.dx = rx
						w.dz = rz
						turned = true
						break
				if not turned:
					w.v = 0.0
					w.vmax = 0.0
			else:
				w.x = nx
				w.z = nz
				w.y = gy
			var stride := lerpf(w.k.skin.stride_walk, w.k.skin.stride_run, _run_w(w))
			w.cyc = fposmod(w.cyc + w.v * dt / maxf(stride, 0.3), 1.0)
		var turn := 1.0 - exp(-(6.0 if w.flee else 4.0) * dt)      # turns from facing out of the door to where he walks
		if w.v > 0.05:
			w.hx += (w.dx - w.hx) * turn
			w.hz += (w.dz - w.hz) * turn
	for k in kinds:
		k.n = 0
	for w in walkers:
		var k := w.k
		if k.n >= CAP:
			continue
		var yaw := atan2(w.hx, w.hz)
		var m := Transform3D(Basis(Vector3.UP, yaw), Vector3(w.x, w.y, w.z))
		var walk := clampf(w.v / 0.6, 0.0, 1.0)
		var look := 0.0 if w.v > 0.3 else 0.45 * sin(t * 0.5 + w.seed_)      # (stood about: he looks round)
		_put(k, m, look, w.hue, w.val, w.cyc, walk, CarPose.exit_row(1.0), _run_w(w))


func _run_w(w: Walker) -> float:
	return smoothstep(1.7, 3.2, w.v)


## one person into its species' buffer: transform, COLOR (head turn, hue, brightness), INSTANCE_CUSTOM (walk/run phase, walk weight, pose row, run weight)
func _put(k: Kind, m: Transform3D, look: float, hue: float, val: float, cyc: float, walk: float, row: float, run: float) -> void:
	var o := k.n * 20
	var bf := k.buf
	bf[o] = m.basis.x.x
	bf[o + 1] = m.basis.y.x
	bf[o + 2] = m.basis.z.x
	bf[o + 3] = m.origin.x
	bf[o + 4] = m.basis.x.y
	bf[o + 5] = m.basis.y.y
	bf[o + 6] = m.basis.z.y
	bf[o + 7] = m.origin.y
	bf[o + 8] = m.basis.x.z
	bf[o + 9] = m.basis.y.z
	bf[o + 10] = m.basis.z.z
	bf[o + 11] = m.origin.z
	bf[o + 12] = look
	bf[o + 13] = hue
	bf[o + 14] = val
	bf[o + 15] = 0.0
	bf[o + 16] = cyc
	bf[o + 17] = walk
	bf[o + 18] = row
	bf[o + 19] = run
	k.n += 1


func update(t: float, cam: Vector3, dt: float = 0.0) -> void:
	_exits(dt)
	_walk(dt, cam, t)
	for p: Dictionary in pilots:
		var car: CityTraffic.Car = p.car
		var a: GrayAlienNpc = p.a
		if float(p.out) >= 0.0:      # he got out: walks clear, mutters, then is gone (until the saucer takes to the lanes again)
			p.out = float(p.out) + dt
			var vis: bool = float(p.out) < 9.0
			a.set_shown(vis)
			if vis:
				a.update(t, dt)
			if car.exit == null and car.ctl != &"drive" and car.ctl != &"static":      # back on the lanes: back at the controls
				p.out = -1.0
			continue
		var seated: bool = car.ctl == &"" or car.ctl == &"stop"
		if not seated or U.hyp(car.x - cam.x, car.z - cam.z) > NEAR:
			a.set_shown(false)
			continue
		a.set_shown(true)
		var S: Dictionary = p.S
		var yaw := atan2(car.hx, car.hz)
		var k: float = S.x
		a.place(car.x + car.hx * k, car.y + float(S.y) + car.bob, car.z + car.hz * k, yaw)
		p.talk_t = float(p.talk_t) - dt
		if float(p.talk_t) < 0.0:      # grumbling at the traffic
			p.talking = not p.talking
			p.talk_t = 1.0 + randf() * 1.5 if p.talking else 3.0 + randf() * 6.0
			a.set_talk(p.talking)
		a.update(t, dt)
	# the seated ones: the nearest cars that have somebody in them (and everyone still climbing out)
	var list: Array = []
	for car in traffic.cars:
		if SPOT.has(car.kind) or (car.exit != null and car.exit.walker != null) or (car.ctl != &"" and car.ctl != &"stop" and car.exit == null and not car.seated_npc):
			continue
		var d := U.hyp(car.x - cam.x, car.z - cam.z)
		if (d < SEAT_NEAR or car.exit != null) and _kind_for(car) != null:
			list.append([-1.0 if car.exit != null else d, car])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for li in mini(list.size(), MAX):
		var car: CityTraffic.Car = list[li][1]
		var k := _kind_for(car)
		if k.n >= CAP:
			continue
		var sc := _scale(k, car.t)
		var ex: Exit = car.exit
		var pos: Vector3
		var turn := 0.0
		var row: float
		var look: float
		if ex != null:      # getting out
			var u := clampf(ex.t / CarPose.EXIT_LEN, 0.0, 1.0)
			var R := _exit_root(k, car, u)
			pos = R[0]
			turn = R[1]
			sc = R[2]
			row = CarPose.exit_row(u)
			look = 0.75 * smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.15, 0.5, u))      # (a look at the door before he turns to it)
		else:
			var steer := clampf(car.dyaw * 0.35, -1.0, 1.0)
			pos = _seat_root(k, car.t, sc)
			row = CarPose.seat_row(steer)
			look = steer * 0.35 + 0.18 * sin(t * 0.4 + car.id * 2.1)      # looks where he is going, glances about
		var m := _body(car) * Transform3D(Basis(Vector3.UP, PI * 0.5 + turn).scaled(Vector3(sc, sc, sc)), pos)
		var tn := _tint(car.id, k.id)
		_put(k, m, look, tn.x, tn.y, 0.0, 0.0, row, 0.0)
	for k in kinds:
		k.mm.visible_instance_count = k.n
		k.mi.visible = k.n > 0
		if k.n > 0:
			k.mm.buffer = k.buf
