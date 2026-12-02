class_name DhNorth
extends Node3D
## THE DOZING HILLS' north (dh_level.gd; 2026-12-01, the rest of the level past the slice: docs/dozing_hills.md "The rest of the level"). What is here:
##   STONES     three mossy stepping stones from the island to the north shore (or swim it)
##   BURRS      the odd job (Spyro 2's locals): five purple burrs caught in the giant's fur round the north meadow, one up on the ring knoll. They twitch, so you spot them.
##              Only the blade cuts one out (bullets spring off). Tamsel (dh_tenders.gd) asks; when the last is out the giant sighs and she gives you the chest's key.
##   CHEST      the old locked chest on the hamlet's terrace (Spyro 1's chest and key): with the key it opens and its beads spill out.
##   THE YAWN   with the bells caught and the bad dreams under its chin popped (dh_dreams.gd site "chin"), the giant yawns: its mouth opens under the pink muzzle and its
##              warm breath rises in a column in front of it. Jump or glide into it and it carries Tommy up; glide on north to the crown.
##   THE CROWN  a tuft of fur on the bridge of the giant's nose where the Tenders' old bell-frame stands. Bring the bells there and they ring: the giant shuts its mouth and
##              smiles in its sleep, every bad dream left in the valley pops into beads, and the level is done (dhDone).
## Saved: dhBurr_<i>, dhKey (dh_tenders.gd), dhChest, dhYawn, dhCrown, dhDone.

const STONES: Array = [[-2.0, 109.6, -0.9], [1.0, 112.9, -0.6], [-1.0, 116.0, -0.3]]      # x, z, top
const STONE_R := 1.5
const BURRS: Array[Vector2] = [Vector2(-46.0, 128.0), Vector2(-8.0, 157.0), Vector2(25.0, 171.0), Vector2(47.0, 129.0), Vector2(-35.0, 150.0)]
const BURR_ID := 97800
const BURR_BEADS := 3
const CHEST_AT := Vector3(45.5, 0.0, 152.0)
const CHEST_YAW := -2.4
const CHEST_BEADS := 10            # 10-beads inside
const COLUMN := Vector2(0.0, 192.0)
const COLUMN_R := 3.2
const COLUMN_TOP := 39.0             # (over the plaza: from its top a glide north comes down on the crown, bot-measured 2026-12-01)
const LIFT := 10.0                 # how fast the breath carries him up
const CROWN := Vector3(0.0, 26.0, 228.0)
const CROWN_R := 9.0
const RING_R := 2.6                # walk in under the bell-frame to ring

var lv: DozingHillsLevel
var _burrs: Array[Dictionary] = []      # {i, node, target, solid, t, gone}
var _burr_hinted := false
var _chest_lid: Node3D
var _chest_open := 0.0
var _chest_told := false
var _mouth: Node3D
var _mouth_open := 0.0
var _yawn_t := -1.0                # the yawn starting (seconds into it)
var _column: MeshInstance3D
var _column_mat: ShaderMaterial
var _column_k := 0.0
var _motes: GPUParticles3D
var _breath: AudioStreamPlayer3D
var _frame_bells: Array[Node3D] = []
var _finale_t := -1.0
var _ring: AudioStreamPlayer3D
var _snd_cut: AudioStream
var _snd_yawn: AudioStream


func _init(level: DozingHillsLevel) -> void:
	lv = level
	name = "North"


func build() -> void:
	_snd_cut = _sfx("bubble_pop")
	_snd_yawn = _sfx("breath")
	_stones()
	_burrs_build()
	_chest()
	_giant_mouth()
	_column_build()
	_crown()
	if Game.story_get("dhYawn") and not Game.story_get("dhDone"):
		_mouth_open = 1.0
		_column_k = 1.0
		_yawn_t = 99.0


func _sfx(nm: String) -> AudioStream:
	var p := "res://assets/sfx/dozing_hills/%s.wav" % nm
	return load(p) if ResourceLoader.exists(p) else null


