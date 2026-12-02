class_name CrystalbackView
extends RefCounted
## THE CRYSTAL-BACK on screen (the sim: enemies/crystalback.gd, 2026-11-30). The model is the user's pick, built and rigged in Blender (tools/crystalback/build.py, rig.py) and
## loaded from assets/swamp/crystalback/: one skinned mesh per material on a flat skeleton, every bone posed here each frame in model space. The body's 20 spine bones ride a
## curve from deep under the water up to the back of its skull, so it comes up out of its pool in one long arc and sways there; the head, jaw, eyes, lids and gill flaps
## are posed on their pivots. On top of what the sim decides (where its head is, where it looks, how wide its jaw), this is what makes it alive:
##   breach   it heaves up out of the water nose to the sky, comes over roaring with its jaw wide and its gills flared, shaking, water streaming off it, and settles (springs,
##            so it overshoots); it is wet for a few seconds after, glossier and darker.
##   idle     it breathes (gill flaps open and close), blinks (sometimes twice), its eyes follow you on their own ahead of its head and flick about, its jaw works now and then,
##            its head tilts, a slow wave runs down its body, its crystals pulse with a heartbeat. Its head lags a little behind where it turns.
##   beam     it draws its head back as the light runs up its crystals from the tail to the crest, its pupils narrow, its gills flare; firing, it strains and trembles, eyes slitted.
##   shards   it rears, eyes wide, hissing, while the light runs up its back, then whips its head forward and the crystals fly off its back in high arcs, each to a pink ring on
##            the ground, and burst there one after another.
##   strike   it coils back, eyes wide, and lunges with its jaw open; the jaws snap shut as they land, and it hangs there dazed, jaw slack, before it pulls back up.
##   hit      a hit jolts its head back and away from where it landed, and a heavy one makes it squeeze its eyes shut.
##   dive     it arches over and goes in nose first, its back rolling under after it.
##   death    it thrashes, rolls and falls across the water and sinks, its crystals going out one by one from the crest down and its eyes dimming.
## Also the beam (from between its jaws) with its scorched trail and steam, the bubbles and glow before it comes up, the wake while it swims. Gameplay never reads any of this.

const PINK := 0xff4fc0             # its crystals' light (sw_crystals.gd's magenta, a shade warmer)
const CORE := 0xffe4f6
const SCORCH := 0xc8285e
const SND := "res://assets/sfx/gullet/"
const DIR := "res://assets/swamp/crystalback/"
const SKIN := preload("res://enemies/crystalback_skin.gdshader")
const CRYS := preload("res://enemies/crystalback_crystal.gdshader")
const EYE := preload("res://enemies/crystalback_eye.gdshader")
const TRAIL_N := 30
const TRAIL_LIFE := 2.6
# the model (tools/crystalback/rig.py; built along +y in Blender, here the snout points along -z, the tail at the origin, its back up)
const NECK := 16.0                 # the neck meets the skull this far from the tail
const SPINE_N := 20                # spine00 .. spine19, 0.8 m apart
const SPINE_STEP := 0.8
const MOUTH := Vector3(0.0, -0.12, -19.0)       # between its jaws: where the beam comes out
const JAW_REST := 0.279            # (16 degrees: the model was built with its jaw this far open)
const GAZE := [Vector3(-0.6715, 0.5909, -0.4472), Vector3(0.6715, 0.5909, -0.4472)]      # where each eye looks at rest (left, right)
const LID_AX := [Vector3(0.5543, 0.0, -0.8323), Vector3(-0.5543, 0.0, -0.8323)]         # the axis each eye's lids turn about (across the eye)
const SIDE_K := [-1.0, 1.0]        # left, right

static var _scene: PackedScene = null
static var _mats: Dictionary = {}
static var _snd: Dictionary = {}
static var _shard_mesh: ArrayMesh = null
static var _shard_mat: StandardMaterial3D = null

var R: Robot
var T: Robot
var culled := false
var root: Node3D
var model: Node3D
var skel: Skeleton3D
var meshes: Array[MeshInstance3D] = []
var skin_mis: Array[MeshInstance3D] = []
var crys_mi: MeshInstance3D
var eye_mi: MeshInstance3D
var rest: Array[Transform3D] = []
var b_spine := PackedInt32Array()
var b_head := -1
var b_jaw := -1
var b_eye := PackedInt32Array()
var b_lidup := PackedInt32Array()
var b_lidlo := PackedInt32Array()
var b_gill := PackedInt32Array()
var crys_light: OmniLight3D
var hit_light: OmniLight3D
var beam_core: MeshInstance3D
var beam_glow: MeshInstance3D
var dot_mouth: MeshInstance3D
var dot_hit: MeshInstance3D
var lurk: MeshInstance3D
var trail: Array[MeshInstance3D] = []
var trail_age := PackedFloat32Array()
var trail_i := 0
var hum: AudioStreamPlayer
var shard_mi: Array[MeshInstance3D] = []
var shard_ring: Array[MeshInstance3D] = []
var shard_seen := PackedInt32Array()     # the throw each shard last showed (a new `n`: it has just been flung)
var shard_fx := 0.0

var t := 0.0
var prev_mv := &""
var prev_flash := 0.0
var prev_dead := false
var prev_strike := false
var prev_under := true
var fx_t := 0.0
var trail_t := 0.0
var ring_t := 0.0
var drip_t := 0.0
var last_mark := Vector3.INF
var pain_t := 0.0
var fell := false
var dive_splash := false
var neck_mid := Vector3.ZERO
var head_at := Vector3.ZERO
var mouth_at := Vector3.ZERO
var H := Transform3D.IDENTITY      # the head: model space -> world
# its pose, smoothed (springs: it overshoots and settles rather than snapping)
var s_yaw := AnimKit.Spring.new(70.0, 0.55)
var s_pitch := AnimKit.Spring.new(90.0, 0.5)
var s_hh := AnimKit.Spring.new(90.0, 0.5)
var s_lean := AnimKit.Spring.new(90.0, 0.55)
var s_jaw := AnimKit.Spring.new(260.0, 0.6)
var s_gill := AnimKit.Spring.new(90.0, 0.45)
var jolt := AnimKit.Spring.new(110.0, 0.32)        # a hit: the head knocked back ...
var flinch := AnimKit.Spring.new(80.0, 0.35)       # ... and away from where it landed (yaw)
var flinch_r := AnimKit.Spring.new(80.0, 0.3)      # (and rolled)
var dive_from := Vector4.ZERO      # where the head was as it began to dive (hh, lean, pitch)
# life
var blink_t := 2.0                 # to the next blink
var blink := 0.0                   # 0 open .. 1 shut
var blink_clock := -1.0            # this blink's clock (-1 between blinks)
var blink_twice := false           # the next blink comes twice
var squeeze := 0.0                 # a heavy hit: eyes screwed shut for a moment
var lid_up := 0.0
var lid_lo := 0.0
var gaze: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var flick := Vector3.ZERO          # the eyes' little jumps about
var flick_t := 1.0
var work_t := 4.0                  # to the next time its jaw works
var work := 0.0                    # the jaw's own clock while it works (0 between)
var work_kind := 0
var bite := -1.0                   # the strike's jaws snapping shut
var wet := 0.0
var spine_p := PackedVector3Array()      # where each spine bone is this frame


