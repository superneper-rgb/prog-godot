class_name LtUnits
extends RefCounted
## THE LITTLE TABLE bespoke creature roster:
##   - Teacup Skitterer (aggressive porcelain teacup on spider legs, pops into saucer bursts)
##   - Kite-Drone (painted bamboo-and-silk twilight lantern kite firing bolts from aloft)
##   - Lord Kiln-Stride (Porcelain Colossus heavy guardian: 1.55x ceramic armor with golden kintsugi seams,
##     jumpable ceramic shockwave rings, AND live 1:20 linked table figurine ejection into the sea!)

class Harness:
	var r: Robot
	var kind := ""
	var root: Node3D
	var spin_a: Node3D = null
	var spin_b: Node3D = null
	var wave_cd := 4.4
	var wave_windup := 0.0
	var glow_light: OmniLight3D = null
	var ejected := false
	var eject_t := 0.0
	var eject_vel := Vector3.ZERO

class CeramicWave:
	var center := Vector3.ZERO
	var mesh: MeshInstance3D
	var mat: ShaderMaterial
	var r := 1.6
	var max_r := 18.0
	var speed := 9.8
	var hit := false

var level: Node3D
var world: World
var look: LtLook
var audio: LtAudio
var nav: LtNav = null
var bots: Array[Robot] = []
var colossus_bot: Robot = null
var _harnesses: Array[Harness] = []
var _waves: Array[CeramicWave] = []
var _root: Node3D
var _wave_mesh: TorusMesh


func _init(p_level: Node3D, p_world: World, p_look: LtLook, p_audio: LtAudio) -> void:
	level = p_level
	world = p_world
	look = p_look
	audio = p_audio
	_root = Node3D.new()
	_root.name = "LittleTableUnits"
	level.add_child(_root)

	_wave_mesh = TorusMesh.new()
	_wave_mesh.inner_radius = 0.86
	_wave_mesh.outer_radius = 1.00
	_wave_mesh.rings = 28
	_wave_mesh.ring_segments = 6


func left(tag: String) -> int:
	var n := 0
	for r in bots:
		if not r.dead and not r.gone and String(r.get_meta(&"wave", "")) == tag:
			n += 1
	return n


func clear() -> void:
	for h in _harnesses:
		if is_instance_valid(h.root):
			h.root.queue_free()
	_harnesses.clear()
	for w in _waves:
		if is_instance_valid(w.mesh):
			w.mesh.queue_free()
	_waves.clear()
	for r in bots:
		Game.despawn_enemy(r)
	bots.clear()
	colossus_bot = null


func get_harness(r: Robot) -> Harness:
	for h in _harnesses:
		if h.r == r:
			return h
	return null


func spawn(kind: String, at: Vector3, yaw: float, o: Dictionary = {}) -> Robot:
	var spec := {"no_respawn": true}
	var base_kind := "wh_robot"
	if kind == "skitterer":
		base_kind = "spider"
	elif kind == "kite":
		base_kind = ""
		spec["drone"] = true
	elif kind == "colossus":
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

	if kind == "skitterer":
		r.name = "TEACUP SKITTERER"
		r.max = 42.0
		r.hp = 42.0
		_attach_skitterer(r)
	elif kind == "kite":
		r.name = "KITE-DRONE"
		r.max = 65.0
		r.hp = 65.0
		if r is Drone:
			(r as Drone).calls = Drone.DRONE.call_max
		_attach_kite(r)
	elif kind == "colossus":
		r.name = "LORD KILN-STRIDE"
		r.visual_scale = 1.55
		r.r = 0.78
		r.h = 2.85
		r.max = 320.0
		r.hp = 320.0
		colossus_bot = r
		_attach_colossus(r)
	bots.append(r)
	return r


