class_name DhProps
extends Node3D
## THE DOZING HILLS' set dressing (dh_level.gd), low-poly and textured the PS1 Spyro way (dh_prop.gdshader: Gouraud light per vertex, soft point-sampled tiles).
## Each kind is its own model placed from a list here, so moving or cutting one is one line (CLAUDE.md: small props are never fused into the ground); repeats share a MultiMesh.
##   TOWERS     the Tenders' round towers, in the originals' fairy-tale architecture (Insomniac's production design: flared bases, crenellated turrets, decorative
##              buttresses, the same amount of ornament everywhere): a stone foot that flares out, cream brick walls, a crenellated rim, three buttresses, an arched
##              wooden door, round warm windows, and the Tenders' own touch: a soft drooping nightcap of a roof with a pompom on its tip (they are a sleepy folk)
##   TREES      a thick bark trunk and one big faceted gumdrop crown, in the night's teals, blues and violets with a gold one here and there
##   BUSHES     low leafy humps along the paths and the cliff lips
##   THE GIANT  far off in the north its sleeping head over the neck ridge (a closed eye, a big nose puffing snore clouds as it breathes out), an ear standing up in the
##              north-east, a curled horn in the north-west, one of its whiskers arching across the sky over the ravine. Untextured, as the originals' far meshes were.
##   FALLS      the stream dropping into the ravine

const TOWERS: Array = [      # x, z, scale, roof colour, yaw (the door faces it)
	[24.0, -31.0, 1.0, 0x8a78e8, -1.9],       # the elder's, on its rise over the bowl
	[-5.0, 99.5, 1.35, 0xe87aa8, 3.1],        # the island tower (the first rescue)
	[33.0, 141.0, 1.1, 0x5ac0c8, 3.4],        # over the north meadow, where the thief runs
	[-52.0, 18.0, 0.95, 0xf0b048, 1.4],       # up on the west fur-hill, a silhouette against the sunset
	[-51.0, 133.0, 0.9, 0x9a7ae8, 1.2],       # (2026-12-01: was at -20, 146, where the breathing standing stones now climb to the ring knoll)
]
## the level's leaf colours (the tile is near-white: the vertex colour is the colour). Night (user, 2026-11-30, the PS1 Spyro night levels): teal, deep green,
## moonlit blue and violet, with one gold among them
const TREE_COLS: Array = [0x34b08a, 0x2e8c4e, 0x4a7ae0, 0x3aa0c8, 0x7a62dc, 0xe0b040]
## The trees, each placed on purpose (x, z, scale): they frame the path on the tail meadow, ring the bowl clear of the fight, mark the corners worth walking to,
## and stand on the cliff tops as silhouettes against the sunset. (2026-11-30: there were 64 scattered by random number, which read as filler.)
const TREES: Array = [
	[-9.0, -72.0, 1.1], [8.0, -66.0, 1.0], [-7.0, -54.0, 0.95], [10.0, -50.0, 1.15], [-16.0, -86.0, 1.2], [15.0, -88.0, 1.0], [18.0, -60.0, 0.9],      # the tail meadow
	[-38.0, -36.0, 1.2], [-40.0, -6.0, 1.0], [-20.0, -38.0, 0.95], [32.0, -14.0, 1.1], [36.0, -38.0, 1.25], [14.0, -40.0, 0.9], [30.0, 2.0, 1.0], [-36.0, 2.0, 1.1], [31.0, -25.0, 0.95],      # round the bowl
	[41.0, -55.0, 1.0],                                                                                                          # the east shelf
	[-9.0, 42.0, 1.0], [13.0, 43.5, 0.9], [26.0, 52.0, 1.05], [-11.0, 101.5, 0.9],                                                # the far bank, the east ramp, the island
	[-40.0, 124.0, 1.1], [-28.0, 132.0, 0.95], [-8.0, 128.0, 1.0], [12.0, 134.0, 1.2], [40.0, 122.0, 1.0], [48.0, 132.0, 0.9], [22.0, 147.0, 1.1], [-36.0, 150.0, 1.25],      # the north meadow
	[-38.0, 185.0, 1.3], [38.0, 187.0, 1.25], [-40.0, 166.0, 1.0], [42.0, 164.0, 1.1], [-12.0, 160.0, 0.9],      # (2026-12-01) round the chin plaza, clear of the fight
	[-55.0, -22.0, 1.5], [-59.0, 9.0, 1.35], [57.0, -8.0, 1.45], [59.0, 24.0, 1.3], [-72.0, 92.0, 1.5], [74.0, 100.0, 1.45], [46.0, 49.0, 1.3], [-31.0, 51.0, 1.35],      # the cliff tops
]
## The giant's head (2026-12-01): its centre. Its pink muzzle comes to z 196 over the chin plaza (dh_ground.gd CHIN_Y), its mouth under it at MOUTH; dh_north.gd
## opens the mouth for the yawn and builds the crown on the bridge of its nose.
const HEAD := Vector3(-14.0, 10.0, 323.0)
const MOUTH := Vector3(0.0, 5.2, 207.0)
const CLEAR: Array[Vector3] = [      # x, z, r: no tree here (fights, towers, knolls, the landing)
	Vector3(0.0, -80.0, 6.0), Vector3(0.0, -20.0, 10.0), Vector3(24.0, -31.0, 6.0), Vector3(-5.0, 99.5, 9.0), Vector3(0.0, 2.0, 5.0)]

