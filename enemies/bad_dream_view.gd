class_name BadDreamView
extends CreatureView
## THE BAD DREAMS on screen (enemies/bad_dream.gd), built in code from PlantBuild shapes, one CreatureModel batch per kind. Big readable faces first.
##   GRUMBLE  a lumpy storm-cloud puff (lilac, paler on top like a cloud, stormy violet underneath) on two stubby feet, one big round eye with a cross brow pressed
##            down over it, a frowning mouth, a little curl of cloud on top. It hops when it goes anywhere; the tell is it puffing itself up big; the window is it
##            sitting dizzy, eye rolling.
##   CRUST    a ribbed magenta-plum shell tipped back like a helmet, amber cracks glowing on it, four little legs, and a soft lilac face poking out under the front
##            rim with two worried-cross eyes. It trundles; the tell is it rocking back on its shell; the window is it stuck rocking. Bullets ping off with a white
##            spark. The blade splits the shell: its two halves fly apart, tumble, bounce once and blink out, and the bare little dream sits there dizzy.
## Dead, it puffs up and pops into glitter (fx/fx.gd's dream branch); the level takes the corpse away.
## THE LOOK (2026-11-30): drawn the PS1 way, like the level they live in (enemies/bad_dream.gdshader): light per vertex, no specular and no rim; the shell's
## highlight is painted into its vertex colours; the eyes and the cracks are as painted whatever the light; a hit blinks the whole body pale. Low-poly on purpose.
## The colours are lifted from the first pass's dark plum so a face reads at 10 to 15 m on bright grass: lilac and magenta sit opposite the green.

const SND := "res://assets/sfx/dozing_hills/"
const SHADER := preload("res://enemies/bad_dream.gdshader")
const SHELL_LIFE := 1.25          # a knocked-off shell half flies this long (it blinks for the last third of a second)

static var _models: Dictionary = {}
static var _snd: Dictionary = {}

var t := 0.0
var hop := 0.0               # hop phase
var hop_y := 0.0
var land := 0.0              # squash after a hop lands
var kick := 0.0              # a hit jolt
var prev_flash := 0.0
var prev_state: StringName
var pop_t := -1.0
var snd_t := 0.0
var j_body := 0
var j_eye := 0
var j_brow := 0
var j_mouth := 0
var j_tuft := 0
var j_feet: Array[int] = []
var j_half: Array[int] = []  # a Crust's two shell halves
var crust := false
var shell_t := -1.0          # since the shell was knocked off (-1: it is on)
var sh_xf: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]      # the flying halves, in the world
var sh_v: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var sh_w: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]                           # their tumble: axis times rad/s
var sh_hit: Array[bool] = [false, false]


static func get_model(is_crust: bool) -> CreatureModel:
	var k := "crust" if is_crust else "grumble"
	if not _models.has(k):
		var m := CreatureModel.build_from(_make_crust() if is_crust else _make_grumble(), "bad dream %s (code)" % k)
		m.body_mat.shader = SHADER      # (the batch's own shader lights per pixel with a specular lobe: this one is the level's Gouraud; the level gives it its sun, dh_dreams.gd)
		_models[k] = m
	return _models[k]


## at level load (levels/dozing_hills/dh_dreams.gd): both models and the sounds, and their batches to the warm list
static func warm() -> void:
	for c: bool in [false, true]:
		var m := get_model(c)
		if Game.enemy_views != null:
			Game.enemy_views.add_batch(m.batch)
	_sounds()


static func _sounds() -> void:
	if not _snd.is_empty():
		return
	for nm: String in ["grumble_1", "grumble_2", "hop", "dream_pop", "shell_ping_1", "shell_ping_2", "shell_crack"]:
		var p := SND + nm + ".wav"
		if ResourceLoader.exists(p):
			_snd[nm] = load(p)


# ---------------------------------------------------------------- the models, in code

