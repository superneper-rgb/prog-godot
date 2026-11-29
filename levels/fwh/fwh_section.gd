class_name FwhSection
extends RefCounted
## FOINT WAREHOUSE (slice): one stretch of the level (roof, Dispatch, Parcel Line ...). It lays itself out on the level's FwhLayout, adds its machines and doors, describes its stages to the
## level's Blockout and runs its own bits each frame. The shared parts belong to the level; a section reaches them through `lv`.

var lv: FwhLevel
var lay: FwhLayout
var mach: FwhMachines
var doors: FwhDoors
var node: Node3D
var _beacons: Array[OmniLight3D] = []
var _pulse := 0.0


func _init(p_lv: FwhLevel, nm: String) -> void:
	lv = p_lv
	lay = p_lv.lay
	mach = p_lv.mach
	doors = p_lv.doors
	node = Node3D.new()
	node.name = nm
	p_lv.add_child(node)


func build() -> void:
	pass


func stages(_bo: Blockout) -> void:
	pass


func tick(_dt: float, _P: Player) -> void:
	pass


## The robots' floor graphs in here (built once, with every door's leaf out of the way).
func navs() -> Array[FwhNav]:
	return []


## Every frame: where the camera is; what of this section can be seen from there.
func seen(_zone: String, _cam: Vector3) -> void:
	pass


## For a jumping course's objective: done once he has stood on this landing or one after it (never in the air near it: a missed jump must not count as made).
func landed(pad: FwhMachines.Pad) -> Callable:
	var want := mach.pads.find(pad)
	return func(_b: Blockout, _P: Player, _C: Combat) -> bool: return mach.last_pad != null and mach.pads.find(mach.last_pad) >= want


## The level is being left.
func leave() -> void:
	pass


## An alarm beacon: it stands there always and turns only while the alarm is on (the art bakes its light into the zone's second layer).
func beacon(at: Vector3) -> void:
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.16
	cm.bottom_radius = 0.2
	cm.height = 0.4
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = glass
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at + Vector3(0.0, 0.2, 0.0)
	node.add_child(mi)
	var l := lv.lamp(at + Vector3(0.0, 0.3, 0.0), Color(1.0, 0.12, 0.06), 0.0, 13.0, node)
	l.set_meta(&"glass", glass)
	_beacons.append(l)


## The alarm in this section: the red light pulses and the ordinary one drops.
func alarm_tick(zone: String, dt: float) -> void:
	_pulse = move_toward(_pulse, 1.0 if lv.alarm and lv.zone == zone else 0.0, dt * 1.5)
	var k := _pulse * (0.55 + 0.45 * sin(Game.time * 5.2))
	if lv.zone == zone:
		lv.art.set_alarm(zone, k * 3.0, float(FwhLevel.GAIN[zone]) * lerpf(1.0, 0.66, _pulse))
	for l in _beacons:
		l.light_energy = 3.2 * k
		(l.get_meta(&"glass") as StandardMaterial3D).albedo_color = Color(0.12, 0.02, 0.015).lerp(Color(1.0, 0.1, 0.05), k)