var lv: DozingHillsLevel
var tower_at: Array[Vector3] = []
var _puffs: Array = []           # snore clouds: {mi, t, life, v}
var _puff_t := 0.0
var _nostrils: Array[Vector3] = []
var _was_breath := 0.0
var _puff_mat: StandardMaterial3D


func _init(level: DozingHillsLevel) -> void:
	lv = level
	name = "Props"


## where the towers stand (x, z, shadow radius): the land paints a shadow under each (dh_ground.gd spots)
static func shadow_spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for t: Array in TOWERS:
		out.append(Vector3(float(t[0]), float(t[1]), 4.2 * float(t[2])))
	for t: Array in TREES:
		out.append(Vector3(float(t[0]), float(t[1]), 2.7 * float(t[2])))
	return out


func build() -> void:
	for t: Array in TOWERS:
		_tower(float(t[0]), float(t[1]), float(t[2]), int(t[3]), float(t[4]))
	_trees()
	_bushes()
	_giant()
	_falls()


func update(dt: float) -> void:
	# snore clouds: a few as it breathes out
	var out := lv.breath < _was_breath
	_was_breath = lv.breath
	_puff_t -= dt
	if out and _puff_t <= 0.0 and lv.breath > 0.15 and lv.breath < 0.85:
		_puff_t = 1.2
		for n: Vector3 in _nostrils:
			_puff(n)
	for i in range(_puffs.size() - 1, -1, -1):
		var p: Dictionary = _puffs[i]
		p["t"] = float(p["t"]) + dt
		var u := float(p["t"]) / float(p["life"])
		var mi: MeshInstance3D = p["mi"]
		if u >= 1.0:
			mi.queue_free()
			_puffs.remove_at(i)
			continue
		mi.position += (p["v"] as Vector3) * dt
		mi.scale = Vector3.ONE * lerpf(2.5, 8.0, sqrt(u))
		mi.transparency = lerpf(0.55, 1.0, u)


# ---------------------------------------------------------------- shapes

