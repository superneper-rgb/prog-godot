class_name FwSecurity
extends RefCounted
## FOINT WAREHOUSE's security (new 2026-11-23): the doors the attack robots come out of, the lockdowns that send them, and everything the level spawns. The user's rule: no attack robot is
## spawned in place; every one walks, flies or crawls out of a real opening. A door is a roll-up shutter in a lit alcove (robots, enforcers, mechs), a ceiling hatch (drones) or a low wall
## vent (spiders). Told to send a group, it opens with its beacon turning and a horn, the group steps out of the dark one at a time, and it rolls shut behind them.
## A Lockdown runs one room: it sends wave after wave as the last one thins out and is done when the last of the last wave is down. The worker robots are spawned here too, at work.

const HEAVY := {
	"guard": {"variant": "assault", "scale": 1.3, "hp": 150.0, "r": 0.72, "name": "SECURITY ENFORCER", "fan": 3},
	"mech": {"variant": "elite", "scale": 1.6, "hp": 320.0, "r": 0.9, "name": "SECURITY MECH", "fan": 5},
}
const FAN_SPREAD := 0.12
const SND_GATE := preload("res://assets/sfx/warehouse/arena-gate.mp3")

class Door:
	var kind := "shutter"            # shutter | hatch | vent
	var pos := Vector3.ZERO          # the opening's bottom centre in the wall plane (hatch: its centre in the ceiling)
	var face := Vector3.FORWARD      # into the room (hatch: down)
	var right := Vector3.RIGHT
	var w := 4.0
	var h := 4.4
	var depth := 5.0
	var leaf: Node3D
	var leaf_solid: World.Solid
	var beacon: Node3D
	var beacon_light: OmniLight3D
	var status: StandardMaterial3D
	var open_f := 0.0
	var queue: Array[Dictionary] = []
	var gap := 0.0
	var hold := 0.0
	var exit := false                # a room's way on: no alcove, red while locked, green once open, no beacon


class Lockdown:
	var waves: Array = []            # each wave: Array of [door, Array of kinds]
	var wave := -1
	var alive: Array[Robot] = []
	var running := false
	var done := false
	var thin := 2                    # the next wave comes when this few or fewer are left
	var wave_t := 0.0
	var camp := 40.0                 # ... or when a wave has lasted this long
	var first_delay := 1.5


var kit: FwKit
var world: World
var level: Node3D
var doors: Array[Door] = []
var spawned: Array[Robot] = []
var lockdowns: Array[Lockdown] = []
var _hunt_t := 0.0


func _init(k: FwKit) -> void:
	kit = k
	world = k.world
	level = k.level


# ---- spawning ----------------------------------------------------------------------------------------------------------------------------------------------------------------

## One enemy of `kind` (robot, drone, spider, guard, mech, or a worker: worker_jack / worker_punch / worker_bumper) at `at`, facing yaw. o goes to Game.spawn_enemy (a worker's `work`).
func spawn(kind: String, at: Vector3, yaw: float, o: Dictionary = {}) -> Robot:
	var spec := {"no_respawn": true}
	if kind == "drone":
		spec["drone"] = true
	elif kind == "spider":
		spec["kind"] = "spider"
	elif kind.begins_with("worker"):
		if not Game.can_spawn_kind(kind):
			kind = "robot"      # (the worker robots are being built in parallel: until they are registered a robot stands in)
		else:
			spec["kind"] = kind
	spec.merge(o, true)
	var r: Robot = Game.spawn_enemy({"x": at.x, "y": at.y, "z": at.z, "yaw": yaw}, spec)
	if r == null:
		return null
	if HEAVY.has(kind):
		var hv: Dictionary = HEAVY[kind]
		r.heavy = true
		r.heavy_kind = hv.variant
		Game.enemy_views.redress(r)      # (spawned as a FOINT UNIT a moment ago: a heavy still wears the old BREAKER art, RobotView)
		r.visual_scale = hv.scale
		r.max = hv.hp
		r.hp = hv.hp
		r.r = hv.r
		r.h = 2.05 * float(hv.scale)
		r.name = hv.name
		r.set_meta(&"fan", hv.fan)
	spawned.append(r)
	return r


## Wake one robot and send it toward a point (and the player beyond it).
static func alert(r: Robot, tx: float, tz: float) -> void:
	r._know(tx, tz)
	r.seen_t = 0.0
	r.set_(&"alert")


