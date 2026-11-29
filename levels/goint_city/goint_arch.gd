class_name GointArch
extends RefCounted
## GOINT CITY's buildings, FOINT's turned over: low, wide and rounded where FOINT's are tall, gothic and sharp; ribbon windows running round them in level bands where FOINT burns in
## vertical strips. A building is a closed loop (its footprint, +d outside) and a stack of floors: an arcade at the foot (the upper floors stand out over a recessed shopfront on round
## columns), then floor after floor of a white enamel band with a round nose, a slim gold sill and a band of glass, setting back into terraces near the top, and a flat canopy crowning it.
## Everything goes into the kit given; the caller flushes it and takes its solids.

const H_GROUND := 6.5        # the arcade's height, to the first band's underside
const H_FLOOR := 4.0
const NOSE := 0.5            # how far a band's nose stands out of the glass line... (the band is 1.18 high)
const BAND := 1.18
const SILL := 0.12
const ARCADE := 4.0          # the shopfront's set back under the first band
const COLUMN_STEP := 7.5


class Spec:
	var floors := 6               # above the arcade
	var setback_at := -1          # from this floor up, the loop is set back (a terrace on the floor below's roof)
	var setback := 4.0
	var setback2_at := -1         # and again
	var canopy := 2.4             # the crown's overhang (0: none)
	var shop := false             # the arcade's glass is a shop's (deeper, brighter)
	var column_step := COLUMN_STEP
	var hedge := true             # planters along the terraces' edges


## the band's profile: underside out from the glass line to the nose, the round nose, the top back to the glass line. under: how deep its underside reaches in (the arcade's soffit)
static func band_profile(under: float) -> PackedVector3Array:
	var p := PackedVector3Array([Vector3(-under, 0.0, 0.5 if under > 1.0 else 0.62), Vector3(0.22, 0.0, 0.85)])
	for i in range(1, 7):
		var a := PI * (float(i) / 6.0) - PI * 0.5      # -90 .. 90 degrees round the nose
		var cy := BAND * 0.5
		var ry := BAND * 0.5
		var rx := NOSE - 0.22
		p.append(Vector3(0.22 + cos(a) * rx, cy + sin(a) * ry, 0.92 + 0.08 * cos(a)))
	p.append(Vector3(-0.42, BAND, 0.88))
	return p


## A whole building
static func building(kit: GointKit, loop: PackedVector2Array, s: Spec, y0: float = 0.15) -> void:
	var cur := loop
	var y := y0
	# the arcade: a stone plinth strip and the shopfront glass, set back under the first band; columns along the front line
	var front := GointKit.offset(cur, -ARCADE, true)
	front = GointKit.loop_out(front)
	kit.sweep(&"stone", front, PackedVector3Array([Vector3(0.12, 0.0, 0.6), Vector3(0.12, 0.45, 0.85), Vector3(0.0, 0.5, 0.85)]), true, Color.WHITE, y)
	kit.sweep(&"gold", front, PackedVector3Array([Vector3(0.0, 0.5, 0.85), Vector3(0.0, 0.58, 0.9)]), true, Color.WHITE, y)
	kit.sweep(&"shop_glass" if s.shop else &"glass_low", front, PackedVector3Array([Vector3(0.0, 0.58, 0.85), Vector3(0.0, H_GROUND - y0 + 0.15, 0.6)]), true, Color.WHITE, y)
	_columns(kit, cur, s.column_step, y, H_GROUND)
	kit.solid_poly(front, -1.0, H_GROUND + 0.2)
	_proxy(kit, front, y, H_GROUND + 0.2, 0.0)
	y = H_GROUND
	var stage_y := y
	for i in s.floors:
		var setback := 0.0
		if s.setback_at >= 0 and i == s.setback_at:
			setback = s.setback
		if s.setback2_at >= 0 and i == s.setback2_at:
			setback = s.setback
		if setback > 0.0:
			# the band at this height is the parapet of the terrace below: a roof behind it, a hedge along it
			var inner := _shrink(cur, setback)
			if inner.is_empty():
				break
			kit.sweep(&"enamel", cur, band_profile(0.5), true, Color.WHITE, y)
			_roof(kit, cur, y + BAND, cur)
			if s.hedge:
				kit.sweep(&"hedge", GointKit.offset(cur, -1.1, true), _hedge_profile(), true, Color.WHITE, y + BAND)
			kit.solid_poly(cur, stage_y, y + BAND)
			_proxy(kit, cur, stage_y, y + BAND, NOSE)
			stage_y = y
			cur = inner
		var under := ARCADE if i == 0 else 0.5
		kit.sweep(&"enamel", cur, band_profile(under), true, Color.WHITE, y)
		kit.sweep(&"gold", cur, PackedVector3Array([Vector3(-0.42, BAND, 0.85), Vector3(-0.42, BAND + SILL, 0.9), Vector3(-0.47, BAND + SILL, 0.9)]), true, Color.WHITE, y)
		kit.sweep(&"glass", cur, PackedVector3Array([Vector3(-0.47, BAND + SILL, 0.8), Vector3(-0.47, H_FLOOR, 0.7)]), true, Color.WHITE, y)
		y += H_FLOOR
	# the crown: a last band, a flat canopy standing out over it with a gold rim, the roof
	kit.sweep(&"enamel", cur, band_profile(0.5), true, Color.WHITE, y)
	var top := y + BAND
	if s.canopy > 0.0:
		var c := s.canopy
		var prof := PackedVector3Array([Vector3(-0.42, 0.0, 0.9), Vector3(0.0, 0.0, 0.8), Vector3(c * 0.4, 0.55, 0.85), Vector3(c - 0.25, 0.6, 0.95), Vector3(c - 0.05, 0.68, 1.0)])
		kit.sweep(&"enamel", cur, prof, true, Color.WHITE, top)
		kit.sweep(&"gold", cur, PackedVector3Array([Vector3(c - 0.05, 0.68, 1.0), Vector3(c, 0.78, 1.0), Vector3(c, 0.9, 1.0), Vector3(c - 0.06, 0.96, 1.0)]), true, Color.WHITE, top)
		kit.sweep(&"enamel", cur, PackedVector3Array([Vector3(c - 0.06, 0.96, 1.0), Vector3(c * 0.5, 1.0, 1.0), Vector3(0.0, 1.0, 1.0)]), true, Color.WHITE, top)
		_roof(kit, cur, top + 1.0, _shrink(cur, 0.01), 0.0)
		_proxy(kit, cur, top, top + 1.0, s.canopy)
	else:
		_roof(kit, cur, top, cur)
	kit.solid_poly(cur, stage_y, top + 1.0)
	_proxy(kit, cur, stage_y, top, NOSE)