## A row of the batch's material table. Only two things reach the shader: the vertex colours, and whether the row is lit or shows as painted (unshaded).
static func _mat(nm: String, as_painted: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = nm + "_0"
	m.vertex_color_use_as_albedo = true
	if as_painted:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


static func _joint(parent: Node3D, nm: String, xf: Transform3D) -> Node3D:
	var n := Node3D.new()
	n.name = nm
	n.transform = xf
	n.set_meta("extras", {"js_name": "J_" + nm})
	parent.add_child(n)
	return n


static func _part(parent: Node3D, g: PlantBuild.Geo, mat: Material) -> void:
	if g.pos.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = g.mesh(mat)
	parent.add_child(mi)


## an eye: the white (as painted, so it is the brightest thing on the body in any light), a big dark pupil, a glint
static func _eye(parent: Node3D, nm: String, at: Vector3, r: float, paint: Material, bright: Material) -> Node3D:
	var e := _joint(parent, nm, Transform3D(Basis.IDENTITY, at))
	_part(e, PlantBuild.blob(r, Vector3(1.0, 1.0, 0.7), 0.0, 0xe6e0f6, 0xffffff, 0.0, 10, 6), bright)
	_part(e, PlantBuild.blob(r * 0.56, Vector3(1.0, 1.0, 0.5), 0.0, 0x140a20, 0x241430, 0.0, 8, 5).moved(Transform3D(Basis.IDENTITY, Vector3(0.0, -r * 0.05, r * 0.5))), paint)
	_part(e, PlantBuild.blob(r * 0.17, Vector3.ONE, 0.0, 0xffffff, 0xffffff, 0.0, 5, 4).moved(Transform3D(Basis.IDENTITY, Vector3(r * 0.22, r * 0.22, r * 0.78))), bright)
	return e


static func _make_grumble() -> Node3D:
	var paint := _mat("paint")
	var bright := _mat("bright", true)
	var root := Node3D.new()
	root.name = "grumble"
	var body := _joint(root, "body", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.55, 0.0)))
	# the puff: one big lumpy ball, three smaller puffs round its shoulders; pale lilac on top like a cloud in the evening light, stormy violet underneath
	var g := PlantBuild.blob(0.5, Vector3(1.05, 0.92, 1.0), 0.16, 0x5c44a6, 0xcbb8f8, 2.0, 12, 8)
	for p: Vector3 in [Vector3(0.36, 0.22, -0.1), Vector3(-0.38, 0.18, -0.05), Vector3(0.0, 0.3, -0.32)]:
		g.merge(PlantBuild.blob(0.26, Vector3.ONE, 0.2, 0x8068c4, 0xe2d6ff, p.x * 9.0, 8, 6), Transform3D(Basis.IDENTITY, p))
	_part(body, g, paint)
	var tuft := _joint(body, "tuft", Transform3D(Basis.IDENTITY, Vector3(0.05, 0.45, -0.05)))
	_part(tuft, PlantBuild.tube(PlantBuild.curve(PackedVector3Array([Vector3.ZERO, Vector3(0.05, 0.14, 0.02), Vector3(-0.06, 0.24, 0.0), Vector3(-0.12, 0.2, 0.0)]), 2), 0.08, 0.02, 6, 0xb09ae6, 0xeee6ff), paint)
	# the face: one big eye, a heavy brow pressed down over it, a frowning mouth
	_eye(body, "eye", Vector3(0.0, 0.1, 0.37), 0.22, paint, bright)
	var brow := _joint(body, "brow", Transform3D(Basis(Vector3.BACK, 0.0), Vector3(0.0, 0.33, 0.4)))
	var bg := PlantBuild.tube(PlantBuild.curve(PackedVector3Array([Vector3(-0.27, 0.07, -0.05), Vector3(-0.09, -0.03, 0.03), Vector3(0.09, -0.03, 0.03), Vector3(0.27, 0.07, -0.05)]), 2), 0.07, 0.07, 6, 0x24163e, 0x342452)
	_part(brow, bg, paint)
	var mouth := _joint(body, "mouth", Transform3D(Basis.IDENTITY, Vector3(0.0, -0.19, 0.41)))
	var mg := PlantBuild.blob(0.15, Vector3(1.3, 0.4, 0.4), 0.0, 0x2e0c26, 0x4a1634, 0.0, 8, 4)
	_part(mouth, mg, paint)
	for i in 2:
		var sd := 1.0 if i == 0 else -1.0
		var ft := _joint(root, "foot_%d" % i, Transform3D(Basis.IDENTITY, Vector3(sd * 0.2, 0.08, 0.04)))
		_part(ft, PlantBuild.blob(0.11, Vector3(1.0, 0.6, 1.4), 0.05, 0x3e2e78, 0x6a58a8, float(i), 6, 4), paint)
	return root


