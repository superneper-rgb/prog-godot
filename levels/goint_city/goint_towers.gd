class_name GointTowers
extends RefCounted
## GOINT CITY's towers, the Ratchet & Clank way (user, 2026-11-23: the first slice was "alright but it could definitely be a lot more quirked up", Ratchet & Clank style cities). Round, chunky,
## clustered and never plain: pods on stalks, stacks of fat and thin drums under onion domes, shafts wearing tilted rings that turn, bulbs on necks, tapering sails. Every one gets
## R&C's clutter: gold collars with GOINT-blue glow strips under them, fins, hoses running up the side, antennas with flashing beacons. The walls are punched with rows of window slots
## (goint_solid.gdshader's windows). A tower is built round a vertical axis at `at` (its foot) into the kit; the turning parts and the disco balls are their own nodes under the level.
## far: the skyline's version (fewer sides, no clutter, nothing moves, no shadow stand-in).

enum Kind { POD, STACK, RINGS, BULB, SAIL, DISCO }

const ACCENTS: Array[StringName] = [&"gold", &"orange", &"teal"]
## the walls' tints (linear, on the white enamel): mostly white, then the pastels of a Ratchet & Clank skyline (sky, cream, mint, peach, lilac)
const TINTS: Array[Color] = [Color(1, 1, 1), Color(1, 1, 1), Color(1, 1, 1), Color(0.8, 0.89, 1.0), Color(1.0, 0.92, 0.78), Color(0.82, 0.97, 0.88), Color(1.0, 0.85, 0.77), Color(0.91, 0.86, 1.0)]


class Ctx:
	var kit: GointKit
	var lv: GointCityLevel
	var rng: RandomNumberGenerator
	var far := false
	var moving := true              # ring decks turn (false: built still into the kit, for a spoke that is copied six times)
	var lite := false               # the copied boulevards' version: fewer sides, no fins, hoses or glow strips (they are 150 m and more from the slice's street)
	var seam := 0.0                 # the bearing the lathes' seams face (away from the plaza)
	var u0 := 0.0
	var wall: StringName = &"tower"
	var accent: StringName = &"gold"
	var tint := Color.WHITE
	var sil := PackedVector3Array()     # the silhouette as the sun sees it (radius, height): one shadow stand-in at the end

	func seg(r: float) -> int:
		if far:
			return 12
		if lite:
			return clampi(int(r * 1.6), 10, 16)
		return clampi(int(r * 2.4), 12, 28)

	func plain() -> bool:      # no small clutter
		return far or lite


## A tower of `kind`, h tall (to its roof line; domes, spires and antennas stand above it), r its footprint's radius
static func tower(kit: GointKit, lv: GointCityLevel, at: Vector3, kind: int, h: float, r: float, rng: RandomNumberGenerator, far: bool = false, moving: bool = true, lite: bool = false) -> void:
	var c := Ctx.new()
	c.kit = kit
	c.lv = lv
	c.rng = rng
	c.far = far
	c.lite = lite
	c.moving = moving and not far
	c.seam = atan2(at.x, at.z)
	c.u0 = rng.randf() * 60.0
	c.wall = &"tower" if rng.randf() < 0.6 else &"tower_b"
	c.accent = ACCENTS[rng.randi() % ACCENTS.size()]
	c.tint = TINTS[rng.randi() % TINTS.size()]
	match kind:
		Kind.POD:
			_pod(c, at, h, r, false)
		Kind.DISCO:
			_pod(c, at, h, r, true)
		Kind.STACK:
			_stack(c, at, h, r)
		Kind.RINGS:
			_rings(c, at, h, r)
		Kind.BULB:
			_bulb(c, at, h, r)
		Kind.SAIL:
			_sail(c, at, h, r)
	if not far and c.sil.size() > 1:
		kit.lathe(&"proxy", at, c.sil, 8, Color.WHITE)


# ---- the kinds --------------------------------------------------------------------------------------------------------------------------------------------------------

