class_name PalaceDress
extends RefCounted
## THE PERVERT PALACE SITE, DRESSED (user, 2026-11-20: "the pervert palace kinda looks like generic AI slop, give it a quality pass to have proper lighting, wood, sand and everything
## else a typical construction site has"): what makes the lot read as a working site at night, built once into the level's site (levels/palace/palace_site.gd with `full`; the city's view
## of the site has none of it). The yard's heaps, stacks and plant, the scaffold's sole plates, netting and tarps, the floors' leads, hoses and clutter, the lamps and the light they throw:
## cold metal-halide floods on towers and clamped to the frame (two shadowed: floor 6's and the top's), warm tungsten at the huts, the bulkheads on the hoarding and the festoons, the drum fire.
## Nothing here is in the climb's way: solid props stand where nobody walks (the yard's corners, the strips round the frame, the ground floor), the slabs carry only what lies flat or hugs
## an east, south or north rail, and the top slab's north half and the walking head's path to the pod (palace_finale.gd) carry nothing at all. Repeated parts are MultiMeshes (Batch),
## the rest is merged per material (Merge): the whole yard is a few dozen draws.

const MODEL := "res://assets/third-party/polyhaven/%s/%s.gltf"
const FLAME := preload("res://levels/shaders/uf_flame.gdshader")
const GLARE := preload("res://levels/palace/palace_glare.gdshader")
const SHAFT := preload("res://levels/palace/palace_shaft.gdshader")
const NET := preload("res://levels/palace/palace_net.gdshader")
const Y0 := PalaceSite.Y0
const WARM := Color(1.0, 0.66, 0.36)       # tungsten: the huts, the bulkheads, the festoons
const COLD := Color(0.84, 0.92, 1.0)       # metal halide: the floods
const FIRE := Color(1.0, 0.46, 0.15)

var s: PalaceSite
var root: Node3D
var world: World
var rng := RandomNumberGenerator.new()
var m: PalaceKit.Merge                     # painted steel, plastic, rubber, rubble: the yard's merged meshes
var fine: PalaceKit.Merge                  # the small stuff (buckets, cones, lamp housings): gone past 70 m
var timber: PalaceKit.Batch                # sawn timber: pallets, lumber, sole plates, ladders
var timber_old: PalaceKit.Batch            # older, greyer, muddier: bearers, offcuts, the skip's junk
var flanges: PalaceKit.Batch               # cable drums' flanges (discs of boards)
var beams: PalaceKit.Batch                 # steel stock
var leads: PalaceKit.Rope                  # orange extension leads
var cables: PalaceKit.Rope                 # black power cables
var hoses: PalaceKit.Rope                  # yellow water hose
var piles := PackedVector4Array()          # the ground's sand and gravel spill (palace_ground.gdshader)
var glares: Array[Array] = []              # [position, colour, size, facing, directional 0..1]
var first_node := 0                        # the site root's children made here are [first_node, last_node) (what a dev A/B of the dressing hides)
var last_node := 0
var _parts := {}                           # model name -> [[Batch, part transform]]
var _tube_m := {}                          # sides -> unit CylinderMesh
var _shaft_mesh: CylinderMesh
var _net_st := SurfaceTool.new()
var _tarp_st := SurfaceTool.new()
var _fence_st := SurfaceTool.new()
var _fence_any := false


func build(site: PalaceSite) -> void:
	s = site
	root = site.root
	world = site.world
	rng.seed = 2011
	first_node = root.get_child_count()
	_materials()
	for st: SurfaceTool in [_net_st, _tarp_st]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_yard_gate()
	_yard_north()
	_yard_south()
	_yard_east()
	_ground_floor()
	_scaffold()
	_floors()
	_signs()
	_lights()
	_commit()
	last_node = root.get_child_count()
	var dm: ShaderMaterial = s.b.mats["deck"]
	var p := piles.duplicate()
	p.resize(8)
	dm.set_shader_parameter(&"piles", p)


# ---------------------------------------------------------------------------------------------- materials and parts

func _materials() -> void:
	m = PalaceKit.Merge.new()
	fine = PalaceKit.Merge.new()
	for mg: PalaceKit.Merge in [m, fine]:
		mg.mat("yellow", PalaceKit.ph("metal_plate_02", {"tile": 1.2, "tint": Color(1.0, 0.7, 0.1), "metal": 0.3, "rough": 0.95}))
		mg.mat("orange", PalaceKit.ph("metal_plate_02", {"tile": 1.0, "tint": Color(1.0, 0.36, 0.07), "metal": 0.25, "rough": 0.9}))
		mg.mat("green", PalaceKit.ph("metal_plate_02", {"tile": 1.0, "tint": Color(0.16, 0.36, 0.2), "metal": 0.3, "rough": 0.9}))
		mg.mat("crust", PalaceKit.ph("concrete_debris", {"tile": 1.4, "tint": Color(0.72, 0.7, 0.66)}))
		mg.mat("steel", PalaceKit.plain(Color(0.09, 0.09, 0.1), 0.5, 0.7))
		mg.mat("galv", s.b.mats["galv"])
		mg.mat("rubber", PalaceKit.plain(Color(0.025, 0.025, 0.028), 0.85))
		mg.mat("red", PalaceKit.plain(Color(0.62, 0.05, 0.035), 0.38))
		mg.mat("white", PalaceKit.plain(Color(0.8, 0.8, 0.76), 0.45))
		mg.mat("blue", PalaceKit.plain(Color(0.04, 0.17, 0.5), 0.4))
		mg.mat("cone", PalaceKit.plain(Color(1.0, 0.27, 0.02), 0.5))
		mg.mat("debris", PalaceKit.ph("concrete_debris", {"tile": 1.1, "tint": Color(0.62, 0.6, 0.58)}))
		mg.mat("plaster", PalaceKit.plain(Color(0.7, 0.69, 0.66), 0.95))
		mg.mat("sand", PalaceKit.ph("damp_sand", {"tile": 1.6, "tint": Color(0.95, 0.87, 0.74)}))
		mg.mat("gravel", PalaceKit.ph("gravel_floor_02", {"tile": 1.8, "tint": Color(0.5, 0.5, 0.53)}))
		mg.mat("frame", PalaceKit.plain(Color(0.06, 0.06, 0.07), 0.55, 0.5))
		mg.mat("lamp_warm", PalaceKit.glow(WARM, 6.0))
		mg.mat("lamp_cold", PalaceKit.glow(COLD, 9.0))
		mg.mat("ember", PalaceKit.glow(FIRE, 5.0))
		mg.mat("vacant", PalaceKit.glow(Color(0.2, 1.0, 0.3), 2.0))
	fine.shadows = false
	timber = PalaceKit.Batch.new(PalaceKit.box_mesh(), s.timber_mat(Color(0.82, 0.68, 0.5), 0.0, 0.7))
	timber_old = PalaceKit.Batch.new(PalaceKit.box_mesh(), s.timber_mat(Color(0.6, 0.52, 0.44), 0.0, 1.0, 0.45))
	flanges = PalaceKit.Batch.new(PalaceKit.tube_mesh(18), s.timber_mat(Color(0.78, 0.6, 0.42), 0.0, 0.8))
	beams = PalaceKit.Batch.new(PalaceKit.ibeam_mesh(), s.steel_mat())
	leads = PalaceKit.Rope.new()
	cables = PalaceKit.Rope.new()
	hoses = PalaceKit.Rope.new()
	_shaft_mesh = CylinderMesh.new()
	_shaft_mesh.top_radius = 0.04
	_shaft_mesh.bottom_radius = 1.0
	_shaft_mesh.height = 1.0
	_shaft_mesh.radial_segments = 20
	_shaft_mesh.rings = 1
	_shaft_mesh.cap_top = false
	_shaft_mesh.cap_bottom = false


func _tube(sides: int = 10) -> CylinderMesh:
	if not _tube_m.has(sides):
		_tube_m[sides] = PalaceKit.tube_mesh(sides)
	return _tube_m[sides]


## A part turned by `rot`, sized (along its own axes) and placed
static func xf(rot: Basis, size: Vector3, at: Vector3) -> Transform3D:
	return Transform3D(rot * Basis.from_scale(size), at)


static func yaw_b(yaw: float) -> Basis:
	return Basis(Vector3.UP, yaw)


## A frame round an opening on a wall facing n: four strips (the glass or the door stays visible inside)
func _rim(c: Vector3, size: Vector2, n: Vector3, w: float = 0.06) -> void:
	var r := Basis(Vector3.UP, atan2(n.x, n.z))
	for q: Array in [[Vector3(0, size.y * 0.5, 0), Vector3(size.x, w, 0.05)], [Vector3(0, -size.y * 0.5, 0), Vector3(size.x, w, 0.05)],
			[Vector3(size.x * 0.5, 0, 0), Vector3(w, size.y, 0.05)], [Vector3(-size.x * 0.5, 0, 0), Vector3(w, size.y, 0.05)]]:
		_box(m, "frame", c + r * (q[0] as Vector3), q[1], r)


## A box into a Merge: centre, size, turned
func _box(mg: PalaceKit.Merge, key: String, c: Vector3, size: Vector3, rot: Basis = Basis()) -> void:
	mg.add(key, PalaceKit.box_mesh(), xf(rot, size, c))


## A cylinder into a Merge from a to b
func _cyl(mg: PalaceKit.Merge, key: String, a: Vector3, b: Vector3, r: float, sides: int = 10) -> void:
	mg.add(key, _tube(sides), PalaceKit.span(a, b, r, r))


## A tapered cylinder (radius r0 at a, r1 at b) into a Merge
func _taper(mg: PalaceKit.Merge, key: String, a: Vector3, b: Vector3, r0: float, r1: float, sides: int = 12) -> void:
	var cm := CylinderMesh.new()
	cm.bottom_radius = 1.0
	cm.top_radius = r1 / r0
	cm.height = 1.0
	cm.radial_segments = sides
	cm.rings = 1
	mg.add(key, cm, PalaceKit.span(a, b, r0, r0))


