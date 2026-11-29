class_name GointStatue
extends RefCounted
## The founder's statue at the heart of the Premium Circle, under a silk drape (user, 2026-11-22: he is not designed yet, so the city shows him through statues, portraits, ads and his voice).
## The drape is the stand-in that fits him: his newest statue, waiting to be unveiled. Under it is a rough figure of him (the orange toads' build: a wide belly, a flat head with the two eye
## bumps, one arm thrown up in the disco point, the other on his hip), and the cloth is worked out from it the way silk would lie: each level slice of the drape is the hull of the figure there
## and of the cloth hanging from above (drifting inward a little as it falls), taut lines run from the raised finger down over the head, and where the cloth hangs free it falls into folds
## that deepen toward the plinth and pool on it. Nothing here is his design: when he is designed, the figure under the drape is replaced and the drape comes off.

const PLINTH_TOP := 13.0           # above the plaza
const DH := 0.6                    # the drape's slice height
const N := 150                     # points round each slice
const THICK := 0.45                # the cloth stands this far off what it lies on
const DRIFT := 0.1                 # metres inward per metre it hangs
const FOLDS := 19.0                # folds round the drape


## The plinth, the drape and the solids, at the plaza's middle
static func build(kit: GointKit, world: World, y0: float) -> void:
	_plinth(kit, y0)
	world.add({"kind": "disc", "cx": 0.0, "cz": 0.0, "r": 26.0, "bottom": -1.0, "top": y0 + 1.2, "tag": "goint_statue"})
	world.add({"kind": "disc", "cx": 0.0, "cz": 0.0, "r": 23.0, "bottom": -1.0, "top": y0 + 2.4, "tag": "goint_statue"})
	world.add({"kind": "disc", "cx": 0.0, "cz": 0.0, "r": 20.5, "bottom": -1.0, "top": y0 + 3.6, "tag": "goint_statue"})
	world.add({"kind": "disc", "cx": 0.0, "cz": 0.0, "r": 18.5, "bottom": -1.0, "top": y0 + PLINTH_TOP, "tag": "goint_statue"})
	world.add({"kind": "disc", "cx": 0.0, "cz": 0.0, "r": 14.0, "bottom": y0 + PLINTH_TOP, "top": y0 + PLINTH_TOP + 60.0, "tag": "goint_statue"})
	_drape(kit, Vector3(0.0, y0 + PLINTH_TOP, 0.0))


## Three broad steps, a drum with gold bands, a cornice
static func _plinth(kit: GointKit, y0: float) -> void:
	var at := Vector3(0.0, y0, 0.0)
	for st: Array in [[26.0, 0.0, 1.2], [23.0, 1.2, 2.4], [20.5, 2.4, 3.6]]:
		var r: float = st[0]
		var a: float = st[1]
		var b: float = st[2]
		kit.lathe(&"stone", at, PackedVector3Array([Vector3(r, a, 0.75), Vector3(r, b - 0.12, 1.0), Vector3(r - 0.12, b, 1.0), Vector3(r - 3.0, b, 0.9)]), 128, Color.WHITE)
	kit.lathe(&"stone", at, PackedVector3Array([Vector3(17.5, 3.6, 0.7), Vector3(17.5, 4.3, 0.9)]), 128, Color.WHITE)
	kit.lathe(&"gold", at, PackedVector3Array([Vector3(17.5, 4.3, 0.9), Vector3(17.75, 4.45, 1.0), Vector3(17.75, 4.75, 1.0), Vector3(17.5, 4.9, 0.95)]), 128, Color.WHITE)
	kit.lathe(&"enamel", at, PackedVector3Array([Vector3(17.5, 4.9, 0.95), Vector3(17.9, 8.0, 1.0), Vector3(17.6, 11.3, 1.0)]), 128, Color.WHITE)
	kit.lathe(&"gold", at, PackedVector3Array([Vector3(17.6, 11.3, 1.0), Vector3(17.85, 11.45, 1.0), Vector3(17.85, 11.75, 1.0), Vector3(17.6, 11.9, 1.0)]), 128, Color.WHITE)
	kit.lathe(&"stone", at, PackedVector3Array([Vector3(17.6, 11.9, 0.8), Vector3(18.6, 12.4, 1.0), Vector3(18.6, 12.85, 1.0), Vector3(18.45, PLINTH_TOP, 1.0), Vector3(12.0, PLINTH_TOP, 0.85)]), 128, Color.WHITE)
	# cut in gold round the drum's front, toward the boulevard: what everyone is waiting for
	GointSigns.arc_text(kit, &"gold", "UNVEILING SOON", GointSigns.CINZEL, 2.3, Vector2.ZERO, 17.8, PI, y0 + 5.55, 0.2, true)


