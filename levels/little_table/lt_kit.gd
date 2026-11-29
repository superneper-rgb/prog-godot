class_name LtKit
extends RefCounted
## THE LITTLE TABLE geometry & collider builder: batched ArrayMeshes per material paired with
## exact World colliders (flush staircases, temple slabs, upturned pagoda eaves, lantern poles,
## terracotta wall-run ribbons, bamboo water ladders, and giant twilight cloud piers).

class Part:
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
		var base := pos.size()
		pos.append(a)
		pos.append(b)
		pos.append(c)
		pos.append(d)
		for _i in 4:
			nrm.append(n)
		uv.append(ua)
		uv.append(ub)
		uv.append(uc)
		uv.append(ud)
		col.append(ca)
		col.append(cb)
		col.append(cc)
		col.append(cd)
		if (c - a).cross(b - a).dot(n) >= 0.0:
			idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
		else:
			idx.append_array([base, base + 2, base + 1, base, base + 3, base + 2])


var world: World
var look: LtLook
var parts: Dictionary = {}


func _init(p_world: World, p_look: LtLook) -> void:
	world = p_world
	look = p_look


func _part(mat_key: StringName) -> Part:
	var p: Part = parts.get(mat_key)
	if p == null:
		p = Part.new()
		parts[mat_key] = p
	return p


func box(mat_key: StringName, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, o: Dictionary = {}) -> World.Solid:
	var solid: World.Solid = null
	if o.get("solid", true):
		solid = world.add({
			"kind": "box",
			"cx": (x0 + x1) * 0.5,
			"cz": (z0 + z1) * 0.5,
			"hx": absf(x1 - x0) * 0.5,
			"hz": absf(z1 - z0) * 0.5,
			"bottom": y0,
			"top": y1,
			"yaw": float(o.get("yaw", 0.0)),
			"tag": String(o.get("tag", mat_key)),
		})
	if o.get("art", true):
		var c_top: Color = o.get("c_top", Color.WHITE)
		var c_bot: Color = o.get("c_bot", Color(0.92, 0.90, 0.96, float(o.get("ao_bot", 0.72))))
		var unit_uv := bool(o.get("unit_uv", false))
		_emit_box(mat_key, x0, x1, y0, y1, z0, z1, c_top, c_bot, unit_uv)
	return solid


func slab(mat_key: StringName, x0: float, x1: float, z0: float, z1: float, top: float, thick: float = 1.0, o: Dictionary = {}) -> World.Solid:
	var s := box(mat_key, x0, x1, top - thick, top, z0, z1, o)
	if o.get("bevel", true) and x1 - x0 >= 2.5 and z1 - z0 >= 2.5:
		var rim_mat: StringName = o.get("rim", &"timber")
		var rim_h := minf(0.42, thick * 0.48)
		_emit_box(rim_mat, x0 - 0.08, x1 + 0.08, top - rim_h, top, z0 - 0.08, z0 + 0.08, Color.WHITE, Color(0.9, 0.88, 0.94, 0.82), false)
		_emit_box(rim_mat, x0 - 0.08, x1 + 0.08, top - rim_h, top, z1 - 0.08, z1 + 0.08, Color.WHITE, Color(0.9, 0.88, 0.94, 0.82), false)
		_emit_box(rim_mat, x0 - 0.08, x0 + 0.08, top - rim_h, top, z0, z1, Color.WHITE, Color(0.9, 0.88, 0.94, 0.82), false)
		_emit_box(rim_mat, x1 - 0.08, x1 + 0.08, top - rim_h, top, z0, z1, Color.WHITE, Color(0.9, 0.88, 0.94, 0.82), false)
	return s


func guard(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, tag: String = "guard") -> World.Solid:
	return box(&"timber", x0, x1, y0, y1, z0, z1, {"art": false, "tag": tag})