## A pod on a stalk: a flared foot, a slim windowed stem with fins and collars, and up top a saucer: a bowl underneath (glowing ring), a band of glass, a domed lid and an antenna.
## disco: the pod is a giant mirror ball instead (the founder's own motif)
static func _pod(c: Ctx, at: Vector3, h: float, r: float, disco: bool) -> void:
	var rs := r * 0.5
	var pr := r * 1.55
	var lid := pr * 0.5
	var pod_h := (pr * 2.0 + 1.0) if disco else (6.4 + lid)
	var yp := h - pod_h
	_foot(c, at, r * 0.85, rs)
	_wall(c, at, [Vector2(rs * 1.04, 3.0), Vector2(rs * 0.96, yp)])
	_collars(c, at, rs, 3.0, yp - 3.0, 14.0)
	if not c.plain():
		_fins(c, at, rs, 3.0, yp * 0.62, r * 0.42, 0.15, 3 + c.rng.randi() % 2)
		_pipes(c, at, rs, 3.0, yp - 1.0)
	elif c.lite:
		_fins(c, at, rs, 3.0, yp * 0.62, r * 0.42, 0.15, 3)
	if disco:
		# a cup that holds the ball, and the ball
		_lathe(c, &"gold", at + Vector3(0, yp - 1.0, 0), [Vector2(rs, 0.0), Vector2(rs + 0.6, 0.4), Vector2(pr * 0.55, 1.2), Vector2(pr * 0.62, 1.9), Vector2(pr * 0.5, 2.0)], 0.85)
		_glow_ring(c, at + Vector3(0, yp - 0.2, 0), rs + 0.9)
		_disco_ball(c, at + Vector3(0, yp + pr, 0), pr)
		c.sil.append_array(PackedVector3Array([Vector3(rs, 0.0, 1.0), Vector3(rs, yp, 1.0), Vector3(pr, yp + pr, 1.0), Vector3(0.0, yp + pr * 2.0, 1.0)]))
		return
	# the saucer: bowl, gold rim, glass band, gold rim, lid
	_lathe(c, &"enamel", at + Vector3(0, yp, 0), [Vector2(rs, 0.0), Vector2(pr * 0.5, 0.45), Vector2(pr * 0.8, 1.4), Vector2(pr * 0.97, 2.3), Vector2(pr, 2.6)], 0.8)
	_glow_ring(c, at + Vector3(0, yp + 0.55, 0), pr * 0.52)
	_lathe(c, &"gold", at + Vector3(0, yp + 2.6, 0), [Vector2(pr, 0.0), Vector2(pr + 0.3, 0.12), Vector2(pr + 0.3, 0.32), Vector2(pr - 0.15, 0.4)])
	_lathe(c, &"glass", at + Vector3(0, yp + 3.0, 0), [Vector2(pr - 0.15, 0.0), Vector2(pr - 0.15, 3.2)])
	_lathe(c, &"gold", at + Vector3(0, yp + 6.2, 0), [Vector2(pr - 0.15, 0.0), Vector2(pr + 0.25, 0.08), Vector2(pr + 0.25, 0.25), Vector2(pr, 0.3)])
	_dome(c, c.accent if c.accent != &"gold" else &"enamel", at + Vector3(0, yp + 6.5, 0), pr, lid)
	_antenna(c, at + Vector3(0, yp + 6.5 + lid - 0.2, 0), maxf(6.0, r * 1.2))
	c.sil.append_array(PackedVector3Array([Vector3(rs, 0.0, 1.0), Vector3(rs, yp, 1.0), Vector3(pr, yp + 2.6, 1.0), Vector3(pr, yp + 6.5, 1.0), Vector3(0.0, yp + 6.5 + lid, 1.0)]))


