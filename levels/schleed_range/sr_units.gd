class_name SrUnits
extends RefCounted
## SCHLEEDTECH RANGE 09 physical blast deployment bays, animated Tether-Drone links,
## Unit-09 Bastion shockwave rings, and customized SchleedTech enemies:
##   - Schleed Aegis-Bot: sleek curved faceted orange hard-light shield with physical emitter claws,
##     dynamic hex cracks & hit ripples; shoot front to shatter or flank behind to pierce armor.
##   - Schleed Relay-Drone: twin gyroscopic amber telemetry rings & crimson crest.
##   - Schleed Arc-Spider: sculpted crimson carapace & twin pulsing capacitor prongs.
##   - Schleed Tether-Drone: projects a live crackling amber beam recharging friendly Aegis shields.
##   - Unit-09 Bastion: heavy O.M.E.N. war frame mini-boss with Twin-Wing Aegis & jumping shockwave rings.

class Bay:
	var name := ""
	var pos := Vector3.ZERO
	var face := Vector3.BACK
	var w := 4.2
	var h := 4.2
	var depth := 5.2
	var exit := false
	var leaf_l: Node3D = null
	var leaf_r: Node3D = null
	var leaf_single: Node3D = null
	var leaf_solid: World.Solid = null
	var status_mat: StandardMaterial3D = null
	var glow: OmniLight3D = null
	var open_f := 0.0
	var stay := false
	var queue: Array[String] = []
	var gap := 0.0
	var hold := 0.0
	var tag := ""
	var out: Array[Dictionary] = []

class Harness:
	var r: Robot
	var kind := ""
	var root: Node3D
	var dome: MeshInstance3D = null
	var dome_mat: ShaderMaterial = null
	var spin_node: Node3D = null
	var spin_node2: Node3D = null
	var arc_rad := 2.05
	var shield_h := 1.48
	var center_y := 1.12
	var shield_hp := 0.0
	var max_shield := 55.0
	var restore_t := 0.0
	var hit_flash := 0.0
	var bypassing := false
	var dead_burst := false
	# Tether-Drone beam fields
	var tether_mesh: MeshInstance3D = null
	var tether_mat: ShaderMaterial = null
	var tether_target: Harness = null
	# Unit-09 Bastion boss attack fields
	var wave_cd := 4.0
	var wave_windup := 0.0
	var charge_light: OmniLight3D = null

class Shockwave:
	var center := Vector3.ZERO
	var mesh: MeshInstance3D
	var mat: ShaderMaterial
	var r := 2.0
	var max_r := 22.0
	var speed := 10.5
	var hit := false

var level: Node3D
var world: World
var look: SrLook
var audio: SrAudio
var nav: SrNav = null
var bays: Array[Bay] = []
var bots: Array[Robot] = []
var _harnesses: Array[Harness] = []
var _waves: Array[Shockwave] = []
var _root: Node3D
var _tether_cyl: CylinderMesh
var _wave_mesh: TorusMesh


func _init(p_level: Node3D, p_world: World, p_look: SrLook, p_audio: SrAudio) -> void:
	level = p_level
	world = p_world
	look = p_look
	audio = p_audio
	_root = Node3D.new()
	_root.name = "SchleedUnits"
	level.add_child(_root)

	_tether_cyl = CylinderMesh.new()
	_tether_cyl.top_radius = 0.045
	_tether_cyl.bottom_radius = 0.065
	_tether_cyl.height = 1.0
	_tether_cyl.radial_segments = 8

	_wave_mesh = TorusMesh.new()
	_wave_mesh.inner_radius = 0.86
	_wave_mesh.outer_radius = 1.00
	_wave_mesh.rings = 32
	_wave_mesh.ring_segments = 6