# ---- built once, at level load ----------------------------------------------------------------------------------------------------------------------------------------------

## the model, materials and sounds, and one of everything drawn for a moment out of sight so its pipelines exist before the fight (levels/swamp/swamp_level.gd)
static func warm(host: Node3D) -> void:
	_build()
	_sounds()
	var w := Node3D.new()
	w.name = "CrystalbackWarm"
	host.add_child(w)
	w.position = Vector3(0.0, -400.0, 0.0)
	var inst := _scene.instantiate() as Node3D
	w.add_child(inst)
	_dress(inst)
	for n: Node in inst.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).extra_cull_margin = 16384.0
	var sh := MeshInstance3D.new()
	sh.mesh = _shard_mesh
	sh.material_override = _shard_mat
	w.add_child(sh)
	for mk: MeshInstance3D in [FxBeam.tube(PINK), FxBeam.dot(PINK), FxBeam.streak(SCORCH), FxBeam.disc(PINK), FxBeam.ring(PINK)]:
		mk.reparent(w, false)
		mk.visible = true
		mk.position = Vector3.ZERO
	host.get_tree().create_timer(2.5).timeout.connect(w.queue_free)


static func _build() -> void:
	if _scene != null:
		return
	_scene = load(DIR + "crystalback.glb") as PackedScene
	for k: String in ["body", "head"]:
		var m := ShaderMaterial.new()
		m.shader = SKIN
		m.set_shader_parameter(&"albedo_tex", load(DIR + "crystalback_%s.png" % k))
		m.set_shader_parameter(&"normal_tex", load(DIR + "crystalback_%s_n.png" % k))
		m.set_shader_parameter(&"use_normal", true)
		m.set_shader_parameter(&"normal_k", 0.8 if k == "body" else 0.5)
		m.set_shader_parameter(&"lift", 1.5)
		_mats["Body" if k == "body" else "Head"] = m
	var p := ShaderMaterial.new()
	p.shader = SKIN
	p.set_shader_parameter(&"vcol", true)
	p.set_shader_parameter(&"lift", 1.3)
	_mats["Parts"] = p
	var c := ShaderMaterial.new()
	c.shader = CRYS
	_mats["Crystals"] = c
	var e := ShaderMaterial.new()
	e.shader = EYE
	_mats["Eyes"] = e
	# a flung shard: a long six-sided crystal pointed at both ends, along -z (the way it flies), glowing its pink
	var soup := MeshBuild.Soup.new()
	var tip := MeshBuild.cylinder(0.0, 0.32, 0.75, 6)
	tip.translate(0.0, 0.375, 0.0)
	var butt := MeshBuild.cylinder(0.32, 0.0, 0.35, 6)
	butt.translate(0.0, -0.175, 0.0)
	for g: MeshBuild.Geo in [tip, butt]:
		g.rotate_x(-PI / 2.0)
		soup.add(g, 0, 0, Color.WHITE, true)
	_shard_mesh = soup.commit()
	_shard_mat = StandardMaterial3D.new()
	_shard_mat.albedo_color = PlantBuild.lin(0x8a1a5c)
	_shard_mat.roughness = 0.15
	_shard_mat.emission_enabled = true
	_shard_mat.emission = PlantBuild.lin(PINK)
	_shard_mat.emission_energy_multiplier = 2.6


static func _dress(inst: Node) -> void:
	for n: Node in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var m: Material = _mats.get(String(mi.name))
		if m != null:
			mi.material_override = m


static func _sounds() -> void:
	if not _snd.is_empty():
		return
	for nm: String in ["breach", "roar", "charge", "beam", "dive", "strike", "pain", "death"]:
		var p := SND + nm + ".wav"
		if ResourceLoader.exists(p):
			var st := load(p) as AudioStream
			if nm == "beam" and st is AudioStreamWAV:
				var w := (st as AudioStreamWAV).duplicate() as AudioStreamWAV
				w.loop_mode = AudioStreamWAV.LOOP_FORWARD
				w.loop_begin = 0
				w.loop_end = int(w.get_length() * w.mix_rate) - 1
				st = w
			_snd[nm] = st


# ---- one serpent ------------------------------------------------------------------------------------------------------------------------------------------------------------

func _init(p_r: Crystalback) -> void:
	R = p_r
	T = p_r
	_build()
	_sounds()
	root = Node3D.new()
	root.name = "Crystalback"
	Game.level.add_child(root)
	model = _scene.instantiate() as Node3D
	root.add_child(model)
	_dress(model)
	skel = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		meshes.append(mi)
		match String(mi.name):
			"Crystals":
				crys_mi = mi
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"Eyes":
				eye_mi = mi
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_:
				skin_mis.append(mi)
	for i in skel.get_bone_count():
		rest.append(skel.get_bone_rest(i))
	for i in SPINE_N:
		b_spine.append(skel.find_bone("spine%02d" % i))
	b_head = skel.find_bone("head")
	b_jaw = skel.find_bone("jaw")
	for sn: String in ["L", "R"]:
		b_eye.append(skel.find_bone("eye_" + sn))
		b_lidup.append(skel.find_bone("lidup_" + sn))
		b_lidlo.append(skel.find_bone("lidlo_" + sn))
		b_gill.append(skel.find_bone("gill_" + sn))
	crys_light = OmniLight3D.new()
	crys_light.light_color = PlantBuild.lin(PINK)
	crys_light.omni_range = 11.0
	crys_light.omni_attenuation = 1.4
	crys_light.shadow_enabled = false
	root.add_child(crys_light)
	hit_light = OmniLight3D.new()
	hit_light.light_color = PlantBuild.lin(PINK)
	hit_light.omni_range = 8.0
	hit_light.shadow_enabled = false
	hit_light.visible = false
	root.add_child(hit_light)
	beam_glow = FxBeam.tube(PINK)
	beam_core = FxBeam.tube(CORE)
	dot_mouth = FxBeam.dot(PINK)
	dot_hit = FxBeam.dot(PINK)
	lurk = FxBeam.disc(PINK)
	for i in TRAIL_N:
		trail.append(FxBeam.streak(SCORCH))
		trail_age.append(99.0)
	hum = AudioStreamPlayer.new()
	hum.bus = &"SFX"
	hum.stream = _snd.get("beam")
	hum.volume_db = -60.0
	root.add_child(hum)
	for i in Crystalback.SHARD_N:
		var sm := MeshInstance3D.new()
		sm.mesh = _shard_mesh
		sm.material_override = _shard_mat
		sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sm.visible = false
		root.add_child(sm)
		shard_mi.append(sm)
		shard_ring.append(FxBeam.ring(PINK))
		shard_seen.append(0)
	blink_t = randf_range(1.5, 4.0)
	spine_p.resize(SPINE_N)


