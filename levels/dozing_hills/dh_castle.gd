class_name DhCastle
extends Node3D
## THE DOZING HILLS' castle and mountains (dh_level.gd): what makes the valley read as a PS1 Spyro level (user, 2026-11-30, with reference frames from Dark Hollow,
## Haunted Towers, Lofty Castle and Stone Hill: "it needs to look legitimately psx spyro"). Those levels are walled places: sandstone curtain walls with merlons run
## along the cliff tops, round towers with flared feet stand at the bends under domes and cone roofs, and a ring of jagged, untextured mountains hides the distance.
##   WALLS      the Tenders' old curtain walls on both lips of the valley, from the south gate to the north meadow: chunky sandstone blocks (the brick tile), a plinth,
##              merlons on both edges, warm at the top and violet at the foot (the vertex colour), lit by a warm lamp-light material so they glow against the
##              night the way the originals' walls do. They stand just behind the cliffs' lip, on the line the level's invisible edge already blocks (dh_level._edge),
##              so they need no colliders of their own: nobody walks the hilltops.
##   TOWERS     round towers at the walls' bends and every few segments: a flared stone foot, a sandstone shaft, a corbelled crenellated rim, glowing arched windows,
##              and a dome or a cone roof in the level's night colours. A few shared meshes drawn as MultiMeshes.
##   GATE       the south wall closes the tail meadow behind the spawn, with a big arched gate between two towers.
##   MOUNTAINS  two rings of sharp low-poly peaks round the whole valley, navy at the foot to pale lavender at the tip, lit by the moon (untextured, as the originals'
##              far scenery was). Left open in the north, where the giant's sleeping head is.

const WALL_H := 6.0                  # a curtain wall's height over the highest ground under it
const WALL_T := 2.4                  # its thickness
const STEP := 8.0                    # metres along the valley a wall segment covers
const TOWER_EVERY := 4               # a tower every so many segments (and at every sharp bend)
const Z_SOUTH := -123.0
const Z_NORTH := 182.0                # (2026-12-01: was 166; the north meadow now runs on to the giant's chin)
const OUT := 4.5                     # how far behind the cliff's lip the wall line runs (dh_level._edge's blocking line)

## the wall's paint, bottom to top (sRGB): violet-brown at the foot, sandstone gold at the top
const W_FOOT := Color("5a3c6e")
const W_MID := Color("c8925e")
const W_TOP := Color("f8cc7a")
## the roofs (dome or cone), the level's night colours
const ROOFS: Array = [0x7a4ad8, 0x3a8ad0, 0xd04a8a, 0x3aa890]

var lv: DozingHillsLevel
var _wall := PlantBuild.Geo.new()
var _towers: Array = []              # [x, base y, top y, roof kind, roof colour index, z]
var _rng := RandomNumberGenerator.new()


func _init(level: DozingHillsLevel) -> void:
	lv = level
	name = "Castle"
	_rng.seed = 7171


func build() -> void:
	for side: float in [-1.0, 1.0]:
		_wall_line(side)
	_south_gate()
	# (lit mostly by its own paint: the PS1 night levels' walls glow sandstone gold against the dark whichever way they face; the moon only shades them a little)
	var castle := lv.pmat("castle", "brick", 3, Vector2(0.11, 0.11), {"lit": 0.35, "gain": 1.05, "sun_col": Color(0.9, 0.86, 1.0), "sky_col": Color(0.6, 0.5, 0.9),
		"ground_col": Color(0.4, 0.32, 0.5)})
	var mi := MeshInstance3D.new()
	mi.name = "Walls"
	mi.mesh = _wall.mesh(castle)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_build_towers()
	_mountains()


# ---------------------------------------------------------------- walls