## Build a physical blast bay (sliding crimson/steel shutter + dark alcove + status bar + OmniLight).
func bay(nm: String, pos: Vector3, face: Vector3, o: Dictionary = {}) -> Bay:
	var d := Bay.new()
	d.name = nm
	d.pos = pos
	d.face = face.normalized()
	d.w = float(o.get("w", 4.2))
	d.h = float(o.get("h", 4.2))
	d.depth = float(o.get("depth", 5.2))
	d.exit = bool(o.get("exit", false))
	var yaw := atan2(d.face.x, d.face.z)

	var frame_root := Node3D.new()
	frame_root.name = "BayFrame_" + nm
	frame_root.position = pos
	frame_root.rotation.y = yaw
	_root.add_child(frame_root)

	var pillar_m := BoxMesh.new()
	pillar_m.size = Vector3(0.45, d.h + 0.6, 0.7)
	for sx: float in [-1.0, 1.0]:
		var pm := MeshInstance3D.new()
		pm.mesh = pillar_m
		pm.material_override = look.mats[&"crimson"]
		pm.position = Vector3(sx * (d.w * 0.5 + 0.22), (d.h + 0.6) * 0.5, 0.0)
		frame_root.add_child(pm)
	var lintel_m := BoxMesh.new()
	lintel_m.size = Vector3(d.w + 0.9, 0.65, 0.78)
	var lm := MeshInstance3D.new()
	lm.mesh = lintel_m
	lm.material_override = look.mats[&"trim"]
	lm.position = Vector3(0.0, d.h + 0.32, 0.0)
	frame_root.add_child(lm)

	if d.exit:
		var half_w := d.w * 0.5
		var lm_mesh := BoxMesh.new()
		lm_mesh.size = Vector3(half_w, d.h, 0.36)
		d.leaf_l = MeshInstance3D.new()
		(d.leaf_l as MeshInstance3D).mesh = lm_mesh
		(d.leaf_l as MeshInstance3D).material_override = look.mats[&"crimson"]
		d.leaf_l.position = pos + Vector3(0.0, d.h * 0.5, 0.0) - d.face * 0.15 + Vector3.UP.cross(d.face) * (-half_w * 0.5)
		d.leaf_l.rotation.y = yaw
		_root.add_child(d.leaf_l)
		d.leaf_r = MeshInstance3D.new()
		(d.leaf_r as MeshInstance3D).mesh = lm_mesh
		(d.leaf_r as MeshInstance3D).material_override = look.mats[&"crimson"]
		d.leaf_r.position = pos + Vector3(0.0, d.h * 0.5, 0.0) - d.face * 0.15 + Vector3.UP.cross(d.face) * (half_w * 0.5)
		d.leaf_r.rotation.y = yaw
		_root.add_child(d.leaf_r)
	else:
		var leaf_m := BoxMesh.new()
		leaf_m.size = Vector3(d.w, d.h, 0.22)
		var leaf_mi := MeshInstance3D.new()
		leaf_mi.mesh = leaf_m
		leaf_mi.material_override = look.mats[&"wall"]
		leaf_mi.position = Vector3(0.0, -d.h * 0.5, 0.0)
		d.leaf_single = Node3D.new()
		d.leaf_single.position = pos + Vector3(0.0, d.h, 0.0) - d.face * 0.25
		d.leaf_single.rotation.y = yaw
		d.leaf_single.add_child(leaf_mi)
		_root.add_child(d.leaf_single)

	d.status_mat = StandardMaterial3D.new()
	d.status_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	d.status_mat.albedo_color = Color(0.9, 0.12, 0.06)
	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(d.w * 0.58, 0.20, 0.12)
	bar.mesh = bm
	bar.material_override = d.status_mat
	bar.position = Vector3(0.0, d.h + 0.34, 0.42)
	frame_root.add_child(bar)

	d.glow = OmniLight3D.new()
	d.glow.position = pos + Vector3(0.0, d.h + 0.2, 0.0) + d.face * 1.4
	d.glow.omni_range = 10.0
	d.glow.light_energy = 0.0
	d.glow.shadow_enabled = false
	_root.add_child(d.glow)

	var right := Vector3.UP.cross(d.face)
	var c := pos - d.face * 0.25
	var ex := absf(right.x) * d.w * 0.5 + absf(d.face.x) * 0.20
	var ez := absf(right.z) * d.w * 0.5 + absf(d.face.z) * 0.20
	d.leaf_solid = world.add({"kind": "box", "cx": c.x, "cz": c.z, "hx": ex, "hz": ez, "bottom": pos.y, "top": pos.y + d.h, "tag": "bay_door"})
	bays.append(d)
	return d


func set_leaves(off: bool) -> void:
	for d in bays:
		d.leaf_solid.set_off(off)


func send(d: Bay, kinds: Array, tag: String = "", delay: float = 0.5) -> void:
	for k: Variant in kinds:
		d.queue.append(String(k))
	d.tag = tag
	d.hold = maxf(d.hold, 2.2)
	d.gap = delay
	audio.cue(SrAudio.SND_SIREN, d.pos + Vector3(0.0, 2.4, 0.0), 0.55, 38.0)


func left(tag: String) -> int:
	var n := 0
	for d in bays:
		if d.tag == tag:
			n += d.queue.size()
	for r in bots:
		if not r.dead and not r.gone and String(r.get_meta(&"wave", "")) == tag:
			n += 1
	return n


func get_harness(r: Robot) -> Harness:
	for h in _harnesses:
		if h.r == r:
			return h
	return null


func clear() -> void:
	for h in _harnesses:
		if is_instance_valid(h.root):
			h.root.queue_free()
		if is_instance_valid(h.tether_mesh):
			h.tether_mesh.queue_free()
	_harnesses.clear()
	for w in _waves:
		if is_instance_valid(w.mesh):
			w.mesh.queue_free()
	_waves.clear()
	for r in bots:
		Game.despawn_enemy(r)
	bots.clear()
	for d in bays:
		d.queue.clear()
		d.out.clear()
		d.hold = 0.0
		d.stay = false
		d.open_f = 0.0
		_pose_leaf(d)


