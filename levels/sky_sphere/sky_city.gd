class_name SkyCity
extends Node3D
## The tower district inside the SkySphere's dome (sky_venue.gd builds it): Neo-Gotham megatowers rising out of the hull's haze, the run
## weaving down between them and over their roofs (user, 2026-11-21: the race had "nothing neo goth about it", and nothing passed close
## enough to give it any speed). Every shaft, setback, fin, crown, mast and skybridge is one instance of four unit meshes on one material
## (sky_tower.gdshader): a handful of draw calls for the whole city. Red beacons on the tops are one more (sky_tower_beacon.gdshader).
##
## THE CITY IS LAID OUT ROUND THE COURSE IT IS GIVEN, so the track can be re-cut freely. Rules, in order:
##   1. Nothing stands within CLEAR metres of the road's edge, sideways, unless its roof is at least ROOF_GAP under the road there. Checked
##      against every sample of every path (the main road, the branches, gaps and loops included), at whatever height the road passes.
##      A tower that would break it is cut down to a roof under the road, or dropped.
##   2. Wall towers line both sides of the road: faces 18 to 36 m off its edge, in canyon stretches (tall on both sides) and vista
##      stretches (low roofs or none: the dome, the moon and the far city open up), a few hundred metres each.
##   3. Pier towers stand under the road, roofs a little below the deck: the run reads as laid over rooftops.
##   4. Field towers fill the rest of the sphere on a jittered grid, tops at every height.
##   5. Skybridges join neighbours, but never where a road passes anywhere above or below them (the ones over the track are the track's).
## Two things on a path get a structure of their own, before any of that, and rule 1 is theirs to bend:
##   - a TUNNEL (Path.tube == 1): a megastructure the road bores through, from the hull to 60-150 m over the road, hollow at the road's
##     level (the course draws the lining inside), a clean portal at each mouth with a frame of light round it (_bore).
##   - a MAGNETIC RAIL's dive (Path.mag == 2: the Launch): a tower under the stretch of road before it, terraces stepping down under the
##     rail, and a tall slab close on each side, their windows dense, so the dive is down a slot in a megatower (_launch).
## A course may also keep ground clear with `city_claims`: an Array of Vector4(x, z, radius, the highest a roof may be there).
## Deterministic: the same course gives the same city.

const CELL := 48.0           # the course samples' hash grid, m
const CLEAR := 16.0          # sideways clearance from the road's edge
const ROOF_GAP := 12.0       # a roof under the road is at least this far below it
const DOME_GAP := 16.0       # nothing comes this close to the glass
const APPROACH := 70.0       # the road this far outside a tunnel's mouth does not count against the megastructure it bores through
const VOID_SIDE := 2.5       # a tunnel's void: this far past the road's edge on each side,
const VOID_UP := 9.0         # and this high over the deck (the course builds its lining inside that)
const SHELL := 4.0           # how thick the megastructure's walls are at the tunnel's level
const BOX := 0
const WEDGE := 1
const TAPER := 2
const DRUM := 3
const SHAFT := 0.0           # what a part is (CUSTOM.w in sky_tower.gdshader)
const PLAIN := 1.0
const BRIDGE := 2.0
const LIGHT := 3.0
const TAPER_TOP := 0.5       # the taper mesh's top, as a share of its base
const WEDGE_LOW := 0.5       # the wedge mesh's low side, as a share of its height
const R := SkyVenue.SHELL_RADIUS
const C := SkyVenue.SHELL_CENTER


## One tower: an upright footprint from the hull to a roof. Read `towers` to hang things off them or span between them.
class Tower:
	var at := Vector2.ZERO       # the middle of its footprint (x, z)
	var half := Vector2.ZERO     # half its footprint along its own x and z
	var yaw := 0.0
	var base := 0.0
	var top := 0.0               # its roof (the highest one, if it steps back)
	var head := INF              # open height above the roof before a road passes over it (INF: nothing does)
	var wall := false            # a wall tower: stands beside the road at path / index, on `side` (+1 left, -1 right)
	var path := -1
	var index := -1
	var side := 0.0
	var seed := 0.0
	var tint := 0.0
	var busy := 0.0              # 0..1: how much more of it is lit than a tower's usual share (the Launch's slot is all windows)
	var bore := false            # a tunnel's megastructure: the road passes through it (the one thing rule 1 does not hold for)

	func axis_x() -> Vector2:
		return Vector2(cos(yaw), -sin(yaw))

	func axis_z() -> Vector2:
		return Vector2(sin(yaw), cos(yaw))


var towers: Array[Tower] = []
var _cells: Dictionary = {}        # Vector2i -> PackedFloat32Array: x, y, z, half width of every other course sample there
var _lots: Dictionary = {}         # Vector2i -> Array of indices into towers
var _xf: Array = [[], [], [], []]  # per mesh: the parts' transforms,
var _cu: Array = [PackedColorArray(), PackedColorArray(), PackedColorArray(), PackedColorArray()]      # their CUSTOM
var _co: Array = [PackedColorArray(), PackedColorArray(), PackedColorArray(), PackedColorArray()]      # and their COLOR
var _late: Array[Vector4] = []     # course samples kept out of the hash until the tunnels' megastructures stand (the road at their mouths)
var _beacons: Array[Transform3D] = []
var _beacon_data := PackedColorArray()
var _rng := RandomNumberGenerator.new()
static var _meshes: Array[ArrayMesh] = []


## Lay the district out round `course` and draw it. `anchors`: towers that stand first, whatever else wants the lot (Vector4 x, z, half x,
## half z, with the roof each would like in `anchor_tops`): the ones the concourse and the core sit on. Even they give way to the road:
## where it passes over or beside one, that one's roof drops under it like any other. `legs`: plain columns (Vector4 x, z, half width,
## top) from whatever is under them up to something an anchor was to carry; each stands only if no road passes within reach of it.
func build(course: SkyCourse, anchors: Array[Vector4], anchor_tops: PackedFloat32Array, legs: Array[Vector4] = []) -> void:
	name = "TowerDistrict"
	_rng.seed = 90211
	_hash_course(course)
	var claims: Variant = course.get(&"city_claims")
	if claims is Array:
		for c: Vector4 in (claims as Array):
			claim(Vector2(c.x, c.y), c.z, c.w)
	for k in anchors.size():
		var a := anchors[k]
		var t := Tower.new()
		t.at = Vector2(a.x, a.y)
		t.half = Vector2(a.z, a.w)
		t.top = minf(anchor_tops[k], roof_limit(t.at, t.half, 0.0))
		t.base = _floor_under(t.at)
		t.head = 0.0
		t.seed = _rng.randf()
		t.tint = _rng.randf()
		_register(t)
		_raise(t, 0)
		for leg: Vector4 in legs:
			var at := Vector2(leg.x, leg.y)
			var foot := at - t.at
			if absf(foot.x) > t.half.x or absf(foot.y) > t.half.y or leg.w - t.top < 3.0:
				continue      # (not on this roof, or the roof already reaches what it carries)
			if roof_limit(at, Vector2(leg.z, leg.z), 0.0) < INF:
				continue
			_part(t, BOX, foot.x, foot.y, t.top - 1.0, Vector3(leg.z * 2.0, leg.w - t.top + 1.0, leg.z * 2.0), PLAIN, 0.0, 0.0, 0.0, 0.37)
	_bores(course)
	_launches(course)
	for k in course.paths.size():
		_walls(course.paths[k], k)
	_piers(course.paths[SkyCourse.MAIN])
	_field()
	_bridges()
	_commit()


