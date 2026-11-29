class_name WhirligigView
extends CreatureView
## THE WHIRLIGIG on screen (enemies/whirligig.gd): a fat seed pod of seven dark walnut staves round a glowing amber core (the core shows through the seams), a lidded gold eye with a slit
## pupil in its belly, and one long rust-tan blade wing out of its top: a thin veined membrane (see-through) behind a hard dark leading edge. Built in code from PlantBuild shapes, one
## CreatureModel batch for every copy. The whole thing spins round the pod: lazily as it hovers (it slows a little each time its eye comes round to you), faster as it attacks, a blur
## disc and a hot ring at the tip when it is up to dive speed. It leans into its moves, tips its blade over into a saw for the dive, quivers like a thrown knife when it sticks,
## spirals down dead like a falling seed and lies with its wing tip on the ground while its glow goes out. Its voice is its own (assets/sfx/whirligig): the whirr follows the spin.

const CH_CORE := 0
const CH_BLUR := 1
const CH_TIP := 2
const CH_EYE := 3
const POD_TILT := 0.5              # the pod's axis leans this far off the spin axis, its top into the wing root
const CONE := 0.2                  # the wing rises this much towards its tip, and is pitched leading edge up (it shows its face to you below)
const AOA := 0.2
const SPAN := 1.42                 # the wing: pod to tip about 1.9 m
const N_STAVE := 7
const PROF := [Vector2(0.13, -0.4), Vector2(0.2, -0.355), Vector2(0.255, -0.27), Vector2(0.285, -0.15), Vector2(0.29, -0.03), Vector2(0.272, 0.09), Vector2(0.228, 0.2),
	Vector2(0.165, 0.29), Vector2(0.1, 0.355), Vector2(0.06, 0.39)]
const CHORD := [Vector2(0.0, 0.06), Vector2(0.1, 0.12), Vector2(0.25, 0.24), Vector2(0.45, 0.36), Vector2(0.65, 0.445), Vector2(0.8, 0.46), Vector2(0.9, 0.39), Vector2(0.96, 0.25), Vector2(1.0, 0.0)]
const RING_HEX := 0xff8a20
const SAP_HEX := 0xffa040
const LID_OPEN := -0.55            # the lid's turn: retracted, hooded (half), a glowing slit, shut
const LID_HOOD := 0.05
const LID_SLIT := 0.38
const LID_SHUT := 0.62
const SND := "res://assets/sfx/whirligig/"

static var _model: CreatureModel = null
static var _whirr_loop: AudioStreamWAV = null
static var _snd: Dictionary = {}

var t := 0.0
var j_body := 0
var j_rotor := 0
var j_pod := 0
var j_eye := 0
var j_lid := 0
var j_pupil := 0
var j_wing := 0
var j_blur := 0
var rest_rot: Array[Basis] = []
var theta := randf() * TAU         # the rotor's turn
var prev_flash := 0.0
var prev_state := &""
var prev_mv := &""
var prev_landed := false
var hit_snd_t := 0.0
var blink_t := randf_range(1.5, 4.0)
var blink := 0.0
var land_t := 0.0
var stuck_theta := 0.0
var stuck_basis := Basis.IDENTITY
var saw_k := 0.0                   # 0 a flat rotor .. 1 a saw on its edge
var up := Vector3.UP               # the rotor's axis as last shown
var whirr: Sfx.SpatialVoice = null
var ring: MeshInstance3D

var sp_tx := AnimKit.Spring.new(90.0, 0.35)      # the hit wobble (tilt about world x / z)
var sp_tz := AnimKit.Spring.new(90.0, 0.35)
var sp_pod := AnimKit.Spring.new(260.0, 0.3)     # the pod's squeeze as it spits
var sp_lid := AnimKit.Spring.new(160.0, 0.6)
var sp_land := AnimKit.Spring.new(120.0, 0.3)
var sp_look := AnimKit.Spring3.new(60.0, 0.7)


static func get_model() -> CreatureModel:
	if _model == null:
		_model = CreatureModel.build_from(_make(), "whirligig (code)", _glow)
		_model.clear_mat.set_shader_parameter(&"base_emit", Vector3(0.03, 0.012, 0.004))      # moonlight through the membrane: never quite black
		_model.clear_mat.set_shader_parameter(&"flash_tint", Vector3(0.6, 0.4, 0.2))
	return _model