func _play3(st: AudioStream, at: Vector3, db: float = 0.0, pitch: float = 1.0) -> void:
	if st == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = st
	p.bus = &"SFX"
	p.position = at
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 20.0
	p.max_distance = 200.0
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _mesh(g: PlantBuild.Geo, mat: Material, at: Vector3, parent: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = g.mesh(mat)
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# ---------------------------------------------------------------- the stepping stones

func _stones() -> void:
	var stone := lv.pmat("knoll_stone", "stone", 1, Vector2(4.0, 0.4))
	var grass := lv.pmat("knoll_grass", "grass", 2, Vector2(0.42, 0.42))
	for i in STONES.size():
		var s: Array = STONES[i]
		var r := STONE_R
		var top := float(s[2])
		var col := PlantBuild.lathe(PackedVector2Array([Vector2(r * 0.85, -6.0), Vector2(r * 0.95, -2.0), Vector2(r * 1.02, -0.3)]),
			PackedInt32Array([0x6a5a7a, 0xc0b0c8, 0xffffff]), 9, 0, 0.0, 0.06, float(i) * 4.0, false)
		var cap := PlantBuild.lathe(PackedVector2Array([Vector2(r * 1.06, -0.4), Vector2(r * 0.96, -0.05), Vector2(r * 0.55, 0.14), Vector2(0.0, 0.2)]),
			PackedInt32Array([0xb0b8a0, 0xffffff]), 9, 0, 0.0, 0.03, float(i) * 6.0)
		var at := Vector3(float(s[0]), top, float(s[1]))
		_mesh(col, stone, at)
		_mesh(cap, grass, at)
		lv.world.add({"kind": "disc", "cx": at.x, "cz": at.z, "r": r, "bottom": top - 8.0, "top": top + 0.15, "tag": "floor"})


# ---------------------------------------------------------------- the burrs (the itch)

func _burr_geo() -> PlantBuild.Geo:
	var g := PlantBuild.blob(0.5, Vector3(1.0, 0.85, 1.0), 0.12, 0x5a2a8a, 0x9a5ad0, 4.0, 8, 6)
	var n := 16
	for k in n:
		var yy := 1.0 - 2.0 * (k + 0.5) / n
		var rr := sqrt(maxf(0.0, 1.0 - yy * yy))
		var a := k * 2.39996
		var d := Vector3(cos(a) * rr, yy * 0.85, sin(a) * rr).normalized()
		g.merge(PlantBuild.tube(PackedVector3Array([d * 0.4, d * 0.92]), 0.09, 0.01, 4, 0xc8d060, 0xf0f8a0, 0.0, 0.0, false))
	return g


func _burrs_build() -> void:
	var mesh := _burr_geo().mesh(lv.mats["vc"])
	for i in BURRS.size():
		var p := BURRS[i]
		var gone := Game.story_get("dhBurr_%d" % i)
		var b := {"i": i, "gone": gone, "t": randf() * 5.0, "node": null, "target": null, "solid": null}
		_burrs.append(b)
		lv.beads.reserve(BURR_BEADS * 2)      # (each sheds a few 2-beads when it is cut out)
		if gone:
			lv.beads.count_taken(BURR_BEADS * 2)
			continue
		var gy := lv.ground.ground_y(p.x, p.y)
		var mi := MeshInstance3D.new()
		mi.name = "Burr%d" % i
		mi.mesh = mesh
		mi.position = Vector3(p.x, gy + 0.42, p.y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		b["node"] = mi
		b["target"] = Target.new(BURR_ID + i, p.x, p.y, gy, {"r": 0.75, "h": 1.2, "max": 999.0, "hp": 999.0, "w": 0.0, "impervious": true, "on_hit": _burr_hit.bind(b)})
		b["solid"] = lv.world.add({"kind": "disc", "cx": p.x, "cz": p.y, "r": 0.6, "bottom": gy - 0.5, "top": gy + 0.9, "tag": "wall"})


func burrs_left() -> int:
	var n := 0
	for b: Dictionary in _burrs:
		if not bool(b["gone"]):
			n += 1
	return n


func _burr_hit(_pt: Variant, _from: Variant, _amount: float, b: Dictionary) -> void:
	if bool(b["gone"]):
		return
	var t: Target = b["target"]
	var bl: BladeSim = Game.combat.blade
	if not (bl.stage > 0 and bl.hit_ids.has(t)):
		b["t"] = 0.0      # (a bullet: it springs, the twitch plays)
		if not _burr_hinted:
			_burr_hinted = true
			Game.hud.toast("Burrs are springy. Cut them out with the blade.", 3.5)
		return
	b["gone"] = true
	Game.story_set("dhBurr_%d" % int(b["i"]))
	var mi: MeshInstance3D = b["node"]
	Game.fx.sparks(mi.position, 18, 3.0, null, 0xb070e8)
	Game.fx.sparks(mi.position, 8, 2.0, null, 0xf0f8a0)
	_play3(_snd_cut, mi.position, 0.0, 0.7)
	mi.queue_free()
	Game.combat.targets.erase(t)
	(b["solid"] as World.Solid).set_off(true)
	lv.beads._burst(mi.position + Vector3(0.0, 0.3, 0.0), 1, BURR_BEADS)
	var left := burrs_left()
	if left == 0:
		Game.hud.toast("The giant gives a long, happy sigh. Go and tell Tamsel.", 4.0)
		_play3(_snd_yawn, Vector3(0.0, 8.0, 190.0), 6.0, 0.55)
	else:
		Game.hud.toast("BURRS LEFT: %d" % left, 1.6)


# ---------------------------------------------------------------- the chest

func _chest() -> void:
	var gy := lv.ground.ground_y(CHEST_AT.x, CHEST_AT.z)
	var root := Node3D.new()
	root.name = "Chest"
	root.position = Vector3(CHEST_AT.x, gy, CHEST_AT.z)
	root.rotation.y = CHEST_YAW
	add_child(root)
	var vc: Material = lv.mats["vc"]
	var g := DhProps.box_geo(Vector3(0.0, 0.33, 0.0), Vector3(0.62, 0.33, 0.42), 0.0, 0x8a5434)
	for sx: float in [-0.42, 0.42]:      # gold bands, a lock plate
		g.merge(DhProps.box_geo(Vector3(sx, 0.34, 0.0), Vector3(0.06, 0.35, 0.44), 0.0, 0xe8b840))
	g.merge(DhProps.box_geo(Vector3(0.0, 0.5, 0.43), Vector3(0.11, 0.13, 0.03), 0.0, 0xffd860))
	_mesh(g, vc, Vector3.ZERO, root)
	_chest_lid = Node3D.new()
	_chest_lid.position = Vector3(0.0, 0.66, -0.42)      # the hinge, along its back edge
	root.add_child(_chest_lid)
	var lid := PlantBuild.Geo.new()
	for k in 5:      # a rounded lid: five staves
		var a0 := PI * k / 5.0
		var a1 := PI * (k + 1) / 5.0
		var c := Vector3(0.0, sin((a0 + a1) * 0.5) * 0.3, 0.42 - cos((a0 + a1) * 0.5) * 0.42)
		lid.merge(DhProps.box_geo(c, Vector3(0.64, 0.05, 0.14), 0.0, 0x9a6440 if k % 2 == 0 else 0x8a5434))
	for sx: float in [-0.42, 0.42]:
		lid.merge(DhProps.box_geo(Vector3(sx, 0.16, 0.42), Vector3(0.06, 0.18, 0.44), 0.0, 0xe8b840))
	_mesh(lid, vc, Vector3.ZERO, _chest_lid)
	lv.world.add({"kind": "box", "cx": CHEST_AT.x, "cz": CHEST_AT.z, "hx": 0.65, "hz": 0.65, "bottom": gy - 0.5, "top": gy + 0.75, "tag": "wall"})
	lv.beads.reserve(CHEST_BEADS * 10)
	if Game.story_get("dhChest"):
		lv.beads.count_taken(CHEST_BEADS * 10)
		_chest_open = 1.0
		_chest_lid.rotation.x = -1.9


func _chest_update(dt: float) -> void:
	var P := Game.player
	var d := Vector2(P.x - CHEST_AT.x, P.z - CHEST_AT.z).length()
	if not Game.story_get("dhChest"):
		if d < 2.0 and absf(P.y - lv.ground.ground_y(CHEST_AT.x, CHEST_AT.z)) < 1.5:
			if Game.story_get("dhKey"):
				Game.story_set("dhChest")
				_chest_open = 0.001
				var at := Vector3(CHEST_AT.x, lv.ground.ground_y(CHEST_AT.x, CHEST_AT.z) + 0.9, CHEST_AT.z)
				lv.beads._burst(at, 3, CHEST_BEADS)
				Game.fx.sparks(at, 30, 3.5, null, 0xffe070)
				_play3(_snd_cut, at, 2.0, 0.5)
				Game.hud.toast("THE OLD CHEST", 2.5)
			elif not _chest_told:
				_chest_told = true
				Game.hud.toast("Locked tight. Somebody must have its key.", 3.0)
		elif d > 4.0:
			_chest_told = false
	if _chest_open > 0.0 and _chest_open < 1.0:
		_chest_open = minf(1.0, _chest_open + dt * 2.2)
		var u := _chest_open
		_chest_lid.rotation.x = -1.9 * (1.0 - pow(1.0 - u, 3.0))


# ---------------------------------------------------------------- the yawn

## its mouth, under the pink muzzle: shut it is a dark crease; open, a deep plum oval with a pink tongue
func _giant_mouth() -> void:
	_mouth = Node3D.new()
	_mouth.name = "GiantMouth"
	_mouth.position = DhProps.MOUTH
	add_child(_mouth)
	var g := PlantBuild.blob(1.0, Vector3(1.0, 1.0, 0.35), 0.0, 0x1a0820, 0x3a1430, 0.0, 14, 8)
	g.merge(PlantBuild.blob(1.0, Vector3(0.62, 0.36, 0.3), 0.0, 0xd8607a, 0xf08aa0, 0.0, 10, 6), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.5, -0.12)))      # the tongue
	var mi := _mesh(g, lv.mats["vc"], Vector3.ZERO, _mouth)
	mi.extra_cull_margin = 16.0
	_mouth_pose()