func spawn(kind: String, at: Vector3, yaw: float, o: Dictionary = {}) -> Robot:
	var spec := {"no_respawn": true}
	var base_kind := "wh_robot"
	if kind == "relay_drone" or kind == "tether_drone":
		base_kind = ""
		spec["drone"] = true
	elif kind == "arc_spider":
		base_kind = "spider"
	elif kind == "bastion":
		base_kind = "wh_robot"
		spec["heavy"] = true
	spec["kind"] = base_kind
	spec.merge(o, true)
	if base_kind == "":
		spec.erase("kind")
	var r: Robot = Game.spawn_enemy({"x": at.x, "y": at.y, "z": at.z, "yaw": yaw}, spec)
	if r == null:
		return null
	if r is WhActors.Bot:
		(r as WhActors.Bot).setup("robot", nav)
	if kind == "aegis":
		r.name = "SCHLEED AEGIS-BOT"
		r.max = 110.0
		r.hp = 110.0
		_attach_aegis(r, false)
	elif kind == "bastion":
		r.name = "UNIT-09 BASTION"
		r.visual_scale = 1.42
		r.r = 0.72
		r.h = 2.65
		r.max = 340.0
		r.hp = 340.0
		_attach_aegis(r, true)
	elif kind == "relay_drone":
		r.name = "SCHLEED RELAY-DRONE"
		r.max = 60.0
		r.hp = 60.0
		if r is Drone:
			(r as Drone).calls = Drone.DRONE.call_max
		_attach_drone_ring(r)
	elif kind == "tether_drone":
		r.name = "SCHLEED TETHER-DRONE"
		r.max = 75.0
		r.hp = 75.0
		if r is Drone:
			(r as Drone).calls = Drone.DRONE.call_max
		_attach_tether_drone(r)
	elif kind == "arc_spider":
		r.name = "SCHLEED ARC-SPIDER"
		r.max = 40.0
		r.hp = 40.0
		_attach_spider_pack(r)
	bots.append(r)
	return r