## Keep a disc of ground clear of anything rising above `roof_max` (call before build, or pass `city_claims` on the course).
func claim(at: Vector2, radius: float, roof_max: float) -> void:
	for cx in range(floori((at.x - radius) / CELL), floori((at.x + radius) / CELL) + 1):
		for cz in range(floori((at.y - radius) / CELL), floori((at.y + radius) / CELL) + 1):
			_put(Vector2i(cx, cz), at.x, roof_max + ROOF_GAP, at.y, radius - CLEAR)


## The highest a roof may be on this footprint: ROOF_GAP under the lowest road that passes within CLEAR of it (INF: no road near).
func roof_limit(at: Vector2, half: Vector2, yaw: float, clear: float = CLEAR) -> float:
	var reach := half.length() + clear + 40.0      # (a road's half width is under 40)
	var c := cos(yaw)
	var s := sin(yaw)
	var lowest := INF
	for cx in range(floori((at.x - reach) / CELL), floori((at.x + reach) / CELL) + 1):
		for cz in range(floori((at.y - reach) / CELL), floori((at.y + reach) / CELL) + 1):
			var cell: Variant = _cells.get(Vector2i(cx, cz))
			if cell == null:
				continue
			var a: PackedFloat32Array = cell
			var n := a.size()
			var k := 0
			while k < n:
				var ox := a[k] - at.x
				var oz := a[k + 2] - at.y
				var lx := maxf(absf(ox * c - oz * s) - half.x, 0.0)
				var lz := maxf(absf(ox * s + oz * c) - half.y, 0.0)
				var room := a[k + 3] + clear
				if lx * lx + lz * lz < room * room:
					lowest = minf(lowest, a[k + 1])
				k += 4
	return lowest - ROOF_GAP - 0.6      # (the samples kept are 3.2 m apart: on a slope the deck between two is a little lower)


# ----------------------------------------------------------------- the course ----

func _put(key: Vector2i, x: float, y: float, z: float, half_width: float) -> void:
	var cell: PackedFloat32Array = _cells.get(key, PackedFloat32Array())
	cell.append(x)
	cell.append(y)
	cell.append(z)
	cell.append(half_width)
	_cells[key] = cell


func _hash_course(course: SkyCourse) -> void:
	for p: SkyCourse.Path in course.paths:
		var tube := _tubes(p)
		var n := p.size()
		# the road just outside a tunnel's mouths: held back until its megastructure stands (_bores), then counted like any other
		var near := PackedByteArray()
		near.resize(n)
		var reach := ceili(APPROACH / SkyCourse.STEP)
		for i in n:
			if tube[i] == 1 and (i == 0 or tube[i - 1] == 0 or i == n - 1 or tube[i + 1] == 0):
				for k in range(maxi(0, i - reach), mini(n, i + reach + 1)):
					near[k] = 1
		for i in range(0, n, 2):
			if tube[i] == 1:
				continue
			var o := p.pos[i]
			if near[i] == 1:
				_late.append(Vector4(o.x, o.y, o.z, maxf(p.wl[i], p.wr[i])))
			else:
				_put(Vector2i(floori(o.x / CELL), floori(o.z / CELL)), o.x, o.y, o.z, maxf(p.wl[i], p.wr[i]))


## Which samples of a path are inside a tunnel (all zero for a course that has none).
static func _tubes(p: SkyCourse.Path) -> PackedByteArray:
	var tube: Variant = p.get(&"tube")
	if tube is PackedByteArray and (tube as PackedByteArray).size() == p.size():
		return tube
	var none := PackedByteArray()
	none.resize(p.size())
	return none


## The hull's floor under a point (a tower's foot goes a little into it).
func _floor_under(at: Vector2) -> float:
	return C.y - sqrt(maxf(R * R - at.length_squared(), 0.0)) - 8.0


## The highest a roof may be on this footprint and still be inside the glass.
func _dome_limit(at: Vector2, half: Vector2, yaw: float = 0.0) -> float:
	var ax := Vector2(cos(yaw), -sin(yaw)) * half.x
	var az := Vector2(sin(yaw), cos(yaw)) * half.y
	var r2 := 0.0
	for corner: Vector2 in [at + ax + az, at + ax - az, at - ax + az, at - ax - az]:
		r2 = maxf(r2, corner.length_squared())
	var room := (R - DOME_GAP) * (R - DOME_GAP) - r2
	return C.y + sqrt(room) if room > 0.0 else -INF


static func _vnoise(x: float) -> float:
	var i := floorf(x)
	var f := x - i
	var a := fposmod(sin(i * 127.1 + 3.7) * 43758.5453, 1.0)
	var b := fposmod(sin((i + 1.0) * 127.1 + 3.7) * 43758.5453, 1.0)
	return lerpf(a, b, f * f * (3.0 - 2.0 * f))


# ------------------------------------------------------------------- the lots ----

func _free_lot(at: Vector2, half: Vector2, yaw: float, gap: float) -> bool:
	var reach := half.length() + maxf(gap, 0.0) + 2.0
	var ax := Vector2(cos(yaw), -sin(yaw))
	var az := Vector2(sin(yaw), cos(yaw))
	for cx in range(floori((at.x - reach) / 96.0), floori((at.x + reach) / 96.0) + 1):
		for cz in range(floori((at.y - reach) / 96.0), floori((at.y + reach) / 96.0) + 1):
			var lot: Variant = _lots.get(Vector2i(cx, cz))
			if lot == null:
				continue
			for k: int in (lot as Array):
				var o := towers[k]
				var d := o.at - at
				var apart := false
				for axis: Vector2 in [ax, az, o.axis_x(), o.axis_z()]:
					var ra := absf(ax.dot(axis)) * half.x + absf(az.dot(axis)) * half.y
					var rb := absf(o.axis_x().dot(axis)) * o.half.x + absf(o.axis_z().dot(axis)) * o.half.y
					if absf(d.dot(axis)) - ra - rb > gap:
						apart = true
						break
				if not apart:
					return false
	return true


func _register(t: Tower) -> void:
	towers.append(t)
	# in every cell its footprint reaches: a megastructure is found from anywhere round it
	var r := t.half.length()
	for cx in range(floori((t.at.x - r) / 96.0), floori((t.at.x + r) / 96.0) + 1):
		for cz in range(floori((t.at.y - r) / 96.0), floori((t.at.y + r) / 96.0) + 1):
			var key := Vector2i(cx, cz)
			var lot: Array = _lots.get(key, [])
			lot.append(towers.size() - 1)
			_lots[key] = lot


## Try a tower on a footprint with the roof it would like. It is cut down to what the road and the glass allow; false if nothing worth
## standing is left, or the lot is taken.
func _try(at: Vector2, half: Vector2, yaw: float, want_top: float, least: float, gap: float) -> Tower:
	if at.length() + half.length() > R - 60.0 or not _free_lot(at, half, yaw, gap):
		return null
	var limit := roof_limit(at, half, yaw)
	var top := minf(minf(want_top, limit), _dome_limit(at, half, yaw))
	var base := _floor_under(at)
	if top - base < least:
		return null
	var t := Tower.new()
	t.at = at
	t.half = half
	t.yaw = yaw
	t.base = base
	t.top = top
	t.head = limit - top      # (INF where no road passes over)
	t.seed = _rng.randf()
	t.tint = _rng.randf()
	_register(t)
	return t


# ------------------------------------------------------- tunnels and the Launch ----

