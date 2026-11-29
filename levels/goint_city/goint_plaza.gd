class_name GointPlaza
extends RefCounted
## The Premium Circle's furnishing (goint_corner.gd lays its paving): the reflecting pool on the slice's axis toward -z with its two rows of arcing jets, lawn petals between the spokes,
## and clipped topiary in white planters. Builds into the kit given; the caller flushes it.

const POOL_X := 9.0              # the pool's half width
const POOL_Z0 := -30.0           # its end by the statue
const POOL_Z1 := -94.0           # its end by the ring road
const RIM_H := 0.45              # the rim's height above the paving
const WATER := 0.33              # the water's surface above the paving
const JET_STEP := 5.4
const LAWN_R0 := 40.0
const LAWN_R1 := 91.0
const LAWN_WALK := 16.5          # the paved way along each spoke's axis, half width


static func build(kit: GointKit, world: World, y0: float) -> void:
	_pool(kit, world, y0)
	_jets(kit, y0)
	_lawns(kit, world, y0)
	_topiary(kit, world, y0)


static func _pool(kit: GointKit, world: World, y0: float) -> void:
	var rect := PackedVector2Array([Vector2(-POOL_X, POOL_Z0), Vector2(POOL_X, POOL_Z0), Vector2(POOL_X, POOL_Z1), Vector2(-POOL_X, POOL_Z1)])
	var loop := GointKit.rounded(rect, 3.0, 0.8)
	var prof := PackedVector3Array([Vector3(0.0, 0.0, 0.7), Vector3(0.0, RIM_H - 0.08, 1.0), Vector3(-0.03, RIM_H - 0.02, 1.0), Vector3(-0.09, RIM_H, 1.0), Vector3(-0.52, RIM_H, 1.0), Vector3(-0.58, RIM_H - 0.04, 0.95), Vector3(-0.6, RIM_H - 0.08, 0.9), Vector3(-0.6, WATER - 0.05, 0.7)])
	kit.sweep(&"stone", loop, prof, true, Color.WHITE, y0)
	kit.sweep(&"gold", GointKit.offset(loop, -0.3, true), PackedVector3Array([Vector3(0.04, RIM_H + 0.002, 1.0), Vector3(-0.04, RIM_H + 0.002, 1.0)]), true, Color.WHITE, y0)
	var water := GointKit.loop_out(GointKit.offset(loop, -0.6, true))
	kit.cap(&"water", water, y0 + WATER, true, Color.WHITE)
	kit.solid_band(loop, 0.0, -0.6, -1.0, y0 + RIM_H, true)
	kit.take_pieces(world, "goint_pool")


## Two rows of jets arcing in from the long rims to land in a line down the middle, a gold nozzle at each foot
static func _jets(kit: GointKit, y0: float) -> void:
	var p := kit.part(&"jet")
	var n := int((POOL_Z0 - POOL_Z1 - 10.0) / JET_STEP) + 1
	for side: float in [-1.0, 1.0]:
		for i in n:
			var z := POOL_Z1 + 5.0 + JET_STEP * i
			var a := Vector3((POOL_X - 0.75) * side, y0 + RIM_H + 0.12, z)
			var b := Vector3(1.4 * side, y0 + WATER, z + 1.2 * side)
			_jet(p, a, b, 3.1)
			kit.lathe(&"gold", Vector3(a.x, y0 + RIM_H - 0.02, a.z), PackedVector3Array([Vector3(0.14, 0.0, 0.8), Vector3(0.11, 0.1, 1.0), Vector3(0.06, 0.16, 1.0), Vector3(0.0, 0.17, 1.0)]), 10, Color.WHITE)


## one arc of water as a thin tube, widening as it goes. UV x: metres along, y: 0 at the nozzle to 1 where it lands
static func _jet(p: GointKit.Part, a: Vector3, b: Vector3, rise: float) -> void:
	var segs := 18
	var sides := 6
	var base := p.pos.size()
	var along := 0.0
	var prev := a
	for i in segs + 1:
		var t := float(i) / segs
		var c := a.lerp(b, t) + Vector3.UP * (4.0 * rise * t * (1.0 - t))
		var dt := (b - a) + Vector3.UP * (4.0 * rise * (1.0 - 2.0 * t))
		var fwd := dt.normalized()
		var side := fwd.cross(Vector3.UP).normalized()
		var up := side.cross(fwd)
		along += c.distance_to(prev)
		prev = c
		var r := lerpf(0.045, 0.13, t * t)
		for k in sides:
			var ang := TAU * float(k) / sides
			var nrm := side * cos(ang) + up * sin(ang)
			p.add(c + nrm * r, nrm, fwd, Vector2(along, t), Color.WHITE)
	for i in segs:
		for k in sides:
			var a0 := base + i * sides + k
			var a1 := base + i * sides + (k + 1) % sides
			var b0 := a0 + sides
			var b1 := a1 + sides
			var fn := p.nrm[a0] + p.nrm[a1]
			p.tri(a0, b0, b1, fn)
			p.tri(a0, b1, a1, fn)