## Continuous smooth ramp collider + stepped porcelain/slate treads, gold nosings, and lacquered timber stringers.
func staircase(x0: float, x1: float, z0: float, z1: float, y_low: float, y_high: float, dir: String, support_y: float = -INF) -> World.Solid:
	var plus_z := (dir == "+z")
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var wide := x1 - x0
	var run := z1 - z0
	var s := world.add({
		"kind": "ramp",
		"cx": cx,
		"cz": cz,
		"hx": wide * 0.5,
		"hz": run * 0.5,
		"yaw": 0.0 if plus_z else PI,
		"bottom": y_low - 0.8,
		"top": y_high,
		"top_low": y_low,
		"tag": "stair",
	})
	var n := maxi(6, roundi(absf(y_high - y_low) / 0.28))
	for i in n:
		var u0 := float(i) / float(n)
		var u1 := float(i + 1) / float(n)
		var sz0 := lerpf(z0, z1, u0) if plus_z else lerpf(z1, z0, u1)
		var sz1 := lerpf(z0, z1, u1) if plus_z else lerpf(z1, z0, u0)
		var y_step_top := lerpf(y_low, y_high, u1) - 0.03
		var y_step_bot := maxf(y_low - 0.45, lerpf(y_low, y_high, u0) - 0.35)
		_emit_box(&"porcelain", x0 + 0.10, x1 - 0.10, y_step_bot, y_step_top, sz0, sz1, Color.WHITE, Color(0.90, 0.88, 0.94, 0.78), false)
		var nz0 := sz1 - 0.10 if plus_z else sz0
		var nz1 := sz1 if plus_z else sz0 + 0.10
		_emit_box(&"brass", x0 + 0.08, x1 - 0.08, y_step_top - 0.05, y_step_top + 0.01, nz0, nz1, Color.WHITE, Color(0.9, 0.9, 0.9, 0.9), false)

	var d := Vector3(0, 0, 1) if plus_z else Vector3(0, 0, -1)
	var slope := atan2(y_high - y_low, run)
	var fw := (d * cos(slope) + Vector3.UP * sin(slope)).normalized()
	var side := Vector3(d.z, 0.0, -d.x)
	var up := fw.cross(side).normalized()
	if up.y < 0.0:
		up = -up
	var L := sqrt(run * run + (y_high - y_low) * (y_high - y_low))
	for sx: float in [x0 + 0.10, x1 - 0.10]:
		var xf := Transform3D(Basis(up.cross(fw), up, fw), Vector3(sx, (y_low + y_high) * 0.5 - 0.16, cz))
		_emit_xf_box(&"timber", xf, Vector3(0.22, 0.48, L + 0.2), Color.WHITE, Color(0.88, 0.88, 0.92, 0.8))

	var base_y := support_y if is_finite(support_y) else (y_low - 1.2)
	for frac: float in [0.45, 0.88]:
		var pz := lerpf(z0, z1, frac) if plus_z else lerpf(z1, z0, frac)
		var py := lerpf(y_low, y_high, frac) - 0.25
		if py > base_y + 0.3:
			for sx: float in [x0 + 0.25, x1 - 0.25]:
				_emit_box(&"slate", sx - 0.18, sx + 0.18, base_y, py, pz - 0.18, pz + 0.18, Color.WHITE, Color(0.8, 0.8, 0.88, 0.7), false)
	return s


