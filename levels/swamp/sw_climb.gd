class_name SwClimb
extends Node3D
## The swamp's platforming stretch (levels/swamp/swamp_level.gd): the lily pool and the hollow cypress. Giant lily pads float across the deep pool from the causeway's end: the first
## hops are short (taught), then they spread out and one rides lower than the rest (developed); from the last pad a cap of a giant mushroom steps you up onto the stump's roots, and
## glowing shelf fungus winds up round the trunk of a huge broken cypress to its hollow top, where a crystal grows (combined: the Whirligigs come at you while you climb, sw_fights.gd).
## Falling only puts you in the pool: swim back to the pads (memory: encounter-design-bar, fail states cost seconds). Glow means "you can stand here" (cool mint and violet): the
## pads' rims and the shelves' edges.
## One line per pad / shelf below: move or remove one there and restart.

## pads: x, z, radius, how far it rides under the others (m)
const PADS := [[49.5, -11.0, 1.7, 0.0], [52.4, -9.4, 1.5, 0.0], [55.2, -11.2, 1.6, 0.0], [58.6, -9.0, 1.5, 0.04], [61.8, -11.6, 1.7, 0.0], [65.2, -9.6, 1.4, 0.1],
	[68.3, -6.6, 1.6, 0.0]]
const STUMP := Vector3(70.0, 0.0, 2.6)              # the hollow cypress (y from the floor)
const STUMP_R := 3.3
const TOP := 9.6                                    # its broken top (over the water)
const MUSH := [Vector3(69.2, 1.1, -3.4)]            # the mushroom cap step: x, top, z
## shelves round the trunk: angle (radians, 0 = +z) and top height
const SHELVES := [[3.6, 2.2], [4.5, 3.4], [5.4, 4.6], [6.3, 5.8], [7.2, 7.0], [8.1, 8.2]]

var lv: SwampLevel
var _pads: Array = []                # [node, base y, sink]
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func _init(level: SwampLevel) -> void:
	lv = level
	name = "LilyPoolClimb"
	_rng.seed = 77


func build() -> void:
	_lily_pads()
	_stump()
	_shelves()


## the stump's foot: heights on it count from the water (its roots go down into the pool)
func base() -> Vector3:
	return Vector3(STUMP.x, maxf(lv.ground.ground_y(STUMP.x, STUMP.z), SwGround.WATER_Y), STUMP.z)


func _glow_ring(r: float, col: int) -> PlantBuild.Geo:
	var g := PlantBuild.Geo.new()
	var seg := 24
	var c := PlantBuild.lin(col)
	for i in seg + 1:
		var a := TAU * i / seg
		g.pos.append(Vector3(sin(a) * r, 0.06, cos(a) * r))
		g.pos.append(Vector3(sin(a) * (r - 0.12), 0.07, cos(a) * (r - 0.12)))
		g.col.append(c)
		g.col.append(c)
		g.nor.append(Vector3.UP)
		g.nor.append(Vector3.UP)
	for i in seg:
		var k := i * 2
		g.idx.append_array([k, k + 2, k + 1, k + 1, k + 2, k + 3])
	return g


func _lily_pads() -> void:
	var pad_mesh := lv.flora._pad(1.0).mesh(lv.flora.m["pad"])
	for d: Array in PADS:
		var r: float = d[2]
		var node := Node3D.new()
		node.position = Vector3(d[0], SwGround.WATER_Y + 0.02 - float(d[3]), d[1])
		node.rotation.y = _rng.randf() * TAU
		add_child(node)
		var mi := MeshInstance3D.new()
		mi.mesh = pad_mesh
		mi.scale = Vector3(r, 1.6, r)
		node.add_child(mi)
		var rim := MeshInstance3D.new()
		rim.mesh = _glow_ring(r * 0.96, SwFlora.MINT).mesh(lv.flora.m["lily"])
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(rim)
		# a lily on some of them
		if _rng.randf() < 0.5:
			var fl := MeshInstance3D.new()
			fl.mesh = lv.flora._lily(SwFlora.VIOLET).mesh(lv.flora.m["lily"])
			fl.position = Vector3(r * 0.45, 0.04, 0.2)
			fl.scale = Vector3.ONE * 1.4
			node.add_child(fl)
		lv.world.add({"kind": "disc", "cx": d[0], "cz": d[1], "r": r * 0.92, "bottom": -1.0, "top": node.position.y + 0.06, "tag": "floor"})
		_pads.append([node, node.position.y, 0.0])
	var l := OmniLight3D.new()
	l.light_color = PlantBuild.lin(SwFlora.MINT)
	l.light_energy = 1.4
	l.omni_range = 12.0
	l.position = Vector3(58.0, 1.5, -10.0)
	add_child(l)