## the wall line on one side: a point every STEP metres down the valley, on the cliff tops just behind the lip
func _line(side: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var xs: Array[float] = DhGround.WALL_W if side < 0.0 else DhGround.WALL_E
	var z := Z_SOUTH
	while z <= Z_NORTH + 0.01:
		var x := DhGround._walls(z, xs) + side * OUT
		pts.append(Vector3(x, 0.0, z))
		z += STEP
	return pts


func _wall_line(side: float) -> void:
	var pts := _line(side)
	for i in pts.size():
		var p := pts[i]
		pts[i].y = _top_ground(p.x, p.z)
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var g0 := minf(_low_ground(a.x, a.z), _low_ground(b.x, b.z)) - 3.0
		var top := maxf(a.y, b.y) + WALL_H
		_segment(Vector2(a.x, a.z), Vector2(b.x, b.z), g0, top, side)
	# towers: at both ends, every few segments, and wherever the line bends hard
	for i in pts.size():
		var bend := false
		if i > 0 and i < pts.size() - 1:
			var d0 := Vector2(pts[i].x - pts[i - 1].x, pts[i].z - pts[i - 1].z).normalized()
			var d1 := Vector2(pts[i + 1].x - pts[i].x, pts[i + 1].z - pts[i].z).normalized()
			bend = d0.dot(d1) < 0.94
		if i == 0 or i == pts.size() - 1 or i % TOWER_EVERY == 0 or bend:
			var p := pts[i]
			_towers.append([p.x, _low_ground(p.x, p.z) - 4.0, p.y + WALL_H + 4.5 + _rng.randf_range(0.0, 3.0), _rng.randi_range(0, 1), _rng.randi_range(0, ROOFS.size() - 1), p.z])


## the highest and lowest ground in a few metres round a point
func _top_ground(x: float, z: float) -> float:
	var y := -INF
	for o: Vector2 in [Vector2.ZERO, Vector2(2.0, 0.0), Vector2(-2.0, 0.0), Vector2(0.0, 2.0), Vector2(0.0, -2.0)]:
		y = maxf(y, lv.ground.ground_y(x + o.x, z + o.y))
	return y


func _low_ground(x: float, z: float) -> float:
	var y := INF
	for o: Vector2 in [Vector2.ZERO, Vector2(3.0, 0.0), Vector2(-3.0, 0.0), Vector2(0.0, 3.0), Vector2(0.0, -3.0)]:
		y = minf(y, lv.ground.ground_y(x + o.x, z + o.y))
	return y


## the wall's colour at a height (y0 its foot, y1 its top): the paint the PS1 artists put into the vertex colours
static func _wcol(y: float, y0: float, y1: float) -> Color:
	var t := clampf((y - y0) / maxf(y1 - y0, 0.01), 0.0, 1.0)
	var c := W_FOOT.lerp(W_MID, smoothstep(0.0, 0.55, t)).lerp(W_TOP, smoothstep(0.55, 1.0, t))
	return c.srgb_to_linear()


## a quad with its own face normal, coloured by height
func _quad(g: PlantBuild.Geo, a: Vector3, b: Vector3, c: Vector3, d: Vector3, y0: float, y1: float, dim: float = 1.0) -> void:
	var n := (d - a).cross(b - a).normalized()      # (clockwise seen from outside is the front: the same as DhProps.box_geo)
	var base := g.pos.size()
	for p: Vector3 in [a, b, c, d]:
		g.pos.append(p)
		g.nor.append(n)
		g.col.append(_wcol(p.y, y0, y1) * dim)
	g.idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])


## a box between two ground points: its two long faces, its top and its ends (yb its foot, yt its top, half its thickness)
func _slab(g: PlantBuild.Geo, a: Vector2, b: Vector2, yb: float, yt: float, half: float, y0: float, y1: float, ends: bool = true) -> void:
	var d := (b - a).normalized()
	var s := Vector2(-d.y, d.x) * half
	var A0 := Vector3(a.x - s.x, yb, a.y - s.y)
	var B0 := Vector3(b.x - s.x, yb, b.y - s.y)
	var A1 := Vector3(a.x + s.x, yb, a.y + s.y)
	var B1 := Vector3(b.x + s.x, yb, b.y + s.y)
	var up := Vector3(0.0, yt - yb, 0.0)
	_quad(g, A0, B0, B0 + up, A0 + up, y0, y1)               # one long face
	_quad(g, B1, A1, A1 + up, B1 + up, y0, y1)               # the other
	_quad(g, A0 + up, B0 + up, B1 + up, A1 + up, y0, y1)     # the top
	if ends:
		_quad(g, A1, A0, A0 + up, A1 + up, y0, y1, 0.85)
		_quad(g, B0, B1, B1 + up, B0 + up, y0, y1, 0.85)


