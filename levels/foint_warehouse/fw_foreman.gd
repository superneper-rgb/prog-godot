class_name FwForeman
extends RefCounted
## THE FOREMAN (FOINT WAREHOUSE): the export loader that guards the apron. Its body is the old warehouse port's Foreman (assets/objects/foreman/fw_foreman.glb, copied
## out of that level's export by tools/foreman/extract_old_foreman.gd: the user rated the first code-built one far below it, 2026-11-23), at 0.85 scale and repainted
## in this level's colours by fw_foreman.gdshader over the old riveted plate maps: a yellow hull with orange hazard trim, graphite limbs, steel hydraulics, a red press
## fist, a pallet fork on its other arm, launcher pods on its shoulders, thrusters on its back and a flywheel eye behind two armoured lids.
## Built to the user's boss rules (cutscene-and-boss-feel): ONE attack at a time, each with its wind-up AND its mark on the floor (the slam's ring and the shockwave you
## jump, the fork's sweep arc, the mortar's circles, the charge's lane); after every attack the lids part and the eye opens for a few seconds (the weak point: hits there
## count 3x, armour 0.3x, and every hit drains the bar: no floors, no invulnerable stretches). A charge that hits a wall or a container stuns it, eye wide open. Every 12%
## of its hp knocked off it staggers and a health cell falls out of it. Three phases by hp: more attacks, quicker wind-ups, a few robots out of the docks.
## Boss space is the model's: +z its front, +x the press side ("_R" parts), -x the fork side ("_L"), in model units (x SCALE for metres).

const ID := 97100
const HP := 7000.0
const ARMOR := 0.3
const EYE := 3.0
const STAGGER_EVERY := 0.12
const CELL_HP := 30.0
const MODEL := "res://assets/objects/foreman/fw_foreman.glb"
const SCALE := 0.85                                  # model units -> metres: about 9.5 m to the top of its pods
const PRESS_REST := Vector3(5.2, 2.8, 3.0)
const FORK_REST := Vector3(-5.2, 3.1, 3.0)
const SLAM_AT := Vector3(2.6, 0.0, 6.2)              # where the press comes down, in front of the press-side foot
const FORK_PIVOT := Vector3(0.0, 1.0, 0.0)           # the sweep goes round its centre (torso frame), so the fork is where the hit is ...
const FORK_REACH := 5.7                              # ... at this radius; the tines reach 3 more
const SWEEP_R := 10.3                                # the sweep's outer reach from its centre (the fork tips, measured)
const EYE_AT := Vector3(0.0, 7.2, 3.7)               # the flywheel's centre (torso frame)
const POD_AT := Vector3(3.3, 10.4, -1.2)

var lv: FointWarehouseLevel
var kit: FwKit
var world: World
var root: Node3D
var torso: Node3D
var fm: Dictionary = {}     # part name ("FmHand_R", ...) -> its node
var _rest_scale: Dictionary = {}     # beam part -> its rest scale (x and z are its thickness)
var _paints: Array[ShaderMaterial] = []
var ring_mat: StandardMaterial3D      # the lamp ring round the eye
var core_mat: StandardMaterial3D      # the eye itself, lit when the lids part
var eye_light: OmniLight3D
var legs: Array = []        # per side: [planted foot (world, y 0), lift, side, foot yaw]
var solid: World.Solid
var t_body: Target
var t_legs: Target
var t_eye: Target

var x := 0.0
var z := 0.0
var yaw := PI
var home := Vector3.ZERO
var bounds := Rect2()
var hp := HP
var mode := "idle"          # idle | intro | fight | dying | dead
var move := ""              # walk | slam | sweep | mortar | charge | stun | recover | stagger
var mt := 0.0
var phase := 1
var order := 0
var exposed := 0.0          # 0..1 the eye's lids open
var lean := 0.0
var _stag := 0.0
var _flash := 0.0
var _gait := 0.0
var _speed := 0.0
var _wheel := 0.0
var _press := PRESS_REST
var _fork := FORK_REST
var _twist := 0.0
var _sink := 0.0
var _target := Vector3.ZERO
var _lane := Vector3.ZERO
var _hit_once := false
var _wave_r := -1.0
var _wave_hit := false
var _pod := 0
var _crates: Array = []     # {node, from, to, t, dur, mark}
var _cells: Array = []      # {node, p, t}
var _marks: Node3D
var _ring: MeshInstance3D
var _wave: MeshInstance3D
var _arc: MeshInstance3D
var _lane_m: MeshInstance3D
var _red: StandardMaterial3D
var _amber: StandardMaterial3D
var _death_t := 0.0
var on_phase: Callable      # (phase) -> the level sends its support
var dead := false
var dmg_log := {"body": 0.0, "legs": 0.0, "eye": 0.0, "eye_open": 0.0}      # (what each part has taken: for tuning with the bot)


func _init(p_lv: FointWarehouseLevel, at: Vector3, area: Rect2) -> void:
	lv = p_lv
	kit = p_lv.kit
	world = p_lv.world
	home = at
	bounds = area
	_build()
	reset()


# ---- the model ----------------------------------------------------------------------------------------------------------------------------------------------------------------