func dispose() -> void:
	for n: Node in [root, beam_glow, beam_core, dot_mouth, dot_hit, lurk]:
		if is_instance_valid(n):
			n.queue_free()
	for n: MeshInstance3D in trail + shard_ring:
		if is_instance_valid(n):
			n.queue_free()


func set_culled(on: bool) -> void:
	if on == culled:
		return
	culled = on
	if is_instance_valid(root):
		root.visible = not on
	if on:
		for n: MeshInstance3D in [beam_glow, beam_core, dot_mouth, dot_hit, lurk] + shard_ring:
			if is_instance_valid(n):
				n.visible = false
		if is_instance_valid(hum):
			hum.stop()


func spine_world() -> Vector3:
	return neck_mid


func el_l_world() -> Vector3:
	return head_at


func sprite_world(_i: int) -> Vector3:
	return head_at


func muzzle_world(_kind: String = "") -> Vector3:
	return mouth_at


# ---- every frame ------------------------------------------------------------------------------------------------------------------------------------------------------------

func update(dt: float, _now: float, _fx: Variant) -> void:
	var G := R as Crystalback
	var F: FX = Game.fx
	var dead := G.state == &"dead"
	t += dt
	pain_t -= dt
	wet = maxf(0.0, wet - dt / 6.0)
	if not G.under and prev_under and not dead:      # it is coming up: start from under the water, not from where it went down
		for s: AnimKit.Spring in [s_yaw, s_pitch, s_hh, s_lean]:
			s.inited = false
			s.v = 0.0
		wet = 1.0
		drip_t = 3.0
	model.visible = not G.under or dead
	# ---- what the sim says, and the life on top of it ----
	var yaw := G.look_yaw
	var pitch := G.pitch
	var hh := G.hh
	var lean := G.lean
	var roll := 0.0
	var jaw := 0.08 + 0.5 * G.jaw      # (its mouth never quite shut: the teeth show)
	var gill := 0.12
	var sway := 0.3
	var arch := 0.0                    # the back bowed up out of the water (diving)
	var drop := 0.0                    # where the body comes out of the water, sunk this far (coming up, diving)
	var stiff := 90.0
	var lids_up := 0.0                 # 0 open .. 1 shut (negative: wide)
	var lids_lo := 0.0
	var slit := 1.0
	var wave := 0.0
	var glow := 0.75 + 0.35 * _beat(t)
	var shake := 0.0
	var breath := sin(t * TAU / 3.4)
	var mv := G.mv
	var mt := G.mt
	if dead:
		var d := G.dead_t
		if d < 1.1:      # it thrashes
			var k := 1.0 - d / 1.1
			yaw += sin(d * 11.0) * 0.6 * k
			hh = Crystalback.TOP + 1.0 + sin(d * 7.0) * 0.5
			pitch = -0.3 + sin(d * 9.0) * 0.3
			sway = 1.1 * k
			jaw = 0.4 + 0.5 * absf(sin(d * 8.0))
			gill = 1.0
			stiff = 400.0
		elif d < 2.3:    # it rolls and falls across the water
			var u := (d - 1.1) / 1.2
			yaw = lerp_angle(G.look_yaw, G.fall_yaw, smoothstep(0.0, 0.4, u))
			lean = lerpf(Crystalback.LEAN, G.fall_reach, u * u)
			hh = lerpf(Crystalback.TOP + 1.0, 0.3, u * u)
			pitch = lerpf(-0.3, 0.05, u)
			roll = u * 2.1
			sway = 0.0
			jaw = 0.5
			stiff = 600.0
		else:            # and sinks
			yaw = G.fall_yaw
			lean = G.fall_reach
			hh = 0.3
			pitch = 0.05
			roll = 2.1
			sway = 0.0
			jaw = 0.42
			gill = 0.0
			stiff = 600.0
			drop = smoothstep(3.2, 6.5, d) * (Crystalback.TOP + 4.0)
			hh = 0.3 - drop
		lids_up = minf(0.6, d * 0.2)
		slit = 1.8
		glow = maxf(0.0, 1.0 - d / 3.5)
	else:
		match mv:
			&"rise":     # it heaves up out of the water nose to the sky, comes over roaring, and settles
				var r := minf(1.0, mt / Crystalback.RISE_T)
				if r < 0.3:
					var e := 1.0 - pow(1.0 - r / 0.3, 3.0)
					hh = lerpf(-3.5, Crystalback.TOP + 2.4, e)
					lean = lerpf(Crystalback.LEAN + 1.2, Crystalback.LEAN + 0.3, e)
					pitch = -1.15
					drop = (1.0 - e) * 4.5
					jaw = 0.1
					gill = 0.0
					stiff = 900.0
					lids_up = -0.15
				elif r < 0.72:
					var k := (r - 0.3) / 0.42
					hh = Crystalback.TOP + 2.4 - 0.7 * k
					lean = Crystalback.LEAN + 0.3 - 0.3 * k
					pitch = lerpf(-1.15, -0.4, smoothstep(0.0, 0.45, k))
					jaw = 1.0 * smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.85, 1.0, k) * 0.5)
					gill = 1.0
					shake = 0.07 * sin(k * PI)
					glow = 1.6
					stiff = 260.0
					lids_up = -0.2
					slit = 0.6
				else:          # (the sim's loom pose from here: the springs carry it over and back)
					stiff = 60.0
					gill = 0.5
			&"loom":
				pass
			&"charge", &"swing":      # it draws its head back as the light runs up its back
				var ct: float = Crystalback.CHARGE_T[G.phase] if mv == &"charge" else Crystalback.SWEEP_T
				var u := minf(1.0, mt / ct)
				pitch -= 0.35 * smoothstep(0.0, 0.5, u) * (1.0 - smoothstep(0.75, 1.0, u))
				wave = u * 1.08
				gill = 0.2 + 0.8 * u
				slit = 1.0 - 0.65 * u
				lids_up = 0.25 * u
				sway = 0.3 + 0.5 * u
				shake = 0.012 * smoothstep(0.65, 1.0, u)
				glow = 0.8 + 0.6 * u
			&"beam", &"sweep":
				jaw = 0.8
				wave = 1.2
				gill = 1.0
				slit = 0.32
				lids_up = 0.42
				lids_lo = 0.3
				sway = 0.12
				shake = 0.018
				glow = 1.5 + 0.15 * sin(t * 31.0)
				lean -= 0.18 + 0.08 * sin(t * 17.0)
			&"hurl":     # it rears, eyes wide, hissing, as the light runs up its back to throw
				var u7 := minf(1.0, mt / float(Crystalback.HURL_T[G.phase]))
				wave = u7 * 1.08
				gill = 0.3 + 0.7 * u7
				slit = 1.0 - 0.5 * u7
				lids_up = -0.25 * u7
				sway = 0.3 + 1.2 * u7
				shake = 0.035 * u7
				glow = 0.8 + 1.0 * u7
				jaw += 0.07 * sin(t * 42.0) * u7
				stiff = 170.0
			&"hurled":   # its head thrown forward, jaws wide, its body still whipping
				var k7 := minf(1.0, mt / Crystalback.HURL_AFTER)
				if prev_mv != &"hurled":
					jolt.v += 6.5
					flinch.v += 2.0 * (1.0 if randf() < 0.5 else -1.0)
				jaw = 0.95
				gill = 1.0
				lids_up = -0.2
				sway = 1.5 * (1.0 - k7)
				glow = 1.6 - 0.8 * k7
				stiff = 320.0
			&"rear":     # it coils back, eyes wide, hissing
				var u3 := minf(1.0, mt / Crystalback.STRIKE_WIND)
				sway = 0.3 + 0.9 * u3
				gill = 1.0
				lids_up = -0.25
				slit = 0.45
				jaw += 0.06 * sin(t * 45.0) * u3
				stiff = 160.0
			&"strike":   # it lunges; the jaws snap shut as they land; it hangs there dazed
				stiff = 700.0
				jaw = 0.9
				gill = 0.8
				lids_up = -0.2
				if G.strike_hit and bite < 0.0:
					bite = 0.0
				if bite >= 0.0:
					bite += dt
					jaw = lerpf(0.75, 0.1, minf(1.0, bite / 0.06)) if bite < 0.25 else 0.1 + 0.3 * smoothstep(0.25, 0.7, bite)
					var daze := smoothstep(0.2, 0.5, bite)
					yaw += 0.09 * sin(t * 3.1) * daze
					roll = 0.12 * sin(t * 2.3) * daze
					lids_up = 0.45 * daze
					stiff = 120.0
			&"recoil":
				bite = -1.0
				stiff = 70.0
				lids_up = 0.2 * (1.0 - minf(1.0, mt / Crystalback.STRIKE_UP))
			&"dive":     # it arches over and goes in nose first, its back rolling under after it
				if prev_mv != &"dive":
					dive_from = Vector4(s_hh.x, s_lean.x, s_pitch.x, 0.0)
				var k6 := minf(1.0, mt / Crystalback.SINK_T)
				var e6 := k6 * k6 * (3.0 - 2.0 * k6)
				lean = dive_from.y + 5.0 * e6
				hh = lerpf(dive_from.x, -6.0, pow(k6, 1.5))
				pitch = lerpf(dive_from.z, 1.45, smoothstep(0.0, 0.6, k6))
				arch = 3.5 * sin(k6 * PI)
				drop = 4.0 * k6 * k6
				jaw = 0.05
				gill = 0.0
				stiff = 500.0
				lids_up = 0.3
		if mv != &"strike":
			bite = -1.0
	# idle life: breathing, the jaw working, the head tilting, blinking
	if not dead:
		gill = maxf(gill, 0.1 + 0.14 * (breath * 0.5 + 0.5))
		jaw += 0.025 * breath
		if mv == &"loom" or (mv == &"recoil" and mt > 0.3):
			roll += 0.07 * sin(t * 0.71) + 0.04 * sin(t * 1.93)
			pitch += 0.05 * sin(t * 0.53 + 2.0)
			jaw += _work(dt)
	_blink(dt, dead)
	var shut := maxf(blink, squeeze)
	lid_up = maxf(lids_up, shut) if shut > 0.0 else lids_up      # (negative: eyes wide)
	lid_lo = maxf(lids_lo, shut * 0.8)
	squeeze = maxf(0.0, squeeze - dt * 2.5)
	# a hit: the head jolts back and away from where it landed; a heavy one screws its eyes shut
	if G.flash > prev_flash + 0.2 and not dead:
		var big := minf(1.0, (G.last_dmg if G.last_dmg > 0.0 else 20.0) / 40.0)
		jolt.v -= 7.0 * big
		var away := signf(G.hit_x * cos(yaw) - G.hit_z * sin(yaw))      # (hit_x / hit_z: the way the hit drove it, robot.gd)
		if away == 0.0:
			away = 1.0
		flinch.v += away * 2.4 * big
		flinch_r.v += away * 3.0 * big
		if big > 0.35 or randf() < 0.3:
			squeeze = 1.0
		if pain_t <= 0.0 and randf() < 0.6:
			pain_t = 0.7
			_play("pain", head_at, 0.85, randf_range(0.92, 1.08))
	prev_flash = G.flash
	var jk := jolt.step(0.0, dt)
	var fk := flinch.step(0.0, dt)
	var fr := flinch_r.step(0.0, dt)
	# ---- the springs ----
	for s: AnimKit.Spring in [s_pitch, s_hh, s_lean]:
		s.k = stiff
	s_yaw.k = stiff * 0.8
	var yaw_s := s_yaw.x
	if s_yaw.inited:      # (the spring runs on the angle's nearest turn)
		yaw = yaw_s + wrapf(yaw - yaw_s, -PI, PI)
	yaw = s_yaw.step(yaw, dt) + shake * sin(t * 38.0) + fk * 0.12
	pitch = s_pitch.step(pitch, dt) + shake * 0.6 * sin(t * 29.0 + 1.0) + jk * 0.08
	hh = s_hh.step(hh, dt) + (0.0 if dead else sin(t * 1.1) * 0.18)
	lean = s_lean.step(lean, dt) + jk * 0.25
	roll += fr * 0.1
	s_jaw.k = 1400.0 if bite >= 0.0 and bite < 0.25 else 260.0
	var jaw_open := s_jaw.step(clampf(jaw, 0.0, 1.0), dt)
	gill = s_gill.step(gill, dt)
	# ---- the head ----
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var cp := cos(pitch)
	var dirv := Vector3(sin(yaw) * cp, -sin(pitch), cos(yaw) * cp)
	var headp := Vector3(G.base.x, G.water_y, G.base.y) + fwd * lean + Vector3.UP * hh
	var side := dirv.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.05 else Vector3(cos(yaw), 0.0, -sin(yaw))
	var up := side.cross(dirv)
	if roll != 0.0:
		side = side.rotated(dirv, roll)
		up = up.rotated(dirv, roll)
	H = Transform3D(Basis(side, up, -dirv), headp) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, NECK))
	head_at = headp
	mouth_at = H * MOUTH
	var W := Vector3(G.base.x, G.water_y - drop, G.base.y)
	_pose(W, headp, dirv, side, sway, arch, jaw_open, gill, dead, dt)
	# ---- what it shows ----
	var fl := G.flash
	for m: MeshInstance3D in skin_mis:
		m.set_instance_shader_parameter(&"flash", fl)
		m.set_instance_shader_parameter(&"wet", wet)
	var dark := 2.0
	if dead:
		dark = lerpf(1.05, -0.05, clampf((G.dead_t - 0.6) / 2.6, 0.0, 1.0))
	crys_mi.set_instance_shader_parameter(&"glow", glow)
	crys_mi.set_instance_shader_parameter(&"wave", wave)
	crys_mi.set_instance_shader_parameter(&"dark", dark)
	crys_mi.set_instance_shader_parameter(&"flash", fl)
	eye_mi.set_instance_shader_parameter(&"slit", slit)
	eye_mi.set_instance_shader_parameter(&"eye_glow", maxf(0.0, 1.0 - G.dead_t / 3.0) if dead else 1.0)
	crys_light.global_position = spine_p[17] + up * 2.4
	crys_light.light_energy = (0.35 + 0.55 * glow + 0.8 * wave) * (clampf(dark, 0.0, 1.0) if dead else 1.0)
	crys_light.visible = model.visible
	_moments(G, F, dead, headp, dt)
	_beam(G, F, dt)
	_trail(dt)
	_lurk(G, F, dt)
	_shards(G, F, dt)
	prev_mv = G.mv
	prev_dead = dead
	prev_under = G.under