## The enemies' fire hook while this level runs: an enforcer or a mech fires a fan of slow bolts instead of one.
func fire_hook(r: Robot, x: float, y: float, z: float, dx: float, dy: float, dz: float, o: Dictionary) -> bool:
	if r.drone or not o.is_empty() or not r.has_meta(&"fan"):
		return false
	var rays := int(r.get_meta(&"fan"))
	for i in rays:
		var a := (float(i) - float(rays - 1) * 0.5) * FAN_SPREAD
		var c := cos(a)
		var s := sin(a)
		Game.combat.enemies.fire(r, x, y, z, dx * c + dz * s, dy, dz * c - dx * s, {"speed": 13.0, "dmg": 4.0, "r": 0.16})
	return true


## Every enemy this level made goes (a retry, a checkpoint, leaving).
func clear() -> void:
	for r in spawned:
		Game.despawn_enemy(r)
	spawned.clear()
	for d in doors:
		d.queue.clear()
		d.hold = 0.0
	for L in lockdowns:
		L.alive.clear()


# ---- doors -------------------------------------------------------------------------------------------------------------------------------------------------------------------

## A security door. kind "shutter": `pos` is the opening's bottom centre in the room's wall plane, `face` points into the room; the section leaves the wall open (w x h) there.
## "vent": a low duct opening (1.6 x 1.1). "hatch": a square in a ceiling at pos (its underside), dropping drones. o: {w, h, depth, label}
func door(kind: String, pos: Vector3, face: Vector3, o: Dictionary = {}) -> Door:
	var d := Door.new()
	d.kind = kind
	d.pos = pos
	d.face = face.normalized()
	d.w = o.get("w", 4.2 if kind == "shutter" else (1.7 if kind == "vent" else 2.6))
	d.h = o.get("h", 4.4 if kind == "shutter" else 1.15)
	d.depth = o.get("depth", 5.0 if kind == "shutter" else 2.6)
	match kind:
		"shutter", "vent":
			_build_wall_door(d, o)
		"hatch":
			_build_hatch(d)
	doors.append(d)
	return d


func _build_wall_door(d: Door, o: Dictionary) -> void:
	var f := d.face
	var r := Vector3.UP.cross(f).normalized()
	d.right = r
	var bas := Basis(r, Vector3.UP, f)
	var xf := Transform3D(bas, d.pos)
	var hw := d.w * 0.5
	var big := d.kind == "shutter"
	d.exit = o.get("exit", false)
	var wall_t := 0.3
	var D := d.depth
	# the alcove: walls, ceiling, a back wall in the dark, a floor that matches the room's (an exit has none: its way on is built by the next section)
	for s: float in ([] if d.exit else [-1.0, 1.0]):
		kit.obbox("p_dark", xf * Transform3D(Basis.IDENTITY, Vector3(s * (hw + wall_t * 0.5), (d.h + 0.4) * 0.5, -D * 0.5)), Vector3(wall_t * 0.5, (d.h + 0.4) * 0.5, D * 0.5), 0.0)
		var wa := xf * Vector3(s * (hw + wall_t * 0.5), 0.0, -D * 0.5)
		_solid_box(wa, bas, Vector3(wall_t * 0.5, 0.0, D * 0.5), d.pos.y, d.pos.y + d.h + 0.4)
	if not d.exit:
		_alcove(d, xf, bas, hw, wall_t, D)
	_frame(d, xf, bas, hw, big, o)


func _alcove(d: Door, xf: Transform3D, bas: Basis, hw: float, wall_t: float, D: float) -> void:
	kit.obbox("p_dark", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, d.h + 0.4 + 0.15, -D * 0.5)), Vector3(hw + wall_t, 0.15, D * 0.5), 0.0)
	kit.obbox("void", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, (d.h + 0.4) * 0.5, -D + 0.1)), Vector3(hw, (d.h + 0.4) * 0.5, 0.1), 0.0)
	_solid_box(xf * Vector3(0.0, 0.0, -D + 0.1), bas, Vector3(hw + wall_t, 0.0, 0.15), d.pos.y, d.pos.y + d.h + 0.6)
	kit.obbox("floor", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.05, -D * 0.5)), Vector3(hw, 0.05, D * 0.5), 0.0)
	kit.solid(minf((xf * Vector3(-hw, 0, -D)).x, (xf * Vector3(hw, 0, 0)).x), maxf((xf * Vector3(-hw, 0, -D)).x, (xf * Vector3(hw, 0, 0)).x), d.pos.y - 0.4, d.pos.y,
		minf((xf * Vector3(-hw, 0, -D)).z, (xf * Vector3(hw, 0, 0)).z), maxf((xf * Vector3(-hw, 0, -D)).z, (xf * Vector3(hw, 0, 0)).z), "floor")
	# red work lamps deep inside: what you see of them before the door opens is a glow under the leaf
	kit.lamp("cage", xf * Vector3(-hw + 0.1, d.h * 0.7, -D * 0.6), "red", {"face": d.right, "energy": 0.9, "reach": 6.0})