## The building as the sun sees it: a plain prism per stage (its walls out at the bands' noses, a lid), drawn only into the shadow map. The detailed bands, glass and
## columns cast no shadow themselves, so the four shadow cascades draw a few hundred triangles per building instead of tens of thousands (measured on the slice:
## the full facades in the shadow pass cost more than everything else together).
static func _proxy(kit: GointKit, loop: PackedVector2Array, y0: float, y1: float, d: float) -> void:
	kit.sweep(&"proxy", loop, PackedVector3Array([Vector3(d, 0.0, 1.0), Vector3(d, y1 - y0, 1.0)]), true, Color.WHITE, y0)
	var lid := GointKit.offset(loop, d, true) if d != 0.0 else loop
	kit.cap(&"proxy", lid, y1, true, Color.WHITE)


## the loop set back by d, its corners rounded again (empty when nothing is left)
static func _shrink(loop: PackedVector2Array, d: float) -> PackedVector2Array:
	var r: Array = Geometry2D.offset_polygon(loop, -d, Geometry2D.JOIN_ROUND)
	if r.is_empty():
		return PackedVector2Array()
	var best: PackedVector2Array = r[0]
	for q: PackedVector2Array in r:
		if q.size() > best.size():
			best = q
	return GointKit.loop_out(GointKit.resample(best, 2.0, true))


## a flat roof at y over `inner`, its edge tucked under the parapet's top
static func _roof(kit: GointKit, _outer: PackedVector2Array, y: float, inner: PackedVector2Array, lip: float = 0.42) -> void:
	var r := _shrink(inner, lip) if lip > 0.0 else inner
	if r.size() >= 3:
		kit.cap(&"roof", r, y - 0.02, true, Color.WHITE)


static func _hedge_profile() -> PackedVector3Array:
	var p := PackedVector3Array([Vector3(0.45, 0.0, 0.6)])
	for i in 6:
		var a := PI * float(i) / 5.0
		p.append(Vector3(cos(a) * 0.45, 0.35 + sin(a) * 0.55, 0.75 + 0.25 * sin(a)))
	return p


## round columns along the loop, set in from the front line, tapering down to a slim foot, a gold collar under the soffit
static func _columns(kit: GointKit, loop: PackedVector2Array, step: float, y0: float, y1: float) -> void:
	var line := GointKit.offset(loop, -1.15, true)
	var total := GointKit.path_length(line, true)
	var n := maxi(3, int(total / step))
	var each := total / n
	var acc := each * 0.5
	var walked := 0.0
	var i := 0
	var np := line.size()
	while i < np:
		var a := line[i]
		var b := line[(i + 1) % np]
		var l := a.distance_to(b)
		while acc <= walked + l and l > 0.0001:
			var p := a.lerp(b, (acc - walked) / l)
			var h := y1 - y0
			kit.lathe(&"stone", Vector3(p.x, y0, p.y), PackedVector3Array([Vector3(0.36, 0.0, 0.55), Vector3(0.34, 0.12, 0.7), Vector3(0.42, h * 0.5, 0.9), Vector3(0.54, h - 0.42, 0.95)]), 14, Color.WHITE)
			kit.lathe(&"gold", Vector3(p.x, y0, p.y), PackedVector3Array([Vector3(0.54, h - 0.42, 0.95), Vector3(0.6, h - 0.36, 1.0), Vector3(0.6, h - 0.24, 1.0), Vector3(0.66, h - 0.18, 0.95), Vector3(0.66, h, 0.8)]), 14, Color.WHITE)
			kit.pieces.append(_column_piece(p, 0.5, y0, y1))
			kit.lathe(&"proxy", Vector3(p.x, y0, p.y), PackedVector3Array([Vector3(0.45, 0.0, 1.0), Vector3(0.55, y1 - y0, 1.0)]), 6, Color.WHITE)
			acc += each
		walked += l
		i += 1


static func _column_piece(p: Vector2, r: float, y0: float, y1: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for k in 8:
		var a := TAU * k / 8.0
		var q := p + Vector2(sin(a), cos(a)) * r
		pts.append(Vector3(q.x, y0, q.y))
		pts.append(Vector3(q.x, y1, q.y))
	return pts