func _build() -> void:
	root = (load(MODEL) as PackedScene).instantiate()
	root.name = "Foreman"
	lv.add_child(root)
	root.scale = Vector3.ONE * SCALE
	var st: Array[Node] = [root]
	while not st.is_empty():
		var n: Node = st.pop_back()
		if n != root and String(n.name).begins_with("Fm"):
			fm[String(n.name)] = n
		st.append_array(n.get_children())
	torso = fm["FmTorso"]
	for k: String in fm:
		if k.begins_with("FmLeg") or k.begins_with("FmArm"):
			_rest_scale[k] = (fm[k] as Node3D).scale
	_paint()
	eye_light = kit.light(Vector3.ZERO, "amber", 1.0, 11.0, torso)
	eye_light.position = EYE_AT + Vector3(0, 0, 2.8)
	for s: String in ["L", "R"]:
		(fm["FmJet_" + s] as Node3D).visible = false
	# the floor marks: a ring for the slam, the shockwave, the sweep's arc, the charge's lane
	_marks = Node3D.new()
	lv.add_child(_marks)
	_red = StandardMaterial3D.new()
	_red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_red.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_red.albedo_color = Color(1.0, 0.12, 0.05, 0.7)
	_red.cull_mode = BaseMaterial3D.CULL_DISABLED
	_amber = _red.duplicate()
	_amber.albedo_color = Color(1.0, 0.5, 0.1, 0.8)
	_ring = _disc(2.8, 0.25, _red)
	_wave = _disc(1.0, 0.12, _amber)
	_arc = _sector(SWEEP_R * SCALE, 1.2, _red)
	_lane_m = MeshInstance3D.new()
	var qm := BoxMesh.new()
	qm.size = Vector3(5.0, 0.02, 1.0)
	_lane_m.mesh = qm
	_lane_m.material_override = _red
	_marks.add_child(_lane_m)
	for m: Node3D in [_ring, _wave, _arc, _lane_m]:
		m.visible = false
	# collision and the shootable parts
	solid = world.add({"kind": "box", "cx": home.x, "cz": home.z, "hx": 2.4, "hz": 2.4, "bottom": 0.0, "top": 10.6 * SCALE, "tag": "foreman"})
	t_body = _make_target(0, 2.6, 3.0, 6.0, "body")
	t_legs = _make_target(1, 2.4, 0.0, 3.0, "legs")
	t_eye = _make_target(2, 1.0, 5.1, 2.0, "eye")


## Repaint the old model: each mesh's imported material keeps its old name ("obc_..._289", "fmEyeLamp_298"), whose number says what it was; the part it belongs
## to picks the new colour. (The mesh node names can't carry it: the glTF import makes them unique by appending digits.)
func _paint() -> void:
	var cols := {
		"yellow": [Color(0.86, 0.6, 0.07), 0.2, 0.5],
		"orange": [Color(0.86, 0.33, 0.05), 0.2, 0.5],
		"graphite": [Color(0.085, 0.09, 0.1), 0.35, 0.45],
		"black": [Color(0.03, 0.03, 0.035), 0.3, 0.6],
		"steel": [Color(0.5, 0.51, 0.53), 0.8, 0.35],
		"red": [Color(0.55, 0.07, 0.04), 0.2, 0.48],
	}
	var made := {}        # "colour|texture id" -> material
	var means := {}       # texture -> its average brightness
	ring_mat = _glow(Color(1.0, 0.6, 0.15), 2.2)
	core_mat = _glow(Color(0.42, 0.9, 1.0), 2.5)
	var jet := StandardMaterial3D.new()
	jet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	jet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	jet.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	jet.albedo_color = Color(1.0, 0.62, 0.25, 0.85)
	jet.cull_mode = BaseMaterial3D.CULL_DISABLED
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
		match key:
			"M298":
				mi.material_override = ring_mat
				continue
			"M296":
				mi.material_override = core_mat
				continue
			"M293":
				mi.material_override = kit.b.mats["g_amber"]
				continue
			"M294":
				mi.material_override = jet
				continue
		var old := mi.get_active_material(0) as StandardMaterial3D
		if old == null or old.albedo_texture == null:
			continue
		var col := "yellow"
		match key:
			"M289", "M295":
				if part.begins_with("FmFoot") or part.begins_with("FmKnee") or part.begins_with("FmElbow") or part.begins_with("FmArmL") or part.begins_with("FmLegL") or key == "M295":
					col = "graphite"
				elif part == "FmHand_R":
					col = "red"
				elif part.begins_with("FmPod"):
					col = "orange"
			"M290":
				col = "graphite"
			"M291":
				col = "black"
			"M292":
				col = "steel"
			"M112", "M297":
				col = "steel" if part == "FmHand_L" else ("orange" if part.begins_with("FmPod") else "yellow")
		var tex := old.albedo_texture
		var id := "%s|%d" % [col, tex.get_instance_id()]
		if not made.has(id):
			if not means.has(tex):
				means[tex] = _mean(tex)
			var c: Array = cols[col]
			var m := ShaderMaterial.new()
			m.shader = preload("res://levels/foint_warehouse/fw_foreman.gdshader")
			m.set_shader_parameter(&"paint", c[0])
			m.set_shader_parameter(&"metal_paint", c[1])
			m.set_shader_parameter(&"rough", c[2])
			m.set_shader_parameter(&"plate", tex)
			m.set_shader_parameter(&"plate_mean", means[tex])
			m.set_shader_parameter(&"scuff", 0.3 if col == "steel" else 0.16)
			m.set_shader_parameter(&"foot_y", home.y)
			m.set_shader_parameter(&"noise_tex", kit.noise)
			m.set_shader_parameter(&"detail_n", kit.detail_n)
			made[id] = m
			_paints.append(m)
		mi.material_override = made[id]


static func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c * e
	return m


