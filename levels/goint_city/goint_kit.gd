class_name GointKit
extends RefCounted
## GOINT CITY's builder: profiles swept along paths, flat caps, lathes and boxes, gathered per material and turned into one mesh per area (a handful of draws however many pieces), and the convex pieces that make them solid.
## Paths are Vector2(x, z). A profile point is Vector3(d, y, occlusion): d is across the path, to its left as you walk it (its outside, for a loop made by loop_out or an arc that runs clockwise from above).
## Profiles run bottom to top, outside first: where a profile rises the surface faces +d, where it runs back toward -d it faces up, where it runs out underneath it faces down.
## UV is metres: x along the path, y along the profile. Vertex colour is a linear tint, its alpha the occlusion baked into the shape (a soffit's back, a joint, a foot).

const SHARP := 0.52        # a path or profile corner over this many radians gets its own normals each side (30 degrees)


class Part:
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var tan := PackedFloat32Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()

	func add(p: Vector3, n: Vector3, t: Vector3, u: Vector2, c: Color) -> int:
		pos.append(p)
		nrm.append(n)
		tan.append(t.x)
		tan.append(t.y)
		tan.append(t.z)
		tan.append(1.0)
		uv.append(u)
		col.append(c)
		return pos.size() - 1

	## a triangle that faces n (Godot's front faces are clockwise)
	func tri(a: int, b: int, c: int, n: Vector3) -> void:
		if (pos[c] - pos[a]).cross(pos[b] - pos[a]).dot(n) >= 0.0:
			idx.append(a)
			idx.append(b)
			idx.append(c)
		else:
			idx.append(a)
			idx.append(c)
			idx.append(b)


var parts: Dictionary = {}                     # material key -> Part
var pieces: Array[PackedVector3Array] = []     # convex collision pieces, world space, until take_pieces()


func part(key: StringName) -> Part:
	var p: Part = parts.get(key)
	if p == null:
		p = Part.new()
		parts[key] = p
	return p


# ---- paths ------------------------------------------------------------------------------------------------------------------------------------------------------------

## Points on a circle round c from bearing a0 to a1 (radians; 0 is +z, a quarter turn is +x), about every `step` metres. Running a1 < a0 puts the left side, +d, outward.
static func arc(c: Vector2, r: float, a0: float, a1: float, step: float = 1.5) -> PackedVector2Array:
	var n := maxi(2, ceili(absf(a1 - a0) * r / step) + 1)
	var out := PackedVector2Array()
	for i in n:
		var a := lerpf(a0, a1, float(i) / float(n - 1))
		out.append(c + Vector2(sin(a), cos(a)) * r)
	return out


## A whole circle as a loop, +d outward (no repeated end point)
static func circle(c: Vector2, r: float, step: float = 1.5) -> PackedVector2Array:
	var n := maxi(8, ceili(TAU * r / step))
	var out := PackedVector2Array()
	for i in n:
		var a := -TAU * float(i) / n
		out.append(c + Vector2(sin(a), cos(a)) * r)
	return out


## The closed loop round a polygon with its corners rounded to r (each fillet about every `step` metres), turned so that +d is outside.
static func rounded(poly: PackedVector2Array, r: float, step: float = 1.2) -> PackedVector2Array:
	var grown: Array = Geometry2D.offset_polygon(poly, -r, Geometry2D.JOIN_MITER)
	if grown.is_empty():
		return loop_out(poly)
	var back: Array = Geometry2D.offset_polygon(grown[0], r, Geometry2D.JOIN_ROUND)
	if back.is_empty():
		return loop_out(poly)
	return loop_out(resample(back[0], step, true))


## The same polygon, its points in the order that puts +d outside
static func loop_out(poly: PackedVector2Array) -> PackedVector2Array:
	if poly.size() < 3:
		return poly
	var a := poly[0]
	var b := poly[1]
	var t := (b - a).normalized()
	var probe := (a + b) * 0.5 + Vector2(t.y, -t.x) * 0.05
	if Geometry2D.is_point_in_polygon(probe, poly):
		var r := poly.duplicate()
		r.reverse()
		return r
	return poly