func _mouth_pose() -> void:
	var o := _mouth_open
	_mouth.scale = Vector3(7.5 + 1.0 * o, 0.18 + 3.6 * o, 2.5)


func _column_build() -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = COLUMN_R
	cm.bottom_radius = COLUMN_R * 0.8
	cm.height = COLUMN_TOP
	cm.radial_segments = 16
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	_column_mat = ShaderMaterial.new()
	_column_mat.shader = load("res://levels/dozing_hills/dh_breath.gdshader")
	_column_mat.set_shader_parameter(&"strength", 0.0)
	_column = MeshInstance3D.new()
	_column.name = "YawnColumn"
	_column.mesh = cm
	_column.material_override = _column_mat
	_column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gy := lv.ground.ground_y(COLUMN.x, COLUMN.y)
	_column.position = Vector3(COLUMN.x, gy + COLUMN_TOP * 0.5, COLUMN.y)
	_column.visible = false
	add_child(_column)
	# motes carried up in it
	_motes = GPUParticles3D.new()
	_motes.amount = 36
	_motes.lifetime = 5.0
	_motes.emitting = false
	_motes.visibility_aabb = AABB(Vector3(-6.0, -2.0, -6.0), Vector3(12.0, COLUMN_TOP + 4.0, 12.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(COLUMN_R * 0.7, 0.5, COLUMN_R * 0.7)
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 8.0
	pm.initial_velocity_min = 8.0
	pm.initial_velocity_max = 11.0
	pm.gravity = Vector3.ZERO
	pm.color = Color(1.0, 0.9, 0.95, 0.7)
	_motes.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.18, 0.18)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	qm.material = mat
	_motes.draw_pass_1 = qm
	_motes.position = Vector3(COLUMN.x, gy + 0.5, COLUMN.y)
	add_child(_motes)
	if _snd_yawn != null:
		var st := (_snd_yawn as AudioStreamWAV).duplicate() as AudioStreamWAV
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(st.get_length() * st.mix_rate) - 1
		_breath = AudioStreamPlayer3D.new()
		_breath.stream = st
		_breath.bus = &"SFX"
		_breath.pitch_scale = 0.6
		_breath.unit_size = 18.0
		_breath.max_distance = 120.0
		_breath.volume_db = -2.0
		_breath.position = Vector3(COLUMN.x, gy + 6.0, COLUMN.y)
		add_child(_breath)


## the crown: a tall tuft of the giant's fur on the bridge of its nose, flat on top, with the Tenders' old bell-frame
func _crown() -> void:
	var r := CROWN_R
	var fur := PlantBuild.lathe(PackedVector2Array([Vector2(r * 0.7, -14.0), Vector2(r * 0.86, -8.0), Vector2(r * 0.97, -2.5), Vector2(r * 1.06, -0.6)]),
		PackedInt32Array([0x1e4a4a, 0x2e6e62, 0x5aa890, 0x5aa890]), 14, 0, 0.0, 0.07, 9.0, false)
	_mesh(fur, lv.mats["vc"], CROWN)
	var cap := PlantBuild.lathe(PackedVector2Array([Vector2(r * 1.1, -0.7), Vector2(r * 1.0, -0.05), Vector2(r * 0.6, 0.12), Vector2(0.0, 0.18)]),
		PackedInt32Array([0xb0b8a0, 0xffffff]), 14, 0, 0.0, 0.03, 4.0)
	_mesh(cap, lv.pmat("knoll_grass", "grass", 2, Vector2(0.42, 0.42)), CROWN)
	lv.world.add({"kind": "disc", "cx": CROWN.x, "cz": CROWN.z, "r": r, "bottom": CROWN.y - 14.0, "top": CROWN.y + 0.1, "tag": "floor"})
	# the bell-frame: four posts, a cross-beam with three hooks, a little dome roof with a pompom (the Tenders' own touch)
	var f := PlantBuild.Geo.new()
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		var p := Vector3(sin(a) * 1.5, 0.0, cos(a) * 1.5)
		f.merge(DhProps.box_geo(p + Vector3(0.0, 1.35, 0.0), Vector3(0.12, 1.35, 0.12), 0.0, 0x8a5434))
		f.merge(DhProps.box_geo(p + Vector3(0.0, 0.12, 0.0), Vector3(0.22, 0.12, 0.22), 0.0, 0x9a8aa8))
	f.merge(DhProps.box_geo(Vector3(0.0, 2.55, 0.0), Vector3(1.3, 0.1, 0.12), 0.0, 0xa06a44))
	f.merge(PlantBuild.lathe(PackedVector2Array([Vector2(2.3, 0.0), Vector2(2.1, 0.35), Vector2(1.5, 0.95), Vector2(0.7, 1.35), Vector2(0.0, 1.45)]),
		PackedInt32Array([0x3a8aa0, 0x5ac0c8, 0x8ae0e0]), 10, 6, 0.0, 0.02, 3.0), Transform3D(Basis.IDENTITY, Vector3(0.0, 2.7, 0.0)))
	f.merge(PlantBuild.blob(0.22, Vector3.ONE, 0.0, 0xfff6ff, 0xffffff, 0.0, 6, 4), Transform3D(Basis.IDENTITY, Vector3(0.0, 4.25, 0.0)))
	_mesh(f, lv.mats["vc"], CROWN)
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		lv.world.add({"kind": "disc", "cx": CROWN.x + sin(a) * 1.5, "cz": CROWN.z + cos(a) * 1.5, "r": 0.2, "bottom": CROWN.y, "top": CROWN.y + 2.7, "tag": "wall"})
	var bell := PlantBuild.lathe(PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.28, 0.1), Vector2(0.18, 0.32), Vector2(0.05, 0.42)]), PackedInt32Array([0xffc030, 0xffe070]), 9).mesh(lv.mats["vc"])
	for k in 3:
		var b := MeshInstance3D.new()
		b.mesh = bell
		b.position = CROWN + Vector3(-0.8 + k * 0.8, 2.0, 0.0)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.visible = Game.story_get("dhDone")
		add_child(b)
		_frame_bells.append(b)