# ---- the figure under the cloth --------------------------------------------------------------------------------------------------------------------------------------

static func _ellipsoid(pts: PackedVector3Array, c: Vector3, r: Vector3, step: float) -> void:
	var rings := maxi(6, ceili(PI * maxf(r.x, maxf(r.y, r.z)) / step))
	for i in rings + 1:
		var phi := PI * float(i) / rings
		var rr := sin(phi) * maxf(r.x, r.z)
		var n := maxi(6, ceili(TAU * rr / step))
		for k in n:
			var th := TAU * float(k) / n
			pts.append(c + Vector3(r.x * sin(phi) * cos(th), r.y * cos(phi), r.z * sin(phi) * sin(th)))


static func _capsule(pts: PackedVector3Array, a: Vector3, b: Vector3, r: float, step: float) -> void:
	var ax := b - a
	var l := ax.length()
	var d := ax / l
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	var na := maxi(1, ceili(l / step))
	var nr := maxi(6, ceili(TAU * r / step))
	for i in na + 1:
		var c := a + ax * (float(i) / na)
		for k in nr:
			var t := TAU * float(k) / nr
			pts.append(c + (u * cos(t) + v * sin(t)) * r)
	_ellipsoid(pts, a, Vector3.ONE * r, step)
	_ellipsoid(pts, b, Vector3.ONE * r, step)


## Him, roughly, facing -z (his right is +x), as point clouds on his surface, one per part the cloth falls over on its own: [body, raised arm, left eye, right eye].
## The parts overlap where they join, so their drapes run into each other there the way cloth does at a shoulder.
static func _figure() -> Array[PackedVector3Array]:
	var s := 0.8
	var body := PackedVector3Array()
	var arm := PackedVector3Array()
	var eyes: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	for side: float in [-1.0, 1.0]:
		_capsule(body, Vector3(6.5 * side, 0.8, -1.0), Vector3(7.5 * side, 9.0, 0.0), 5.0, s)
		_ellipsoid(eyes[0 if side < 0.0 else 1], Vector3(6.8 * side, 47.5, -5.5), Vector3.ONE * 3.6, s)      # the eyes, up on top of the head
	_ellipsoid(body, Vector3(0.0, 22.0, 0.5), Vector3(15.5, 15.0, 13.0), s)              # the belly
	_ellipsoid(body, Vector3(0.0, 33.0, 0.0), Vector3(13.0, 9.0, 10.5), s)               # the chest
	_ellipsoid(body, Vector3(0.0, 41.0, -1.5), Vector3(13.0, 7.5, 11.0), s)              # the head, wide and flat, no neck
	_capsule(body, Vector3(10.5, 34.0, -0.5), Vector3(15.5, 40.0, -2.0), 3.6, s)          # the right shoulder (the arm's drape runs into it)
	# the left hand on his hip
	_capsule(body, Vector3(-11.5, 32.0, -0.5), Vector3(-21.0, 26.0, 3.0), 3.2, s)
	_capsule(body, Vector3(-21.0, 26.0, 3.0), Vector3(-14.5, 18.5, -3.5), 3.0, s)
	_ellipsoid(body, Vector3(-13.5, 17.5, -4.5), Vector3.ONE * 2.8, s)
	# the right arm, thrown up: the disco point
	_capsule(arm, Vector3(11.5, 33.0, -1.0), Vector3(17.0, 44.0, -3.0), 3.2, s)
	_capsule(arm, Vector3(17.0, 44.0, -3.0), Vector3(20.5, 58.0, -4.5), 2.9, s)
	_ellipsoid(arm, Vector3(21.0, 60.5, -4.8), Vector3.ONE * 2.7, s)
	_capsule(arm, Vector3(21.2, 62.0, -5.0), Vector3(22.0, 68.0, -5.4), 1.1, s)
	return [body, arm, eyes[0], eyes[1]]


# ---- the drape -----------------------------------------------------------------------------------------------------------------------------------------------------