## A box whose top and bottom differ (a skip's body, a barrier): half sizes at its base and its top, standing on its base at the origin. Flat faces, UVs in metres.
static func frustum(bot: Vector2, top: Vector2, h: float) -> ArrayMesh:
	var p := [Vector3(-bot.x, 0, -bot.y), Vector3(bot.x, 0, -bot.y), Vector3(bot.x, 0, bot.y), Vector3(-bot.x, 0, bot.y),
		Vector3(-top.x, h, -top.y), Vector3(top.x, h, -top.y), Vector3(top.x, h, top.y), Vector3(-top.x, h, top.y)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f: Array in [[4, 5, 6, 7], [0, 3, 2, 1], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		var a: Vector3 = p[f[0]]
		var b: Vector3 = p[f[1]]
		var c: Vector3 = p[f[2]]
		var d: Vector3 = p[f[3]]
		var n := (c - a).cross(b - a).normalized()
		for q: Vector3 in [a, b, c, a, c, d]:
			st.set_normal(n)
			st.set_uv(Vector2(q.x + q.z, q.y))
			st.add_vertex(q)
	st.index()      # (indexed, as the primitive meshes are: a Merge drops the triangles of an unindexed mesh appended after an indexed one)
	st.generate_tangents()
	return st.commit()


## Copies of a downloaded model (one MultiMesh per mesh part, committed with the rest); only the parts whose name has `part` in it, moved so that group stands on the origin. They cast
## no shadow unless asked (they are dense scans: in the moon's and the floods' shadow passes they cost a millisecond and showed nothing).
func _copy(nm: String, at: Transform3D, part: String = "", shadows: bool = false) -> void:
	var key := nm + "|" + part
	if not _parts.has(key):
		var arr: Array = []
		var box := AABB()
		var first := true
		for p: Dictionary in PalaceKit.model_parts(MODEL % [nm, nm]):
			if part != "" and not String(p["name"]).contains(part):
				continue
			var pm: Mesh = p["mesh"]
			var px: Transform3D = p["xf"]
			box = px * pm.get_aabb() if first else box.merge(px * pm.get_aabb())
			first = false
			arr.append([PalaceKit.Batch.new(pm, null, shadows), px])
		var off := Transform3D.IDENTITY
		if part != "":
			off = Transform3D(Basis(), -Vector3(box.get_center().x, box.position.y, box.get_center().z))
		for q: Array in arr:
			q[1] = off * (q[1] as Transform3D)
		_parts[key] = arr
	for q: Array in _parts[key]:
		(q[0] as PalaceKit.Batch).add(at * (q[1] as Transform3D))


func _solid(c: Vector3, hx: float, hz: float, h: float, tag: String, yaw: float = 0.0, cam: bool = false) -> void:
	world.add({"kind": "box", "cx": c.x, "cz": c.z, "hx": hx, "hz": hz, "yaw": yaw, "bottom": c.y, "top": c.y + h, "tag": tag, "no_cam": not cam})


# ---------------------------------------------------------------------------------------------- pieces

## A euro pallet (1.2 x 0.8) standing at `base`, its long side along its own x; returns its deck's height
func pallet(base: Vector3, yaw: float, old: bool = false) -> float:
	var bt := timber_old if old else timber
	var r := yaw_b(yaw)
	for z: float in [-0.34, 0.0, 0.34]:
		bt.add(xf(r, Vector3(1.2, 0.022, 0.1), base + r * Vector3(0, 0.011, z)))            # the bottom boards
		bt.add(xf(r, Vector3(1.2, 0.022, 0.1), base + r * Vector3(0, 0.111, z)))            # the stringer boards
		for x: float in [-0.53, 0.0, 0.53]:
			bt.add(xf(r, Vector3(0.14, 0.078, 0.1), base + r * Vector3(x, 0.061, z)))       # the blocks
	for i in 7:
		var x := -0.55 + i * (1.1 / 6.0)
		bt.add(xf(r, Vector3(0.1, 0.022, 0.8), base + r * Vector3(x, 0.133, 0)))             # the deck
	return base.y + 0.144


## Cement bags on a pallet, layers of them, interlocked (the Poly Haven bag); a tarp over the top when `tarp`
func bags(base: Vector3, yaw: float, layers: int, tarp: bool = false) -> void:
	var y := pallet(base, yaw)
	var r := yaw_b(yaw)
	for l in layers:
		var spots: Array[Vector3] = []      # (x, z, bag yaw)
		if l % 2 == 0:
			spots = [Vector3(-0.31, -0.2, PI / 2.0), Vector3(0.31, -0.2, PI / 2.0), Vector3(-0.31, 0.2, PI / 2.0), Vector3(0.31, 0.2, PI / 2.0)]
		else:
			spots = [Vector3(-0.41, 0.0, 0.0), Vector3(0.0, 0.0, 0.0), Vector3(0.41, 0.0, 0.0)]
		for q: Vector3 in spots:
			if l == layers - 1 and rng.randf() < 0.3:      # (a few gone off the top layer)
				continue
			var p := base + r * Vector3(q.x + rng.randf_range(-0.02, 0.02), 0.0, q.y + rng.randf_range(-0.02, 0.02))
			p.y = y + l * 0.16
			_copy("cement_bag", Transform3D(yaw_b(yaw + q.z + rng.randf_range(-0.06, 0.06)) * Basis.from_scale(Vector3(0.9, 0.95, 0.9)), p))
	if tarp:
		drape(base + Vector3(0, 0, 0), Vector2(0.7, 0.5), y + layers * 0.16 + 0.02, yaw, 0.3)


## Sawn lengths stacked on bearers with sticks between the layers: base centre, yaw (the lengths run along its own z), how long, how many across and up, each piece's section
func lumber(base: Vector3, yaw: float, length: float, across: int, layers: int, sec: Vector2 = Vector2(0.1, 0.05), solid: bool = true) -> float:
	var r := yaw_b(yaw)
	var w := across * (sec.x + 0.012)
	for z: float in [-length * 0.4, 0.0, length * 0.4]:
		timber_old.add(xf(r, Vector3(w + 0.2, 0.1, 0.1), base + r * Vector3(0, 0.05, z)))
	var y := base.y + 0.1
	for l in layers:
		if l > 0 and l % 3 == 0:      # sticks between every few layers
			for z: float in [-length * 0.4, 0.0, length * 0.4]:
				timber_old.add(xf(r, Vector3(w, 0.025, 0.04), base + r * Vector3(0, y - base.y + 0.0125, z)))
			y += 0.025
		for i in across:
			if l == layers - 1 and rng.randf() < 0.35:
				continue
			var x := -w * 0.5 + (i + 0.5) * (sec.x + 0.012)
			var dl := rng.randf_range(-0.12, 0.12)
			timber.add(xf(r * Basis(Vector3.UP, rng.randf_range(-0.01, 0.01)), Vector3(sec.x, sec.y, length + dl), base + r * Vector3(x, y - base.y + sec.y * 0.5, dl * 0.5)))
		y += sec.y
	if solid:
		_solid(Vector3(base.x, base.y, base.z), (w + 0.2) * 0.5, length * 0.5, y - base.y, "timber", yaw)
	return y


## A timber ladder leaning from foot a to top b
func ladder(a: Vector3, b: Vector3, w: float = 0.45) -> void:
	var d := (b - a)
	var side := d.cross(Vector3.UP).normalized() * w * 0.5
	for sd: Vector3 in [side, -side]:
		timber.add(PalaceKit.span(a + sd, b + sd, 0.07, 0.035))
	var n := int(d.length() / 0.28)
	for i in range(1, n):
		var p := a.lerp(b, float(i) / n)
		timber.add(PalaceKit.span(p - side, p + side, 0.03, 0.045))


## A heap (sand, gravel, rubble): drawn, walkable, and its spill on the ground round it (kind 0 sand, 1 gravel; -1 none)
func heap(mg: PalaceKit.Merge, key: String, at: Vector3, r: float, h: float, stretch: Vector2, kind: int, solid: bool = true) -> void:
	var q := PalaceKit.mound(at, r, h, rng.randi(), stretch)
	mg.add(key, q[0], Transform3D(Basis(), at))
	if solid:
		world.add_mesh(q[1], key, true)
	if kind >= 0:
		piles.append(Vector4(at.x, at.z, r * maxf(stretch.x, stretch.y), float(kind)))


## A builder's bucket at p: black rubber, a skin of grey slurry inside, a handle
func bucket(p: Vector3, tipped: bool = false) -> void:
	if tipped:
		var r := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI / 2.0)
		_taper(fine, "rubber", p + r * Vector3(0, -0.15, 0) + Vector3(0, 0.15, 0), p + r * Vector3(0, 0.15, 0) + Vector3(0, 0.15, 0), 0.13, 0.155, 12)
		return
	_taper(fine, "rubber", p, p + Vector3(0, 0.3, 0), 0.13, 0.155, 12)
	_cyl(fine, "crust", p + Vector3(0, 0.2, 0), p + Vector3(0, 0.22, 0), 0.145, 12)
	var a := rng.randf() * TAU
	var hs := Vector3(cos(a), 0, sin(a)) * 0.15
	_cyl(fine, "steel", p + hs + Vector3(0, 0.29, 0), p + Vector3(0, 0.42, 0), 0.005, 4)
	_cyl(fine, "steel", p - hs + Vector3(0, 0.29, 0), p + Vector3(0, 0.42, 0), 0.005, 4)


## A traffic cone at p
func cone(p: Vector3) -> void:
	_box(fine, "rubber", p + Vector3(0, 0.018, 0), Vector3(0.36, 0.035, 0.36), yaw_b(rng.randf() * 1.5))
	_taper(fine, "cone", p + Vector3(0, 0.035, 0), p + Vector3(0, 0.72, 0), 0.15, 0.024, 12)
	_taper(fine, "white", p + Vector3(0, 0.34, 0), p + Vector3(0, 0.47, 0), 0.096, 0.074, 12)


## A water-filled barrier from a to b (about 1.2 m), red or white
func barrier(a: Vector3, b: Vector3, red: bool) -> void:
	var d := b - a
	var r := Basis(Vector3.UP, atan2(d.x, d.z) + PI / 2.0)
	var mid := (a + b) * 0.5
	m.add("red" if red else "white", frustum(Vector2(d.length() * 0.5, 0.22), Vector2(d.length() * 0.5 - 0.03, 0.11), 0.8), Transform3D(r, mid))
	_cyl(m, "white" if red else "red", mid + Vector3(0, 0.8, 0), mid + Vector3(0, 0.84, 0), 0.07, 8)


## A row of barriers along a line, alternating
func barriers(a: Vector3, b: Vector3) -> void:
	var n := maxi(1, int(round(a.distance_to(b) / 1.22)))
	for i in n:
		barrier(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), i % 2 == 0)
	var mid := (a + b) * 0.5
	var d := b - a
	_solid(mid, absf(d.x) * 0.5 + 0.22, absf(d.z) * 0.5 + 0.22, 0.85, "barrier")


