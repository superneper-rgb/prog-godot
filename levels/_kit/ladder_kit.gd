class_name LadderKit
extends RefCounted
## LADDER (kit, new in the Godot port 2026-11-22): a climbable ladder in one call. It registers the World ladder the player climbs (player.gd _ladder_step)
## and draws two rails and the rungs as one mesh under the level's node, so a level never builds its own copy. foot is the rung face's centre at the
## bottom, f the way a climber faces (into the rungs), top the lip he climbs over onto. head: a leant ladder's top-rail centre (default: upright, the
## rails running on 0.9 m past the lip as fixed ladders do). Rungs every 0.3 m, the spacing the climb's rhythm assumes.

const RUNG := 0.3

static var _mats: Dictionary = {}      # colour -> one shared material


static func make(parent: Node3D, w: World, foot: Vector3, f: Vector3, top: float, head: Variant = null, half: float = 0.3, col: Color = Color(0.42, 0.4, 0.37)) -> World.Ladder:
	var L := w.add_ladder(foot, f, top, head, half)
	var fd := Vector3(L.fx, 0.0, L.fz)
	var hd: Vector3 = head if head is Vector3 else Vector3(foot.x, top + 0.9, foot.z)
	var side := Vector3(-L.fz, 0.0, L.fx) * half
	var back := fd * 0.03                        # the rails sit just behind the rung face
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		_bar(st, foot + side * s + back, hd + side * s + back, 0.05, 0.07, fd)
	var rise := hd.y - foot.y
	var y := RUNG
	while y < rise - 0.05:
		var c := foot.lerp(hd, y / rise)
		_bar(st, c - side, c + side, 0.035, 0.035, fd)
		y += RUNG
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Ladder"
	mi.mesh = st.commit()
	mi.material_override = _mat(col)
	parent.add_child(mi)
	return L


static func _mat(col: Color) -> StandardMaterial3D:
	var k := col.to_html()
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.metallic = 0.65
		m.roughness = 0.45
		_mats[k] = m
	return _mats[k]


## a square-ish bar from a to b, w wide (across f) and d deep (along f)
static func _bar(st: SurfaceTool, a: Vector3, b: Vector3, w: float, d: float, fd: Vector3) -> void:
	var ax := (b - a).normalized()
	var dn := fd - ax * fd.dot(ax)
	if dn.length() < 0.01:
		dn = Vector3.UP.cross(ax)
	dn = dn.normalized() * d * 0.5
	var wn := ax.cross(dn).normalized() * w * 0.5
	var c: Array[Vector3] = []
	for p: Vector3 in [a, b]:
		c.append(p - wn - dn)
		c.append(p + wn - dn)
		c.append(p + wn + dn)
		c.append(p - wn + dn)
	for i in 4:
		var j := (i + 1) % 4
		_quad(st, c[i], c[j], c[j + 4], c[i + 4])
	_quad(st, c[3], c[2], c[1], c[0])
	_quad(st, c[4], c[5], c[6], c[7])


static func _quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3) -> void:
	# (wound so generate_normals points them out: corners go round clockwise seen from outside)
	st.add_vertex(p0)
	st.add_vertex(p2)
	st.add_vertex(p1)
	st.add_vertex(p0)
	st.add_vertex(p3)
	st.add_vertex(p2)
