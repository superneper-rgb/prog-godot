class_name SwFlora
extends RefCounted
## The swamp's plants (levels/swamp/swamp_level.gd), built in code from PlantBuild shapes and the jungle's kit (levels/jungle_test/jungle_flora.gd, its shaders): bald cypresses on
## buttress roots standing in the water with their knees round them, feathery dark crowns, grey moss hanging off every bough and strings of glowing seeds among it, lily pads on the still
## water with a few luminous lilies, reeds along the shores, glowing mushrooms at the trees' feet, and fireflies. Landmark trees are a list below (one line each); the rest are scattered
## by rule, clear of the paths, the clearings the level keeps out (`keep`) and the deep pools. Repeated plants are MultiMeshes; bark is merged per quarter of the map.
## Ambient glow stays cool (mint, cyan, violet, a little lime): magenta belongs to the crystals and amber to danger.

## x, z, height, trunk radius, buttress fins
const LANDMARKS := [
	[-4.0, -52.0, 31.0, 2.3, 8],        # the crash cypress: the engine ends against its roots
	[-24.0, -40.0, 26.0, 1.7, 6],
	[20.0, -56.0, 25.0, 1.6, 6],
	[-12.0, -82.0, 27.0, 1.9, 7],
	[16.0, -84.0, 28.0, 1.8, 7],
	[-34.0, 4.0, 27.0, 1.8, 6],
	[-58.0, 30.0, 29.0, 2.0, 7],
	[-26.0, 40.0, 26.0, 1.7, 6],
	[38.0, -40.0, 27.0, 1.8, 7],
	[10.0, -30.0, 24.0, 1.5, 6],
	[-46.0, -24.0, 28.0, 1.9, 7],
	[-70.0, -50.0, 30.0, 2.1, 8],
	[-62.0, -28.0, 26.0, 1.7, 6],
	[58.0, 46.0, 30.0, 2.0, 7],
	[34.0, 52.0, 26.0, 1.7, 6],
	[56.0, 24.0, 25.0, 1.6, 6],
	[-26.0, 60.0, 29.0, 1.9, 7],
	[10.0, 66.0, 27.0, 1.8, 6],
	[6.0, 8.0, 25.0, 1.6, 6],
	[26.0, 2.0, 24.0, 1.5, 6],
	# ---- the north (2026-11-28) ----
	[-48.0, 94.0, 28.0, 1.9, 7],
	[40.0, 86.0, 27.0, 1.8, 6],
	[8.0, 128.0, 30.0, 2.0, 7],
	[72.0, 124.0, 26.0, 1.7, 6],
	[-64.0, 132.0, 29.0, 2.0, 7],
	[80.0, 46.0, 25.0, 1.6, 6],
	[46.0, 70.0, 26.0, 1.7, 6],
	[-74.0, 84.0, 27.0, 1.8, 6],
]
const MINT := 0x52ffc0
const CYAN := 0x4ccaff
const VIOLET := 0x7466ff      # (bluer than it was: at full glow 0x9a5cff went pink, and pink is the crystals')
const LIME := 0xb8ff6a
const GLOWS := [MINT, CYAN, VIOLET, MINT, CYAN, LIME]

var lv: SwampLevel
var G: SwGround
var rng := RandomNumberGenerator.new()
var keep: Array[Vector3] = []          # x, z, radius: clearings nothing tall grows in
var trees: Array[Vector3] = []         # x, z, radius of every trunk
var glows: Array = []                  # [Vector3, Color, weight]: where the level may put a light
var m: Dictionary = {}


func _init(level: SwampLevel, clear: Array[Vector3]) -> void:
	lv = level
	G = level.ground
	keep = clear
	rng.seed = 5150


func build() -> void:
	_materials()
	_trees()
	_lilies()
	_reeds()
	_shrooms()
	_fireflies()