func _frame(d: Door, xf: Transform3D, bas: Basis, hw: float, big: bool, o: Dictionary) -> void:
	var f := d.face
	# the frame: hazard-painted jambs, a header with the roll drum, the status lamp
	var jw := 0.42 if big else 0.2
	for s: float in [-1.0, 1.0]:
		kit.obbox("hazard", xf * Transform3D(Basis.IDENTITY, Vector3(s * (hw + jw * 0.5), (d.h + 0.5) * 0.5, 0.12)), Vector3(jw * 0.5, (d.h + 0.5) * 0.5, 0.2), 0.03)
	kit.obbox("p_dark", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, d.h + 0.25 + (0.45 if big else 0.15), 0.08)), Vector3(hw + jw, 0.25 + (0.45 if big else 0.15), 0.22), 0.03)
	if big:
		kit.b.ocyl("p_grey", xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.0, d.h + 0.55, -0.35)), 0.42, hw, 16, true, 1.0, 0.0)
	d.status = StandardMaterial3D.new()
	d.status.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	d.status.albedo_color = Color(0.25, 0.05, 0.04)
	var st := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.9 if big else 0.4, 0.14, 0.06)
	st.mesh = sm
	st.material_override = d.status
	st.position = xf * Vector3(0.0, d.h + (0.62 if big else 0.32), 0.33)
	st.rotation = bas.get_euler()
	level.add_child(st)
	if o.has("label"):
		kit.sign(String(o.label), xf * Vector3(0.0, d.h + (1.25 if big else 0.55), 0.31), atan2(f.x, f.z), 0.34 if big else 0.18, Color(0.95, 0.8, 0.3), "")
	# the leaf: hangs from the drum and rolls up into it (its node's scale.y shrinks to the top)
	d.leaf = Node3D.new()
	d.leaf.position = xf * Vector3(0.0, d.h, 0.0)
	d.leaf.basis = bas
	level.add_child(d.leaf)
	var lb := kit.builder()
	if big:
		kit.obbox("shutter", Transform3D(Basis.IDENTITY, Vector3(0.0, -d.h * 0.5, -0.1)), Vector3(hw, d.h * 0.5, 0.05), 0.0, lb)
		kit.obbox("hazard", Transform3D(Basis.IDENTITY, Vector3(0.0, -d.h + 0.12, -0.08)), Vector3(hw, 0.12, 0.08), 0.02, lb)
	else:
		for i in 6:
			var y := -0.1 - float(i) * (d.h - 0.15) / 5.0
			kit.obbox("p_grey", Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(0.0, y, -0.06)), Vector3(hw, 0.025, 0.07), 0.0, lb)
		kit.obbox("p_dark", Transform3D(Basis.IDENTITY, Vector3(0.0, -d.h * 0.5, -0.12)), Vector3(hw, d.h * 0.5, 0.02), 0.0, lb)
	lb.commit(d.leaf)
	var c := xf * Vector3(0.0, 0.0, -0.1)
	d.leaf_solid = _solid_box(c, bas, Vector3(hw, 0.0, 0.12), d.pos.y, d.pos.y + d.h)
	if big and not d.exit:
		_beacon(d, xf * Vector3(hw + jw * 0.5, d.h + 1.05, 0.15))