## Fence panels (welded mesh in a tube frame on rubber feet) along a line
func fence(a: Vector3, b: Vector3) -> void:
	var n := maxi(1, int(round(a.distance_to(b) / 3.45)))
	var nm := (b - a).cross(Vector3.UP).normalized()
	for i in n:
		var p0 := a.lerp(b, float(i) / n)
		var p1 := a.lerp(b, float(i + 1) / n)
		var lean := nm * rng.randf_range(-0.04, 0.04)
		for y: float in [0.12, 2.0]:
			_cyl(m, "galv", p0 + Vector3(0, y, 0) + lean * y, p1 + Vector3(0, y, 0) + lean * y, 0.02, 6)
		for p: Vector3 in [p0, p1]:
			_cyl(m, "galv", p + Vector3(0, 0.1, 0), p + Vector3(0, 2.02, 0) + lean * 2.0, 0.021, 6)
		_net_quad(p0 + Vector3(0, 0.12, 0), p1 + Vector3(0, 0.12, 0), p1 + Vector3(0, 2.0, 0) + lean * 2.0, p0 + Vector3(0, 2.0, 0) + lean * 2.0)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		_box(m, "rubber", p + Vector3(0, 0.07, 0), Vector3(0.62, 0.14, 0.2), Basis.looking_at(nm, Vector3.UP))
	var mid := (a + b) * 0.5
	var d := b - a
	_solid(mid, maxf(absf(d.x) * 0.5, 0.06), maxf(absf(d.z) * 0.5, 0.06), 2.0, "fence")


func _net_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	if not _fence_any:
		_fence_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_fence_any = true
	var w := a.distance_to(b)
	var h := a.distance_to(d)
	var n := (b - a).cross(d - a).normalized()
	for q: Array in [[a, Vector2(0, 0)], [b, Vector2(w, 0)], [c, Vector2(w, h)], [a, Vector2(0, 0)], [c, Vector2(w, h)], [d, Vector2(0, h)]]:
		_fence_st.set_normal(n)
		_fence_st.set_uv(q[1])
		_fence_st.add_vertex(q[0])


## A sheet hung on a face: from corner `a` along `along` for L metres and up for H, ties every 2.4 m, sagging and creased; into a SurfaceTool (netting or tarp). `out`: which way it bellies.
func sheet(st: SurfaceTool, a: Vector3, along: Vector3, L: float, H: float, out: Vector3, crease: float, cell: float = 0.5, curl: float = 0.0) -> void:
	var fn := FastNoiseLite.new()
	fn.seed = rng.randi()
	fn.frequency = 0.6
	var nx := maxi(2, int(L / cell))
	var ny := maxi(2, int(H / cell))
	var pts: Array[PackedVector3Array] = []
	for j in ny + 1:
		var row := PackedVector3Array()
		for i in nx + 1:
			var u := L * i / nx
			var v := H * j / ny
			var tie := sin(PI * fposmod(u / 2.4, 1.0))
			var bell := crease * (fn.get_noise_2d(u, v) + 0.4 * tie) + curl * pow(1.0 - float(j) / ny, 3.0)
			row.append(a + along * u + Vector3(0, v - 0.08 * tie * float(j) / ny, 0) + out * bell)
		pts.append(row)
	for j in ny:
		for i in nx:
			var q := [pts[j][i], pts[j][i + 1], pts[j + 1][i + 1], pts[j + 1][i]]
			var uv := [Vector2(L * i / nx, H * j / ny), Vector2(L * (i + 1) / nx, H * j / ny), Vector2(L * (i + 1) / nx, H * (j + 1) / ny), Vector2(L * i / nx, H * (j + 1) / ny)]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(uv[k])
				st.add_vertex(q[k])


## A tarp thrown over something: a sheet over a footprint (half size hs, turned by yaw) at height top, falling down its sides by `fall`
func drape(c: Vector3, hs: Vector2, top: float, yaw: float, fall: float) -> void:
	var fn := FastNoiseLite.new()
	fn.seed = rng.randi()
	fn.frequency = 1.4
	var oh := fall * 0.7
	var nx := maxi(4, int((hs.x + oh) * 2.0 / 0.12))
	var nz := maxi(4, int((hs.y + oh) * 2.0 / 0.12))
	var r := yaw_b(yaw)
	var pts: Array[PackedVector3Array] = []
	for j in nz + 1:
		var row := PackedVector3Array()
		for i in nx + 1:
			var lx := lerpf(-hs.x - oh, hs.x + oh, float(i) / nx)
			var lz := lerpf(-hs.y - oh, hs.y + oh, float(j) / nz)
			var ox := maxf(absf(lx) - hs.x, 0.0)
			var oz := maxf(absf(lz) - hs.y, 0.0)
			var o := maxf(ox, oz)
			var y := top - o * fall / oh + 0.06 * fn.get_noise_2d(lx * 3.0, lz * 3.0)
			var px := signf(lx) * (minf(absf(lx), hs.x) + ox * 0.08)
			var pz := signf(lz) * (minf(absf(lz), hs.y) + oz * 0.08)
			row.append(c + r * Vector3(px, 0, pz) + Vector3(0, y - c.y, 0))
		pts.append(row)
	for j in nz:
		for i in nx:
			var q := [pts[j][i], pts[j][i + 1], pts[j + 1][i + 1], pts[j + 1][i]]
			for k: int in [0, 1, 2, 0, 2, 3]:
				_tarp_st.set_uv(Vector2(q[k].x, q[k].z))
				_tarp_st.add_vertex(q[k])


## A lead or cable lying on a floor along points (x, z) at height y, with a little wander
func lay(rope: PalaceKit.Rope, y: float, pts: Array, r: float) -> void:
	var out := PackedVector3Array()
	for i in pts.size():
		var a: Vector2 = pts[i]
		out.append(Vector3(a.x, y + r + 0.004, a.y))
		if i < pts.size() - 1:
			var b: Vector2 = pts[i + 1]
			var mid := (a + b) * 0.5
			var nrm := (b - a).orthogonal().normalized()
			out.append(Vector3(mid.x, y + r + 0.004, mid.y) + Vector3(nrm.x, 0, nrm.y) * rng.randf_range(-0.25, 0.25))
	rope.add(out, r, 5, 4.0)


## A coil of lead or hose lying on a floor
func coil(rope: PalaceKit.Rope, c: Vector3, r: float, turns: int, th: float) -> void:
	var pts := PackedVector3Array()
	for i in turns * 12 + 1:
		var a := TAU * i / 12.0
		var rr := r * (1.0 + 0.04 * sin(a * 2.7)) - (i / 12) * th * 0.6
		pts.append(c + Vector3(cos(a) * rr, th + (i / 12) * th * 0.8, sin(a) * rr))
	rope.add(pts, th, 5, 6.0)


# ---------------------------------------------------------------------------------------------- the yard by the gate

## The gate yard: the crew's drum fire, the gate hut's door, lamp and air horn, the sign at the gate, ply against the hoarding, the skip and its junk, the gravel heap
func _yard_gate() -> void:
	_fire(Vector3(137.5, Y0, 196.0))
	_copy("plastic_crate_01", Transform3D(yaw_b(0.4) * Basis(Vector3.RIGHT, PI), Vector3(136.3, Y0 + 0.264, 196.9)))      # upturned crates to sit on
	_copy("plastic_crate_01", Transform3D(yaw_b(2.1) * Basis(Vector3.RIGHT, PI), Vector3(138.6, Y0 + 0.264, 194.9)))
	for i in 3:      # pallet slats waiting to go in the fire
		var a := 0.6 + i * 0.35
		timber_old.add(xf(yaw_b(a) * Basis(Vector3.RIGHT, -1.1), Vector3(0.1, 0.02, 1.0), Vector3(137.5, Y0, 196.0) + Vector3(cos(a), 0, -sin(a)) * 0.45 + Vector3(0, 0.42, 0)))
	_copy("metal_jerrycan", Transform3D(yaw_b(1.2), Vector3(138.7, Y0, 197.2)))
	# the gate hut (x 133-136, z 204.6-207): its door and step on the south side, a frame round its window, the lamp over the door, the air horn on its north wall
	_box(m, "frame", Vector3(135.05, Y0 + 1.03, 204.585), Vector3(0.96, 2.06, 0.04))
	_box(m, "steel", Vector3(135.05, Y0 + 1.0, 204.56), Vector3(0.82, 1.94, 0.03))
	_box(m, "galv", Vector3(135.32, Y0 + 1.0, 204.53), Vector3(0.12, 0.03, 0.03))
	timber_old.add(xf(Basis(), Vector3(1.1, 0.14, 0.6), Vector3(135.05, Y0 + 0.07, 204.25)))      # a pallet's worth of step
	_rim(Vector3(136.04, Y0 + 1.6, 205.8), Vector2(1.34, 0.94), Vector3(1, 0, 0))
	_copy("security_light", Transform3D(yaw_b(PI), Vector3(135.05, Y0 + 2.35, 204.57)))
	glares.append([Vector3(135.05, Y0 + 2.1, 204.4), WARM, 0.5, Vector3(0, -0.6, -1), 0.6])
	_box(m, "red", Vector3(134.5, Y0 + 2.75, 207.1), Vector3(0.28, 0.22, 0.2))      # the air horn's compressor
	_taper(m, "red", Vector3(134.5, Y0 + 2.86, 207.12), Vector3(134.5, Y0 + 3.3, 207.32), 0.04, 0.13, 10)
	cables.add(PackedVector3Array([Vector3(134.35, Y0 + 2.7, 207.06), Vector3(134.0, Y0 + 2.3, 207.04), Vector3(133.9, Y0 + 0.4, 207.04), Vector3(133.95, Y0 + 0.02, 207.3)]), 0.012)
	# ply and OSB sheets leaning on the hoarding south of the gate, offcuts at their feet
	for i in 5:
		s.b.turned("ply" if i % 2 == 0 else "osb", 132.35 + i * 0.03, 187.6 + i * 0.02, 0.012, 0.61, Y0, Y0 + 2.4, 0.0, Vector2(-0.38 + i * 0.02, 0.0))
	for i in 4:
		timber_old.add(xf(yaw_b(rng.randf_range(-0.4, 0.4)), Vector3(0.1, 0.05, rng.randf_range(0.4, 1.1)), Vector3(133.0 + rng.randf() * 0.5, Y0 + 0.025 + i * 0.05, 189.6 + rng.randf() * 0.6)))
	# the skip (x 134-139.6, z 178.6-181.4): tapered body, ribs, rim, lugs, heaped with the site's junk
	_skip(Vector3(136.8, Y0, 180.0))
	# the gravel heap by the gate hut
	heap(m, "gravel", Vector3(134.2, Y0, 211.8), 1.25, 0.72, Vector2(1.0, 0.9), 1)


