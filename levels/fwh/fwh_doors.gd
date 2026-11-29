class_name FwhDoors
extends RefCounted
## FOINT WAREHOUSE: where every attack robot comes out of, and who is out. A security shutter (robots and heavies, out of the dark behind it), a wall vent (spiders), a ceiling tube (drones), a room's way
## on (a bigger shutter, its last wave comes out of it). One with robots in it waits until he comes near, opens once, lets them out and stays open (user, 2026-11-24: never up and down). The frames are the
## baked art; here are the leaf that rolls up, its lamps, what is queued behind it and the walk out. Robots are the old warehouse's (WhActors), steered by FwhNav; heavies are FOINT's (OmHeavy).

const SND_GATE := preload("res://assets/sfx/warehouse/arena-gate.mp3")
const SND_DEPLOY := preload("res://assets/sfx/warehouse/robot-deploy.mp3")
const WALK := 3.4              # the walk out, m/s

class Door:
	var name := ""
	var kind := "shutter"            # shutter | vent | tube
	var pos := Vector3.ZERO          # the opening's bottom centre, in the room's wall plane (a tube's: the middle of its lip)
	var face := Vector3.BACK         # into the room (a tube's: down)
	var w := 4.4
	var h := 4.4
	var depth := 5.0                 # how far back the robots wait
	var exit := false
	var auto := false                # opens when he comes near, with nobody behind it
	var leaf: Node3D
	var leaf_dy := 0.0               # its picture stands this much higher than its opening (the carriage's floors: the shaft comes up to them)
	var leaf_solid: World.Solid
	var status: StandardMaterial3D   # its lamp bar
	var glow: OmniLight3D
	var open_f := 0.0
	var opened := false              # it has been opened: it stays open
	var near := 20.0                 # how close he comes before it opens
	var storey := 5.0                # ... and within how much of its height
	var queue: Array[String] = []
	var gap := 0.0                   # until the next one walks out
	var every := 1.05                # seconds between two pairs (they come out two abreast)
	var rank := 0                    # how many it has let out
	var tag := ""                    # whose wave the queue is
	var out: Array[Dictionary] = []  # walking out: {r, left, v}

var level: FwhLevel
var world: World
var navs: Array[FwhNav] = []
var doors: Array[Door] = []
var bots: Array[Robot] = []
var heavies: Array[OmHeavy] = []
var hover := 2.7                     # how high drones fly in the room he is in
var hover_floor := -INF              # what they take for the floor where there is none (an open shaft)
var force: FwhNav = null             # the one floor graph everybody uses for now (the carriage's, on its ride)


func _init(p_level: FwhLevel, w: World) -> void:
	level = p_level
	world = w


