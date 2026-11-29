class_name GointAir
extends RefCounted
## GOINT CITY's sky, the Ratchet & Clank way (Insomniac's Metropolis: long views, traffic overhead, plants growing on everything): hover pods flying lanes round the statue and straight
## across the city through it, gardens floating in the air on glowing thrusters (lily pads: the founder is a toad), and a GOINT blimp on a slow round. The pods are one MultiMesh flown
## entirely by goint_car.gdshader; the near gardens and the blimp are nodes the level moves (GointCityLevel.add_mover).

# ring lanes round the statue: [radius, height, speed m/s (its sign the way round), spacing m]
const RINGS := [[114.0, 26.0, 15.0, 34.0], [108.0, 32.0, -13.0, 34.0], [320.0, 62.0, 19.0, 70.0], [328.0, 68.0, -19.0, 70.0], [560.0, 92.0, 23.0, 110.0], [840.0, 124.0, -25.0, 120.0]]
# straight lanes across the city over three of the spoke lines: [bearing, height, speed, spacing]; each is two lanes, one each way
const LINES := [[PI, 52.0, 21.0, 115.0], [PI + TAU / 6.0, 60.0, 21.0, 115.0], [PI + TAU / 3.0, 68.0, 21.0, 115.0]]
const HALF_LEN := 1150.0

# the near gardens: [bearing, distance, height, radius]
const GARDENS := [[0.75, 118.0, 58.0, 12.0], [-0.95, 112.0, 50.0, 10.0], [2.45, 92.0, 46.0, 9.0], [-2.55, 104.0, 64.0, 11.0], [1.7, 175.0, 80.0, 14.0], [-1.75, 190.0, 88.0, 13.0]]


static func build(lv: GointCityLevel) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	_traffic(lv)
	for g: Array in GARDENS:
		var b: float = g[0]
		var d: float = g[1]
		var node := Node3D.new()
		node.name = "Garden"
		node.position = Vector3(sin(b) * d, g[2], cos(b) * d)
		node.rotation.y = rng.randf() * TAU
		lv.add_child(node)
		var kit := GointKit.new()
		garden(kit, Vector3.ZERO, g[3], rng, false)
		var mi := kit.flush(node, lv.gl.mats, "GardenMesh", false)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lv.add_mover(node, 0.0, 0.7)
	# far gardens, still, one mesh
	var far := GointKit.new()
	for i in 14:
		var b := rng.randf() * TAU
		var d := rng.randf_range(330.0, 900.0)
		garden(far, Vector3(sin(b) * d, rng.randf_range(85.0, 170.0), cos(b) * d), rng.randf_range(14.0, 26.0), rng, true)
	var fm := far.flush(lv, lv.gl.mats, "FarGardens", false)
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blimp(lv)


# ---- traffic ----------------------------------------------------------------------------------------------------------------------------------------------------------

static func _traffic(lv: GointCityLevel) -> void:
	var lanes: Array[Color] = []
	for r: Array in RINGS:
		var rad: float = r[0]
		var n := int(TAU * rad / float(r[3]))
		for i in n:
			lanes.append(Color(rad, r[1], TAU * rad * float(i) / n, r[2]))
	for l: Array in LINES:
		var n := int(2.0 * HALF_LEN / float(l[3]))
		for way: float in [1.0, -1.0]:
			for i in n:
				lanes.append(Color(l[0], l[1], 2.0 * HALF_LEN * (float(i) + (0.5 if way < 0.0 else 0.0)) / n, float(l[2]) * way))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _pod_mesh(lv.gl.mats)
	mm.instance_count = lanes.size()
	for i in lanes.size():
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, lanes[i])
	mm.custom_aabb = AABB(Vector3(-HALF_LEN - 50.0, 0.0, -HALF_LEN - 50.0), Vector3(2.0 * HALF_LEN + 100.0, 200.0, 2.0 * HALF_LEN + 100.0))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Traffic"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lv.add_child(mi)