## Low temple balustrade railing from p to q with lacquer posts and top rail.
func rail(p: Vector3, q: Vector3, h: float = 0.98, solid_on: bool = true) -> void:
	var d := Vector2(q.x - p.x, q.z - p.z)
	var L := d.length()
	if L < 0.05:
		return
	var yaw := atan2(d.x, d.y)
	var fwd3 := (q - p).normalized()
	var side3 := Vector3.UP.cross(fwd3).normalized()
	var up3 := side3.cross(fwd3).normalized()
	var xf_top := Transform3D(Basis(side3, up3, fwd3), (p + q) * 0.5 + Vector3(0.0, h - 0.06, 0.0))
	_emit_xf_box(&"timber", xf_top, Vector3(0.14, 0.12, L + 0.10), Color.WHITE, Color(0.9, 0.88, 0.92, 0.9))
	var xf_mid := Transform3D(Basis(side3, up3, fwd3), (p + q) * 0.5 + Vector3(0.0, h * 0.50, 0.0))
	_emit_xf_box(&"porcelain", xf_mid, Vector3(0.08, 0.08, L), Color.WHITE, Color(0.9, 0.88, 0.92, 0.9))
	var n := maxi(2, ceili(L / 2.6))
	for i in n + 1:
		var pt := p.lerp(q, float(i) / float(n))
		_emit_box(&"timber", pt.x - 0.08, pt.x + 0.08, pt.y - 0.04, pt.y + h + 0.10, pt.z - 0.08, pt.z + 0.08, Color.WHITE, Color(0.86, 0.84, 0.90, 0.8), false)
		_emit_box(&"brass", pt.x - 0.10, pt.x + 0.10, pt.y + h + 0.08, pt.y + h + 0.16, pt.z - 0.10, pt.z + 0.10, Color.WHITE, Color.WHITE, false)
	if not solid_on:
		return
	var n2 := maxi(1, ceili(absf(q.y - p.y) / 0.6))
	for i in n2:
		var a := p.lerp(q, float(i) / float(n2))
		var b := p.lerp(q, float(i + 1) / float(n2))
		world.add({
			"kind": "box",
			"cx": (a.x + b.x) * 0.5,
			"cz": (a.z + b.z) * 0.5,
			"hx": 0.08,
			"hz": L * 0.5 / float(n2),
			"yaw": yaw,
			"bottom": minf(a.y, b.y) - 0.35,
			"top": maxf(a.y, b.y) + h,
			"tag": "rail",
		})


## Lacquer-and-tile pagoda archway straddling x0..x1 at cz, standing on y_floor, clear height h.
func pagoda_arch(x0: float, x1: float, cz: float, y_floor: float, h: float = 5.4, with_lanterns: bool = true) -> void:
	var pw := 0.72
	box(&"timber", x0 - pw, x0, y_floor, y_floor + h, cz - 0.55, cz + 0.55)
	box(&"timber", x1, x1 + pw, y_floor, y_floor + h, cz - 0.55, cz + 0.55)
	# Porcelain column plinths
	box(&"porcelain", x0 - pw - 0.12, x0 + 0.12, y_floor, y_floor + 0.85, cz - 0.68, cz + 0.68)
	box(&"porcelain", x1 - 0.12, x1 + pw + 0.12, y_floor, y_floor + 0.85, cz - 0.68, cz + 0.68)
	# Tiered temple lintel & curved pagoda eave wings
	box(&"timber", x0 - pw - 0.8, x1 + pw + 0.8, y_floor + h, y_floor + h + 0.62, cz - 0.75, cz + 0.75)
	box(&"roof", x0 - pw - 1.5, x1 + pw + 1.5, y_floor + h + 0.62, y_floor + h + 1.15, cz - 1.15, cz + 1.15, {"solid": false})
	box(&"roof", x0 - pw - 0.3, x1 + pw + 0.3, y_floor + h + 1.15, y_floor + h + 1.58, cz - 0.78, cz + 0.78, {"solid": false})
	# Swept upturned wing tips
	for sx: float in [-1.0, 1.0]:
		var wx := (x0 - pw - 1.6) if sx < 0.0 else (x1 + pw + 1.6)
		var xf := Transform3D(Basis(Vector3.UP, 0.0) * Basis(Vector3.BACK, -sx * 0.35), Vector3(wx, y_floor + h + 1.08, cz))
		_emit_xf_box(&"roof", xf, Vector3(1.1, 0.36, 2.2), Color.WHITE, Color(0.86, 0.84, 0.90, 0.8))
	if with_lanterns:
		for lx: float in [x0 - pw * 0.5, x1 + pw * 0.5]:
			hanging_lantern(Vector3(lx, y_floor + h - 0.45, cz - 0.85))
			hanging_lantern(Vector3(lx, y_floor + h - 0.45, cz + 0.85))