## a slow heartbeat: two thumps, then rest
func _beat(x: float) -> float:
	var p := fposmod(x, 1.5)
	return exp(-pow((p - 0.1) / 0.06, 2.0)) + 0.6 * exp(-pow((p - 0.32) / 0.07, 2.0))


## blinking: every few seconds, now and then twice; a blink is 0.06 s closing, a moment shut, 0.09 s opening
func _blink(dt: float, dead: bool) -> void:
	blink = 0.0
	if dead:
		return
	if blink_clock < 0.0:
		blink_t -= dt
		if blink_t > 0.0:
			return
		blink_clock = 0.0
	blink_clock += dt
	var c := blink_clock
	if c < 0.06:
		blink = c / 0.06
	elif c < 0.1:
		blink = 1.0
	elif c < 0.19:
		blink = 1.0 - (c - 0.1) / 0.09
	else:
		blink_clock = -1.0
		if blink_twice:
			blink_twice = false
			blink_t = 0.12
		else:
			blink_twice = randf() < 0.22
			blink_t = randf_range(2.2, 6.0)


## its jaw working now and then while it watches you: a snap, or a quick chatter of its teeth
func _work(dt: float) -> float:
	if work <= 0.0:
		work_t -= dt
		if work_t > 0.0:
			return 0.0
		work = 0.0001
		work_kind = randi() % 2
		work_t = randf_range(3.5, 8.0)
	work += dt
	var o := 0.0
	if work_kind == 0:      # a slow gape and a snap
		o = 0.28 * smoothstep(0.0, 0.45, work) * (1.0 - smoothstep(0.55, 0.62, work))
		if work > 0.7:
			work = 0.0
	else:                   # chattering
		o = 0.07 * absf(sin(work * 22.0))
		if work > 0.45:
			work = 0.0
	return o