## Drums stacked fat and thin with pinched waists between (a gold collar and a glow strip in each), an onion dome on top with a spire, hoses up the lower drums
static func _stack(c: Ctx, at: Vector3, h: float, r: float) -> void:
	var n := 3 + c.rng.randi() % 2
	var pattern: Array[float] = [1.0, 0.78, 0.9, 0.62, 0.72]
	var dome_r := r * pattern[n - 1] * 1.05
	var dome_h := dome_r * 2.1
	var body := h - dome_h * 0.6
	_foot(c, at, r * 1.06, r)
	var y := 1.8
	var each := (body - y) / n
	for i in n:
		var rr := r * pattern[i]
		var y1 := y + each - 1.6
		# a barrel: a little fuller in its middle
		var pts: Array[Vector2] = []
		for k in 5:
			var t := float(k) / 4.0
			pts.append(Vector2(rr * (1.0 + 0.06 * sin(PI * t)), lerpf(y, y1, t)))
		_wall(c, at, pts)
		c.sil.append(Vector3(rr * 1.06, y, 1.0))
		c.sil.append(Vector3(rr * 1.06, y1, 1.0))
		if i < n - 1:
			var rn := r * pattern[i + 1]
			var pinch := minf(rr, rn) * 0.8
			_lathe(c, &"enamel", at + Vector3(0, y1, 0), [Vector2(rr, 0.0), Vector2(rr - 0.3, 0.25), Vector2(pinch, 0.7), Vector2(pinch, 0.9), Vector2(rn - 0.3, 1.35), Vector2(rn, 1.6)], 0.85)
			_collar(c, at, pinch, y1 + 0.55, 0.5 + 0.2 * rr / r, 0.5)
		else:
			_collar(c, at, rr, y1 - 0.4, 0.8, 1.0)
		y = y1 + 1.6
	if not c.plain():
		_pipes(c, at, r * pattern[0] * 1.06, 2.0, each * 1.6)
	var top := y - 1.6
	_lathe(c, c.accent, at + Vector3(0, top, 0), _onion(dome_r, dome_h))
	_spire(c, at + Vector3(0, top + dome_h - 0.3, 0), dome_r * 0.9)
	c.sil.append(Vector3(dome_r * 1.15, top + dome_h * 0.25, 1.0))
	c.sil.append(Vector3(0.0, top + dome_h, 1.0))


## A windowed shaft wearing three tilted ring decks (white tops, gold edges, glow underneath) that turn slowly round it, a glass dome and an antenna on top
static func _rings(c: Ctx, at: Vector3, h: float, r: float) -> void:
	var rs := r * 0.66
	var top := h * 0.9
	_foot(c, at, r * 0.9, rs)
	_wall(c, at, [Vector2(rs * 1.05, 3.0), Vector2(rs * 0.95, top)])
	_collar(c, at, rs * 0.95, top - 1.0, 0.7, 1.0)
	for k in 3:
		var y := h * (0.3 + 0.2 * k)
		_collar(c, at, rs * (1.05 - 0.1 * y / top), y - 1.8, 0.5, 0.6)
		_deck(c, at + Vector3(0, y, 0), rs * (1.05 - 0.1 * y / top) + 0.8, r * (1.7 + 0.15 * k), deg_to_rad(9.0 + 4.0 * k), c.rng.randf() * TAU, (0.05 + 0.03 * k) * (1.0 if k % 2 == 0 else -1.0))
	_dome(c, &"teal", at + Vector3(0, top, 0), rs * 0.95, rs * 0.8)
	_antenna(c, at + Vector3(0, top + rs * 0.8 - 0.3, 0), maxf(7.0, r))
	c.sil.append_array(PackedVector3Array([Vector3(rs, 0.0, 1.0), Vector3(rs, top, 1.0), Vector3(0.0, top + rs * 0.8, 1.0)]))


## A bulb on a finned neck: an egg of windows, a gold cap and a spire
static func _bulb(c: Ctx, at: Vector3, h: float, r: float) -> void:
	var rn := r * 0.42
	var rb := r * 1.25
	var y0 := h * 0.24
	_foot(c, at, r * 0.8, rn)
	_lathe(c, &"enamel", at, [Vector2(rn * 1.05, 2.5), Vector2(rn, y0)])
	if not c.far:
		_fins(c, at, rn, 2.5, y0 + 2.0, r * 0.5, 0.25, 4 if c.lite else 6)
	_collar(c, at, rn, y0 - 0.8, 0.7, 1.0)
	var pts: Array[Vector2] = []
	for k in 13:
		var t := float(k) / 12.0
		pts.append(Vector2(rb * pow(sin(PI * (0.08 + 0.84 * t)), 0.72), lerpf(y0, h, t)))
	_wall(c, at, pts)
	var cap := pts[pts.size() - 1].x
	_lathe(c, &"gold", at + Vector3(0, h, 0), [Vector2(cap + 0.25, -0.3), Vector2(cap + 0.3, 0.2), Vector2(cap * 0.7, 1.4), Vector2(cap * 0.25, 2.2), Vector2(0.0, 2.5)])
	_spire(c, at + Vector3(0, h + 2.2, 0), r * 0.8)
	c.sil.append_array(PackedVector3Array([Vector3(rn, 0.0, 1.0), Vector3(rn, y0, 1.0), Vector3(rb, (y0 + h) * 0.5, 1.0), Vector3(cap, h, 1.0), Vector3(0.0, h + 2.5, 1.0)]))