func _materials() -> void:
	var J := "res://levels/jungle_test/"
	var nz := {"noise_tex": lv.noise, "noise_nrm": lv.noise_nrm}
	m["bark"] = lv.shader_mat(J + "jungle_bark.gdshader", nz.merged({"scale": 0.32, "stretch": 0.14, "bump": 1.3, "moss_color": Color(0.07, 0.15, 0.13), "moss": 0.8, "moss_low": 3.0,
		"vein": 0.0}))
	m["knee"] = lv.shader_mat(J + "jungle_bark.gdshader", nz.merged({"scale": 0.5, "stretch": 0.3, "bump": 1.4, "moss_color": Color(0.07, 0.15, 0.13), "moss": 1.0, "moss_low": 1.2, "vein": 0.0}))
	var lf := {"noise_tex": lv.noise}
	m["crown"] = lv.shader_mat(J + "jungle_leaf.gdshader", lf.merged({"sway": 0.12, "sway_speed": 0.5, "backlight": 0.45, "rough": 0.7}))
	m["moss"] = lv.shader_mat(J + "jungle_leaf.gdshader", lf.merged({"sway": 0.22, "sway_speed": 0.55, "sway_by": 0, "backlight": 0.6, "rough": 0.9, "mottle": 0.5}))
	m["pad"] = lv.shader_mat(J + "jungle_leaf.gdshader", lf.merged({"sway": 0.0, "backlight": 0.1, "rough": 0.35, "mottle": 0.45}))
	m["reed"] = lv.shader_mat(J + "jungle_leaf.gdshader", lf.merged({"sway": 0.08, "sway_speed": 0.8, "backlight": 0.35, "rough": 0.6}))
	m["stem"] = lv.shader_mat(J + "jungle_leaf.gdshader", lf.merged({"sway": 0.0, "backlight": 0.4, "rough": 0.5}))
	m["seed"] = lv.shader_mat(J + "jungle_glow.gdshader", {"sway": 0.22, "sway_speed": 0.55, "sway_by": 0, "energy": 5.0, "pulse": 0.4, "speed": 0.8})
	m["lily"] = lv.shader_mat(J + "jungle_glow.gdshader", {"sway": 0.0, "energy": 3.2, "pulse": 0.25, "speed": 0.6})
	m["cap"] = lv.shader_mat(J + "jungle_glow.gdshader", {"sway": 0.0, "energy": 1.9, "pulse": 0.25, "speed": 0.5})      # (at 3.0 the Glowhollow's caps bloomed white and lost their colour)


func mesh_node(g: PlantBuild.Geo, mat: Material, shadows: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = g.mesh(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lv.add_child(mi)
	return mi


const CHUNK := 40.0


static func chunk_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CHUNK), floori(p.z / CHUNK))


## a MultiMesh per 40 m chunk (culled in pieces), each named `label`; returns the first
func instances(mesh: Mesh, xfs: Array[Transform3D], tints: PackedColorArray, shadows: bool, vis_end: float = 0.0, label: String = "") -> MultiMeshInstance3D:
	var by: Dictionary = {}
	for i in xfs.size():
		var q := chunk_of(xfs[i].origin)
		if not by.has(q):
			by[q] = [[] as Array, PackedColorArray()]
		(by[q][0] as Array).append(xfs[i])
		if not tints.is_empty():      # (2026-11-30: was `(by[q][1] as PackedColorArray).append(...)`, which appends to a copy: no MultiMesh here ever got its tints)
			var cs: PackedColorArray = by[q][1]
			cs.append(tints[i])
			by[q][1] = cs
	var first: MultiMeshInstance3D = null
	for q: Vector2i in by:
		var xs: Array[Transform3D] = []
		xs.assign(by[q][0])
		var mi := _instances_one(mesh, xs, by[q][1], shadows, vis_end)
		if label != "":
			mi.name = label
		if first == null:
			first = mi
	return first if first != null else MultiMeshInstance3D.new()


