class_name SrKit
extends RefCounted
## SCHLEEDTECH RANGE 09 geometry & collider builder: gathers faces per material into batched ArrayMeshes
## (keeping draw calls minimal) while emitting matching World solids. Supports beveled slabs, stepped canyon
## cliffs, steel gantries, grounded rail trusses, sign billboards, CRT kiosks, and UV-mapped crates.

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
		# Winding order check so faces point outward along n (Godot front faces are clockwise)
		if (c - a).cross(b - a).dot(n) >= 0.0:
			idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
		else:
			idx.append_array([base, base + 2, base + 1, base, base + 3, base + 2])


var world: World
var look: SrLook
var parts: Dictionary = {}


func _init(p_world: World, p_look: SrLook) -> void:
	world = p_world
	look = p_look


func _part(mat_key: StringName) -> Part:
	var p: Part = parts.get(mat_key)
	if p == null:
		p = Part.new()
		parts[mat_key] = p
	return p


## Build an axis-aligned solid + UV-mapped visual box [x0..x1, y0..y1, z0..z1] with optional vertical vertex AO.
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
		var c_top: Color = o.get("c_top", Color(1.0, 1.0, 1.0, 1.0))
		var c_bot: Color = o.get("c_bot", Color(0.95, 0.92, 0.90, float(o.get("ao_bot", 0.72))))
		var unit_uv := bool(o.get("unit_uv", false))
		_emit_box(mat_key, x0, x1, y0, y1, z0, z1, c_top, c_bot, unit_uv, float(o.get("uv_y_off", 0.0)))
	return solid


func slab(mat_key: StringName, x0: float, x1: float, z0: float, z1: float, top: float, thick: float = 0.8, o: Dictionary = {}) -> World.Solid:
	var s := box(mat_key, x0, x1, top - thick, top, z0, z1, o)
	if o.get("bevel", true) and x1 - x0 >= 3.0 and z1 - z0 >= 3.0:
		# Subtle dark steel skirt fascia along the rim so decks read chunky and authored
		var rim_mat: StringName = o.get("rim", &"trim")
		var rim_h := minf(0.42, thick * 0.55)
		_emit_box(rim_mat, x0 - 0.06, x1 + 0.06, top - rim_h, top, z0 - 0.06, z0 + 0.06, Color.WHITE, Color(0.9, 0.9, 0.9, 0.82), false, 3.5)
		_emit_box(rim_mat, x0 - 0.06, x1 + 0.06, top - rim_h, top, z1 - 0.06, z1 + 0.06, Color.WHITE, Color(0.9, 0.9, 0.9, 0.82), false, 3.5)
		_emit_box(rim_mat, x0 - 0.06, x0 + 0.06, top - rim_h, top, z0, z1, Color.WHITE, Color(0.9, 0.9, 0.9, 0.82), false, 3.5)
		_emit_box(rim_mat, x1 - 0.06, x1 + 0.06, top - rim_h, top, z0, z1, Color.WHITE, Color(0.9, 0.9, 0.9, 0.82), false, 3.5)
	return s


## Invisible collider guard (e.g. alcove back walls, safety walls, ceiling blocks).
func guard(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, tag: String = "guard") -> World.Solid:
	return box(&"metal_dark", x0, x1, y0, y1, z0, z1, {"art": false, "tag": tag})