## A sail: a lens-shaped footprint tapering and thinning as it rises, banded in gold, turned broadside to the statue, a spire on its tip
static func _sail(c: Ctx, at: Vector3, h: float, r: float) -> void:
	var foot := PackedVector2Array()
	var n := 14 if c.far else 28
	for i in n:
		var a := TAU * float(i) / n
		# a lens: wide along x, thin along z, its tips rounded
		foot.append(Vector2(sin(a) * r, cos(a) * r * 0.42 * (0.35 + 0.65 * absf(cos(a)))))
	var yaw := c.seam                   # broadside to the plaza (its wide axis runs round it)
	var b := Basis(Vector3.UP, yaw)
	var levels := 10
	var band := 11.0
	var y := 0.0
	while y < h - 0.5:
		var y1 := minf(y + band, h)
		var key := c.wall
		var g0 := y1 - 1.0
		_sail_part(c, at, foot, b, h, y, g0, key, levels)
		_sail_part(c, at, foot, b, h, g0, y1, c.accent if c.accent != &"teal" else &"gold", 2)
		y = y1
	var tip := _sail_scale(h, h)
	_spire(c, at + Vector3(0, h, 0), maxf(4.0, r * tip.x * 0.9))
	c.sil.append_array(PackedVector3Array([Vector3(r * 0.7, 0.0, 1.0), Vector3(r * 0.45, h * 0.5, 1.0), Vector3(r * 0.2, h, 1.0)]))


static func _sail_scale(h: float, y: float) -> Vector2:
	var t := clampf(y / h, 0.0, 1.0)
	return Vector2(1.0 - 0.72 * pow(t, 1.5), 1.0 - 0.5 * t)


static func _sail_part(c: Ctx, at: Vector3, foot: PackedVector2Array, b: Basis, h: float, y0: float, y1: float, key: StringName, levels: int) -> void:
	var rings: Array[PackedVector3Array] = []
	for j in levels + 1:
		var y := lerpf(y0, y1, float(j) / levels)
		var s := _sail_scale(h, y)
		var ring := PackedVector3Array()
		for q in foot:
			ring.append(at + b * Vector3(q.x * s.x, y, q.y * s.y))
		rings.append(ring)
	c.kit.loft(key, rings, c.tint if key == c.wall else Color.WHITE)


# ---- parts ------------------------------------------------------------------------------------------------------------------------------------------------------------

## a lathe from (radius, height) points, occlusion `ao` at the first point and 1 after it
static func _lathe(c: Ctx, key: StringName, at: Vector3, pts: Array, ao: float = 1.0, tint: Color = Color.WHITE) -> void:
	var prof := PackedVector3Array()
	for i in pts.size():
		var p: Vector2 = pts[i]
		prof.append(Vector3(p.x, p.y, ao if i == 0 else 1.0))
	var r := 0.0
	for p: Vector2 in pts:
		r = maxf(r, p.x)
	c.kit.lathe(key, at, prof, c.seg(r), tint, c.seam, c.u0)


## the windowed wall: its points (radius, height) from the foot up
static func _wall(c: Ctx, at: Vector3, pts: Array) -> void:
	_lathe(c, c.wall, at, pts, 0.8, c.tint)