## a box with its own flat faces (the PS1's chunky blocks): centre, half size, how much its top shrinks
static func box_geo(c: Vector3, hs: Vector3, taper: float, col: int) -> PlantBuild.Geo:
	var g := PlantBuild.Geo.new()
	var k := 1.0 - taper
	var p := [Vector3(-hs.x, -hs.y, -hs.z), Vector3(hs.x, -hs.y, -hs.z), Vector3(hs.x, -hs.y, hs.z), Vector3(-hs.x, -hs.y, hs.z),
		Vector3(-hs.x * k, hs.y, -hs.z * k), Vector3(hs.x * k, hs.y, -hs.z * k), Vector3(hs.x * k, hs.y, hs.z * k), Vector3(-hs.x * k, hs.y, hs.z * k)]
	var faces := [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]
	var cl := PlantBuild.lin(col)
	for f: Array in faces:
		var a: Vector3 = p[f[0]]
		var b: Vector3 = p[f[1]]
		var cc: Vector3 = p[f[2]]
		var n := (cc - a).cross(b - a).normalized()
		var base := g.pos.size()
		for i: int in f:
			g.pos.append((p[i] as Vector3) + c)
			g.nor.append(n)
			g.col.append(cl)
		g.idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	return g


static func _ring(r: float, n: int) -> PackedVector3Array:
	var p := PackedVector3Array()
	for i in n + 1:
		var a := TAU * i / n
		p.append(Vector3(sin(a) * r, 0.0, cos(a) * r))
	return p


func _mesh(g: PlantBuild.Geo, mat: Material, xf: Transform3D, nm: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = g.mesh(mat)
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


# ---------------------------------------------------------------- towers

func _tower(x: float, z: float, s: float, roof: int, yaw: float) -> void:
	var gy := lv.ground.ground_y(x, z)
	var stone := PlantBuild.Geo.new()
	var wall := PlantBuild.Geo.new()
	var roof_g := PlantBuild.Geo.new()
	var wood := PlantBuild.Geo.new()
	var glow := PlantBuild.Geo.new()
	var plain := PlantBuild.Geo.new()
	# the foot flares out over the ground; the walls; the crenellated rim
	stone.merge(PlantBuild.lathe(PackedVector2Array([Vector2(3.35, -1.6), Vector2(3.3, -0.1), Vector2(2.95, 0.5), Vector2(2.6, 0.9)]), PackedInt32Array([0xffffff]), 12))
	wall.merge(PlantBuild.lathe(PackedVector2Array([Vector2(2.62, 0.85), Vector2(2.56, 3.2), Vector2(2.46, 5.7)]), PackedInt32Array([0xfff4e8]), 12, 0, 0.0, 0.0, 0.0, false))
	wall.merge(PlantBuild.lathe(PackedVector2Array([Vector2(2.44, 5.65), Vector2(2.9, 5.85), Vector2(2.9, 6.35)]), PackedInt32Array([0xffe8d0]), 12, 0, 0.0, 0.0, 0.0, false))
	for k in 8:      # the merlons
		var a := TAU * (k + 0.5) / 8.0
		wall.merge(box_geo(Vector3(0.0, 6.65, 2.72), Vector3(0.42, 0.32, 0.22), 0.0, 0xffe8d0), Transform3D(Basis(Vector3.UP, a), Vector3.ZERO))
	for k in 3:      # the buttresses, round the back
		var a := PI + (k - 1) * 0.95
		stone.merge(box_geo(Vector3(0.0, 1.3, 2.95), Vector3(0.32, 1.4, 0.55), 0.55, 0xffffff), Transform3D(Basis(Vector3.UP, a), Vector3.ZERO))
	# the roof: a soft nightcap drooping over to one side, a pompom on its tip
	var cap := PackedVector3Array()
	for k in 7:
		var u := k / 6.0
		cap.append(Vector3(sin(u * 1.6) * 1.9 * u * u, 6.2 + 5.2 * sin(u * 1.35), -0.4 * u * u))
	roof_g.merge(PlantBuild.tube(PlantBuild.curve(cap, 3), 2.75, 0.2, 12, roof, roof, 0.0, 0.0))
	var tip := cap[cap.size() - 1]
	plain.merge(PlantBuild.blob(0.55, Vector3.ONE, 0.0, 0xf8eef8, 0xffffff, 0.0, 8, 6), Transform3D(Basis.IDENTITY, tip + Vector3(0.0, -0.15, 0.0)))
	# the door: an arch of planks on the front, a stone step
	var dg := PlantBuild.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.78, 0.0), Vector2(0.78, 1.25), Vector2(0.5, 1.8), Vector2(0.0, 1.98)]), PackedInt32Array([0xffffff]), 10, 0, 0.0, 0.0, 0.0, false)
	wood.merge(dg, Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, 0.12, 1.0)), Vector3(0.0, 0.75, 2.6)))
	stone.merge(box_geo(Vector3(0.0, 0.62, 3.05), Vector3(0.95, 0.16, 0.45), 0.0, 0xffffff))
	# the windows: round, warm, lit from inside, a wooden frame each
	for w: Array in [[0.7, 3.5, 0.5], [-0.9, 5.0, 0.45], [2.2, 4.3, 0.42], [-2.4, 2.9, 0.42]]:
		var a := float(w[0])
		var wy := float(w[1])
		var wr := float(w[2])
		var rad := 2.6 - 0.055 * (wy - 2.6)
		var wb := Basis(Vector3.UP, a)
		var c := wb * Vector3(0.0, wy, rad)
		glow.merge(PlantBuild.blob(wr, Vector3(1.0, 1.0, 0.25), 0.0, 0xffb040, 0xffe080, 0.0, 8, 4), Transform3D(wb, c))
		wood.merge(PlantBuild.tube(_ring(wr + 0.08, 8), 0.1, 0.1, 5, 0x8a5434, 0x8a5434, 0.0, 0.0, false), Transform3D(wb * Basis(Vector3.RIGHT, PI * 0.5), c + wb * Vector3(0.0, 0.0, 0.05)))
	var xf := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), Vector3(x, gy, z))
	_mesh(stone, lv.pmat("stone", "stone", 1, Vector2(5.0, 0.45)), xf, "TowerStone")
	_mesh(wall, lv.pmat("brick", "brick", 1, Vector2(4.0, 0.26)), xf, "TowerWall")
	_mesh(roof_g, lv.pmat("roof", "roof", 1, Vector2(5.0, 0.42)), xf, "TowerRoof")
	_mesh(wood, lv.pmat("wood", "wood", 2, Vector2(0.9, 0.9)), xf, "TowerWood")
	_mesh(glow, lv.mats["glow"], xf, "TowerWindows")
	_mesh(plain, lv.mats["vc"], xf, "TowerPompom")
	lv.world.add({"kind": "disc", "cx": x, "cz": z, "r": 2.75 * s, "bottom": gy - 2.0, "top": gy + 7.0 * s, "tag": "wall"})
	tower_at.append(Vector3(x, gy, z))