## the part of a shape on one side of x = 0 (sd +1 or -1), given an inside: the same faces turned round in a dark colour, so a half tumbling through the air is
## never see-through
static func _half(g: PlantBuild.Geo, sd: float, inner: int) -> PlantBuild.Geo:
	var out := PlantBuild.Geo.new()
	var seen := {}
	var ti := 0
	while ti < g.idx.size():
		var tri := [g.idx[ti], g.idx[ti + 1], g.idx[ti + 2]]
		if (g.pos[tri[0]].x + g.pos[tri[1]].x + g.pos[tri[2]].x) * sd > 0.0:
			for i: int in tri:
				if not seen.has(i):
					seen[i] = out.pos.size()
					out.pos.append(g.pos[i])
					out.nor.append(g.nor[i])
					out.col.append(g.col[i])
				out.idx.append(seen[i])
		ti += 3
	var n := out.pos.size()
	var m := out.idx.size()
	var ic := PlantBuild.lin(inner)
	for i in n:
		out.pos.append(out.pos[i])
		out.nor.append(-out.nor[i])
		out.col.append(ic)
	ti = 0
	while ti < m:
		out.idx.append_array([n + out.idx[ti], n + out.idx[ti + 2], n + out.idx[ti + 1]])
		ti += 3
	return out


## a point on the shell: u along its profile (0 the lip, 1 the crown), a round it, `out` metres off the surface
static func _on_dome(prof: PackedVector2Array, u: float, a: float, out: float) -> Vector3:
	var f := clampf(u, 0.0, 1.0) * (prof.size() - 1)
	var i := mini(int(f), prof.size() - 2)
	var p := prof[i].lerp(prof[i + 1], f - i)
	var d := prof[i + 1] - prof[i]
	p += Vector2(d.y, -d.x).normalized() * out      # (the profile runs lip to crown, so its right is outward)
	return Vector3(sin(a) * p.x, p.y, cos(a) * p.x)


