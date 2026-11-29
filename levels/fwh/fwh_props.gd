class_name FwhProps
extends RefCounted
## FOINT WAREHOUSE: small props, each an object of its own (CLAUDE.md), placed from a room's list: delete or change a line and restart, nothing to bake. Their models are tools/fwh/art_props.py's; copies of
## one model share a MultiMesh and are lit by the room's live lamps, with a soft dark patch under each.
##   a line: [model, x, y, z, degrees turned, height (0: the model's own)]

## Each model's size, w h d: its collider. Nothing here: no collider.
const SIZE := {"crate_cream": Vector3(1.5, 1.5, 1.5), "crate_teal": Vector3(1.5, 1.5, 1.5), "crate_red": Vector3(1.5, 1.5, 1.5), "crate_cream_s": Vector3(1.5, 1.5, 1.3), "crate_teal_s": Vector3(1.5, 1.5, 1.3), "crate_red_s": Vector3(1.5, 1.5, 1.3),
	"bin_yellow": Vector3(2.8, 2.4, 2.8), "bin_teal": Vector3(2.8, 2.4, 2.8), "bin_orange": Vector3(2.8, 2.4, 2.8),
	"wrapper": Vector3(3.8, 3.4, 3.6), "rack": Vector3(3.8, 3.4, 1.6), "locker_teal": Vector3(0.8, 2.2, 0.73), "locker_slate": Vector3(0.8, 2.2, 0.73), "locker_red": Vector3(0.8, 2.2, 0.73), "desk": Vector3(1.0, 0.72, 1.0),
	"cont_red": Vector3(7.0, 3.0, 3.0), "cont_teal": Vector3(7.0, 3.0, 3.0), "cont_cream": Vector3(7.0, 3.0, 3.0), "cont_orange": Vector3(7.0, 3.0, 3.0), "vent_teal": Vector3(0.9, 1.3, 0.9), "vent_slate": Vector3(1.0, 1.0, 1.0), "vent_orange": Vector3(0.8, 0.9, 0.8),
	"bale_a": Vector3(1.6, 1.2, 1.2), "bale_b": Vector3(1.5, 1.2, 1.5), "barrel_teal": Vector3(0.8, 1.15, 0.8), "barrel_navy": Vector3(0.8, 1.15, 0.8), "barrel_olive": Vector3(0.8, 1.15, 0.8),
	"tank": Vector3(2.6, 4.6, 2.6), "barrier": Vector3(3.2, 1.25, 0.9), "console": Vector3(1.8, 1.3, 0.9), "flood": Vector3(1.0, 11.0, 1.0),
	"fm_perch": Vector3(4.0, 2.6, 4.0), "fm_step": Vector3(3.0, 1.3, 3.0)}
## The dark patch under it, where it is not its size.
const PATCH := {"arch": Vector2.ZERO, "scanner": Vector2.ZERO, "carpet": Vector2.ZERO}


static func build(lv: FwhLevel, section: Node3D, zone: String, list: Array) -> void:
	var node := Node3D.new()
	node.name = "Props"
	section.add_child(node)
	lv.art.props[zone] = node      # (seen when the room is)
	var by := {}
	var patches: Array[Transform3D] = []
	for p: Array in list:
		var nm: String = p[0]
		var at := Vector3(float(p[1]), float(p[2]), float(p[3]))
		var yaw := deg_to_rad(float(p[4]))
		var sz: Vector3 = SIZE.get(nm, Vector3.ZERO)
		var k := 1.0 if float(p[5]) <= 0.0 or sz.y <= 0.0 else float(p[5]) / sz.y
		if not by.has(nm):
			by[nm] = []
		(by[nm] as Array).append(Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(1.0, k, 1.0)), at))
		if sz.x > 0.0:
			lv.world.add({"kind": "box", "cx": at.x, "cz": at.z, "hx": sz.x * 0.5, "hz": sz.z * 0.5, "yaw": yaw, "bottom": at.y, "top": at.y + sz.y * k, "tag": "container" if nm.begins_with("cont_") else "cover"})
		var q: Vector2 = PATCH.get(nm, Vector2(2.0, 1.2) if nm.begins_with("poster") else Vector2(sz.x, sz.z) * (1.2 if sz.x > 5.0 else 1.5))
		if q.x > 0.0:
			patches.append(Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(q.x, 1.0, q.y)), at + Vector3(0.0, 0.012, 0.0)))
	for nm: String in by:
		var xs: Array = by[nm]
		var mm := lv.art.many(nm, xs.size(), node)
		for i in xs.size():
			mm.set_instance_transform(i, xs[i])
	_patches(patches, node)


static func _patches(list: Array[Transform3D], node: Node3D) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.75))
	g.set_color(1, Color(0, 0, 0, 0))
	g.add_point(0.5, Color(0, 0, 0, 0.6))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = t
	var pl := PlaneMesh.new()
	pl.size = Vector2.ONE
	pl.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = pl
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "prop_patches"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