func _attach_skitterer(r: Robot) -> void:
	var h := Harness.new()
	h.r = r
	h.kind = "skitterer"
	h.root = Node3D.new()
	h.root.name = "SkitterCup_%d" % r.id
	_root.add_child(h.root)

	# Painted porcelain teacup shell sitting over the spider body + curved saucer rim + teacup handle
	var cup_m := CylinderMesh.new()
	cup_m.top_radius = 0.56
	cup_m.bottom_radius = 0.34
	cup_m.height = 0.48
	cup_m.radial_segments = 10
	var cup := MeshInstance3D.new()
	cup.mesh = cup_m
	cup.material_override = look.mats[&"porcelain_unit"]
	cup.position = Vector3(0.0, 0.52, 0.0)
	h.root.add_child(cup)

	var rim_m := TorusMesh.new()
	rim_m.inner_radius = 0.48
	rim_m.outer_radius = 0.58
	rim_m.rings = 12
	rim_m.ring_segments = 5
	var rim := MeshInstance3D.new()
	rim.mesh = rim_m
	rim.material_override = look.mats[&"brass"]
	rim.position = Vector3(0.0, 0.76, 0.0)
	h.root.add_child(rim)

	var handle_m := TorusMesh.new()
	handle_m.inner_radius = 0.14
	handle_m.outer_radius = 0.21
	handle_m.rings = 10
	handle_m.ring_segments = 5
	var handle := MeshInstance3D.new()
	handle.mesh = handle_m
	handle.material_override = look.mats[&"porcelain_unit"]
	handle.position = Vector3(0.0, 0.54, -0.48)
	handle.rotation.y = PI * 0.5
	h.root.add_child(handle)

	# Glowing swirling tea core peeking out of the cup rim
	var tea_m := CylinderMesh.new()
	tea_m.top_radius = 0.46
	tea_m.bottom_radius = 0.46
	tea_m.height = 0.04
	tea_m.radial_segments = 10
	var tea := MeshInstance3D.new()
	tea.mesh = tea_m
	tea.material_override = look.mats[&"tea"]
	tea.position = Vector3(0.0, 0.72, 0.0)
	h.root.add_child(tea)
	_harnesses.append(h)


func _attach_kite(r: Robot) -> void:
	var h := Harness.new()
	h.r = r
	h.kind = "kite"
	h.root = Node3D.new()
	h.root.name = "KiteFrame_%d" % r.id
	_root.add_child(h.root)

	# Swept dragon-kite diamond silk wings + bamboo crossbars + glowing lantern eye
	var wing_m := BoxMesh.new()
	wing_m.size = Vector3(1.55, 0.05, 0.75)
	for sx: float in [-1.0, 1.0]:
		var w := MeshInstance3D.new()
		w.mesh = wing_m
		w.material_override = look.mats[&"roof_unit"]
		w.position = Vector3(sx * 0.72, 0.24, -0.05)
		w.rotation.y = sx * 0.34
		w.rotation.z = -sx * 0.16
		h.root.add_child(w)

	var spine_m := BoxMesh.new()
	spine_m.size = Vector3(0.14, 0.12, 1.55)
	var sp := MeshInstance3D.new()
	sp.mesh = spine_m
	sp.material_override = look.mats[&"timber"]
	sp.position = Vector3(0.0, 0.22, -0.15)
	h.root.add_child(sp)

	var eye := MeshInstance3D.new()
	var em := BoxMesh.new()
	em.size = Vector3(0.30, 0.36, 0.30)
	eye.mesh = em
	eye.material_override = look.mats[&"lantern"]
	eye.position = Vector3(0.0, -0.06, 0.28)
	h.root.add_child(eye)

	# Trailing silk tail tassel
	h.spin_a = Node3D.new()
	h.spin_a.position = Vector3(0.0, 0.18, -0.90)
	h.root.add_child(h.spin_a)
	var tail := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.16, 0.04, 0.85)
	tail.mesh = tm
	tail.material_override = look.mats[&"brass"]
	tail.position = Vector3(0.0, 0.0, -0.42)
	h.spin_a.add_child(tail)

	_harnesses.append(h)