## Curved faceted tactical shield ArrayMesh with tapered wingtips and clean 0..1 UVs (no pole pinching).
static func _build_curved_aegis_mesh(radius: float, arc_rad: float, height: float, segs: int = 12) -> ArrayMesh:
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var rows := 4
	for iy in rows + 1:
		var v := float(iy) / float(rows)
		for ix in segs + 1:
			var u := float(ix) / float(segs)
			var th := (u - 0.5) * arc_rad
			var taper := 1.0 - 0.16 * pow(absf(u * 2.0 - 1.0), 2.1)
			var py := (v - 0.5) * height * taper
			var px := sin(th) * radius
			var pz := cos(th) * radius
			pos.append(Vector3(px, py, pz))
			nrm.append(Vector3(sin(th), 0.0, cos(th)))
			uv.append(Vector2(u, v))
	var stride := segs + 1
	for iy in rows:
		for ix in segs:
			var i0 := iy * stride + ix
			var i1 := i0 + 1
			var i2 := i0 + stride + 1
			var i3 := i0 + stride
			idx.append_array([i0, i1, i2, i0, i2, i3])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _attach_aegis(r: Robot, is_boss: bool) -> void:
	var h := Harness.new()
	h.r = r
	h.kind = "bastion" if is_boss else "aegis"
	h.max_shield = 120.0 if is_boss else 55.0
	h.shield_hp = h.max_shield
	h.arc_rad = 2.45 if is_boss else 2.05
	h.shield_h = 2.05 if is_boss else 1.48
	h.center_y = 1.55 if is_boss else 1.12
	h.root = Node3D.new()
	h.root.name = ("BastionHarness_%d" % r.id) if is_boss else ("AegisHarness_%d" % r.id)
	_root.add_child(h.root)

	var sc := 1.42 if is_boss else 1.0
	var rad := 1.12 if is_boss else 0.78

	# Angled spiked crimson pauldrons sitting cleanly on shoulders around torso
	var p_mesh := BoxMesh.new()
	p_mesh.size = Vector3(0.36 * sc, 0.22 * sc, 0.42 * sc)
	for sx: float in [-1.0, 1.0]:
		var pm := MeshInstance3D.new()
		pm.mesh = p_mesh
		pm.material_override = look.mats[&"crimson"]
		pm.position = Vector3(sx * 0.56 * sc, 0.52 * sc, 0.0)
		pm.rotation.z = -sx * 0.34
		h.root.add_child(pm)
		if is_boss:
			# O.M.E.N. vertical crescent blade fins on Bastion shoulders
			var fin_m := BoxMesh.new()
			fin_m.size = Vector3(0.10, 0.56, 0.30)
			var fm := MeshInstance3D.new()
			fm.mesh = fin_m
			fm.material_override = look.mats[&"crimson"]
			fm.position = Vector3(sx * 0.72 * sc, 0.80 * sc, -0.02)
			fm.rotation.z = -sx * 0.22
			h.root.add_child(fm)

	# Armored head V-crest + dorsal exposed orange core reactor (weak spot on flank!)
	var crest_m := BoxMesh.new()
	crest_m.size = Vector3(0.12 * sc, 0.28 * sc, 0.42 * sc)
	var crest := MeshInstance3D.new()
	crest.mesh = crest_m
	crest.material_override = look.mats[&"crimson"]
	crest.position = Vector3(0.0, 1.05 * sc, 0.06)
	crest.rotation.x = 0.22
	h.root.add_child(crest)

	var pack_m := BoxMesh.new()
	pack_m.size = Vector3(0.40 * sc, 0.48 * sc, 0.22 * sc)
	var pack := MeshInstance3D.new()
	pack.mesh = pack_m
	pack.material_override = look.mats[&"glow_amber"]
	pack.position = Vector3(0.0, 0.20 * sc, -0.34 * sc)
	h.root.add_child(pack)

	# Physical upper & lower emitter claw mounts projecting the curved shield out front
	var claw_m := BoxMesh.new()
	claw_m.size = Vector3(0.46 * sc, 0.12 * sc, 0.22 * sc)
	var tip_m := BoxMesh.new()
	tip_m.size = Vector3(0.32 * sc, 0.06 * sc, 0.08 * sc)
	for sy: float in [-0.47, 0.47]:
		var claw := MeshInstance3D.new()
		claw.mesh = claw_m
		claw.material_override = look.mats[&"metal_dark"]
		claw.position = Vector3(0.0, sy * h.shield_h, rad * 0.94)
		h.root.add_child(claw)
		var tip := MeshInstance3D.new()
		tip.mesh = tip_m
		tip.material_override = look.mats[&"glow_amber"]
		tip.position = Vector3(0.0, sy * h.shield_h * 0.94, rad * 1.02)
		h.root.add_child(tip)

	if is_boss:
		h.charge_light = OmniLight3D.new()
		h.charge_light.light_color = SrLook.AMBER
		h.charge_light.omni_range = 10.0
		h.charge_light.light_energy = 1.4
		h.charge_light.shadow_enabled = false
		h.charge_light.position = Vector3(0.0, 0.4, 0.6)
		h.root.add_child(h.charge_light)

	# Sleek curved faceted tactical hard-light shield panel (mode 1)
	h.dome = MeshInstance3D.new()
	h.dome.mesh = _build_curved_aegis_mesh(rad, h.arc_rad, h.shield_h, 14 if is_boss else 10)
	h.dome_mat = look.make_shield_mat(SrLook.AMBER, 0.56, 6.8 if is_boss else 5.4, 0.75, 1.0)
	h.dome.material_override = h.dome_mat
	h.dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.root.add_child(h.dome)

	r.data["impervious"] = true
	r.data["on_hit"] = func(pt: Variant, from: Variant, amount: float) -> void:
		if h.bypassing:
			return
		var fpos := _from_xz(from, pt, Vector2(r.x + sin(r.yaw), r.z + cos(r.yaw)))
		var to_atk := Vector2(fpos.x - r.x, fpos.y - r.z)
		var l := to_atk.length()
		var fwd := Vector2(sin(r.yaw), cos(r.yaw))
		var front_dot := (to_atk / l).dot(fwd) if l > 0.05 else 1.0
		var P := Game.player
		if P != null:
			r._know(P.x, P.z)
			r.seen_t = 0.0
			if r.E != null and (r.state == &"idle" or r.state == &"search" or r.state == &"return"):
				r.set_(&"pursue")

		# Flanking behind the curved tactical shield pierces armor directly!
		if front_dot <= -0.22:
			h.bypassing = true
			r.data["impervious"] = false
			if Game.combat != null:
				Game.combat.damage(r, amount * 1.35, from, 0.5, pt)
			if not r.dead and h.shield_hp > 0.0:
				r.data["impervious"] = true
			h.bypassing = false
			var crit_pos := _pt_vec(pt, Vector3(r.x, h.root.position.y + 0.2, r.z))
			if Game.fx != null:
				Game.fx.sparks(crit_pos, 10, 6.0, null, 0x46ff82)
			return

		if h.shield_hp <= 0.0:
			return
		h.shield_hp = maxf(0.0, h.shield_hp - amount)
		h.hit_flash = 1.0
		var hp_pos := _pt_vec(pt, Vector3(r.x + sin(r.yaw) * rad, h.root.position.y + 0.1, r.z + cos(r.yaw) * rad))
		# Compute localized impact UV on curved panel
		var local_p := (hp_pos - h.root.position).rotated(Vector3.UP, -r.yaw)
		var u_hit := clampf(0.5 + atan2(local_p.x, maxf(0.08, local_p.z)) / h.arc_rad, 0.06, 0.94)
		var v_hit := clampf(0.5 + local_p.y / h.shield_h, 0.06, 0.94)
		if h.dome_mat != null:
			h.dome_mat.set_shader_parameter(&"hit_uv", Vector2(u_hit, v_hit))
		if Game.fx != null:
			Game.fx.sparks(hp_pos, 8, 5.5, null, 0xff8a1e)
			Game.fx.number(Vector3(r.x, r.y + 1.9 * sc, r.z), roundi(amount), false)
		if Game.hud != null:
			Game.hud.hit_marker(false)
		if h.shield_hp <= 0.0:
			r.data["impervious"] = false
			h.restore_t = 3.0
			if is_instance_valid(h.dome):
				h.dome.visible = false
			if Game.fx != null:
				Game.fx.sparks(Vector3(r.x, r.y + 1.15 * sc, r.z), 22, 9.0, null, 0xff8a1e)
			audio.cue(SrAudio.SND_SMASH, Vector3(r.x, r.y + 1.2, r.z), 0.95, 40.0, 1.05)
			if r.E != null:
				r.set_(&"stagger")
		else:
			audio.cue(SrAudio.SND_POWERUP, hp_pos, 0.35, 30.0, 1.65)
	_harnesses.append(h)