func _instances_one(mesh: Mesh, xfs: Array[Transform3D], tints: PackedColorArray, shadows: bool, vis_end: float = 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not tints.is_empty()
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		if mm.use_colors:
			mm.set_instance_color(i, tints[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_end > 0.0:
		mi.visibility_range_end = vis_end
		mi.visibility_range_end_margin = 10.0
	lv.add_child(mi)
	return mi


func surfaces(parts: Array) -> ArrayMesh:
	var am := ArrayMesh.new()
	for p: Array in parts:
		var g: PlantBuild.Geo = p[0]
		if g.pos.is_empty():
			continue
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g.arrays())
		am.surface_set_material(am.get_surface_count() - 1, p[1])
	return am


func tints(n: int, k: float) -> PackedColorArray:
	var out := PackedColorArray()
	for i in n:
		var l := 1.0 + rng.randf_range(-k, k)
		var hue := rng.randf_range(-k, k) * 0.6
		out.append(Color(l * (1.0 - hue * 0.3), l, l * (1.0 + hue * 0.4), 1.0))
	return out


static func _white(n: int) -> PackedColorArray:
	var out := PackedColorArray()
	out.resize(n)
	out.fill(Color.WHITE)
	return out


## each instance's tint times what its region does to that kind of plant (levels/swamp/sw_looks.gd, 2026-11-30: greyer crowns on the Flats, olive in the Barrens, cold at the Giant...)
static func by_region(xfs: Array[Transform3D], t: PackedColorArray, kind: String) -> PackedColorArray:
	for i in t.size():
		var o := xfs[i].origin
		t[i] = t[i] * SwLooks.tint(o.x, o.z, kind)
	return t


func foot(x: float, z: float) -> Vector3:
	return Vector3(x, G.ground_y(x, z), z)


func kept_out(x: float, z: float, pad: float) -> bool:
	for k: Vector3 in keep:
		if Vector2(x - k.x, z - k.y).length() < k.z + pad:
			return true
	return false


func near_tree(x: float, z: float, pad: float) -> bool:
	var cx := floori(x / 16.0)
	var cz := floori(z / 16.0)
	for i in range(cx - 1, cx + 2):
		for j in range(cz - 1, cz + 2):
			for t: Vector3 in _tree_hash.get(Vector2i(i, j), []):
				if Vector2(x - t.x, z - t.y).length() < t.z + pad:
					return true
	return false


# ---- the cypresses ---------------------------------------------------------------------------------------------------------------------------------------------------------

## a feathery cypress crown clump: flat sprays of fine needles, drooping at the ends (instanced; about 3 m across)
func _crown_clump() -> PlantBuild.Geo:
	var g := PlantBuild.Geo.new()
	var n := 9      # (16 fronds of 10 segments was 2.6k triangles a clump, 6 M for the swamp's crowns)
	for i in n:
		var u := float(i) / n
		var ln := rng.randf_range(2.0, 2.8)
		var f := JungleFlora.frond(ln, ln * 0.36, rng.randf_range(0.9, 1.5), 7, 0x0d2a26, JungleFlora.mix_hex(0x2a6a5a, 0x3c7f62, rng.randf()), 0x4f9a7a, 5)
		var b := Basis(Vector3.UP, i * 2.39996 + rng.randf_range(-0.2, 0.2)) * Basis(Vector3.RIGHT, lerpf(-0.25, 0.9, sqrt(u)) + rng.randf_range(-0.1, 0.1))
		g.merge(f, Transform3D(b, Vector3(0.0, 0.25 * (1.0 - u), 0.0)))
	return g


## cool the jungle tree's warm bark down to the swamp's: grey-violet bark, blue-green moss
static func _cool(g: PlantBuild.Geo) -> void:
	for i in g.col.size():
		var c := g.col[i]
		var l := c.r * 0.35 + c.g * 0.45 + c.b * 0.2
		var mossy := clampf((c.g - c.r) * 6.0, 0.0, 1.0)
		var cool := Color(l * 1.0, l * 1.02, l * 1.25, c.a).lerp(Color(l * 0.7, l * 1.3, l * 1.2, c.a), mossy)      # (lighter than the jungle's: the moon has to find the trunks)
		g.col[i] = cool


## A tree shape the scattered trees share (2026-11-29: at Tabora's size the swamp has ~2000 trees; building each its own mesh took seconds, so the scattered ones are a handful of
## shapes turned and scaled, drawn as MultiMeshes. The landmarks above are still one of a kind).
class Proto:
	var bark: Mesh
	var parts: Array = []                   # [Mesh, material key] for the hanging moss, the seed vines, the seeds
	var clumps: Array[Transform3D] = []
	var hulls: Array[PackedVector3Array] = []
	var foot_r := 1.0
	var h := 25.0
	var lite := false
	var glows: Array = []                   # [local point, colour, weight]
	var xfs: Dictionary = {}                # tree chunk -> [Transform3D]

const TREE_CHUNK := 120.0                   # the scattered trees' MultiMeshes are cut this coarse (draw calls: 8 shapes x 4 parts per chunk)
const AREA_K := (2.0 * SwGround.PLAY_X) * (SwGround.PLAY_ZN - SwGround.PLAY_ZS) / (172.0 * 248.0)      # the play area against the old swamp's: what the scatter counts scale by
var thin: Array = []                        # [x, z, radius, density]: where the woods open up (the level's regions set it before build())
var _tree_hash: Dictionary = {}             # 16 m cell -> [Vector3] (near_tree)


func _add_tree(t: Vector3) -> void:
	trees.append(t)
	var q := Vector2i(floori(t.x / 16.0), floori(t.y / 16.0))
	if not _tree_hash.has(q):
		_tree_hash[q] = []
	(_tree_hash[q] as Array).append(t)


## how thick the woods are here (1: the old swamp's; the thin list opens it up)
func density(x: float, z: float) -> float:
	var d := 1.0
	for t: Array in thin:
		var k := 1.0 - smoothstep(float(t[2]) * 0.7, float(t[2]), Vector2(x - float(t[0]), z - float(t[1])).length())
		d = minf(d, lerpf(1.0, float(t[3]), k))
	return d


func _proto(h: float, r0: float, lite: bool) -> Proto:
	var P := Proto.new()
	P.h = h
	P.lite = lite
	var boughs: Array = []
	for k in rng.randi_range(2, 3):
		boughs.append({"yaw": rng.randf() * TAU, "len": rng.randf_range(6.0, 10.0), "y": h * rng.randf_range(0.6, 0.85), "rise": rng.randf_range(0.08, 0.2)})
	var flat := func(_x: float, _z: float) -> float: return 0.0
	var T := JungleFlora.tree(Vector3.ZERO, h, r0, rng, {"fins": 0 if lite else rng.randi_range(3, 5), "boughs": boughs, "crown": 2, "seg": 12 if lite else 18, "rings": 9 if lite else 14}, flat)
	_cool(T.bark)
	P.bark = T.bark.mesh(m["bark"])
	P.foot_r = T.foot_r
	P.hulls = T.hulls
	for c: Transform3D in T.clumps:
		P.clumps.append(Transform3D(c.basis.scaled(Vector3(1.25, 0.75, 1.25)), c.origin))
	if not lite:
		var moss := PlantBuild.Geo.new()
		var vine := PlantBuild.Geo.new()
		var seeds := PlantBuild.Geo.new()
		for a: Vector3 in T.hangs:
			_hang(a, 0.0, moss, vine, seeds, P.glows)
		for q: Array in [[moss, "moss"], [vine, "crown"], [seeds, "seed"]]:
			if not (q[0] as PlantBuild.Geo).pos.is_empty():
				P.parts.append([(q[0] as PlantBuild.Geo).mesh(m[q[1]]), q[1]])
	return P


func _trees() -> void:
	var specs: Array = []      # the landmarks: [foot, h, r0, fins, crown, boughs]
	for d: Array in LANDMARKS:
		var lr := float(d[3]) * 0.62      # (the list's radii read as jungle giants: a cypress is slimmer)
		specs.append([foot(d[0], d[1]), float(d[2]), lr, mini(int(d[4]), 5), 2, 3])
		_add_tree(Vector3(d[0], d[1], lr * 2.6))
	var protos: Array[Proto] = []
	for k in 6:
		protos.append(_proto(rng.randf_range(21.0, 29.0), rng.randf_range(0.85, 1.15), false))
	for k in 2:
		protos.append(_proto(rng.randf_range(22.0, 31.0), rng.randf_range(0.85, 1.1), true))
	var knees: Array[Transform3D] = []
	var clumps: Array[Transform3D] = []
	# scattered: a jittered grid inside, denser in the band along the edge
	for pass_ in 2:
		var cell := 12.0 if pass_ == 0 else 7.5
		var z := SwGround.PLAY_ZS - 22.0
		while z < SwGround.PLAY_ZN + 26.0:
			var x := -SwGround.PLAY_X - 26.0
			while x < SwGround.PLAY_X + 26.0:
				var px := x + rng.randf_range(-0.4, 0.4) * cell
				var pz := z + rng.randf_range(-0.4, 0.4) * cell
				x += cell
				var out := SwGround.outside(px, pz)
				var edge := out > 0.02 or absf(px) > SwGround.PLAY_X - 10.0 or pz < SwGround.PLAY_ZS + 10.0 or pz > SwGround.PLAY_ZN - 8.0
				if pass_ == 1 and not edge:
					continue
				if out > 0.97 or rng.randf() < (0.35 if pass_ == 0 else 0.15):
					continue
				if not edge and rng.randf() > density(px, pz):
					continue
				var y := G.ground_y(px, pz)
				if y < -1.6 and out < 0.3:
					continue
				if kept_out(px, pz, 2.0) or G.trodden(px, pz) > 0.08 or near_tree(px, pz, 4.5):
					continue
				var lite := edge and out > 0.3
				var P: Proto = protos[6 + rng.randi() % 2] if lite else protos[rng.randi() % 6]
				var s := rng.randf_range(0.85, 1.15) * (1.08 if edge else 1.0)
				var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(px, y, pz))
				_add_tree(Vector3(px, pz, P.foot_r * s * 2.2))
				var q := Vector2i(floori(px / TREE_CHUNK), floori(pz / TREE_CHUNK))
				if not P.xfs.has(q):
					P.xfs[q] = []
				(P.xfs[q] as Array).append(xf)
				for c: Transform3D in P.clumps:
					clumps.append(xf * c)
				for g: Array in P.glows:
					if rng.randf() < 0.25:
						glows.append([xf * (g[0] as Vector3), g[1], g[2]])
				if out < 0.5:
					lv.world.add({"kind": "disc", "cx": px, "cz": pz, "r": P.foot_r * s, "bottom": y - 2.0, "top": y + P.h * s, "tag": "wall"})
					if not P.hulls.is_empty():
						var hs: Array[PackedVector3Array] = []
						for hl: PackedVector3Array in P.hulls:
							hs.append(xf * hl)
						lv.world.add_convex(hs, "wall")
				if y < 0.12 and not lite:
					_knees_round(knees, px, pz, s)
			z += cell
	for P: Proto in protos:
		for q: Vector2i in P.xfs:
			var xs: Array[Transform3D] = []
			xs.assign(P.xfs[q])
			_instances_one(P.bark, xs, by_region(xs, _white(xs.size()), "bark"), true).name = "Bark"      # (2026-11-30: pale bark at the Giant and on the Flats, sw_looks.gd)
			for part: Array in P.parts:
				var ht := by_region(xs, _white(xs.size()), "moss_hang") if part[1] == "moss" else PackedColorArray()
				_instances_one(part[0], xs, ht, false, 220.0).name = "Hangs"
	# the landmarks: each its own
	var barks: Dictionary = {}      # chunk -> Geo (so the trees off screen, and out of the shadow's reach, are culled in pieces)
	var hangs := PackedVector3Array()
	for s: Array in specs:
		var ft: Vector3 = s[0]
		var h: float = s[1]
		var r0: float = s[2]
		var boughs: Array = []
		for k in int(s[5]):
			boughs.append({"yaw": rng.randf() * TAU, "len": rng.randf_range(6.0, 10.0), "y": h * rng.randf_range(0.6, 0.85), "rise": rng.randf_range(0.08, 0.2)})
		var T := JungleFlora.tree(ft, h, r0, rng, {"fins": int(s[3]), "boughs": boughs, "crown": int(s[4]), "seg": 18, "rings": 14}, G.ground_y)
		_cool(T.bark)
		var q := chunk_of(ft)
		if not barks.has(q):
			barks[q] = PlantBuild.Geo.new()
		(barks[q] as PlantBuild.Geo).merge(T.bark)
		for c: Transform3D in T.clumps:
			clumps.append(Transform3D(c.basis.scaled(Vector3(1.25, 0.75, 1.25)), c.origin))
		hangs.append_array(T.hangs)
		lv.world.add({"kind": "disc", "cx": ft.x, "cz": ft.z, "r": T.foot_r, "bottom": ft.y - 2.0, "top": ft.y + h, "tag": "wall"})
		if not T.hulls.is_empty():
			lv.world.add_convex(T.hulls, "wall")
		if ft.y < 0.12:
			_knees_round(knees, ft.x, ft.z, r0)
	for q: Vector2i in barks:
		mesh_node(barks[q], m["bark"]).name = "Bark"
	var cg := _crown_clump()
	instances(cg.mesh(m["crown"]), clumps, by_region(clumps, tints(clumps.size(), 0.18), "crown"), false, 0.0, "Crowns")      # (no shadows: under a low moon the crowns' shadows cost 1.7 ms at 1080p; the trunks still cast)
	_knees(knees)
	_hangs(hangs)


## cypress knees round a tree that stands in water
func _knees_round(knees: Array[Transform3D], x: float, z: float, r0: float) -> void:
	for k in rng.randi_range(4, 9):
		var a := rng.randf() * TAU
		var r := r0 * 1.6 + rng.randf_range(0.6, 4.5)
		var kp := foot(x + sin(a) * r, z + cos(a) * r)
		if G.trodden(kp.x, kp.z) > 0.1 or kept_out(kp.x, kp.z, 0.0):
			continue
		var s2 := rng.randf_range(0.6, 1.5)
		knees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s2, s2 * rng.randf_range(0.8, 1.4), s2)), kp))


