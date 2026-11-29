class_name FwhYard
extends RefCounted
## FOINT WAREHOUSE (slice): the yard as you see it from the roof: the Foreman at work down there, shifting containers from one stack to another, and the van waiting by the gate. Looked at, never reached.
## The Foreman is the same model as the yard's boss (assets/objects/foreman/fw_foreman.glb), repainted the same way, posed by the same joints; this one only works.

const MODEL := "res://assets/objects/foreman/fw_foreman.glb"
const SCALE := 0.85

var root: Node3D
var torso: Node3D
var fm: Dictionary = {}
var _rest_scale: Dictionary = {}
var _t := 0.0
var _crate: Node3D


func _init(level: FwhLevel, parent: Node3D, at: Vector3, yaw: float) -> void:
	root = (load(MODEL) as PackedScene).instantiate()
	root.name = "ForemanAtWork"
	root.scale = Vector3(SCALE, SCALE, SCALE)
	root.position = at
	root.rotation.y = yaw
	parent.add_child(root)
	var st: Array[Node] = [root]
	while not st.is_empty():
		var n: Node = st.pop_back()
		st.append_array(n.get_children())
		if n is Node3D and String(n.name).begins_with("Fm"):
			fm[String(n.name)] = n
	torso = fm["FmTorso"]
	for k: String in fm:
		if k.begins_with("FmLeg") or k.begins_with("FmArm"):
			_rest_scale[k] = (fm[k] as Node3D).scale
	for k: String in ["FmJet_L", "FmJet_R", "FmCore", "FmPupil"]:
		if fm.has(k):
			(fm[k] as Node3D).visible = false
	_paint()
	_crate = Node3D.new()
	level.art.model("parcel_c", _crate)
	_crate.scale = Vector3(1.9, 1.9, 1.9)
	parent.add_child(_crate)
	level.lamp(at + Vector3(0.0, 9.0, 6.0), Color(1.0, 0.72, 0.4), 5.0, 26.0, parent)
	update(0.0)


func _paint() -> void:
	var cols := {"yellow": Color(0.86, 0.6, 0.07), "orange": Color(0.86, 0.33, 0.05), "graphite": Color(0.085, 0.09, 0.1), "black": Color(0.03, 0.03, 0.035), "steel": Color(0.5, 0.51, 0.53), "red": Color(0.55, 0.07, 0.04)}
	var made := {}
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.6, 0.15) * 2.4
	var st: Array[Node] = [root]
	while not st.is_empty():
		var n: Node = st.pop_back()
		st.append_array(n.get_children())
		if not n is MeshInstance3D:
			continue
		var mi := n as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sm := mi.mesh.surface_get_material(0)
		var mname := sm.resource_name if sm != null else ""
		var key := "M" + mname.get_slice("_", mname.get_slice_count("_") - 1)
		var part := String(mi.get_parent().name)
		if key in ["M298", "M296", "M293", "M294"]:
			mi.material_override = glow
			continue
		var old := mi.get_active_material(0) as StandardMaterial3D
		if old == null or old.albedo_texture == null:
			continue
		var col := "yellow"
		if key in ["M289", "M295"]:
			if part.begins_with("FmFoot") or part.begins_with("FmKnee") or part.begins_with("FmElbow") or part.begins_with("FmArmL") or part.begins_with("FmLegL") or key == "M295":
				col = "graphite"
			elif part == "FmHand_R":
				col = "red"
			elif part.begins_with("FmPod"):
				col = "orange"
		elif key == "M290":
			col = "graphite"
		elif key == "M291":
			col = "black"
		elif key == "M292":
			col = "steel"
		elif key in ["M112", "M297"]:
			col = "steel" if part == "FmHand_L" else ("orange" if part.begins_with("FmPod") else "yellow")
		if not made.has(col):
			var m := StandardMaterial3D.new()
			m.albedo_color = cols[col]
			m.albedo_texture = old.albedo_texture
			m.albedo_color = (cols[col] as Color) * 1.9
			m.roughness = 0.6
			made[col] = m
		mi.material_override = made[col]


func _beam(nm: String, a: Vector3, b: Vector3) -> void:
	var node: Node3D = fm[nm]
	var d := b - a
	var len_ := maxf(0.001, d.length())
	var sc: Vector3 = _rest_scale[nm]
	sc.y = len_
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP, d / len_)).scaled_local(sc), (a + b) * 0.5)


## Twelve seconds round: the fork goes down to one stack, up with a container, across as the torso turns, and down on the other.
func update(dt: float) -> void:
	_t += dt
	var u := fposmod(_t / 12.0, 1.0)
	var side := -1.0 if u < 0.5 else 1.0
	var v := fposmod(u * 2.0, 1.0)
	var twist := side * -1.0 * lerpf(0.75, -0.75, smoothstep(0.28, 0.72, v))
	var low := 1.0 - smoothstep(0.0, 0.2, v) + smoothstep(0.8, 1.0, v)
	var fork_y := lerpf(6.4, 1.6, low)
	torso.position = Vector3(0.0, 0.06 * sin(_t * 1.7), 0.0)
	torso.rotation = Vector3(0.05, twist, 0.0)
	(fm["FmWheel"] as Node3D).rotation.z = _t * 1.2
	(fm["FmLid_L"] as Node3D).position = Vector3(0.0, 7.2, 4.35)
	(fm["FmLid_R"] as Node3D).position = Vector3(0.0, 7.2, 4.35)
	var tx := torso.transform
	var fork := tx * Vector3(-4.6, fork_y, 5.2)
	var press := tx * Vector3(5.2, 3.4 + 0.3 * sin(_t * 0.9), 3.0)
	for s: float in [-1.0, 1.0]:
		var sk := "R" if s > 0.0 else "L"
		var a := tx * Vector3(s * 4.7, 8.1, 0.0)
		var h := press if s > 0.0 else fork
		var elbow := (a + h) * 0.5 + tx.basis * Vector3(s * 1.6, 0.8, 0.6)
		_beam("FmArmU_" + sk, a, elbow)
		_beam("FmArmL_" + sk, elbow, h)
		(fm["FmElbow_" + sk] as Node3D).position = elbow
		_beam("FmArmR_" + sk, elbow + Vector3(s * 0.45, 0.0, 0.0), h + Vector3(s * 0.45, 0.0, 0.0))
		var hand: Node3D = fm["FmHand_" + sk]
		hand.position = h
		hand.rotation.y = twist
		var foot := Vector3(s * 2.6, 0.0, 0.4)
		(fm["FmFoot_" + sk] as Node3D).position = foot
		var hip := Vector3(s * 2.1, 4.6, 0.0)
		var ank := foot + Vector3(0.0, 1.0, 0.0)
		var knee := (hip + ank) * 0.5 + Vector3(0.0, 0.25, 1.4)
		_beam("FmLegU_" + sk, hip, knee)
		_beam("FmLegL_" + sk, knee, ank)
		(fm["FmKnee_" + sk] as Node3D).position = knee
		_beam("FmLegH_" + sk, hip + Vector3(s * 0.65, 0.0, 0.0), ank + Vector3(s * 0.65, 0.0, 0.0))
	_crate.visible = v > 0.16 and v < 0.94
	_crate.global_transform = Transform3D(Basis(Vector3.UP, root.rotation.y + twist).scaled(Vector3(1.9, 1.9, 1.9)), root.transform * (fork + tx.basis * Vector3(0.0, 0.3, 1.6)))