## where the tower meets the roof it stands on: a broad stepped plinth with a gold band, closing in to the shaft's radius rs
static func _foot(c: Ctx, at: Vector3, r: float, rs: float) -> void:
	_lathe(c, &"enamel", at, [Vector2(r, -0.6), Vector2(r, 0.9), Vector2(r - 0.15, 1.1)], 0.7)
	_lathe(c, &"gold", at + Vector3(0, 1.1, 0), [Vector2(r - 0.15, 0.0), Vector2(r - 0.15, 0.25), Vector2(r - 0.35, 0.3)])
	_lathe(c, &"enamel", at + Vector3(0, 1.4, 0), [Vector2(r - 0.35, 0.0), Vector2(lerpf(r, rs, 0.6), 0.6), Vector2(rs + 0.2, 1.4), Vector2(rs, 1.7)])
	c.sil.append(Vector3(r, -0.6, 1.0))
	c.sil.append(Vector3(r, 1.2, 1.0))


## a gold collar round a shaft of radius rr at height y (local to at): it stands out `depth`, a round nose `hgt` tall, a GOINT-blue glow strip under it
static func _collar(c: Ctx, at: Vector3, rr: float, y: float, depth: float, hgt: float) -> void:
	var pts: Array = [Vector2(rr - 0.1, 0.0), Vector2(rr + depth * 0.6, 0.0)]
	for i in range(1, 6):
		var a := PI * float(i) / 6.0 - PI * 0.5
		pts.append(Vector2(rr + depth * 0.6 + cos(a) * depth * 0.4, hgt * 0.5 + sin(a) * hgt * 0.5))
	pts.append(Vector2(rr + depth * 0.6, hgt))
	pts.append(Vector2(rr - 0.1, hgt))
	_lathe(c, &"gold", at + Vector3(0, y, 0), pts, 0.8)
	if not c.plain():
		_glow_ring(c, at + Vector3(0, y - 0.32, 0), rr + 0.03)


## collars up a shaft every `step` metres between y0 and y1
static func _collars(c: Ctx, at: Vector3, rr: float, y0: float, y1: float, step: float) -> void:
	var n := int((y1 - y0) / (step * (1.8 if c.plain() else 1.0)))
	for i in range(1, n + 1):
		_collar(c, at, rr, y0 + (y1 - y0) * float(i) / (n + 1), 0.45, 0.6)


static func _glow_ring(c: Ctx, at: Vector3, rr: float) -> void:
	c.kit.lathe(&"glow", at, PackedVector3Array([Vector3(rr, 0.0, 1.0), Vector3(rr, 0.22, 1.0)]), c.seg(rr), Color.WHITE, c.seam)


## a dome: radius rr at its foot, hh tall
static func _dome(c: Ctx, key: StringName, at: Vector3, rr: float, hh: float) -> void:
	var pts: Array = []
	for k in 9:
		var a := PI * 0.5 * float(k) / 8.0
		pts.append(Vector2(cos(a) * rr, sin(a) * hh))
	_lathe(c, key, at, pts)


## an onion dome's profile: swelling past its foot, then drawing in to a point
static func _onion(rr: float, hh: float) -> Array:
	var shape: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(1.14, 0.1), Vector2(1.2, 0.22), Vector2(1.13, 0.38), Vector2(0.88, 0.56), Vector2(0.55, 0.72), Vector2(0.28, 0.84),
		Vector2(0.12, 0.93), Vector2(0.0, 1.0)]
	var out: Array = []
	for s in shape:
		out.append(Vector2(s.x * rr, s.y * hh))
	return out


## a gold spire: a fluted cone, a ball, a beacon
static func _spire(c: Ctx, at: Vector3, l: float) -> void:
	_lathe(c, &"gold", at, [Vector2(l * 0.09, 0.0), Vector2(l * 0.05, l * 0.3), Vector2(l * 0.02, l), Vector2(0.0, l + 0.1)])
	_ball(c, &"gold", at + Vector3(0, l * 0.42, 0), maxf(0.35, l * 0.07))
	_beacon(c, at + Vector3(0, l + 0.35, 0), 0.35)


## an antenna: a steel mast with a cross ring, a ball and a beacon on top
static func _antenna(c: Ctx, at: Vector3, l: float) -> void:
	_lathe(c, &"steel", at, [Vector2(0.3, 0.0), Vector2(0.14, l * 0.6), Vector2(0.07, l)])
	if not c.plain():
		_lathe(c, &"steel", at + Vector3(0, l * 0.45, 0), [Vector2(0.15, 0.0), Vector2(1.1, 0.15), Vector2(1.1, 0.3), Vector2(0.15, 0.35)])
		_ball(c, &"enamel", at + Vector3(0, l * 0.75, 0), 0.4)
	_beacon(c, at + Vector3(0, l + 0.2, 0), 0.4)