func _build_hatch(d: Door) -> void:
	var c := d.pos
	var hw := d.w * 0.5
	# the recess above the ceiling, a dark box with a red lamp; the two leaves slide apart
	kit.bbox("p_dark", c.x - hw - 0.3, c.x + hw + 0.3, c.y + 2.2, c.y + 2.5, c.z - hw - 0.3, c.z + hw + 0.3, 0.0, false)
	for s: float in [-1.0, 1.0]:
		kit.bbox("p_dark", c.x - hw - 0.3, c.x + hw + 0.3, c.y, c.y + 2.2, c.z + s * (hw + 0.15) - 0.15, c.z + s * (hw + 0.15) + 0.15, 0.0, false)
		kit.bbox("p_dark", c.x + s * (hw + 0.15) - 0.15, c.x + s * (hw + 0.15) + 0.15, c.y, c.y + 2.2, c.z - hw, c.z + hw, 0.0, false)
	kit.bbox("hazard", c.x - hw - 0.35, c.x + hw + 0.35, c.y - 0.12, c.y, c.z - hw - 0.35, c.z - hw, 0.02, false)
	kit.bbox("hazard", c.x - hw - 0.35, c.x + hw + 0.35, c.y - 0.12, c.y, c.z + hw, c.z + hw + 0.35, 0.02, false)
	kit.lamp("cage", c + Vector3(0.0, 1.6, -hw + 0.1), "red", {"face": Vector3.BACK, "energy": 0.8, "reach": 5.0})
	d.leaf = Node3D.new()
	d.leaf.position = c
	level.add_child(d.leaf)
	var lb := kit.builder()
	for s: float in [-1.0, 1.0]:
		kit.obbox("p_grey", Transform3D(Basis.IDENTITY, Vector3(s * hw * 0.5, -0.06, 0.0)), Vector3(hw * 0.5 - 0.02, 0.05, hw), 0.02, lb)
	lb.commit(d.leaf)
	_beacon(d, c + Vector3(hw + 0.6, -0.2, 0.0))


## An amber beacon that turns while its door works: a cage, a lamp, a light that sweeps with it
func _beacon(d: Door, at: Vector3) -> void:
	kit.bbox("p_dark", at.x - 0.14, at.x + 0.14, at.y - 0.12, at.y, at.z - 0.14, at.z + 0.14, 0.02, false)
	d.beacon = Node3D.new()
	d.beacon.position = at + Vector3(0.0, 0.12, 0.0)
	level.add_child(d.beacon)
	var lb := kit.builder()
	lb.ocyl("g_amber", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), 0.1, 0.11, 10, true)
	kit.obbox("black", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.0)), Vector3(0.11, 0.1, 0.02), 0.0, lb)
	lb.commit(d.beacon)
	d.beacon.visible = false
	d.beacon_light = kit.light(at + Vector3(0.0, 0.1, 0.0), "amber", 0.0, 11.0)


## A box collider centred at c (y ignored) in the frame `bas`, half size h (x, z), from y0 to y1.
func _solid_box(c: Vector3, bas: Basis, h: Vector3, y0: float, y1: float) -> World.Solid:
	var ex := (bas.x * h.x).abs() + (bas.z * h.z).abs()
	return world.add({"kind": "box", "cx": c.x, "cz": c.z, "hx": ex.x, "hz": ex.z, "bottom": y0, "top": y1, "tag": "door"})


## Send a group out of a door: kinds in order (a worker kind too). o: {hold: seconds it stays open after}
func send(d: Door, kinds: Array, o: Dictionary = {}) -> void:
	for k: Variant in kinds:
		d.queue.append({"kind": String(k)})
	d.hold = maxf(d.hold, float(o.get("hold", 2.5)))
	d.gap = minf(d.gap, 0.0) + 0.6       # the horn sounds first, then the leaf moves


func busy(d: Door) -> bool:
	return not d.queue.is_empty() or d.open_f > 0.02


# ---- lockdowns ---------------------------------------------------------------------------------------------------------------------------------------------------------------

## A room's waves: each wave is an Array of [door, kinds]. thin: the next wave comes when this few are left.
func lockdown(waves: Array, thin: int = 2) -> Lockdown:
	var L := Lockdown.new()
	L.waves = waves
	L.thin = thin
	lockdowns.append(L)
	return L


func start(L: Lockdown) -> void:
	L.running = true
	L.done = false
	L.wave = -1
	L.wave_t = -L.first_delay
	L.alive.clear()


func stop(L: Lockdown) -> void:
	L.running = false


func left(L: Lockdown) -> int:
	var n := 0
	for r in L.alive:
		if not r.dead and not r.gone:
			n += 1
	return n


func _send_wave(L: Lockdown) -> void:
	L.wave += 1
	L.wave_t = 0.0
	for g: Array in L.waves[L.wave]:
		var d: Door = g[0]
		var kinds: Array = g[1]
		for k: Variant in kinds:
			d.queue.append({"kind": String(k), "lock": L})
		d.hold = maxf(d.hold, 2.5)
		d.gap = 0.6