func _skip(c: Vector3) -> void:
	m.add("yellow", frustum(Vector2(2.3, 1.05), Vector2(2.8, 1.4), 1.5), Transform3D(Basis(), c))
	for sx: float in [-1.0, 1.0]:
		_box(m, "yellow", c + Vector3(0, 1.48, sx * 1.41), Vector3(5.7, 0.08, 0.1))      # the rim
		_box(m, "yellow", c + Vector3(sx * 2.81, 1.48, 0), Vector3(0.1, 0.08, 2.9))
		for i in 5:      # the ribs down the long sides
			var x := -2.0 + i * 1.0
			var b := Basis(Vector3.RIGHT, -sx * 0.23)
			_box(m, "yellow", c + Vector3(x, 0.75, sx * 1.27), Vector3(0.08, 1.52, 0.1), b)
		for z: float in [-0.7, 0.7]:      # the lifting lugs on the ends
			_cyl(m, "steel", c + Vector3(sx * 2.62, 1.1, z), c + Vector3(sx * 2.95, 1.1, z), 0.07, 8)
	# what is in it: a heap of rubble over the rim, boards and plasterboard sticking out of it, bags, a tyre
	heap(m, "debris", c + Vector3(0, 1.32, 0), 2.6, 0.75, Vector2(1.0, 0.48), -1, false)
	for i in 7:
		var a := rng.randf_range(-0.6, 0.6)
		var p := c + Vector3(rng.randf_range(-2.0, 2.0), 1.6 + rng.randf() * 0.3, rng.randf_range(-0.7, 0.7))
		timber_old.add(xf(yaw_b(rng.randf() * TAU) * Basis(Vector3.RIGHT, a), Vector3(0.12, 0.03, rng.randf_range(0.8, 2.2)), p))
	for i in 3:
		var p := c + Vector3(rng.randf_range(-1.8, 1.8), 1.75, rng.randf_range(-0.5, 0.5))
		_box(m, "plaster", p, Vector3(1.2, 0.015, 0.8), yaw_b(rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.5)))
	_copy("trashbag", Transform3D(yaw_b(0.6), c + Vector3(-1.6, 1.55, 0.3)))
	_copy("trashbag", Transform3D(yaw_b(2.0) * Basis.from_scale(Vector3(0.9, 0.85, 0.9)), c + Vector3(1.1, 1.62, -0.45)))
	_copy("trashbag", Transform3D(yaw_b(4.1), c + Vector3(3.2, 0.0, 0.9)))      # one that missed
	_copy("old_tyre", Transform3D(yaw_b(0.3) * Basis(Vector3.RIGHT, 1.2), c + Vector3(0.4, 1.95, 0.2)))


## The crew's drum fire: a barrel with a fire in it, its embers, its flickering light (an AnimationPlayer, so the level's tick does nothing for it)
func _fire(p: Vector3) -> void:
	_copy("Barrel_01", Transform3D(yaw_b(0.7) * Basis.from_scale(Vector3(1.1, 1.0, 1.1)), p), "", true)
	_cyl(m, "ember", p + Vector3(0, 0.8, 0), p + Vector3(0, 0.84, 0), 0.27, 12)
	var card := QuadMesh.new()
	card.size = Vector2(0.75, 1.2)
	card.center_offset = Vector3(0.0, 0.6, 0.0)
	var fm := ShaderMaterial.new()
	fm.shader = FLAME
	fm.set_shader_parameter(&"noise_tex", PalaceKit.noise_tex(5, 0.02, 128))
	fm.set_shader_parameter(&"seed", 0.31)
	var flame := MeshInstance3D.new()
	flame.name = "DrumFlame"
	flame.mesh = card
	flame.material_override = fm
	flame.extra_cull_margin = 1.5
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.position = p + Vector3(0, 0.8, 0)
	root.add_child(flame)
	var host := Node3D.new()
	host.name = "DrumFire"
	root.add_child(host)
	var l := _omni(p + Vector3(0, 1.5, 0), FIRE, 2.6, 10.0, host)
	l.name = "Light"
	_flicker(host, l, 2.6)


func _flicker(host: Node3D, l: Light3D, base: float) -> void:
	var an := Animation.new()
	an.length = 3.3
	an.loop_mode = Animation.LOOP_LINEAR
	var tr := an.add_track(Animation.TYPE_VALUE)
	an.track_set_path(tr, NodePath(String(l.name) + ":light_energy"))
	var t := 0.0
	var first := base * 0.95
	an.track_insert_key(tr, 0.0, first)
	while t < an.length - 0.2:
		t += rng.randf_range(0.06, 0.15)
		an.track_insert_key(tr, t, base * rng.randf_range(0.7, 1.1))
	an.track_insert_key(tr, an.length, first)
	var lib := AnimationLibrary.new()
	lib.add_animation(&"flicker", an)
	var ap := AnimationPlayer.new()
	ap.add_animation_library(&"", lib)
	ap.autoplay = &"flicker"
	host.add_child(ap)


# ---------------------------------------------------------------------------------------------- the yard's north end

## By the office: the sand heap, the mixer, a barrow, cement on a pallet, lumber along the hoarding, two more toilets, the generator; the office's doors, frames and lamps
func _yard_north() -> void:
	heap(m, "sand", Vector3(136.4, Y0, 216.0), 2.0, 1.15, Vector2(1.15, 0.9), 0)
	_copy("rusted_spade_01", Transform3D(yaw_b(0.5) * Basis(Vector3.RIGHT, 0.45), Vector3(137.3, Y0 + 1.0, 215.4)))
	_mixer(Vector3(140.6, Y0, 216.6), 2.6)
	_solid(Vector3(140.6, Y0, 216.6), 1.0, 0.75, 1.7, "mixer", 2.6, true)
	_barrow(Vector3(141.9, Y0, 213.9), 2.2, true)
	bags(Vector3(143.35, Y0, 216.2), PI / 2.0, 6, true)
	_solid(Vector3(143.35, Y0, 216.2), 0.45, 0.65, 1.15, "bag")
	lumber(Vector3(132.75, Y0, 216.2), 0.0, 4.2, 8, 7)
	drape(Vector3(132.75, Y0, 216.8), Vector2(0.5, 1.6), Y0 + 0.62, 0.0, 0.5)
	# the toilets: the one there (x 133.4-134.8) and two more beside it, doors to the yard
	for x: float in [134.1, 135.75, 137.4]:
		_loo(Vector3(x, Y0, 223.7), PI)
	_solid(Vector3(136.6, Y0, 223.7), 1.5, 0.7, 2.3, "toilet", 0.0, true)
	_copy("portable_generator", Transform3D(yaw_b(-0.3), Vector3(140.9, Y0, 224.4)))
	_solid(Vector3(140.9, Y0, 224.4), 0.45, 0.35, 0.6, "plant")
	# the office (x 133-142.6, z 219-222.4, two cabins): window frames, the door's frame, step and lamp, a lamp over the yard on the upper cabin, the cabins' joint
	for y: float in [Y0 + 1.1, Y0 + 3.85]:
		for x: float in [134.2, 137.4, 140.6]:
			_rim(Vector3(x + 0.8, y + 0.45, 218.94), Vector2(1.72, 1.02), Vector3(0, 0, -1))
			_box(m, "frame", Vector3(x + 0.8, y + 0.45, 218.93), Vector3(0.05, 0.92, 0.05))
	_rim(Vector3(142.0, Y0 + 1.06, 218.94), Vector2(0.92, 2.16), Vector3(0, 0, -1))
	_box(m, "steel", Vector3(142.0, Y0 + 1.03, 218.92), Vector3(0.78, 2.04, 0.03))
	_box(m, "galv", Vector3(141.72, Y0 + 1.0, 218.89), Vector3(0.12, 0.03, 0.03))
	_box(m, "galv", Vector3(142.0, Y0 + 0.09, 218.6), Vector3(1.0, 0.18, 0.7))
	_box(m, "frame", Vector3(137.8, Y0 + 2.725, 218.97), Vector3(9.7, 0.08, 0.08))
	_copy("security_light", Transform3D(yaw_b(PI), Vector3(142.0, Y0 + 2.45, 218.97)))
	_copy("security_light", Transform3D(yaw_b(PI), Vector3(137.8, Y0 + 5.25, 218.97)))
	glares.append([Vector3(142.0, Y0 + 2.2, 218.8), WARM, 0.5, Vector3(0, -0.6, -1), 0.6])
	glares.append([Vector3(137.8, Y0 + 5.0, 218.8), WARM, 0.55, Vector3(0, -0.6, -1), 0.6])
	_box(m, "white", Vector3(136.0, Y0 + 3.2, 222.6), Vector3(0.8, 0.5, 0.35))      # an air conditioner on the back
	# power from the generator: along the hoarding to the scaffold's foot, and up the standard to the festoons
	lay(cables, Y0, [Vector2(140.9, 224.0), Vector2(142.8, 224.6), Vector2(143.9, 222.0), Vector2(144.25, 218.6)], 0.014)
	cables.add(PackedVector3Array([Vector3(144.25, Y0 + 0.03, 218.6), Vector3(144.33, Y0 + 0.3, 218.1), Vector3(144.33, PalaceSite.ly(1) + 1.6, 218.0), Vector3(144.33, PalaceSite.ly(3) + 1.6, 218.0)]), 0.012)
	# stacks along the north hoarding
	lumber(Vector3(174.6, Y0, 223.2), PI / 2.0, 5.0, 10, 9)
	drape(Vector3(173.6, Y0, 223.2), Vector2(1.6, 0.65), Y0 + 0.62, PI / 2.0, 0.5)
	_ply_stack(Vector3(146.4, Y0, 223.1), 0.0)
	ladder(Vector3(150.6, Y0 + 0.04, 224.9), Vector3(156.2, Y0 + 0.04, 224.9))
	cone(Vector3(149.5, Y0, 222.0))


