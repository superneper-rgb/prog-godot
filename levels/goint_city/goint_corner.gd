class_name GointCorner
extends RefCounted
## GOINT CITY's look slice (docs/goint_city.md): the Premium Circle and the six spoke boulevards where they leave it. The statue stands at the origin; every paving stone in the city
## is laid in rings round it. The plaza is raised a kerb above the ring road, the boulevards run out from the ring, and the one toward -z (away from FOINT) is the slice's street.
## A spoke is built once in its own frame (its street running out along -z) and placed six times; its solids are placed with it.

const Y_WALK := 0.15           # sidewalk and plaza level; the roads are at 0
const R_PLAZA := 100.0         # the plaza's kerb
const R_RING := 124.0          # the ring road's outer kerb (six lanes of 4 m)
const R_WALK := 152.0          # the ring's outer sidewalk runs on under the buildings to here
const MEDIAN := 5.0            # a spoke's planted median, half width
const ROAD := 17.0             # its two roadways run from the median to here (three lanes each)
const WALK := 60.0             # its sidewalks run from the road to here (under the buildings from 29)
const SPOKE_END := 430.0       # how far out the spokes are built
const NOSE := 136.0            # the median's rounded end, distance from the statue
const LINE := 29.0             # a spoke's building line, from its axis
const R_FRONT := 136.0         # the ring's buildings: their front, a sidewalk back from the road
const R_BACK := 162.0
const TOWER := Vector2(46.0, -150.0)     # the round tower at the slice's corner (east of the slice spoke, in its frame)
const TOWER_R := 15.0

## The ring's crescents (user, 2026-11-23, "a lot more quirked up": Ratchet & Clank cities): each is now a low podium of the banded arcade buildings with a cluster of towers rising out of
## it (goint_towers.gd), ivy trailing over its terrace. [floors of the podium, then per tower: where along the crescent (0..1), kind, height, radius]
const CRESCENTS := [
	[3, [0.24, GointTowers.Kind.STACK, 62.0, 8.0], [0.72, GointTowers.Kind.POD, 74.0, 7.0]],
	[4, [0.3, GointTowers.Kind.RINGS, 70.0, 8.0], [0.76, GointTowers.Kind.BULB, 52.0, 7.0]],
	[3, [0.26, GointTowers.Kind.SAIL, 86.0, 9.0], [0.7, GointTowers.Kind.STACK, 66.0, 8.0]],
	[3, [0.3, GointTowers.Kind.POD, 80.0, 7.5], [0.72, GointTowers.Kind.RINGS, 64.0, 7.5]],
	[4, [0.28, GointTowers.Kind.STACK, 58.0, 7.5], [0.7, GointTowers.Kind.SAIL, 78.0, 8.5]],
	[3, [0.4, GointTowers.Kind.BULB, 56.0, 7.0]],
]
## a spoke's blocks, rising toward the edge of the city: per side (west, east) per run [podium floors, kind, height, radius]
const SPOKE_BLOCKS := [
	[[3, GointTowers.Kind.POD, 88.0, 7.0], [4, GointTowers.Kind.STACK, 96.0, 8.0], [3, GointTowers.Kind.SAIL, 104.0, 8.0]],
	[[3, GointTowers.Kind.RINGS, 84.0, 7.5], [4, GointTowers.Kind.BULB, 72.0, 7.5], [3, GointTowers.Kind.STACK, 110.0, 8.0]],
]

var _spoke_pieces: Array[PackedVector3Array] = []    # the spoke's buildings' solids in its own frame, placed with each spoke

var lv: GointCityLevel
var gl: GointLook
var kit := GointKit.new()
var tkit := GointKit.new()        # the towers and the ivy, their own meshes (culled apart from the podiums; and the new pass can be measured on its own)
var rng := RandomNumberGenerator.new()


func _init(level: GointCityLevel, look: GointLook) -> void:
	lv = level
	gl = look
	rng.seed = 17


static func spoke_bearings() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in 6:
		out.append(fposmod(PI + TAU * i / 6.0, TAU))
	return out