## A shutter's dark room behind the wall: side walls, back, ceiling, floor.
func alcove(d: FwhDoors.Door) -> void:
	var f := d.face
	var r := Vector3.UP.cross(f)
	var hw := d.w * 0.5
	var D := d.depth + 1.2
	var a := d.pos - f * 0.8
	var b := d.pos - f * D
	var y0 := d.pos.y
	var lo := Vector3(minf(a.x, b.x) - absf(r.x) * hw, 0.0, minf(a.z, b.z) - absf(r.z) * hw)
	var hi := Vector3(maxf(a.x, b.x) + absf(r.x) * hw, 0.0, maxf(a.z, b.z) + absf(r.z) * hw)
	lay.slab("floor", minf(lo.x, d.pos.x), maxf(hi.x, d.pos.x), minf(lo.z, d.pos.z), maxf(hi.z, d.pos.z), y0, 0.5, {"id": "alcove"})
	lay.box("void", lo.x - 0.3, hi.x + 0.3, y0 + d.h, y0 + d.h + 0.4, lo.z - 0.3, hi.z + 0.3, {"id": "alcove"})
	if absf(f.x) > 0.5:
		lay.box("void", lo.x, hi.x, y0, y0 + d.h, lo.z - 0.3, lo.z, {"id": "alcove"})
		lay.box("void", lo.x, hi.x, y0, y0 + d.h, hi.z, hi.z + 0.3, {"id": "alcove"})
		var bx := b.x
		lay.box("void", bx - 0.2, bx + 0.2, y0, y0 + d.h, lo.z - 0.3, hi.z + 0.3, {"id": "alcove"})
	else:
		lay.box("void", lo.x - 0.3, lo.x, y0, y0 + d.h, lo.z, hi.z, {"id": "alcove"})
		lay.box("void", hi.x, hi.x + 0.3, y0, y0 + d.h, lo.z, hi.z, {"id": "alcove"})
		var bz := b.z
		lay.box("void", lo.x - 0.3, hi.x + 0.3, y0, y0 + d.h, bz - 0.2, bz + 0.2, {"id": "alcove"})


## A door robots come out of, with all that goes with it: its frame (the art's), the dark behind it, its curtain. kind: shutter, vent, tube.
func bay(kind: String, nm: String, pos: Vector3, face: Vector3, o: Dictionary = {}) -> FwhDoors.Door:
	o["kind"] = kind
	var d := doors.door(nm, pos, face, node, o)
	lay.mark("door", pos, {"kind": kind, "f": [face.x, face.y, face.z], "n": int(o.get("n", 1)), "w": d.w, "h": d.h, "ceil": float(o.get("ceil", 0.0))})
	if kind == "shutter":
		alcove(d)
		lv.curtains.add(d.pos - d.face * 4.2, d.face, d.w, d.h, Color(0.16, 0.012, 0.006))
	elif kind == "vent":
		var r := Vector3.UP.cross(d.face)
		var c := pos - d.face * 2.6
		lay.guard(c.x - absf(r.x) * 1.2 - absf(d.face.x) * 1.8, c.x + absf(r.x) * 1.2 + absf(d.face.x) * 1.8, pos.y - 0.5, pos.y, c.z - absf(r.z) * 1.2 - absf(d.face.z) * 1.8, c.z + absf(r.z) * 1.2 + absf(d.face.z) * 1.8, "void")
		var b := pos - d.face * 4.0
		lay.guard(b.x - absf(r.x) * 1.2 - 0.2, b.x + absf(r.x) * 1.2 + 0.2, pos.y, pos.y + 1.5, b.z - absf(r.z) * 1.2 - 0.2, b.z + absf(r.z) * 1.2 + 0.2, "void")
	return d


## The door he needs: the big one, its board and its light.
func way_on(nm: String, pos: Vector3, face: Vector3, sign_: String, o: Dictionary = {}) -> FwhDoors.Door:
	var q := {"w": 6.0, "h": 6.0, "exit": true, "near": 10.0}
	q.merge(o, true)
	var d := doors.door(nm, pos, face, node, q)
	lay.mark("way_on", pos, {"f": [face.x, face.y, face.z], "sign": sign_})
	return d


## A floor you stand on, its edges dressed: edges like "nsew" (which sides drop away), legs down to `base`.
func landing(id: String, x0: float, x1: float, z0: float, z1: float, y: float, edges: String = "nsew", o: Dictionary = {}) -> void:
	var q := {"id": id, "edges": edges}
	q.merge(o)
	lay.slab("landing", x0, x1, z0, z1, y, float(o.get("thick", 0.8)), q)


## How far outside the camera is (0 indoors .. 1 under the sky), if it is in this section; -1 if it is not here.
func outside_at(_cam: Vector3) -> float:
	return -1.0