func _knees(xfs: Array[Transform3D]) -> void:
	var g := PlantBuild.Geo.new()
	var path := PlantBuild.curve(PackedVector3Array([Vector3(0.0, -0.6, 0.0), Vector3(0.05, 0.3, 0.02), Vector3(0.12, 0.8, 0.05), Vector3(0.1, 1.05, 0.08)]), 4)
	g.merge(PlantBuild.tube(path, 0.32, 0.06, 9, 0x2e2a2c, 0x4a4446, 0.3, 3.0))
	var mi := instances(g.mesh(m["knee"]), xfs, by_region(xfs, tints(xfs.size(), 0.15), "knee"), true, 120.0)
	mi.name = "Knees"


## Moss hangs off the boughs in long grey-green beards; one in four anchors carries a string of glowing seeds instead
func _hangs(anchors: PackedVector3Array) -> void:
	var moss := PlantBuild.Geo.new()
	var vine := PlantBuild.Geo.new()
	var seeds := PlantBuild.Geo.new()
	for p: Vector3 in anchors:
		_hang(p, G.ground_y(p.x, p.z), moss, vine, seeds, glows)
	mesh_node(moss, m["moss"], false).name = "Moss"
	mesh_node(vine, m["crown"], false).name = "SeedVines"
	mesh_node(seeds, m["seed"], false).name = "Seeds"