static func _ball(c: Ctx, key: StringName, at: Vector3, rr: float, ao: float = 1.0) -> void:
	var prof := PackedVector3Array()
	for k in 7:
		var ph := -PI * 0.5 + PI * float(k) / 6.0
		prof.append(Vector3(cos(ph) * rr, sin(ph) * rr, ao))
	c.kit.lathe(key, at, prof, 8 if c.plain() else 12, Color.WHITE)


## a flashing beacon: its beat comes from where it stands (goint_beacon.gdshader reads it from the vertex alpha)
static func _beacon(c: Ctx, at: Vector3, rr: float) -> void:
	_ball(c, &"beacon", at, rr, goint_beat(at))


static func goint_beat(at: Vector3) -> float:
	return fposmod(at.x * 0.137 + at.z * 0.071 + at.y * 0.013, 1.0)


## n tapering fins round a shaft of radius rr from y0 to y1, standing out d0 at the foot and d1 at the top, in the tower's accent
static func _fins(c: Ctx, at: Vector3, rr: float, y0: float, y1: float, d0: float, d1f: float, n: int) -> void:
	var d1 := d0 * d1f
	var th := clampf(rr * 0.09, 0.3, 0.7)
	for i in n:
		var a := c.seam + PI / n + TAU * float(i) / n
		var out := Vector3(sin(a), 0.0, cos(a))
		var side := Vector3(cos(a), 0.0, -sin(a)) * th * 0.5
		var bp := at + out * (rr - 0.2) + Vector3.UP * y0
		var tp := at + out * (rr - 0.2) + Vector3.UP * y1
		c.kit.hexa(c.accent, PackedVector3Array([bp - side, bp + side, bp + side + out * d0, bp - side + out * d0]),
			PackedVector3Array([tp - side, tp + side, tp + side + out * d1, tp - side + out * d1]), Color.WHITE)


## two hoses up the side of a shaft (R&C's hoses and pipes), white with gold brackets, on the side away from the plaza
static func _pipes(c: Ctx, at: Vector3, rr: float, y0: float, y1: float) -> void:
	for k in 2:
		var a := c.seam + (k - 0.5) * 0.32
		var p := at + Vector3(sin(a), 0.0, cos(a)) * (rr + 0.55)
		c.kit.lathe(&"steel", p + Vector3(0, y0, 0), PackedVector3Array([Vector3(0.34, 0.0, 0.8), Vector3(0.34, y1 - y0, 1.0)]), 8, Color.WHITE)
		var y := y0 + 2.0
		while y < y1 - 1.0:
			c.kit.lathe(&"gold", p + Vector3(0, y, 0), PackedVector3Array([Vector3(0.48, 0.0, 0.9), Vector3(0.48, 0.3, 1.0), Vector3(0.0, 0.3, 1.0)]), 8, Color.WHITE)
			y += 7.0