func _attach_drone_ring(r: Robot) -> void:
	var h := Harness.new()
	h.r = r
	h.kind = "relay_drone"
	h.center_y = 0.45
	h.root = Node3D.new()
	h.root.name = "DroneHarness_%d" % r.id
	_root.add_child(h.root)

	# Crimson armored visor brow + twin slim counter-rotating gyroscopic amber rings
	var brow := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.58, 0.14, 0.36)
	brow.mesh = bm
	brow.material_override = look.mats[&"crimson"]
	brow.position = Vector3(0.0, 0.28, 0.10)
	h.root.add_child(brow)

	h.spin_node = Node3D.new()
	h.spin_node.rotation.z = 0.38
	h.root.add_child(h.spin_node)
	h.spin_node2 = Node3D.new()
	h.spin_node2.rotation.z = -0.38
	h.root.add_child(h.spin_node2)

	var tm := TorusMesh.new()
	tm.inner_radius = 0.56
	tm.outer_radius = 0.63
	tm.rings = 18
	tm.ring_segments = 6
	for sp: Node3D in [h.spin_node, h.spin_node2]:
		var ring := MeshInstance3D.new()
		ring.mesh = tm
		ring.material_override = look.mats[&"glow_amber"]
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.add_child(ring)
	_harnesses.append(h)


func _attach_tether_drone(r: Robot) -> void:
	var h := Harness.new()
	h.r = r
	h.kind = "tether_drone"
	h.center_y = 0.45
	h.root = Node3D.new()
	h.root.name = "TetherHarness_%d" % r.id
	_root.add_child(h.root)

	# Crimson stabilizer wings + large glowing bottom emitter lens
	var wing_m := BoxMesh.new()
	wing_m.size = Vector3(0.32, 0.10, 0.52)
	for sx: float in [-1.0, 1.0]:
		var wm := MeshInstance3D.new()
		wm.mesh = wing_m
		wm.material_override = look.mats[&"crimson"]
		wm.position = Vector3(sx * 0.54, 0.08, 0.0)
		wm.rotation.z = sx * 0.32
		h.root.add_child(wm)

	var lens := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 0.22
	lm.height = 0.24
	lens.mesh = lm
	lens.material_override = look.mats[&"glow_amber"]
	lens.position = Vector3(0.0, -0.34, 0.12)
	h.root.add_child(lens)

	h.spin_node = Node3D.new()
	h.root.add_child(h.spin_node)
	var tm := TorusMesh.new()
	tm.inner_radius = 0.62
	tm.outer_radius = 0.70
	tm.rings = 16
	tm.ring_segments = 6
	var ring := MeshInstance3D.new()
	ring.mesh = tm
	ring.material_override = look.mats[&"glow_amber"]
	h.spin_node.add_child(ring)

	# Live crackling orange tether beam stretched to nearest friendly shielded bot
	h.tether_mat = look.make_shield_mat(SrLook.AMBER, 0.66, 3.0, 2.2, 2.0)
	h.tether_mesh = MeshInstance3D.new()
	h.tether_mesh.mesh = _tether_cyl
	h.tether_mesh.material_override = h.tether_mat
	h.tether_mesh.visible = false
	h.tether_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(h.tether_mesh)
	_harnesses.append(h)


