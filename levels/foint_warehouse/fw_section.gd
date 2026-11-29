class_name FwSection
extends RefCounted
## One stretch of FOINT WAREHOUSE (levels/foint_warehouse): it builds its own geometry under its own node, describes its stages to the level's Blockout, and runs its own bits each frame.
## The level owns the shared parts (kit, security, machines, outside); a section only reaches them through `lv`.

var lv: FointWarehouseLevel
var kit: FwKit
var sec: FwSecurity
var mach: FwMachines
var node: Node3D


func _init(p_lv: FointWarehouseLevel, nm: String) -> void:
	lv = p_lv
	kit = p_lv.kit
	sec = p_lv.sec
	mach = p_lv.mach
	node = Node3D.new()
	node.name = nm
	p_lv.add_child(node)


## A conveyor belt from a to b (its top at a.y), w wide, carrying at `speed` m/s from a toward b: a rubber band (fw_belt.gdshader) on a steel bed with rollers at its ends,
## side guards, and legs down to leg_y. It carries what stands on it.
func belt(a: Vector3, b2: Vector3, w: float, speed: float, leg_y: float) -> FwMachines.Belt:
	var dir := (b2 - a).normalized()
	var L := a.distance_to(b2)
	var side := Vector3(dir.z, 0.0, -dir.x)
	var mid := (a + b2) * 0.5
	var bas := Basis(side, Vector3.UP, dir)
	# the frame under it and its legs to the pit
	kit.obbox("p_teal", Transform3D(bas, mid - Vector3(0, 0.3, 0)), Vector3(w * 0.5 + 0.12, 0.25, L * 0.5), 0.03)
	for s: float in [-1.0, 1.0]:
		kit.obbox("p_dark", Transform3D(bas, mid + side * s * (w * 0.5 + 0.1) + Vector3(0, 0.05, 0)), Vector3(0.05, 0.12, L * 0.5), 0.01)
	var n := maxi(1, floori(L / 3.0))
	for i in n + 1:
		var p := a + dir * (L * float(i) / float(n))
		for s: float in [-1.0, 1.0]:
			var q := p + side * s * (w * 0.5 + 0.05)
			kit.bar("p_dark", q - Vector3(0, 0.5, 0), Vector3(q.x, leg_y, q.z), 0.12, -1.0, dir)
	for e: Vector3 in [a, b2]:
		kit.b.ocyl("p_steel", Transform3D(Basis(Vector3.UP, atan2(side.x, side.z)), e - Vector3(0, 0.18, 0)), 0.17, w * 0.5 + 0.05, 14, true)
	# the band itself: its own mesh with UVs along it in metres, run by the belt shader
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := [a - side * w * 0.5, a + side * w * 0.5, b2 + side * w * 0.5, b2 - side * w * 0.5]
	var uv := [Vector2(0, 0), Vector2(w, 0), Vector2(w, L), Vector2(0, L)]
	for k: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(Vector3.UP)
		st.set_color(Color.WHITE)
		st.set_uv(uv[k])
		st.add_vertex(c[k] + Vector3(0, 0.005, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = kit.belt_mat(speed, w)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	var xs := [a.x - side.x * w * 0.5, a.x + side.x * w * 0.5, b2.x - side.x * w * 0.5, b2.x + side.x * w * 0.5]
	var zs := [a.z - side.z * w * 0.5, a.z + side.z * w * 0.5, b2.z - side.z * w * 0.5, b2.z + side.z * w * 0.5]
	var s := kit.solid(xs.min(), xs.max(), a.y - 0.55, a.y, zs.min(), zs.max(), "belt")
	return mach.belt(s, dir * speed)


## A hall's ceiling slab x0..x1 / z0..z1 (its underside at y, 0.6 thick, out past the walls) with square holes left in it for drone hatches.
func ceiling(x0: float, x1: float, z0: float, z1: float, y: float, holes: Array[Rect2]) -> void:
	var zs: Array[float] = [z0 - 0.6, z1 + 0.6]
	for h in holes:
		zs.append(h.position.y)
		zs.append(h.end.y)
	zs.sort()
	for i in zs.size() - 1:
		var za := zs[i]
		var zb := zs[i + 1]
		if zb - za < 0.01:
			continue
		var zm := (za + zb) * 0.5
		var xs: Array = [[x0 - 0.6, x1 + 0.6]]
		for h in holes:
			if zm < h.position.y or zm > h.end.y:
				continue
			var nx: Array = []
			for seg: Array in xs:
				if h.end.x <= float(seg[0]) or h.position.x >= float(seg[1]):
					nx.append(seg)
					continue
				if h.position.x > float(seg[0]):
					nx.append([seg[0], h.position.x])
				if h.end.x < float(seg[1]):
					nx.append([h.end.x, seg[1]])
			xs = nx
		for seg: Array in xs:
			kit.b.box("clad_grey", seg[0], seg[1], y, y + 0.6, za, zb)


## A Ticket Punch's work station: a low steel bench (0.72 m, the height its stamp reaches) just in front of where it stands at `at` facing `yaw`, a pad and a ticket stack on it.
func bench(at: Vector3, yaw: float) -> void:
	var f := Vector3(sin(yaw), 0.0, cos(yaw))
	var c := at + f * 0.66
	var xf := Transform3D(Basis(Vector3.UP, yaw), c)
	kit.obbox("p_grey", xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.69, 0)), Vector3(0.48, 0.03, 0.3), 0.01)
	kit.obbox("p_dark", xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.34, 0)), Vector3(0.44, 0.33, 0.26), 0.02)
	kit.obbox("rubber", xf * Transform3D(Basis.IDENTITY, Vector3(0.12, 0.73, 0)), Vector3(0.16, 0.01, 0.14), 0.0)
	kit.obbox("tape", xf * Transform3D(Basis(Vector3.UP, 0.3), Vector3(-0.25, 0.76, 0.05)), Vector3(0.1, 0.04, 0.14), 0.0)
	var ex := absf(f.x) * 0.3 + absf(f.z) * 0.48
	var ez := absf(f.z) * 0.3 + absf(f.x) * 0.48
	kit.solid(c.x - ex, c.x + ex, at.y, at.y + 0.72, c.z - ez, c.z + ez, "bench")


## Make its geometry, machines, doors and lights.
func build() -> void:
	pass


## bo.stage({...}) for each of its stages, in the level's order.
func stages(_bo: Blockout) -> void:
	pass


## Once a frame, after the shared parts.
func tick(_dt: float, _P: Player) -> void:
	pass


## How far outside the camera is (0 indoors .. 1 under the open sky), if it is in this section; -1 if it is not here.
func outside_at(_cam: Vector3) -> float:
	return -1.0