## one anchor's hanging: a moss beard, or (one in five) a vine of glowing seeds
func _hang(p: Vector3, floor_y: float, moss: PlantBuild.Geo, vine: PlantBuild.Geo, seeds: PlantBuild.Geo, glow_list: Array) -> void:
	var room := p.y - maxf(floor_y, SwGround.WATER_Y) - 2.6
	if room < 2.0:
		return
	if rng.randf() < 0.2:
		var glow := GLOWS[rng.randi() % GLOWS.size()] as int
		JungleFlora.vine(p, rng.randf_range(minf(3.0, room), minf(room, 9.0)), rng, vine, seeds, glow)
		if rng.randf() < 0.25:
			glow_list.append([p - Vector3.UP * 4.0, PlantBuild.lin(glow), 0.4])
	else:
		_beard(moss, p, rng.randf_range(minf(2.0, room), minf(room, 7.5)))


## a beard of hanging moss: three crossed ribbons, ragged and tapering, weighted to sway more toward the end
func _beard(g: PlantBuild.Geo, anchor: Vector3, ln: float) -> void:
	var drift := Vector3(rng.randf_range(-0.3, 0.3), 0.0, rng.randf_range(-0.3, 0.3))
	var segs := 7
	for r in 3:
		var a := r * PI / 3.0 + rng.randf_range(-0.3, 0.3)
		var side := Vector3(cos(a), 0.0, sin(a))
		var w0 := rng.randf_range(0.35, 0.6)
		var base := g.pos.size()
		for i in segs + 1:
			var u := float(i) / segs
			var c := anchor + Vector3(0.0, -ln * u, 0.0) + drift * u * u
			var w := w0 * (1.0 - u * 0.85) * (0.75 + 0.5 * PlantBuild.noise3(c * 1.7 + Vector3(r * 7.0, 0.0, 0.0)))
			var col := PlantBuild.lin(JungleFlora.mix_hex(0x3b4a48, 0x7d9290, u * 0.8 + rng.randf() * 0.2))
			col.a = clampf(u * 2.2, 0.0, 2.2)
			var ragged := -0.12 * u * float(i % 2)
			g.pos.append(c - side * w * 0.5 + Vector3(0.0, ragged, 0.0))
			g.pos.append(c + side * w * 0.5)
			g.col.append(col)
			g.col.append(col)
			g.nor.append(side.cross(Vector3.UP))
			g.nor.append(side.cross(Vector3.UP))
		for i in segs:
			var k := base + i * 2
			g.idx.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])      # both faces (the leaf shader culls back faces)
			g.idx.append_array([k, k + 2, k + 1, k + 1, k + 2, k + 3])


