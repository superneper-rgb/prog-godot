class_name FwhClerk
extends RefCounted
## FOINT WAREHOUSE: an employee behind glass, one to a floor: one of the city's folk at a desk, who goes on working through the gunfight and now and then says something to nobody.

var lv: FwhLevel
var at: Vector3
var calm: Array = []
var loud: Array = []          # what is said while the alarm is on
var reach := 24.0
var _t := 5.0


func _init(p_lv: FwhLevel, parent: Node3D, folk: String, p_at: Vector3, yaw: float, p_calm: Array, p_loud: Array, scale: float = 1.0) -> void:
	lv = p_lv
	at = p_at
	calm = p_calm
	loud = p_loud
	var ps: PackedScene = load("res://assets/folk/%s/%s.gltf" % [folk, folk])
	if ps == null:
		return
	var n: Node3D = ps.instantiate()
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scale
	parent.add_child(n)
	for c: Node in n.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ap := n.find_children("*", "AnimationPlayer", true, false)
	if not ap.is_empty():
		var a: AnimationPlayer = ap[0]
		for nm: String in a.get_animation_list():
			if nm.contains("idle"):
				a.get_animation(nm).loop_mode = Animation.LOOP_LINEAR
				a.play(nm)
				break


func tick(dt: float, P: Player, here: bool) -> void:
	_t -= dt
	if _t > 0.0 or P == null:
		return
	_t = randf_range(7.0, 12.0)
	if not here or Vector3(P.x, P.y, P.z).distance_to(at) > reach * 2.0:
		return
	var head := at + Vector3(0.0, 1.4, 0.0)
	lv.snd.stamp(head)
	var from: Array = loud if lv.alarm else calm
	lv.snd.clerk(from[randi() % from.size()], head)


## A pane of glass, centred at c, facing n, w wide and h tall.
static func pane(parent: Node3D, c: Vector3, n: Vector3, w: float, h: float) -> void:
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.55, 0.75, 0.82, 0.16)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.roughness = 0.1
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(w, h)
	mi.mesh = qm
	mi.material_override = g
	mi.position = c
	mi.rotation.y = atan2(n.x, n.z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