func _yawn_update(dt: float) -> void:
	var P := Game.player
	if _yawn_t < 0.0 and not Game.story_get("dhDone") and Game.story_get("dhBells") and lv.dreams.site_done("chin"):
		_yawn_t = 0.0
		Game.story_set("dhYawn")
		_play3(_snd_yawn, DhProps.MOUTH, 10.0, 0.42)
		Game.hud.toast("The giant yawns...", 3.0)
		Game.rig.yaw = lerp_angle(Game.rig.yaw, atan2(COLUMN.x - P.x, COLUMN.y - P.z), 0.6)
	if _yawn_t >= 0.0 and _finale_t < 0.0:
		_yawn_t += dt
		_mouth_open = move_toward(_mouth_open, 1.0, dt * 0.45)
		if _yawn_t > 1.6:
			_column_k = move_toward(_column_k, 1.0, dt * 0.8)
	_mouth_pose()
	_column_mat.set_shader_parameter(&"strength", _column_k)
	_column.visible = _column_k > 0.01
	_motes.emitting = _column_k > 0.5
	if _breath != null:
		if _column_k > 0.1 and not _breath.playing:
			_breath.play()
		elif _column_k <= 0.1 and _breath.playing:
			_breath.stop()
	# the breath carries him: anywhere in the column up he goes, lifted off his feet if he walks in (gently slowing near its top, where he can glide off)
	if _column_k > 0.6 and not P.dead:
		var d := Vector2(P.x - COLUMN.x, P.z - COLUMN.y).length()
		var gy := lv.ground.ground_y(COLUMN.x, COLUMN.y)
		if d < COLUMN_R + 0.4 and P.y < gy + COLUMN_TOP:
			if P.grounded:
				P.grounded = false
				P.vy = maxf(P.vy, 5.0)
			var top_k := clampf((gy + COLUMN_TOP - P.y) / 6.0, 0.0, 1.0)
			var hold := 1.0 - exp(-4.0 * dt * top_k)      # (it holds him in the middle on the way up, and lets go at the top, where he glides off)
			P.vx = lerpf(P.vx, (COLUMN.x - P.x) * 1.2, hold)
			P.vz = lerpf(P.vz, (COLUMN.y - P.z) * 1.2, hold)
			P.vy = move_toward(P.vy, LIFT * top_k, 40.0 * dt)
			P.gliding = false
			P.hovered = false