## Sloped ramp rising from y_low to y_high toward `dir` ("+z", "-z", "+x", "-x").
func ramp(mat_key: StringName, x0: float, x1: float, z0: float, z1: float, y_low: float, y_high: float, dir: String, thick: float = 0.8, o: Dictionary = {}) -> World.Solid:
	var d := Vector3(0, 0, 1) if dir == "+z" else (Vector3(0, 0, -1) if dir == "-z" else (Vector3(1, 0, 0) if dir == "+x" else Vector3(-1, 0, 0)))
	var along_z := absf(d.z) > 0.5
	var run := (z1 - z0) if along_z else (x1 - x0)
	var wide := (x1 - x0) if along_z else (z1 - z0)
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var slope := atan2(y_high - y_low, run)
	var fw := (d * cos(slope) + Vector3.UP * sin(slope)).normalized()
	var side := Vector3(d.z, 0.0, -d.x)
	var up := fw.cross(side).normalized()
	if up.y < 0.0:
		up = -up
	var L := sqrt(run * run + (y_high - y_low) * (y_high - y_low))
	var xf := Transform3D(Basis(up.cross(fw), up, fw), Vector3(cx, (y_low + y_high) * 0.5, cz) - up * (thick * 0.5))
	_emit_xf_box(mat_key, xf, Vector3(wide, thick, L), Color.WHITE, Color(0.9, 0.9, 0.9, 0.78))
	return world.add({
		"kind": "ramp",
		"cx": cx,
		"cz": cz,
		"hx": wide * 0.5,
		"hz": run * 0.5,
		"yaw": atan2(d.x, d.z),
		"bottom": y_low - thick,
		"top": y_high,
		"top_low": y_low,
		"tag": String(o.get("tag", mat_key)),
	})


## Connected industrial staircase: smooth walkable/AI ramp collider + bolted stepped treads,
## amber step nosing strips, crimson stringers, and solid under-truss columns down to y_low - support_depth.
func staircase(x0: float, x1: float, z0: float, z1: float, y_low: float, y_high: float, dir: String, support_y: float = -INF) -> World.Solid:
	var s := ramp(&"metal_dark", x0, x1, z0, z1, y_low - 0.14, y_high - 0.14, dir, 0.55, {"tag": "stair"})
	# Keep collision top exact from y_low to y_high so feet sit flush on upper and lower decks
	s.set_span(y_low - 0.8, y_high, y_low)

	var n := maxi(6, roundi(absf(y_high - y_low) / 0.30))
	var plus_z := (dir == "+z")
	for i in n:
		var u0 := float(i) / float(n)
		var u1 := float(i + 1) / float(n)
		var sz0 := lerpf(z0, z1, u0) if plus_z else lerpf(z1, z0, u1)
		var sz1 := lerpf(z0, z1, u1) if plus_z else lerpf(z1, z0, u0)
		var y_step_top := lerpf(y_low, y_high, u1) - 0.04
		var y_step_bot := maxf(y_low - 0.45, lerpf(y_low, y_high, u0) - 0.35)
		_emit_box(&"deck", x0 + 0.08, x1 - 0.08, y_step_bot, y_step_top, sz0, sz1, Color.WHITE, Color(0.88, 0.88, 0.88, 0.78), false, 0.0)
		var nz0 := sz1 - 0.12 if plus_z else sz0
		var nz1 := sz1 if plus_z else sz0 + 0.12
		_emit_box(&"trim", x0 + 0.06, x1 - 0.06, y_step_top - 0.06, y_step_top + 0.01, nz0, nz1, Color.WHITE, Color(0.9, 0.9, 0.9, 0.9), false, 0.0)

	# Crimson structural side stringer beams hugging both edges from top deck to bottom deck
	var d := Vector3(0, 0, 1) if plus_z else Vector3(0, 0, -1)
	var run := z1 - z0
	var slope := atan2(y_high - y_low, run)
	var fw := (d * cos(slope) + Vector3.UP * sin(slope)).normalized()
	var side := Vector3(d.z, 0.0, -d.x)
	var up := fw.cross(side).normalized()
	if up.y < 0.0:
		up = -up
	var L := sqrt(run * run + (y_high - y_low) * (y_high - y_low))
	for sx: float in [x0 + 0.08, x1 - 0.08]:
		var xf := Transform3D(Basis(up.cross(fw), up, fw), Vector3(sx, (y_low + y_high) * 0.5 - 0.18, (z0 + z1) * 0.5))
		_emit_xf_box(&"crimson", xf, Vector3(0.18, 0.46, L + 0.2), Color.WHITE, Color(0.88, 0.88, 0.88, 0.8))

	# Vertical steel support legs beneath high & mid span
	var base_y := support_y if is_finite(support_y) else (y_low - 1.2)
	for frac: float in [0.45, 0.88]:
		var pz := lerpf(z0, z1, frac) if plus_z else lerpf(z1, z0, frac)
		var py := lerpf(y_low, y_high, frac) - 0.25
		if py > base_y + 0.3:
			for sx: float in [x0 + 0.25, x1 - 0.25]:
				_emit_box(&"metal_dark", sx - 0.16, sx + 0.16, base_y, py, pz - 0.16, pz + 0.16, Color.WHITE, Color(0.8, 0.8, 0.8, 0.7), false, 0.0)
	return s