## the sounds, loaded once (the whirr made a seamless loop)
static func _sounds() -> void:
	if _whirr_loop != null:
		return
	var src := load(SND + "whirr_loop.wav") as AudioStreamWAV
	if src == null:      # (not imported yet: it stays quiet)
		return
	var w: AudioStreamWAV = src.duplicate()
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = int(w.get_length() * w.mix_rate)
	_whirr_loop = w
	for n: String in ["alert", "spit_1", "spit_2", "whine", "thunk", "hit_1", "hit_2", "flutter"]:
		_snd[n] = load(SND + n + ".wav")


static func _glow(s: RobotGfx.SpriteSoup, m: CreatureModel) -> void:
	s.sprite(m.names["pod"], CH_CORE, Vector3(0.0, -0.05, 0.0), 1.35)
	s.sprite(m.names["eye"], CH_EYE, Vector3(0.0, -0.1, 0.0), 0.55)
	var w0 := _wing_root()
	s.solid(_annulus(0.38, SPAN + w0.x - 0.02, w0.y, 30), m.names["blur"], CH_BLUR)
	s.solid(_annulus(SPAN + w0.x - 0.24, SPAN + w0.x + 0.03, w0.y, 30), m.names["blur"], CH_TIP)


## where the wing grows out of the pod's top, in the rotor's frame
static func _wing_root() -> Vector3:
	return Basis(Vector3.BACK, -POD_TILT) * Vector3(0.0, 0.33, 0.0)


## the rotor's swept disc (a shallow cone, as the wing rises to its tip): for the additive blur
static func _annulus(r0: float, r1: float, y0: float, seg: int) -> MeshBuild.Geo:
	var g := MeshBuild.Geo.new()
	var w0 := _wing_root()
	for i in seg + 1:
		var a := TAU * i / seg
		for rr: float in [r0, r1]:
			g.pos.append(Vector3(sin(a) * rr, y0 + maxf(0.0, rr - w0.x) * tan(CONE), cos(a) * rr))
	for i in seg:
		var a := i * 2
		g.idx.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	return g


# ---------------------------------------------------------------- the model, in code