## A stack of ply sheets on bearers
func _ply_stack(c: Vector3, yaw: float) -> void:
	for z: float in [-0.5, 0.0, 0.5]:
		timber_old.add(xf(yaw_b(yaw), Vector3(2.4, 0.1, 0.1), c + yaw_b(yaw) * Vector3(0, 0.05, z)))
	var y := c.y + 0.1
	for i in 3:
		var h := 0.18 + rng.randf() * 0.08
		s.b.box("ply", c.x - 1.22, c.x + 1.22, y, y + h, c.z - 0.61, c.z + 0.61, false)
		y += h
	_solid(c, 1.22, 0.61, y - c.y, "timber")


## A site concrete mixer: the drum tilted up on its yoke, the chassis on two wheels, the towbar and jockey foot, the engine box; orange under a crust of old concrete
func _mixer(c: Vector3, yaw: float) -> void:
	var r := yaw_b(yaw)
	for z: float in [-0.32, 0.32]:
		_box(m, "orange", c + r * Vector3(0.0, 0.48, z), Vector3(1.3, 0.09, 0.07), r)
		_cyl(m, "rubber", c + r * Vector3(0.28, 0.27, z * 1.5), c + r * Vector3(0.28, 0.27, z * 1.5 + signf(z) * 0.13), 0.27, 14)
		_cyl(m, "steel", c + r * Vector3(0.28, 0.27, z * 1.5 + signf(z) * 0.06), c + r * Vector3(0.28, 0.27, z * 1.5 + signf(z) * 0.14), 0.12, 10)
	_cyl(m, "steel", c + r * Vector3(0.28, 0.27, -0.6), c + r * Vector3(0.28, 0.27, 0.6), 0.025, 6)
	_cyl(m, "orange", c + r * Vector3(-0.6, 0.48, 0.0), c + r * Vector3(-1.25, 0.38, 0.0), 0.035, 6)      # the towbar
	_cyl(m, "steel", c + r * Vector3(-1.1, 0.4, 0.0), c + r * Vector3(-1.1, 0.0, 0.0), 0.025, 6)
	_box(m, "orange", c + r * Vector3(0.45, 0.85, 0.0), Vector3(0.12, 0.75, 0.12), r)      # the yoke
	_box(m, "yellow", c + r * Vector3(0.62, 0.78, 0.0), Vector3(0.36, 0.4, 0.5), r)      # the engine box
	_cyl(m, "steel", c + r * Vector3(0.75, 1.0, 0.18), c + r * Vector3(0.75, 1.12, 0.18), 0.03, 6)
	var tilt := r * Basis(Vector3.BACK, 0.62)      # the drum's axis up toward its mouth (-x, up)
	var d0 := c + r * Vector3(0.2, 1.05, 0.0)
	var ax := tilt * Vector3(-1, 0, 0)
	_taper(m, "orange", d0 - ax * 0.32, d0, 0.3, 0.46, 14)
	_taper(m, "orange", d0, d0 + ax * 0.5, 0.46, 0.27, 14)
	_taper(m, "crust", d0 + ax * 0.44, d0 + ax * 0.58, 0.31, 0.26, 14)
	_taper(m, "crust", d0 - ax * 0.05, d0 + ax * 0.08, 0.47, 0.45, 14)
	_cyl(m, "steel", d0 - ax * 0.32, d0 - ax * 0.45, 0.08, 8)


## A wheelbarrow: its tray (green), wheel and fork at the front, handles and legs at the back; `full` with sand
func _barrow(c: Vector3, yaw: float, full: bool) -> void:
	var r := yaw_b(yaw)
	m.add("green", frustum(Vector2(0.28, 0.2), Vector2(0.42, 0.32), 0.3), Transform3D(r * Basis(Vector3.BACK, 0.12), c + r * Vector3(0.05, 0.3, 0)))
	if full:
		heap(m, "sand", c + r * Vector3(0.06, 0.6, 0), 0.38, 0.14, Vector2(1.1, 0.8), -1, false)
	_cyl(m, "rubber", c + r * Vector3(0.62, 0.2, -0.05), c + r * Vector3(0.62, 0.2, 0.05), 0.2, 14)
	for z: float in [-0.08, 0.08]:
		_cyl(m, "steel", c + r * Vector3(0.62, 0.2, z), c + r * Vector3(0.3, 0.32, z * 2.5), 0.012, 5)
	for z: float in [-0.27, 0.27]:
		_cyl(m, "steel", c + r * Vector3(0.45, 0.32, z * 0.6), c + r * Vector3(-0.85, 0.55, z), 0.017, 6)
		_cyl(m, "rubber", c + r * Vector3(-0.72, 0.53, z * 0.97), c + r * Vector3(-0.88, 0.56, z), 0.022, 6)
		_cyl(m, "steel", c + r * Vector3(-0.3, 0.33, z * 0.8), c + r * Vector3(-0.32, 0.0, z * 0.8), 0.012, 5)


## A portable toilet facing `yaw` (0: door to +z): ribbed blue body, white roof, door, vent pipe, the VACANT tab
func _loo(c: Vector3, yaw: float) -> void:
	var r := yaw_b(yaw)
	_box(m, "blue", c + Vector3(0, 1.08, 0), Vector3(1.2, 2.16, 1.25), r)
	_box(m, "white", c + Vector3(0, 2.2, 0), Vector3(1.32, 0.1, 1.36), r)
	_box(m, "white", c + Vector3(0, 2.29, 0), Vector3(1.0, 0.08, 1.0), r)
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			_box(m, "blue", c + r * Vector3(sx * 0.62, 1.08, -0.4 + i * 0.4), Vector3(0.05, 2.0, 0.08), r)
	_box(m, "blue", c + r * Vector3(0, 1.0, 0.64), Vector3(0.82, 1.86, 0.05), r)
	_box(m, "white", c + r * Vector3(0.0, 1.62, 0.665), Vector3(0.36, 0.22, 0.01), r)
	_box(m, "vacant", c + r * Vector3(0.3, 1.08, 0.668), Vector3(0.09, 0.04, 0.01), r)
	_cyl(m, "rubber", c + r * Vector3(-0.42, 2.0, -0.45), c + r * Vector3(-0.42, 2.6, -0.45), 0.05, 8)


# ---------------------------------------------------------------------------------------------- the south strip

## Along the south hoarding: the crane's drop zone under the beam bundle fenced off with barriers and cones, steel stock and lumber on bearers, a stack of empty pallets, the generator for the south floods
func _yard_south() -> void:
	barriers(Vector3(170.4, Y0, 177.2), Vector3(180.0, Y0, 177.2))
	barriers(Vector3(170.4, Y0, 177.6), Vector3(170.4, Y0, 183.0))
	for p: Vector3 in [Vector3(171.6, Y0, 183.3), Vector3(174.0, Y0, 183.4), Vector3(176.6, Y0, 183.3), Vector3(179.3, Y0, 183.0)]:
		cone(p)
	for i in 3:      # steel stock on bearers
		var z := 177.5 + i * 0.32
		beams.add(PalaceKit.span(Vector3(150.0, Y0 + 0.28, z), Vector3(159.2, Y0 + 0.28, z), 1.0, 1.0))
	for x: float in [150.6, 154.6, 158.6]:
		timber_old.add(xf(Basis(), Vector3(0.12, 0.1, 1.3), Vector3(x, Y0 + 0.05, 177.82)))
	_solid(Vector3(154.6, Y0, 177.82), 4.7, 0.6, 0.48, "steel")
	lumber(Vector3(163.2, Y0, 177.6), PI / 2.0, 4.0, 9, 6)
	var y := Y0
	for i in 7:      # empty pallets, stacked anyhow
		y = pallet(Vector3(146.3 + rng.randf_range(-0.05, 0.05), y, 177.9 + rng.randf_range(-0.05, 0.05)), rng.randf_range(-0.08, 0.08) + (PI if i % 3 == 0 else 0.0), true)
	_solid(Vector3(146.3, Y0, 177.9), 0.65, 0.45, y - Y0, "timber")
	lay(cables, Y0, [Vector2(144.0, 182.4), Vector2(140.0, 183.0), Vector2(136.0, 182.8), Vector2(133.7, 182.6)], 0.014)


# ---------------------------------------------------------------------------------------------- the east strip