## Lawn petals between the spokes, each on a low stone edge. Their sides run parallel to the spokes, LAWN_WALK either side of each spoke's axis, so every spoke crosses the plaza on a
## broad paved way (the slice's carries the pool and its trees).
static func _lawns(kit: GointKit, _world: World, y0: float) -> void:
	for i in 6:
		var b0 := PI + TAU * i / 6.0
		var b1 := b0 + TAU / 6.0
		var poly := PackedVector2Array()
		poly.append_array(GointKit.arc(Vector2.ZERO, LAWN_R1, b0 + asin(LAWN_WALK / LAWN_R1), b1 - asin(LAWN_WALK / LAWN_R1), 2.0))
		poly.append_array(GointKit.arc(Vector2.ZERO, LAWN_R0, b1 - asin(LAWN_WALK / LAWN_R0), b0 + asin(LAWN_WALK / LAWN_R0), 2.0))
		var loop := GointKit.rounded(poly, 5.0, 1.2)
		kit.cap(&"lawn", GointKit.offset(loop, -0.22, true), y0 + 0.06, true, Color.WHITE)
		kit.sweep(&"stone", loop, PackedVector3Array([Vector3(0.0, 0.0, 0.8), Vector3(0.0, 0.08, 1.0), Vector3(-0.03, 0.11, 1.0), Vector3(-0.22, 0.11, 1.0), Vector3(-0.24, 0.06, 0.8)]), true, Color(0.95, 0.95, 0.95), y0)


## Lollipop trees in white planters with gold rims: two rows along the pool, and a ring round the plinth
static func _topiary(kit: GointKit, world: World, y0: float) -> void:
	var spots: Array[Vector2] = []
	var n := int((POOL_Z0 - POOL_Z1) / 9.0)
	for side: float in [-1.0, 1.0]:
		for i in n:
			spots.append(Vector2(12.9 * side, POOL_Z1 + 4.0 + 9.0 * i))
	for i in 12:
		var a := TAU * (float(i) + 0.5) / 12.0
		if absf(wrapf(a - PI, -PI, PI)) < 0.35:
			continue          # (the pool's end)
		spots.append(Vector2(sin(a), cos(a)) * 33.0)
	for s in spots:
		var at := Vector3(s.x, y0, s.y)
		kit.lathe(&"enamel", at, PackedVector3Array([Vector3(1.05, 0.0, 0.7), Vector3(1.15, 0.08, 0.9), Vector3(1.6, 0.8, 1.0), Vector3(1.68, 0.92, 1.0)]), 24, Color.WHITE)
		kit.lathe(&"gold", at, PackedVector3Array([Vector3(1.68, 0.92, 1.0), Vector3(1.72, 0.98, 1.0), Vector3(1.6, 1.02, 1.0), Vector3(1.5, 0.98, 0.85)]), 24, Color.WHITE)
		kit.cap(&"render", GointKit.circle(Vector2(s.x, s.y), 1.5, 0.5), y0 + 0.9, true, Color(0.5, 0.42, 0.34), 0.7)
		kit.lathe(&"render", at, PackedVector3Array([Vector3(0.16, 0.9, 0.6), Vector3(0.13, 3.6, 0.85), Vector3(0.1, 4.2, 0.6)]), 8, Color(0.78, 0.76, 0.72))
		var ball := PackedVector3Array()
		for k in 11:
			var ph := PI * float(k) / 10.0 - PI * 0.5
			ball.append(Vector3(cos(ph) * 2.0, 5.6 + sin(ph) * 1.85, 0.55 + 0.45 * (sin(ph) * 0.5 + 0.5)))
		kit.lathe(&"leaf", at, ball, 30, Color.WHITE)
		kit.pieces.append(_disc_piece(s, 1.6, y0, y0 + 1.0))
	kit.take_pieces(world, "goint_planter")


static func _disc_piece(c: Vector2, r: float, y0: float, y1: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for k in 10:
		var a := TAU * k / 10.0
		var q := c + Vector2(sin(a), cos(a)) * r
		pts.append(Vector3(q.x, y0, q.y))
		pts.append(Vector3(q.x, y1, q.y))
	return pts