static func _mat(nm: String, rough: float, emit: int = -1, energy: float = 0.0, clear: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = nm + "_0"      # (CreatureModel strips the exporter's _<index>)
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	if emit >= 0:
		m.emission_enabled = true
		m.emission = Color.hex((emit << 8) | 0xff)
		m.emission_energy_multiplier = energy
	if clear:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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


static func _chord(u: float) -> float:
	for i in range(1, CHORD.size()):
		var a: Vector2 = CHORD[i - 1]
		var b: Vector2 = CHORD[i]
		if u <= b.x:
			return lerpf(a.y, b.y, AnimKit.smooth((u - a.x) / maxf(b.x - a.x, 1e-4)))
	return 0.0


## the leading edge's line (z, wing frame): a gentle bow, curling back at the tip so the tip is round
static func _le(u: float) -> float:
	var tip := maxf(0.0, (u - 0.86) / 0.14)
	return -0.03 * sin(PI * u) + 0.16 * tip * tip


## a point of the membrane: span fraction u, chord fraction s (0 the leading edge, 1 the trailing)
static func _wpt(u: float, s: float) -> Vector3:
	var z0 := _le(u)
	return Vector3(u * SPAN, 0.025 * sin(PI * s) * (1.0 - 0.4 * u), z0 + _chord(u) * s)


static func _make() -> Node3D:
	var husk := _mat("husk", 0.72)
	var core := _mat("glow_1", 0.4, 0xff7a18, 2.4)
	var eye_m := _mat("glow_2", 0.15, 0xffb43a, 1.4)
	var pupil_m := _mat("pupil", 0.25)
	var edge := _mat("edge", 0.36)
	var vein := _mat("glow_1", 0.5, 0xff8a24, 1.6)      # the veins carry the core's glow: the blade reads at night, and blazes with the core before a dive
	var memb := _mat("membrane", 0.55, -1, 0.0, true)
	var root := Node3D.new()
	root.name = "whirligig"
	var body := _joint(root, "body", Transform3D.IDENTITY)
	var rotor := _joint(body, "rotor", Transform3D.IDENTITY)
	var pod := _joint(rotor, "pod", Transform3D(Basis(Vector3.BACK, -POD_TILT), Vector3.ZERO))
	# ---- the husk: seven staves, rounded, with seams between them down to the core ----
	var st := PlantBuild.Geo.new()
	var sector := TAU / N_STAVE
	var gap := sector * 0.17
	const ACROSS := 5
	var c_edge := PlantBuild.lin(0x120d07)
	for k in N_STAVE:
		var a0 := k * sector + gap * 0.5 + 0.2
		var a1 := (k + 1) * sector - gap * 0.5 + 0.2
		var base := st.pos.size()
		for i in range(1, PROF.size()):
			var pr: Vector2 = PROF[i]
			var hgt := float(i - 1) / float(PROF.size() - 2)
			for j in ACROSS + 1:
				var s := float(j) / ACROSS
				var a := lerpf(a0, a1, s)
				var rr := pr.x * (0.965 + 0.075 * sin(PI * s))
				st.pos.append(Vector3(sin(a) * rr, pr.y, cos(a) * rr))
				var cl := PlantBuild.lin(0x2c2416).lerp(PlantBuild.lin(0x4c4026), sin(PI * s) * (0.55 + 0.45 * hgt))
				st.col.append(cl.lerp(c_edge, 0.55 * (1.0 - sin(PI * s))))
		var row := ACROSS + 1
		for i in PROF.size() - 2:
			for j in ACROSS:
				var q := base + i * row + j
				st.idx.append_array([q, q + row, q + 1, q + 1, q + row, q + row + 1])
		for side in 2:      # the seam walls, so a seam has depth
			var a := a0 if side == 0 else a1
			var wb := st.pos.size()
			for i in range(1, PROF.size()):
				var pr: Vector2 = PROF[i]
				st.pos.append(Vector3(sin(a) * pr.x * 0.965, pr.y, cos(a) * pr.x * 0.965))
				st.col.append(c_edge)
				st.pos.append(Vector3(sin(a) * pr.x * 0.86, pr.y, cos(a) * pr.x * 0.86))
				st.col.append(c_edge)
			for i in PROF.size() - 2:
				var q := wb + i * 2
				if side == 0:
					st.idx.append_array([q, q + 1, q + 2, q + 2, q + 1, q + 3])
				else:
					st.idx.append_array([q, q + 2, q + 1, q + 2, q + 3, q + 1])
	_part(pod, st.smooth(), husk)
	# the core inside, glowing through the seams
	var cp := PackedVector2Array()
	var cc := PackedInt32Array()
	for i in PROF.size():
		var pr: Vector2 = PROF[i]
		cp.append(Vector2(pr.x * 0.88, pr.y))
		cc.append(0xa85010 if i < 3 or i > 7 else 0xd06a14)
	_part(pod, PlantBuild.lathe(cp, cc, 18), core)
	# the knob on top the wing grows from
	_part(pod, PlantBuild.lathe(PackedVector2Array([Vector2(0.08, 0.33), Vector2(0.115, 0.365), Vector2(0.1, 0.41), Vector2(0.06, 0.44), Vector2(0.02, 0.455)]),
		PackedInt32Array([0x1a140c, 0x3a3020, 0x2c2418, 0x221a10, 0x1a140c]), 12, 5, 0.12, 0.05, 3.0), husk)
	# ---- the eye, in the belly: a gold lens, a hood of a lid, a slit pupil ----
	var eye := _joint(pod, "eye", Transform3D(Basis.IDENTITY, Vector3(0.0, -0.33, 0.0)))
	_part(eye, PlantBuild.blob(0.175, Vector3(1.0, 0.7, 1.0), 0.0, 0xffe08a, 0xffb040, 0.0, 18, 10).moved(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.01, 0.0))), eye_m)
	var rim := PackedVector3Array()
	for i in 25:
		var a := TAU * i / 24.0
		rim.append(Vector3(sin(a) * 0.19, 0.0, cos(a) * 0.19))
	_part(eye, PlantBuild.tube(rim, 0.034, 0.034, 6, 0x1c160c, 0x1c160c, 0.15, 2.0, false), husk)
	var lid := _joint(eye, "lid", Transform3D.IDENTITY)
	var lg := PlantBuild.Geo.new()
	const LAT := 6
	const LON := 10
	for i in LAT + 1:
		var ph := PI * 0.5 * i / LAT
		for j in LON + 1:
			var lam := -PI * 0.5 + PI * j / LON
			lg.pos.append(Vector3(-cos(ph) * cos(lam), -sin(ph) * 0.74, cos(ph) * sin(lam)) * 0.198)
			lg.col.append(PlantBuild.lin(0x3a3020).lerp(PlantBuild.lin(0x14100a), float(i) / LAT))
	for i in LAT:
		for j in LON:
			var q := i * (LON + 1) + j
			lg.idx.append_array([q, q + 1, q + LON + 1, q + 1, q + LON + 2, q + LON + 1])
	var lid_edge := PackedVector3Array()      # a thick lip along the lid's moving edge
	for i in 9:
		var ph := PI * float(i) / 8.0
		lid_edge.append(Vector3(0.0, -sin(ph) * 0.74 * 0.198, cos(ph) * 0.198))
	lg.smooth()
	lg.merge(PlantBuild.tube(lid_edge, 0.018, 0.018, 5, 0x241c10, 0x241c10, 0.0, 0.0, false))
	_part(lid, lg, husk)
	var pupil := _joint(eye, "pupil", Transform3D.IDENTITY)
	_part(pupil, PlantBuild.blob(0.05, Vector3(2.3, 0.3, 0.5), 0.0, 0x140604, 0x220a06).moved(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.137, 0.0))), pupil_m)
	# ---- the wing ----
	var w0 := _wing_root()
	var wing := _joint(rotor, "wing", Transform3D(Basis(Vector3.BACK, CONE) * Basis(Vector3.RIGHT, AOA), w0))
	const NU := 18
	const NV := 7
	var mg := PlantBuild.Geo.new()
	var c_root := PlantBuild.lin(0x5e3018)
	var c_mid := PlantBuild.lin(0x9a5226)
	var c_tip := PlantBuild.lin(0xc88e50)
	for side in 2:
		var base := mg.pos.size()
		for i in NU + 1:
			var u := pow(float(i) / NU, 0.9)
			for j in NV + 1:
				var s := float(j) / NV
				var p := _wpt(u, s)
				p.y += 0.003 if side == 0 else -0.003
				mg.pos.append(p)
				var cl := c_root.lerp(c_mid, minf(1.0, u * 2.0)).lerp(c_tip, maxf(0.0, u * 1.6 - 0.6))
				cl = cl.lerp(c_tip * 1.15, 0.25 * s * s)                         # the thin trailing edge a shade paler
				cl = cl.lerp(PlantBuild.lin(0x2a140a), 0.45 * maxf(0.0, 1.0 - s * 5.0))      # darker behind the leading edge
				cl.a = lerpf(0.94, 0.7, s)
				mg.col.append(cl)
		for i in NU:
			for j in NV:
				var q := base + i * (NV + 1) + j
				var r1 := q + NV + 1
				if side == 0:      # (span runs along +X, chord along +Z: the top faces up)
					mg.idx.append_array([q, r1, q + 1, q + 1, r1, r1 + 1])
				else:
					mg.idx.append_array([q, q + 1, r1, q + 1, r1 + 1, r1])
	mg.smooth()
	var half := mg.pos.size() / 2
	for i in half:      # the underside takes the top's normals: lit from above it glows through, as a thin membrane does (the player mostly sees it from below)
		mg.nor[half + i] = mg.nor[i]
	_part(wing, mg, memb)
	# the hard leading edge, out of the knob to the tip
	var lep := PackedVector3Array([Vector3(-0.08, -0.03, 0.03)])
	for i in 13:
		var u := float(i) / 12.0 * 0.985
		lep.append(_wpt(u, 0.0) + Vector3(0.0, 0.004, 0.006))
	_part(wing, PlantBuild.tube(PlantBuild.curve(lep, 2), 0.05, 0.012, 7, 0x22160c, 0x5a3a20, 0.06, 1.0), edge)
	# the veins: out of the leading edge, sweeping back to the trailing one
	var vg := PlantBuild.Geo.new()
	var v0 := [0.02, 0.11, 0.22, 0.34, 0.47, 0.6, 0.72]
	var dv := [0.16, 0.22, 0.26, 0.27, 0.26, 0.23, 0.2]
	for k in v0.size():
		var vp := PackedVector3Array()
		for i in 9:
			var q := float(i) / 8.0
			vp.append(_wpt(minf(0.99, float(v0[k]) + float(dv[k]) * q), 0.04 + 0.9 * pow(q, 0.8)))
		vg.merge(PlantBuild.tube(vp, 0.015, 0.006, 4, 0x8a3a10, 0x6a2a0c, 0.0, 0.0, false))
	_part(wing, vg, vein)
	_joint(body, "blur", Transform3D.IDENTITY)
	return root