## the bones: the spine along its curve, then everything on the head
func _pose(W: Vector3, headp: Vector3, dirv: Vector3, side_h: Vector3, sway: float, arch: float, jaw_open: float, gill: float, dead: bool, dt: float) -> void:
	# the curve from the back of its skull down to where it comes out of the water, then on down into the deep (as points, head first, with the length along them)
	var L := maxf(W.distance_to(headp), 0.5)
	var c1 := W + Vector3.UP * (0.55 * L + arch)
	var c2 := headp - dirv * (0.42 * L)
	var flat := Vector3(dirv.x, 0.0, dirv.z)
	flat = flat.normalized() if flat.length() > 0.05 else Vector3(-side_h.z, 0.0, side_h.x)
	var sflat := Vector3(flat.z, 0.0, -flat.x)
	var P := PackedVector3Array()
	for j in 26:
		var u := 1.0 - float(j) / 25.0
		var a := 1.0 - u
		var q := W * (a * a * a) + c1 * (3.0 * a * a * u) + c2 * (3.0 * a * u * u) + headp * (u * u * u)
		q += sflat * (sway * sin(t * 1.3 + u * 4.2) * sin(u * PI))
		P.append(q)
	for j in range(1, 9):
		var k := float(j) / 8.0
		P.append(W + Vector3(0.0, -7.5 * k, 0.0) - flat * (3.0 * k * k))
	var n := P.size()
	var acc := PackedFloat32Array()
	acc.resize(n)
	var tg := PackedVector3Array()
	tg.resize(n)
	var sd := PackedVector3Array()
	sd.resize(n)
	for j in n:
		acc[j] = 0.0 if j == 0 else acc[j - 1] + P[j].distance_to(P[j - 1])
		tg[j] = (P[maxi(0, j - 1)] - P[mini(n - 1, j + 1)]).normalized()      # (toward the head)
	tg[0] = dirv
	var s_prev := side_h
	for j in n:
		var sv := s_prev - tg[j] * s_prev.dot(tg[j])
		sv = sv.normalized() if sv.length() > 1e-4 else s_prev
		sd[j] = sv
		s_prev = sv
	neck_mid = P[12]
	# each spine bone at its place along the body (its distance back from the skull)
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	var j0 := 0
	for i in range(SPINE_N - 1, -1, -1):
		var s := SPINE_STEP * i
		var a_ := NECK - s
		while j0 < n - 2 and acc[j0 + 1] < a_:
			j0 += 1
		var f := clampf((a_ - acc[j0]) / maxf(acc[j0 + 1] - acc[j0], 1e-4), 0.0, 1.0)
		var p := P[j0].lerp(P[j0 + 1], f)
		var over := a_ - acc[n - 1]
		var tv := tg[j0].lerp(tg[j0 + 1], f).normalized()
		if over > 0.0:      # (past the end of the curve: straight on)
			p = P[n - 1] - tg[n - 1] * over
			tv = tg[n - 1]
		var sv := sd[j0].lerp(sd[j0 + 1], f)
		sv = (sv - tv * sv.dot(tv)).normalized()
		var uv := sv.cross(tv)
		var Mi := Transform3D(Basis(sv, uv, -tv), p) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, s))
		var b := b_spine[i]
		skel.set_bone_pose(b, Mi * rest[b])
		spine_p[i] = p
		lo = lo.min(p)
		hi = hi.max(p)
	# the head, its jaw on its hinge, the eyes looking, the lids, the gill flaps
	skel.set_bone_pose(b_head, H * rest[b_head])
	var jr := rest[b_jaw]
	skel.set_bone_pose(b_jaw, H * _about(jr.origin, Vector3.RIGHT, -(lerpf(0.03, 0.66, jaw_open) - JAW_REST)) * jr)
	var E_ := (R as Crystalback).E
	var P_: Player = E_.P if E_ != null else null
	flick_t -= dt
	if flick_t <= 0.0:      # (its eyes jump about a little round what they look at)
		flick_t = randf_range(0.5, 1.6)
		flick = Vector3(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5), randf_range(-1.0, 1.0)) * 0.9
	var ease := 1.0 - exp(-dt * 22.0)
	for k in 2:
		var er := rest[b_eye[k]]
		var c := er.origin
		var g: Vector3 = GAZE[k]
		var q := Quaternion.IDENTITY
		if P_ != null and not dead:
			var to := (Vector3(P_.x, P_.y + 1.3, P_.z) + flick - H * c).normalized()
			var want := (H.basis.transposed() * to).normalized()
			var ang := g.angle_to(want)
			if ang > 1e-3:
				q = Quaternion.IDENTITY.slerp(Quaternion(g, want), minf(1.0, 0.45 / ang))      # (as far round as an eye turns)
		gaze[k] = gaze[k].slerp(q, ease)
		var gb := Basis(gaze[k])
		skel.set_bone_pose(b_eye[k], H * Transform3D(gb, c - gb * c) * er)
		var ax: Vector3 = LID_AX[k]
		var sk: float = SIDE_K[k]
		var lu := rest[b_lidup[k]]
		skel.set_bone_pose(b_lidup[k], H * _about(lu.origin, ax, sk * clampf(lid_up, -0.3, 1.0) * 0.8) * lu)
		var ll := rest[b_lidlo[k]]
		skel.set_bone_pose(b_lidlo[k], H * _about(ll.origin, ax, -sk * clampf(lid_lo, 0.0, 1.0) * 0.32) * ll)
		var gr := rest[b_gill[k]]
		skel.set_bone_pose(b_gill[k], H * _about(gr.origin, Vector3.UP, sk * gill * 0.6) * gr)
	lo = lo.min(headp - Vector3(5.0, 5.0, 5.0))
	hi = hi.max(headp + Vector3(5.0, 5.0, 5.0))
	var box := AABB(lo - Vector3(3.0, 3.0, 3.0), hi - lo + Vector3(6.0, 6.0, 6.0))
	for m: MeshInstance3D in meshes:
		m.custom_aabb = box