## A megastructure round every tunnel, then the road at their mouths goes into the hash with the rest.
func _bores(course: SkyCourse) -> void:
	for pid in course.paths.size():
		var p := course.paths[pid]
		var tube := _tubes(p)
		var n := p.size()
		var i := 0
		while i < n:
			if tube[i] != 1:
				i += 1
				continue
			var a := i
			while i < n and tube[i] == 1:
				i += 1
			if not _bore(p, a, i - 1):
				# no megastructure for this one: its road counts as open road, so nothing else stands in it either
				push_warning("SkyCity: the tunnel at sample %d of path %d gets no megastructure (it turns too far between its mouths, or another road is in the way)" % [a, pid])
				for k in range(a, i, 2):
					var o := p.pos[k]
					_put(Vector2i(floori(o.x / CELL), floori(o.z / CELL)), o.x, o.y, o.z, maxf(p.wl[k], p.wr[k]))
	for v: Vector4 in _late:
		_put(Vector2i(floori(v.x / CELL), floori(v.z / CELL)), v.x, v.y, v.z, v.w)
	_late.clear()


## The megastructure a tunnel bores through (samples a..b of p). One footprint, square to the line between the mouths, holding the whole
## tunnel: solid from the hull to just under the deck; at the road's level only an outer shell SHELL thick, open at the two mouths (a
## portal the void's width and height, a frame of light round it); over that a slab, and three blocks of different heights on the slab.
## Nothing of it is inside the void (VOID_SIDE past the road's edges, from the deck to VOID_UP over it). False if it cannot be built.
func _bore(p: SkyCourse.Path, a: int, b: int) -> bool:
	var pa := Vector2(p.pos[a].x, p.pos[a].z)
	var pb := Vector2(p.pos[b].x, p.pos[b].z)
	var length := pa.distance_to(pb)
	if length < 30.0:
		return false
	var fwd := (pb - pa) / length
	var left := Vector2(fwd.y, -fwd.x)
	for k: int in [a, b]:
		if Vector2(p.frames[k].basis.z.x, p.frames[k].basis.z.z).normalized().dot(fwd) < 0.9:
			return false      # a mouth more than 25 degrees off the line between them: its portal would not be a clean one
	var lat_lo := INF
	var lat_hi := -INF
	var y_lo := INF
	var y_hi := -INF
	for k in range(a, b + 1):
		var d := Vector2(p.pos[k].x, p.pos[k].z) - pa
		var along := d.dot(fwd)
		if along < -2.0 or along > length + 2.0:
			return false      # the tunnel bulges out past one of its own mouths
		var road := maxf(p.wl[k], p.wr[k])
		var up := p.frames[k].basis.y.y
		var tilt := road * sqrt(maxf(1.0 - up * up, 0.0))      # how far a banked deck's edges fall and rise
		lat_lo = minf(lat_lo, d.dot(left) - road)
		lat_hi = maxf(lat_hi, d.dot(left) + road)
		y_lo = minf(y_lo, p.pos[k].y - tilt)
		y_hi = maxf(y_hi, p.pos[k].y + tilt)
	var floor_b := y_lo - 3.2                    # the solid part stops here, under the deck and its girders
	var roof_b := y_hi + VOID_UP + 1.0           # the hollow level's ceiling
	var yaw := atan2(fwd.x, fwd.y)
	# as wide as the tunnel's sweep and a margin; a narrower margin if another road passes close
	var at := Vector2.ZERO
	var half := Vector2.ZERO
	var mid := 0.0
	var other := INF
	for margin: float in [12.0, SHELL + 1.0]:
		var f_lo := lat_lo - VOID_SIDE - margin
		var f_hi := lat_hi + VOID_SIDE + margin
		mid = (f_lo + f_hi) * 0.5
		half = Vector2((f_hi - f_lo) * 0.5, length * 0.5)
		at = pa + left * mid + fwd * (length * 0.5)
		other = roof_limit(at, half, yaw)        # (its own road and the road at its mouths are not in the hash yet: any other road is)
		if other > roof_b + 8.0 + 60.0:
			break
	if other < roof_b + 8.0 + 20.0 or not _free_lot(at, half, yaw, 2.0):
		return false
	var t := Tower.new()
	t.at = at
	t.half = half
	t.yaw = yaw
	t.base = _floor_under(at)
	t.seed = _rng.randf()
	t.tint = _rng.randf()
	t.busy = 0.25
	t.bore = true
	var w := half.x * 2.0
	var style := 0.1 if _rng.randf() < 0.6 else 0.3
	# three blocks on the slab, the tallest where it pleases, each set in a little from the slab's edges
	var cuts: Array[float] = [-0.5, -0.5 + _rng.randf_range(0.28, 0.38), 0.5 - _rng.randf_range(0.26, 0.36), 0.5]
	var rises: Array[float] = [_rng.randf_range(52.0, 88.0), _rng.randf_range(110.0, 142.0), _rng.randf_range(44.0, 76.0)]
	var first := _rng.randi_range(0, 2)
	var slab_top := roof_b + 8.0
	t.top = slab_top
	var blocks: Array = []
	for k in 3:
		var lz0 := cuts[k] * length
		var lz1 := cuts[k + 1] * length
		var in_r := _rng.randf_range(0.0, 14.0)
		var in_l := _rng.randf_range(0.0, 14.0)
		var bh := Vector2((w - in_r - in_l) * 0.5, (lz1 - lz0) * 0.5)
		var blx := (in_r - in_l) * 0.5
		var blz := (lz0 + lz1) * 0.5
		var b_at := at + left * blx + fwd * blz
		var top := minf(minf(slab_top + rises[(k + first) % 3], other), _dome_limit(b_at, bh, yaw))
		blocks.append([blx, blz, bh, top])
		t.top = maxf(t.top, top)
	t.head = other - t.top
	_register(t)
	# solid below the road; the shell at its level; the slab over it. One seed and style, so the long faces read as one facade
	_part(t, BOX, 0.0, 0.0, t.base, Vector3(w, floor_b - t.base, length), SHAFT, style, 1.0)
	for sx: float in [-1.0, 1.0]:
		_part(t, BOX, sx * (half.x - SHELL * 0.5), 0.0, floor_b, Vector3(SHELL, roof_b - floor_b, length), SHAFT, style, 1.0)
	_part(t, BOX, 0.0, 0.0, roof_b, Vector3(w, 8.0, length), SHAFT, style, 1.0)
	_mouth(t, p, a, -half.y, -1.0, pa, left, mid, floor_b, roof_b, style)
	_mouth(t, p, b, half.y, 1.0, pa, left, mid, floor_b, roof_b, style)
	for k in 3:
		var block: Array = blocks[k]
		var bh: Vector2 = block[2]
		var top: float = block[3]
		if top - slab_top < 12.0:
			continue
		var b_style := 0.1 if _rng.randf() < 0.45 else (0.3 if _rng.randf() < 0.5 else 0.5)
		_part(t, BOX, block[0], block[1], slab_top, Vector3(bh.x * 2.0, top - slab_top, bh.y * 2.0), SHAFT, b_style, _rng.randf_range(0.9, 1.15), 0.0, 0.17 + 0.23 * k, top)
		if other - top > 40.0:
			var mast := minf(_rng.randf_range(20.0, 60.0), other - top - 6.0)
			var mw := clampf(mast * 0.035, 0.7, 2.2)
			var mx: float = block[0] + bh.x * _rng.randf_range(-0.6, 0.6)
			var mz: float = block[1] + bh.y * _rng.randf_range(-0.6, 0.6)
			_part(t, BOX, mx, mz, top, Vector3(mw, mast, mw), PLAIN, 0.0, 0.0, 0.0, 0.31)
			_beacon(t, mx, mz, top + mast + 0.6, clampf(mast * 0.07, 2.2, 4.5), 0.0, 1.0)
			for sx: float in [-1.0, 1.0]:
				_beacon(t, block[0] + bh.x * sx, block[1] + bh.y * sx, top + 1.2, 2.0, 0.0, 0.0)
	return true