func _attach_colossus(r: Robot) -> void:
	var h := Harness.new()
	h.r = r
	h.kind = "colossus"
	h.root = Node3D.new()
	h.root.name = "ColossusKiln_%d" % r.id
	_root.add_child(h.root)

	# Glazed porcelain torso/pauldrons, tall pagoda-vase crown helm, and spinning gold kintsugi halo
	var chest_m := CylinderMesh.new()
	chest_m.top_radius = 0.68
	chest_m.bottom_radius = 0.52
	chest_m.height = 1.15
	chest_m.radial_segments = 10
	var chest := MeshInstance3D.new()
	chest.mesh = chest_m
	chest.material_override = look.mats[&"porcelain_unit"]
	chest.position = Vector3(0.0, 0.18, 0.0)
	h.root.add_child(chest)

	var pauldron_m := CylinderMesh.new()
	pauldron_m.top_radius = 0.28
	pauldron_m.bottom_radius = 0.42
	pauldron_m.height = 0.56
	pauldron_m.radial_segments = 8
	for sx: float in [-1.0, 1.0]:
		var pm := MeshInstance3D.new()
		pm.mesh = pauldron_m
		pm.material_override = look.mats[&"porcelain_unit"]
		pm.position = Vector3(sx * 0.85, 0.65, 0.0)
		pm.rotation.z = -sx * 0.35
		h.root.add_child(pm)
		var ring_m := TorusMesh.new()
		ring_m.inner_radius = 0.36
		ring_m.outer_radius = 0.44
		ring_m.rings = 10
		ring_m.ring_segments = 4
		var rm := MeshInstance3D.new()
		rm.mesh = ring_m
		rm.material_override = look.mats[&"brass"]
		rm.position = Vector3(sx * 0.88, 0.48, 0.0)
		rm.rotation.z = -sx * 0.35
		h.root.add_child(rm)

	# Porcelain kiln vase-helm + gold brim
	var helm_m := CylinderMesh.new()
	helm_m.top_radius = 0.28
	helm_m.bottom_radius = 0.42
	helm_m.height = 0.62
	helm_m.radial_segments = 10
	var helm := MeshInstance3D.new()
	helm.mesh = helm_m
	helm.material_override = look.mats[&"porcelain_unit"]
	helm.position = Vector3(0.0, 1.25, 0.02)
	h.root.add_child(helm)

	var brim_m := CylinderMesh.new()
	brim_m.top_radius = 0.20
	brim_m.bottom_radius = 0.72
	brim_m.height = 0.16
	brim_m.radial_segments = 10
	var brim := MeshInstance3D.new()
	brim.mesh = brim_m
	brim.material_override = look.mats[&"roof_unit"]
	brim.position = Vector3(0.0, 1.54, 0.02)
	h.root.add_child(brim)

	# Orbiting sympathetic kintsugi halo behind shoulders (signals link to Little Table!)
	h.spin_a = Node3D.new()
	h.spin_a.position = Vector3(0.0, 0.75, -0.45)
	h.root.add_child(h.spin_a)
	var halo_m := TorusMesh.new()
	halo_m.inner_radius = 0.92
	halo_m.outer_radius = 1.02
	halo_m.rings = 16
	halo_m.ring_segments = 5
	var halo := MeshInstance3D.new()
	halo.mesh = halo_m
	halo.material_override = look.mats[&"glow_gold"]
	halo.rotation.x = PI * 0.5
	h.spin_a.add_child(halo)

	h.glow_light = OmniLight3D.new()
	h.glow_light.light_color = LtLook.GOLD
	h.glow_light.omni_range = 10.0
	h.glow_light.light_energy = 1.2
	h.glow_light.shadow_enabled = false
	h.root.add_child(h.glow_light)

	_harnesses.append(h)


## Voodoo Figurine Counterplay: knock Lord Kiln-Stride off the miniature island -> levitate real colossus into the sea!
func eject_colossus_into_sea(from_voodoo: bool = true) -> bool:
	var r := colossus_bot
	if r == null or r.dead or r.gone:
		return false
	var h := get_harness(r)
	if h != null and h.ejected:
		return false
	if h != null:
		h.ejected = true
		h.eject_t = 0.0
		var away := Vector3(r.x, 0.0, r.z - 48.0)
		away.y = 0.0
		if away.length_squared() < 0.01:
			away = Vector3.RIGHT
		else:
			away = away.normalized()
		h.eject_vel = Vector3(away.x * 22.0, 26.0, away.z * 16.0)
	if Game.combat != null:
		Game.combat.damage(r, 9999.0, Vector3(r.x, r.y, r.z), 0.0, null, false)
	if Game.fx != null:
		Game.fx.sparks(Vector3(r.x, r.y + 1.5, r.z), 26, 9.0, null, 0xf5be48)
		Game.fx.explosion(Vector3(r.x, r.y + 1.5, r.z), 3.2)
	if from_voodoo:
		audio.cue(LtAudio.SND_POWERUP, Vector3(r.x, r.y + 2.0, r.z), 0.95, 95.0, 0.85)
		Game.add_money(750)
		if Game.hud != null:
			Game.hud.toast("VOODOO SPLASH — LORD KILN-STRIDE CAST INTO SEA  +$750", 3.0)
		audio.announce("MORB", "morb_figurine", "Oh my, straight into the miniature pond! That saves us an awful lot of sweeping up ceramic shards.")
	return true