static func _make_crust() -> Node3D:
	var paint := _mat("paint")
	var bright := _mat("bright", true)
	var root := Node3D.new()
	root.name = "crust"
	var body := _joint(root, "body", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, 0.0)))
	# the soft dream under the shell: a lilac lump with a little curl of cloud on top (you only see that once the shell is off), its head poking out in front
	var bg := PlantBuild.blob(0.42, Vector3(1.26, 0.72, 1.28), 0.1, 0x6a54b0, 0xcbb8f8, 4.0, 10, 7)
	bg.merge(PlantBuild.blob(0.25, Vector3(1.15, 0.95, 1.0), 0.06, 0x8670c8, 0xdccdfc, 1.0, 8, 6), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.46)))
	_part(body, bg, paint)
	var tuft := _joint(body, "tuft", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.27, 0.0)))
	_part(tuft, PlantBuild.tube(PlantBuild.curve(PackedVector3Array([Vector3.ZERO, Vector3(0.04, 0.1, 0.02), Vector3(-0.05, 0.17, 0.0), Vector3(-0.1, 0.14, 0.0)]), 2), 0.07, 0.02, 6, 0xb09ae6, 0xeee6ff), paint)
	# the shell: a ribbed dome tipped back like a helmet so the face shows under its front rim; dark at the lip, candy pink at the crown. No specular in this
	# level, so its shine is PAINTED: a soft pale patch in the vertex colours and one crisp glint on top of it. In two halves that fly apart when the blade cracks it.
	var shell := _joint(body, "shell", Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0.0, 0.07, -0.06)))
	var prof := PackedVector2Array([Vector2(0.66, -0.06), Vector2(0.68, 0.06), Vector2(0.6, 0.3), Vector2(0.42, 0.5), Vector2(0.18, 0.6), Vector2(0.0, 0.62)])
	var dome := PlantBuild.lathe(prof, PackedInt32Array([0x56124c, 0xa02a88, 0xc8409e, 0xdc58b0, 0xec74c0, 0xf690d0]), 16, 8, 0.07, 0.03, 1.0, false)
	var hl_a := -0.62                                        # the shine sits on the upper front, to its left
	var hl_dir := Vector3(sin(hl_a) * 0.62, 0.62, cos(hl_a) * 0.62).normalized()
	var hl := PlantBuild.lin(0xffe2f4)
	for i in dome.pos.size():
		dome.col[i] = dome.col[i].lerp(hl, 0.75 * pow(maxf(0.0, dome.nor[i].dot(hl_dir)), 12.0))
	for i in 2:
		var sd := 1.0 if i == 0 else -1.0
		var hj := _joint(shell, "half_%d" % i, Transform3D.IDENTITY)
		_part(hj, _half(dome, sd, 0x3a0e36), paint)
		var cg := PlantBuild.Geo.new()      # the cracks: jagged amber seams up the dome, and the glint (as painted: they show in any light)
		for k in 5:
			var a := TAU * k / 5.0 + 0.3
			if sin(a) * sd < 0.0:
				continue
			var pts := PackedVector3Array()
			var zig := [0.0, 0.15, -0.11, 0.13, 0.0]
			for j in 5:
				var q := _on_dome(prof, lerpf(0.06, 0.8, j / 4.0), a + float(zig[j]) * (1.0 if k % 2 == 0 else -1.0), 0.03)
				pts.append(q)
			cg.merge(PlantBuild.tube(pts, 0.05, 0.02, 4, 0xffa030, 0xffec90, 0.0, 0.0, false))
		if sin(hl_a) * sd > 0.0:
			var at := _on_dome(prof, 0.56, hl_a, 0.012)
			var up := _on_dome(prof, 0.56, hl_a, 1.0) - _on_dome(prof, 0.56, hl_a, 0.0)
			var round_ := Vector3(cos(hl_a), 0.0, -sin(hl_a))
			var gb := Basis(round_, up, round_.cross(up))
			cg.merge(PlantBuild.blob(0.085, Vector3(1.5, 0.3, 0.85), 0.0, 0xfff2fa, 0xffffff, 0.0, 6, 4), Transform3D(gb, at))
		_part(hj, cg, bright)
	var face := _joint(body, "eye", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, 0.64)))
	_eye(face, "eye_l", Vector3(-0.125, 0.0, 0.0), 0.125, paint, bright)
	_eye(face, "eye_r", Vector3(0.125, 0.0, 0.0), 0.125, paint, bright)
	var brow := _joint(face, "brow", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, 0.05)))
	_part(brow, PlantBuild.tube(PlantBuild.curve(PackedVector3Array([Vector3(-0.25, -0.03, 0.0), Vector3(-0.06, 0.04, 0.03), Vector3(0.06, 0.04, 0.03), Vector3(0.25, -0.03, 0.0)]), 2), 0.045, 0.045, 5, 0x24163e, 0x342452), paint)
	var mouth := _joint(body, "mouth", Transform3D(Basis.IDENTITY, Vector3(0.0, -0.13, 0.66)))
	_part(mouth, PlantBuild.blob(0.075, Vector3(1.4, 0.4, 0.4), 0.0, 0x2e0c26, 0x4a1634, 0.0, 8, 4), paint)
	for i in 4:
		var sx := 1.0 if i % 2 == 0 else -1.0
		var sz := 1.0 if i < 2 else -1.0
		var ft := _joint(root, "foot_%d" % i, Transform3D(Basis.IDENTITY, Vector3(sx * 0.4, 0.1, sz * 0.3)))
		_part(ft, PlantBuild.blob(0.1, Vector3(1.0, 0.8, 1.2), 0.05, 0x4a3a8a, 0x8672c0, float(i), 6, 4), paint)
	return root


# ---------------------------------------------------------------- the view

func _init(p_r: BadDream) -> void:
	crust = p_r.crust
	super._init(p_r, get_model(crust))
	_sounds()
	var n: Dictionary = model.names
	j_body = n["body"]
	j_eye = n["eye"]
	j_brow = n["brow"]
	j_mouth = n["mouth"]
	j_tuft = n["tuft"]
	for i in (4 if crust else 2):
		j_feet.append(n["foot_%d" % i])
	if crust:
		j_half = [n["half_0"], n["half_1"]]
	j_spine = j_body
	j_el_l = j_body
	j_muzzle = j_eye
	prev_state = p_r.state
	hop = randf() * TAU


func sprite_world(_i: int) -> Vector3:
	return pose.world[j_body].origin