static func _mean(tex: Texture2D) -> float:
	var img := tex.get_image()
	if img == null:
		return 0.5
	if img.is_compressed():
		img.decompress()
	img.resize(16, 16, Image.INTERPOLATE_BILINEAR)
	var sum := 0.0
	for j in 16:
		for i in 16:
			var c := img.get_pixel(i, j)
			sum += c.r * 0.3 + c.g * 0.59 + c.b * 0.11
	return maxf(0.02, sum / 256.0)


## A flat ring (or disc, if `band` >= r) lying on the floor
func _disc(r: float, band: float, m: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 48
	var r0 := maxf(0.0, r - band)
	for i in n:
		var a0 := TAU * float(i) / float(n)
		var a1 := TAU * float(i + 1) / float(n)
		var p := [Vector3(cos(a0) * r0, 0, sin(a0) * r0), Vector3(cos(a0) * r, 0, sin(a0) * r), Vector3(cos(a1) * r, 0, sin(a1) * r), Vector3(cos(a1) * r0, 0, sin(a1) * r0)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p[k])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marks.add_child(mi)
	return mi


## A half-annulus in front (+z) of its node, out to r, `band` wide: the sweep's arc
func _sector(r: float, band: float, m: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 32
	for i in n:
		var a0 := PI * float(i) / float(n)
		var a1 := PI * float(i + 1) / float(n)
		var p := [Vector3(cos(a0) * 2.0, 0, sin(a0) * 2.0), Vector3(cos(a0) * r, 0, sin(a0) * r), Vector3(cos(a1) * r, 0, sin(a1) * r), Vector3(cos(a1) * 2.0, 0, sin(a1) * 2.0)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p[k])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marks.add_child(mi)
	return mi


func _make_target(k: int, r: float, y: float, h: float, part: String) -> Target:
	var t := Target.new(ID + k, home.x, home.z, y, {"r": r, "h": h, "max": 1e6, "hp": 1e6, "w": 0.0})
	t.boss = true
	t.heavy = true
	t.data["impervious"] = true
	t.data["foreman_part"] = part
	t.data["on_hit"] = func(_pt: Variant, from: Variant, amount: float) -> void: _hit(part, amount, from)
	return t


func bind(on: bool) -> void:
	var C := Game.combat
	if C == null:
		return
	for t: Target in [t_body, t_legs, t_eye]:
		C.targets.erase(t)
		if on:
			C.targets.append(t)


# ---- state -------------------------------------------------------------------------------------------------------------------------------------------------------------------

func reset() -> void:
	x = home.x
	z = home.z
	yaw = PI
	hp = HP
	mode = "idle"
	move = ""
	mt = 0.0
	phase = 1
	order = 0
	exposed = 0.0
	lean = 0.0
	_stag = 0.0
	_death_t = 0.0
	_sink = 0.0
	_twist = 0.0
	_press = PRESS_REST
	_fork = FORK_REST
	dead = false
	for c: Dictionary in _crates:
		(c.node as Node3D).queue_free()
		(c.mark as Node3D).queue_free()
	_crates.clear()
	for c: Dictionary in _cells:
		(c.node as Node3D).queue_free()
	_cells.clear()
	legs.clear()
	for s: float in [-1.0, 1.0]:
		legs.append([_home_foot(s), 0.0, s, yaw])
	root.visible = true
	eye_light.light_energy = FwKit.LIGHT_GAIN
	for m: Node3D in [_ring, _wave, _arc, _lane_m]:
		m.visible = false
	_wave_r = -1.0
	solid.set_off(false)
	solid.set_span(0.0, 10.6 * SCALE)
	_pose(0.0)
	_sync()


## Wake up and fight
func start() -> void:
	mode = "intro"
	mt = 0.0
	bind(true)


## A hit on one of its parts: armour takes a little, the open eye a lot. Every hit drains the bar.
func _hit(part: String, amount: float, from: Variant) -> void:
	if mode != "fight" and mode != "intro":
		return
	var m := ARMOR
	if part == "eye" and exposed > 0.5:
		m = EYE
	elif part == "legs":
		m = ARMOR * 0.8
	var d := amount * m
	dmg_log[part] = float(dmg_log[part]) + d
	if part == "eye" and m == EYE:
		dmg_log["eye_open"] = float(dmg_log["eye_open"]) + d
	hp = maxf(0.0, hp - d)
	_stag += d
	_flash = 1.0
	var C := Game.combat
	var p := Vector3(t_eye.x, t_eye.y + 0.9, t_eye.z) if part == "eye" else Vector3(x, 5.0, z)
	C.events.append({"t": "dmg", "x": p.x, "y": p.y + 0.5, "z": p.z, "amount": roundi(d), "kill": false, "crowd": false})
	C.events.append({"t": "hit", "x": p.x, "y": p.y, "z": p.z, "npc": false, "crowd": false, "robot": true, "ux": 0.0, "uz": 0.0, "gy": 0.0, "tid": ID})
	var new_phase := 3 if hp < HP * 0.33 else (2 if hp < HP * 0.66 else 1)
	if new_phase != phase:
		phase = new_phase
		if on_phase.is_valid():
			on_phase.call(phase)
	if hp <= 0.0:
		_die()
	elif _stag >= HP * STAGGER_EVERY and move != "stagger" and move != "stun":
		_stag = 0.0
		_begin("stagger")
		_drop_cell()


func _die() -> void:
	mode = "dying"
	move = ""
	mt = 0.0
	bind(false)
	for m: Node3D in [_ring, _wave, _arc, _lane_m]:
		m.visible = false


# ---- the fight ---------------------------------------------------------------------------------------------------------------------------------------------------------------

const ORDERS := {1: ["slam", "mortar", "slam", "sweep"], 2: ["slam", "charge", "mortar", "sweep", "charge"], 3: ["charge", "mortar", "slam", "sweep", "charge", "mortar"]}


func _quick() -> float:
	return 1.0 if phase == 1 else (0.88 if phase == 2 else 0.76)


## Boss space (model units) -> world, on the floor plane (ignores the torso's lean)
func _local(p: Vector3) -> Vector3:
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(fwd.z, 0, -fwd.x)       # boss +x in the world
	return Vector3(x, 0, z) + side * (p.x * SCALE) + fwd * (p.z * SCALE) + Vector3(0, p.y * SCALE, 0)


func _home_foot(s: float) -> Vector3:
	return _local(Vector3(s * 2.35, 0.0, 0.7))


func _begin(nm: String) -> void:
	move = nm
	mt = 0.0
	_hit_once = false
	var P := Game.player
	match nm:
		"slam":
			_target = _local(SLAM_AT)
		"charge":
			var d := Vector3(P.x - x, 0, P.z - z) if P != null else Vector3(0, 0, -1)
			_lane = d.normalized() if d.length() > 0.1 else Vector3(sin(yaw), 0, cos(yaw))
		"sweep":
			pass
		"mortar":
			_fire_mortar(3 if phase == 1 else (4 if phase == 2 else 6))


func update(dt: float, P: Player) -> void:
	_flash = maxf(0.0, _flash - dt * 4.0)
	_update_crates(dt, P)
	_update_cells(dt, P)
	_update_wave(dt, P)
	match mode:
		"idle":
			_pose(dt)
			return
		"intro":
			mt += dt
			exposed = 0.0
			_face(P, dt, 1.5)
			if mt > 2.4:
				mode = "fight"
				_begin("walk")
		"fight":
			_fight(dt, P)
		"dying":
			_dying(dt)
			return
		"dead":
			return
	_pose(dt)
	_sync()


func _fight(dt: float, P: Player) -> void:
	mt += dt
	var q := _quick()
	var want_open := 0.0
	match move:
		"walk":
			# close in (or keep its distance) and strafe a little, then the next attack
			var d := Vector3(P.x - x, 0, P.z - z) if P != null else Vector3.ZERO
			var dist := d.length()
			_face(P, dt, 1.4)
			var fwd := Vector3(sin(yaw), 0, cos(yaw))
			var side := Vector3(fwd.z, 0, -fwd.x) * (1.0 if int(mt * 0.5) % 2 == 0 else -1.0)
			var v := (fwd * (2.6 if dist > 12.0 else (-1.6 if dist < 7.0 else 0.0)) + side * 1.2)
			_step(v, dt)
			if mt > 1.6 * q:
				var list: Array = ORDERS[phase]
				_begin(String(list[order % list.size()]))
				order += 1
		"slam":
			var wind := 1.15 * q
			if mt < wind * 0.7:
				_face(P, dt, 2.2)
				_target = _local(SLAM_AT)
			_ring.visible = mt < wind
			_ring.position = _target + Vector3(0, 0.03, 0)
			_ring.scale = Vector3.ONE * (0.6 + 0.4 * clampf(mt / wind, 0.0, 1.0))
			if mt >= wind and not _hit_once:
				_hit_once = true
				_shake(0.7)
				Game.combat.events.append({"t": "explode", "x": _target.x, "y": 0.1, "z": _target.z, "r": 2.6})
				if P != null and not P.dead and Vector2(P.x - _target.x, P.z - _target.z).length() < 2.8 and P.y < 1.5:
					Game.combat.hurt_player(P, 18.0, _target.x, _target.z, "bolt")
				_wave_r = 2.6
				_wave_hit = false
			if mt > wind + 0.5:
				_begin("recover")
		"sweep":
			var wind := 1.25 * q
			_face(P, dt, 1.2 if mt < wind * 0.6 else 0.0)
			_arc.visible = mt < wind
			_arc.position = Vector3(x, 0.03, z)
			_arc.rotation.y = yaw - PI * 0.5
			if mt >= wind and mt < wind + 0.7:
				# the fork goes round the front, a half circle at knee height, from its side round to the press side
				var u := (mt - wind) / 0.7
				var a := yaw - PI * 0.5 + PI * u
				if P != null and not P.dead and not _hit_once:
					var to := Vector2(P.x - x, P.z - z)
					var r := to.length()
					var ang := atan2(to.x, to.y)
					var da := absf(wrapf(ang - a, -PI, PI))
					if r > 2.0 and r < SWEEP_R * SCALE and da < 0.35 and P.y < 0.8:
						_hit_once = true
						Game.combat.hurt_player(P, 20.0, x, z, "bolt")
						P.vx += to.x / maxf(r, 0.1) * 9.0
						P.vz += to.y / maxf(r, 0.1) * 9.0
						P.vy = maxf(P.vy, 5.0)
			if mt > wind + 1.0:
				_begin("recover")
		"mortar":
			_face(P, dt, 1.0)
			if mt > 1.9 * q:
				_begin("recover")
		"charge":
			var wind := 1.05 * q
			if mt < wind:
				yaw = lerp_angle(yaw, atan2(_lane.x, _lane.z), minf(1.0, dt * 6.0))
				lean = lerpf(lean, 0.18, dt * 4.0)
				_lane_m.visible = true
				_lane_m.position = Vector3(x, 0.03, z) + _lane * 15.0
				_lane_m.rotation.y = atan2(_lane.x, _lane.z)
				_lane_m.scale = Vector3(1, 1, 30.0)
			else:
				_lane_m.visible = false
				var go := _lane * 17.0 * dt
				var nx := x + go.x
				var nz := z + go.z
				solid.set_off(true)
				var stopped := not bounds.has_point(Vector2(nx, nz)) or world.blocked(nx + _lane.x * 2.4, nz + _lane.z * 2.4, 0.5, 3.0, 1.0, 0.0)
				solid.set_off(false)
				if stopped or mt > wind + 2.0:
					_shake(0.9)
					Game.combat.events.append({"t": "explode", "x": x + _lane.x * 2.8, "y": 1.5, "z": z + _lane.z * 2.8, "r": 2.2})
					lean = 0.0
					_begin("stun" if stopped else "recover")
				else:
					x = nx
					z = nz
					_gait += dt * 2.6
					_speed = 6.0
					if P != null and not P.dead and not _hit_once and Vector2(P.x - x, P.z - z).length() < 3.4 and P.y < 4.0:
						_hit_once = true
						Game.combat.hurt_player(P, 26.0, x, z, "bolt")
						P.vx += _lane.x * 14.0
						P.vz += _lane.z * 14.0
						P.vy = maxf(P.vy, 6.0)
		"recover", "stun", "stagger":
			want_open = 0.0 if move == "stagger" else 1.0      # (a stagger is a reel, not an opening: it opening the eye made staggers feed each other)
			var hold := (2.6 if move == "recover" else (4.0 if move == "stun" else 1.3)) * (1.0 if phase < 3 else 0.85)
			lean = lerpf(lean, -0.12 if move == "stagger" else (0.14 if move == "stun" else 0.0), dt * 4.0)
			_speed = 0.0
			if mt > hold:
				lean = 0.0
				_begin("walk")
	exposed = move_toward(exposed, want_open, dt * 3.0)
	lv.bo.boss_bar({"name": "THE FOREMAN", "f": hp / HP, "label": "SHOOT THE EYE" if exposed > 0.5 else ("STUNNED" if move == "stun" else ""), "hot": exposed > 0.5})


func _face(P: Player, dt: float, rate: float) -> void:
	if P == null:
		return
	_face_point(Vector3(P.x, 0, P.z), dt, rate)


func _face_point(p: Vector3, dt: float, rate: float) -> void:
	var want := atan2(p.x - x, p.z - z)
	yaw = lerp_angle(yaw, want, minf(1.0, dt * rate))


## Walk with velocity v (its stride follows), kept inside the apron and off containers.
func _step(v: Vector3, dt: float) -> void:
	var nx := x + v.x * dt
	var nz := z + v.z * dt
	solid.set_off(true)
	var free := bounds.grow(-4.5).has_point(Vector2(nx, nz)) and not world.blocked(nx, nz, 0.5, 3.0, 2.4, 0.0)
	solid.set_off(false)
	if free:
		x = nx
		z = nz
	_speed = v.length()
	_gait += dt * (0.8 + _speed * 0.3)


## Crates lobbed out of the shoulder pods, one pod then the other
func _fire_mortar(n: int) -> void:
	var P := Game.player
	if P == null:
		return
	for i in n:
		_pod += 1
		var from := _local(Vector3(POD_AT.x * (1.0 if _pod % 2 == 0 else -1.0), POD_AT.y, POD_AT.z))
		var a := TAU * float(i) / float(n) + randf() * 0.5
		var r := 0.0 if i == 0 else randf_range(3.0, 6.5)
		var to := Vector3(P.x + cos(a) * r, 0.0, P.z + sin(a) * r)
		to.x = clampf(to.x, bounds.position.x + 1.0, bounds.end.x - 1.0)
		to.z = clampf(to.z, bounds.position.y + 1.0, bounds.end.y - 1.0)
		var crate := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.9, 0.9, 0.9)
		crate.mesh = bm
		crate.material_override = kit.b.mats["p_orange"]
		lv.add_child(crate)
		var mark := _disc(2.3, 0.22, _red)
		mark.position = to + Vector3(0, 0.03, 0)
		_crates.append({"node": crate, "from": from, "to": to, "t": -float(i) * 0.22, "dur": 1.5, "mark": mark})


func _update_crates(dt: float, P: Player) -> void:
	var i := _crates.size() - 1
	while i >= 0:
		var c: Dictionary = _crates[i]
		c.t = float(c.t) + dt
		var u := clampf(float(c.t) / float(c.dur), 0.0, 1.0)
		var nd: Node3D = c.node
		nd.visible = float(c.t) > 0.0
		var from: Vector3 = c.from
		var to: Vector3 = c.to
		nd.position = from.lerp(to, u) + Vector3(0, sin(u * PI) * 9.0, 0)
		nd.rotation += Vector3(dt * 3.0, dt * 2.0, 0)
		(c.mark as Node3D).scale = Vector3.ONE * (0.5 + 0.5 * u)
		if u >= 1.0:
			Game.combat.events.append({"t": "explode", "x": to.x, "y": 0.2, "z": to.z, "r": 2.3})
			if P != null and not P.dead and Vector2(P.x - to.x, P.z - to.z).length() < 2.3 and P.y < 2.0:
				Game.combat.hurt_player(P, 16.0, to.x, to.z, "bolt")
			nd.queue_free()
			(c.mark as Node3D).queue_free()
			_crates.remove_at(i)
		i -= 1


## The slam's shockwave: a ring along the floor out to 15 m; jump it.
func _update_wave(dt: float, P: Player) -> void:
	if _wave_r < 0.0:
		_wave.visible = false
		return
	_wave_r += dt * 9.5
	_wave.visible = true
	_wave.position = _target + Vector3(0, 0.04, 0)
	_wave.scale = Vector3(_wave_r, 1.0, _wave_r)
	if P != null and not P.dead and not _wave_hit:
		var r := Vector2(P.x - _target.x, P.z - _target.z).length()
		if absf(r - _wave_r) < 0.7 and P.y < 0.45 and P.grounded:
			_wave_hit = true
			Game.combat.hurt_player(P, 12.0, _target.x, _target.z, "bolt")
	if _wave_r > 15.0:
		_wave_r = -1.0


## A health cell knocked out of it toward the player: it lands and waits; walk into it for CELL_HP.
func _drop_cell() -> void:
	var n := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.55, 0.55, 0.55)
	n.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.1, 0.4, 0.15)
	m.emission_enabled = true
	m.emission = Color(0.3, 1.0, 0.45)
	m.emission_energy_multiplier = 1.2
	n.material_override = m
	lv.add_child(n)
	var P := Game.player
	var to := Vector3(x, 0.4, z) + (Vector3(P.x - x, 0, P.z - z).normalized() * 6.0 if P != null else Vector3(0, 0, -6))
	_cells.append({"node": n, "p": to, "t": 0.0, "from": Vector3(x, 6.0, z)})