## One wall segment: the plinth, the wall, a string course under the walkway, and merlons along both edges of the top.
func _segment(a: Vector2, b: Vector2, yb: float, yt: float, side: float) -> void:
	var g := _wall
	var y0 := yt - WALL_H - 3.0      # (the paint runs over what shows above the cliff, not down to the buried foot)
	_slab(g, a, b, yb, yt - 3.2, WALL_T * 0.5 + 0.35, y0, yt)      # the plinth, a little wider
	_slab(g, a, b, yt - 3.2, yt, WALL_T * 0.5, y0, yt)
	_slab(g, a, b, yt - 0.55, yt - 0.15, WALL_T * 0.5 + 0.22, y0, yt, false)      # the string course: a ledge of lighter stone that catches the light
	var ln := a.distance_to(b)
	var d := (b - a) / ln
	var s := Vector2(-d.y, d.x)
	var n := maxi(int(ln / 2.0), 1)
	for e: float in [-1.0, 1.0]:
		for k in n:
			var u0 := (k + 0.2) / n
			var u1 := (k + 0.7) / n
			var off := s * e * (WALL_T * 0.5 - 0.3)
			_slab(g, a + (b - a) * u0 + off, a + (b - a) * u1 + off, yt, yt + 1.15, 0.3, y0, yt + 1.15)


func _south_gate() -> void:
	var xw := DhGround._walls(Z_SOUTH, DhGround.WALL_W) - OUT
	var xe := DhGround._walls(Z_SOUTH, DhGround.WALL_E) + OUT
	var z := Z_SOUTH
	var gy := maxf(_top_ground(-6.0, z), _top_ground(6.0, z))
	var low := minf(_low_ground(-6.0, z), _low_ground(6.0, z)) - 3.0
	var top := gy + WALL_H + 1.5
	# the wall across, left and right of the gate
	for seg: Array in [[xw, -5.5], [5.5, xe]]:
		var x0 := float(seg[0])
		var x1 := float(seg[1])
		var m := ceili(absf(x1 - x0) / STEP)
		for k in m:
			var a := Vector2(lerpf(x0, x1, float(k) / m), z)
			var b := Vector2(lerpf(x0, x1, float(k + 1) / m), z)
			_segment(a, b, low, top, 1.0)
	# the gate: a lintel over the opening with an arch cut in steps, and two gate towers
	var arch := 5.5
	var spring := gy + 4.2
	var steps := 7
	for k in steps:
		var x0 := -arch + 2.0 * arch * k / steps
		var x1 := -arch + 2.0 * arch * (k + 1) / steps
		var xm := (x0 + x1) * 0.5 / arch
		var yb := spring + sqrt(maxf(0.0, 1.0 - xm * xm)) * 2.6
		_slab(_wall, Vector2(x0, z), Vector2(x1, z), yb, top, WALL_T * 0.5 + 0.1, low, top, false)
	for x: float in [-7.0, 7.0]:
		_towers.append([x, low, top + 5.0, 1, 0, z])
	# the doors: two dark wooden leaves, shut, a warm crack of light between them
	var door := PlantBuild.Geo.new()
	door.merge(DhProps.box_geo(Vector3(-2.7, gy + 3.0, z + 0.6), Vector3(2.6, 3.2, 0.25), 0.0, 0x4a2a2a))
	door.merge(DhProps.box_geo(Vector3(2.7, gy + 3.0, z + 0.6), Vector3(2.6, 3.2, 0.25), 0.0, 0x4a2a2a))
	var dm := MeshInstance3D.new()
	dm.name = "GateDoors"
	dm.mesh = door.mesh(lv.pmat("wood", "wood", 2, Vector2(0.9, 0.9)))
	dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dm)
	var crack := DhProps.box_geo(Vector3(0.0, gy + 3.0, z + 0.62), Vector3(0.12, 3.1, 0.24), 0.0, 0xffb050)
	var cm := MeshInstance3D.new()
	cm.name = "GateLight"
	cm.mesh = crack.mesh(lv.mats["glow"])
	cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cm)


# ---------------------------------------------------------------- towers