## Kinetic Launch Pad hardware base on deck `pos.y` (top sit +0.16m flush so player walks/steps straight onto it).
func pad_base(pos: Vector3, radius: float = 1.45) -> World.Solid:
	_emit_box(&"metal_dark", pos.x - radius, pos.x + radius, pos.y - 0.06, pos.y + 0.10, pos.z - radius, pos.z + radius, Color.WHITE, Color(0.85, 0.85, 0.85, 0.75), false, 0.0)
	_emit_box(&"crimson", pos.x - radius * 0.82, pos.x + radius * 0.82, pos.y + 0.08, pos.y + 0.17, pos.z - radius * 0.82, pos.z + radius * 0.82, Color.WHITE, Color(0.9, 0.9, 0.9, 0.85), false, 0.0)
	_emit_box(&"glow_amber", pos.x - radius * 0.55, pos.x + radius * 0.55, pos.y + 0.15, pos.y + 0.19, pos.z - radius * 0.55, pos.z + radius * 0.55, Color.WHITE, Color.WHITE, false, 0.0)
	return world.add({"kind": "box", "cx": pos.x, "cz": pos.z, "hx": radius, "hz": radius, "bottom": pos.y - 0.2, "top": pos.y + 0.18, "tag": "launch_pad"})


## Overhead horizontal swing bar registered in `world.poles`, visibly slung from an overhead truss or support stanchion.
func pole_truss(pos: Vector3, axis: String, half: float, support_y: float) -> void:
	world.poles.append({"x": pos.x, "y": pos.y, "z": pos.z, "axis": axis, "half": half, "r": 0.05})
	var is_x := (axis == "x")
	# Main crossbar + glowing amber grip sleeve
	if is_x:
		_emit_box(&"rail_steel", pos.x - half, pos.x + half, pos.y - 0.07, pos.y + 0.07, pos.z - 0.07, pos.z + 0.07, Color.WHITE, Color(0.9, 0.9, 0.9, 0.9), false, 0.0)
		_emit_box(&"glow_amber", pos.x - half * 0.55, pos.x + half * 0.55, pos.y - 0.085, pos.y + 0.085, pos.z - 0.085, pos.z + 0.085, Color.WHITE, Color.WHITE, false, 0.0)
	else:
		_emit_box(&"rail_steel", pos.x - 0.07, pos.x + 0.07, pos.y - 0.07, pos.y + 0.07, pos.z - half, pos.z + half, Color.WHITE, Color(0.9, 0.9, 0.9, 0.9), false, 0.0)
		_emit_box(&"glow_amber", pos.x - 0.085, pos.x + 0.085, pos.y - 0.085, pos.y + 0.085, pos.z - half * 0.55, pos.z + half * 0.55, Color.WHITE, Color.WHITE, false, 0.0)
	# Overhead crimson yoke + hanger rods anchored cleanly to `support_y` (above if hangar truss, below if stanchion)
	var top_y := maxf(pos.y + 0.2, support_y)
	var bot_y := minf(pos.y, support_y)
	var going_up := support_y >= pos.y
	if is_x:
		_emit_box(&"crimson", pos.x - half - 0.16, pos.x + half + 0.16, pos.y + 1.1 if going_up else pos.y - 0.16, pos.y + 1.45 if going_up else pos.y + 0.12, pos.z - 0.18, pos.z + 0.18, Color.WHITE, Color(0.85, 0.85, 0.85, 0.8), false, 0.0)
		for sx: float in [-half, half]:
			_emit_box(&"metal_dark", pos.x + sx - 0.10, pos.x + sx + 0.10, bot_y, top_y, pos.z - 0.10, pos.z + 0.10, Color.WHITE, Color(0.8, 0.8, 0.8, 0.75), false, 0.0)
	else:
		_emit_box(&"crimson", pos.x - 0.18, pos.x + 0.18, pos.y + 1.1 if going_up else pos.y - 0.16, pos.y + 1.45 if going_up else pos.y + 0.12, pos.z - half - 0.16, pos.z + half + 0.16, Color.WHITE, Color(0.85, 0.85, 0.85, 0.8), false, 0.0)
		for sz: float in [-half, half]:
			_emit_box(&"metal_dark", pos.x - 0.10, pos.x + 0.10, bot_y, top_y, pos.z + sz - 0.10, pos.z + sz + 0.10, Color.WHITE, Color(0.8, 0.8, 0.8, 0.75), false, 0.0)