## The materials compound east of the frame: mesh fence, a cage of gas bottles, cable drums, rebar stock; a barrow and cones by crane A's footing
func _yard_east() -> void:
	fence(Vector3(180.2, Y0, 205.8), Vector3(180.2, Y0, 218.0))
	fence(Vector3(180.2, Y0, 205.8), Vector3(190.8, Y0, 205.8))
	# the gas cage: a galvanised cage, bottles in it, the sign on its door
	var g := Vector3(188.9, Y0, 208.4)
	for p: Vector2 in [Vector2(-0.85, -0.55), Vector2(0.85, -0.55), Vector2(0.85, 0.55), Vector2(-0.85, 0.55)]:
		_cyl(m, "galv", g + Vector3(p.x, 0, p.y), g + Vector3(p.x, 1.9, p.y), 0.025, 6)
	for y: float in [0.05, 0.95, 1.9]:
		for e: Array in [[Vector2(-0.85, -0.55), Vector2(0.85, -0.55)], [Vector2(0.85, -0.55), Vector2(0.85, 0.55)], [Vector2(0.85, 0.55), Vector2(-0.85, 0.55)], [Vector2(-0.85, 0.55), Vector2(-0.85, -0.55)]]:
			var a: Vector2 = e[0]
			var b: Vector2 = e[1]
			_cyl(m, "galv", g + Vector3(a.x, y, a.y), g + Vector3(b.x, y, b.y), 0.02, 6)
	_net_quad(g + Vector3(-0.85, 0.05, -0.56), g + Vector3(0.85, 0.05, -0.56), g + Vector3(0.85, 1.9, -0.56), g + Vector3(-0.85, 1.9, -0.56))
	_net_quad(g + Vector3(-0.86, 0.05, 0.55), g + Vector3(-0.86, 0.05, -0.55), g + Vector3(-0.86, 1.9, -0.55), g + Vector3(-0.86, 1.9, 0.55))
	for i in 8:
		var p := g + Vector3(-0.6 + (i % 4) * 0.4, 0.0, -0.2 + (i / 4) * 0.4)
		_copy("propane_tank", Transform3D(yaw_b(rng.randf() * TAU) * Basis.from_scale(Vector3(1.55, 1.75, 1.55)), p))
	_solid(g, 0.88, 0.58, 1.95, "gas", 0.0, true)
	# cable drums standing on their flanges
	for q: Vector3 in [Vector3(184.2, Y0, 209.8), Vector3(185.9, Y0, 210.4)]:
		_drum(q, rng.randf_range(-0.3, 0.3), 0.62)
	_solid(Vector3(185.05, Y0, 210.1), 1.4, 0.7, 1.25, "drum", 0.0, true)
	# rebar stock on bearers
	for k in 3:
		var z := 214.2 + k * 0.42
		for i in 14:
			var o := Vector2(rng.randf_range(-0.09, 0.09), rng.randf_range(0.0, 0.1))
			s.rebar_batch().add(PalaceKit.span(Vector3(183.0, Y0 + 0.13 + o.y, z + o.x), Vector3(189.0, Y0 + 0.13 + o.y, z + o.x + rng.randf_range(-0.03, 0.03)), 0.014, 0.014))
	for x: float in [183.6, 186.0, 188.4]:
		timber_old.add(xf(Basis(), Vector3(0.1, 0.1, 1.5), Vector3(x, Y0 + 0.05, 214.6)))
	_solid(Vector3(186.0, Y0, 214.6), 3.0, 0.75, 0.3, "rebar")
	_barrow(Vector3(182.0, Y0, 196.0), 0.4, false)
	for p: Vector3 in [Vector3(181.6, Y0, 198.4), Vector3(181.6, Y0, 203.6)]:
		cone(p)


## A cable drum standing on its flanges, axis turned by yaw: board flanges, the core, the cable wound on it
func _drum(c: Vector3, yaw: float, r: float) -> void:
	var rot := yaw_b(yaw) * Basis(Vector3.RIGHT, PI / 2.0)
	var mid := c + Vector3(0, r, 0)
	for z: float in [-0.33, 0.33]:
		flanges.add(xf(rot, Vector3(r, 0.05, r), mid + yaw_b(yaw) * Vector3(0, 0, z)))
	var ax := yaw_b(yaw) * Vector3(0, 0, 1)
	_cyl(m, "rubber", mid - ax * 0.3, mid + ax * 0.3, r * 0.74, 16)
	cables.add(PackedVector3Array([mid + Vector3(0, r * 0.7, 0) + ax * 0.1, mid + Vector3(0.3, r * 0.6, 0) + ax * 0.2, c + Vector3(0.8, 0.02, 0.3), c + Vector3(1.4, 0.02, 0.1)]), 0.016)


# ---------------------------------------------------------------------------------------------- the ground floor under the frame

## Under the frame: cement on pallets, rebar mats, props bundled, formwork panels against the core, the tripod light, a barrow and buckets
func _ground_floor() -> void:
	var y := Y0 + 0.2      # (the ground floor's slab)
	bags(Vector3(151.4, y, 208.4), 0.0, 6)
	bags(Vector3(152.8, y, 208.4), 0.0, 5, true)
	_solid(Vector3(152.1, y, 208.4), 1.4, 0.5, 1.1, "bag")
	# rebar mats, stacked on chairs
	for k in 5:
		var yy := y + 0.08 + k * 0.06
		var x := 168.0
		while x <= 172.01:
			s.rebar_batch().add(PalaceKit.span(Vector3(x, yy, 209.9), Vector3(x, yy, 212.1), 0.012, 0.012))
			x += 0.3
		var z := 210.0
		while z <= 212.01:
			s.rebar_batch().add(PalaceKit.span(Vector3(167.9, yy + 0.025, z), Vector3(172.1, yy + 0.025, z), 0.012, 0.012))
			z += 0.3
	for x: float in [168.4, 170.0, 171.6]:
		timber_old.add(xf(Basis(), Vector3(0.1, 0.08, 2.4), Vector3(x, y + 0.04, 211.0)))
	_solid(Vector3(170.0, y, 211.0), 2.1, 1.2, 0.42, "rebar")
	# adjustable props, a bundle of them
	for i in 12:
		var o := Vector2((i % 4) * 0.075, (i / 4) * 0.07)
		var a := Vector3(150.2, y + 0.14 + o.y, 214.1 + o.x)
		_cyl(m, "orange", a, a + Vector3(1.75, 0, 0), 0.03, 8)
		_cyl(m, "galv", a + Vector3(1.7, 0, 0), a + Vector3(3.1, 0, 0), 0.023, 8)
	for x: float in [150.8, 152.6]:
		timber_old.add(xf(Basis(), Vector3(0.1, 0.1, 0.8), Vector3(x, y + 0.05, 214.3)))
	_solid(Vector3(151.7, y, 214.3), 1.6, 0.4, 0.4, "props")
	# formwork panels leaning on the core's west wall
	for i in 4:
		s.b.turned("ply", 158.05 - i * 0.06, 198.4 + i * 1.3 + rng.randf() * 0.3, 0.012, 0.61, y, y + 2.44, 0.0, Vector2(0.42 + i * 0.05, 0.0))
	# the tripod work light, aimed at the core; its lead back to the board
	_copy("flood_lights", Transform3D(yaw_b(0.75), Vector3(155.6, y, 191.2)), "standing_single")
	lay(leads, y, [Vector2(155.3, 191.0), Vector2(153.0, 190.4), Vector2(150.5, 189.0), Vector2(148.4, 186.2)], 0.012)
	_barrow(Vector3(156.6, y, 195.2), 0.9, false)
	bucket(Vector3(157.6, y, 196.2))
	bucket(Vector3(157.9, y, 195.7), true)
	_copy("sledgehammer_01", Transform3D(yaw_b(1.0) * Basis(Vector3.BACK, 0.25), Vector3(158.4, y + 0.73, 197.2)))


# ---------------------------------------------------------------------------------------------- the scaffold

## The west scaffold's feet (sole plates and base plates), the north scaffold's too; debris netting on the north scaffold's outside and round the west scaffold's bottom lift; a tarp hung
## off lift C; a ladder; buckets, a toolbox and a spade on the lifts against the frame side (clear of Sambo's line)
func _scaffold() -> void:
	var z := PalaceSite.TZ[0]
	while z <= PalaceSite.TZ[5] + 0.01:
		timber_old.add(xf(Basis(), Vector3(3.7, 0.04, 0.225), Vector3((PalaceSite.SX0 + PalaceSite.SX1) * 0.5, Y0 + 0.02, z)))
		for x: float in [PalaceSite.SX0, PalaceSite.SX1]:
			_box(fine, "galv", Vector3(x, Y0 + 0.046, z), Vector3(0.15, 0.012, 0.15))
		z += 2.4
	for x: float in [152.0, 154.4, 156.8, 166.2, 168.6, 171.0]:
		timber_old.add(xf(Basis(), Vector3(0.225, 0.04, 3.7), Vector3(x, Y0 + 0.22, (PalaceSite.TZ[5] + 0.3 + PalaceSite.TZ[5] + 3.4) * 0.5)))
	# debris netting: the north scaffold's outer face (both sides of the hoist), and the west scaffold's bottom lift north of the stair
	var zo := PalaceSite.TZ[5] + 3.4 + 0.07
	for xs: Vector2 in [Vector2(151.9, 157.0), Vector2(166.1, 171.1)]:
		sheet(_net_st, Vector3(xs.x, Y0 + 2.0, zo), Vector3.RIGHT, xs.y - xs.x, PalaceSite.ly(PalaceSite.NF) + 1.1 - Y0 - 2.0, Vector3(0, 0, 1), 0.05, 0.7)
	sheet(_net_st, Vector3(PalaceSite.SX0 - 0.07, Y0 + 0.25, 196.0), Vector3(0, 0, 1), 22.0, PalaceSite.ly(1) - Y0 - 0.35, Vector3(-1, 0, 0), 0.05, 0.6)
	# a tarp hung off lift C's outer rail, its bottom corner loose
	sheet(_tarp_st, Vector3(PalaceSite.SX0 - 0.09, PalaceSite.ly(3) - 1.3, 210.2), Vector3(0, 0, 1), 2.6, 2.3, Vector3(-1, 0, 0), 0.09, 0.22, 0.3)
	ladder(Vector3(142.95, Y0 + 0.02, 213.1), Vector3(PalaceSite.SX0 - 0.06, PalaceSite.ly(1) + 1.05, 213.1))
	var xi := PalaceSite.SX1 - 0.24
	bucket(Vector3(xi, PalaceSite.ly(1), 217.2))
	bucket(Vector3(xi, PalaceSite.ly(3), 216.6))
	_copy("metal_toolbox", Transform3D(yaw_b(PI / 2.0), Vector3(xi + 0.04, PalaceSite.ly(2), 203.2)))
	_copy("rusted_spade_01", Transform3D(yaw_b(PI / 2.0) * Basis(Vector3.BACK, -0.12), Vector3(PalaceSite.SX1 - 0.08, PalaceSite.ly(3) + 0.55, 211.0)))
	# the festoons along the lifts (the climb's own light), tied under the lift above
	for k: int in [1, 2, 3]:
		s.festoon(Vector3(PalaceSite.SX1 - 0.1, PalaceSite.ly(k) + 2.05, PalaceSite.TZ[0] + 0.4), Vector3(PalaceSite.SX1 - 0.1, PalaceSite.ly(k) + 2.05, PalaceSite.TZ[5] - 0.4), 4.8, 0.3)