# ---------------------------------------------------------------- the view

func _init(p_r: Whirligig) -> void:
	super._init(p_r, get_model())
	_sounds()
	var n: Dictionary = model.names
	j_body = n["body"]
	j_rotor = n["rotor"]
	j_pod = n["pod"]
	j_eye = n["eye"]
	j_lid = n["lid"]
	j_pupil = n["pupil"]
	j_wing = n["wing"]
	j_blur = n["blur"]
	for i in model.rest.size():
		rest_rot.append(model.rest[i].basis.orthonormalized())
	j_spine = j_pod
	j_el_l = j_eye
	j_muzzle = j_eye
	var d := batch.data
	var o := row * batch.stride
	d[o + 12 + CH_CORE] = 1.0
	d[o + 12 + CH_EYE] = 1.0
	_col(d, o + 16 + CH_CORE * 4, 0xff8424)
	_col(d, o + 16 + CH_BLUR * 4, 0xc87a48)
	_col(d, o + 16 + CH_TIP * 4, 0xffa040)
	_col(d, o + 16 + CH_EYE * 4, 0xffd27a)
	ring = FxBeam.ring(RING_HEX)
	ring.visible = false
	prev_state = p_r.state


func dispose() -> void:
	super.dispose()
	if is_instance_valid(ring):
		ring.queue_free()
	_whirr_off()