func _attach_spider_pack(r: Robot) -> void:
	var h := Harness.new()
	h.r = r
	h.kind = "arc_spider"
	h.center_y = 0.38
	h.root = Node3D.new()
	h.root.name = "SpiderHarness_%d" % r.id
	_root.add_child(h.root)

	var plate := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.46, 0.14, 0.54)
	plate.mesh = pm
	plate.material_override = look.mats[&"crimson"]
	plate.position = Vector3(0.0, 0.0, -0.04)
	h.root.add_child(plate)

	var prong_m := CylinderMesh.new()
	prong_m.top_radius = 0.06
	prong_m.bottom_radius = 0.10
	prong_m.height = 0.28
	prong_m.radial_segments = 8
	for sx: float in [-0.14, 0.14]:
		var cap := MeshInstance3D.new()
		cap.mesh = prong_m
		cap.material_override = look.mats[&"glow_amber"]
		cap.position = Vector3(sx, 0.16, -0.10)
		cap.rotation.z = -sx * 1.4
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.root.add_child(cap)
	_harnesses.append(h)


func update(dt: float, P: Player) -> void:
	for d in bays:
		_tick_bay(d, dt)

	# 1. Pose enemy harnesses directly onto live animated RobotView / DroneView spine anchors
	for h in _harnesses:
		var r := h.r
		if r.gone or not is_instance_valid(h.root):
			continue
		if r.dead:
			if h.kind == "arc_spider" and not h.dead_burst:
				h.dead_burst = true
				if Game.fx != null:
					Game.fx.sparks(Vector3(r.x, r.y + 0.35, r.z), 14, 6.5, null, 0xff8a1e)
			if h.kind == "tether_drone" and not h.dead_burst:
				h.dead_burst = true
				_sever_tether(h)
			if is_instance_valid(h.tether_mesh):
				h.tether_mesh.visible = false
			h.root.visible = false
			continue
		h.root.visible = true
		var anchor := Vector3(r.x, r.y + h.center_y, r.z)
		if Game.enemy_views != null:
			var bv: Variant = Game.enemy_views.bot_by_id.get(r.id)
			if bv != null and int(bv.get(&"row")) >= 0 and not bool(bv.get(&"culled")) and bv.has_method(&"spine_world"):
				var sp: Vector3 = bv.spine_world()
				if sp.distance_squared_to(Vector3(r.x, r.y, r.z)) < 16.0:
					anchor = sp
		h.root.position = anchor
		h.root.rotation.y = r.yaw

		if h.dome_mat != null:
			h.hit_flash = maxf(0.0, h.hit_flash - dt * 4.5)
			h.dome_mat.set_shader_parameter(&"hit_flash", h.hit_flash)
			var frac := clampf(h.shield_hp / h.max_shield, 0.0, 1.0)
			h.dome_mat.set_shader_parameter(&"charge", 0.72 + 0.28 * frac)
			h.dome_mat.set_shader_parameter(&"damage_frac", 1.0 - frac)
		if h.spin_node != null:
			h.spin_node.rotation.y += dt * 4.2
		if h.spin_node2 != null:
			h.spin_node2.rotation.y -= dt * 5.0

		if h.kind == "bastion":
			_tick_bastion(h, dt, P)

	# 2. Update Tether-Drones recharging shielded bots + crackling tether beam geometry
	for h in _harnesses:
		if h.kind != "tether_drone" or h.r.dead or h.r.gone or not is_instance_valid(h.tether_mesh):
			continue
		var best: Harness = null
		var best_d := 30.0
		for cand in _harnesses:
			if cand.r.dead or cand.r.gone or (cand.kind != "aegis" and cand.kind != "bastion"):
				continue
			var dd := h.root.position.distance_to(cand.root.position)
			if dd < best_d:
				best_d = dd
				best = cand
		h.tether_target = best
		if best == null:
			h.tether_mesh.visible = false
			continue
		var a := h.root.position + Vector3(0.0, -0.32, 0.0)
		var b := best.root.position + Vector3(0.0, 0.25, 0.0)
		var span := b - a
		var L := span.length()
		if L > 0.2:
			h.tether_mesh.visible = true
			h.tether_mesh.position = (a + b) * 0.5
			var up_dir := span / L
			var ref := Vector3.FORWARD if absf(up_dir.dot(Vector3.UP)) > 0.94 else Vector3.UP
			var right := ref.cross(up_dir).normalized()
			var fwd := right.cross(up_dir).normalized()
			h.tether_mesh.basis = Basis(right, up_dir * L, fwd)
		# Recharge shield or tick restoration countdown if shattered
		if best.shield_hp > 0.0:
			best.shield_hp = minf(best.max_shield, best.shield_hp + 12.0 * dt)
		else:
			best.restore_t -= dt
			if best.restore_t <= 0.0:
				best.shield_hp = best.max_shield * 0.35
				best.r.data["impervious"] = true
				if is_instance_valid(best.dome):
					best.dome.visible = true
				audio.cue(SrAudio.SND_POWERUP, best.root.position, 0.55, 32.0, 1.25)

	# 3. Expand & collide Bastion shockwave rings
	for i in range(_waves.size() - 1, -1, -1):
		var w := _waves[i]
		w.r += w.speed * dt
		if w.r >= w.max_r:
			if is_instance_valid(w.mesh):
				w.mesh.queue_free()
			_waves.remove_at(i)
			continue
		if is_instance_valid(w.mesh):
			w.mesh.scale = Vector3(w.r, 1.4, w.r)
			w.mat.set_shader_parameter(&"charge", 1.0 - (w.r / w.max_r) * 0.65)
		if P != null and not P.dead and not w.hit:
			var hd := Vector2(P.x - w.center.x, P.z - w.center.z).length()
			if absf(hd - w.r) < 0.85 and absf(P.y - (w.center.y - 0.45)) < 0.92:
				w.hit = true
				if Game.combat != null:
					Game.combat.hurt_player(P, 14.0, w.center.x, w.center.z, "laser")
				if Game.fx != null:
					Game.fx.sparks(Vector3(P.x, P.y + 0.6, P.z), 12, 6.0, null, 0xff8a1e)

	if P == null or P.dead:
		return
	for r in bots:
		if r.dead or r.gone:
			continue
		if r.state == &"search" or r.state == &"return" or r.state == &"idle":
			r._know(P.x, P.z)
			r.seen_t = 0.0
			r.set_(&"pursue")