## Points no further apart than step along the path (Godot's round joins come with very fine arcs: this evens them out, keeping every corner sharper than SHARP)
static func resample(path: PackedVector2Array, step: float, closed: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := path.size()
	var m := n if closed else n - 1
	var acc := 0.0
	for i in m:
		var a := path[i]
		var b := path[(i + 1) % n]
		var turn := 0.0
		if i > 0 or closed:
			var pa := path[(i - 1 + n) % n]
			turn = absf((a - pa).angle_to(b - a))
		if i == 0 or turn > SHARP or acc >= step:
			out.append(a)
			acc = 0.0
		acc += a.distance_to(b)
	if not closed:
		out.append(path[n - 1])
	return out


## The path offset d to its left, with mitred joins
static func offset(path: PackedVector2Array, d: float, closed: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := path.size()
	for i in n:
		var m: Array = _mitre(path, i, closed)
		out.append(path[i] + (m[0] as Vector2) * d * float(m[1]))
	return out


## [mitre direction, its length scale, normal in, normal out, sharp]
static func _mitre(path: PackedVector2Array, i: int, closed: bool) -> Array:
	var n := path.size()
	var has_in := closed or i > 0
	var has_out := closed or i < n - 1
	var t_in := (path[i] - path[(i - 1 + n) % n]).normalized() if has_in else Vector2.ZERO
	var t_out := (path[(i + 1) % n] - path[i]).normalized() if has_out else Vector2.ZERO
	if t_in.length_squared() < 0.5:      # (no incoming side, or a repeated point)
		t_in = t_out
	if t_out.length_squared() < 0.5:
		t_out = t_in
	var n_in := Vector2(t_in.y, -t_in.x)
	var n_out := Vector2(t_out.y, -t_out.x)
	var m := (n_in + n_out).normalized()
	if m.length_squared() < 0.5:
		m = n_out
	var s := 1.0 / maxf(m.dot(n_in), 0.4)
	return [m, s, n_in, n_out, t_in.angle_to(t_out) > SHARP or t_in.angle_to(t_out) < -SHARP]


static func path_length(path: PackedVector2Array, closed: bool) -> float:
	var l := 0.0
	for i in path.size() - 1:
		l += path[i].distance_to(path[i + 1])
	if closed and path.size() > 1:
		l += path[path.size() - 1].distance_to(path[0])
	return l


# ---- shapes -----------------------------------------------------------------------------------------------------------------------------------------------------------

## Sweep a profile along a path (see the header). y0 lifts the whole profile. u0 starts the UV along the path.
func sweep(key: StringName, path: PackedVector2Array, prof: PackedVector3Array, closed: bool, c: Color, y0: float = 0.0, u0: float = 0.0) -> void:
	var p := part(key)
	var np := path.size()
	if np < 2 or prof.size() < 2:
		return
	# the columns: one per path point, two at a sharp corner (each side's own normal); a loop ends on a copy of its first point at the full length
	var cpos: Array[Vector2] = []
	var cnrm: Array[Vector2] = []
	var ctan: Array[Vector2] = []
	var cu: PackedFloat32Array = []
	var joined: Array[bool] = []      # this column joins the one before it
	var u := u0
	var count := np + (1 if closed else 0)
	for k in count:
		var i := k % np
		if k > 0:
			u += path[(k - 1) % np].distance_to(path[i])
		var m: Array = _mitre(path, i, closed)
		var at: Vector2 = path[i]
		var mdir: Vector2 = m[0]
		var sc: float = m[1]
		var pos2 := at + mdir * sc     # (scaled below by d)
		var sharp: bool = m[4]
		if closed and k == count - 1:
			sharp = false
		if sharp and k > 0:
			cpos.append(pos2 - at)
			cnrm.append(m[2])
			ctan.append(Vector2(-(m[2] as Vector2).y, (m[2] as Vector2).x))
			cu.append(u)
			joined.append(true)
			cpos.append(pos2 - at)
			cnrm.append(m[3])
			ctan.append(Vector2(-(m[3] as Vector2).y, (m[3] as Vector2).x))
			cu.append(u)
			joined.append(false)
		else:
			var nn: Vector2 = mdir
			if k == 0 and (sharp or not closed):
				nn = m[3]
			elif closed and k == count - 1 and bool(m[4]):
				nn = m[2]      # a loop that starts on a sharp corner ends on its incoming side
			cpos.append(pos2 - at)
			cnrm.append(nn)
			ctan.append(Vector2(-nn.y, nn.x))
			cu.append(u)
			joined.append(k > 0)
	# where each column stands: its path point
	var cat: Array[Vector2] = []
	for k in count:
		var i := k % np
		var m: Array = _mitre(path, i, closed)
		var sharp: bool = m[4]
		if closed and k == count - 1:
			sharp = false
		var reps := 2 if sharp and k > 0 else 1
		for _r in reps:
			cat.append(path[i])
	# the profile's segments, each with its normals at both ends (shared with a neighbour when the turn is gentle)
	var segs := prof.size() - 1
	var sn: Array[Vector2] = []
	var vlen := PackedFloat32Array([0.0])
	for j in segs:
		var a := Vector2(prof[j].x, prof[j].y)
		var b := Vector2(prof[j + 1].x, prof[j + 1].y)
		var dv := b - a
		sn.append(Vector2(dv.y, -dv.x).normalized())
		vlen.append(vlen[j] + dv.length())
	var nc := cpos.size()
	for j in segs:
		var n0 := sn[j]
		var n1 := sn[j]
		if j > 0 and absf(sn[j - 1].angle_to(sn[j])) < SHARP:
			n0 = (sn[j - 1] + sn[j]).normalized()
		if j < segs - 1 and absf(sn[j].angle_to(sn[j + 1])) < SHARP:
			n1 = (sn[j] + sn[j + 1]).normalized()
		var pa := prof[j]
		var pb := prof[j + 1]
		var base := p.pos.size()
		for k in nc:
			var nn := cnrm[k]
			var t3 := Vector3(ctan[k].x, 0.0, ctan[k].y)
			var off := cpos[k]
			var wa := cat[k] + off * pa.x
			var wb := cat[k] + off * pb.x
			var na := Vector3(nn.x * n0.x, n0.y, nn.y * n0.x).normalized()
			var nb := Vector3(nn.x * n1.x, n1.y, nn.y * n1.x).normalized()
			p.add(Vector3(wa.x, y0 + pa.y, wa.y), na, t3, Vector2(cu[k], vlen[j]), Color(c.r, c.g, c.b, pa.z))
			p.add(Vector3(wb.x, y0 + pb.y, wb.y), nb, t3, Vector2(cu[k], vlen[j + 1]), Color(c.r, c.g, c.b, pb.z))
		for k in range(1, nc):
			if not joined[k]:
				continue
			var a0 := base + (k - 1) * 2
			var b0 := base + k * 2
			var fn := (p.nrm[a0] + p.nrm[a0 + 1] + p.nrm[b0] + p.nrm[b0 + 1])
			p.tri(a0, b0, b0 + 1, fn)
			p.tri(a0, b0 + 1, a0 + 1, fn)


## A flat polygon at height y, facing up (or down). UV is world x, z.
func cap(key: StringName, poly: PackedVector2Array, y: float, up: bool, c: Color, ao: float = 1.0) -> void:
	var tri := Geometry2D.triangulate_polygon(poly)
	if tri.is_empty():
		return
	var p := part(key)
	var base := p.pos.size()
	var n := Vector3.UP if up else Vector3.DOWN
	for v in poly:
		p.add(Vector3(v.x, y, v.y), n, Vector3.RIGHT, v, Color(c.r, c.g, c.b, ao))
	for i in range(0, tri.size(), 3):
		p.tri(base + tri[i], base + tri[i + 1], base + tri[i + 2], n)


## A ring of ground between two radii round c, from bearing a0 to a1, at height y (the plaza, a sidewalk ring). UV: x along the middle arc, y metres out from r0 (a road's across).
func annulus(key: StringName, c: Vector2, r0: float, r1: float, a0: float, a1: float, y: float, col: Color, rings: int = 1, step: float = 2.0) -> void:
	var p := part(key)
	var rm := (r0 + r1) * 0.5
	var n := maxi(2, ceili(absf(a1 - a0) * r1 / step) + 1)
	for ring in rings:
		var ra := lerpf(r0, r1, float(ring) / rings)
		var rb := lerpf(r0, r1, float(ring + 1) / rings)
		var base := p.pos.size()
		for i in n:
			var a := lerpf(a0, a1, float(i) / float(n - 1))
			var dir := Vector2(sin(a), cos(a))
			var t := Vector3(cos(a), 0.0, -sin(a))
			var pa := c + dir * ra
			var pb := c + dir * rb
			var u := a * rm
			p.add(Vector3(pa.x, y, pa.y), Vector3.UP, t, Vector2(u, ra - r0), Color(col.r, col.g, col.b, 1.0))
			p.add(Vector3(pb.x, y, pb.y), Vector3.UP, t, Vector2(u, rb - r0), Color(col.r, col.g, col.b, 1.0))
		for i in range(1, n):
			var a_ := base + (i - 1) * 2
			var b_ := base + i * 2
			p.tri(a_, b_, b_ + 1, Vector3.UP)
			p.tri(a_, b_ + 1, a_ + 1, Vector3.UP)


## A flat strip along a path between d0 and d1 across it, at height y (a road: UV x along, y metres across from d0).
func strip(key: StringName, path: PackedVector2Array, d0: float, d1: float, y: float, col: Color, closed: bool = false) -> void:
	var p := part(key)
	var np := path.size()
	var count := np + (1 if closed else 0)
	var base := p.pos.size()
	var u := 0.0
	for k in count:
		var i := k % np
		if k > 0:
			u += path[(k - 1) % np].distance_to(path[i])
		var m: Array = _mitre(path, i, closed)
		var md: Vector2 = m[0]
		var s: float = m[1]
		var a := path[i] + md * d0 * s
		var b := path[i] + md * d1 * s
		var t := Vector3(-md.y, 0.0, md.x)
		p.add(Vector3(a.x, y, a.y), Vector3.UP, t, Vector2(u, 0.0), Color(col.r, col.g, col.b, 1.0))
		p.add(Vector3(b.x, y, b.y), Vector3.UP, t, Vector2(u, d1 - d0), Color(col.r, col.g, col.b, 1.0))
		if k > 0:
			var a0 := base + (k - 1) * 2
			var b0 := base + k * 2
			p.tri(a0, b0, b0 + 1, Vector3.UP)
			p.tri(a0, b0 + 1, a0 + 1, Vector3.UP)


## A surface of revolution round a vertical axis at `at`: prof is Vector3(radius, height, occlusion), bottom to top (outside first, as sweep). Its top closes when the last radius is 0.
## a0: the bearing of its seam (where the UV wraps: turn it away from the viewer); u0 starts the UV round it (a tower's windows fall differently on each).
func lathe(key: StringName, at: Vector3, prof: PackedVector3Array, seg: int, c: Color, a0: float = 0.0, u0: float = 0.0) -> void:
	var ring := PackedVector2Array()
	for i in seg:
		var a := a0 - TAU * float(i) / seg
		ring.append(Vector2(at.x, at.z) + Vector2(sin(a), cos(a)) * 0.001)
	var sc := PackedVector3Array()
	for v in prof:
		sc.append(Vector3(v.x * cos(PI / seg), v.y, v.z))   # (the mitre on a regular ring is 1 / cos(pi / seg) long: this puts the points on the radius)
	var p := part(key)
	var first := p.pos.size()
	sweep(key, ring, sc, true, c, at.y, u0)
	# UV x in metres round the surface at each vertex's own radius (the sweep walked a point-sized ring, so its own UV round is next to nothing; a tower's windows need metres)
	var per_step := (TAU / seg) / (2.0 * 0.001 * sin(PI / seg))
	for i in range(first, p.pos.size()):
		var rr := Vector2(p.pos[i].x - at.x, p.pos[i].z - at.z).length()
		p.uv[i] = Vector2((p.uv[i].x - u0) * per_step * rr + u0, p.uv[i].y)


## A skin through rings of points (each ring a closed loop, +d outward as loop_out makes them, all the same count), bottom ring first. Smooth normals all over.
## UV: x metres round each ring, y the world height (so window rows stay level on a tapering tower).
func loft(key: StringName, rings: Array[PackedVector3Array], c: Color) -> void:
	var p := part(key)
	var nr := rings.size()
	if nr < 2:
		return
	var np := rings[0].size()
	var base := p.pos.size()
	for j in nr:
		var r: PackedVector3Array = rings[j]
		var lo: PackedVector3Array = rings[maxi(j - 1, 0)]
		var hi: PackedVector3Array = rings[mini(j + 1, nr - 1)]
		var u := 0.0
		for i in np + 1:
			var k := i % np
			if i > 0:
				u += r[i - 1].distance_to(r[k])
			var t := r[(k + 1) % np] - r[(k - 1 + np) % np]
			var v := hi[k] - lo[k]
			var n := v.cross(t).normalized()
			if n.dot(Vector3(r[k].x - r[(k + np / 2) % np].x, 0.0, r[k].z - r[(k + np / 2) % np].z)) < 0.0:
				n = -n
			p.add(r[k], n, t.normalized(), Vector2(u, r[k].y), Color(c.r, c.g, c.b, 1.0))
	for j in nr - 1:
		for i in np:
			var a := base + j * (np + 1) + i
			var b := a + np + 1
			var fn := p.nrm[a] + p.nrm[b + 1]
			p.tri(a, b, b + 1, fn)
			p.tri(a, b + 1, a + 1, fn)


## A six-sided block from its bottom quad and its top quad (each four corners going round the same way), flat faces, UV metres on each face. Fins, brackets, tapered blocks.
func hexa(key: StringName, b: PackedVector3Array, t: PackedVector3Array, c: Color) -> void:
	var p := part(key)
	var mid := Vector3.ZERO
	for v in b:
		mid += v
	for v in t:
		mid += v
	mid /= 8.0
	var faces := [[b[0], b[1], b[2], b[3]], [t[0], t[1], t[2], t[3]], [b[0], b[1], t[1], t[0]], [b[1], b[2], t[2], t[1]], [b[2], b[3], t[3], t[2]], [b[3], b[0], t[0], t[3]]]
	for f: Array in faces:
		var f0: Vector3 = f[0]
		var f1: Vector3 = f[1]
		var f2: Vector3 = f[2]
		var f3: Vector3 = f[3]
		var n := ((f1 - f0).cross(f2 - f0) + (f2 - f0).cross(f3 - f0)).normalized()
		if n.dot((f0 + f1 + f2 + f3) * 0.25 - mid) < 0.0:
			n = -n
		var tu := (f1 - f0).normalized()
		if tu.length_squared() < 0.5:
			tu = (f2 - f3).normalized()
		var tv := n.cross(tu)
		var bs := p.pos.size()
		for v: Vector3 in [f0, f1, f2, f3]:
			p.add(v, n, tu, Vector2((v - f0).dot(tu), (v - f0).dot(tv)), Color(c.r, c.g, c.b, 1.0))
		p.tri(bs, bs + 1, bs + 2, n)
		p.tri(bs, bs + 2, bs + 3, n)


## Add everything another kit has gathered to this one (a thing built in its own frame and placed with transform_parts), and its solids
func merge(from: GointKit) -> void:
	for key: StringName in from.parts:
		var a: Part = from.parts[key]
		var b := part(key)
		var off := b.pos.size()
		b.pos.append_array(a.pos)
		b.nrm.append_array(a.nrm)
		b.tan.append_array(a.tan)
		b.uv.append_array(a.uv)
		b.col.append_array(a.col)
		for i in a.idx:
			b.idx.append(i + off)
	pieces.append_array(from.pieces)


## Move everything gathered so far (positions, normals, tangents) by xf: build a thing in its own frame, then turn and place it
func transform_parts(xf: Transform3D) -> void:
	var nb := xf.basis.inverse().transposed()
	for key: StringName in parts:
		var p: Part = parts[key]
		for i in p.pos.size():
			p.pos[i] = xf * p.pos[i]
			p.nrm[i] = (nb * p.nrm[i]).normalized()
			var t := (xf.basis * Vector3(p.tan[i * 4], p.tan[i * 4 + 1], p.tan[i * 4 + 2])).normalized()
			p.tan[i * 4] = t.x
			p.tan[i * 4 + 1] = t.y
			p.tan[i * 4 + 2] = t.z


## A box: centre, size, turned by yaw (round y). Flat faces; UV metres on each face.
func box(key: StringName, at: Vector3, size: Vector3, c: Color, yaw: float = 0.0, ao_bottom: float = 1.0) -> void:
	var p := part(key)
	var b := Basis(Vector3.UP, yaw)
	var h := size * 0.5
	var faces := [[Vector3.RIGHT, Vector3.BACK, Vector3.UP, h.x, h.z, h.y], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP, h.x, h.z, h.y],
		[Vector3.BACK, Vector3.LEFT, Vector3.UP, h.z, h.x, h.y], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP, h.z, h.x, h.y],
		[Vector3.UP, Vector3.RIGHT, Vector3.BACK, h.y, h.x, h.z], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD, h.y, h.x, h.z]]
	for f: Array in faces:
		var n: Vector3 = b * (f[0] as Vector3)
		var tu: Vector3 = b * (f[1] as Vector3)
		var tv: Vector3 = b * (f[2] as Vector3)
		var dn: float = f[3]
		var du: float = f[4]
		var dv: float = f[5]
		var base := p.pos.size()
		for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var w := at + n * dn + tu * du * s.x + tv * dv * s.y
			var ao := 1.0 if (f[0] as Vector3).y != 0.0 or s.y > 0.0 else ao_bottom
			p.add(w, n, tu, Vector2((s.x + 1.0) * du, (s.y + 1.0) * dv), Color(c.r, c.g, c.b, ao))
		p.tri(base, base + 1, base + 2, n)
		p.tri(base, base + 2, base + 3, n)