## Vertical SchleedTech wall-run track billboard with 3 crisp horizontal amber rail indicators.
func wall_run_plate(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, chevron_side: float = -1.0) -> World.Solid:
	var s := box(&"wall", x0, x1, y0, y1, z0, z1, {"tag": "wall_run"})
	box(&"crimson", x0 - 0.06, x1 + 0.06, y1, y1 + 0.35, z0 - 0.1, z1 + 0.1, {"solid": false})
	var along_z := (z1 - z0) >= (x1 - x0)
	for frac: float in [0.30, 0.50, 0.70]:
		var ry := lerpf(y0, y1, frac)
		if along_z:
			var fx0 := x0 - 0.08 if chevron_side < 0.0 else x1
			var fx1 := x0 if chevron_side < 0.0 else x1 + 0.08
			_emit_box(&"glow_amber", fx0, fx1, ry - 0.07, ry + 0.07, z0 + 0.25, z1 - 0.25, Color.WHITE, Color.WHITE, false, 0.0)
		else:
			var fz0 := z0 - 0.08 if chevron_side < 0.0 else z1
			var fz1 := z0 if chevron_side < 0.0 else z1 + 0.08
			_emit_box(&"glow_amber", x0 + 0.25, x1 - 0.25, ry - 0.07, ry + 0.07, fz0, fz1, Color.WHITE, Color.WHITE, false, 0.0)
	return s


## Facing wall-jump kick chimney with crimson trim bars and registered AABB in `world.kick_zones`.
func kick_chimney(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, floor_y: float = -28.0) -> void:
	# West wall (outer X = x0 - 0.5..x0) & East wall (X = x1..x1 + 0.5)
	box(&"crimson", x0 - 0.55, x0, minf(y0, floor_y), y1, z0, z1, {"tag": "kick_wall"})
	box(&"wall", x1, x1 + 0.55, minf(y0, floor_y), y1, z0, z1, {"tag": "kick_wall"})
	# Glowing horizontal kick-grip bars every 1.1 m so the climb rhythm reads clearly
	var ky := y0 + 0.9
	while ky < y1 - 0.4:
		_emit_box(&"glow_amber", x0, x0 + 0.07, ky - 0.06, ky + 0.06, z0 + 0.2, z1 - 0.2, Color.WHITE, Color.WHITE, false, 0.0)
		_emit_box(&"glow_amber", x1 - 0.07, x1, ky - 0.06, ky + 0.06, z0 + 0.2, z1 - 0.2, Color.WHITE, Color.WHITE, false, 0.0)
		ky += 1.15
	world.kick_zones.append(AABB(Vector3(x0 - 0.7, y0 - 0.5, z0 - 0.4), Vector3((x1 - x0) + 1.4, (y1 - y0) + 1.5, (z1 - z0) + 0.8)))


