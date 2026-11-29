class_name WhNav
extends RefCounted
## Small multi-floor graph for robots over several floors (JS levels/warehouse/navigation.js; the old warehouse, fwh and schleed_range use it). Since 2026-11-24 routes are searched natively (AStar3D) and in three versions, two of them with made-up slow spots, so that robots with the same way to go do not all take the same one; who stands where is the squad's (enemies/robot_squad.gd). The stock AI still steers, attacks and separates. ENGINE DIFFERENCE: the JS re-queries the world for this graph at load; with Jolt that is ~35 000 calls, so it is built at load once and kept in packed arrays.

const STEP := 2
## The graph is the same on every load of the same colliders, and building it took 6.8 s of every warehouse entry (2026-11-22). It is kept in user://cache, under a
## key made of the collider files and BOUNDS: a re-export or a bounds change builds it again on its own. Bump CACHE_VERSION when the way it is built changes.
const CACHE_VERSION := 1
const CACHE_PATH := "user://cache/wh_nav.bin"

var world: World
var nx := PackedFloat32Array()
var ny := PackedFloat32Array()
var nz := PackedFloat32Array()
var cells: Dictionary = {}             # "x,z" -> PackedInt32Array of nodes
var edges: Array[PackedInt32Array] = []
var lane_serial := 0
var _ways: Array[AStar3D] = []

const WAYS := 3


func _init(w: World, level_dir: String = "") -> void:
	world = w
	var key := _cache_key(level_dir, world.solids.size())
	if key == "" or not _load_cache(key):
		_build()
		if key != "":
			_save_cache(key)
	_make_ways()


## What the graph is built from: the level's collider files (by content), the solids in the World and the bounds it walks
static func _cache_key(level_dir: String, solids: int) -> String:
	if level_dir == "" or not FileAccess.file_exists(level_dir + "colliders.json"):
		return ""
	var parts := ["v%d" % CACHE_VERSION, str(WhData.BOUNDS), str(STEP), "solids %d" % solids]      # (the count: a level script that adds or leaves out a solid changes it)
	for f in DirAccess.get_files_at(level_dir):
		if f == "colliders.json" or (f.ends_with(".bin") and f != "instances.bin" and f != "life.bin"):
			parts.append(f + ":" + FileAccess.get_md5(level_dir + f))
	return "|".join(parts)


func _load_cache(key: String) -> bool:
	var f := FileAccess.open(CACHE_PATH, FileAccess.READ)
	if f == null:
		return false
	var d: Variant = f.get_var()
	if not (d is Array) or (d as Array).size() != 6 or d[0] != key:
		return false
	nx = d[1]
	ny = d[2]
	nz = d[3]
	var at: PackedInt32Array = d[4]
	var flat: PackedInt32Array = d[5]
	if ny.size() != nx.size() or nz.size() != nx.size() or at.size() != nx.size() + 1:
		return false
	for n in nx.size():
		var k := "%d,%d" % [int(nx[n]), int(nz[n])]
		var c: PackedInt32Array = cells.get(k, PackedInt32Array())
		c.append(n)
		cells[k] = c
	edges.resize(nx.size())
	for n in nx.size():
		edges[n] = flat.slice(at[n], at[n + 1])
	return true