func _tick_bastion(h: Harness, dt: float, P: Player) -> void:
	if P == null or P.dead:
		return
	var r := h.r
	var overdrive := r.hp < r.max * 0.55
	if h.wave_windup > 0.0:
		h.wave_windup -= dt
		if h.charge_light != null:
			h.charge_light.light_energy = 4.2
		if h.wave_windup <= 0.0:
			_spawn_shockwave(Vector3(r.x, r.y + 0.45, r.z))
			h.wave_cd = 4.2 if overdrive else 5.6
			if h.charge_light != null:
				h.charge_light.light_energy = 1.4
		return
	if r.hp < r.max * 0.88:
		h.wave_cd -= dt
		if h.wave_cd <= 0.0:
			h.wave_windup = 0.72
			audio.cue(SrAudio.SND_SIREN, h.root.position, 0.7, 45.0, 1.4)
			if Game.fx != null:
				Game.fx.sparks(h.root.position, 14, 6.5, null, 0xff8a1e)


func _spawn_shockwave(center: Vector3) -> void:
	var w := Shockwave.new()
	w.center = center
	w.mat = look.make_shield_mat(Color(1.0, 0.28, 0.03), 0.72, 2.0, 2.0, 2.0)
	w.mesh = MeshInstance3D.new()
	w.mesh.mesh = _wave_mesh
	w.mesh.material_override = w.mat
	w.mesh.position = center
	w.mesh.scale = Vector3(w.r, 1.4, w.r)
	w.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(w.mesh)
	_waves.append(w)
	audio.cue(SrAudio.SND_PURGE, center, 0.75, 45.0, 1.25)


func _sever_tether(h: Harness) -> void:
	if is_instance_valid(h.tether_mesh):
		h.tether_mesh.visible = false
	if Game.fx != null:
		Game.fx.explosion(h.root.position, 2.6)
	var tgt := h.tether_target
	if tgt != null and not tgt.r.dead and tgt.shield_hp > 0.0:
		tgt.shield_hp *= 0.45
		tgt.hit_flash = 1.0
		if tgt.shield_hp < 12.0:
			tgt.shield_hp = 0.0
			tgt.r.data["impervious"] = false
			if is_instance_valid(tgt.dome):
				tgt.dome.visible = false
			audio.cue(SrAudio.SND_SMASH, tgt.root.position, 0.85, 36.0)
		if Game.hud != null:
			Game.hud.toast("TETHER LINK SEVERED", 1.5)


static func _from_xz(from: Variant, pt: Variant, fallback: Vector2) -> Vector2:
	if from is Vector3:
		return Vector2((from as Vector3).x, (from as Vector3).z)
	if from is Dictionary:
		var d: Dictionary = from
		return Vector2(float(d.get("x", fallback.x)), float(d.get("z", fallback.y)))
	if from is Object:
		return Vector2(float(from.get(&"x")), float(from.get(&"z")))
	if pt is Dictionary:
		var pd: Dictionary = pt
		return Vector2(float(pd.get("x", fallback.x)), float(pd.get("z", fallback.y)))
	return fallback