func build() -> void:
	var w := lv.world
	w.box(0.0, 0.0, 6000.0, 6000.0, 0.0, {"bottom": -5.0, "tag": "goint_ground"})
	_far_ground()
	_plaza()
	GointStatue.build(kit, w, Y_WALK)
	kit.flush(lv, gl.mats, "Statue")
	_ring()
	_ring_buildings()
	GointSkyline.build(kit, lv)
	GointAir.build(lv)
	# the slice's own boulevard in full, and a lighter build for the other five (fewer sides on their towers, no clutter: they are 150 m and more from the slice's street;
	# measured 2026-11-23, six full copies cost the spawn view about 8 ms of GPU)
	var spoke := Node3D.new()
	_spoke(spoke)
	_spoke_buildings(spoke, false)
	var lite := Node3D.new()
	_spoke(lite)
	_spoke_buildings(lite, true)
	var first := true
	for b in spoke_bearings():
		var s: Node3D = spoke
		if b != PI:
			s = lite if first else lite.duplicate()
			first = false
			lv.add_child(s)
		s.rotation.y = b - PI
		_spoke_solids(b - PI)
	lv.add_child(spoke)


## the ground past everything built: the city's lawns, all the way out
func _far_ground() -> void:
	var g := PackedVector2Array([Vector2(-3000, -3000), Vector2(3000, -3000), Vector2(3000, 3000), Vector2(-3000, 3000)])
	kit.cap(&"lawn", g, -0.02, true, Color.WHITE)
	kit.flush(lv, gl.mats, "FarGround", false, false)


func _plaza() -> void:
	kit.annulus(&"plaza", Vector2.ZERO, 0.5, R_PLAZA, 0.0, -TAU, Y_WALK, Color.WHITE, 24, 2.5)
	# the kerb round the plaza, facing out onto the ring road
	kit.sweep(&"plaza", GointKit.circle(Vector2.ZERO, R_PLAZA, 2.0), _kerb(), true, Color(0.92, 0.92, 0.92))
	kit.flush(lv, gl.mats, "Plaza", false, false)
	lv.world.add({"kind": "disc", "cx": 0.0, "cz": 0.0, "r": R_PLAZA, "bottom": -1.0, "top": Y_WALK, "tag": "goint_plaza"})
	GointPlaza.build(kit, lv.world, Y_WALK)
	kit.flush(lv, gl.mats, "PlazaGarden")


## a kerb's face, from the road up and back onto the walk (faces +d)
static func _kerb() -> PackedVector3Array:
	return PackedVector3Array([Vector3(0.0, 0.0, 0.7), Vector3(0.0, Y_WALK - 0.03, 1.0), Vector3(-0.03, Y_WALK + 0.003, 1.0), Vector3(-0.3, Y_WALK + 0.003, 1.0)])


func _ring() -> void:
	kit.annulus(&"ring_road", Vector2.ZERO, R_PLAZA, R_RING, 0.0, -TAU, 0.0, Color.WHITE, 1, 2.0)
	# the outer sidewalk between the spoke openings; the kerb along its road edge faces in
	var bs := spoke_bearings()
	for i in 6:
		var b := bs[i]
		var half := asin(ROAD / R_RING)
		var a0 := b + half
		var a1 := b + TAU / 6.0 - half
		kit.annulus(&"plaza", Vector2.ZERO, R_RING, R_WALK, a0, a1, Y_WALK, Color.WHITE, 4, 2.5)
		kit.sweep(&"plaza", GointKit.arc(Vector2.ZERO, R_RING, a0, a1, 2.0), _kerb(), false, Color(0.92, 0.92, 0.92))
		kit.solid_annulus(Vector2.ZERO, R_RING, R_WALK, a0, a1, -1.0, Y_WALK)
	kit.flush(lv, gl.mats, "Ring", false, false)
	kit.take_pieces(lv.world, "goint_walk")