func _update_cells(dt: float, P: Player) -> void:
	var i := _cells.size() - 1
	while i >= 0:
		var c: Dictionary = _cells[i]
		c.t = float(c.t) + dt
		var u := clampf(float(c.t) / 0.8, 0.0, 1.0)
		var nd: Node3D = c.node
		nd.position = (c.from as Vector3).lerp(c.p, u) + Vector3(0, sin(u * PI) * 3.0, 0) + Vector3(0, 0.15 * sin(float(c.t) * 3.0) * float(u >= 1.0), 0)
		nd.rotation.y += dt * 2.0
		if u >= 1.0 and P != null and not P.dead and nd.position.distance_to(Vector3(P.x, P.y + 0.6, P.z)) < 1.3 and P.hp < P.max_hp:
			P.hp = minf(P.max_hp, P.hp + CELL_HP)
			nd.queue_free()
			_cells.remove_at(i)
		elif float(c.t) > 25.0:
			nd.queue_free()
			_cells.remove_at(i)
		i -= 1


func _shake(a: float) -> void:
	if Game.fx != null and Game.fx.has_method(&"shake"):
		Game.fx.call(&"shake", a)


## It reels, blasts pop off it, the wheel spins down, and it sinks onto its knees and slumps forward (the old Foreman's fall)
func _dying(dt: float) -> void:
	_death_t += dt
	lv.bo.boss_bar(null)
	exposed = 1.0
	if fmod(_death_t, 0.35) < dt:
		var p := Vector3(x, 0, z) + Vector3(randf_range(-2.5, 2.5), randf_range(3.5, 8.5), randf_range(-2.5, 2.5))
		Game.combat.events.append({"t": "explode", "x": p.x, "y": p.y, "z": p.z, "r": 1.6})
		_shake(0.3)
	var f := smoothstep(1.0, 3.4, _death_t)
	lean = f * 0.38
	_sink = f * 3.0
	_speed = 0.0
	_pose(dt)
	if _death_t > 3.6 and mode != "dead":
		mode = "dead"
		dead = true
		_shake(1.0)
		Game.combat.events.append({"t": "explode", "x": x, "y": 2.0, "z": z, "r": 4.5})
		ring_mat.albedo_color = Color(0.08, 0.03, 0.02)
		core_mat.albedo_color = Color(0.05, 0.05, 0.05)
		eye_light.light_energy = 0.0
		solid.set_span(0.0, (10.6 - 3.0) * SCALE)