## One mouth of a tunnel's megastructure: the shell across that end with the portal left open (the void's width, VOID_UP high, at
## sample i of p), a lintel over it and a sill under the deck, and a frame of light round the opening. face: the megastructure's own z of
## that end's outer face; out: -1 for the near end, +1 for the far one.
func _mouth(t: Tower, p: SkyCourse.Path, i: int, face: float, out: float, pa: Vector2, left: Vector2, mid: float, y0: float, y1: float, style: float) -> void:
	var o := p.pos[i]
	var lx := (Vector2(o.x, o.z) - pa).dot(left) - mid       # where the road crosses the face, across the megastructure
	var pw := maxf(p.wl[i], p.wr[i]) + VOID_SIDE              # half the portal
	var lz := face - out * SHELL * 0.5
	var right_w := (lx - pw) - (-t.half.x + SHELL)
	var left_w := (t.half.x - SHELL) - (lx + pw)
	if right_w > 0.2:
		_part(t, BOX, (-t.half.x + SHELL + lx - pw) * 0.5, lz, y0, Vector3(right_w, y1 - y0, SHELL), SHAFT, style, 1.0, 0.0, 0.41)
	if left_w > 0.2:
		_part(t, BOX, (t.half.x - SHELL + lx + pw) * 0.5, lz, y0, Vector3(left_w, y1 - y0, SHELL), SHAFT, style, 1.0, 0.0, 0.57)
	if y1 - (o.y + VOID_UP) > 0.2:
		_part(t, BOX, lx, lz, o.y + VOID_UP, Vector3(pw * 2.0, y1 - (o.y + VOID_UP), SHELL), PLAIN, 0.0, 0.0, 0.0, 0.73)
	if o.y - 2.0 - y0 > 0.2:
		_part(t, BOX, lx, lz, y0, Vector3(pw * 2.0, o.y - 2.0 - y0, SHELL), PLAIN, 0.0, 0.0, 0.0, 0.79)
	# the frame of light: two jambs and a head, standing a hand's breadth proud of the face (LIGHT's style 0.5 is the blue-white)
	var proud := face + out * 0.3
	for sx: float in [-1.0, 1.0]:
		_part(t, BOX, lx + sx * (pw + 0.4), proud, o.y - 2.0, Vector3(0.8, VOID_UP + 2.8, 0.6), LIGHT, 0.5, 1.0)
	_part(t, BOX, lx, proud, o.y + VOID_UP, Vector3(pw * 2.0 + 1.6, 0.8, 0.6), LIGHT, 0.5, 1.0)


## The towers of every magnetic rail's dive.
func _launches(course: SkyCourse) -> void:
	for pid in course.paths.size():
		var p := course.paths[pid]
		var n := p.size()
		var i := 0
		while i < n:
			if p.mag[i] != 2:
				i += 1
				continue
			var a := i
			while i < n and p.mag[i] == 2:
				i += 1
			_launch(p, pid, a, i - 1)


## A rail's dive (samples a..b of p) is down a slot in a megatower: a tower under the road that leads to it, its roof just under that
## road (the grid stands over it); terraces stepping down under the rail, a line of light along each one's edge (rungs going by under
## the craft); and a tall slab hard against each side of the slot, all windows. Everything keeps the ordinary clearances: the slabs'
## faces are CLEAR + 2 from the rail's edges, every roof ROOF_GAP under the road over it.
func _launch(p: SkyCourse.Path, path_id: int, a: int, b: int) -> void:
	var top := p.pos[a]
	var foot := p.pos[b]
	var pa := Vector2(top.x, top.z)
	var length := pa.distance_to(Vector2(foot.x, foot.z))
	if length < 40.0 or top.y - foot.y < 20.0:
		return
	var fwd := (Vector2(foot.x, foot.z) - pa) / length
	var left := Vector2(fwd.y, -fwd.x)
	var yaw := atan2(fwd.x, fwd.y)
	var hw := 0.0
	for k in range(a, b + 1):
		hw = maxf(hw, maxf(p.wl[k], p.wr[k]))
	var slot := hw + CLEAR + 2.0                 # from the rail's middle to each slab's face
	# ---- the terraces under the rail
	const STEP := 12.0
	var steps := ceili(length / STEP)
	var mass := Tower.new()
	mass.at = pa + fwd * (length * 0.5)
	mass.half = Vector2(slot, length * 0.5)
	mass.yaw = yaw
	mass.base = _floor_under(mass.at)
	mass.seed = _rng.randf()
	mass.tint = _rng.randf()
	mass.busy = 1.0
	mass.head = 0.0
	mass.top = -INF
	var tops := PackedFloat32Array()
	for k in steps:
		var s0 := float(k) * STEP
		var lowest := INF
		for j in range(a, b + 1):
			var along := (Vector2(p.pos[j].x, p.pos[j].z) - pa).dot(fwd)
			if along > s0 - 4.0 and along < s0 + STEP + 4.0:
				lowest = minf(lowest, p.pos[j].y)
		var step_at := pa + fwd * (s0 + STEP * 0.5)
		var roof := minf(lowest - ROOF_GAP - 0.6, roof_limit(step_at, Vector2(slot, STEP * 0.5), yaw))
		tops.append(roof)
		mass.top = maxf(mass.top, roof)
	if _free_lot(mass.at, mass.half, yaw, 2.0):
		_register(mass)
		for k in steps:
			if tops[k] - mass.base < 20.0:
				continue
			# (its windows run right up to its edge: the crown is put over its roof)
			_part(mass, BOX, 0.0, (float(k) + 0.5) * STEP - length * 0.5, mass.base, Vector3(slot * 2.0, tops[k] - mass.base, STEP), SHAFT, 0.1, 1.05, 0.0, 0.07 * float(k), tops[k] + 30.0)
	# ---- the slabs: two a side, the upper pair topping out a little over the roof the dive leaves, the lower pair lower
	for side: float in [1.0, -1.0]:
		var spans: Array[Vector2] = [Vector2(1.0, length * 0.47), Vector2(length * 0.53, length + 26.0)]
		for k in 2:
			var want := top.y + (_rng.randf_range(4.0, 26.0) if k == 0 else -_rng.randf_range(8.0, 46.0))
			var run := spans[k].y - spans[k].x
			for deep: float in [54.0, 38.0, 26.0, 18.0]:
				var half := Vector2(deep * 0.5, run * 0.5)
				var at := pa + fwd * ((spans[k].x + spans[k].y) * 0.5) + left * (side * (slot + deep * 0.5))
				if _dome_limit(at, half, yaw) < want and deep > 18.0:
					continue      # too deep for the glass behind it here: a thinner one
				var t := _try(at, half, yaw, want, 60.0, -0.5)
				if t != null:
					t.wall = true
					t.path = path_id
					t.index = a
					t.side = side
					t.busy = 1.0
					var style := 0.1 if (k == 0) == (side > 0.0) else 0.3
					_part(t, BOX, 0.0, 0.0, t.base, Vector3(deep, t.top - t.base, run), SHAFT, style, 1.1)
					if t.head > 30.0:
						_part(t, BOX, 0.0, 0.0, t.top - 3.6, Vector3(deep + 2.2, 3.2, run + 2.2), PLAIN, 0.0, 0.0, 0.0, 0.5)
						_mast(t, t.half.x * _rng.randf_range(-0.5, 0.5), t.half.y * _rng.randf_range(-0.7, 0.7), t.top, _rng.randf_range(18.0, 50.0))
					break
	# ---- the tower under the road that leads to the rail (back to the path's start if that is near: the grid's tower)
	var back := a
	while back > 0 and p.metres[a] - p.metres[back] < 150.0 and p.mag[back - 1] != 2 and p.frames[back - 1].basis.y.y > 0.96:
		back -= 1
	var lead := p.metres[a] - p.metres[back]
	if lead > 30.0:
		var behind := 18.0 if back == 0 else 0.0     # (past the path's own start: the grid does not begin at the roof's edge)
		var lowest := INF
		for j in range(back, a + 1):
			lowest = minf(lowest, p.pos[j].y)
		var pb := Vector2(p.pos[back].x, p.pos[back].z)
		var span := pb.distance_to(pa) + behind
		var half := Vector2(slot + 34.0, span * 0.5)
		var at := pa - fwd * (span * 0.5)
		var t := _try(at, half, yaw, lowest - ROOF_GAP - 0.6, 60.0, -0.5)
		if t != null:
			t.busy = 0.5
			_raise(t, 0)
		if back == 0:
			# and nothing near stands over the grid: it is the top of the district, the dome and the moon open round it
			claim(pa - fwd * (span * 0.5), 170.0, lowest - ROOF_GAP - 0.6)