func hanging_lantern(pos: Vector3) -> void:
	_emit_box(&"brass", pos.x - 0.05, pos.x + 0.05, pos.y + 0.25, pos.y + 0.65, pos.z - 0.05, pos.z + 0.05, Color.WHITE, Color.WHITE, false)
	_emit_box(&"timber", pos.x - 0.24, pos.x + 0.24, pos.y + 0.18, pos.y + 0.28, pos.z - 0.24, pos.z + 0.24, Color.WHITE, Color.WHITE, true)
	_emit_box(&"lantern", pos.x - 0.20, pos.x + 0.20, pos.y - 0.24, pos.y + 0.18, pos.z - 0.20, pos.z + 0.20, Color.WHITE, Color.WHITE, true)
	_emit_box(&"timber", pos.x - 0.22, pos.x + 0.22, pos.y - 0.32, pos.y - 0.24, pos.z - 0.22, pos.z + 0.22, Color.WHITE, Color.WHITE, true)


## Standing temple lantern post on island floor.
func lamp_post(parent: Node3D, pos: Vector3, with_light: bool = true) -> void:
	_emit_box(&"porcelain", pos.x - 0.32, pos.x + 0.32, pos.y, pos.y + 0.55, pos.z - 0.32, pos.z + 0.32, Color.WHITE, Color(0.88, 0.86, 0.92, 0.8), false)
	_emit_box(&"timber", pos.x - 0.14, pos.x + 0.14, pos.y + 0.55, pos.y + 3.15, pos.z - 0.14, pos.z + 0.14, Color.WHITE, Color(0.88, 0.86, 0.92, 0.8), false)
	_emit_box(&"lantern", pos.x - 0.26, pos.x + 0.26, pos.y + 3.15, pos.y + 3.70, pos.z - 0.26, pos.z + 0.26, Color.WHITE, Color.WHITE, true)
	_emit_box(&"roof", pos.x - 0.44, pos.x + 0.44, pos.y + 3.70, pos.y + 3.96, pos.z - 0.44, pos.z + 0.44, Color.WHITE, Color(0.9, 0.9, 0.95, 0.85), true)
	if with_light:
		var l := OmniLight3D.new()
		l.position = pos + Vector3(0.0, 3.5, 0.0)
		l.light_color = Color("ffc270")
		l.light_energy = 1.65
		l.omni_range = 15.0
		l.shadow_enabled = false
		parent.add_child(l)