static func _pt_vec(pt: Variant, fallback: Vector3) -> Vector3:
	if pt is Dictionary:
		var d: Dictionary = pt
		return Vector3(float(d.get("x", fallback.x)), float(d.get("y", fallback.y)), float(d.get("z", fallback.z)))
	return fallback


func _tick_bay(d: Bay, dt: float) -> void:
	var want := d.stay or not d.queue.is_empty() or not d.out.is_empty() or d.hold > 0.0
	if d.queue.is_empty():
		d.hold = maxf(0.0, d.hold - dt)
	d.gap = maxf(0.0, d.gap - dt)
	var was := d.open_f
	var open_dur := 1.0 if not d.exit else (1.8 if d.stay else 1.05)
	d.open_f = move_toward(d.open_f, 1.0 if want and d.gap <= 0.3 else 0.0, dt / open_dur)
	if was == 0.0 and d.open_f > 0.0:
		audio.cue(SrAudio.SND_RUMBLE if d.exit else SrAudio.SND_GATE, d.pos + Vector3(0.0, 2.2, 0.0), 0.95, 55.0, 0.85 if d.exit else 1.05)
	_pose_leaf(d)

	if d.exit:
		d.status_mat.albedo_color = Color(0.35, 1.0, 1.0) * 2.2 if (d.stay or d.open_f > 0.0) else Color(1.0, 0.12, 0.06) * 1.8
		d.glow.light_color = Color(0.35, 0.95, 1.0) if d.stay else Color(1.0, 0.3, 0.1)
		d.glow.light_energy = 2.6 * d.open_f if d.stay else 1.0
	else:
		var k := 0.5 + 0.5 * sin(Game.time * 16.0)
		d.status_mat.albedo_color = Color(1.0, 0.45, 0.08) * (0.6 + 2.0 * k) if want else Color(0.25, 0.06, 0.04)
		d.glow.light_color = Color(1.0, 0.42, 0.08)
		d.glow.light_energy = (1.8 * (0.5 + 0.5 * k)) if want else 0.0

	if d.open_f >= 0.8 and not d.queue.is_empty() and d.gap <= 0.0:
		var kind: String = d.queue.pop_front()
		var right := Vector3.UP.cross(d.face)
		var lane := (float(d.out.size() % 2) - 0.5) * minf(1.6, d.w * 0.35)
		var at := d.pos - d.face * (d.depth * 0.72) + right * lane
		var r := spawn(kind, at, atan2(d.face.x, d.face.z))
		if r != null:
			r.set_meta(&"wave", d.tag)
			if r is WhActors.Bot:
				(r as WhActors.Bot).factory_arrival = true
				(r as WhActors.Bot).factory_arrival_speed = 3.6
				(r as WhActors.Bot).arrival_nx = d.face.x
				(r as WhActors.Bot).arrival_nz = d.face.z
			d.out.append({"r": r, "left": d.depth * 0.72 + 2.0})
			audio.cue(SrAudio.SND_DEPLOY, at + Vector3(0.0, 1.2, 0.0), 0.65, 34.0)
		d.gap = 0.65

	for i in range(d.out.size() - 1, -1, -1):
		var a: Dictionary = d.out[i]
		var r: Robot = a.r
		if r.dead or r.gone:
			_release(r)
			d.out.remove_at(i)
			continue
		var step := 3.6 * dt
		r.x += d.face.x * step
		r.z += d.face.z * step
		r.yaw = atan2(d.face.x, d.face.z)
		var g := world.ground_height(r.x, r.z, 0.4, r.y + 0.6)
		if g > -INF:
			r.y = g
		a.left = float(a.left) - step
		if float(a.left) <= 0.0:
			_release(r)
			d.out.remove_at(i)


func _pose_leaf(d: Bay) -> void:
	if d.exit and d.leaf_l != null and d.leaf_r != null:
		var right := Vector3.UP.cross(d.face)
		var slide := d.w * 0.25 + d.open_f * (d.w * 0.52)
		var base := d.pos + Vector3(0.0, d.h * 0.5, 0.0) - d.face * 0.15
		d.leaf_l.position = base - right * slide
		d.leaf_r.position = base + right * slide
		d.leaf_solid.set_off(d.open_f > 0.65)
	elif d.leaf_single != null:
		d.leaf_single.position.y = d.pos.y + d.h + d.open_f * (d.h - 0.2)
		d.leaf_solid.set_span(d.pos.y + d.open_f * (d.h - 0.2), d.pos.y + d.h + 0.5)
		d.leaf_solid.set_off(d.open_f > 0.55)


func _release(r: Robot) -> void:
	if r is WhActors.Bot:
		(r as WhActors.Bot).factory_arrival = false
	var P := Game.player
	if P != null and not r.dead:
		r._know(P.x, P.z)
		r.seen_t = 0.0
		r.set_(&"pursue")