func _save_cache(key: String) -> void:
	DirAccess.make_dir_recursive_absolute("user://cache")
	var at := PackedInt32Array([0])
	var flat := PackedInt32Array()
	for e in edges:
		flat.append_array(e)
		at.append(flat.size())
	var f := FileAccess.open(CACHE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_var([key, nx, ny, nz, at, flat])


func _build() -> void:
	var b: Dictionary = WhData.BOUNDS
	var x0 := int(ceilf(float(b.minX) / STEP)) * STEP
	var z0 := int(ceilf(float(b.minZ) / STEP)) * STEP
	var offs := [[0.0, 0.0], [0.1, 0.0], [-0.1, 0.0], [0.0, 0.1], [0.0, -0.1]]
	# per column: the solids over it, so the corners are not asked of the whole list (JS world.solids per sample): a coarse grid of who can be where
	var buckets := {}
	for s: World.Solid in world.solids:
		if s.off:      # (a solid that is off answers null in the JS too; the graph is built with the level's starting state)
			continue
		var e := s.r if s.kind == "disc" else s.hx + s.hz
		for bx in range(floori((s.cx - e - 0.2) / 8.0), floori((s.cx + e + 0.2) / 8.0) + 1):
			for bz in range(floori((s.cz - e - 0.2) / 8.0), floori((s.cz + e + 0.2) / 8.0) + 1):
				var bk := Vector2i(bx, bz)
				if not buckets.has(bk):
					buckets[bk] = []
				(buckets[bk] as Array).append(s)
	var x := x0
	while x <= float(b.maxX):
		var z := z0
		while z <= float(b.maxZ):
			var heights := {}
			for s: World.Solid in buckets.get(Vector2i(floori(x / 8.0), floori(z / 8.0)), []):
				for o: Array in offs:
					var y: Variant = s.top_at(x + float(o[0]), z + float(o[1]))
					if y != null:
						heights[roundf(float(y) * 100.0) / 100.0] = true
			for y: float in heights:
				if not world.blocked(x, z, y, 2.05, 0.6, 0.42):
					var key := "%d,%d" % [x, z]
					var c: PackedInt32Array = cells.get(key, PackedInt32Array())
					c.append(nx.size())
					cells[key] = c
					nx.append(x)
					ny.append(y)
					nz.append(z)
			z += STEP
		x += STEP
	edges.resize(nx.size())
	for a in nx.size():
		var out := PackedInt32Array()
		for d: Array in [[2, 0], [-2, 0], [0, 2], [0, -2]]:
			var key := "%d,%d" % [int(nx[a]) + int(d[0]), int(nz[a]) + int(d[1])]
			if not cells.has(key):
				continue
			for bi: int in cells[key]:
				if absf(ny[a] - ny[bi]) > 1.1:
					continue
				var valid := true
				for k in range(1, 5):
					var u := k / 5.0
					var qx: float = nx[a] + float(d[0]) * u
					var qz: float = nz[a] + float(d[1]) * u
					var expected: float = ny[a] + (ny[bi] - ny[a]) * u
					var y := world.ground_height(qx, qz, 0.52, expected + 0.45)
					if not is_finite(y) or absf(y - expected) > 0.45 or world.blocked(qx, qz, y, 2.05, 0.6, 0.42):
						valid = false
						break
				if valid:
					out.append(bi)
		edges[a] = out


func _make_ways() -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	noise.frequency = 0.09
	for k in WAYS:
		noise.seed = 11 + k * 37
		var a := AStar3D.new()
		a.reserve_space(maxi(1, nx.size()))
		for i in nx.size():
			a.add_point(i, Vector3(nx[i], ny[i], nz[i]), 1.0 if k == 0 else 1.0 + 1.8 * clampf(noise.get_noise_2d(nx[i], nz[i]) * 1.4 + 0.5, 0.0, 1.0))
		for i in nx.size():
			for j: int in edges[i]:
				a.connect_points(i, j, false)
		_ways.append(a)


func _nearest(px: float, py: float, pz: float) -> int:
	var best := -1
	var score := INF
	var cx := roundi(px / STEP) * STEP
	var cz := roundi(pz / STEP) * STEP
	for ring in 6:
		for ix in range(-ring, ring + 1):
			for iz in range(-ring, ring + 1):
				if maxi(absi(ix), absi(iz)) != ring:
					continue
				for n: int in cells.get("%d,%d" % [cx + ix * STEP, cz + iz * STEP], PackedInt32Array()):
					var dy := absf(ny[n] - py)
					if dy < 2.0:
						var d := U.hyp(nx[n] - px, nz[n] - pz) + dy * 3.0
						if d < score:
							score = d
							best = n
		if best >= 0 and ring > 0:
			break
	return best


func _points(ids: PackedInt64Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in ids:
		out.append(Vector3(nx[i], ny[i], nz[i]))
	return out


func route(ax: float, ay: float, az: float, bx: float, by: float, bz: float, way: int = 0) -> Array[Vector3]:
	var a := _nearest(ax, ay, az)
	var b := _nearest(bx, by, bz)
	if a < 0 or b < 0:
		return []
	return _points(_ways[way].get_id_path(a, b))


## Target on an unreachable platform: walk to the reachable spot nearest it (the cliff edge) instead of walking straight at it and off the edge.
func closest_reach(ax: float, ay: float, az: float, tx: float, ty: float, tz: float, way: int = 0) -> Array[Vector3]:
	var a := _nearest(ax, ay, az)
	if a < 0:
		return []
	var b := _nearest(tx, ty, tz)
	if b < 0:
		var score := INF
		for n in nx.size():
			var d := U.hyp(nx[n] - tx, nz[n] - tz) + absf(ny[n] - ty) * 0.5
			if d < score:
				score = d
				b = n
	return _points(_ways[way].get_id_path(a, b, true))


## One robot's way over the graph to wherever its brain wants to go: its own version of the route, a little to its own side of it, corners cut where the floor allows.
class Agent:
	var nav: WhNav
	var r: Robot
	var lane := 0
	var off := 0.0                # metres to the side of the route it walks
	var path: Array[Vector3] = []
	var next := 0
	var age := 2.0
	var last_target: Variant = null
	var holding := false
	var unreachable := false

	func _init(p_nav: WhNav, p_r: Robot, _kind: String) -> void:
		nav = p_nav
		r = p_r
		lane = nav.lane_serial
		nav.lane_serial += 1
		off = (float((lane * 3) % 5) - 2.0) * 0.42

	func tick(dt: float) -> void:
		age += dt

	## Keep the native windups, attacks, recovery, shot limits and damage unchanged.
	func speed(s: float) -> float:
		return 0.0 if holding and r.state == &"pursue" else s

	func still(s: bool) -> bool:
		return s or (holding and r.state == &"pursue")

	func _safe(x: float, z: float, at_y: float) -> bool:
		var y := nav.world.ground_height(x, z, r.r, at_y + 0.5)
		return is_finite(y) and absf(y - at_y) < 0.65 and not nav.world.blocked(x, z, y, r.h, r.r, 0.42)

	## Can it walk straight to b?
	func _straight(b: Vector3) -> bool:
		var dx := b.x - r.x
		var dz := b.z - r.z
		var n := ceili(U.hyp(dx, dz) / 1.0)
		for k in range(1, n + 1):
			var u := float(k) / float(n)
			var y := r.y + (b.y - r.y) * u
			var g := nav.world.ground_pt(r.x + dx * u, r.z + dz * u, y + 0.6)
			if not (g > -INF) or absf(g - y) > 0.6 or nav.world.blocked(r.x + dx * u, r.z + dz * u, g, r.h, r.r + 0.12, 0.42):
				return false
		return true

	## base: the robot's own steering
	func steer(x: float, z: float, base: Callable) -> float:
		holding = false
		var P: Player = r.E.P if r.E != null else null
		if P == null or r.state == &"return" or r.state == &"idle":
			return base.call(x, z)
		var target := Vector3(x, P.y if is_nan(r.goal_y) else r.goal_y, z)
		if absf(target.y - r.y) < 0.8 and U.hyp(x - r.x, z - r.z) < 6.0 and _straight(target):      # (near, and nothing in between)
			path.clear()
			unreachable = false
			age = 9.0
			return base.call(x, z)
		if age > 1.2 or last_target == null or U.hyp(target.x - last_target.x, target.z - last_target.z) > 3.0:
			path = nav.route(r.x, r.y, r.z, target.x, target.y, target.z, lane % WAYS)
			unreachable = false
			if path.size() < 2 and absf(r.y - target.y) > 1.1:
				path = nav.closest_reach(r.x, r.y, r.z, target.x, target.y, target.z, lane % WAYS)
				unreachable = true
			next = 1 if path.size() > 1 else 0
			age = randf() * 0.3
			last_target = target
		while next < path.size() - 1 and U.hyp(r.x - path[next].x, r.z - path[next].z) < 1.3:
			next += 1
		if next + 1 < path.size() and _straight(path[next + 1]):
			next += 1
		var has_wp := next < path.size()
		# Nothing walkable leads to the target: stand at the closest edge rather than chase across a gap.
		if unreachable and (not has_wp or (next >= path.size() - 1 and U.hyp(r.x - path[next].x, r.z - path[next].z) < 1.3)):
			holding = true
		if has_wp and (unreachable or U.hyp(path[next].x - target.x, path[next].z - target.z) > 2.0):
			var w := path[next]
			if off != 0.0 and next > 0 and next < path.size() - 1:
				var d := path[next + 1] - path[next - 1]
				var l := U.hyp(d.x, d.z)
				if l > 0.1:
					var q := Vector3(w.x - d.z / l * off, w.y, w.z + d.x / l * off)
					if _safe(q.x, q.z, q.y):
						w = q
			return base.call(w.x, w.z)
		return base.call(target.x, target.z)