## One tower's shaft: a flared foot, a sandstone shaft, a corbelled rim that sticks out, merlons on it. h is the shaft's height over its foot.
func _tower_geo(h: float) -> Array:
	var r := 3.4
	var stone := PlantBuild.Geo.new()
	var prof := PackedVector2Array([Vector2(r + 1.2, 0.0), Vector2(r + 1.0, 3.0), Vector2(r + 0.2, 5.5), Vector2(r, 6.0), Vector2(r, h - 1.6), Vector2(r + 0.7, h - 0.7), Vector2(r + 0.8, h), Vector2(r - 0.4, h)])
	var g := PlantBuild.lathe(prof, PackedInt32Array([0xffffff]), 14, 0, 0.0, 0.0, 0.0, false)
	for i in g.pos.size():
		g.col[i] = _wcol(g.pos[i].y, h - 16.0, h)
	stone.merge(g)
	for k in 10:      # the merlons round the rim
		var a := TAU * (k + 0.5) / 10.0
		var m := PlantBuild.Geo.new()
		_slab(m, Vector2(-0.55, r + 0.45), Vector2(0.55, r + 0.45), h, h + 1.2, 0.35, 0.0, h + 1.2)
		stone.merge(m, Transform3D(Basis(Vector3.UP, a), Vector3.ZERO))
	# the windows: tall arched slits, lit warm from inside
	var glow := PlantBuild.Geo.new()
	for w: Array in [[0.0, h - 5.0], [2.1, h - 7.5], [-2.0, h - 6.2], [3.6, h - 4.6]]:
		var a := float(w[0])
		var wy := float(w[1])
		var b := Basis(Vector3.UP, a)
		glow.merge(DhProps.box_geo(Vector3(0.0, wy, r - 0.05), Vector3(0.42, 0.95, 0.12), 0.0, 0xffb050), Transform3D(b, Vector3.ZERO))
		glow.merge(DhProps.box_geo(Vector3(0.0, wy + 1.05, r - 0.05), Vector3(0.24, 0.18, 0.12), 0.0, 0xffd070), Transform3D(b, Vector3.ZERO))
	return [stone, glow]


## a roof over a rim at height h: kind 0 a dome with a finial, 1 a tall cone
func _roof_geo(h: float, kind: int) -> PlantBuild.Geo:
	var r := 3.4 + 0.5
	var prof := PackedVector2Array()
	if kind == 0:
		for k in 7:
			var a := PI * 0.5 * k / 6.0
			prof.append(Vector2(cos(a) * r, h + 0.6 + sin(a) * r * 0.95))
	else:
		prof = PackedVector2Array([Vector2(r + 0.4, h + 0.9), Vector2(r * 0.72, h + 3.2), Vector2(r * 0.3, h + 6.8), Vector2(0.05, h + 9.5)])
	var g := PlantBuild.lathe(prof, PackedInt32Array([0xffffff]), 14, 0, 0.0, 0.0, 0.0, false)
	var top := prof[prof.size() - 1].y
	var finial := PlantBuild.Geo.new()
	finial.merge(PlantBuild.tube(PackedVector3Array([Vector3(0.0, top - 0.3, 0.0), Vector3(0.0, top + 1.6, 0.0)]), 0.18, 0.08, 6, 0xffffff, 0xffffff, 0.0, 0.0))
	finial.merge(PlantBuild.blob(0.4, Vector3.ONE, 0.0, 0xffffff, 0xffffff, 0.0, 8, 5), Transform3D(Basis.IDENTITY, Vector3(0.0, top + 0.9, 0.0)))
	g.merge(finial)
	return g


## the towers, drawn as MultiMeshes: one shaft mesh per height class, one roof mesh per kind and colour
func _build_towers() -> void:
	var castle: ShaderMaterial = lv.mats["p:castle"]
	var hs: Array[float] = [16.0, 20.0, 24.0, 28.0]
	var shafts: Dictionary = {}       # height class -> [stone transforms]
	var roofs: Dictionary = {}        # "h|kind|col" -> transforms
	for t: Array in _towers:
		var x := float(t[0])
		var yb := float(t[1])
		var yt := float(t[2])
		var z := float(t[5])
		var need := yt - yb
		var hc := hs.size() - 1
		for i in hs.size():
			if hs[i] >= need:
				hc = i
				break
		var xf := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(x, yt - hs[hc], z))
		if not shafts.has(hc):
			shafts[hc] = []
		(shafts[hc] as Array).append(xf)
		var key := "%d|%d|%d" % [hc, int(t[3]), int(t[4])]
		if not roofs.has(key):
			roofs[key] = []
		(roofs[key] as Array).append(xf)
		lv.world.add({"kind": "disc", "cx": x, "cz": z, "r": 3.6, "bottom": yb, "top": yt + 2.0, "tag": "wall"})
	for hc: int in shafts:
		var parts := _tower_geo(hs[hc])
		_multi("TowerStone%d" % hc, (parts[0] as PlantBuild.Geo).mesh(castle), shafts[hc])
		_multi("TowerGlow%d" % hc, (parts[1] as PlantBuild.Geo).mesh(lv.mats["glow"]), shafts[hc])
	for key: String in roofs:
		var bits := key.split("|")
		var hc := int(bits[0])
		var kind := int(bits[1])
		var col := int(ROOFS[int(bits[2])])
		var mat := lv.pmat("croof%d" % col, "roof", 1, Vector2(6.0, 0.5), {"sun_col": Color(0.9, 0.86, 1.1), "sky_col": Color(0.4, 0.38, 0.8)})
		var g := _roof_geo(hs[hc], kind)
		var c := PlantBuild.lin(col)
		for i in g.col.size():
			g.col[i] = c * (0.75 + 0.45 * clampf((g.pos[i].y - hs[hc]) / 8.0, 0.0, 1.0))
		_multi("TowerRoof_" + key.replace("|", "_"), g.mesh(mat), roofs[key])