## o: {w, h, depth, exit, auto, near: how close he comes before it opens, storey: within how much of its height, kind, every, solid: false, dy}
func door(nm: String, pos: Vector3, face: Vector3, parent: Node3D, o: Dictionary = {}) -> Door:
	var d := Door.new()
	d.name = nm
	d.kind = o.get("kind", "shutter")
	d.pos = pos
	d.face = face.normalized()
	d.w = o.get("w", 2.4 if d.kind == "vent" else 4.4)
	d.h = o.get("h", 1.3 if d.kind == "vent" else 4.4)
	d.depth = o.get("depth", 3.2 if d.kind == "vent" else 5.0)
	d.exit = o.get("exit", false)
	d.auto = o.get("auto", false)
	d.near = o.get("near", 20.0)
	d.storey = o.get("storey", 5.0)
	d.every = o.get("every", 1.05)
	d.leaf_dy = o.get("dy", 0.0)
	doors.append(d)
	var up := Vector3(0.0, d.leaf_dy, 0.0)
	if d.kind == "tube":
		d.glow = level.lamp(pos + up + Vector3(0.0, -0.6, 0.0), Color(1.0, 0.25, 0.1), 0.0, 9.0, parent)
		return d
	d.leaf = Node3D.new()
	d.leaf.name = "Leaf_" + nm
	d.leaf.position = pos + up + Vector3(0.0, d.h, 0.0) - d.face * (0.18 if d.kind == "vent" else 0.32)
	d.leaf.rotation.y = atan2(d.face.x, d.face.z)
	parent.add_child(d.leaf)
	level.art.model("leaf_vent" if d.kind == "vent" else ("leaf_exit" if d.exit else "leaf_sec"), d.leaf)
	d.status = StandardMaterial3D.new()
	d.status.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bar := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(d.w * 0.5, 0.16 if d.kind == "shutter" else 0.08, 0.08)
	bar.mesh = bb
	bar.material_override = d.status
	bar.position = pos + up + (Vector3(0.0, d.h + 0.2, 0.0) + d.face * 0.78 if d.kind == "shutter" else Vector3(0.0, d.h + 0.16, 0.0) + d.face * 0.3)
	bar.rotation.y = d.leaf.rotation.y
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(bar)
	d.glow = level.lamp(pos + up + Vector3(0.0, d.h * 0.6, 0.0) + d.face * 1.6, Color(1.0, 0.3, 0.1), 0.0, 9.0 if d.kind == "shutter" else 5.0, parent)
	if o.get("solid", true):
		var r := Vector3.UP.cross(d.face)
		var c := pos - d.face * (0.18 if d.kind == "vent" else 0.32)
		var ex := absf(r.x) * d.w * 0.5 + absf(d.face.x) * 0.14
		var ez := absf(r.z) * d.w * 0.5 + absf(d.face.z) * 0.14
		d.leaf_solid = world.add({"kind": "box", "cx": c.x, "cz": c.z, "hx": ex, "hz": ez, "bottom": pos.y, "top": pos.y + d.h, "tag": "door"})
	return d


## For the nav graphs: the leaves out of the way while they are built.
func set_leaves(off: bool) -> void:
	for d in doors:
		if d.leaf_solid != null:
			d.leaf_solid.set_off(off)


func nav_at(p: Vector3) -> FwhNav:
	if force != null:
		return force
	for n in navs:
		if n.has(p):
			return n
	return navs[0] if not navs.is_empty() else null


## Robots behind a door: it opens when he comes near.
func send(d: Door, kinds: Array, tag: String = "", delay: float = 0.6) -> void:
	for k: Variant in kinds:
		d.queue.append(String(k))
	d.tag = tag
	d.gap = delay
	d.rank = 0


## How many of this wave are still to come or alive (out: only those already let out).
func left(tag: String, out: bool = false) -> int:
	var n := 0
	for d in doors:
		if d.tag == tag and (d.opened or not out):
			n += d.queue.size()
	for r in bots:
		if not r.dead and not r.gone and String(r.get_meta(&"wave", "")) == tag:
			n += 1
	return n


## Everyone this level spawned goes; the doors stay as they are.
func drop_bots() -> void:
	for r in bots:
		Game.despawn_enemy(r)
	bots.clear()
	for h in heavies:
		h.dispose()
	heavies.clear()
	for d in doors:
		d.out.clear()
		d.queue.clear()


## ... and every door shut (a checkpoint).
func clear() -> void:
	drop_bots()
	for d in doors:
		d.gap = 0.0
		d.opened = false
		d.open_f = 0.0
		d.tag = ""


## A robot straight into the world (a worker already at its job, or one behind a door). kind: robot, drone, spider, gun (FOINT's gun heavy), or a worker's.
func spawn(kind: String, at: Vector3, yaw: float, o: Dictionary = {}) -> Robot:
	var spec := {"no_respawn": true}
	match kind:
		"robot", "gun", "ram":
			spec["kind"] = "wh_robot"
		"drone":
			spec["kind"] = "wh_drone"
		"spider":
			spec["kind"] = "wh_spider"
		_:
			spec["kind"] = kind
	spec.merge(o, true)
	var r: Robot = Game.spawn_enemy({"x": at.x, "y": at.y, "z": at.z, "yaw": yaw}, spec)
	if r == null:
		return null
	var nv := nav_at(at)
	if r is WhActors.Bot:
		(r as WhActors.Bot).setup("robot", nv)
	elif r is WhActors.Spider:
		(r as WhActors.Spider).setup("spider", nv)
	elif r is WhActors.Flyer:
		var f := r as WhActors.Flyer
		f.setup("drone", nv)
		f.hover = hover + randf_range(-0.5, 0.7)
		f.calls = Drone.DRONE.call_max          # nobody is called in: every robot here comes out of a door
		f.warehouse_hover_floor = hover_floor
		f.y = at.y
	if kind == "gun":
		heavies.append(OmHeavy.install(r, "suppression", level))
		r.name = "FOINT GUN HEAVY"
	elif kind == "ram":
		heavies.append(OmHeavy.install(r, "assault", level))
		r.name = "FOINT RAM HEAVY"
	bots.append(r)
	return r