func muzzle_world(_kind: String = "") -> Vector3:
	return (R as Whirligig).mouth()


func sprite_world(_i: int) -> Vector3:
	return pose.world[j_pod].origin


## shortest turn taking +Y onto `u` (unit)
static func _up_basis(u: Vector3) -> Basis:
	var ax := Vector3.UP.cross(u)
	var s := ax.length()
	if s < 1e-5:
		return Basis.IDENTITY if u.y > 0.0 else Basis(Vector3.RIGHT, PI)
	return Basis(ax / s, atan2(s, u.y))


func update(dt: float, _now: float, fx: Variant) -> void:
	var W := R as Whirligig
	var dead := W.state == &"dead"
	t += dt
	hit_snd_t -= dt
	var P: Player = Game.player
	var hubp := W.hub()
	# ---- one-shot reactions ----
	if W.flash > prev_flash + 0.2:      # a hit: it wobbles away from it and the husk knocks
		var k0 := minf(1.0, (W.last_dmg if W.last_dmg > 0.0 else 20.0) / 40.0)
		sp_tx.kick(W.hit_z * 7.0 * k0)
		sp_tz.kick(-W.hit_x * 7.0 * k0)
		if hit_snd_t <= 0.0:
			hit_snd_t = 0.07
			_play("hit_1" if randf() < 0.6 else "hit_2", hubp, 0.85, randf_range(0.9, 1.15), 40.0)
	prev_flash = W.flash
	if W.state != prev_state:
		if W.state == &"alert":
			_play("alert", hubp, 0.7, randf_range(0.95, 1.1), 40.0)
			sp_land.kick(4.0)
		elif W.state == &"windup" and W.atk == &"charge":
			_play("whine", hubp, 0.9, 1.28 / Whirligig.DIVE_WIND, 55.0)
		elif W.state == &"windup":
			sp_pod.kick(2.5)
		elif dead:
			_play("flutter", hubp, 0.8, randf_range(0.95, 1.05), 40.0)
			_whirr_off()
		prev_state = W.state
	if W.mv != prev_mv:
		if W.mv == &"stuck":      # it bites into the ground
			var at := hubp + W.stuck_dir * Whirligig.BLADE
			_play("thunk", at, 1.0, randf_range(0.92, 1.05), 60.0)
			if fx != null:
				fx.dust(at, 14, 1.8)
				fx.sparks(at, 8, 3.0, W.stuck_nrm, SAP_HEX)
			AnimKit.fx_shake(fx, W, 0.35)
			stuck_basis = _saw_basis(W.stuck_dir)
			var tl := stuck_basis.inverse() * W.stuck_dir
			stuck_theta = atan2(-tl.z, tl.x) - 0.05
			theta = stuck_theta
		prev_mv = W.mv
	if W.spat > 0:      # a glob: the pod squeezes and the eye blinks
		sp_pod.kick(-6.0)
		blink = 0.12
		_play("spit_1" if randf() < 0.5 else "spit_2", W.mouth(), 0.8, randf_range(0.92, 1.1), 45.0)      # (FX sparks the mouth: fx.gd _ev_bolt)
	if dead and W.landed and not prev_landed:      # down
		land_t = 0.0
		sp_land.kick(-5.0)
		_play("thunk", hubp, 0.3, 1.6, 30.0)
		if fx != null:
			fx.dust(Vector3(W.x, W.gy + 0.05, W.z), 6, 0.9)
	prev_landed = W.landed and dead
	land_t += dt
	# ---- the rotor's axis: lean, the saw, the hit wobble ----
	var lean3 := Vector3(W.lean.x, 0.0, W.lean.y)
	var want_saw := 0.0
	var to_p := Vector3(P.x - W.x, 0.0, P.z - W.z) if P != null else Vector3.FORWARD
	var saw_dir := to_p
	if W.state == &"windup" and W.atk == &"charge":
		want_saw = 0.85 * AnimKit.smooth(minf(1.0, W.state_t / Whirligig.DIVE_WIND))
	elif W.state == &"attack" and W.atk == &"charge":
		want_saw = 1.0
		saw_dir = W.dive_dir
	elif W.mv == &"stuck":
		want_saw = 1.0
		saw_dir = W.stuck_dir
	elif W.mv == &"lift":
		want_saw = 1.0 - AnimKit.smooth(minf(1.0, W.mt / Whirligig.LIFT_T))
		saw_dir = W.stuck_dir
	saw_k = want_saw if W.mv == &"stuck" or W.state == &"attack" else AnimKit.damp(saw_k, want_saw, 10.0, dt)
	var u_axis := (Vector3.UP + lean3 * 0.55).normalized()
	var tx := sp_tx.step(0.0, dt)
	var tz := sp_tz.step(0.0, dt)
	if dead:
		if W.landed:      # lying with its wing tip on the ground
			var wd := (pose.world[j_wing].basis.x if pose.world.size() > j_wing else Vector3.RIGHT)
			var wh := Vector3(wd.x, 0.0, wd.z).normalized() if Vector2(wd.x, wd.z).length() > 0.05 else Vector3.RIGHT
			var lie := (Vector3.UP + wh * 0.45).normalized()      # (tipped towards the wing: the disc goes down on that side and the tip finds the ground)
			u_axis = up.slerp(lie, minf(1.0, dt * 8.0)) if land_t < 0.6 else lie
		else:             # falling: the axis precesses round as it spirals
			u_axis = (Vector3.UP + Vector3(sin(W.fall_a + 1.2), 0.0, cos(W.fall_a + 1.2)) * 0.32).normalized()
	u_axis = (u_axis + Vector3(tz, 0.0, -tx) * 0.12).normalized()
	var body_b := _up_basis(u_axis)
	if saw_k > 0.001:
		var sb := _saw_basis(saw_dir if saw_dir.length() > 0.05 else Vector3.FORWARD)
		body_b = Basis(body_b.get_rotation_quaternion().slerp(sb.get_rotation_quaternion(), saw_k))
	if W.mv == &"stuck":
		body_b = stuck_basis
	up = body_b.y
	# ---- the spin: it lingers each time its eye comes round to you ----
	var spin := W.spin_v
	if not dead and spin < 14.0 and P != null:
		var eye_dir := body_b * Basis(Vector3.UP, theta) * Vector3(-1.0, 0.0, 0.0)
		var face := cos(atan2(eye_dir.x, eye_dir.z) - atan2(to_p.x, to_p.z))
		spin *= 1.0 - 0.5 * clampf((14.0 - spin) / 6.0, 0.0, 1.0) * face
	if W.mv != &"stuck":
		theta = fmod(theta + spin * dt, TAU * 64.0)
	# ---- where it is: the hub, a quiver when stuck, a bounce when it lands ----
	var root_xf := Transform3D(Basis.IDENTITY, hubp + Vector3(0.0, sp_land.step(0.0, dt) * 0.05, 0.0))
	if W.mv == &"stuck":      # a thrown knife in a post: a quick twang, then a slow sway, about where the blade went in
		var mt := W.mt
		var pivot := hubp + W.stuck_dir * 1.25
		var n_ax := stuck_basis.y
		var side := W.stuck_dir.cross(n_ax).normalized()
		var q := 0.13 * exp(-mt / 0.3) * sin(mt * TAU * 7.0) + 0.06 * exp(-mt / 1.4) * sin(mt * TAU * 1.4)
		var s2 := 0.07 * exp(-mt / 1.2) * sin(mt * TAU * 1.1 + 0.7)
		var rw := Basis(n_ax, q) * Basis(side, s2)
		root_xf = Transform3D(rw, pivot + rw * (hubp - pivot))
	elif dead and not W.landed and W.dead_t < 0.35:      # the hit that killed it knocks it over first
		root_xf.basis = Basis(Vector3(W.hit_z, 0.0, -W.hit_x).normalized() if Vector2(W.hit_x, W.hit_z).length() > 0.1 else Vector3.RIGHT, 0.6 * sin(W.dead_t / 0.35 * PI))
	if dead and W.dead_t > Whirligig.CORPSE:      # the corpse sinks into the mud
		root_xf.origin.y -= (W.dead_t - Whirligig.CORPSE) * 0.25
	pose.rot[j_body] = body_b
	pose.rot[j_rotor] = Basis(Vector3.UP, theta)
	var sq := sp_pod.step(0.0, dt) * 0.05
	var puff := 0.06 * AnimKit.smooth(minf(1.0, W.state_t / Whirligig.SPIT_WIND)) if W.state == &"windup" and W.atk == &"shot" else 0.0
	pose.scl[j_pod] = Vector3(1.0 + puff - sq * 0.6, 1.0 + puff + sq, 1.0 + puff - sq * 0.6)
	# the wing: a flutter as it hovers, a droop dead, a quiver stuck
	var flex := 0.0
	if not dead and spin < 12.0:
		flex = 0.04 * sin(t * 9.0 + theta)
	if W.mv == &"stuck":
		flex = 0.08 * exp(-W.mt / 0.25) * sin(W.mt * TAU * 9.0)
	var droop := -0.1 if dead and W.landed else 0.0
	pose.rot[j_wing] = Basis(Vector3.BACK, droop) * rest_rot[j_wing] * Basis(Vector3.RIGHT, flex)
	# ---- the eye: the lid by mood, blinks, the pupil on you (rolling, dizzy, when stuck) ----
	blink_t -= dt
	if blink_t <= 0.0:
		blink_t = randf_range(2.2, 5.0)
		blink = 0.13
	blink = maxf(0.0, blink - dt)
	var lid := LID_HOOD + 0.06 * sin(t * 1.3)
	match W.state:
		&"idle":
			lid = 0.22 + 0.06 * sin(t * 0.7)
		&"alert":
			lid = LID_OPEN
		&"windup":
			lid = LID_OPEN if W.atk == &"charge" else LID_SLIT
		&"attack":
			lid = LID_OPEN if W.atk == &"charge" else LID_SLIT
		&"stagger":
			lid = LID_SHUT
		&"recover":
			lid = LID_HOOD + 0.25 * sin(t * 5.0) if W.mv == &"stuck" else LID_HOOD
	if dead:
		lid = lerpf(LID_HOOD, LID_SHUT, AnimKit.smooth(minf(1.0, W.dead_t / 1.2)))
	elif blink > 0.0:
		lid = LID_SHUT
	pose.rot[j_lid] = Basis(Vector3.BACK, sp_lid.step(lid, dt))
	pose.compose(root_xf)
	var we := pose.world[j_eye]
	var look := Vector3(0.0, -1.0, 0.0)
	if W.mv == &"stuck" or W.state == &"stagger":
		look = Vector3(sin(t * 7.0) * 0.5, -1.0, cos(t * 7.0) * 0.5).normalized()
	elif not dead and P != null:
		look = (we.basis.orthonormalized().inverse() * (Vector3(P.x, P.y + 1.4, P.z) - we.origin)).normalized()
	var lk := sp_look.step(look.x, look.y, look.z, dt)
	var lv := Vector3(lk.x.x, lk.y.x, lk.z.x)
	var pr := Basis.IDENTITY
	var ax := Vector3(0.0, -1.0, 0.0).cross(lv)
	if ax.length() > 1e-4 and lv.length() > 1e-4:
		pr = Basis(ax.normalized(), minf(0.5, Vector3(0.0, -1.0, 0.0).angle_to(lv)))
	pose.world[j_pupil] = we * Transform3D(pr, Vector3.ZERO)
	# ---- glow, flash, the blur, the ring ----
	var d := batch.data
	var o := row * batch.stride
	d[o] = 0.55 * W.flash * W.flash
	var core := 0.8 + 0.15 * sin(t * 2.3)
	var eye_k := 1.0
	var flare := 0.0
	match W.state:
		&"alert":
			eye_k = 1.8
		&"windup":
			var u := W.a_u
			if W.atk == &"charge":
				core = lerpf(1.0, 2.4, u)
				eye_k = lerpf(1.2, 2.6, u)
				flare = 0.75 * u if not W.lock_on else 0.85 + 0.15 * sin(t * 30.0)
			else:
				core = lerpf(1.0, 1.7, u)
				eye_k = 1.5
		&"attack":
			core = 2.2 if W.atk == &"charge" else 1.6
			eye_k = 2.4 if W.atk == &"charge" else 1.5
			flare = 0.8 if W.atk == &"charge" else 0.0
		&"recover":
			if W.mv == &"stuck":      # the open core: the weak spot pulses
				core = 1.5 + 0.7 * sin(t * 12.0)
				eye_k = 0.9
	if dead:
		var out := 1.0 - AnimKit.smooth(minf(1.0, land_t / 1.6)) if W.landed else 1.0 - 0.45 * minf(1.0, W.dead_t / 2.0)
		core = 0.9 * out
		eye_k = out * (1.0 - minf(1.0, W.dead_t / 1.2))
		flare = 0.0
	d[o + 8] = core
	d[o + 9] = eye_k
	d[o + 16 + CH_CORE * 4 + 3] = clampf(0.28 + 0.14 * core, 0.0, 0.75) * (1.0 if not dead else core)
	d[o + 12 + CH_CORE] = 0.9 + 0.12 * core
	d[o + 16 + CH_EYE * 4 + 3] = flare
	d[o + 12 + CH_EYE] = 1.0 + 0.6 * flare
	var sv := 0.0 if dead or W.mv == &"stuck" else W.spin_v
	d[o + 16 + CH_BLUR * 4 + 3] = 0.5 * clampf((sv - 11.0) / 17.0, 0.0, 1.0)
	d[o + 16 + CH_TIP * 4 + 3] = 0.75 * clampf((sv - 15.0) / 13.0, 0.0, 1.0)
	update_bar(dt, Whirligig.HUB + 1.25, 1.0)
	if W.lock_on and not dead:
		FxBeam.place_ring(ring, W.lock_pt + Vector3(0.0, 0.06, 0.0), 1.25 + 0.15 * sin(t * 14.0), 0.6 + 0.35 * absf(sin(t * 10.0)))
	else:
		ring.visible = false
	upload()
	_whirr_tick(W, hubp, dead)