func _multi(nm: String, mesh: Mesh, xfs: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


# ---------------------------------------------------------------- mountains

## Two rings of sharp peaks round the valley: a lower near ring and a taller far ring behind it, each peak a pyramid of a few faces with an off-centre tip,
## painted navy at the foot through violet to pale lavender at the tip. The north is left open where the giant's head lies (dh_props.gd _giant).
func _mountains() -> void:
	var g := PlantBuild.Geo.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3131
	var centre := Vector2(0.0, 30.0)
	for ring: Array in [[250.0, 330.0, 50.0, 110.0, 64], [430.0, 520.0, 110.0, 210.0, 48]]:
		var n := int(ring[4])
		for i in n:
			var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / n
			var d := rng.randf_range(float(ring[0]), float(ring[1]))
			var p := centre + Vector2(sin(a) * d * 0.8, cos(a) * d)
			if p.y > 170.0 and absf(p.x - DhProps.HEAD.x) < 190.0 and float(ring[0]) < 400.0:
				continue      # (the giant's head sits here)
			var hgt := rng.randf_range(float(ring[2]), float(ring[3]))
			var base := rng.randf_range(0.55, 0.8) * hgt
			_peak(g, Vector3(p.x, -12.0, p.y), base, hgt, rng)
	var mi := MeshInstance3D.new()
	mi.name = "Mountains"
	mi.mesh = g.mesh(lv.mats["vc"])
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 64.0
	add_child(mi)


func _peak(g: PlantBuild.Geo, at: Vector3, base: float, hgt: float, rng: RandomNumberGenerator) -> void:
	var sides := rng.randi_range(4, 6)
	var tip := at + Vector3(rng.randf_range(-0.2, 0.2) * base, hgt, rng.randf_range(-0.2, 0.2) * base)
	var foot := Color("1a1a4e").srgb_to_linear()
	var mid := Color("4a3c96").srgb_to_linear()
	var top := Color("c4b4ec").srgb_to_linear()
	var turn := rng.randf() * TAU
	var ring: Array[Vector3] = []
	for s in sides:
		var a := turn + TAU * s / sides + rng.randf_range(-0.25, 0.25)
		ring.append(at + Vector3(sin(a), 0.0, cos(a)) * base * rng.randf_range(0.7, 1.15))
	# a shoulder ring part way up, so each face breaks into a lower and an upper facet with the paint changing between them
	var sh_k := rng.randf_range(0.45, 0.6)
	var shoulder: Array[Vector3] = []
	for s in sides:
		var q := ring[s].lerp(tip, sh_k)
		shoulder.append(q + Vector3(rng.randf_range(-0.08, 0.08) * base, rng.randf_range(-0.05, 0.05) * hgt, rng.randf_range(-0.08, 0.08) * base))
	for s in sides:
		var s1 := (s + 1) % sides
		_tri(g, ring[s], foot, ring[s1], foot, shoulder[s1], mid)
		_tri(g, ring[s], foot, shoulder[s1], mid, shoulder[s], mid)
		_tri(g, shoulder[s], mid, shoulder[s1], mid, tip, top)


func _tri(g: PlantBuild.Geo, a: Vector3, ca: Color, b: Vector3, cb: Color, c: Vector3, cc: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	if n.y < 0.0:
		n = -n
		var t := b
		b = c
		c = t
		var tc := cb
		cb = cc
		cc = tc
	var base := g.pos.size()
	g.pos.append_array([a, b, c])
	g.nor.append_array([n, n, n])
	g.col.append_array([ca, cb, cc])
	g.idx.append_array([base, base + 1, base + 2])