func update(dt: float, P: Player) -> void:
	var ev := Game.enemy_views
	var t := Game.time
	for i in range(_harnesses.size() - 1, -1, -1):
		var h := _harnesses[i]
		var r := h.r
		if not is_instance_valid(r) or r.gone:
			if is_instance_valid(h.root):
				h.root.queue_free()
			_harnesses.remove_at(i)
			continue
		if r.dead:
			if h.ejected and h.eject_t < 1.35:
				h.eject_t += dt
				h.eject_vel.y -= 28.0 * dt
				r.x += h.eject_vel.x * dt
				r.y += h.eject_vel.y * dt
				r.z += h.eject_vel.z * dt
				if is_instance_valid(h.root):
					h.root.position = Vector3(r.x, r.y + 1.6, r.z)
					h.root.rotation.x += dt * 4.5
					h.root.rotation.z += dt * 3.2
				if r.y < 8.6 and h.eject_t > 0.35 and Game.fx != null:
					Game.fx.sparks(Vector3(r.x, 8.6, r.z), 26, 10.5, null, 0x7ef2ea)
					Game.fx.ripple(r.x, 8.45, r.z, 5.5, 1.4, 0.85)
					h.eject_t = 9.0
					if is_instance_valid(h.root):
						h.root.visible = false
			else:
				if is_instance_valid(h.root):
					h.root.visible = false
			continue

		var anchor := Vector3(r.x, r.y + (0.0 if h.kind == "kite" else (0.1 if h.kind == "skitterer" else 1.55)), r.z)
		var yaw := r.face
		if ev != null:
			var v: Variant = ev.bot_by_id.get(r.id)
			if v != null and is_instance_valid(v):
				if v is RobotView or v is FointUnitView:
					var sp: Vector3 = v.spine_world()
					if sp.distance_squared_to(Vector3(r.x, r.y, r.z)) < 16.0:
						anchor = sp
				elif v is DroneView:
					var sp_d: Vector3 = (v as DroneView).spine_world()
					if sp_d.distance_squared_to(Vector3(r.x, r.y, r.z)) < 16.0:
						anchor = sp_d

		h.root.visible = true
		h.root.position = anchor
		h.root.rotation.y = yaw

		if h.kind == "kite" and is_instance_valid(h.spin_a):
			h.spin_a.rotation.y = sin(t * 7.5 + float(r.id)) * 0.32
		elif h.kind == "colossus":
			if is_instance_valid(h.spin_a):
				h.spin_a.rotation.z += dt * 1.4
			_tick_colossus(h, dt, P)

		# Keep pre-positioned Island 1 guardians calm while player is in Morb's Gazebo (>30m away & unhurt)
		if P != null and not P.dead and r.hp >= r.max and r.state != &"idle":
			if Vector2(P.x - r.x, P.z - r.z).length() > 30.0:
				r.set_(&"idle")

	_tick_waves(dt, P)


func _tick_colossus(h: Harness, dt: float, P: Player) -> void:
	var r := h.r
	if P == null or P.dead:
		return
	var dist_xz := Vector2(P.x - r.x, P.z - r.z).length()
	if dist_xz > 26.0:
		return
	if h.wave_windup > 0.0:
		h.wave_windup -= dt
		if is_instance_valid(h.glow_light):
			h.glow_light.light_energy = 1.2 + 2.8 * (1.0 - maxf(0.0, h.wave_windup))
		if h.wave_windup <= 0.0:
			_emit_ceramic_wave(Vector3(r.x, r.y + 0.25, r.z))
			h.wave_cd = 3.8 if r.hp < r.max * 0.5 else 5.2
			if is_instance_valid(h.glow_light):
				h.glow_light.light_energy = 1.2
		return
	h.wave_cd -= dt
	if h.wave_cd <= 0.0:
		h.wave_windup = 0.72
		audio.cue(LtAudio.SND_BELL, Vector3(r.x, r.y + 1.5, r.z), 0.7, 45.0, 0.78)


func _emit_ceramic_wave(pos: Vector3) -> void:
	var w := CeramicWave.new()
	w.center = pos
	w.mat = look.make_spectral_mat(2.0, LtLook.GOLD, 0.82)
	w.mesh = MeshInstance3D.new()
	w.mesh.mesh = _wave_mesh
	w.mesh.material_override = w.mat
	w.mesh.position = pos
	w.mesh.scale = Vector3(1.5, 1.35, 1.5)
	_root.add_child(w.mesh)
	_waves.append(w)
	audio.cue(LtAudio.SND_SMASH, pos, 0.72, 48.0, 0.92)


func _tick_waves(dt: float, P: Player) -> void:
	for i in range(_waves.size() - 1, -1, -1):
		var w := _waves[i]
		w.r += w.speed * dt
		if w.r >= w.max_r:
			w.mesh.queue_free()
			_waves.remove_at(i)
			continue
		w.mesh.scale = Vector3(w.r, 1.45, w.r)
		w.mat.set_shader_parameter(&"pulse", clampf(1.0 - w.r / w.max_r, 0.0, 1.0))
		if P != null and not P.dead and not w.hit:
			var dist := Vector2(P.x - w.center.x, P.z - w.center.z).length()
			if absf(dist - w.r) < 0.95 and absf(P.y - w.center.y) < 1.15:
				w.hit = true
				if Game.combat != null:
					Game.combat.hurt_player(P, 12.0, w.center.x, w.center.z, "laser")