## One hover pod, nose along +z, about 5 m long: a fat rounded body, a bubble canopy, two thruster pods on stubby wings, a gold tail fin, a glow underneath
static func _pod_mesh(mats: Dictionary) -> ArrayMesh:
	var k := GointKit.new()
	# the body: a lathe round y, then laid down along z and squashed
	var prof := PackedVector3Array()
	var shape: Array[Vector2] = [Vector2(0.0, -2.6), Vector2(0.45, -2.5), Vector2(0.78, -2.1), Vector2(0.95, -1.2), Vector2(0.97, -0.2), Vector2(0.9, 0.8), Vector2(0.72, 1.7),
		Vector2(0.42, 2.35), Vector2(0.0, 2.6)]
	for s in shape:
		prof.append(Vector3(s.x, s.y + 2.6, 1.0))
	k.lathe(&"car_paint", Vector3(0, -2.6, 0), prof, 10, Color.WHITE)
	k.transform_parts(Transform3D(Basis(Vector3(1.25, 0, 0), Vector3(0, 0, 1), Vector3(0, -0.62, 0)), Vector3.ZERO))    # (lathe y -> nose +z, squashed flat; no mirror, so the faces keep their winding)
	# the canopy, a squashed half ball
	var dome := GointKit.new()
	var dp := PackedVector3Array()
	for i in 5:
		var a := PI * 0.5 * float(i) / 4.0
		dp.append(Vector3(cos(a), sin(a), 1.0))
	dome.lathe(&"car_glass", Vector3.ZERO, dp, 10, Color.WHITE)
	dome.transform_parts(Transform3D(Basis.from_scale(Vector3(0.72, 0.5, 1.25)), Vector3(0.0, 0.32, 0.35)))
	k.merge(dome)
	# wings and thrusters
	for side: float in [-1.0, 1.0]:
		k.hexa(&"car_trim", PackedVector3Array([Vector3(0.9 * side, -0.15, -1.3), Vector3(1.45 * side, -0.12, -1.5), Vector3(1.45 * side, -0.12, -0.6), Vector3(0.9 * side, -0.15, -0.1)]),
			PackedVector3Array([Vector3(0.9 * side, 0.0, -1.3), Vector3(1.45 * side, -0.02, -1.5), Vector3(1.45 * side, -0.02, -0.6), Vector3(0.9 * side, 0.0, -0.1)]), Color.WHITE)
		var t := GointKit.new()
		t.lathe(&"car_paint", Vector3(0, -1.0, 0), PackedVector3Array([Vector3(0.22, 0.0, 0.8), Vector3(0.34, 0.25, 1.0), Vector3(0.34, 1.5, 1.0), Vector3(0.26, 1.9, 1.0), Vector3(0.0, 2.05, 1.0)]), 6, Color.WHITE)
		t.lathe(&"car_glow", Vector3(0, -1.02, 0), PackedVector3Array([Vector3(0.0, 0.0, 1.0), Vector3(0.24, 0.02, 1.0)]), 6, Color.WHITE)
		t.transform_parts(Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(1.55 * side, -0.07, -0.9)))
		k.merge(t)
	# the tail fin and the glow under the belly
	k.hexa(&"car_trim", PackedVector3Array([Vector3(-0.06, 0.4, -2.3), Vector3(0.06, 0.4, -2.3), Vector3(0.06, 0.45, -1.2), Vector3(-0.06, 0.45, -1.2)]),
		PackedVector3Array([Vector3(-0.04, 1.25, -2.75), Vector3(0.04, 1.25, -2.75), Vector3(0.04, 1.2, -2.2), Vector3(-0.04, 1.2, -2.2)]), Color.WHITE)
	var glow := GointKit.new()
	glow.lathe(&"car_glow", Vector3.ZERO, PackedVector3Array([Vector3(0.0, 0.0, 1.0), Vector3(1.0, 0.0, 1.0)]), 10, Color.WHITE)
	glow.transform_parts(Transform3D(Basis.from_scale(Vector3(0.7, 1.0, 1.6)), Vector3(0.0, -0.6, 0.0)))
	k.merge(glow)
	return k.take_mesh(mats)