## a turn about an axis through a point (model space)
func _about(p: Vector3, axis: Vector3, ang: float) -> Transform3D:
	var b := Basis(axis.normalized(), ang)
	return Transform3D(b, p - b * p)


## the one-off moments: breaking the water, diving, the strike landing, dying
func _moments(G: Crystalback, F: FX, dead: bool, headp: Vector3, dt: float) -> void:
	var wy := G.water_y
	if F == null:
		return
	if dead and not prev_dead:
		_play("death", headp, 1.0)
		hum.stop()
	if dead:
		if not fell and G.dead_t >= 2.3:      # it comes down across the water
			fell = true
			var at := Vector3(G.base.x + sin(G.fall_yaw) * G.fall_reach, wy, G.base.y + cos(G.fall_yaw) * G.fall_reach)
			F._spray(60, at.x, at.z, wy, 9.0, 3.0, 1.2)
			F.ripple(at.x, wy, at.z, 7.5, 1.6, 0.5)
			F.ripple(G.base.x, wy, G.base.y, 5.0, 1.4, 0.4)
			F.shake = maxf(F.shake, 0.6)
			_play("dive", at, 1.0, 0.8)
		return
	if G.mv == &"rise" and prev_mv != &"rise":      # it bursts up out of the water
		F._spray(56, G.base.x, G.base.y, wy, 10.0, 3.0, 1.2)
		F._spray(24, G.base.x, G.base.y, wy, 4.0, 4.5, 0.9)
		F.ripple(G.base.x, wy, G.base.y, 6.5, 1.4, 0.5)
		F.ripple(G.base.x, wy, G.base.y, 3.5, 0.8, 0.4)
		F.shake = maxf(F.shake, 0.45)
		_play("breach", Vector3(G.base.x, wy + 1.0, G.base.y), 1.0)
	if G.mv == &"rise" and prev_mv == &"rise" and G.mt >= Crystalback.RISE_T * 0.3 and G.mt - dt < Crystalback.RISE_T * 0.3:
		_play("roar", headp, 1.0)      # (as it comes over, jaws wide)
	# water streaming off it as it comes up, dripping a while after
	if drip_t > 0.0:
		drip_t -= dt
		var r := G.mt / Crystalback.RISE_T if G.mv == &"rise" else 1.0
		var n := 3 if r < 0.4 else (2 if drip_t > 1.5 else 1)
		for i in n:
			var p := H * Vector3(randf_range(-0.6, 0.6), randf_range(-0.2, 0.6), -randf_range(16.2, 20.0))      # (off its head, or down its neck)
			if randf() < 0.6:
				p = spine_p[randi_range(8, SPINE_N - 1)] + Vector3(randf_range(-0.7, 0.7), randf_range(-0.3, 0.6), randf_range(-0.7, 0.7))
			if p.y > wy + 0.3:
				F._steam(p, Vector3(randf_range(-0.4, 0.4), randf_range(-0.6, 0.4) + (2.5 if r < 0.3 else 0.0), randf_range(-0.4, 0.4)), 0.9, 0.05 + randf() * 0.04, -0.3, 13.0)
	if G.mv == &"charge" and prev_mv != &"charge" or G.mv == &"swing" and prev_mv != &"swing":
		_play("charge", headp, 0.9)
	if G.mv == &"rear" and prev_mv != &"rear":
		_play("roar", headp, 0.7, 1.25)
	if G.mv == &"hurl" and prev_mv != &"hurl":
		_play("charge", headp, 0.8, 1.2)
	if G.mv == &"hurled" and prev_mv != &"hurled":
		_play("roar", headp, 0.9, 1.12)
		F.shake = maxf(F.shake, 0.25)
		for i in 3:      # (crystal dust off its back as they tear free)
			var p := spine_p[randi_range(10, SPINE_N - 1)]
			F.sparks(p + Vector3.UP * 1.2, 8, 5.0, Vector3.UP, PINK)
	if G.strike_hit and not prev_strike:      # the strike comes down
		var p := G.strike_to
		if p.y <= wy + 0.05:
			F._spray(30, p.x, p.z, wy, 6.0, 2.4, 0.9)
			F.ripple(p.x, wy, p.z, 3.5, 1.0, 0.4)
		else:
			F.dust(p, 22, 3.0)
		F.shake = maxf(F.shake, 0.5)
		_play("strike", p, 1.0)
	prev_strike = G.strike_hit
	if G.mv == &"dive":
		if prev_mv != &"dive":
			dive_splash = false
			_play("roar", headp, 0.55, 0.8)
		if not dive_splash and G.mt > Crystalback.SINK_T * 0.45:
			dive_splash = true
			var at := Vector3(G.base.x, wy, G.base.y) + Vector3(sin(G.look_yaw), 0.0, cos(G.look_yaw)) * (dive_from.y + 3.0)
			F._spray(40, at.x, at.z, wy, 7.0, 2.4, 1.0)
			F.ripple(at.x, wy, at.z, 5.0, 1.3, 0.45)
			F.ripple(G.base.x, wy, G.base.y, 4.0, 1.3, 0.35)
			_play("dive", at, 0.9)
	# the water round it while it stands up
	ring_t -= dt
	if G.rise > 0.5 and ring_t <= 0.0:
		ring_t = 0.45
		F.ripple(G.base.x, wy, G.base.y, 2.2 + randf() * 0.8, 1.3, 0.2)