# ---------------------------------------------------------------- trees and bushes

## A tree the way the PS1 Spyro levels drew them (user's reference frames, 2026-11-30): a thick, slightly bent trunk and one big chunky crown, a faceted gumdrop
## with a flat-ish underside, the scalloped leaf tile on it, darker under and lighter on top. (Replaced the stacked lumpy balls, which read as pine cones.)
func _tree_mesh(seed_: int, col: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var trunk := PlantBuild.Geo.new()
	var crown := PlantBuild.Geo.new()
	var lean := Vector3(rng.randf_range(-0.4, 0.4), 0.0, rng.randf_range(-0.4, 0.4))
	var hgt := rng.randf_range(3.6, 4.6)
	var path := PackedVector3Array([Vector3(0.0, -0.3, 0.0), Vector3(lean.x * 0.25, hgt * 0.5, lean.z * 0.25), lean + Vector3(0.0, hgt, 0.0)])
	trunk.merge(PlantBuild.tube(PlantBuild.curve(path, 2), 0.62, 0.34, 7, 0xffffff, 0xffffff, 0.0, 0.0))
	var top := path[2]
	var r := rng.randf_range(2.6, 3.2)
	var tall := rng.randf_range(1.0, 1.35)
	# the crown: a lathe profile from a tucked-in underside out to its widest just above the trunk, up to a soft point
	var prof := PackedVector2Array([Vector2(r * 0.35, -0.5), Vector2(r * 0.92, -0.1), Vector2(r, 0.55), Vector2(r * 0.9, 1.5 * tall), Vector2(r * 0.62, 2.5 * tall),
		Vector2(r * 0.26, 3.2 * tall), Vector2(0.02, 3.45 * tall)])
	var g := PlantBuild.lathe(prof, PackedInt32Array([0xffffff]), 9, 0, 0.0, 0.05, float(seed_), true)
	var c := PlantBuild.lin(col)
	var lo := c * Color(0.42, 0.42, 0.55)
	var hi := c * 1.25
	for k in g.col.size():
		var u := clampf((g.pos[k].y + 0.5) / (3.9 * tall), 0.0, 1.0)
		g.col[k] = lo.lerp(c, smoothstep(0.0, 0.35, u)).lerp(hi, smoothstep(0.55, 1.0, u))
	crown.merge(g, Transform3D(Basis.IDENTITY, top + Vector3(0.0, -0.2, 0.0)))
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, trunk.arrays())
	m.surface_set_material(0, lv.pmat("bark", "bark", 1, Vector2(2.0, 0.5), {"sway": 0.12}))
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, crown.arrays())
	m.surface_set_material(1, lv.pmat("leaf", "leaf", 1, Vector2(3.0, 0.42), {"sway": 0.12}))
	return m