# ---- the frame ---------------------------------------------------------------------------------------------------------------------------------------------------------------

func update(dt: float, P: Player) -> void:
	# security never gives up and walks home: one that has lost him is told where he is again (a worker still at work is left alone)
	_hunt_t -= dt
	if _hunt_t <= 0.0 and P != null and not P.dead:
		_hunt_t = 1.2
		for r in spawned:
			if r.dead or r.gone or r.get(&"working") == true:
				continue
			if r.state == &"search" or r.state == &"return" or r.state == &"idle":
				alert(r, P.x, P.z)
	for L in lockdowns:
		if not L.running or L.done:
			continue
		L.wave_t += dt
		var queued := false
		for d in doors:
			for q: Dictionary in d.queue:
				if q.get("lock") == L:
					queued = true
		if L.wave_t < 0.0 or queued:
			continue
		var n := left(L)
		if L.wave + 1 < L.waves.size():
			if L.wave < 0 or n <= L.thin or L.wave_t > L.camp:
				_send_wave(L)
		elif n == 0:
			L.done = true
	for d in doors:
		_door_tick(d, dt, P)


func _door_tick(d: Door, dt: float, P: Player) -> void:
	var want := not d.queue.is_empty() or d.hold > 0.0
	if d.queue.is_empty():
		d.hold = maxf(0.0, d.hold - dt)
	d.gap = maxf(0.0, d.gap - dt)
	var speed := 1.0 / (2.6 if d.exit else (1.4 if d.kind == "shutter" else 0.6))
	var target := 1.0 if want and d.gap <= 0.3 else 0.0
	var was := d.open_f
	d.open_f = move_toward(d.open_f, target, dt * speed)
	if was == 0.0 and d.open_f > 0.0 and Game.sfx != null:
		Game.sfx.clip_at(SND_GATE, d.pos.x, d.pos.y + 2.0, d.pos.z, {"gain": 0.9 if d.kind == "shutter" else 0.5, "range": 45.0, "rate": 1.0 if d.kind == "shutter" else 1.5})
	# the leaf
	if d.leaf != null:
		match d.kind:
			"shutter":
				d.leaf.scale = Vector3(1.0, maxf(0.03, 1.0 - d.open_f), 1.0)
			"vent":
				d.leaf.rotation = Vector3.ZERO
				d.leaf.basis = Basis(d.right, Vector3.UP, d.face) * Basis(Vector3.RIGHT, -d.open_f * 1.45)
			"hatch":
				d.leaf.scale = Vector3(maxf(0.04, 1.0 - d.open_f), 1.0, 1.0)
	if d.leaf_solid != null:
		d.leaf_solid.set_off(d.open_f > 0.55)
	var working := want or d.open_f > 0.0
	if d.beacon != null:
		d.beacon.visible = working
		if working:
			d.beacon.rotation.y += dt * 7.0
	if d.beacon_light != null:
		d.beacon_light.light_energy = (1.6 * FwKit.LIGHT_GAIN * (0.55 + 0.45 * sin(Game.time * 14.0))) if working else 0.0
	if d.status != null:
		if d.exit:
			d.status.albedo_color = Color(0.2, 1.0, 0.35) if d.open_f > 0.0 else Color(1.0, 0.1, 0.06)
		else:
			d.status.albedo_color = Color(1.0, 0.55, 0.1) if working else Color(0.25, 0.05, 0.04)
	# out they come, one at a time, from the dark at the back
	if d.open_f >= 0.85 and not d.queue.is_empty() and d.gap <= 0.0:
		var q: Dictionary = d.queue.pop_front()
		var kind: String = q.kind
		var at: Vector3
		var aim: Vector3
		var lat := randf_range(-0.6, 0.6) * (d.w * 0.25)
		if d.kind == "hatch":
			at = d.pos + Vector3(lat, 1.2, randf_range(-0.4, 0.4))
			aim = d.pos + Vector3(lat * 3.0, -3.0, 3.0)
		else:
			at = d.pos - d.face * (d.depth - 1.2) + d.right * lat
			aim = d.pos + d.face * 5.0 + d.right * (lat * 3.0)
		var r := spawn(kind, at, atan2(d.face.x, d.face.z))
		if r != null:
			alert(r, aim.x, aim.z)
			var L: Variant = q.get("lock")
			if L is Lockdown:
				(L as Lockdown).alive.append(r)
		d.gap = 0.75 if d.kind == "shutter" else 0.55