## the beam: a pink tube with a white-hot core from between its jaws to where it burns, glows at both ends, a light where it lands, sparks, steam off the water, a scorched trail
func _beam(G: Crystalback, F: FX, dt: float) -> void:
	var on := G.beam_on and G.state != &"dead"
	if not on:
		for n: MeshInstance3D in [beam_glow, beam_core, dot_hit]:
			n.visible = false
		dot_mouth.visible = G.swell > 0.05 and G.state != &"dead" and not G.under
		if dot_mouth.visible:
			FxBeam.place_dot(dot_mouth, mouth_at, 0.5 + 1.1 * G.swell + 0.15 * sin(t * 40.0), 0.3 + 0.5 * G.swell)
		hit_light.visible = false
		if hum.playing:
			hum.stop()
		last_mark = Vector3.INF
		return
	var a := mouth_at
	var b := G.beam_hit
	var fl := 0.85 + 0.15 * sin(t * 53.0) + 0.1 * sin(t * 31.0)
	FxBeam.place_tube(beam_glow, a, b, 0.42 * fl, 0.55)
	FxBeam.place_tube(beam_core, a, b, 0.13 * fl, 0.95)
	FxBeam.place_dot(dot_mouth, a, 1.6 * fl, 0.85)
	FxBeam.place_dot(dot_hit, b + Vector3(0.0, 0.25, 0.0), 2.8 * fl, 0.9)
	hit_light.visible = true
	hit_light.global_position = b + Vector3(0.0, 0.7, 0.0)
	hit_light.light_energy = 1.8 * fl
	if not hum.playing and hum.stream != null:
		hum.play()
	var cam := Game.camera
	if cam != null:
		var d := cam.global_position.distance_to((a + b) * 0.5)
		hum.volume_db = linear_to_db(clampf(1.4 / (1.0 + d * d / 120.0), 0.0005, 1.0)) - 2.0
		hum.pitch_scale = 1.0 + 0.03 * sin(t * 5.0)
	if F == null:
		return
	fx_t -= dt
	if fx_t <= 0.0:
		fx_t = 0.05
		var n := Vector3(a.x - b.x, 0.0, a.z - b.z).normalized() + Vector3.UP * 0.6
		F.sparks(b + Vector3(0.0, 0.1, 0.0), 3, 4.0, n, PINK)
		if G.beam_wet:
			F._steam(b + Vector3(randf_range(-0.4, 0.4), 0.1, randf_range(-0.4, 0.4)), Vector3(randf_range(-0.4, 0.4), 1.6 + randf(), randf_range(-0.4, 0.4)), 0.8, 0.1, 1.4, -0.4)
			if randf() < 0.4:
				F.ripple(b.x, G.water_y, b.z, 1.2, 0.8, 0.25)
		elif randf() < 0.35:
			F.dust(b, 2, 0.8)
		if cam != null and cam.global_position.distance_to(b) < 9.0:
			F.shake = maxf(F.shake, 0.08)
	# the scorched trail (not on the water)
	trail_t -= dt
	if trail_t <= 0.0 and not G.beam_wet:
		trail_t = 0.06
		if last_mark != Vector3.INF and last_mark.distance_to(b) < 4.0:
			var mv := b - last_mark
			var ln := Vector2(mv.x, mv.z).length()
			if ln > 0.05:
				var mid := (b + last_mark) * 0.5
				_mark(mid, atan2(mv.x, mv.z), ln + 0.5)
		else:
			_mark(b, randf() * TAU, 0.9)
		last_mark = b
	elif G.beam_wet:
		last_mark = Vector3.INF