## Wall towers down both sides of one road.
func _walls(p: SkyCourse.Path, path_id: int) -> void:
	var n := p.size()
	var tube := _tubes(p)
	for side: float in [1.0, -1.0]:
		var next_s := _rng.randf_range(10.0, 50.0)
		var i := 0
		while i < n:
			if p.metres[i] < next_s or tube[i] == 1:
				i += 2
				continue
			var used := _wall_at(p, path_id, i, side)
			next_s = p.metres[i] + (used + _rng.randf_range(5.0, 20.0) if used > 0.0 else _rng.randf_range(12.0, 24.0))
			i += 2


func _wall_at(p: SkyCourse.Path, path_id: int, i: int, side: float) -> float:
	var fr := p.frames[i]
	if fr.basis.y.y < 0.8:
		return 0.0      # a loop or the roll: the field towers and the clearance rule look after those
	var left := Vector2(fr.basis.x.x, fr.basis.x.z).normalized()
	var fwd := Vector2(fr.basis.z.x, fr.basis.z.z).normalized()
	var o := fr.origin
	var canyon := _vnoise(p.metres[i] / 230.0 + float(path_id) * 17.0 + (3.3 if side > 0.0 else 9.1))
	var along := _rng.randf_range(34.0, 78.0)
	var deep := _rng.randf_range(28.0, 58.0)
	var gap := _rng.randf_range(18.0, 36.0)
	var rise := 0.0
	var pick := _rng.randf()
	if canyon < 0.3:
		# a vista stretch: nothing, or a low roof under the road's level
		if pick < 0.55:
			return 0.0
		rise = -_rng.randf_range(6.0, 45.0)
	elif pick < 0.55:
		rise = _rng.randf_range(28.0, 90.0)
	elif pick < 0.88:
		rise = _rng.randf_range(90.0, 210.0)
	else:
		rise = _rng.randf_range(210.0, 400.0)
	var yaw := atan2(fwd.x, fwd.y)      # its own z down the road, so a long face runs alongside
	var turn := _rng.randf()
	if turn > 0.8:
		yaw += PI * 0.25                # a corner to the road now and then
		gap += 10.0
	var hw := p.wl[i] if side > 0.0 else p.wr[i]
	for attempt in 4:
		var half := Vector2(deep * 0.5, along * 0.5)
		var reach := half.x if turn <= 0.8 else half.length()
		var at := Vector2(o.x, o.z) + left * (side * (hw + gap + reach))
		if rise > 0.0 and roof_limit(at, half, yaw) < o.y + 12.0:
			# the road itself (the inside of a bend, another level of it) would cut this one down under the deck: stand further back
			gap += 10.0
			along *= 0.85
			continue
		var t := _try(at, half, yaw, o.y + rise, 40.0, 5.0)
		if t != null:
			t.wall = true
			t.path = path_id
			t.index = i
			t.side = side
			_raise(t, -1, rise > 190.0)
			return along
		gap += 9.0
		along *= 0.8
		deep *= 0.85
	return 0.0


## Towers under the road, roofs just below the deck.
func _piers(p: SkyCourse.Path) -> void:
	var next_s := 60.0
	for i in range(0, p.size(), 4):
		if p.metres[i] < next_s:
			continue
		next_s = p.metres[i] + _rng.randf_range(110.0, 190.0)
		var fr := p.frames[i]
		if fr.basis.y.y < 0.9 or p.mag[i] == 1 or p.deck[i] == 0:
			continue
		var fwd := Vector2(fr.basis.z.x, fr.basis.z.z).normalized()
		var half := Vector2(_rng.randf_range(15.0, 23.0), _rng.randf_range(15.0, 24.0))
		var t := _try(Vector2(fr.origin.x, fr.origin.z), half, atan2(fwd.x, fwd.y), fr.origin.y - ROOF_GAP - _rng.randf_range(1.0, 10.0), 30.0, 4.0)
		if t != null:
			_raise(t, 0)


## The rest of the sphere: a jittered grid of towers, tops at every height; then slim ones in the gaps that leaves.
func _field() -> void:
	_scatter(82.0, 15.0, 31.0, 9.0, 0.16)
	_scatter(56.0, 9.0, 17.0, 7.0, 0.3)


func _scatter(step: float, half_lo: float, half_hi: float, gap: float, skip_share: float) -> void:
	var n := ceili(R / step)
	for gx in range(-n, n + 1):
		for gz in range(-n, n + 1):
			var at := Vector2(gx, gz) * step + Vector2(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3)) * step
			var pick := _rng.randf()
			var skip := _rng.randf() < skip_share
			var half := Vector2(_rng.randf_range(half_lo, half_hi), _rng.randf_range(half_lo, half_hi))
			var turn := _rng.randf()
			var yaw := 0.0 if turn < 0.72 else (PI * 0.25 if turn < 0.88 else _rng.randf_range(0.0, PI))
			var top := 0.0
			if pick < 0.5:
				top = _rng.randf_range(-260.0, 60.0)
			elif pick < 0.82:
				top = _rng.randf_range(60.0, 300.0)
			else:
				top = _rng.randf_range(300.0, 560.0)
			if skip or at.length() > R - 90.0:
				continue
			var t := _try(at, half, yaw, top, 60.0, gap)
			if t != null:
				_raise(t, -1, top > 300.0)


## Skybridges between neighbours, clear of every road in plan.
func _bridges() -> void:
	var count := towers.size()
	for ia in count:
		var a := towers[ia]
		for cx in range(floori((a.at.x - 190.0) / 96.0), floori((a.at.x + 190.0) / 96.0) + 1):
			for cz in range(floori((a.at.y - 190.0) / 96.0), floori((a.at.y + 190.0) / 96.0) + 1):
				var lot: Variant = _lots.get(Vector2i(cx, cz))
				if lot == null:
					continue
				for ib: int in (lot as Array):
					if ib <= ia or _rng.randf() > 0.2:
						continue
					_bridge(a, towers[ib])