func _say(nm: String, vol_db: float = 0.0, jit: float = 0.08) -> void:
	var s: Variant = _snd.get(nm)
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = &"SFX"
	p.volume_db = vol_db
	p.pitch_scale = 1.0 + randf_range(-jit, jit)
	p.unit_size = 8.0
	p.max_distance = 45.0
	p.position = Vector3(R.x, R.y + 0.6, R.z)
	Game.level.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func update(dt: float, _now: float, _fx: Variant) -> void:
	var D := R as BadDream
	var dead := D.state == &"dead"
	var st := D.state
	t += dt
	snd_t -= dt
	# ---- reactions ----
	if D.flash > prev_flash + 0.2 and not dead:
		kick = 1.0
		if D.ping_t > 0.0:
			_say("shell_ping_%d" % (1 + randi() % 2), -2.0, 0.12)
			Game.fx.sparks(D.ping_pt, 5, 3.0, null, 0xffffff)
	prev_flash = D.flash
	if crust and D.cracked and shell_t < 0.0:
		_shell_off(D)
	if st != prev_state:
		if st == &"alert" and snd_t <= 0.0:
			snd_t = 0.8
			_say("grumble_%d" % (1 + randi() % 2), -3.0, 0.15)
		elif dead:
			pop_t = 0.0
			_say("dream_pop", -1.0)
		prev_state = st
	if pop_t >= 0.0:
		pop_t += dt
	kick = maxf(0.0, kick - dt * 5.0)
	# ---- moving: hops (a Grumble) or a trundle (a Crust; a scamper once its shell is off) ----
	var spd := Vector2(D.vx, D.vz).length() if not dead else 0.0
	var moving := spd > 0.4
	var windup := st == &"windup"
	var striking := st == &"attack"
	var dizzy := st == &"recover" or st == &"stagger"
	if crust:
		hop += dt * spd * 6.0
		hop_y = (0.07 if D.cracked else 0.03) * absf(sin(hop))
	else:
		if moving or hop_y > 0.01:
			var was := sin(hop)
			hop += dt * (7.5 + spd * 1.2)
			if was < 0.0 and sin(hop) >= 0.0:
				land = 1.0
				if moving and randf() < 0.35:
					_say("hop", -10.0, 0.2)
			hop_y = 0.32 * maxf(0.0, sin(hop)) * clampf(spd / 2.0, 0.4, 1.0)
		else:
			hop_y = 0.0
	land = maxf(0.0, land - dt * 6.0)
	var puff := _qq(&"puff", 1.0 if windup else 0.0, 12.0, dt)
	var lunge := _qq(&"lunge", 1.0 if striking else 0.0, 25.0, dt)
	var dz := _qq(&"dizzy", 1.0 if dizzy else 0.0, 8.0, dt)
	# ---- the body ----
	var root := Transform3D(Basis(Vector3.UP, D.yaw), Vector3(D.x, D.y, D.z))
	var sq := 1.0 - 0.22 * land + 0.1 * maxf(0.0, sin(hop)) * (0.0 if crust else 1.0)
	var grow := 1.0 + 0.28 * puff - 0.12 * kick
	var by := 0.55 if not crust else 0.42
	pose.pos[j_body] = Vector3(0.0, by + hop_y, 0.12 * lunge)
	var tilt_x := 0.45 * lunge - (0.5 * puff if crust and not D.cracked else 0.15 * puff)
	var wob := dz * 0.35 * sin(t * 9.0)
	pose.rot[j_body] = Basis.from_euler(Vector3(tilt_x + 0.25 * kick, wob, wob * 0.6))
	pose.scl[j_body] = Vector3(grow / sqrt(sq), grow * sq, grow / sqrt(sq))
	# ---- the face: the eye looks at you, rolls when dizzy; the brow presses down when it means it ----
	var look := Vector2(0.0, 0.0)
	var P := Game.player
	if P != null and not dead:
		var to := Vector3(P.x - D.x, P.y + 0.8 - D.y - by, P.z - D.z)
		var lp := root.basis.inverse() * to
		look = Vector2(clampf(lp.x * 0.15, -0.25, 0.25), clampf(lp.y * 0.12, -0.2, 0.2))
	if dz > 0.1:
		look = Vector2(0.25 * sin(t * 7.0), 0.2 * cos(t * 7.0)) * dz
	pose.rot[j_eye] = Basis.from_euler(Vector3(-look.y, look.x, 0.0))
	var angry := maxf(puff, 0.4 if (st == &"pursue" or st == &"alert") else 0.0)
	pose.pos[j_brow] = (model.rest[j_brow].origin) + Vector3(0.0, -0.06 * angry + 0.04 * dz, 0.0)
	pose.rot[j_brow] = Basis.from_euler(Vector3(0.0, 0.0, 0.2 * dz * sin(t * 4.0)))
	var gape := 0.6 + 1.4 * lunge + 0.8 * puff + 0.5 * dz
	pose.scl[j_mouth] = Vector3(1.0 + 0.2 * puff, gape, 1.0)
	pose.rot[j_tuft] = Basis.from_euler(Vector3(0.0, 0.0, 0.3 * sin(t * 3.0 + hop)))
	# ---- the feet: they stay on the ground as it hops (a Grumble), patter (a Crust) ----
	for i in j_feet.size():
		var rest := model.rest[j_feet[i]].origin
		var ph := t * 14.0 + PI * i
		var lift := (0.05 * maxf(0.0, sin(ph)) if moving else 0.0) if crust else 0.0
		pose.pos[j_feet[i]] = rest + Vector3(0.0, lift, 0.0)
	# ---- dead: it puffs up and pops ----
	if pop_t >= 0.0:
		var u := clampf(pop_t / 0.16, 0.0, 1.0)
		var s := (1.0 + 0.6 * u) if pop_t < 0.16 else 0.0
		root = Transform3D(root.basis.scaled(Vector3.ONE * s), root.origin)
	pose.compose(root)
	if shell_t >= 0.0:
		_shell_fly(dt)
	batch.data[row * batch.stride] = clampf(D.flash, 0.0, 1.0)      # (the shader blinks the body pale by it)
	upload()