## A ring deck round the shaft at `at`, tilted by `tilt` toward bearing `dir` and turning at `spin` radians a second (its own node, the level turns it); on far towers it is
## built into the kit and stays still
static func _deck(c: Ctx, at: Vector3, ri: float, ro: float, tilt: float, dir: float, spin: float) -> void:
	var k := GointKit.new()
	var prof := PackedVector3Array([Vector3(ri, -0.9, 0.7), Vector3(ro - 1.2, -0.7, 0.85), Vector3(ro - 0.3, -0.35, 0.95)])
	for i in range(1, 6):
		var a := PI * float(i) / 6.0 - PI * 0.5
		prof.append(Vector3(ro - 0.3 + cos(a) * 0.3, sin(a) * 0.5, 1.0))
	prof.append(Vector3(ro - 0.6, 0.55, 1.0))
	var s := c.seg(ro)
	k.lathe(&"enamel", Vector3.ZERO, PackedVector3Array([prof[0], prof[1], prof[2]]), s, Color.WHITE)
	k.lathe(&"gold", Vector3.ZERO, prof.slice(2), s, Color.WHITE)
	k.lathe(&"roof", Vector3.ZERO, PackedVector3Array([Vector3(ro - 0.6, 0.55, 1.0), Vector3(ri, 0.55, 0.85)]), s, Color.WHITE)
	k.lathe(&"glow", Vector3(0, -0.92, 0), PackedVector3Array([Vector3(ri + 1.6, 0.0, 1.0), Vector3(ri + 1.0, 0.0, 1.0)]), s, Color.WHITE)
	var turn := Basis(Vector3(cos(dir), 0.0, -sin(dir)), tilt)
	if not c.moving:
		k.transform_parts(Transform3D(turn, at))
		c.kit.merge(k)
		return
	k.transform_parts(Transform3D(turn, Vector3.ZERO))
	var node := Node3D.new()
	node.name = "Deck"
	node.position = at
	c.lv.add_child(node)
	var mi := k.flush(node, c.lv.gl.mats, "DeckMesh", false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.lv.add_mover(node, spin, 0.0)


static func _disco_ball(c: Ctx, at: Vector3, rr: float) -> void:
	disco_ball(c.lv, at, rr, c.far)


## a giant mirror ball (goint_disco.gdshader) centred at `at`, its own node under the level
static func disco_ball(lv: GointCityLevel, at: Vector3, rr: float, far: bool, key: StringName = &"disco") -> void:
	var m := SphereMesh.new()
	m.radius = rr
	m.height = rr * 2.0
	m.radial_segments = 32 if far else 48
	m.rings = 16 if far else 24
	var mi := MeshInstance3D.new()
	mi.name = "DiscoBall"
	mi.mesh = m
	mi.material_override = lv.gl.mats[key]
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	lv.add_child(mi)


# ---- greenery ---------------------------------------------------------------------------------------------------------------------------------------------------------

## Trailing plants hanging over an edge (R&C's plant life growing on the buildings): strands every ~1 m along the path, d outward of it, from y down about lmax metres, each a
## narrow two-sided strip with a ragged end
static func vines(kit: GointKit, path: PackedVector2Array, closed: bool, y: float, d: float, lmax: float, rng: RandomNumberGenerator, cover: float = 0.75) -> void:
	var p := kit.part(&"leaf")
	var off := GointKit.offset(path, d, closed)
	var n := off.size()
	var m := n if closed else n - 1
	for i in m:
		var a := off[i]
		var b := off[(i + 1) % n]
		var l := a.distance_to(b)
		var steps := maxi(1, int(l / 1.0))
		var t2 := (b - a) / l
		var out := Vector3(t2.y, 0.0, -t2.x)
		for s in steps:
			if rng.randf() > cover:
				continue
			var q0 := a + t2 * (l * float(s) / steps)
			var q1 := a + t2 * (l * float(s + 1) / steps)
			var hang := lmax * rng.randf_range(0.55, 1.0)        # (GOINT trims even its ivy, nearly to a line)
			var tip := (q0 + q1) * 0.5
			var sway := out * rng.randf_range(0.0, 0.25)
			var v0 := Vector3(q0.x, y, q0.y)
			var v1 := Vector3(q1.x, y, q1.y)
			var v2 := Vector3(q1.x, y - hang * 0.8, q1.y) + sway
			var v3 := Vector3(tip.x, y - hang, tip.y) + sway * 1.3
			var v4 := Vector3(q0.x, y - hang * 0.75, q0.y) + sway
			for side: float in [1.0, -1.0]:
				var nn := out * side
				var tt := Vector3(t2.x, 0.0, t2.y)
				var bs := p.pos.size()
				var push := nn * 0.03
				for v: Vector3 in [v0, v1, v2, v3, v4]:
					p.add(v + push, (nn + Vector3.UP * 0.2).normalized(), tt, Vector2((v - v0).dot(tt), v.y), Color(1, 1, 1, 0.5 + 0.5 * (v.y - (y - hang)) / hang))
				p.tri(bs, bs + 1, bs + 2, nn)
				p.tri(bs, bs + 2, bs + 3, nn)
				p.tri(bs, bs + 3, bs + 4, nn)