# ---------------------------------------------------------------- the finale

func _finale_update(dt: float) -> void:
	var P := Game.player
	if _finale_t < 0.0:
		if Game.story_get("dhDone") or not Game.story_get("dhBells"):
			return
		var d := Vector2(P.x - CROWN.x, P.z - CROWN.z).length()
		if d < CROWN_R and P.y > CROWN.y - 0.5 and P.grounded and not Game.story_get("dhCrown"):
			Game.story_set("dhCrown")      # (up: the objective now says ring the bells)
		if d < RING_R and P.y > CROWN.y - 0.5:
			_finale_t = 0.0
			for b: Node3D in _frame_bells:
				b.visible = true
			_ring = AudioStreamPlayer3D.new()
			var p := "res://assets/sfx/dozing_hills/bells_loop.wav"
			if ResourceLoader.exists(p):
				_ring.stream = load(p)
				_ring.bus = &"SFX"
				_ring.volume_db = 6.0
				_ring.unit_size = 30.0
				_ring.position = CROWN + Vector3(0.0, 2.0, 0.0)
				add_child(_ring)
				_ring.play()
			Game.rig.yaw = PI      # (look back down the whole valley from up here)
		return
	_finale_t += dt
	var t := _finale_t
	for k in _frame_bells.size():
		_frame_bells[k].rotation.x = 0.5 * sin(t * 6.0 + k * 1.3) * maxf(0.0, 1.0 - t / 7.0)
	if t > 1.2:
		_mouth_open = move_toward(_mouth_open, 0.0, dt * 0.5)
		_column_k = move_toward(_column_k, 0.0, dt * 0.7)
	if t > 2.4 and t - dt <= 2.4:
		var h: Variant = lv.tenders.line("h_06", "Listen to it. Sleeping like a baby.")
		Game.hud.subtitle({"name": "GRANNY HUSH", "text": h if h is String else String(h["text"]), "speech": true, "dur": 3.5})
		if h is Dictionary:
			var ap := AudioStreamPlayer.new()
			ap.stream = load(String(h["clip"]))
			ap.bus = &"SFX"
			add_child(ap)
			ap.finished.connect(ap.queue_free)
			ap.play()
	if t > 3.2 and t - dt <= 3.2:
		lv.dreams.pop_all()
	if t > 5.0 and not Game.story_get("dhDone"):
		Game.story_set("dhDone")