# ---- gardens ----------------------------------------------------------------------------------------------------------------------------------------------------------

## A floating garden: a lawn on a white rim shaped like a lily pad (a notch cut in it), a white bowl underneath with a gold band and a glowing thruster cone, trees, a little domed
## gazebo, ivy hanging over the rim. `at` is the lawn's middle. far: no gazebo or ivy, fewer sides.
static func garden(kit: GointKit, at: Vector3, rr: float, rng: RandomNumberGenerator, far: bool) -> void:
	var c := Vector2(at.x, at.z)
	var notch := rng.randf() * TAU
	var half := 0.28
	var pts := PackedVector2Array()
	var n := 16 if far else 40
	for i in n + 1:
		var a := notch + half + (TAU - 2.0 * half) * float(i) / n
		pts.append(c + Vector2(sin(a), cos(a)) * rr)
	pts.append(c + Vector2(sin(notch), cos(notch)) * rr * 0.4)
	var loop := GointKit.rounded(pts, 1.2, 2.0 if far else 1.0)
	var y := at.y
	kit.cap(&"lawn", GointKit.offset(loop, -0.3, true), y, true, Color.WHITE)
	var prof := PackedVector3Array([Vector3(-2.6, -3.0, 0.7), Vector3(-1.5, -2.6, 0.75), Vector3(0.0, -1.6, 0.85), Vector3(0.35, -1.2, 0.9), Vector3(0.5, -0.6, 1.0), Vector3(0.45, 0.25, 1.0),
		Vector3(0.25, 0.42, 1.0), Vector3(0.0, 0.42, 1.0), Vector3(-0.3, 0.3, 0.9), Vector3(-0.32, 0.02, 0.8)])
	kit.sweep(&"enamel", loop, prof, true, Color.WHITE, y)
	kit.sweep(&"gold", loop, PackedVector3Array([Vector3(0.505, -0.55, 1.0), Vector3(0.48, -0.15, 1.0)]), true, Color.WHITE, y)
	kit.cap(&"enamel", GointKit.offset(loop, -2.6, true), y - 3.0, false, Color.WHITE, 0.7)
	# the thruster cone under it
	var cone := at + Vector3(0, -3.0, 0)
	var ch := rr * 0.5
	kit.lathe(&"enamel", cone + Vector3(0, -ch, 0), PackedVector3Array([Vector3(rr * 0.12, 0.0, 0.7), Vector3(rr * 0.22, ch * 0.35, 0.8), Vector3(rr * 0.36, ch * 0.75, 0.9), Vector3(rr * 0.45, ch, 1.0)]), 10 if far else 24, Color.WHITE)
	kit.lathe(&"gold", cone + Vector3(0, -ch * 0.62, 0), PackedVector3Array([Vector3(rr * 0.3, 0.0, 1.0), Vector3(rr * 0.33, 0.12 * ch, 1.0), Vector3(rr * 0.33, 0.2 * ch, 1.0)]), 10 if far else 24, Color.WHITE)
	kit.lathe(&"glow", cone + Vector3(0, -ch - 0.05, 0), PackedVector3Array([Vector3(0.0, 0.0, 1.0), Vector3(rr * 0.12, 0.0, 1.0)]), 10 if far else 16, Color.WHITE)
	kit.lathe(&"glow", cone + Vector3(0, -0.3, 0), PackedVector3Array([Vector3(rr * 0.47, 0.0, 1.0), Vector3(rr * 0.47, 0.25, 1.0)]), 10 if far else 24, Color.WHITE)
	# trees
	var trees := 2 + int(rr / 6.0)
	for i in trees:
		var a := notch + PI + (1.0 if i % 2 == 0 else -1.0) * (0.85 + 0.75 * float(i / 2)) + rng.randf_range(-0.15, 0.15)     # (either side of the gazebo, clear of the notch)
		var d := rr * rng.randf_range(0.45, 0.72)
		var tp := at + Vector3(sin(a) * d, 0.0, cos(a) * d)
		var s := rng.randf_range(0.8, 1.3)
		kit.lathe(&"render", tp, PackedVector3Array([Vector3(0.22 * s, 0.0, 0.5), Vector3(0.16 * s, 3.4 * s, 0.85), Vector3(0.12 * s, 4.1 * s, 0.6)]), 6 if far else 8, Color(0.78, 0.76, 0.72))
		var ball := PackedVector3Array()
		for k in 9:
			var ph := PI * float(k) / 8.0 - PI * 0.5
			ball.append(Vector3(cos(ph) * 2.3 * s, 5.4 * s + sin(ph) * 2.1 * s, 0.55 + 0.45 * (sin(ph) * 0.5 + 0.5)))
		kit.lathe(&"leaf", tp, ball, 10 if far else 20, Color.WHITE)
	if far:
		return
	# a gazebo opposite the notch: a stone floor, six slim gold columns, a teal dome with a gold finial
	var gp := at + Vector3(sin(notch + PI) * rr * 0.3, 0.0, cos(notch + PI) * rr * 0.3)
	kit.lathe(&"stone", gp, PackedVector3Array([Vector3(2.8, -0.02, 0.8), Vector3(2.8, 0.2, 1.0), Vector3(2.6, 0.25, 1.0), Vector3(0.0, 0.25, 1.0)]), 24, Color.WHITE)
	for i in 6:
		var a := TAU * float(i) / 6.0
		kit.lathe(&"gold", gp + Vector3(sin(a) * 2.2, 0.25, cos(a) * 2.2), PackedVector3Array([Vector3(0.14, 0.0, 0.8), Vector3(0.1, 2.9, 1.0), Vector3(0.18, 3.1, 1.0)]), 8, Color.WHITE)
	var dome := PackedVector3Array([Vector3(2.7, 0.0, 0.8), Vector3(2.75, 0.2, 1.0)])
	for k in 8:
		var a := PI * 0.5 * float(k + 1) / 8.0
		dome.append(Vector3(cos(a) * 2.6, 0.2 + sin(a) * 2.2, 1.0))
	kit.lathe(&"teal", gp + Vector3(0, 3.3, 0), dome, 24, Color.WHITE)
	kit.lathe(&"gold", gp + Vector3(0, 5.65, 0), PackedVector3Array([Vector3(0.3, 0.0, 1.0), Vector3(0.12, 0.8, 1.0), Vector3(0.0, 1.6, 1.0)]), 8, Color.WHITE)
	GointTowers.vines(kit, loop, true, y + 0.1, 0.52, 4.5, rng, 0.55)