## Swing pole hung beneath an ornate bamboo lantern-beam yoke (`world.poles`).
func pole_lantern(pos: Vector3, axis: String, half: float, support_y: float) -> void:
	world.poles.append({"x": pos.x, "y": pos.y, "z": pos.z, "axis": axis, "half": half, "r": 0.05})
	var is_x := (axis == "x")
	if is_x:
		_emit_box(&"brass", pos.x - half, pos.x + half, pos.y - 0.07, pos.y + 0.07, pos.z - 0.07, pos.z + 0.07, Color.WHITE, Color(0.9, 0.9, 0.9, 0.9), false)
		_emit_box(&"glow_gold", pos.x - half * 0.55, pos.x + half * 0.55, pos.y - 0.085, pos.y + 0.085, pos.z - 0.085, pos.z + 0.085, Color.WHITE, Color.WHITE, false)
	else:
		_emit_box(&"brass", pos.x - 0.07, pos.x + 0.07, pos.y - 0.07, pos.y + 0.07, pos.z - half, pos.z + half, Color.WHITE, Color(0.9, 0.9, 0.9, 0.9), false)
		_emit_box(&"glow_gold", pos.x - 0.085, pos.x + 0.085, pos.y - 0.085, pos.y + 0.085, pos.z - half * 0.55, pos.z + half * 0.55, Color.WHITE, Color.WHITE, false)
	var top_y := maxf(pos.y + 0.2, support_y)
	var bot_y := minf(pos.y, support_y)
	var going_up := support_y >= pos.y
	if is_x:
		_emit_box(&"timber", pos.x - half - 0.2, pos.x + half + 0.2, pos.y + 1.0 if going_up else pos.y - 0.16, pos.y + 1.38 if going_up else pos.y + 0.12, pos.z - 0.16, pos.z + 0.16, Color.WHITE, Color(0.85, 0.85, 0.9, 0.8), false)
		for sx: float in [-half, half]:
			_emit_box(&"timber", pos.x + sx - 0.10, pos.x + sx + 0.10, bot_y, top_y, pos.z - 0.10, pos.z + 0.10, Color.WHITE, Color(0.8, 0.8, 0.86, 0.75), false)
	else:
		_emit_box(&"timber", pos.x - 0.16, pos.x + 0.16, pos.y + 1.0 if going_up else pos.y - 0.16, pos.y + 1.38 if going_up else pos.y + 0.12, pos.z - half - 0.2, pos.z + half + 0.2, Color.WHITE, Color(0.85, 0.85, 0.9, 0.8), false)
		for sz: float in [-half, half]:
			_emit_box(&"timber", pos.x - 0.10, pos.x + 0.10, bot_y, top_y, pos.z + sz - 0.10, pos.z + sz + 0.10, Color.WHITE, Color(0.8, 0.8, 0.86, 0.75), false)


## Terracotta-and-jade wall-run ribbon along elevated temple side galleries.
func wall_run_ribbon(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, chevron_side: float = -1.0) -> World.Solid:
	var s := box(&"jade", x0, x1, y0, y1, z0, z1, {"tag": "wall_run"})
	box(&"roof", x0 - 0.08, x1 + 0.08, y1, y1 + 0.36, z0 - 0.1, z1 + 0.1, {"solid": false})
	var along_z := (z1 - z0) >= (x1 - x0)
	for frac: float in [0.35, 0.65]:
		var ry := lerpf(y0, y1, frac)
		if along_z:
			var fx0 := x0 - 0.06 if chevron_side < 0.0 else x1
			var fx1 := x0 if chevron_side < 0.0 else x1 + 0.06
			_emit_box(&"glow_gold", fx0, fx1, ry - 0.06, ry + 0.06, z0 + 0.25, z1 - 0.25, Color.WHITE, Color.WHITE, false)
		else:
			var fz0 := z0 - 0.06 if chevron_side < 0.0 else z1
			var fz1 := z0 if chevron_side < 0.0 else z1 + 0.06
			_emit_box(&"glow_gold", x0 + 0.25, x1 - 0.25, ry - 0.06, ry + 0.06, fz0, fz1, Color.WHITE, Color.WHITE, false)
	return s


## Climbable lacquered bamboo water ladder anchored to a pier lip (`world.add_ladder`).
func bamboo_ladder(foot: Vector3, face: Vector3, top: float) -> void:
	var f := Vector3(face.x, 0.0, face.z).normalized()
	world.add_ladder(foot, f, top, null, 0.34)
	var side := Vector3.UP.cross(f).normalized()
	var back := foot + f * 0.08
	for sx: float in [-0.32, 0.32]:
		var p := back + side * sx
		_emit_box(&"timber", p.x - 0.055, p.x + 0.055, foot.y, top + 0.25, p.z - 0.055, p.z + 0.055, Color.WHITE, Color(0.85, 0.85, 0.9, 0.8), false)
	var ry := foot.y + 0.35
	while ry < top - 0.1:
		var c := back + Vector3(0.0, ry - foot.y, 0.0)
		var xf := Transform3D(Basis(side, Vector3.UP, f), c)
		_emit_xf_box(&"brass", xf, Vector3(0.64, 0.05, 0.06), Color.WHITE, Color.WHITE)
		ry += 0.38