func _mark(at: Vector3, yaw: float, ln: float) -> void:
	var m := trail[trail_i]
	trail_age[trail_i] = 0.0
	trail_i = (trail_i + 1) % TRAIL_N
	FxBeam.place_streak(m, at + Vector3(0.0, 0.05, 0.0), 0.5, ln, yaw, 0.42)


func _trail(dt: float) -> void:
	for i in TRAIL_N:
		if trail_age[i] >= TRAIL_LIFE:
			continue
		trail_age[i] += dt
		var u := trail_age[i] / TRAIL_LIFE
		if u >= 1.0:
			trail[i].visible = false
		else:
			trail[i].set_instance_shader_parameter(&"opacity", 0.42 * pow(1.0 - u, 1.6))


## under the water: a glow where it is, bubbles before it comes up, a wake while it swims
func _lurk(G: Crystalback, F: FX, dt: float) -> void:
	var show := G.under and G.state != &"dead"
	lurk.visible = show
	if not show:
		return
	var wy := G.water_y
	var k := minf(1.0, G.mt / Crystalback.WARN_T) if G.mv == &"warn" else 0.0
	FxBeam.place_puddle(lurk, Vector3(G.base.x, wy + 0.04, G.base.y), 3.2 + 2.6 * k + 0.3 * sin(t * 3.0), 0.6 + 0.4 * k)
	if F == null:
		return
	fx_t -= dt
	if fx_t > 0.0:
		return
	if G.mv == &"warn":
		fx_t = 0.1
		var j := Vector2(randf_range(-1.2, 1.2), randf_range(-1.2, 1.2)) * (1.0 - 0.5 * k)
		F.ripple(G.base.x + j.x, wy, G.base.y + j.y, 0.8 + 1.6 * k, 0.8, 0.25 + 0.2 * k)
		F._spray(2 + int(6.0 * k), G.base.x + j.x, G.base.y + j.y, wy, 1.0 + 2.5 * k, 0.4, 0.45)
	elif G.mv == &"swim":
		fx_t = 0.2
		F.ripple(G.base.x, wy, G.base.y, 1.6, 1.2, 0.22)
		F._spray(3, G.base.x, G.base.y, wy, 0.8, 0.5, 0.4)


## the flung shards: each in its arc, turning end over end, glittering; its ring on the ground brightening and quickening as it comes down; a burst where it lands
func _shards(G: Crystalback, F: FX, dt: float) -> void:
	shard_fx -= dt
	var spark := shard_fx <= 0.0
	if spark:
		shard_fx = 0.05
	for i in G.shards.size():
		var s: Crystalback.Shard = G.shards[i]
		var mi := shard_mi[i]
		var rg := shard_ring[i]
		if not s.live:
			if mi.visible and s.n == shard_seen[i]:      # it has just come down
				_shard_land(G, F, s)
			mi.visible = false
			rg.visible = false
			shard_seen[i] = s.n
			continue
		shard_seen[i] = s.n
		var u := clampf(s.t / s.fly, 0.0, 1.0)
		var flat := Vector2(s.b.x - s.a.x, s.b.z - s.a.z).length()
		var h := 5.0 + 0.3 * flat
		var p := s.a.lerp(s.b, u) + Vector3.UP * (h * 4.0 * u * (1.0 - u))
		var vel := (s.b - s.a) + Vector3.UP * (h * 4.0 * (1.0 - 2.0 * u))
		var bs := Basis.looking_at(vel.normalized() if vel.length() > 0.01 else Vector3.FORWARD, Vector3.UP if absf(vel.normalized().y) < 0.98 else Vector3.RIGHT)
		bs = bs * Basis(Vector3.BACK, t * 9.0 + float(i))
		mi.global_transform = Transform3D(bs.scaled(Vector3.ONE * 1.6), p)
		mi.visible = not culled
		var near := smoothstep(0.35, 1.0, u)
		var pulse := 0.5 + 0.5 * sin(t * lerpf(8.0, 30.0, near))
		FxBeam.place_ring(rg, s.b + Vector3(0.0, 0.07, 0.0), Crystalback.SHARD_R * lerpf(1.25, 1.0, near), (0.25 + 0.55 * near) * (0.7 + 0.3 * pulse))
		rg.visible = not culled
		if spark and F != null:
			F.sparks(p, 1, 0.6, null, PINK)


func _shard_land(G: Crystalback, F: FX, s: Crystalback.Shard) -> void:
	var b := s.b
	if F != null:
		F.sparks(b + Vector3(0.0, 0.2, 0.0), 16, 7.0, Vector3.UP, PINK)
		F._boom(F._b_ring, b + Vector3(0.0, 0.08, 0.0), Crystalback.SHARD_R, 0.45, 2, F._c(PINK), 1.0)
		if s.wet:
			F._spray(22, b.x, b.z, G.water_y, 5.5, 1.6, 0.8)
			F.ripple(b.x, G.water_y, b.z, 2.6, 0.9, 0.4)
		else:
			F.dust(b, 12, 2.2)
		var cam := Game.camera
		if cam != null and cam.global_position.distance_to(b) < 14.0:
			F.shake = maxf(F.shake, 0.3)
	Game.sfx.play_at("shieldBreak", b.x, b.y + 0.5, b.z, {"range": 60.0, "gain": 0.75, "rate": randf_range(0.85, 1.15)})
	_play("strike", b, 0.4, randf_range(1.35, 1.6))


func _play(nm: String, at: Vector3, gain: float, rate: float = 1.0) -> void:
	var st: AudioStream = _snd.get(nm)
	if st == null:
		return
	Game.sfx.clip_at(st, at.x, at.y, at.z, {"range": 120.0, "ref": 14.0, "gain": gain, "rate": rate, "wet": 0.12})