## the dive's frame: the rotor stood on its edge, its disc holding the line to `d`, the blade at the front coming down
static func _saw_basis(d: Vector3) -> Basis:
	var dh := Vector3(d.x, 0.0, d.z)
	if dh.length() < 0.05:
		dh = Vector3.FORWARD
	var n := Vector3.UP.cross(dh.normalized()).normalized()
	return _up_basis(n)


# ---------------------------------------------------------------- sound

func _play(id: String, at: Vector3, gain: float, rate: float, range_m: float) -> void:
	var sfx: Sfx = Game.sfx
	if sfx == null or _snd.get(id) == null:
		return
	sfx.clip_at(_snd[id], at.x, at.y, at.z, {"gain": gain, "rate": rate, "range": range_m, "ref": 4.0, "wet": 0.1})


## the whirr: one looping voice that follows the spin (pitch) and where it is (level, pan, low-pass: Sfx._mk_bus's falloff). It is kept alive a moment at a time,
## so it fades out by itself whenever this view stops being updated (culled, the level left).
func _whirr_tick(W: Whirligig, at: Vector3, dead: bool) -> void:
	var sfx: Sfx = Game.sfx
	if sfx == null or _whirr_loop == null:
		return
	var spin := W.spin_v
	var on := not dead and not culled and spin > 0.5
	const RANGE := 36.0
	const REF := 3.5
	var dx := at.x - sfx.listener_x
	var dy := at.y - sfx.listener_y
	var dz := at.z - sfx.listener_z
	var dd := sqrt(dx * dx + dy * dy + dz * dz)
	var k := 0.0 if dd > RANGE else minf(1.2, 1.7 / (1.0 + (dd / REF) * (dd / REF))) * (1.0 - (dd / RANGE) * (dd / RANGE))
	if not on or k < 0.012:
		_whirr_off()
		return
	var pitch := 0.62 + spin * 0.042
	var gain := (0.32 + spin * 0.012) * k
	if whirr == null or whirr.player.stream != _whirr_loop or not whirr.player.playing:
		whirr = sfx.clip_at(_whirr_loop, at.x, at.y, at.z, {"gain": gain / maxf(k, 0.01), "rate": pitch, "range": RANGE, "ref": REF, "wet": 0.0, "duration": 0.5, "fade": 0.15})
		if whirr == null:
			return
	var h := sqrt(dx * dx + dz * dz)
	var pan := clampf((-cos(sfx.listener_yaw) * dx + sin(sfx.listener_yaw) * dz) / maxf(h, 1e-3), -1.0, 1.0) * minf(1.0, dd / 2.5) * 0.85
	var th := (pan + 1.0) * PI * 0.25
	var lg := cos(th)
	var rg := sin(th)
	var g := gain * (lg + rg) * 0.5
	whirr.panner.pan = (rg - lg) / (rg + lg)
	whirr.lp.cutoff_hz = maxf(1000.0, 15000.0 / (1.0 + dd * 0.16))
	whirr.player.pitch_scale = pitch
	whirr.player.volume_db = linear_to_db(maxf(g, 1e-5))
	whirr.level = g
	whirr.fade_at = sfx.now + 0.3
	whirr.fade_len = 0.15
	whirr.end = whirr.fade_at + 0.15


func _whirr_off() -> void:
	whirr = null      # (it was only ever kept alive from here: left alone it fades and stops within a third of a second)