# ---- on the water ------------------------------------------------------------------------------------------------------------------------------------------------------------

## a lily pad: a flat disc with a notch, its rim turned up a little, veins from the middle
func _pad(r: float) -> PlantBuild.Geo:
	var g := PlantBuild.Geo.new()
	var seg := 18
	var notch := 0.42
	g.pos.append(Vector3(0.0, 0.03, 0.0))
	g.col.append(PlantBuild.lin(0x3f7a4a))
	g.nor.append(Vector3.UP)
	for ring in 2:
		var rr := r * (0.55 if ring == 0 else 1.0)
		for i in seg + 1:
			var a := notch * 0.5 + (TAU - notch) * float(i) / seg
			var lift := 0.0 if ring == 0 else 0.04
			g.pos.append(Vector3(sin(a) * rr, 0.02 + lift, cos(a) * rr))
			var vein := 0.5 + 0.5 * cos(a * 9.0)
			g.col.append(PlantBuild.lin(JungleFlora.mix_hex(0x1d4a36, 0x2f6a46, vein * 0.5 + ring * 0.3)))
			g.nor.append(Vector3.UP)
	for i in seg:
		g.idx.append_array([0, 1 + i, 2 + i])
		var a := 1 + i
		var b := 1 + i + 1
		var c := 1 + (seg + 1) + i
		var d := c + 1
		g.idx.append_array([a, c, b, b, c, d])
	# (wound so the faces point up)
	var fixed := PackedInt32Array()
	var t := 0
	while t < g.idx.size():
		var p0 := g.pos[g.idx[t]]
		var p1 := g.pos[g.idx[t + 1]]
		var p2 := g.pos[g.idx[t + 2]]
		if (p2 - p0).cross(p1 - p0).y >= 0.0:
			fixed.append_array([g.idx[t], g.idx[t + 1], g.idx[t + 2]])
		else:
			fixed.append_array([g.idx[t], g.idx[t + 2], g.idx[t + 1]])
		t += 3
	g.idx = fixed
	return g


## a luminous lily: a cup of pale petals glowing from inside
func _lily(c: int) -> PlantBuild.Geo:
	var g := PlantBuild.Geo.new()
	for i in 7:
		var lf := PlantBuild.leaf(0.26, 0.11, 0.6, 0.3, JungleFlora.mix_hex(c, 0xffffff, 0.15), JungleFlora.mix_hex(c, 0xffffff, 0.7), 5, 2)
		g.merge(lf, Transform3D(Basis(Vector3.UP, TAU * i / 7.0) * Basis(Vector3.RIGHT, -0.75), Vector3(0.0, 0.04, 0.0)))
	g.merge(PlantBuild.blob(0.05, Vector3(1.0, 1.3, 1.0), 0.1, 0xffffff, c, 2.0, 8, 6).moved(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, 0.0))))
	return g


