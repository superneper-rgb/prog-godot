class_name FwhMachines
extends RefCounted
## FOINT WAREHOUSE (slice): the moving parts (from the 2026-11-23 level's fw_machines.gd). Platforms that move on a clock and carry whoever stands on them, belts that carry what lies on them, and the safe
## landings a fall puts you back on. The solids are World's and the pictures are the level's nodes; update() runs once a frame from the level's tick. Every machine runs on this class's own clock.

## A solid that moves along a path of time and carries a player standing on it.
class Mover:
	var solid: World.Solid
	var node: Node3D                 # its picture, built at rest and moved by the offset
	var node_rest := Vector3.ZERO
	var rest := Vector3.ZERO         # the solid's centre x, top y, centre z at rest
	var thick := 0.5                 # top - bottom
	var path: Callable               # (t: float) -> Vector3, the offset from rest
	var off := Vector3.ZERO
	var carry := true
	var on := true
	var hazard: Callable             # press: (P) -> void when it closes on the player
	var push := Vector3.ZERO         # kicker: it shoves a player it moves into, at this velocity
	var last_d := Vector3.ZERO


## A belt: what stands on its solid moves at v.
class Belt:
	var solid: World.Solid
	var v := Vector3.ZERO
	var on := true


## A safe landing: standing on it makes it where a fall puts you back.
class Pad:
	var x0 := 0.0
	var x1 := 0.0
	var z0 := 0.0
	var z1 := 0.0
	var y := 0.0
	var spawn := {}


## A round platform turning about its middle (w: radians a second); it carries whoever stands on it round with it.
class Turner:
	var solid: World.Solid           # a disc
	var node: Node3D
	var w := 0.0
	var a := 0.0


var world: World
var t := 0.0
var movers: Array[Mover] = []
var turners: Array[Turner] = []
var belts: Array[Belt] = []
var pads: Array[Pad] = []
var last_pad: Pad = null


func _init(w: World) -> void:
	world = w


## A moving solid. `node` is its picture (already built at rest); path(t) gives its offset from rest. The solid starts where the path says at t = 0.
func mover(s: World.Solid, node: Node3D, path: Callable) -> Mover:
	var m := Mover.new()
	m.solid = s
	m.node = node
	m.node_rest = node.position if node != null else Vector3.ZERO
	m.rest = Vector3(s.cx, s.top, s.cz)
	m.thick = s.top - s.bottom
	m.path = path
	movers.append(m)
	_pose(m, path.call(t), null)
	return m


func belt(s: World.Solid, v: Vector3) -> Belt:
	var bl := Belt.new()
	bl.solid = s
	bl.v = v
	belts.append(bl)
	return bl


func turner(s: World.Solid, node: Node3D, w: float) -> Turner:
	var q := Turner.new()
	q.solid = s
	q.node = node
	q.w = w
	turners.append(q)
	return q


## A safe landing x0..x1 / z0..z1 at height y; a fall comes back to `spawn` (default: its middle, facing yaw).
func pad(x0: float, x1: float, z0: float, z1: float, y: float, yaw: float, spawn: Dictionary = {}) -> Pad:
	var p := Pad.new()
	p.x0 = x0
	p.x1 = x1
	p.z0 = z0
	p.z1 = z1
	p.y = y
	p.spawn = spawn if not spawn.is_empty() else {"x": (x0 + x1) * 0.5, "y": y + 0.05, "z": (z0 + z1) * 0.5, "yaw": yaw}
	pads.append(p)
	return p


# ---- paths --------------------------------------------------------------------------------------------------------------------------------------------------------------------

## 0..1..0 over a period, holding `dwell` (a fraction of the period) at each end, eased in between.
static func swing(time: float, period: float, dwell: float, phase: float = 0.0) -> float:
	var u := fposmod(time / period + phase, 1.0)
	var travel := (1.0 - 2.0 * dwell) * 0.5
	if u < dwell * 0.5:
		return 0.0
	u -= dwell * 0.5
	if u < travel:
		return smoothstep(0.0, 1.0, u / travel)
	u -= travel
	if u < dwell:
		return 1.0
	u -= dwell
	if u < travel:
		return 1.0 - smoothstep(0.0, 1.0, u / travel)
	return 0.0