## the hull's distance outside a convex polygon (most positive edge distance; inside is negative)
static func _outside(q: Vector2, poly: PackedVector2Array, c: Vector2) -> float:
	var d := -INF
	var n := poly.size()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var e := (b - a)
		var nn := Vector2(e.y, -e.x).normalized()
		if nn.dot(a - c) < 0.0:
			nn = -nn
		d = maxf(d, nn.dot(q - a))
	return d


## The outline resampled into N points by length, starting where a ray from its middle toward +x meets it, running the same way round every time
static func _resample(poly: PackedVector2Array, c: Vector2) -> PackedVector2Array:
	var n := poly.size()
	var start := 0
	var start_p := poly[0]
	for i in n:
		var hit: Variant = Geometry2D.segment_intersects_segment(c, c + Vector2(10000.0, 0.0), poly[i], poly[(i + 1) % n])
		if hit != null:
			start = i
			start_p = hit
			break
	var ring := PackedVector2Array([start_p])
	for k in n:
		ring.append(poly[(start + 1 + k) % n])
	ring[ring.size() - 1] = start_p
	var total := 0.0
	for i in ring.size() - 1:
		total += ring[i].distance_to(ring[i + 1])
	var out := PackedVector2Array()
	var seg := 0
	var walked := 0.0
	for j in N:
		var want := total * float(j) / N
		while seg < ring.size() - 2 and walked + ring[seg].distance_to(ring[seg + 1]) < want:
			walked += ring[seg].distance_to(ring[seg + 1])
			seg += 1
		var l := maxf(ring[seg].distance_to(ring[seg + 1]), 0.00001)
		out.append(ring[seg].lerp(ring[seg + 1], clampf((want - walked) / l, 0.0, 1.0)))
	return out


static func _open(hull: PackedVector2Array) -> PackedVector2Array:
	if hull.size() > 1 and hull[0].is_equal_approx(hull[hull.size() - 1]):
		hull.remove_at(hull.size() - 1)
	return hull


static func _drape(kit: GointKit, at: Vector3) -> void:
	var parts := _figure()
	_lobe(kit, at, parts[0], DRIFT, true, 0)          # the body: hangs to the plinth and pools there
	_lobe(kit, at, parts[1], 0.2, false, 1)           # the arm: a tail of cloth hangs from the hand and narrows into the shoulder
	_lobe(kit, at, parts[2], 0.32, false, 2)          # the eyes: small hoods that run into the head's
	_lobe(kit, at, parts[3], 0.32, false, 3)


## One part's drape: slices from its top down, each the hull of the part there and of the cloth hanging from the slice above, until it reaches the plinth (pool) or narrows to nothing
static func _lobe(kit: GointKit, at: Vector3, pts: PackedVector3Array, drift: float, pool_on: bool, seed_: int) -> void:
	var top := 0.0
	for p in pts:
		top = maxf(top, p.y)
	var nsec := ceili(top / DH)
	var bins: Array[PackedVector2Array] = []
	bins.resize(nsec + 1)
	for i in nsec + 1:
		bins[i] = PackedVector2Array()
	for p in pts:
		bins[clampi(floori(p.y / DH), 0, nsec)].append(Vector2(p.x, p.z))
	var rows: Array[PackedVector2Array] = []
	var ys := PackedFloat32Array()
	var aos: Array[PackedFloat32Array] = []
	var cents: Array[Vector2] = []
	var prev := PackedVector2Array()
	var free := PackedFloat32Array()
	free.resize(N)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91 + seed_ * 7
	var fold_amp := PackedFloat32Array()
	for j in 64:
		fold_amp.append(0.55 + 0.45 * rng.randf())
	var amp_was := PackedFloat32Array()
	amp_was.resize(N)
	var folds := FOLDS if pool_on else 9.0
	for s in range(nsec, -1, -1):
		var y := float(s) * DH
		var cloud := bins[s].duplicate()
		var support := PackedVector2Array()
		if cloud.size() >= 3:
			support = _open(Geometry2D.convex_hull(cloud))
		if prev.size() >= 3:
			var sh: Array = Geometry2D.offset_polygon(prev, -drift * DH, Geometry2D.JOIN_ROUND)
			if not sh.is_empty():
				cloud.append_array(sh[0])
			elif pool_on:
				cloud.append_array(prev)
		if cloud.size() < 3:
			if rows.is_empty():
				continue
			break           # (narrowed to nothing: the bottom closes)
		var hull := _open(Geometry2D.convex_hull(cloud))
		prev = hull
		var grown: Array = Geometry2D.offset_polygon(hull, THICK, Geometry2D.JOIN_ROUND)
		if grown.is_empty():
			continue
		var outline: PackedVector2Array = grown[0]
		var c := Vector2.ZERO
		for q in outline:
			c += q
		c /= outline.size()
		var ring := _resample(outline, c)
		var ao := PackedFloat32Array()
		ao.resize(N)
		var pool := clampf(1.0 - y / 2.6, 0.0, 1.0) if pool_on else 0.0
		var amp_max := 1.35 if pool_on else 0.6
		for j in N:
			var q := ring[j]
			var nrm := (q - c).normalized()
			var touching := support.size() >= 3 and _outside(q, support, c) < THICK + 0.9
			free[j] = 0.0 if touching else free[j] + DH
			var th := atan2(q.y - c.y, q.x - c.x)
			var phase := th * folds + 1.6 * sin(th * 3.0 + 1.0 + float(seed_))
			var k := int(fposmod((th + PI) / TAU * folds + 0.5, folds)) % 64
			var want := minf(free[j] * 0.07, amp_max) * fold_amp[k] * (1.0 + pool * 0.8)
			var amp := lerpf(amp_was[j], want, 0.3)      # (folds start and stop gradually down the cloth, never in one slice)
			amp_was[j] = amp
			var f := sin(phase)
			ring[j] = q + nrm * (amp * f + 1.8 * pool * pool)
			ao[j] = 1.0 - 0.42 * clampf(amp / 1.35, 0.0, 1.0) * maxf(0.0, -f) - 0.12 * pool
		rows.append(ring)
		ys.append(y)
		aos.append(ao)
		cents.append(c)
	if rows.size() >= 2:
		_drape_mesh(kit, at, rows, ys, aos, cents, not pool_on)