# ---- the blimp --------------------------------------------------------------------------------------------------------------------------------------------------------

## GOINT's blimp: a white envelope with gold bands, orange tail fins, a gondola, and a screen on each flank with GOINT in glowing blue. It circles the plaza slowly.
static func _blimp(lv: GointCityLevel) -> void:
	var k := GointKit.new()
	var prof := PackedVector3Array()
	var half_l := 19.0
	var rad := 7.2
	for i in 17:
		var t := float(i) / 16.0
		var yy := lerpf(-half_l, half_l, t)
		var f := 1.0 - pow(absf(yy) / half_l, 2.2)
		prof.append(Vector3(rad * pow(maxf(f, 0.0), 0.5), yy + half_l, 1.0))
	k.lathe(&"enamel", Vector3(0, -half_l, 0), prof, 32, Color.WHITE)
	for yy: float in [-5.0, 9.0]:
		var f := 1.0 - pow(absf(yy) / half_l, 2.2)
		var r := rad * sqrt(f) + 0.06
		k.lathe(&"gold", Vector3(0, yy, 0), PackedVector3Array([Vector3(r, 0.0, 1.0), Vector3(r, 0.7, 1.0)]), 32, Color.WHITE)
	k.transform_parts(Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3.ZERO))    # (lay it down: the lathe's +y becomes +z, the nose)
	# tail fins, a cross of four
	for i in 4:
		var a := PI * 0.25 + PI * 0.5 * i
		var o := Vector3(cos(a), sin(a), 0.0)
		var s := Vector3(-sin(a), cos(a), 0.0) * 0.25
		k.hexa(&"orange", PackedVector3Array([o * 3.0 - s + Vector3(0, 0, -11.0), o * 3.0 + s + Vector3(0, 0, -11.0), o * 3.0 + s + Vector3(0, 0, -17.5), o * 3.0 - s + Vector3(0, 0, -17.5)]),
			PackedVector3Array([o * 8.5 - s + Vector3(0, 0, -15.0), o * 8.5 + s + Vector3(0, 0, -15.0), o * 8.5 + s + Vector3(0, 0, -19.5), o * 8.5 - s + Vector3(0, 0, -19.5)]), Color.WHITE)
	# the gondola under the belly
	var g := GointKit.new()
	g.lathe(&"enamel", Vector3.ZERO, PackedVector3Array([Vector3(0.0, 0.0, 0.8), Vector3(1.0, 0.4, 0.9), Vector3(1.3, 1.5, 1.0), Vector3(1.3, 5.5, 1.0), Vector3(1.0, 6.6, 1.0), Vector3(0.0, 7.0, 1.0)]), 16, Color.WHITE)
	g.lathe(&"glass", Vector3(0, 2.0, 0), PackedVector3Array([Vector3(1.33, 0.0, 1.0), Vector3(1.33, 2.4, 1.0)]), 16, Color.WHITE)
	g.transform_parts(Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0.0, -rad - 0.6, -3.5)))
	k.merge(g)
	# the screens, one on each flank: a gold frame, a dark panel, GOINT in blue light
	for side: float in [1.0, -1.0]:
		k.hexa(&"gold", _quad_box(Vector3(7.0 * side, 0.4, 0.0), 0.8, 4.4, 10.2), _quad_box(Vector3(7.0 * side, 0.4, 0.0), 0.8, 4.4, 10.2, 1.0), Color.WHITE)
		k.hexa(&"screen", _quad_box(Vector3(7.42 * side, 0.4, 0.0), 0.12, 4.0, 9.6), _quad_box(Vector3(7.42 * side, 0.4, 0.0), 0.12, 4.0, 9.6, 1.0), Color.WHITE)
		var mid := PI * 0.5 * side
		var face := Vector2((7.48 - 400.0) * side, 0.0)
		GointSigns.arc_text(k, &"glow", "GOINT", GointSigns.RAJDHANI, 2.6, face, 400.0, mid, -0.9, 0.08, true)
		GointSigns.arc_text(k, &"gold", "LIFE ASSURANCE", GointSigns.RAJDHANI, 0.6, face, 400.0, mid, 1.75, 0.05, true)
	var node := Node3D.new()
	node.name = "Blimp"
	node.position = Vector3(0.0, 108.0, 300.0)
	lv.add_child(node)
	var mi := k.flush(node, lv.gl.mats, "BlimpMesh", false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lv.add_mover(node, 0.0, 0.0, -0.02)


## the bottom (top = 0) or top (top = 1) quad of a box centred at c, dx across x, dy tall, dz along z
static func _quad_box(c: Vector3, dx: float, dy: float, dz: float, top: float = 0.0) -> PackedVector3Array:
	var y := c.y + (dy * 0.5 if top > 0.5 else -dy * 0.5)
	return PackedVector3Array([Vector3(c.x - dx * 0.5, y, c.z - dz * 0.5), Vector3(c.x + dx * 0.5, y, c.z - dz * 0.5), Vector3(c.x + dx * 0.5, y, c.z + dz * 0.5), Vector3(c.x - dx * 0.5, y, c.z + dz * 0.5)])