# ---- solids -----------------------------------------------------------------------------------------------------------------------------------------------------------

## The band between d0 and d1 across a path, from y0 to y1: one convex piece per path segment (they meet on the mitres)
func solid_band(path: PackedVector2Array, d0: float, d1: float, y0: float, y1: float, closed: bool) -> void:
	var a := offset(path, d0, closed)
	var b := offset(path, d1, closed)
	var n := path.size()
	var m := n if closed else n - 1
	for i in m:
		var j := (i + 1) % n
		var pts := PackedVector3Array()
		for q: Vector2 in [a[i], a[j], b[i], b[j]]:
			pts.append(Vector3(q.x, y0, q.y))
			pts.append(Vector3(q.x, y1, q.y))
		pieces.append(pts)


## A polygon from y0 to y1, cut into convex pieces
func solid_poly(poly: PackedVector2Array, y0: float, y1: float) -> void:
	for cv: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(poly):
		var pts := PackedVector3Array()
		for q in cv:
			pts.append(Vector3(q.x, y0, q.y))
			pts.append(Vector3(q.x, y1, q.y))
		pieces.append(pts)


## A sector of ring between r0 and r1 round c (bearings a0..a1), y0 to y1
func solid_annulus(c: Vector2, r0: float, r1: float, a0: float, a1: float, y0: float, y1: float, step: float = 6.0) -> void:
	var n := maxi(1, ceili(absf(a1 - a0) * r1 / step))
	for i in n:
		var aa := lerpf(a0, a1, float(i) / n)
		var ab := lerpf(a0, a1, float(i + 1) / n)
		var pts := PackedVector3Array()
		for a: float in [aa, ab]:
			var d := Vector2(sin(a), cos(a))
			for r: float in [r0, r1 / cos((ab - aa) * 0.5)]:
				var q := c + d * r
				pts.append(Vector3(q.x, y0, q.y))
				pts.append(Vector3(q.x, y1, q.y))
		pieces.append(pts)