# ---- posing (the old Foreman's rig: arm and leg beams stretched between joints each frame, after JS foreman-pose.js) -----------------------------------------------------

func _pose(dt: float) -> void:
	var q := _quick()
	var bob := absf(sin(_gait * PI)) * 0.22 * minf(1.0, _speed / 2.0)
	root.position = Vector3(x, home.y - _sink * SCALE, z)
	root.rotation = Vector3(0.0, yaw, 0.0)
	# where each hand wants to be this frame (model units), and how fast it gets there
	var press := PRESS_REST
	var fork := FORK_REST
	var fork_yaw := 0.0
	var twist := 0.0
	var pod := 0.0
	var jets := false
	var p_rate := 7.0
	var f_rate := 7.0
	var swing := sin(_gait * PI) * minf(1.0, _speed / 2.0)
	press.z += swing * 0.45
	fork.z -= swing * 0.45
	match move:
		"slam":
			var wind := 1.15 * q
			if mt < wind:
				var rise := smoothstep(0.0, wind * 0.75, mt)
				press = PRESS_REST.lerp(Vector3(SLAM_AT.x, 10.4, SLAM_AT.z - 0.4), rise)
				lean = lerpf(lean, -0.12 * rise, minf(1.0, dt * 8.0))
			else:
				press = Vector3(SLAM_AT.x, 1.15, SLAM_AT.z)
				p_rate = 45.0
				lean = lerpf(lean, 0.22, minf(1.0, dt * 12.0))
		"sweep":
			var wind := 1.25 * q
			var a := -PI * 0.5 * smoothstep(0.0, wind * 0.6, mt)
			var y := 1.0 + 2.2 * smoothstep(0.0, wind * 0.5, mt) * (1.0 - smoothstep(wind * 0.75, wind, mt))
			if mt >= wind:
				a = -PI * 0.5 + PI * clampf((mt - wind) / 0.7, 0.0, 1.0)
				f_rate = 40.0
			else:
				f_rate = 9.0
			twist = 0.55 * a
			var at := a - twist
			var ft := FORK_PIVOT + Vector3(sin(at), 0.0, cos(at)) * FORK_REACH
			ft.y = y
			fork = Basis(Vector3.UP, twist) * ft
			fork_yaw = a
		"mortar":
			var u := smoothstep(0.0, 0.5, mt) * (1.0 - smoothstep(1.4 * q, 1.9 * q, mt))
			pod = -0.45 * u
			lean = lerpf(lean, -0.1 * u, minf(1.0, dt * 6.0))
			press.y += 0.6 * sin(mt * 6.0) * u
			fork.y += 0.5 * u
		"charge":
			var u := smoothstep(0.0, 1.05 * q, mt)
			press = Vector3(5.5, 3.5 + u, 4.5)
			fork = Vector3(-5.5, 3.5 + u, 4.5)
			jets = mt >= 1.05 * q
		"stun":
			press = Vector3(5.0, 1.4, 2.6)
			fork = Vector3(-5.0, 1.6, 2.6)
			p_rate = 5.0
			f_rate = 5.0
		"stagger":
			press = Vector3(5.6, 4.2 + sin(mt * 19.0) * 0.6, 1.8)
			fork = Vector3(-5.6, 4.6 + cos(mt * 17.0) * 0.6, 1.8)
			p_rate = 14.0
			f_rate = 14.0
		"recover":
			p_rate = 4.0
			f_rate = 4.0
	var striking := move == "sweep" and mt >= 1.25 * q      # the fork is exactly where the hit is, not trailing it
	if dt <= 0.0 or striking:
		_press = press if dt <= 0.0 else _press.lerp(press, 1.0 - exp(-p_rate * dt))
		_fork = fork
		_twist = twist
	else:
		_press = _press.lerp(press, 1.0 - exp(-p_rate * dt))
		_fork = _fork.lerp(fork, 1.0 - exp(-f_rate * dt))
		_twist = lerpf(_twist, twist, 1.0 - exp(-(25.0 if move == "sweep" and mt >= 1.25 * q else 6.0) * dt))
	torso.position = Vector3(0.0, bob, 0.0)
	torso.rotation = Vector3(lean, _twist, 0.0)
	for s: String in ["L", "R"]:
		var pn: Node3D = fm["FmPod_" + s]
		pn.rotation.x = lerpf(pn.rotation.x, pod, minf(1.0, dt * 8.0)) if dt > 0.0 else pod
		(fm["FmShoulder_" + s] as Node3D).rotation.z = (1.0 if s == "R" else -1.0) * (0.12 + float(phase - 1) * 0.1)
		(fm["FmJet_" + s] as Node3D).visible = jets
	# the eye: the flywheel turns (faster while it is open), the lids part, the core lights
	var aperture := exposed if mode != "dead" else 0.0
	_wheel += dt * (4.0 if aperture > 0.5 else (0.0 if mode == "dead" else float(phase)))
	(fm["FmWheel"] as Node3D).rotation.z = _wheel
	(fm["FmPupil"] as Node3D).rotation.z = -_wheel
	(fm["FmPupil"] as Node3D).visible = aperture > 0.2
	(fm["FmCore"] as Node3D).visible = aperture > 0.05
	(fm["FmLid_L"] as Node3D).position = Vector3(0.0, 7.2 - aperture * 1.9, 4.35)
	(fm["FmLid_R"] as Node3D).position = Vector3(0.0, 7.2 + aperture * 1.9, 4.35)
	if mode != "dead":
		var hot := move == "slam" or move == "sweep" or move == "charge" or move == "mortar"
		var ring := Color(0.42, 0.9, 1.0) if aperture > 0.5 else (Color(1.0, 0.16, 0.06) if hot else Color(1.0, 0.6, 0.15))
		ring_mat.albedo_color = ring.lerp(Color(1.0, 1.0, 1.0), _flash * 0.6) * 1.5
		core_mat.albedo_color = Color(0.42, 0.9, 1.0).lerp(Color(1.0, 0.4, 0.2), _flash) * (2.0 + aperture * 1.5)
		eye_light.light_color = ring.lerp(Color(1.0, 0.95, 0.85), 0.55 if aperture > 0.5 else 0.0)
		eye_light.light_energy = (0.45 + aperture * 1.6) * FwKit.LIGHT_GAIN
	for m: ShaderMaterial in _paints:
		m.set_shader_parameter(&"flash", _flash * 0.5)
	# the arms, from shoulders that move with the torso
	var tx := torso.transform
	for side: float in [-1.0, 1.0]:
		var sk := "R" if side > 0.0 else "L"
		var J := _arm_joints(side, tx * Vector3(side * 4.7, 8.1, 0.0), _press if side > 0.0 else _fork)
		_beam("FmArmU_" + sk, J[0], J[1])
		_beam("FmArmL_" + sk, J[1], J[2])
		(fm["FmElbow_" + sk] as Node3D).position = J[1]
		_beam("FmArmR_" + sk, J[1] + Vector3(side * 0.45, 0.0, 0.0), J[2] + Vector3(side * 0.45, 0.0, 0.0))
		var h: Node3D = fm["FmHand_" + sk]
		h.position = J[2]
		h.rotation = Vector3(0.0, fork_yaw if side < 0.0 else _twist * 0.5, 0.0)
	# the legs: each foot stays planted until the stride lifts it toward its place under the hip
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var inv := root.transform.affine_inverse()
	for L: Array in legs:
		var s: float = L[2]
		var sk := "R" if s > 0.0 else "L"
		var home_foot := _home_foot(s)
		var foot: Vector3 = L[0]
		var phase_s := fmod(_gait + (0.0 if s < 0.0 else 0.5), 1.0)
		if mode == "dying" or mode == "dead":
			L[1] = maxf(0.0, float(L[1]) - dt * 5.0)
		elif foot.distance_to(home_foot) > 1.6 or (phase_s < 0.5 and _speed > 0.3 and foot.distance_to(home_foot) > 0.4):
			foot = foot.move_toward(home_foot + fwd * (_speed * 0.3), dt * (4.0 + _speed * 2.2))
			L[1] = minf(0.9, float(L[1]) + dt * 4.0)
			L[3] = lerp_angle(float(L[3]), yaw, minf(1.0, dt * 6.0))
		else:
			if float(L[1]) > 0.3 and float(L[1]) - dt * 5.0 <= 0.3:
				_shake(0.12)
			L[1] = maxf(0.0, float(L[1]) - dt * 5.0)
		L[0] = foot
		var p := inv * (foot + Vector3(0, home.y + float(L[1]), 0))
		var ft: Node3D = fm["FmFoot_" + sk]
		ft.position = p
		ft.rotation.y = float(L[3]) - yaw
		var a := Vector3(s * 2.1, 4.6 + bob, 0.0)
		var c := Vector3(p.x, p.y + 1.0, p.z)
		var b := (a + c) * 0.5 + Vector3(0.0, 0.25, 1.4)
		_beam("FmLegU_" + sk, a, b)
		_beam("FmLegL_" + sk, b, c)
		(fm["FmKnee_" + sk] as Node3D).position = b
		_beam("FmLegH_" + sk, a + Vector3(s * 0.65, 0.0, 0.0), c + Vector3(s * 0.65, 0.0, 0.0))
	# the collider follows it
	solid.place(x, z)