## the broken hollow cypress: a fat fluted stump, its top torn open and full of dark, moss down its sides; and the mushroom cap you step up from the last pad
func _stump() -> void:
	var foot := base()
	var prof := PackedVector2Array()
	var cols := PackedInt32Array()
	var n := 16
	for i in n + 1:
		var u := float(i) / n
		var y := -2.0 + (TOP + 2.4) * u
		var r := STUMP_R * (1.0 + 0.5 * exp(-maxf(y, 0.0) / 1.5)) * (1.0 - 0.1 * u)
		prof.append(Vector2(r, y))
		cols.append(JungleFlora.mix_hex(0x2a2a30, 0x4a4652, u))
	prof.append(Vector2(STUMP_R * 0.72, TOP + 0.1))      # the rim folds in to the hollow
	cols.append(0x1a181c)
	prof.append(Vector2(STUMP_R * 0.68, TOP - 0.3))
	cols.append(0x0c0a0e)
	var g := PlantBuild.lathe(prof, cols, 20, 10, 0.16, 0.12, 3.3, false)
	# a jagged torn top: lift and drop the rim's vertices
	for i in g.pos.size():
		var p := g.pos[i]
		if p.y > TOP - 0.6:
			var a := atan2(p.x, p.z)
			g.pos[i].y += 0.9 * maxf(0.0, sin(a * 3.0 + 1.0)) * smoothstep(TOP - 0.6, TOP + 0.4, p.y)
	SwFlora._cool(g)
	var mi := MeshInstance3D.new()
	mi.mesh = g.moved(Transform3D(Basis.IDENTITY, foot)).mesh(lv.flora.m["bark"])
	add_child(mi)
	# the hollow's floor: dark rotten wood the ore stands on
	var hol := PlantBuild.blob(STUMP_R * 0.7, Vector3(1.0, 0.12, 1.0), 0.2, 0x141216, 0x2a2622, 1.0, 14, 6)
	var hm := MeshInstance3D.new()
	hm.mesh = hol.mesh(lv.flora.m["knee"])
	hm.position = foot + Vector3(0.0, TOP - 0.05, 0.0)
	add_child(hm)
	lv.world.add({"kind": "disc", "cx": foot.x, "cz": foot.z, "r": STUMP_R + 0.2, "bottom": foot.y - 3.0, "top": foot.y + TOP, "tag": "wall"})
	var moss := PlantBuild.Geo.new()
	for k in 9:
		var a := TAU * k / 9.0 + _rng.randf_range(-0.2, 0.2)
		lv.flora._beard(moss, foot + Vector3(sin(a) * STUMP_R * 1.02, TOP - 0.2, cos(a) * STUMP_R * 1.02), _rng.randf_range(1.5, 3.5))
	var mm := MeshInstance3D.new()
	mm.mesh = moss.mesh(lv.flora.m["moss"])
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mm)
	# the mushroom cap: a fat stalk out of the water, a broad glowing cap to stand on
	for c: Vector3 in MUSH:
		var stalk := PlantBuild.tube(PackedVector3Array([Vector3(c.x, -2.0, c.z), Vector3(c.x + 0.1, c.y - 0.3, c.z)]), 0.55, 0.42, 10, 0xb8c4c0, 0xd8e4dc, 0.1, 2.0)
		var cap := PlantBuild.lathe(PackedVector2Array([Vector2(1.6, -0.1), Vector2(1.55, 0.08), Vector2(1.1, 0.35), Vector2(0.0, 0.5)]), PackedInt32Array([0x9a5cff, 0x9a5cff, 0x7a48d0, 0x4a2a80]), 16)
		var sm := MeshInstance3D.new()
		sm.mesh = stalk.mesh(lv.flora.m["stem"])
		add_child(sm)
		var cm := MeshInstance3D.new()
		cm.mesh = cap.mesh(lv.flora.m["cap"])
		cm.position = Vector3(c.x + 0.1, c.y - 0.42, c.z)
		add_child(cm)
		lv.world.add({"kind": "disc", "cx": c.x + 0.1, "cz": c.z, "r": 1.45, "bottom": c.y - 0.5, "top": c.y, "tag": "floor"})
	var l := OmniLight3D.new()
	l.light_color = PlantBuild.lin(SwFlora.VIOLET)
	l.light_energy = 1.6
	l.omni_range = 10.0
	l.position = foot + Vector3(-2.0, 5.0, -3.0)
	add_child(l)


## bracket fungus winding up the trunk: each a thick glowing half-disc to land on
func _shelves() -> void:
	var foot := base()
	var g := PlantBuild.Geo.new()
	var glow := PlantBuild.Geo.new()
	for d: Array in SHELVES:
		var a: float = d[0]
		var y: float = d[1]
		var dir := Vector3(sin(a), 0.0, cos(a))
		var rr := STUMP_R * (1.0 + 0.5 * exp(-y / 1.5)) * (1.0 - 0.1 * y / TOP)
		var c := foot + dir * (rr + 0.55) + Vector3.UP * y
		var shelf := PlantBuild.blob(1.0, Vector3(1.25, 0.28, 1.0), 0.15, 0x4a3a4a, 0x8a7a8a, a * 3.0, 12, 6)
		var xf := Transform3D(Basis(Vector3.UP, a), c - Vector3.UP * 0.1)
		g.merge(shelf.moved(xf))
		var rim := _glow_ring(1.0, SwFlora.MINT if int(a * 10.0) % 2 == 0 else SwFlora.VIOLET)
		glow.merge(rim.moved(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(1.2, 1.0, 0.95)), c + Vector3.UP * 0.1)))
		lv.world.add({"kind": "disc", "cx": c.x, "cz": c.z, "r": 1.05, "bottom": c.y - 0.45, "top": c.y + 0.1, "tag": "floor"})
	var sm := MeshInstance3D.new()
	sm.mesh = g.mesh(lv.flora.m["knee"])
	add_child(sm)
	var gm := MeshInstance3D.new()
	gm.mesh = glow.mesh(lv.flora.m["lily"])
	gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gm)


func update(dt: float) -> void:
	_t += dt
	var P := Game.player
	for q: Array in _pads:
		var node: Node3D = q[0]
		var on := P.grounded and Vector2(P.x - node.position.x, P.z - node.position.z).length() < 1.6 and absf(P.y - node.position.y) < 0.5
		q[2] = move_toward(float(q[2]), 0.07 if on else 0.0, dt * 0.6)
		node.position.y = float(q[1]) - float(q[2]) + 0.015 * sin(_t * 1.3 + node.position.x)