func _lilies() -> void:
	var pads: Array[Transform3D] = []
	var flowers: Array = [[], [], []]       # by colour
	var cols := [VIOLET, CYAN, MINT]
	for i in int(260 * AREA_K):
		# clusters: a centre on calm water, then pads round it
		var cx := rng.randf_range(-SwGround.PLAY_X, SwGround.PLAY_X)
		var cz := rng.randf_range(SwGround.PLAY_ZS + 2.0, SwGround.PLAY_ZN - 2.0)
		var y := G.ground_y(cx, cz)
		if y > -0.15 or SwGround.outside(cx, cz) > 0.2 or G.trodden(cx, cz) > 0.05 or kept_out(cx, cz, 0.0):
			continue
		var n := rng.randi_range(3, 9)
		for k in n:
			var px := cx + rng.randf_range(-3.0, 3.0)
			var pz := cz + rng.randf_range(-3.0, 3.0)
			if G.ground_y(px, pz) > -0.12 or near_tree(px, pz, -0.8):
				continue
			var s := rng.randf_range(0.45, 1.1)
			pads.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(px, SwGround.WATER_Y + 0.005, pz)))
			if rng.randf() < 0.12:
				var ci := rng.randi() % 3
				(flowers[ci] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), Vector3(px + 0.15, SwGround.WATER_Y + 0.03, pz)))
				if rng.randf() < 0.18:
					glows.append([Vector3(px, 0.6, pz), PlantBuild.lin(cols[ci]), 0.5])
	instances(_pad(0.6).mesh(m["pad"]), pads, by_region(pads, tints(pads.size(), 0.2), "pad"), false, 140.0).name = "LilyPads"
	for ci in 3:
		var xs: Array[Transform3D] = []
		xs.assign(flowers[ci])
		if not xs.is_empty():
			instances(_lily(cols[ci]).mesh(m["lily"]), xs, PackedColorArray(), false, 160.0).name = "Lilies"


## reeds and cattails along the shores (where the floor comes up to the waterline)
func _reeds() -> void:
	var g := PlantBuild.Geo.new()
	for i in 9:
		var ln := rng.randf_range(1.0, 1.9)
		var lf := PlantBuild.leaf(ln, 0.07, rng.randf_range(0.2, 0.6), 0.2, 0x1f3a30, 0x5f7a5a, 4, 1)
		g.merge(lf, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.35, -0.05)), Vector3(rng.randf_range(-0.25, 0.25), -0.1, rng.randf_range(-0.25, 0.25))))
	for i in 2:
		var base := Vector3(rng.randf_range(-0.2, 0.2), -0.1, rng.randf_range(-0.2, 0.2))
		var top := base + Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(1.5, 2.0), rng.randf_range(-0.1, 0.1))
		g.merge(PlantBuild.tube(PackedVector3Array([base, top]), 0.02, 0.015, 4, 0x2a3a2a, 0x3a4a32, 0.0, 0.0, false))
		g.merge(PlantBuild.tube(PackedVector3Array([top - Vector3.UP * 0.32, top - Vector3.UP * 0.02]), 0.055, 0.05, 7, 0x3a2620, 0x4a3226, 0.05, i * 3.0))
	var xfs: Array[Transform3D] = []
	var tries := 0
	while xfs.size() < int(1250 * AREA_K) and tries < int(12500 * AREA_K):      # (900 until the north was added, 2026-11-28; by area since the swamp grew, 2026-11-29)
		tries += 1
		var x := rng.randf_range(-SwGround.PLAY_X - 4.0, SwGround.PLAY_X + 4.0)
		var z := rng.randf_range(SwGround.PLAY_ZS, SwGround.PLAY_ZN)
		var y := G.ground_y(x, z)
		if y < -0.32 or y > 0.12 or SwGround.outside(x, z) > 0.3 or G.trodden(x, z) > 0.1 or kept_out(x, z, -2.0) or near_tree(x, z, -1.0):
			continue
		var s := rng.randf_range(0.7, 1.3)
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.2), s)), Vector3(x, y, z)))
	instances(g.mesh(m["reed"]), xfs, by_region(xfs, tints(xfs.size(), 0.2), "reed"), false, 110.0).name = "Reeds"


## glowing mushrooms: clusters at the trees' feet on dry ground, and wherever the level asks for more (`patch`)
func _shrooms() -> void:
	var by_col: Dictionary = {}
	for t: Vector3 in trees:
		if SwGround.outside(t.x, t.y) > 0.3:
			continue
		for k in rng.randi_range(0, 3):
			var a := rng.randf() * TAU
			var r := t.z * 0.45 + rng.randf_range(0.4, 2.2)
			var p := foot(t.x + sin(a) * r, t.y + cos(a) * r)
			if p.y < 0.05:
				continue
			_shroom_at(by_col, p, rng.randf_range(0.9, 2.2))
	_flush_shrooms(by_col)


var _shroom_cols: Dictionary = {}      # colour -> [Transform3D] waiting for patch() and _flush


func _shroom_at(by_col: Dictionary, p: Vector3, s: float, col: int = -1) -> void:
	var c := col if col >= 0 else GLOWS[rng.randi() % GLOWS.size()] as int
	if not by_col.has(c):
		var fresh: Array[Transform3D] = []
		by_col[c] = fresh
	(by_col[c] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p - Vector3.UP * 0.03))
	if s > 1.6 and rng.randf() < 0.3:
		glows.append([p + Vector3.UP * 0.6, PlantBuild.lin(c), 0.6])