## Still walking (or dropping) out of a door.
static func arriving(r: Robot) -> bool:
	return bool(r.get(&"factory_arrival")) if r is WhActors.Bot or r is WhActors.Spider or r is WhActors.Flyer else false


static func set_arriving(r: Robot, on: bool, speed: float = WALK, face: Vector3 = Vector3.ZERO) -> void:
	if r is WhActors.Bot or r is WhActors.Spider or r is WhActors.Flyer:
		r.set(&"factory_arrival", on)
		r.set(&"factory_arrival_speed", speed)
		r.set(&"arrival_nx", face.x)
		r.set(&"arrival_nz", face.z)


func update(dt: float, P: Player) -> void:
	for d in doors:
		_tick(d, dt, P)
	for h in heavies:
		h.tick(dt, P)
	# security never gives up: one that has lost him is told where he is again (a worker still at work is left alone)
	if P == null or P.dead:
		return
	for r in bots:
		if r.dead or r.gone or r.get(&"working") == true or arriving(r):
			continue
		if r.state == &"search" or r.state == &"return" or (r.state == &"idle" and not (r is WorkerBot)):
			r._know(P.x, P.z)
			r.seen_t = 0.0
			r.set_(&"pursue")


static func close_to(d: Door, P: Player) -> bool:
	return P != null and not P.dead and (d.kind == "tube" or absf(P.y - d.pos.y) < d.storey) and U.hyp(P.x - d.pos.x, P.z - d.pos.z) < d.near


func _tick(d: Door, dt: float, P: Player) -> void:
	if not d.opened and d.near > 0.0 and (d.auto or not d.queue.is_empty()) and close_to(d, P):
		d.opened = true
	if d.opened:
		d.gap = maxf(0.0, d.gap - dt)
	var letting := d.opened and (not d.queue.is_empty() or not d.out.is_empty())
	var pulse := 0.5 + 0.5 * sin(Game.time * 16.0)
	if d.kind == "tube":
		d.open_f = 1.0 if d.opened else 0.0
		d.glow.light_energy = 2.6 * pulse if letting else 0.0
	else:
		var was := d.open_f
		if d.opened:
			d.open_f = move_toward(d.open_f, 1.0, dt / (2.0 if d.exit else (0.5 if d.kind == "vent" else 1.0)))
		elif d.open_f > 0.0:      # (shut again: the Yard's lockdown closes the way back for the Foreman fight)
			d.open_f = move_toward(d.open_f, 0.0, dt / 1.2)
			if d.open_f == 0.0 and Game.sfx != null:
				Game.sfx.clip_at(SND_GATE, d.pos.x, d.pos.y + d.h * 0.5, d.pos.z, {"gain": 1.2, "range": 50.0, "rate": 0.7})
		if was == 0.0 and d.open_f > 0.0 and Game.sfx != null:
			Game.sfx.clip_at(SND_GATE, d.pos.x, d.pos.y + d.h * 0.5, d.pos.z, {"gain": 1.0 if d.kind == "shutter" else 0.5, "range": 50.0, "rate": 0.82 if d.exit else (1.5 if d.kind == "vent" else 1.0)})
		var rise := d.open_f * (d.h - (0.3 if d.kind == "shutter" else 0.1))
		d.leaf.position.y = d.pos.y + d.h + rise + d.leaf_dy
		if d.leaf_solid != null:
			d.leaf_solid.set_span(d.pos.y + rise, d.pos.y + d.h + 0.4)
			d.leaf_solid.set_off(d.open_f > 0.5)
		if d.exit:
			d.status.albedo_color = Color(0.1, 0.85, 0.95) if d.open_f > 0.0 else Color(0.95, 0.07, 0.04)
			d.glow.light_color = Color(0.4, 0.95, 1.0) if d.open_f > 0.0 else Color(1.0, 0.15, 0.08)
			d.glow.light_energy = 2.6 * d.open_f + 0.4
		else:
			d.status.albedo_color = Color(1.0, 0.3, 0.05) * (0.25 + 0.85 * pulse) if letting else Color(0.3, 0.05, 0.03)
			d.glow.light_energy = 2.4 * pulse if letting else 0.0
	# out they come, one at a time, from the dark at the back
	if d.open_f >= 0.75 and not d.queue.is_empty() and d.gap <= 0.0:
		_let_out(d)
	for i in range(d.out.size() - 1, -1, -1):
		var a: Dictionary = d.out[i]
		var r: Robot = a.r
		if r.dead or r.gone:
			_release(r)
			d.out.remove_at(i)
			continue
		var step := float(a.v) * dt
		if d.kind == "tube":
			r.y -= step
		else:
			r.x += d.face.x * step
			r.z += d.face.z * step
			r.yaw = atan2(d.face.x, d.face.z)
			var g := world.ground_height(r.x, r.z, 0.4, r.y + 0.6)
			if g > -INF:
				r.y = g
		a.left = float(a.left) - step
		if float(a.left) <= 0.0:
			_release(r)
			d.out.remove_at(i)