## One spoke in its own frame, its street running out along -z from the ring road
func _spoke(into: Node3D) -> void:
	into.name = "Spoke"
	for side: float in [-1.0, 1.0]:
		_road_patch(side)
		# the sidewalk, from the ring's sidewalk out
		var walk := PackedVector2Array()
		var x0 := ROAD * side
		var x1 := WALK * side
		walk.append(Vector2(x0, -sqrt(R_RING * R_RING - ROAD * ROAD)))
		walk.append(Vector2(x1, -sqrt(R_RING * R_RING - ROAD * ROAD)))
		walk.append(Vector2(x1, -SPOKE_END))
		walk.append(Vector2(x0, -SPOKE_END))
		kit.cap(&"plaza", walk, Y_WALK, true, Color.WHITE)
		# its kerb, facing the road
		var kp := PackedVector2Array([Vector2(x0, -SPOKE_END), Vector2(x0, -sqrt(R_RING * R_RING - ROAD * ROAD))])
		if side > 0.0:
			kp.reverse()
		kit.sweep(&"plaza", kp, _kerb(), false, Color(0.92, 0.92, 0.92))
	# the median: lawn on a kerb, a round nose toward the plaza
	var med := PackedVector2Array()
	for p in GointKit.arc(Vector2(0.0, -NOSE - MEDIAN), MEDIAN, -PI * 0.5, PI * 0.5, 0.8):
		med.append(p)
	med.append(Vector2(MEDIAN, -SPOKE_END))
	med.append(Vector2(-MEDIAN, -SPOKE_END))
	med = GointKit.loop_out(med)
	kit.cap(&"lawn", med, Y_WALK + 0.02, true, Color.WHITE)
	kit.sweep(&"plaza", med, PackedVector3Array([Vector3(0.0, 0.0, 0.7), Vector3(0.0, Y_WALK + 0.05, 1.0), Vector3(-0.04, Y_WALK + 0.09, 1.0), Vector3(-0.25, Y_WALK + 0.09, 1.0), Vector3(-0.27, Y_WALK + 0.02, 0.8)]), true, Color(0.92, 0.92, 0.92))
	var mi := kit.flush(into, gl.mats, "Ground", false, false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## One roadway of a spoke: from the ring road's edge (a curve) straight out. UV across runs from the median outward.
func _road_patch(side: float) -> void:
	var p := kit.part(&"road")
	var cols := 4
	var rows := 60
	var base := p.pos.size()
	for i in cols + 1:
		var x := lerpf(MEDIAN, ROAD, float(i) / cols) * side
		var z0 := -sqrt(R_RING * R_RING - x * x)
		for k in rows + 1:
			var z := lerpf(z0, -SPOKE_END, float(k) / rows)
			p.add(Vector3(x, 0.0, z), Vector3.UP, Vector3.FORWARD, Vector2(-z, absf(x) - MEDIAN), Color.WHITE)
	for i in cols:
		for k in rows:
			var a := base + i * (rows + 1) + k
			var b := a + rows + 1
			p.tri(a, b, b + 1, Vector3.UP)
			p.tri(a, b + 1, a + 1, Vector3.UP)


## a spoke's solids, turned by `rot` (its bearing less PI)
func _spoke_solids(rot: float) -> void:
	var w := lv.world
	var zc := -(SPOKE_END + sqrt(R_RING * R_RING - ROAD * ROAD)) * 0.5
	var zl := SPOKE_END - sqrt(R_RING * R_RING - ROAD * ROAD)
	for side: float in [-1.0, 1.0]:
		var c := _turn(Vector2((ROAD + WALK) * 0.5 * side, zc), rot)
		w.box(c.x, c.y, WALK - ROAD, zl, Y_WALK, {"bottom": -1.0, "yaw": rot, "tag": "goint_walk"})
	var mc := _turn(Vector2(0.0, -(SPOKE_END + NOSE) * 0.5), rot)
	w.box(mc.x, mc.y, MEDIAN * 2.0, SPOKE_END - NOSE, Y_WALK + 0.09, {"bottom": -1.0, "yaw": rot, "tag": "goint_walk"})
	var turned: Array[PackedVector3Array] = []
	var b := Basis(Vector3.UP, rot)
	for pc in _spoke_pieces:
		var q := PackedVector3Array()
		for v in pc:
			q.append(b * v)
		turned.append(q)
	if not turned.is_empty():
		w.add_convex(turned, "goint_building")


## The six crescents round the plaza, between the spokes. The one west of the slice's spoke has the GOINT Life Assurance shop in its arcade; the one east of it stops short of the
## round tower at the corner.
func _ring_buildings() -> void:
	var bs := spoke_bearings()
	for i in 6:
		var b0 := bs[i]
		var b1 := b0 + TAU / 6.0
		var e0 := LINE
		var e1 := LINE
		if i == 5:
			e1 = TOWER.x + TOWER_R + 5.0       # (room for the tower)
		var poly := PackedVector2Array()
		poly.append_array(GointKit.arc(Vector2.ZERO, R_FRONT, b0 + asin(e0 / R_FRONT), b1 - asin(e1 / R_FRONT), 3.0))
		poly.append_array(GointKit.arc(Vector2.ZERO, R_BACK, b1 - asin(e1 / R_BACK), b0 + asin(e0 / R_BACK), 3.0))
		var loop := GointKit.rounded(poly, 9.0, 2.5)
		var spec: Array = CRESCENTS[i]
		var s := GointArch.Spec.new()
		s.floors = spec[0]
		s.setback_at = s.floors - 1
		s.setback = 4.0
		s.shop = i == 0
		GointArch.building(kit, loop, s)
		kit.flush(lv, gl.mats, "Crescent%d" % i, false)
		_ivy(loop, s)
		var a0 := b0 + asin(e0 / 149.0) + 0.05
		var a1 := b1 - asin(e1 / 149.0) - 0.05
		for k in range(1, spec.size()):
			var t: Array = spec[k]
			var a := lerpf(a0, a1, t[0])
			GointTowers.tower(tkit, lv, Vector3(sin(a) * 149.0, _roof_y(s), cos(a) * 149.0), t[1], t[2], t[3], rng)
		tkit.flush(lv, gl.mats, "Crescent%dTowers" % i, false)
	kit.take_pieces(lv.world, "goint_building")
	# GOINT Life Assurance's flagship, the crescent west of the slice: its name in gold along the first band's nose, facing the plaza, and shield displays in the arcade
	var shop_mid := PI + asin(LINE / R_FRONT) + 0.13
	GointSigns.arc_text(kit, &"gold", "GOINT LIFE ASSURANCE", GointSigns.RAJDHANI, 0.82, Vector2.ZERO, R_FRONT - 0.5, shop_mid, GointArch.H_GROUND + 0.18, 0.1, false)
	for k in 4:
		var a := shop_mid - 0.03 + 0.022 * k
		GointSigns.shield_display(kit, Vector3(sin(a) * (R_FRONT + 2.7), Y_WALK, cos(a) * (R_FRONT + 2.7)))
	kit.flush(lv, gl.mats, "ShopFront", false)
	# the round tower at the slice's corner: sixteen floors, set back twice, a canopy and a dome
	var tc := TOWER
	var t := GointArch.Spec.new()
	t.floors = 16
	t.setback_at = 11
	t.setback = 2.5
	t.setback2_at = 14
	t.canopy = 3.0
	t.column_step = 6.0
	GointArch.building(kit, GointKit.circle(tc, TOWER_R, 2.0), t)
	var top := GointArch.H_GROUND + 16.0 * GointArch.H_FLOOR + GointArch.BAND + 1.0 + 0.15
	# its crown (2026-11-23, was a plain white dome and a gold spike): a mirror ball turning in a gold cup, the founder's own motif, with the slogan in tall gold letters round it
	kit.lathe(&"gold", Vector3(tc.x, top - 0.2, tc.y), PackedVector3Array([Vector3(5.6, 0.0, 0.8), Vector3(5.6, 0.5, 1.0), Vector3(4.6, 1.3, 1.0), Vector3(3.2, 1.6, 1.0), Vector3(0.0, 1.6, 1.0)]), 32, Color.WHITE)
	GointTowers.disco_ball(lv, Vector3(tc.x, top + 7.6, tc.y), 6.8, false)
	GointSigns.arc_text(kit, &"gold", "PREMIUM COVERAGE.", GointSigns.RAJDHANI, 3.0, tc, 10.4, 3.62, top + 0.05, 0.25, true)
	kit.flush(lv, gl.mats, "Tower", false)
	kit.take_pieces(lv.world, "goint_building")


## The buildings that line a spoke past the ring's crescents: rounded blocks on both sides, a side street between each
func _spoke_buildings(into: Node3D, lite: bool) -> void:
	var runs := [[-178.0, -252.0], [-268.0, -340.0], [-356.0, -428.0]]
	for side: float in [-1.0, 1.0]:
		var k := 0
		for r: Array in runs:
			var z0: float = r[0]
			var z1: float = r[1]
			var x0 := LINE * side
			var x1 := (LINE + 24.0) * side
			var rect := PackedVector2Array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)])
			var t: Array = SPOKE_BLOCKS[0 if side < 0.0 else 1][k]
			var s := GointArch.Spec.new()
			s.floors = t[0]
			s.setback_at = s.floors - 1
			s.setback = 3.5
			var loop := GointKit.rounded(rect, 8.0, 2.0)
			GointArch.building(kit, loop, s)
			kit.flush(into, gl.mats, "Block%d" % (k + (3 if side > 0.0 else 0)), false)
			_ivy(loop, s)
			# the tower, a little toward the plaza end of the block so the next block's tower does not stand in line behind it
			GointTowers.tower(tkit, lv, Vector3((LINE + 12.0) * side, _roof_y(s), lerpf(z0, z1, 0.4 + 0.2 * k / 2.0)), t[1], t[2], t[3], rng, false, false, lite)
			k += 1
		tkit.flush(into, gl.mats, "TowersW" if side < 0.0 else "TowersE", false)
	_street_furniture(into)
	if not lite:
		_spoke_pieces = kit.pieces
	kit.pieces = []