## a dense patch of mushrooms round a point (Glowhollow, the village)
func patch(at: Vector2, r: float, n: int, cols: Array, s0: float = 1.0, s1: float = 2.6) -> void:
	for i in n:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * r
		var p := foot(at.x + sin(a) * d, at.y + cos(a) * d)
		if p.y < 0.03 or G.trodden(p.x, p.z) > 0.3:
			continue
		_shroom_at(_shroom_cols, p, rng.randf_range(s0, s1), cols[rng.randi() % cols.size()])


func flush_patches() -> void:
	_flush_shrooms(_shroom_cols)
	_shroom_cols = {}


func _flush_shrooms(by_col: Dictionary) -> void:
	for c: int in by_col:
		var xs: Array[Transform3D] = by_col[c]
		var M := JungleFlora.mushrooms(rng, c)
		var mi := instances(surfaces([[M[0], m["stem"]], [M[1], m["cap"]]]), xs, PackedColorArray(), false, 130.0)
		mi.name = "Mushrooms"


# ---- in the air --------------------------------------------------------------------------------------------------------------------------------------------------------------

func _fireflies() -> void:
	var spots := [[Vector3(0.0, 1.8, -62.0), Vector3(22.0, 1.4, 16.0), 70], [Vector3(-42.0, 2.2, 20.0), Vector3(18.0, 2.0, 18.0), 90], [Vector3(-58.0, 1.6, -40.0), Vector3(14.0, 1.4, 14.0), 120],
		[Vector3(28.0, 1.5, -30.0), Vector3(14.0, 1.2, 12.0), 50], [Vector3(46.0, 2.0, 38.0), Vector3(16.0, 1.8, 16.0), 60], [Vector3(-8.0, 1.8, 52.0), Vector3(16.0, 1.6, 16.0), 50],
		[Vector3(60.0, 2.5, -4.0), Vector3(14.0, 3.0, 14.0), 60], [Vector3(-20.0, 1.8, -20.0), Vector3(16.0, 1.2, 22.0), 50],
		[Vector3(66.0, 2.2, 60.0), Vector3(16.0, 1.8, 16.0), 70], [Vector3(60.0, 1.6, 92.0), Vector3(12.0, 1.4, 12.0), 110], [Vector3(24.0, 2.0, 102.0), Vector3(16.0, 2.0, 14.0), 60],
		[Vector3(-30.0, 3.0, 118.0), Vector3(22.0, 3.0, 18.0), 90]]      # (2026-11-28: the Bowlfish, the Glowmere, the ship, Mother)
	var cols := [Color(0.9, 2.6, 1.8), Color(0.8, 1.8, 2.8), Color(1.7, 1.0, 2.8)]
	var i := 0
	for s: Array in spots:
		particles(Transform3D(Basis.IDENTITY, s[0]), s[1], int(s[2]), 0.07, cols[i % cols.size()], 7.0)
		i += 1


func particles(xf: Transform3D, ext: Vector3, n: int, size: float, col: Color, life: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.preprocess = life
	p.transform = xf
	p.visibility_aabb = AABB(-ext - Vector3.ONE * 3.0, (ext + Vector3.ONE * 3.0) * 2.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = ext
	pm.gravity = Vector3(0.0, -0.01, 0.0)
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.25
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.8
	pm.turbulence_noise_scale = 6.0
	pm.turbulence_influence_min = 0.03
	pm.turbulence_influence_max = 0.12
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	pm.color = col
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.1, 0.2, 0.45, 0.55, 0.65, 1.0])
	gr.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0), Color(1, 1, 1, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	p.process_material = pm
	var dot := GradientTexture2D.new()
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.width = 64
	dot.height = 64
	var dg := Gradient.new()
	dg.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	dg.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	dot.gradient = dg
	var q := QuadMesh.new()
	q.size = Vector2(size, size) * 2.0
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.vertex_color_use_as_albedo = true
	mt.albedo_texture = dot
	q.material = mt
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lv.add_child(p)
	return p


## Lights: the level gets a short list of glow points; the strongest few near where people will be become small omni lights (no shadows)
func lights(max_n: int, pois: Array[Vector2]) -> void:
	var scored: Array = []
	for g: Array in glows:
		var p: Vector3 = g[0]
		var best := 1e9
		for q: Vector2 in pois:
			best = minf(best, Vector2(p.x, p.z).distance_to(q))
		scored.append([float(g[2]) / (1.0 + best * 0.05), g])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var placed: Array[Vector3] = []
	for s: Array in scored:
		if placed.size() >= max_n:
			break
		var g: Array = s[1]
		var p: Vector3 = g[0]
		var close := false
		for q: Vector3 in placed:
			if q.distance_to(p) < 9.0:
				close = true
				break
		if close:
			continue
		placed.append(p)
		var l := OmniLight3D.new()
		l.position = p
		l.light_color = g[1]
		l.light_energy = 1.3
		l.omni_range = 7.0
		l.omni_attenuation = 1.6
		l.light_specular = 0.3
		l.distance_fade_enabled = true
		l.distance_fade_begin = 60.0
		l.distance_fade_length = 20.0
		lv.add_child(l)