## A beam part (a unit box down its Y) stretched from a to b, its thickness kept
func _beam(nm: String, a: Vector3, b: Vector3) -> void:
	var node: Node3D = fm[nm]
	var d := b - a
	var len_ := maxf(0.001, d.length())
	var sc: Vector3 = _rest_scale[nm]
	sc.y = len_
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP, d / len_)).scaled_local(sc), (a + b) * 0.5)


## JS armJoints: shoulder, elbow, hand in boss space. The chassis is a keep-out volume: the press hand is pushed clear of it and its elbow lifted and brought
## forward until neither limb crosses it; the fork arm has fixed 5.3 links with its elbow bent away from the body.
static func _inside(p: Vector3) -> bool:
	return absf(p.x) < 3.6 and p.z > -3.2 and p.z < 5.4 and p.y > 3.8 and p.y < 10.6


static func _seg_hits(a: Vector3, b: Vector3) -> bool:
	for i in 17:
		if _inside(a.lerp(b, i / 16.0)):
			return true
	return false


static func _arm_joints(side: float, a: Vector3, hand: Vector3) -> Array[Vector3]:
	var c := hand
	if (side > 0.0 or c.y > 3.8) and c.y < 10.5 and absf(c.x) < 5.0 and c.z > -4.6 and c.z < 6.4:
		var dx := 5.0 - absf(c.x)
		var dz := 6.4 - c.z
		if dx <= dz:
			c.x = (signf(c.x) if c.x != 0.0 else side) * 5.0
		else:
			c.z = 6.4
	if side < 0.0:
		var d := c - a
		var ln := maxf(0.01, d.length())
		var u := d / ln
		var pv := Vector3(-1.0 + u.x * u.x, u.x * u.y, u.x * u.z)
		pv = pv.normalized() if pv.length() > 0.001 else Vector3.LEFT
		var bend := sqrt(maxf(0.0, 5.3 * 5.3 - ln * ln / 4.0))
		return [a, (a + c) * 0.5 + pv * bend, c]
	var b := (a + c) * 0.5 + Vector3(side * 1.1, 1.4, 0.0)
	for _k in 30:
		if not (_seg_hits(a, b) or _seg_hits(b, c)):
			break
		b.x = side * maxf(5.2, side * b.x)
		b.z += 0.8
		b.y += 0.45
	return [a, b, c]


func _sync() -> void:
	for t: Target in [t_body, t_legs]:
		t.x = x
		t.z = z
		t.bx = x
		t.bz = z
		t.kx = 0.0
		t.kz = 0.0
		t.hp = t.max
		t.dead = mode != "fight" and mode != "intro"
	var e := root.transform * (torso.transform * EYE_AT)
	t_eye.x = e.x
	t_eye.z = e.z
	t_eye.bx = e.x
	t_eye.bz = e.z
	t_eye.kx = 0.0
	t_eye.kz = 0.0
	t_eye.y = e.y - 1.0
	t_eye.hp = t_eye.max
	t_eye.dead = t_body.dead