func _bridge(a: Tower, b: Tower) -> void:
	var d := b.at - a.at
	var span := d.length()
	if span < 30.0 or span > 185.0:
		return
	var dir := d / span
	# from face to face: how far each footprint reaches along the line between them
	var ra := 1.0 / maxf(absf(dir.dot(a.axis_x())) / a.half.x, absf(dir.dot(a.axis_z())) / a.half.y)
	var rb := 1.0 / maxf(absf(dir.dot(b.axis_x())) / b.half.x, absf(dir.dot(b.axis_z())) / b.half.y)
	var length := span - ra - rb + 4.0
	if length < 14.0 or length > 120.0:
		return
	var low := maxf(a.base, b.base) + 60.0
	var high := minf(a.top, b.top) - 14.0
	if high - low < 20.0:
		return
	var mid := a.at + dir * (ra - 2.0 + length * 0.5)
	var yaw := atan2(dir.x, dir.y)
	if roof_limit(mid, Vector2(4.0, length * 0.5), yaw) < INF:
		return      # a road passes somewhere over or under it: not ours to span
	var y := lerpf(low, high, pow(_rng.randf(), 0.45))      # mostly high, where they are seen
	var size := Vector3(_rng.randf_range(5.0, 8.0), _rng.randf_range(4.2, 6.0), length)
	_xf[BOX].append(Transform3D(Basis(Vector3.UP, yaw).scaled_local(size), Vector3(mid.x, y, mid.y)))
	_cu[BOX].append(Color(_rng.randf(), 0.0, 1.0, BRIDGE))
	_co[BOX].append(Color(minf(a.top, b.top), a.tint, 0.0, 0.0))


# ------------------------------------------------------------------ the forms ----

## One part of a tower, placed in the tower's own frame (x across it, z along it, from its middle). crown: the height its windows stop
## under and its crown light runs along (the tower's roof unless given); the tower's `busy` goes with it (how lit it is).
func _part(t: Tower, mesh: int, lx: float, lz: float, y0: float, size: Vector3, kind: float, style: float, glow: float = 1.0, turn: float = 0.0, seed_off: float = 0.0, crown: float = NAN) -> void:
	var c := cos(t.yaw)
	var s := sin(t.yaw)
	var at := Vector3(t.at.x + lx * c + lz * s, y0, t.at.y - lx * s + lz * c)
	_xf[mesh].append(Transform3D(Basis(Vector3.UP, t.yaw + turn).scaled_local(size), at))
	_cu[mesh].append(Color(fposmod(t.seed + seed_off, 1.0), style, glow, kind))
	_co[mesh].append(Color(t.top if is_nan(crown) else crown, t.tint, t.busy, 0.0))


func _beacon(t: Tower, lx: float, lz: float, y: float, size: float, colour: float, burn: float) -> void:
	var c := cos(t.yaw)
	var s := sin(t.yaw)
	_beacons.append(Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(t.at.x + lx * c + lz * s, y, t.at.y - lx * s + lz * c)))
	_beacon_data.append(Color(_rng.randf(), colour, burn, 0.0))


## A mast on a roof, a beacon at its head, if there is open height for it.
func _mast(t: Tower, lx: float, lz: float, y: float, height: float) -> void:
	var h := minf(height, t.head - (y - t.top) - 4.0)
	if h < 8.0:
		return
	var w := clampf(h * 0.035, 0.7, 2.2)
	_part(t, BOX, lx, lz, y, Vector3(w, h, w), PLAIN, 0.0, 0.0, 0.0, 0.31)
	_part(t, BOX, lx, lz, y, Vector3(w * 2.6, h * 0.34, w * 2.6), PLAIN, 0.0, 0.0, 0.0, 0.47)
	_beacon(t, lx, lz, y + h + 0.6, clampf(h * 0.07, 2.2, 4.5), 0.0, 1.0)