## Back and forth from offset a to offset b.
static func pingpong(a: Vector3, b: Vector3, period: float, dwell: float, phase: float = 0.0) -> Callable:
	return func(time: float) -> Vector3: return a.lerp(b, FwhMachines.swing(time, period, dwell, phase))


## Round a closed loop of offsets at `speed` m/s; `start` is the distance along the loop at t = 0.
static func loop(points: Array[Vector3], speed: float, start: float = 0.0) -> Callable:
	var lens: Array[float] = []
	var total := 0.0
	for i in points.size():
		var l := points[i].distance_to(points[(i + 1) % points.size()])
		lens.append(l)
		total += l
	return func(time: float) -> Vector3:
		var d := fposmod(start + time * speed, total)
		for i in points.size():
			if d <= lens[i]:
				return points[i].lerp(points[(i + 1) % points.size()], d / maxf(lens[i], 0.001))
			d -= lens[i]
		return points[0]


# ---- the frame ----------------------------------------------------------------------------------------------------------------------------------------------------------------

func _riding(P: Player, s: World.Solid) -> bool:
	return P != null and not P.dead and P.grounded and absf(P.y - s.top) < 0.16 and not s.off and s.top_at(P.x, P.z) != null


func _pose(m: Mover, o: Vector3, P: Player) -> void:
	var riding := m.carry and _riding(P, m.solid)
	var d := o - m.off
	m.solid.place(m.rest.x + o.x, m.rest.z + o.z)
	m.solid.set_span(m.rest.y - m.thick + o.y, m.rest.y + o.y)
	if m.node != null:
		m.node.position = m.node_rest + o
	if riding:
		P.x += d.x
		P.y += d.y
		P.z += d.z
	m.last_d = d
	m.off = o


func update(dt: float, P: Player) -> void:
	t += dt
	for m in movers:
		if not m.on:
			continue
		_pose(m, m.path.call(t), P)
		if P == null or P.dead:
			continue
		var s := m.solid
		if m.push != Vector3.ZERO and not s.off:
			# a kicker moving into him shoves him off its face
			var r := Config.radius
			if absf(P.x - s.cx) < s.hx + r and absf(P.z - s.cz) < s.hz + r and P.y < s.top - 0.05 and P.y + P.h > s.bottom and m.last_d.dot(m.push) > 0.0:
				var dir := m.push.normalized()
				if absf(dir.x) > absf(dir.z):
					P.x = s.cx + signf(dir.x) * (s.hx + r + 0.02)
				else:
					P.z = s.cz + signf(dir.z) * (s.hz + r + 0.02)
				P.vx = m.push.x
				P.vz = m.push.z
				P.vy = maxf(P.vy, 3.5)
				P.grounded = false
		if m.hazard.is_valid() and not s.off and m.last_d.y < -0.001:
			if absf(P.x - s.cx) < s.hx + 0.1 and absf(P.z - s.cz) < s.hz + 0.1 and P.y < s.bottom and P.y + P.h > s.bottom - 0.2:
				m.hazard.call(P)
	for q in turners:
		var da := q.w * dt
		q.a = fposmod(q.a + da, TAU)
		if q.node != null:
			q.node.rotation.y = q.a
		if _riding(P, q.solid):
			var rx := P.x - q.solid.cx
			var rz := P.z - q.solid.cz
			P.x = q.solid.cx + rx * cos(da) + rz * sin(da)
			P.z = q.solid.cz - rx * sin(da) + rz * cos(da)
	if P == null or P.dead:
		return
	for bl in belts:
		if bl.on and _riding(P, bl.solid):
			P.x += bl.v.x * dt
			P.z += bl.v.z * dt
	if P.grounded:
		for p in pads:
			if P.x > p.x0 and P.x < p.x1 and P.z > p.z0 and P.z < p.z1 and absf(P.y - p.y) < 0.35:
				if last_pad != p:
					last_pad = p
					world.spawn.merge(p.spawn, true)
				break


## Set every machine to the phase it has at time `at` (a checkpoint), without carrying anyone.
func sync(at: float) -> void:
	t = at
	for m in movers:
		_pose(m, m.path.call(t), null)
		m.last_d = Vector3.ZERO