## Safety railing from p to q, height h, with chunky posts and mid-bar.
func rail(p: Vector3, q: Vector3, h: float = 1.05, solid_on: bool = true) -> void:
	var d := Vector2(q.x - p.x, q.z - p.z)
	var L := d.length()
	if L < 0.05:
		return
	var yaw := atan2(d.x, d.y)
	var fwd3 := (q - p).normalized()
	var side3 := Vector3.UP.cross(fwd3).normalized()
	var up3 := side3.cross(fwd3).normalized()
	var xf_top := Transform3D(Basis(side3, up3, fwd3), (p + q) * 0.5 + Vector3(0.0, h - 0.06, 0.0))
	_emit_xf_box(&"crimson", xf_top, Vector3(0.11, 0.11, L + 0.08), Color.WHITE, Color(0.85, 0.85, 0.85, 0.9))
	var xf_mid := Transform3D(Basis(side3, up3, fwd3), (p + q) * 0.5 + Vector3(0.0, h * 0.52, 0.0))
	_emit_xf_box(&"metal_dark", xf_mid, Vector3(0.07, 0.07, L), Color.WHITE, Color(0.85, 0.85, 0.85, 0.9))
	var n := maxi(2, ceili(L / 2.6))
	for i in n + 1:
		var pt := p.lerp(q, float(i) / float(n))
		_emit_box(&"metal_dark", pt.x - 0.06, pt.x + 0.06, pt.y - 0.05, pt.y + h, pt.z - 0.06, pt.z + 0.06, Color.WHITE, Color(0.85, 0.85, 0.85, 0.8), false, 0.0)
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
			"hx": 0.07,
			"hz": L * 0.5 / float(n2),
			"yaw": yaw,
			"bottom": minf(a.y, b.y) - 0.35,
			"top": maxf(a.y, b.y) + h,
			"tag": "rail",
		})


## Stepped terracotta canyon cliff mass (multiple layered rock benches for PS2 Ratchet silhouette).
func cliff_mass(cx: float, cz: float, w: float, d: float, y_base: float, y_top: float, seed: float = 0.0, solid_on: bool = true, mat_key: StringName = &"canyon") -> void:
	var h := y_top - y_base
	var tiers := 3
	for i in tiers:
		var f := float(i) / float(tiers)
		var w_i := w * (1.0 - f * 0.30)
		var d_i := d * (1.0 - f * 0.24)
		var ox := sin(seed + float(i) * 2.1) * w * 0.05
		var oz := cos(seed + float(i) * 1.7) * d * 0.05
		var y0 := y_base + h * (float(i) / float(tiers)) * 0.88
		var y1 := y_base + h * (float(i + 1) / float(tiers))
		var x0 := cx + ox - w_i * 0.5
		var x1 := cx + ox + w_i * 0.5
		var z0 := cz + oz - d_i * 0.5
		var z1 := cz + oz + d_i * 0.5
		box(mat_key, x0, x1, y0, y1, z0, z1, {"solid": solid_on and i < 2, "ao_bot": 0.52 if i == 0 else 0.72, "c_top": Color(1.04, 0.99, 0.96, 1.0)})