## The blade split the shell: its halves leave the body from where they were last drawn, thrown up and apart and a little along the swing, tumbling. One crack
## sound, a burst of amber and pink.
func _shell_off(D: BadDream) -> void:
	shell_t = 0.0
	var side := Vector3(cos(D.yaw), 0.0, -sin(D.yaw))      # the model's +x in the world
	var along := Vector3(D.hit_x, 0.0, D.hit_z)
	for i in 2:
		var sd := 1.0 if i == 0 else -1.0
		var w := pose.world[j_half[i]]
		var drawn := absf(w.basis.determinant()) > 1e-6      # (never drawn yet, or popped: start from the body)
		sh_xf[i] = Transform3D(w.basis.orthonormalized(), w.origin) if drawn else Transform3D(Basis(Vector3.UP, D.yaw), Vector3(D.x, D.y + 0.5, D.z))
		sh_v[i] = side * sd * randf_range(2.4, 3.2) + along * randf_range(1.6, 2.6) + Vector3(0.0, randf_range(5.6, 6.8), 0.0)
		sh_w[i] = Vector3(sh_v[i].z, randf_range(-0.4, 0.4), -sh_v[i].x).normalized() * randf_range(7.0, 11.0)
		sh_hit[i] = false
	var at := sh_xf[0].origin + Vector3(0.0, 0.3, 0.0)
	Game.fx.sparks(at, 14, 3.6, null, 0xffc050)
	Game.fx.sparks(at, 10, 2.8, null, 0xffd0f0)
	_say("shell_crack", 2.0)


## the halves in the air: a toss, one bounce off the ground with a tink, then they blink out as a PlayStation's debris did (after compose: they are the world's now)
func _shell_fly(dt: float) -> void:
	shell_t += dt
	var gone := shell_t >= SHELL_LIFE
	var blink := shell_t > SHELL_LIFE - 0.35 and int(shell_t * 30.0) % 2 == 1
	for i in 2:
		if not gone:
			var p := sh_xf[i].origin
			sh_v[i].y -= 18.0 * dt
			p += sh_v[i] * dt
			var gy := R.world.ground_height(p.x, p.z, 0.2, p.y + 0.8)
			if is_finite(gy) and p.y < gy + 0.1 and sh_v[i].y < 0.0:
				p.y = gy + 0.1
				sh_v[i] = Vector3(sh_v[i].x * 0.55, -sh_v[i].y * 0.42, sh_v[i].z * 0.55)
				sh_w[i] *= 0.55
				if not sh_hit[i]:
					sh_hit[i] = true
					_say("shell_ping_%d" % (1 + i), -9.0, 0.2)
			var b := sh_xf[i].basis
			var ang := sh_w[i].length() * dt
			if ang > 1e-5:
				b = Basis(sh_w[i].normalized(), ang) * b
			sh_xf[i] = Transform3D(b.orthonormalized(), p)
		pose.world[j_half[i]] = Transform3D(Basis.from_scale(Vector3.ZERO), sh_xf[i].origin) if gone or blink else sh_xf[i]