func _trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var spots: Array[Vector3] = []
	var sizes: Array[float] = []
	for t: Array in TREES:
		spots.append(Vector3(float(t[0]), lv.ground.ground_y(float(t[0]), float(t[1])), float(t[1])))
		sizes.append(float(t[2]))
	var kinds := TREE_COLS.size()
	var per: Array = []
	for k in kinds:
		per.append([])
	for i in spots.size():
		(per[i % kinds] as Array).append(Vector3(spots[i].x, spots[i].y, spots[i].z))
		(per[i % kinds] as Array).append(sizes[i])
	for k in kinds:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _tree_mesh(900 + k, int(TREE_COLS[k]))
		var list: Array = per[k]
		mm.instance_count = list.size() / 2
		for i in list.size() / 2:
			var p: Vector3 = list[i * 2]
			var sc: float = list[i * 2 + 1]
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), p))
			lv.world.add({"kind": "disc", "cx": p.x, "cz": p.z, "r": 0.42 * sc, "bottom": p.y - 1.0, "top": p.y + 4.0 * sc, "tag": "wall"})
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Trees%d" % k
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


## low leafy humps by the paths and along the cliff lips (no collider: you walk through them)
func _bushes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 515
	var g := PlantBuild.blob(0.9, Vector3(1.3, 0.72, 1.1), 0.18, 0x2a8a6a, 0x6ad0a8, 3.0, 7, 5)      # (night teal, a step lighter than the grass they sit on, so they don't read as boulders)
	g.merge(PlantBuild.blob(0.6, Vector3(1.1, 0.8, 1.0), 0.18, 0x2a8a6a, 0x6ad0a8, 5.0, 7, 5), Transform3D(Basis.IDENTITY, Vector3(0.75, 0.05, 0.2)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = g.mesh(lv.pmat("bush", "leaf", 2, Vector2(0.7, 0.7)))
	var xs: Array[Transform3D] = []
	for i in 3000:
		if xs.size() >= 46:
			break
		var x := rng.randf_range(-58.0, 62.0)
		var z := rng.randf_range(-100.0, 150.0)
		if not _plantable(x, z, 1.6):
			continue
		var p := Vector2(x, z)
		var near_path := minf(DhGround.line_dist(p, DhGround.PATH), DhGround.line_dist(p, DhGround.PATH2)) < 3.6
		var y := lv.ground.ground_y(x, z)
		var lip := y - minf(minf(lv.ground.ground_y(x - 3.0, z), lv.ground.ground_y(x + 3.0, z)), minf(lv.ground.ground_y(x, z - 3.0), lv.ground.ground_y(x, z + 3.0))) > 2.5
		if not (near_path or lip):
			continue
		var sc := rng.randf_range(0.7, 1.3)
		xs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.8, 1.1), sc)), Vector3(x, y - 0.1, z)))
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Bushes"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