# ---------------------------------------------------------------------------------------------- the floors

## Floor 3's deck: a toolbox, buckets, a lead coiled, gas and a torch, the board on the south column and its leads. Floor 6's slab, at the east, south and north rails only: the board on
## the east column, leads along the rails, the hose along the north edge, buckets, the cement bags on their pallets (floor 6's bag stack). The top slab, south half only: the board on
## the east column, its lead, buckets by the south rail.
func _floors() -> void:
	var y3 := PalaceSite.ly(3)
	_copy("metal_toolbox", Transform3D(yaw_b(0.3), Vector3(148.5, y3, 184.6)))
	bucket(Vector3(149.2, y3, 184.4))
	bucket(Vector3(159.5, y3, 184.5))
	coil(leads, Vector3(149.6, y3, 185.3), 0.32, 4, 0.012)
	for i in 2:
		_copy("propane_tank", Transform3D(yaw_b(rng.randf() * TAU) * Basis.from_scale(Vector3(1.55, 1.75, 1.55)), Vector3(159.3 - i * 0.55, y3, 217.6)))
	_board(Vector3(154.0, y3 + 1.3, 184.0 + 0.21), Vector3(0, 0, 1))
	lay(leads, y3, [Vector2(154.0, 184.5), Vector2(151.0, 184.3), Vector2(148.3, 184.2)], 0.012)
	leads.add(PackedVector3Array([Vector3(148.3, y3 + 0.02, 184.2), Vector3(148.25, y3 + 1.2, 184.25), Vector3(148.25, y3 + 2.6, 184.25)]), 0.012)
	var y6 := PalaceSite.ly(6)
	_board(Vector3(178.0 - 0.21, y6 + 1.3, 197.6), Vector3(-1, 0, 0))
	lay(leads, y6, [Vector2(177.6, 197.2), Vector2(177.75, 192.0), Vector2(177.7, 186.5), Vector2(177.95, 184.4)], 0.012)
	lay(leads, y6, [Vector2(177.6, 198.0), Vector2(177.8, 205.0), Vector2(177.7, 212.0), Vector2(177.9, 217.9)], 0.012)
	lay(hoses, y6, [Vector2(149.0, 217.85), Vector2(153.0, 217.6), Vector2(156.5, 217.9), Vector2(158.9, 217.5)], 0.022)
	coil(hoses, Vector3(150.0, y6, 217.5), 0.38, 3, 0.022)
	bucket(Vector3(177.5, y6, 191.8))
	bucket(Vector3(177.4, y6, 209.6))
	bucket(Vector3(176.9, y6, 209.9), true)
	for x: float in [168.5, 169.5]:      # floor 6's bag stack (x 168-170, z 186-187.4): bags on two pallets
		bags(Vector3(x, y6, 186.7), PI / 2.0, 3)
	_loo(Vector3(176.5, y6, 215.5), -PI / 2.0)
	var yt := PalaceSite.ly(PalaceSite.NF)
	_board(Vector3(178.0 - 0.21, yt + 0.95, 190.8), Vector3(-1, 0, 0))
	lay(leads, yt, [Vector2(177.6, 190.4), Vector2(177.8, 187.0), Vector2(177.6, 184.3), Vector2(172.0, 184.15), Vector2(166.0, 184.3)], 0.012)
	bucket(Vector3(160.6, yt, 184.4))
	bucket(Vector3(170.8, yt, 184.5))


## A site distribution board on a column face (n: which way it faces)
func _board(p: Vector3, n: Vector3) -> void:
	_copy("power_box_01", Transform3D(Basis(Vector3.UP, atan2(n.x, n.z)), p + n * 0.05))


# ---------------------------------------------------------------------------------------------- signs

## The site's signs: the PPE board at the gate, the drop zone's warning, the fire assembly point, the scaffold tag on the stair, the gas cage's, the office's name
func _signs() -> void:
	_sign("HARD HATS  HI-VIS  BOOTS\nBEYOND THIS POINT", Vector3(132.0, Y0 + 1.75, 196.6), Vector3(1, 0, 0), 30, Color(0.05, 0.25, 0.75), Vector2(1.5, 0.6))
	_sign("DANGER\nSUSPENDED LOADS\nKEEP CLEAR", Vector3(170.25, Y0 + 1.25, 180.2), Vector3(-1, 0, 0), 32, Color(0.85, 0.08, 0.05), Vector2(1.0, 0.6), true)
	_sign("FIRE\nASSEMBLY POINT", Vector3(146.0, Y0 + 1.7, PalaceSite.LZ1 - 0.36), Vector3(0, 0, -1), 34, Color(0.95, 0.97, 0.95), Vector2(1.0, 0.6), false, Color(0.05, 0.45, 0.2))
	_sign("SCAFFOLD INCOMPLETE\nDO NOT USE", Vector3(PalaceSite.SX0 - 2.86, Y0 + 1.0, 186.6), Vector3(-1, 0, 0), 22, Color(0.85, 0.08, 0.05), Vector2(0.62, 0.3))
	_sign("FLAMMABLE\nGAS", Vector3(188.9, Y0 + 1.3, 208.4 - 0.6), Vector3(0, 0, -1), 26, Color(0.85, 0.08, 0.05), Vector2(0.5, 0.36))
	_sign("FOINT DEVELOPMENTS  -  SITE OFFICE", Vector3(137.8, Y0 + 5.0, 218.94), Vector3(0, 0, -1), 34, Color(0.18, 0.08, 0.3), Vector2(4.2, 0.3), false, Color(0.86, 0.85, 0.8))


func _sign(text: String, at: Vector3, face: Vector3, px: int, fg: Color, size: Vector2, post: bool = false, bg: Color = Color(0.86, 0.85, 0.8)) -> void:
	var r := Basis(Vector3.UP, atan2(face.x, face.z))
	var key := "sign_%02x%02x%02x" % [int(bg.r * 255), int(bg.g * 255), int(bg.b * 255)]
	fine.mat(key, PalaceKit.plain(bg, 0.6))
	_box(fine, key, at, Vector3(size.x, size.y, 0.02), r)
	if post:
		_cyl(m, "galv", at - face * 0.03 + Vector3(0, -at.y + Y0, 0), at - face * 0.03 + Vector3(0, size.y * 0.5, 0), 0.025, 6)
	var l := PalaceKit.sign_text(root, text, Transform3D(r, at + face * 0.012), px, fg, false)
	l.visibility_range_end = 60.0


# ---------------------------------------------------------------------------------------------- light