## Sculpted stepped sea-stack / temple island foundation plunging beneath the twilight sea.
func island_base(cx: float, cz: float, w: float, d: float, y_bot: float, y_top: float, seed: float = 0.0) -> void:
	for i in 3:
		var f := float(i) / 3.0
		var wi := w * (0.76 + 0.12 * (2 - i))
		var di := d * (0.76 + 0.12 * (2 - i))
		var ox := sin(seed + float(i) * 2.0) * 0.6
		var oz := cos(seed + float(i) * 1.5) * 0.6
		var y0 := lerpf(y_bot, y_top, f * 0.65)
		var y1 := lerpf(y_bot, y_top, 0.45 + f * 0.55)
		_emit_box(&"slate", cx + ox - wi * 0.5, cx + ox + wi * 0.5, y0, y1, cz + oz - di * 0.5, cz + oz + di * 0.5, Color.WHITE, Color(0.75, 0.72, 0.84, 0.55), false)


func flush(parent: Node3D) -> void:
	for k: StringName in parts:
		var p: Part = parts[k]
		if p.idx.is_empty():
			continue
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = p.pos
		arr[Mesh.ARRAY_NORMAL] = p.nrm
		arr[Mesh.ARRAY_TEX_UV] = p.uv
		arr[Mesh.ARRAY_COLOR] = p.col
		arr[Mesh.ARRAY_INDEX] = p.idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.name = "Batch_" + String(k)
		mi.mesh = mesh
		mi.material_override = look.mats.get(k)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k in [&"slate", &"porcelain", &"roof", &"jade", &"timber", &"basalt"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
	parts.clear()


func _emit_box(mat_key: StringName, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, c_top: Color, c_bot: Color, unit_uv: bool) -> void:
	var xf := Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5))
	_emit_xf_box(mat_key, xf, Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0)), c_top, c_bot, unit_uv)


func _emit_xf_box(mat_key: StringName, xf: Transform3D, size: Vector3, c_top: Color, c_bot: Color, unit_uv: bool = false) -> void:
	var p := _part(mat_key)
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var corners: Array[Vector3] = [
		xf * Vector3(-hx, -hy, -hz), xf * Vector3(hx, -hy, -hz), xf * Vector3(hx, hy, -hz), xf * Vector3(-hx, hy, -hz),
		xf * Vector3(-hx, -hy, hz), xf * Vector3(hx, -hy, hz), xf * Vector3(hx, hy, hz), xf * Vector3(-hx, hy, hz),
	]
	var cs: Array[Color] = [c_bot, c_bot, c_top, c_top, c_bot, c_bot, c_top, c_top]
	var b := xf.basis
	var defs: Array = [
		[3, 2, 6, 7, (b * Vector3.UP).normalized(), size.x, size.z],
		[4, 5, 1, 0, (b * Vector3.DOWN).normalized(), size.x, size.z],
		[7, 6, 5, 4, (b * Vector3.BACK).normalized(), size.x, size.y],
		[2, 3, 0, 1, (b * Vector3.FORWARD).normalized(), size.x, size.y],
		[6, 2, 1, 5, (b * Vector3.RIGHT).normalized(), size.z, size.y],
		[3, 7, 4, 0, (b * Vector3.LEFT).normalized(), size.z, size.y],
	]
	for d: Array in defs:
		var i0: int = d[0]
		var i1: int = d[1]
		var i2: int = d[2]
		var i3: int = d[3]
		var uw := 1.0 if unit_uv else float(d[5])
		var uh := 1.0 if unit_uv else float(d[6])
		p.quad(
			corners[i0], corners[i1], corners[i2], corners[i3], d[4],
			Vector2(0.0, 0.0), Vector2(uw, 0.0), Vector2(uw, uh), Vector2(0.0, uh),
			cs[i0], cs[i1], cs[i2], cs[i3]
		)