## A spoke's lamps and trees: tall white lamps along both kerbs, curving over the road into a disc with a gold rim and a blue ring of light under it (off: it is always day, but
## GOINT leaves the ring on), and clipped trees down the median's lawn
## Each stretch of about 90 m is its own mesh (so it is culled and simplified on its own); the lamps cast no shadow, the trees do.
func _street_furniture(into: Node3D) -> void:
	var z := -NOSE - 14.0
	var n := 0
	while z > -SPOKE_END + 6.0:
		for side: float in [-1.0, 1.0]:
			_lamp(Vector3((ROAD + 1.1) * side, Y_WALK, z), -side)
			kit.pieces.append(GointPlaza._disc_piece(Vector2((ROAD + 1.1) * side, z), 0.25, Y_WALK, 8.0))
		z -= 22.0
		n += 1
		if n % 4 == 0 or z <= -SPOKE_END + 6.0:
			_flush_keep(into, "Lamps%d" % n, false)
	z = -NOSE - 22.0
	n = 0
	while z > -SPOKE_END + 8.0:
		var at := Vector3(0.0, Y_WALK + 0.09, z)
		kit.lathe(&"render", at, PackedVector3Array([Vector3(0.2, 0.0, 0.5), Vector3(0.16, 3.2, 0.85), Vector3(0.12, 3.9, 0.6)]), 8, Color(0.78, 0.76, 0.72))
		var ball := PackedVector3Array()
		for k in 11:
			var ph := PI * float(k) / 10.0 - PI * 0.5
			ball.append(Vector3(cos(ph) * 2.3, 5.5 + sin(ph) * 2.1, 0.55 + 0.45 * (sin(ph) * 0.5 + 0.5)))
		kit.lathe(&"leaf", at, ball, 18, Color.WHITE)
		kit.pieces.append(GointPlaza._disc_piece(Vector2(0.0, z), 0.3, Y_WALK, 4.0))
		z -= 16.0
		n += 1
		if n % 6 == 0 or z <= -SPOKE_END + 8.0:
			_flush_keep(into, "Trees%d" % n, true)