## Stand a tower up on its lot. form < 0 picks one; 0 is a plain block (what stands under a road). grand: one that stands over the
## skyline, so it takes a shape that makes one (a slanted slab, a spire, fins).
func _raise(t: Tower, form: int, grand: bool = false) -> void:
	var w := t.half.x * 2.0
	var d := t.half.y * 2.0
	var h := t.top - t.base
	var pick := _rng.randf()
	var style_pick := _rng.randf()
	var style := 0.1 if style_pick < 0.38 else (0.3 if style_pick < 0.56 else (0.5 if style_pick < 0.76 else (0.7 if style_pick < 0.83 else 0.9)))
	var glow := _rng.randf_range(0.85, 1.15)
	var open := t.head > 26.0          # room over the roof for a crown, fins and masts
	if form < 0:
		if not open:
			form = 0
		elif grand:
			form = 7 if pick < 0.3 else (3 if pick < 0.6 else (1 if pick < 0.8 else 6))
		elif pick < 0.1:
			form = 7      # a blade: a slab cut to one long diagonal
		elif pick < 0.2:
			form = 1      # a slab under a slanted top
		elif pick < 0.44:
			form = 2      # stepped back toward the top
		elif pick < 0.58:
			form = 3      # a tapering spire
		elif pick < 0.68:
			form = 4      # twin slabs
		elif pick < 0.76 and absf(w - d) < 14.0:
			form = 5      # a drum
		elif pick < 0.88:
			form = 6      # a block with fins
		else:
			form = 0
	var room := t.head
	match form:
		1:
			var cap := minf(clampf(w * _rng.randf_range(0.5, 1.1), 14.0, 70.0), minf(room - 6.0, h * 0.4))
			_part(t, BOX, 0.0, 0.0, t.base, Vector3(w, h - cap, d), SHAFT, style, glow)
			_part(t, WEDGE, 0.0, 0.0, t.top - cap, Vector3(w, cap, d), SHAFT, style, glow, PI if _rng.randf() < 0.5 else 0.0)
			if _rng.randf() < 0.6:
				var fin_h := minf(_rng.randf_range(24.0, 70.0), room - cap - 6.0)
				if fin_h > 10.0:
					var fx := (t.half.x + 1.2) * (1.0 if _rng.randf() < 0.5 else -1.0)
					_part(t, BOX, fx, t.half.y * _rng.randf_range(-0.5, 0.5), t.top - cap - 60.0, Vector3(2.4, 60.0 + cap * 0.6 + fin_h, 7.0), PLAIN, 0.0, 0.0, 0.0, 0.2)
					_beacon(t, fx, 0.0, t.top - cap * 0.4 + fin_h + 1.0, 2.8, 0.0, 1.0)
		2:
			var s1 := minf(_rng.randf_range(40.0, 120.0), h * 0.45)
			var s2 := s1 * _rng.randf_range(0.35, 0.6)
			var k1 := _rng.randf_range(0.62, 0.8)
			var k2 := k1 * _rng.randf_range(0.5, 0.72)
			var to_x := float(_rng.randi_range(-1, 1))      # the steps climb toward one side or corner, or stay in the middle
			var to_z := float(_rng.randi_range(-1, 1))
			var ox := (1.0 - k1) * t.half.x * to_x
			var oz := (1.0 - k1) * t.half.y * to_z
			var ox3 := ox + (k1 - k2) * t.half.x * to_x
			var oz3 := oz + (k1 - k2) * t.half.y * to_z
			_part(t, BOX, 0.0, 0.0, t.base, Vector3(w, h - s1, d), SHAFT, style, glow)
			_part(t, BOX, ox, oz, t.top - s1, Vector3(w * k1, s1 - s2, d * k1), SHAFT, style, glow, 0.0, 0.13)
			if _rng.randf() < 0.4:
				# the last step cut on the slant (its high side toward the way the steps climb)
				_part(t, WEDGE, ox3, oz3, t.top - s2, Vector3(w * k2, s2, d * k2), SHAFT, style, glow, PI if to_x > 0.0 else 0.0, 0.29)
				_mast(t, ox3 + w * k2 * 0.38 * (1.0 if to_x > 0.0 else -1.0), oz3, t.top, _rng.randf_range(18.0, 64.0))
			else:
				_part(t, BOX, ox3, oz3, t.top - s2, Vector3(w * k2, s2, d * k2), SHAFT, style, glow, 0.0, 0.29)
				_mast(t, ox3, oz3, t.top, _rng.randf_range(18.0, 64.0))
		3:
			var m := minf(w, d)
			var s1 := minf(m * _rng.randf_range(1.6, 2.6), h * 0.3)
			var s2 := s1 * _rng.randf_range(0.5, 0.8)
			_part(t, BOX, 0.0, 0.0, t.base, Vector3(w, h - s1 - s2, d), SHAFT, style, glow)
			_part(t, TAPER, 0.0, 0.0, t.top - s1 - s2, Vector3(w, s1, d), SHAFT, style, glow)
			_part(t, TAPER, 0.0, 0.0, t.top - s2, Vector3(w * TAPER_TOP, s2, d * TAPER_TOP), SHAFT, style, glow, 0.0, 0.17)
			_mast(t, 0.0, 0.0, t.top, _rng.randf_range(30.0, 80.0))
		4:
			var gap := w * 0.14
			var ww := (w - gap) * 0.5
			var drop := minf(_rng.randf_range(24.0, 90.0), h * 0.3)
			_part(t, BOX, -(ww + gap) * 0.5, 0.0, t.base, Vector3(ww, h, d), SHAFT, style, glow)
			_part(t, BOX, (ww + gap) * 0.5, 0.0, t.base, Vector3(ww, h - drop, d * 0.86), SHAFT, style, glow, 0.0, 0.21)
			_part(t, BOX, 0.0, 0.0, t.base, Vector3(gap + 2.0, h - drop - _rng.randf_range(20.0, 60.0), d * 0.5), PLAIN, 0.0, 0.0, 0.0, 0.4)
			_part(t, BOX, 0.0, 0.0, t.top - drop - 14.0, Vector3(gap + 2.0, 5.0, d * 0.3), BRIDGE, 0.0, 1.0, 0.0, 0.6)
			_mast(t, -(ww + gap) * 0.5, 0.0, t.top, _rng.randf_range(20.0, 56.0))
			_beacon(t, (ww + gap) * 0.5, 0.0, t.top - drop + 1.5, 2.6, 0.0, 0.0)
		5:
			var m := minf(w, d)
			var crown := minf(_rng.randf_range(7.0, 12.0), room - 8.0)
			_part(t, DRUM, 0.0, 0.0, t.base, Vector3(m, h, m), SHAFT, 0.1 if style < 0.6 else style, glow)
			_part(t, DRUM, 0.0, 0.0, t.top - crown * 2.4, Vector3(m * 1.32, crown, m * 1.32), SHAFT, 0.1, glow * 1.1, 0.0, 0.33)
			_part(t, DRUM, 0.0, 0.0, t.top - crown * 2.4 - 1.6, Vector3(m * 1.36, 1.3, m * 1.36), LIGHT, 0.0, 1.0, 0.0, _rng.randf())
			_mast(t, 0.0, 0.0, t.top, _rng.randf_range(24.0, 60.0))
		7:
			# the blade: the long way of the lot becomes the cut, from one top corner down across the whole slab
			var cut := minf(clampf(maxf(w, d) * _rng.randf_range(1.2, 2.2), 40.0, 150.0), h * 0.45)
			var quarter := 0.0 if w >= d else PI * 0.5      # (the wedge mesh slopes along its own x)
			var size := Vector3(w, cut, d) if w >= d else Vector3(d, cut, w)
			_part(t, BOX, 0.0, 0.0, t.base, Vector3(w, h - cut, d), SHAFT, style, glow)
			_part(t, WEDGE, 0.0, 0.0, t.top - cut, size, SHAFT, style, glow, quarter + (PI if _rng.randf() < 0.5 else 0.0))
			# a fin up the high side, past the roof, a beacon at its head
			var fin_up := minf(_rng.randf_range(16.0, 60.0), room - 8.0)
			if fin_up > 8.0:
				_part(t, BOX, 0.0, 0.0, t.top - cut * 0.5, Vector3(minf(w, d) * 0.16, cut * 0.5 + fin_up, minf(w, d) * 0.16), PLAIN, 0.0, 0.0, 0.0, 0.23)
				_beacon(t, 0.0, 0.0, t.top + fin_up + 1.0, 3.0, 0.0, 1.0)
		6:
			_part(t, BOX, 0.0, 0.0, t.base, Vector3(w, h, d), SHAFT, style, glow)
			for k in _rng.randi_range(2, 4):
				var on_x := _rng.randf() < 0.5
				var sgn := 1.0 if _rng.randf() < 0.5 else -1.0
				var up := minf(_rng.randf_range(10.0, 80.0), room - 6.0)
				var run := _rng.randf_range(90.0, 260.0)
				var fx := (t.half.x + 1.4) * sgn if on_x else t.half.x * _rng.randf_range(-0.7, 0.7)
				var fz := t.half.y * _rng.randf_range(-0.7, 0.7) if on_x else (t.half.y + 1.4) * sgn
				var size := Vector3(2.8, run + up, _rng.randf_range(5.0, 9.0)) if on_x else Vector3(_rng.randf_range(5.0, 9.0), run + up, 2.8)
				_part(t, BOX, fx, fz, t.top - run, size, PLAIN, 0.0, 0.0, 0.0, 0.11 * float(k + 1))
				if up > 14.0:
					_beacon(t, fx, fz, t.top + up + 1.0, 2.6, 0.0, 1.0)
		_:
			_part(t, BOX, 0.0, 0.0, t.base, Vector3(w, h, d), SHAFT, style, glow)
			if open:
				# a lip round the roof, the plant on it, a mast or two
				_part(t, BOX, 0.0, 0.0, t.top - 3.6, Vector3(w + 2.2, 3.2, d + 2.2), PLAIN, 0.0, 0.0, 0.0, 0.5)
				var px := t.half.x * _rng.randf_range(-0.35, 0.35)
				var pz := t.half.y * _rng.randf_range(-0.35, 0.35)
				_part(t, BOX, px, pz, t.top, Vector3(w * 0.36, _rng.randf_range(5.0, 9.0), d * 0.36), PLAIN, 0.0, 0.0, 0.0, 0.7)
				for k in _rng.randi_range(1, 2):
					_mast(t, t.half.x * _rng.randf_range(-0.7, 0.7), t.half.y * _rng.randf_range(-0.7, 0.7), t.top, _rng.randf_range(16.0, 58.0))
	# a band of light round a few, a sign up the face of a few more
	if open and (form == 0 or form == 1 or form == 6) and _rng.randf() < 0.16:
		_part(t, BOX, 0.0, 0.0, t.top - _rng.randf_range(30.0, 110.0), Vector3(w + 1.6, 1.2, d + 1.6), LIGHT, 0.0, 1.0, 0.0, _rng.randf())
	if open and t.wall and _rng.randf() < 0.22:
		var face := t.half.x + 0.5
		var toward := -1.0 if t.side > 0.0 else 1.0       # the face turned to the road (its own x looks across it)
		_part(t, BOX, face * toward, t.half.y * _rng.randf_range(-0.6, 0.6), t.top - _rng.randf_range(50.0, 120.0), Vector3(0.8, _rng.randf_range(20.0, 44.0), 1.5), LIGHT, 0.0, 1.0, 0.0, _rng.randf())
	# the corners of the tall ones carry a steady red light
	if open and t.top > 120.0 and _rng.randf() < 0.5:
		for sx: float in [-1.0, 1.0]:
			_beacon(t, t.half.x * sx, t.half.y * sx, t.top + 1.2, 2.0, 0.0, 0.0)
	elif open and _rng.randf() < 0.1:
		_beacon(t, 0.0, 0.0, t.top + 3.0, 3.0, 1.0, 2.0)