## SchleedTech heavy steel gantry arch straddling x0..x1 at cz, standing on y_floor, clear height h.
func arch(x0: float, x1: float, cz: float, y_floor: float, h: float = 4.6, with_emitters: bool = true) -> void:
	var pw := 0.72
	# Left & right armored columns with crimson caps
	box(&"wall", x0 - pw, x0, y_floor, y_floor + h, cz - 0.65, cz + 0.65)
	box(&"wall", x1, x1 + pw, y_floor, y_floor + h, cz - 0.65, cz + 0.65)
	box(&"crimson", x0 - pw - 0.08, x0 + 0.08, y_floor + h - 0.9, y_floor + h + 0.4, cz - 0.75, cz + 0.75)
	box(&"crimson", x1 - 0.08, x1 + pw + 0.08, y_floor + h - 0.9, y_floor + h + 0.4, cz - 0.75, cz + 0.75)
	# Overhead lintel beam with hazard strip
	box(&"trim", x0 - pw, x1 + pw, y_floor + h, y_floor + h + 0.85, cz - 0.72, cz + 0.72, {"uv_y_off": 0.0})
	box(&"crimson", x0 - 0.2, x1 + 0.2, y_floor + h + 0.85, y_floor + h + 1.35, cz - 0.5, cz + 0.5, {"solid": false})
	if with_emitters:
		_emit_box(&"glow_amber", x0 + 0.0, x0 + 0.22, y_floor + 0.3, y_floor + h - 0.2, cz - 0.16, cz + 0.16, Color.WHITE, Color.WHITE, false, 0.0)
		_emit_box(&"glow_amber", x1 - 0.22, x1 - 0.0, y_floor + 0.3, y_floor + h - 0.2, cz - 0.16, cz + 0.16, Color.WHITE, Color.WHITE, false, 0.0)


## Grounded steel I-beam rail + cliffside support buttress.
func rail_beam(p: Vector3, q: Vector3, support_y: float) -> void:
	var d := q - p
	var L := d.length()
	if L < 0.1:
		return
	var fwd := d.normalized()
	var side := Vector3.UP.cross(fwd).normalized()
	var up := side.cross(fwd).normalized()
	var xf := Transform3D(Basis(side, up, fwd), (p + q) * 0.5)
	_emit_xf_box(&"rail_steel", xf, Vector3(0.44, 0.34, L), Color.WHITE, Color(0.85, 0.85, 0.85, 0.8))
	_emit_xf_box(&"crimson", Transform3D(Basis(side, up, fwd), (p + q) * 0.5 - Vector3(0, 0.22, 0)), Vector3(0.28, 0.18, L), Color.WHITE, Color(0.8, 0.8, 0.8, 0.75))
	# Support pylons at both ends + midpoint down to rock/abyss
	for u: float in [0.1, 0.5, 0.9]:
		var pt := p.lerp(q, u)
		_emit_box(&"metal_dark", pt.x - 0.26, pt.x + 0.26, support_y, pt.y - 0.18, pt.z - 0.26, pt.z + 0.26, Color.WHITE, Color(0.8, 0.8, 0.8, 0.6), false, 0.0)


## Framed steel billboard sign facing `yaw` (0 = +Z, PI = -Z, PI/2 = +X).
func sign_board(mat_key: StringName, pos: Vector3, yaw: float, width: float = 4.0, height: float = 2.0, on_posts: bool = true) -> void:
	var b := Basis(Vector3.UP, yaw)
	var center := pos + Vector3(0.0, (1.4 + height * 0.5) if on_posts else 0.0, 0.0)
	if on_posts:
		for sx: float in [-width * 0.36, width * 0.36]:
			var post_xf := Transform3D(b, pos + b * Vector3(sx, 0.7 + height * 0.5, -0.14))
			_emit_xf_box(&"metal_dark", post_xf, Vector3(0.20, 1.4 + height, 0.20), Color.WHITE, Color(0.8, 0.8, 0.8, 0.7))
		world.add({"kind": "box", "cx": pos.x, "cz": pos.z, "hx": width * 0.48, "hz": 0.28, "yaw": yaw, "bottom": pos.y, "top": pos.y + 1.4 + height, "tag": "sign"})
	# Steel backing frame
	_emit_xf_box(&"crimson", Transform3D(b, center - b * Vector3(0.0, 0.0, 0.08)), Vector3(width + 0.22, height + 0.22, 0.14), Color.WHITE, Color(0.85, 0.85, 0.85, 0.85))
	# Front & back painted quad faces (0..1 UV)
	var hw := width * 0.5
	var hh := height * 0.5
	var n := (b * Vector3.BACK).normalized()
	var zoff := b * Vector3(0.0, 0.0, 0.01)
	var p_tl := center + b * Vector3(-hw, hh, 0.0) + zoff
	var p_tr := center + b * Vector3(hw, hh, 0.0) + zoff
	var p_br := center + b * Vector3(hw, -hh, 0.0) + zoff
	var p_bl := center + b * Vector3(-hw, -hh, 0.0) + zoff
	_part(mat_key).quad(p_tl, p_tr, p_br, p_bl, n, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE)