## the height of a podium's roof (its canopy's top), where its towers stand
static func _roof_y(s: GointArch.Spec) -> float:
	return GointArch.H_GROUND + s.floors * GointArch.H_FLOOR + GointArch.BAND + (1.0 if s.canopy > 0.0 else 0.0)


## ivy trailing over a podium's terrace parapet, down over the band and the windows under it
func _ivy(loop: PackedVector2Array, s: GointArch.Spec) -> void:
	if s.setback_at < 0:
		return
	var y := GointArch.H_GROUND + s.setback_at * GointArch.H_FLOOR + GointArch.BAND
	GointTowers.vines(tkit, loop, true, y + 0.25, GointArch.NOSE + 0.06, 3.2, rng, 0.7)


## flush the kit's meshes, keeping its collected solids (they are placed with each spoke later). Street furniture is not drawn past 500 m (a lamp is a few pixels there).
func _flush_keep(into: Node3D, label: String, shadows: bool) -> void:
	var mi := kit.flush(into, gl.mats, label, shadows)
	mi.visibility_range_end = 500.0


## one lamp standing at `at`, leaning out over the road toward x * lean
func _lamp(at: Vector3, lean: float) -> void:
	var h := 8.2
	kit.lathe(&"enamel", at, PackedVector3Array([Vector3(0.24, 0.0, 0.6), Vector3(0.2, 0.25, 0.9), Vector3(0.12, 1.0, 1.0), Vector3(0.1, h - 0.6, 1.0)]), 8, Color.WHITE)
	# the arm: short straight runs bending out over the road
	var prev := at + Vector3(0.0, h - 0.6, 0.0)
	for i in 6:
		var t := float(i + 1) / 6.0
		var q := at + Vector3(lean * 2.2 * (1.0 - cos(t * PI * 0.5)), h - 0.6 + 0.9 * sin(t * PI * 0.5), 0.0)
		var mid := (prev + q) * 0.5
		var d := q - prev
		kit.box(&"enamel", mid, Vector3(0.16, d.length() + 0.04, 0.16), Color.WHITE, 0.0)
		var mi := kit.part(&"enamel")
		# lean the box we just added along the arm: turn its 24 vertices round the z axis through its middle
		var ang := atan2(-d.x, d.y)
		var b := Basis(Vector3.BACK, ang)
		for v in range(mi.pos.size() - 24, mi.pos.size()):
			mi.pos[v] = mid + b * (mi.pos[v] - mid)
			mi.nrm[v] = b * mi.nrm[v]
		prev = q
	var head := prev + Vector3(lean * 0.4, -0.05, 0.0)
	kit.lathe(&"enamel", head, PackedVector3Array([Vector3(0.0, -0.18, 0.9), Vector3(0.95, -0.12, 0.9), Vector3(1.05, 0.0, 1.0), Vector3(0.95, 0.12, 1.0), Vector3(0.0, 0.2, 1.0)]), 16, Color.WHITE)
	kit.lathe(&"gold", head, PackedVector3Array([Vector3(1.05, -0.03, 1.0), Vector3(1.1, 0.0, 1.0), Vector3(1.05, 0.03, 1.0)]), 16, Color.WHITE)
	kit.lathe(&"glow", head + Vector3(0.0, -0.19, 0.0), PackedVector3Array([Vector3(0.6, 0.0, 1.0), Vector3(0.75, -0.01, 1.0)]), 16, Color.WHITE)


## (x, z) turned round the statue by rot, as Node3D.rotation.y turns it
static func _turn(p: Vector2, rot: float) -> Vector2:
	return Vector2(p.x * cos(rot) + p.y * sin(rot), -p.x * sin(rot) + p.y * cos(rot))
