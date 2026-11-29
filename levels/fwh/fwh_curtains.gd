class_name FwhCurtains
extends RefCounted
## FOINT WAREHOUSE (slice): strip curtains across the doorways robots come out of and the way on. One MultiMesh of strips for all of them; fwh_strip.gdshader parts them round whoever walks through.

const PITCH := 0.3

var _list: Array[Dictionary] = []      # {pos, face, w, h}
var node: MultiMeshInstance3D
var _mat := ShaderMaterial.new()
var _seen: Dictionary = {}              # who -> {at, way}: where they were last frame and which way they last went


func _init() -> void:
	_mat.shader = preload("res://levels/fwh/fwh_strip.gdshader")
	_mat.set_shader_parameter(&"tex", load("res://assets/fwh/tex/rubber.png"))


## A curtain across an opening: its bottom centre, which way it faces, its size, the light behind it that shows through, and what shows through from its other side.
func add(pos: Vector3, face: Vector3, w: float, h: float, glow: Color, back: Color = Color(0.15, 0.095, 0.06)) -> void:
	_list.append({"pos": pos, "face": face.normalized(), "w": w, "h": h, "glow": glow, "back": back})


func build(parent: Node3D) -> void:
	var pm := PlaneMesh.new()
	pm.orientation = PlaneMesh.FACE_Z
	pm.size = Vector2(PITCH * 1.12, 1.0)
	pm.center_offset = Vector3(0.0, -0.5, 0.0)
	pm.subdivide_depth = 9
	pm.subdivide_width = 1
	var xf: Array[Transform3D] = []
	var cols: Array[Color] = []
	var backs: Array[Color] = []
	for c in _list:
		var f: Vector3 = c.face
		var r := Vector3.UP.cross(f)
		var n := int(round(float(c.w) / PITCH))
		for row in 2:
			for i in n:
				var x := -float(c.w) * 0.5 + float(c.w) * (float(i) + (0.5 if row == 0 else 0.02)) / float(n)
				var at: Vector3 = (c.pos as Vector3) + r * x + Vector3.UP * float(c.h) + f * (0.07 * float(row))
				cols.append(c.glow)
				backs.append(c.back)
				xf.append(Transform3D(Basis(r, Vector3.UP * (float(c.h) - 0.05 - 0.04 * float((i * 7 + row * 3) % 4)), f), at))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = pm
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cols[i])
		mm.set_instance_custom_data(i, backs[i])
	node = MultiMeshInstance3D.new()
	node.name = "Curtains"
	node.multimesh = mm
	node.material_override = _mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


func _near(p: Vector3) -> bool:
	for c in _list:
		if (c.pos as Vector3).distance_squared_to(p) < 25.0:
			return true
	return false


func update(P: Player, bots: Array[Robot]) -> void:
	var at: Array[Vector4] = []
	var way: Array[Vector4] = []
	if P != null and _near(Vector3(P.x, P.y, P.z)):
		_body(0, Vector3(P.x, P.y, P.z), at, way)
	for r in bots:
		if at.size() >= 8:
			break
		if not r.dead and not r.gone and _near(Vector3(r.x, r.y, r.z)):
			_body(r.get_instance_id(), Vector3(r.x, r.y, r.z), at, way)
	if P != null:
		_mat.set_shader_parameter(&"who", Vector3(P.x, P.y + 1.1, P.z))
	var pa := PackedVector4Array(at)
	var pw := PackedVector4Array(way)
	pa.resize(8)
	pw.resize(8)
	_mat.set_shader_parameter(&"bodies", pa)
	_mat.set_shader_parameter(&"going", pw)


func _body(id: int, p: Vector3, at: Array[Vector4], way: Array[Vector4]) -> void:
	var s: Dictionary = _seen.get(id, {"at": p, "way": Vector2(0.0, 1.0)})
	var v := Vector2(p.x - (s.at as Vector3).x, p.z - (s.at as Vector3).z)
	if v.length_squared() > 0.0001:
		s.way = v.normalized()
		s.at = p
	_seen[id] = s
	at.append(Vector4(p.x, p.y, p.z, 2.0))
	way.append(Vector4((s.way as Vector2).x, (s.way as Vector2).y, 0.0, 1.0))