## flat dry grass, off the paths and out of the clearings
func _plantable(x: float, z: float, margin: float) -> bool:
	var g := lv.ground
	var y := g.ground_y(x, z)
	if g.normal_at(x, z).y < 0.9:
		return false
	if not is_nan(g.water_y(x, z)) or y < -1.0:
		return false
	var p := Vector2(x, z)
	if DhGround.line_dist(p, DhGround.PATH) < margin * 0.6 or DhGround.line_dist(p, DhGround.PATH2) < margin * 0.5 or DhGround.line_dist(p, DhGround.STREAM) < 3.0:
		return false
	if DhGround.line_dist(p, DhGround.PATH3) < margin * 0.5 or DhGround.line_dist(p, DhGround.PATH4) < margin * 0.5:
		return false
	for c: Vector3 in CLEAR:
		if Vector2(c.x - x, c.y - z).length() < c.z + margin:
			return false
	if DhGround.rbox(x, z, 5.0, 22.0, 40.0, 16.0, 5.0) < 3.0:      # the ravine's lip
		return false
	if DhGround.rbox(x, z, 2.0, 50.0, 16.5, 12.0, 4.0) < 1.0 and z > 52.0:      # the lookout stays bare
		return false
	return true


# ---------------------------------------------------------------- the giant, far off

func _giant() -> void:
	var fur := 0x2e6e62      # (night, 2026-11-30: the giant's fur moonlit teal, like the valley's grass in the shade)
	var fur_hi := 0x5aa890
	var head := PlantBuild.Geo.new()
	var hc := HEAD      # (2026-12-01: was (-30, 10, 360), far scenery; it now closes the north meadow, its muzzle over the chin plaza, so the finale can climb it)
	head.merge(PlantBuild.blob(80.0, Vector3(1.25, 0.62, 1.0), 0.05, 0x1e4a4a, fur_hi, 3.0, 18, 11), Transform3D(Basis.IDENTITY, hc))
	head.merge(PlantBuild.blob(34.0, Vector3(1.4, 0.7, 1.1), 0.04, 0x245850, fur, 5.0, 14, 9), Transform3D(Basis.IDENTITY, hc + Vector3(14.0, -12.0, -78.0)))
	head.merge(PlantBuild.blob(15.0, Vector3(1.5, 0.85, 1.0), 0.03, 0xc07a8a, 0xe8a0b0, 8.0, 12, 8), Transform3D(Basis.IDENTITY, hc + Vector3(14.0, 6.0, -112.0)))
	for sx: float in [-1.0, 1.0]:
		var nos := hc + Vector3(14.0 + sx * 9.0, 4.0, -124.0)
		head.merge(PlantBuild.blob(3.6, Vector3(1.0, 0.7, 0.5), 0.0, 0x3a2030, 0x3a2030, 0.0, 8, 5), Transform3D(Basis.IDENTITY, nos))
		_nostrils.append(nos + Vector3(0.0, 2.0, -4.0))
	for sx: float in [-1.0, 1.0]:      # the closed eyes: a lid each, a dark crease and a fringe of lashes
		var ec := hc + Vector3(sx * 46.0 + 8.0, 24.0, -52.0)
		var eb := Basis(Vector3.UP, sx * 0.35)
		head.merge(PlantBuild.blob(17.0, Vector3(1.4, 0.75, 0.6), 0.02, 0x2e6a60, 0x62b09a, 11.0, 12, 8), Transform3D(eb, ec))
		var crease := PackedVector3Array()
		for k in 7:
			var u := (k / 6.0) * 2.0 - 1.0
			crease.append(ec + eb * Vector3(u * 21.0, -2.0 - 4.5 * (1.0 - u * u), -9.6))
		head.merge(PlantBuild.tube(PlantBuild.curve(crease, 2), 1.3, 1.3, 5, 0x2a2238, 0x2a2238, 0.0, 0.0, false))
		for k in 7:
			var u := (k / 6.0) * 1.6 - 0.8
			var at := ec + eb * Vector3(u * 21.0, -2.5 - 4.5 * (1.0 - u * u), -9.8)
			head.merge(PlantBuild.tube(PackedVector3Array([at, at + Vector3(u * 3.0, -5.0, -3.0)]), 0.7, 0.1, 4, 0x2a2238, 0x4a3a58, 0.0, 0.0, false))
	_far_mesh(head, "GiantHead")
	var sh := HEAD - Vector3(-30.0, 10.0, 360.0)      # (the ear and the horn moved with the head)
	var ear := PlantBuild.leaf(110.0, 34.0, -0.5, 0.6, 0xd87a9a, 0xffc0d0, 8, 4, 0xe8a0b8)
	_far_mesh(ear.moved(Transform3D(Basis(Vector3.UP, -2.4) * Basis(Vector3.RIGHT, -1.25), Vector3(140.0, 0.0, 290.0) + sh)), "GiantEar")
	var horn := PackedVector3Array()
	for k in 12:
		var u := k / 11.0
		horn.append(Vector3(-170.0 + 40.0 * sin(u * 3.6), 10.0 + 120.0 * u, 280.0 - 30.0 * u + 40.0 * (1.0 - cos(u * 3.6))) + sh)
	_far_mesh(PlantBuild.tube(PlantBuild.curve(horn, 2), 22.0, 2.0, 10, 0xd8c8b0, 0xfff4e0, 0.06, 2.0), "GiantHorn")
	# (2026-11-30: the round far hills that stood all round are gone: dh_castle.gd's jagged mountains stand there now, as in the PS1 Spyro levels)
	_puff_mat = StandardMaterial3D.new()
	_puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_puff_mat.albedo_color = Color(0.96, 0.86, 0.95, 0.5)