## UV-mapped crate [cx, y_floor, cz] with optional yaw.
func crate(cx: float, y_floor: float, cz: float, size: Vector3 = Vector3(1.5, 1.5, 1.5), yaw: float = 0.0) -> World.Solid:
	var b := Basis(Vector3.UP, yaw)
	var xf := Transform3D(b, Vector3(cx, y_floor + size.y * 0.5, cz))
	_emit_xf_box(&"crate", xf, size, Color.WHITE, Color(0.92, 0.90, 0.88, 0.78), true)
	return world.add({"kind": "box", "cx": cx, "cz": cz, "hx": size.x * 0.5, "hz": size.z * 0.5, "yaw": yaw, "bottom": y_floor, "top": y_floor + size.y, "tag": "crate"})


## Phosphor-green SchleedTech CRT telemetry kiosk on floor `pos`, facing `yaw`.
func crt_kiosk(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	_emit_xf_box(&"metal_dark", Transform3D(b, pos + Vector3(0.0, 0.55, 0.0)), Vector3(1.15, 1.10, 0.82), Color.WHITE, Color(0.85, 0.85, 0.85, 0.72))
	_emit_xf_box(&"crimson", Transform3D(b, pos + Vector3(0.0, 1.38, -0.06)), Vector3(1.10, 0.88, 0.74), Color.WHITE, Color(0.9, 0.9, 0.9, 0.85))
	world.add({"kind": "box", "cx": pos.x, "cz": pos.z, "hx": 0.6, "hz": 0.45, "yaw": yaw, "bottom": pos.y, "top": pos.y + 1.85, "tag": "kiosk"})
	# CRT glass screen face on front
	var sc := pos + b * Vector3(0.0, 1.38, 0.32)
	var n := (b * Vector3.BACK).normalized()
	_part(&"crt").quad(
		sc + b * Vector3(-0.42, 0.34, 0.0),
		sc + b * Vector3(0.42, 0.34, 0.0),
		sc + b * Vector3(0.42, -0.34, 0.0),
		sc + b * Vector3(-0.42, -0.34, 0.0),
		n, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1),
		Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE
	)
	var l := OmniLight3D.new()
	l.position = pos + b * Vector3(0.0, 1.5, 0.8)
	l.light_color = SrLook.CRT_GREEN
	l.light_energy = 1.4
	l.omni_range = 6.5
	l.shadow_enabled = false
	parent.add_child(l)


## Commit all accumulated parts as minimal batched MeshInstance3D nodes under `parent`.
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
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k in [&"canyon", &"deck", &"wall", &"crimson", &"crate", &"metal_dark"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
	parts.clear()


func _emit_box(mat_key: StringName, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, c_top: Color, c_bot: Color, unit_uv: bool, uv_y_off: float) -> void:
	var xf := Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5))
	_emit_xf_box(mat_key, xf, Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0)), c_top, c_bot, unit_uv, uv_y_off)


func _emit_xf_box(mat_key: StringName, xf: Transform3D, size: Vector3, c_top: Color, c_bot: Color, unit_uv: bool = false, uv_y_off: float = 0.0) -> void:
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
	# Faces: +Y, -Y, +Z, -Z, +X, -X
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
			Vector2(0.0, uv_y_off), Vector2(uw, uv_y_off), Vector2(uw, uv_y_off + uh), Vector2(0.0, uv_y_off + uh),
			cs[i0], cs[i1], cs[i2], cs[i3]
		)