# -------------------------------------------------------------------- drawing ----

func _commit() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://levels/sky_sphere/sky_tower.gdshader")
	SkyLook.paint(material)
	for k in 4:
		var places: Array = _xf[k]
		if places.is_empty():
			continue
		var cu: PackedColorArray = _cu[k]
		var co: PackedColorArray = _co[k]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.use_custom_data = true
		batch.mesh = unit_mesh(k)
		batch.instance_count = places.size()
		for i in places.size():
			batch.set_instance_transform(i, places[i])
			batch.set_instance_custom_data(i, cu[i])
			batch.set_instance_color(i, co[i])
		_show(batch, material, ["Boxes", "Wedges", "Tapers", "Drums"][k])
	if not _beacons.is_empty():
		var glow := ShaderMaterial.new()
		glow.shader = preload("res://levels/sky_sphere/sky_tower_beacon.gdshader")
		SkyLook.paint(glow)
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = quad
		batch.instance_count = _beacons.size()
		for i in _beacons.size():
			batch.set_instance_transform(i, _beacons[i])
			batch.set_instance_custom_data(i, _beacon_data[i])
		_show(batch, glow, "Beacons")
	for k in 4:
		(_xf[k] as Array).clear()
	_cu = []
	_co = []
	_beacons.clear()
	_cells.clear()


func _show(batch: MultiMesh, material: Material, title: String) -> void:
	var node := MultiMeshInstance3D.new()
	node.name = title
	node.multimesh = batch
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## The four unit meshes every part is made of: 1 m across x and z about the origin, 1 m tall from y = 0. A side face's UV is (metres along
## it from its middle, its half width at that height) in unit space, UV2.x the local axis it runs along (0 x, 1 z); roofs and undersides
## have UV = (x, z) and UV2.x = 2 (sky_tower.gdshader).
static func unit_mesh(k: int) -> ArrayMesh:
	if _meshes.is_empty():
		_meshes = [_box_mesh(1.0, 1.0, 1.0), _box_mesh(1.0, WEDGE_LOW, 1.0), _box_mesh(TAPER_TOP, 1.0, TAPER_TOP), _drum_mesh(16)]
	return _meshes[k]


## A box whose top is `top` of its base across x and z (a taper), and whose +x side is `low` of its height (a slanted top).
static func _box_mesh(top: float, low: float, top_z: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx := 0.5 * top
	var hz := 0.5 * top_z
	# corners: the base, then the top (the +x pair lower for a wedge)
	var b: Array[Vector3] = [Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)]
	var t: Array[Vector3] = [Vector3(-hx, 1.0, -hz), Vector3(hx, low, -hz), Vector3(hx, low, hz), Vector3(-hx, 1.0, hz)]
	_side(st, b[3], b[2], t[2], t[3], 0)      # +z
	_side(st, b[1], b[0], t[0], t[1], 0)      # -z
	_side(st, b[2], b[1], t[1], t[2], 1)      # +x
	_side(st, b[0], b[3], t[3], t[0], 1)      # -x
	_flat(st, [t[0], t[3], t[2], t[1]])       # the top
	_flat(st, [b[0], b[1], b[2], b[3]])       # the underside
	return st.commit()


static func _drum_mesh(sides: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring: Array[Vector3] = []
	for i in sides + 1:
		var a := TAU * i / sides
		ring.append(Vector3(sin(a), 0.0, cos(a)) * 0.5)
	var cap: Array[Vector3] = []
	var foot: Array[Vector3] = []
	for i in sides:
		var p0 := ring[i]
		var p1 := ring[i + 1]
		var n := (p0 + p1).normalized()
		var quad: Array[Vector3] = [p0, p1, p1 + Vector3.UP, p0 + Vector3.UP]
		var arc: Array[float] = [TAU * i / sides * 0.5, TAU * (i + 1) / sides * 0.5]
		var uv: Array[Vector2] = [Vector2(arc[0], 60.0), Vector2(arc[1], 60.0), Vector2(arc[1], 60.0), Vector2(arc[0], 60.0)]
		_emit(st, quad, n, uv, 0.0)
		cap.append(p0 + Vector3.UP)
		foot.append(ring[sides - i])
	_flat(st, cap)
	_flat(st, foot)
	return st.commit()


## One side face from its four corners (base pair, then top pair above them), running along local x (axis 0) or z (1).
static func _side(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, axis: int) -> void:
	var n := (b - a).cross(d - a).normalized()
	if n.dot((a + b + c + d) * 0.25 - Vector3(0.0, 0.5, 0.0)) < 0.0:
		n = -n
	var uv: Array[Vector2] = []
	for p: Vector3 in [a, b, c, d]:
		var along := p.x if axis == 0 else p.z
		uv.append(Vector2(along, absf(along)))
	_emit(st, [a, b, c, d], n, uv, float(axis))


## A flat polygon (a roof or an underside), fanned from its first corner.
static func _flat(st: SurfaceTool, corners: Array) -> void:
	var n := Vector3.ZERO
	for i in range(1, corners.size() - 1):
		n += ((corners[i] as Vector3) - (corners[0] as Vector3)).cross((corners[i + 1] as Vector3) - (corners[0] as Vector3))
	n = n.normalized()
	var mid := Vector3.ZERO
	for p: Vector3 in corners:
		mid += p
	mid /= float(corners.size())
	if n.dot(mid - Vector3(0.0, 0.5, 0.0)) < 0.0:
		n = -n
	var uv: Array[Vector2] = []
	for p: Vector3 in corners:
		uv.append(Vector2(p.x, p.z))
	_emit(st, corners, n, uv, 2.0)


## Triangles for a convex polygon, wound so that `n` is its front (Godot's front faces are clockwise).
static func _emit(st: SurfaceTool, corners: Array, n: Vector3, uv: Array[Vector2], axis: float) -> void:
	for i in range(1, corners.size() - 1):
		var tri: Array[int] = [0, i, i + 1]
		var a: Vector3 = corners[0]
		var b: Vector3 = corners[i]
		var c: Vector3 = corners[i + 1]
		if (b - a).cross(c - a).dot(n) > 0.0:
			tri = [0, i + 1, i]
		for k: int in tri:
			st.set_normal(n)
			st.set_uv(uv[k])
			st.set_uv2(Vector2(axis, 0.0))
			st.add_vertex(corners[k])