func _far_mesh(g: PlantBuild.Geo, nm: String) -> void:
	var mi := _mesh(g, lv.mats["vc"], Transform3D.IDENTITY, nm)
	mi.extra_cull_margin = 64.0


func _puff(at: Vector3) -> void:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 8
	sm.rings = 4
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = _puff_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	add_child(mi)
	_puffs.append({"mi": mi, "t": 0.0, "life": 3.5, "v": Vector3(randf_range(-1.5, 1.5), 4.0, -5.0)})


# ---------------------------------------------------------------- the falls

func _falls() -> void:
	var top := Vector3(19.2, DhGround.STREAM_Y, 7.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 8
	var pts: Array[Vector3] = []
	for k in rows + 1:
		var u := k / float(rows)
		pts.append(top + Vector3(0.0, -u * (DhGround.STREAM_Y - DhGround.RIVER_Y + 0.3), 1.2 * u + 0.8 * u * u))
	for k in rows:
		var a := pts[k]
		var b := pts[k + 1]
		var w := 2.2
		for v: Array in [[a, -w, k], [b, -w, k + 1], [a, w, k], [a, w, k], [b, -w, k + 1], [b, w, k + 1]]:
			st.set_uv(Vector2(0.5 + float(v[1]) / (2.0 * w), float(v[2]) / rows))
			st.set_normal(Vector3(0.0, 0.0, 1.0))
			st.add_vertex((v[0] as Vector3) + Vector3(float(v[1]), 0.0, 0.0))
	var m := ShaderMaterial.new()
	m.shader = load("res://levels/dozing_hills/dh_falls.gdshader")
	m.set_shader_parameter(&"tex", lv.tex("water"))
	var mi := MeshInstance3D.new()
	mi.name = "Falls"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