func update(dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for b: Dictionary in _burrs:      # they twitch now and then (the itch), so you spot them
		if bool(b["gone"]):
			continue
		b["t"] = float(b["t"]) + dt
		var k := fmod(float(b["t"]), 2.6)
		var j := 0.18 * sin(k * 40.0) * maxf(0.0, 1.0 - k * 2.5)
		var mi: MeshInstance3D = b["node"]
		mi.scale = Vector3(1.0 + j, 1.0 - j, 1.0 + j)
		mi.rotation.y = t * 0.3 + float(b["i"])
	if not bool(_burrs.is_empty()) and Game.combat != null:
		for b: Dictionary in _burrs:
			var tg: Variant = b["target"]
			if tg != null and not bool(b["gone"]) and not Game.combat.targets.has(tg):
				Game.combat.targets.append(tg)
	_chest_update(dt)
	_yawn_update(dt)
	_finale_update(dt)
	# under the giant's face there is nowhere to be: a fall off the crown into its fur brings you back to the chin
	var P := Game.player
	if P.z > 199.5 and P.y < CROWN.y - 3.0 and not P.dead:
		lv.bo.teleport({"x": 0.0, "y": lv.ground.ground_y(0.0, 182.0) + 0.3, "z": 182.0, "yaw": 0.0})


func _exit_tree() -> void:
	if Game.combat == null:
		return
	for b: Dictionary in _burrs:
		var tg: Variant = b["target"]
		if tg != null:
			Game.combat.targets.erase(tg)