static func _drape_mesh(kit: GointKit, at: Vector3, rows: Array[PackedVector2Array], ys: PackedFloat32Array, aos: Array[PackedFloat32Array], cents: Array[Vector2], close_bottom: bool) -> void:
	var p := kit.part(&"silk")
	var nr := rows.size()
	var grid: Array[PackedVector3Array] = []
	for i in nr:
		var row := PackedVector3Array()
		for j in N:
			row.append(at + Vector3(rows[i][j].x, ys[i], rows[i][j].y))
		grid.append(row)
	var base := p.pos.size()
	for i in nr:
		var up := grid[maxi(i - 1, 0)]
		var dn := grid[mini(i + 1, nr - 1)]
		var c3 := at + Vector3(cents[i].x, ys[i], cents[i].y)
		for j in N + 1:
			var jj := j % N
			var a := grid[i][(jj + 1) % N] - grid[i][(jj - 1 + N) % N]
			var b := up[jj] - dn[jj]
			var n := a.cross(b).normalized()
			var outw := grid[i][jj] - c3
			outw.y = 0.0
			if n.dot(outw) < 0.0:
				n = -n
			var t := a.normalized()
			p.add(grid[i][jj], n, t, Vector2(float(j) / N * 60.0, ys[i]), Color(1.0, 1.0, 1.0, aos[i][jj]))
	for i in nr - 1:
		for j in N:
			var a0 := base + i * (N + 1) + j
			var b0 := a0 + N + 1
			var fn := p.nrm[a0] + p.nrm[b0 + 1]
			p.tri(a0, b0, b0 + 1, fn)
			p.tri(a0, b0 + 1, a0 + 1, fn)
	# the top: a small dome over the fingertip's slice
	var c0 := at + Vector3(cents[0].x, ys[0] + 0.35, cents[0].y)
	var ci := p.add(c0, Vector3.UP, Vector3.RIGHT, Vector2(0.0, ys[0] + 0.35), Color.WHITE)
	for j in N:
		p.tri(ci, base + j, base + j + 1, Vector3.UP)
	if close_bottom:
		var last := nr - 1
		var cb := at + Vector3(cents[last].x, ys[last] - 0.6, cents[last].y)
		var bi := p.add(cb, Vector3.DOWN, Vector3.RIGHT, Vector2(0.0, ys[last] - 0.6), Color(1.0, 1.0, 1.0, 0.7))
		var rb := base + last * (N + 1)
		for j in N:
			p.tri(bi, rb + j, rb + j + 1, Vector3.DOWN)