func _let_out(d: Door) -> void:
	var kind: String = d.queue.pop_front()
	var at := d.pos
	var speed := WALK
	var way := d.depth + 2.2 + randf() * 1.6
	if d.kind == "tube":
		var a := TAU * float(d.out.size()) / 3.0 + randf()
		at += Vector3(0.45 * cos(a), 3.0, 0.45 * sin(a))
		speed = 7.0
		way = 5.2 + randf() * 2.0
	else:
		var right := Vector3.UP.cross(d.face)
		var lanes := maxi(2, int(d.w / 1.9))
		var lane := (float(d.rank % lanes) - float(lanes - 1) * 0.5) * minf(1.9, d.w * 0.8 / float(lanes))
		if kind == "gun" or kind == "ram":
			lane = 0.0
		at += right * lane - d.face * d.depth
		if kind == "spider":
			speed = 5.0
			way = d.depth + 1.6
		elif kind == "gun" or kind == "ram":
			speed = 2.6
	var r := spawn(kind, at, atan2(d.face.x, d.face.z) if d.kind != "tube" else randf() * TAU)
	if r != null:
		r.set_meta(&"wave", d.tag)
		set_arriving(r, true, speed if d.kind != "tube" else 0.0, d.face if d.kind != "tube" else Vector3.ZERO)
		d.out.append({"r": r, "left": way, "v": speed})
		if Game.sfx != null:
			Game.sfx.clip_at(SND_DEPLOY, at.x, at.y + 1.0, at.z, {"gain": 0.6, "range": 30.0, "rate": 1.4 if kind == "spider" or kind == "drone" else (0.75 if kind == "gun" or kind == "ram" else 1.0)})
	# two abreast: a file of them is a queue to shoot down (the second of a pair a frame later, so no frame makes two)
	d.rank += 1
	var pair := d.rank % 2 == 1 and not d.queue.is_empty() and d.queue[0] == kind and (kind == "robot" or kind == "spider")
	d.gap = 0.0 if pair else d.every * (0.6 if kind == "spider" else (1.6 if kind == "drone" else 1.0))


func _release(r: Robot) -> void:
	set_arriving(r, false)
	r.shot_cd = minf(r.shot_cd, randf_range(0.1, 1.5))      # it comes out ready
	var P := Game.player
	if P != null and not r.dead:
		r._know(P.x, P.z)
		r.seen_t = 0.0
		r.set_(&"pursue")