## Hand the collected pieces to the world as one solid
func take_pieces(world: World, tag: String = "goint") -> void:
	if pieces.is_empty():
		return
	world.add_convex(pieces, tag)
	pieces = []


# ---- out --------------------------------------------------------------------------------------------------------------------------------------------------------------

## Everything gathered so far as one mesh under parent (one surface per material), and the parts emptied for the next area. lods: let Godot's simplifier make the distant
## versions (a building far off is drawn, and shadowed, with a fraction of its triangles); off for flat ground, where there is nothing to take away.
func flush(parent: Node3D, mats: Dictionary, label: String, shadows: bool = true, lods: bool = true) -> MeshInstance3D:
	# a building's shadow stand-in (GointArch._proxy) becomes its own mesh, drawn only into the shadow map
	var proxy: Part = parts.get(&"proxy")
	if proxy != null:
		parts.erase(&"proxy")
		var sh := MeshInstance3D.new()
		sh.name = label + "Shadow"
		sh.mesh = _mesh({&"proxy": proxy}, mats, false)
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		parent.add_child(sh)
	var m := _mesh(parts, mats, lods)
	parts.clear()
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Everything gathered so far as one mesh, without a node (a MultiMesh's pod), and the parts emptied
func take_mesh(mats: Dictionary, lods: bool = false) -> ArrayMesh:
	var m := _mesh(parts, mats, lods)
	parts.clear()
	return m


func _mesh(from: Dictionary, mats: Dictionary, lods: bool) -> ArrayMesh:
	var im := ImporterMesh.new()
	for key: StringName in from:
		var p: Part = from[key]
		if p.idx.is_empty():
			continue
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p.pos
		a[Mesh.ARRAY_NORMAL] = p.nrm
		a[Mesh.ARRAY_TANGENT] = p.tan
		a[Mesh.ARRAY_COLOR] = p.col
		a[Mesh.ARRAY_TEX_UV] = p.uv
		a[Mesh.ARRAY_INDEX] = p.idx
		var mat: Material = mats.get(key)
		if mat == null:
			push_error("GointKit: no material " + str(key))
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mat, str(key))
	if lods:
		im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()