## The lamps: floods clamped to the frame over the beam and the slabs and on the core's rig over the top slab (one each on floor 6 and the top shadowed), the hoarding's bulkheads, the
## huts' door lamps, the lamps over FOINT's lettering outside, a little warm light under the festoons along the climb; the floods' glare and their beams in the damp air
func _lights() -> void:
	var y3 := PalaceSite.ly(3)
	var y6 := PalaceSite.ly(6)
	var yt := PalaceSite.ly(PalaceSite.NF)
	var rig := PalaceSite.CORE_TOP + 1.15
	# [lamp, aim, energy, range, angle, shadow, beam]
	for q: Array in [
			[Vector3(166.0, y3 + 3.3, 184.45), Vector3(169.0, y3, 191.0), 8.0, 20.0, 44.0, false, false],      # floor 3: the beam and the swing
			[Vector3(148.45, y3 + 3.3, 217.55), Vector3(154.0, y3, 201.0), 7.0, 24.0, 50.0, false, false],     # floor 3's deck
			[Vector3(177.55, y6 + 6.0, 184.45), Vector3(163.0, y6, 193.0), 30.0, 42.0, 60.0, true, true],      # floor 6, high on the south-east column (shadowed; floor 7 is not in, so it hangs under floor 8)
			[Vector3(148.45, y6 + 6.0, 217.55), Vector3(156.0, y6, 207.0), 14.0, 38.0, 64.0, false, false],     # floor 6, from the north-west
			[Vector3(133.7, Y0 + 3.4, 182.3), Vector3(136.8, Y0, 180.2), 4.0, 10.0, 70.0, false, false],      # a lamp on the south-west tower's mast, down on the skip
			[Vector3(188.7, Y0 + 3.6, 221.6), Vector3(185.5, Y0, 211.0), 6.0, 15.0, 64.0, false, false],      # and one on the north-east tower's, down on the materials compound
			[Vector3(168.3, rig, 195.5), Vector3(172.0, yt, 187.0), 16.0, 32.0, 60.0, true, false],              # the top slab, from the core's rig (shadowed)
			[Vector3(157.7, rig, 195.5), Vector3(151.0, yt, 188.0), 12.0, 32.0, 60.0, false, false],
			[Vector3(168.3, rig, 206.5), Vector3(173.0, yt, 215.0), 10.0, 30.0, 60.0, false, false],           # and the north half, from the rig's other corners
			[Vector3(157.7, rig, 206.5), Vector3(151.0, yt, 215.0), 10.0, 30.0, 60.0, false, false],
			[Vector3(155.6, Y0 + 2.0, 191.2), Vector3(160.0, Y0, 197.5), 5.0, 16.0, 50.0, false, false],      # the tripod light on the ground floor
		]:
		var p: Vector3 = q[0]
		var aim: Vector3 = q[1]
		if p.y > Y0 + 2.5:
			s.lamp_head(p, aim, 0.75 if p.y > Y0 + 4.0 else 0.5)
		_spot(p + (aim - p).normalized() * 0.2, aim, COLD, q[2], q[3], q[4], q[5])
		if q[6]:
			_shaft(p, aim, tan(deg_to_rad(float(q[4]) * 0.5)) * p.distance_to(aim) * 0.85, COLD, 0.035)
	for i in s.floods.size():      # the towers' beams (the site's root sits at the origin: local is world)
		var l := s.floods[i]
		var to := l.position - l.transform.basis.z * 26.0
		_shaft(l.position, to, tan(deg_to_rad(l.spot_angle * 0.6)) * 26.0, COLD, 0.045 if i == 0 else 0.03)
	for ln: Array in s.lenses:
		glares.append([ln[0], ln[2], 1.1 * float(ln[3]), ln[1], 1.0])
	# the hoarding's bulkheads (warm, on the inside): light on the boards and the ground under them
	for q: Array in [[Vector3(132.05, Y0 + 2.3, 185.5), Vector3(1, 0, 0)], [Vector3(132.05, Y0 + 2.3, 210.0), Vector3(1, 0, 0)],
			[Vector3(137.0, Y0 + 2.3, PalaceSite.LZ0 + 0.42), Vector3(0, 0, 1)], [Vector3(150.0, Y0 + 2.3, PalaceSite.LZ0 + 0.42), Vector3(0, 0, 1)], [Vector3(166.0, Y0 + 2.3, PalaceSite.LZ0 + 0.42), Vector3(0, 0, 1)], [Vector3(184.0, Y0 + 2.3, PalaceSite.LZ0 + 0.42), Vector3(0, 0, 1)],
			[Vector3(152.0, Y0 + 2.3, PalaceSite.LZ1 - 0.42), Vector3(0, 0, -1)], [Vector3(168.0, Y0 + 2.3, PalaceSite.LZ1 - 0.42), Vector3(0, 0, -1)], [Vector3(184.0, Y0 + 2.3, PalaceSite.LZ1 - 0.42), Vector3(0, 0, -1)],
			[Vector3(PalaceSite.LX1 - 0.52, Y0 + 2.3, 192.0), Vector3(-1, 0, 0)], [Vector3(PalaceSite.LX1 - 0.52, Y0 + 2.3, 212.0), Vector3(-1, 0, 0)]]:
		var p: Vector3 = q[0]
		var n: Vector3 = q[1]
		var r := Basis(Vector3.UP, atan2(n.x, n.z))
		_box(fine, "frame", p, Vector3(0.32, 0.2, 0.1), r)
		_box(fine, "lamp_warm", p + n * 0.052, Vector3(0.24, 0.12, 0.01), r)
		glares.append([p + n * 0.07, WARM, 0.32, n, 0.5])
		_omni(p + n * 0.45, WARM, 1.1, 7.0, null, 45.0)
	# the huts' door lamps (the security lights placed with the huts)
	_spot(Vector3(135.05, Y0 + 2.2, 204.3), Vector3(135.0, Y0, 201.6), WARM, 3.5, 10.0, 62.0)
	_spot(Vector3(142.0, Y0 + 2.3, 218.7), Vector3(142.0, Y0, 215.6), WARM, 3.5, 10.0, 62.0)
	_spot(Vector3(137.8, Y0 + 5.1, 218.7), Vector3(138.0, Y0, 213.0), WARM, 4.0, 14.0, 58.0)
	_omni(Vector3(138.0, Y0 + 3.0, 216.6), WARM, 1.2, 8.0)      # (what the yard lamps spill back on the office's front)
	# the lamps on arms over FOINT's lettering on the quay side: light down the hoarding's face
	for z: float in [188.5, 213.5]:
		for dz: float in [-1.4, 1.4]:
			var p := Vector3(PalaceSite.HOARD_X - 0.75, Y0 + PalaceSite.HOARD_H + 0.45, z + dz)
			_cyl(fine, "frame", Vector3(PalaceSite.HOARD_X - 0.05, p.y - 0.05, p.z), p, 0.02, 5)
			_box(fine, "frame", p, Vector3(0.22, 0.1, 0.3))
			_box(fine, "lamp_cold", p + Vector3(0, -0.055, 0), Vector3(0.18, 0.01, 0.24))
			_spot(p + Vector3(0, -0.1, 0), Vector3(PalaceSite.HOARD_X - 0.05, Y0 + 1.2, z + dz * 0.3), Color(0.92, 0.94, 1.0), 7.0, 6.0, 70.0)
	# a little warm light under the festoons where the climb goes (every other tie on the lower floors and the lifts)
	var n := 0
	for p: Vector3 in s.bulb_spots:
		if p.y > PalaceSite.ly(3) + 3.0:
			continue
		n += 1
		if n % 3 == 0:
			_omni(p + Vector3(0, -0.3, 0), WARM, 0.7, 5.0, null, 40.0)


func _omni(p: Vector3, c: Color, e: float, r: float, parent: Node3D = null, fade: float = 55.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	l.light_specular = 0.6
	l.distance_fade_enabled = true
	l.distance_fade_begin = fade
	l.distance_fade_length = 12.0
	l.position = p
	(parent if parent != null else root).add_child(l)
	return l


func _spot(p: Vector3, aim: Vector3, c: Color, e: float, r: float, ang: float, shadow: bool = false) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = c
	l.light_energy = e
	l.spot_range = r
	l.spot_angle = ang * 0.5
	l.spot_attenuation = 1.0
	l.shadow_enabled = shadow
	l.shadow_bias = 0.04
	l.shadow_normal_bias = 1.2
	l.shadow_blur = 1.5
	l.light_specular = 0.7
	l.distance_fade_enabled = true
	l.distance_fade_begin = 80.0
	l.distance_fade_length = 20.0
	var d := (aim - p).normalized()
	l.transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT), p)
	root.add_child(l)
	return l


## A beam in the air from a lamp to where it lands
func _shaft(from: Vector3, to: Vector3, r_end: float, c: Color, k: float) -> void:
	var mt := ShaderMaterial.new()
	mt.shader = SHAFT
	mt.set_shader_parameter(&"color", c)
	mt.set_shader_parameter(&"strength", k)
	mt.set_shader_parameter(&"noise_tex", s.noise)
	var mi := MeshInstance3D.new()
	mi.name = "Beam"
	mi.mesh = _shaft_mesh
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = PalaceKit.span(to, from, r_end, r_end)
	root.add_child(mi)


# ---------------------------------------------------------------------------------------------- commit

func _commit() -> void:
	m.commit(root, "Yard")
	fine.commit(root, "YardFine", 70.0)
	for bt: Array in [[timber, "Timber"], [timber_old, "TimberOld"], [flanges, "DrumFlanges"], [beams, "SteelStock"]]:
		(bt[0] as PalaceKit.Batch).commit(root, bt[1])
	for key: String in _parts:
		for q: Array in _parts[key]:
			var nm := key.get_slice("|", 0)
			var mi := (q[0] as PalaceKit.Batch).commit(root, "Prop_" + nm)
			if mi != null:
				mi.visibility_range_end = 80.0 if nm in ["Barrel_01", "cement_bag", "flood_lights", "portable_generator", "propane_tank"] else 45.0
				mi.visibility_range_end_margin = 10.0
	var lm := PalaceKit.plain(Color(0.9, 0.35, 0.04), 0.5)
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	leads.commit(root, "Leads", lm)
	var cm := PalaceKit.plain(Color(0.02, 0.02, 0.025), 0.45)
	cm.cull_mode = BaseMaterial3D.CULL_DISABLED
	cables.commit(root, "PowerCables", cm)
	var hm := PalaceKit.plain(Color(0.85, 0.62, 0.04), 0.4)
	hm.cull_mode = BaseMaterial3D.CULL_DISABLED
	hoses.commit(root, "Hoses", hm)
	# the netting, the fence mesh, the tarps
	var net := ShaderMaterial.new()
	net.shader = NET
	net.set_shader_parameter(&"noise_tex", s.noise)
	_sheet_commit(_net_st, "Netting", net, false)
	if _fence_any:
		var fmat := ShaderMaterial.new()
		fmat.shader = NET
		fmat.set_shader_parameter(&"noise_tex", s.noise)
		fmat.set_shader_parameter(&"color", Color(0.42, 0.44, 0.47))
		fmat.set_shader_parameter(&"pitch", 0.1)
		fmat.set_shader_parameter(&"thread", 0.05)
		fmat.set_shader_parameter(&"gap", 0.0)
		fmat.set_shader_parameter(&"opacity", 0.22)
		_sheet_commit(_fence_st, "FenceMesh", fmat, false)
	var tm := PalaceKit.plain(Color(0.03, 0.12, 0.38), 0.5)
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_sheet_commit(_tarp_st, "Tarps", tm, true)
	# the glare
	if not glares.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		var qm := QuadMesh.new()
		qm.size = Vector2.ONE
		mm.mesh = qm
		mm.instance_count = glares.size()
		for i in glares.size():
			var g: Array = glares[i]
			var f: Vector3 = g[3]
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(g[2])), g[0]))
			mm.set_instance_color(i, g[1])
			mm.set_instance_custom_data(i, Color(f.x, f.y, f.z, float(g[4])))
		var gm := ShaderMaterial.new()
		gm.shader = GLARE
		var gi := MultiMeshInstance3D.new()
		gi.name = "Glare"
		gi.multimesh = mm
		gi.material_override = gm
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi.extra_cull_margin = 4.0
		root.add_child(gi)


func _sheet_commit(st: SurfaceTool, nm: String, mat: Material, shadows: bool) -> void:
	st.generate_normals()
	var mesh := st.commit()
	if mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
