class_name SnapstiltView
extends CreatureView
## THE SNAPSTILT on screen (enemies/snapstilt.gd): a big toothed flytrap jaw on a long S-curved stem, the stem rising out of a gnarled root knot carried on two reverse-knee heron
## stilts, two fronds at the hips and a row of amber beads down the stem's back. Built in code from PlantBuild shapes, one CreatureModel batch for every copy (about 8k triangles each).
## It wades with slow high steps and dips its jaw to the water now and then; hunting, it stalks low with small twitches of the head. The tell: it rears its head back with the jaw wide
## and glowing, rattling; the strike spears the stem out and slams the jaw; the window: jaw shut, head hung low. Dead, the legs buckle, it topples away from the hit like a felled bird
## and the jaw wilts shut; it sinks from SINK_AT and the level drops it at Snapstilt corpse_t. Its sounds are its own (assets/sfx/snapstilt, audio/creature_audio.gd OWN_CLIPS).
## (2026-11-27: the 2026-11-26 view lost its first three quarters to the F: drive drop and its author's log is unreadable. The model, the state blends and the foot planner above
## the marked line were written again from the helper's report; everything from the stepping foot on is the original, as it survived.)

const CH_MOUTH := 0                 # the glow inside the open jaw
const SND := "res://assets/sfx/snapstilt/"
const HIP_Y := 1.15                 # the knot over the ground, standing
const HIP_W := 0.13                 # the stilts' roots either side of it
const FOOT_W := 0.2                 # where a foot wants to stand, out from the middle
const L1 := 0.62                    # thigh (knot to the backward knee) and shin
const L2 := 0.66
const ANKLE := 0.11                 # the ankle over the ground (the toes splay down from it)
const STEP_AT := 0.3                # a foot steps when its spot has run this far from it
const SINK_AT := 5.0                # the corpse starts to sink (gone at Snapstilt corpse_t, 9 s)
const N_NECK := 5
const SEG := 0.24                   # one stem segment
const HINGE := Vector3(0.0, 0.02, 0.06)      # the jaw's hinge in the head's frame
const LOBE_L := 0.56                # each lobe, hinge to tip
const LOBE_W := 0.24                # its half width
const LOBE_H := 0.13                # the upper lobe's dome (the lower is flatter)
const GAPE_U := 0.95                # how far each lobe opens at full gape
const GAPE_L := 0.5
## the stem's pitch per segment (+ leans forward) for each pose; the head holds its own pitch whatever the stem does
const P_IDLE: Array[float] = [-0.25, -0.2, 0.05, 0.35, 0.4]      # the heron's S
const P_REAR: Array[float] = [-0.15, -0.25, -0.05, 0.15, 0.2]    # the tell: drawn back like a snake
const P_STRIKE: Array[float] = [0.35, 0.45, 0.4, 0.2, 0.0]       # speared out at his chest
const P_SLUMP: Array[float] = [0.4, 0.5, 0.5, 0.35, 0.2]         # the window: hung low in front of it
const P_DIP: Array[float] = [0.45, 0.55, 0.55, 0.45, 0.3]        # the jaw down to the water
const P_RUN: Array[float] = [0.2, 0.15, 0.1, 0.1, 0.1]
const P_STAG: Array[float] = [-0.4, -0.1, 0.3, 0.3, 0.2]
const P_DEAD: Array[float] = [0.2, 0.35, 0.45, 0.5, 0.5]
const LOOK_K: Array[float] = [0.05, 0.1, 0.12, 0.15, 0.18]       # each segment's share of the turn to him (the head takes the last 0.4)
## sap strands between the lobes: where they hold on, in a lobe's frame (the hinge at 0)
const STRANDS: Array[Vector3] = [Vector3(0.11, 0.0, 0.2), Vector3(-0.09, 0.0, 0.27), Vector3(0.04, 0.0, 0.38), Vector3(-0.13, 0.0, 0.12)]

static var _model: CreatureModel = null
static var _snd: Dictionary = {}


class Foot:
	var side := 1.0
	var at := Vector3.ZERO              # where it stands (world)
	var from := Vector3.ZERO            # where this step started
	var u := 1.0                        # the step: 0 .. 1 (1 = planted)
	var dur := 0.3
	var lift := 0.3
	var yaw := 0.0
	var yaw0 := 0.0
	var land_y := 0.0
	var j_thigh := 0
	var j_shin := 0
	var j_foot := 0


var t := randf() * 10.0
var feet: Array[Foot] = []
var feet_ready := false
var j_hips := 0
var j_head := 0
var j_jaw_u := 0
var j_jaw_l := 0
var j_neck := PackedInt32Array()
var j_frond := PackedInt32Array()
var j_strand := PackedInt32Array()
var rest_rot: Array[Basis] = []
var prev_flash := 0.0
var prev_state := &""
var snd_t := 0.0
var snapped_snd := false
var dip_wait := randf_range(2.0, 6.0)
var dip_u := -1.0
var twitch_t := 0.0
var tw_yaw := 0.0
var tw_pitch := 0.0
var tw_roll := 0.0
var fall_dir := Vector3.BACK
var fall_pivot := Vector3.ZERO
var thumped := false
var kick_t := 1.0

var sp_look := AnimKit.Spring.new(40.0, 0.8)
var sp_tw_yaw := AnimKit.Spring.new(220.0, 0.55)      # the head's twitches: quick, birdlike
var sp_tw_pitch := AnimKit.Spring.new(220.0, 0.55)
var sp_tw_roll := AnimKit.Spring.new(200.0, 0.55)
var sp_thrust := AnimKit.Spring.new(160.0, 0.45)      # the head darts with each step
var sp_hit := AnimKit.Spring.new(120.0, 0.35)
var sp_roll := AnimKit.Spring.new(60.0, 0.7)


static func get_model() -> CreatureModel:
	if _model == null:
		_model = CreatureModel.build_from(_make(), "snapstilt (code)", _glow)
	return _model


## The model and the sounds at level load (levels/swamp/swamp_level.gd): the first build takes about half a second. Its batch goes to the level's warm list so its pipelines are built then too.
static func warm() -> void:
	var m := get_model()
	_sounds()
	if Game.enemy_views != null:
		Game.enemy_views.add_batch(m.batch)


static func _sounds() -> void:
	if not _snd.is_empty():
		return
	for nm: String in ["rattle", "snap", "alert", "pain", "death", "wade", "mud"]:
		for k in [1, 2]:
			var s: Variant = load(SND + "%s_%d.wav" % [nm, k])
			if s != null:
				_snd["%s_%d" % [nm, k]] = s


static func _glow(s: RobotGfx.SpriteSoup, m: CreatureModel) -> void:
	s.sprite(m.names["head"], CH_MOUTH, HINGE + Vector3(0.0, 0.0, 0.27), 0.9)


# ---------------------------------------------------------------- the model, in code

static func _mat(nm: String, rough: float, emit: int = -1, energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = nm + "_0"      # (CreatureModel strips the exporter's _<index>; glow_1 / glow_2 follow the copy's glow A / B)
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	if emit >= 0:
		m.emission_enabled = true
		m.emission = Color.hex((emit << 8) | 0xff)
		m.emission_energy_multiplier = energy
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


## a lobe's outline: half width and dome height along it (u: hinge 0 .. tip 1)
static func _lobe_w(u: float) -> float:
	return LOBE_W * sin(PI * lerpf(0.12, 1.0, pow(u, 0.7)))


static func _lobe_h(u: float) -> float:
	return LOBE_H * sin(PI * lerpf(0.15, 1.0, pow(u, 0.8)))


## One lobe in its joint's frame (the hinge at 0, +Z to the tip). sgn: +1 the upper (domes up), -1 the lower. The outside is dark moss going wine-red at the rim, the inside an amber
## lining (glow A), a glowing lip along the rim (the band of amber that shows when it is shut) and a row of pale interlocking teeth.
static func _lobe(parent: Node3D, sgn: float, lobe_m: Material, lining_m: Material, tooth_m: Material) -> void:
	const NU := 14
	const NV := 10
	var dome := 1.0 if sgn > 0.0 else 0.75
	var outer := PlantBuild.Geo.new()
	var inner := PlantBuild.Geo.new()
	var c_base := PlantBuild.lin(0x26301e)
	var c_mid := PlantBuild.lin(0x3c4a26)
	var c_rim := PlantBuild.lin(0x5a2620)
	var c_lin0 := PlantBuild.lin(0xb04a18)
	var c_lin1 := PlantBuild.lin(0xffa040)
	for i in NU + 1:
		var u := float(i) / NU
		var w := _lobe_w(u)
		var h := _lobe_h(u) * dome
		for j in NV + 1:
			var v := -1.0 + 2.0 * j / NV
			var arc := sqrt(maxf(0.0, 1.0 - v * v))
			outer.pos.append(Vector3(v * w, sgn * h * arc, u * LOBE_L))
			outer.col.append(c_base.lerp(c_mid, minf(1.0, u * 1.8)).lerp(c_rim, pow(absf(v), 3.0) * 0.8))
			inner.pos.append(Vector3(v * w * 0.97, sgn * (h * 0.78 * arc + 0.012), u * LOBE_L * 0.985))
			inner.col.append(c_lin0.lerp(c_lin1, minf(1.0, u * 1.5 + 0.2 * absf(v))))
	var row := NV + 1
	for i in NU:
		for j in NV:
			var q := i * row + j
			var up_a := PackedInt32Array([q, q + 1, q + row, q + 1, q + row + 1, q + row])      # (faces +Y)
			var dn_a := PackedInt32Array([q, q + row, q + 1, q + 1, q + row, q + row + 1])
			outer.idx.append_array(up_a if sgn > 0.0 else dn_a)
			inner.idx.append_array(dn_a if sgn > 0.0 else up_a)
	_part(parent, outer.smooth(), lobe_m)
	_part(parent, inner.smooth(), lining_m)
	# the lip, round the rim from one side of the hinge to the other
	var lip := PackedVector3Array()
	for k in 13:
		var u := 1.0 - float(k) / 12.0
		lip.append(Vector3(-_lobe_w(u), sgn * 0.008, u * LOBE_L))
	for k in range(1, 13):
		var u := float(k) / 12.0
		lip.append(Vector3(_lobe_w(u), sgn * 0.008, u * LOBE_L))
	_part(parent, PlantBuild.tube(lip, 0.016, 0.016, 6, 0xffa040, 0xffa040, 0.0, 0.0, false), lining_m)
	# the teeth: out of the rim and over towards the other lobe, so they cross when it shuts
	var teeth := PlantBuild.Geo.new()
	for k in 9:
		var u := lerpf(0.14, 0.92, float(k) / 8.0) + (0.03 if sgn < 0.0 else 0.0)
		for sd: float in [-1.0, 1.0]:
			var at := Vector3(sd * _lobe_w(u), sgn * 0.01, u * LOBE_L)
			var dir := Vector3(sd, -sgn * 0.6, 0.3 * (u - 0.4))
			teeth.merge(PlantBuild.thorn(at, dir, 0.07 + 0.06 * sin(PI * u), 0.012, 0x9a9070, 0xf0ead0))
	_part(parent, teeth, tooth_m)


static func _make() -> Node3D:
	var bark := _mat("bark", 0.86)
	var stem := _mat("stem", 0.72)
	var lobe := _mat("lobe", 0.5)
	var lining := _mat("glow_1", 0.45, 0xff7a20, 0.85)      # the jaw's lining, its lip and the sap: glow A
	var bead := _mat("glow_2", 0.35, 0xffb050, 1.4)          # the beads down the stem: glow B
	var tooth := _mat("tooth", 0.55)
	var leaf := _mat("leaf", 0.7)
	var root := Node3D.new()
	root.name = "snapstilt"
	# ---- the knot: a gnarled ball of root, stubs of aerial root hanging off it, the stem's flared foot on top ----
	var hips := _joint(root, "hips", Transform3D(Basis.IDENTITY, Vector3(0.0, HIP_Y, 0.0)))
	var knot := PlantBuild.blob(0.19, Vector3(1.3, 0.9, 1.15), 0.22, 0x221e20, 0x423a3c, 3.0, 14, 10)
	for k in 4:
		var a := PI + (float(k) - 1.5) * 0.55
		var dx := sin(a)
		var dz := cos(a)
		knot.merge(PlantBuild.tube(PlantBuild.curve(PackedVector3Array([Vector3(dx * 0.12, -0.04, dz * 0.12), Vector3(dx * 0.2, -0.16, dz * 0.19), Vector3(dx * 0.24, -0.3 - 0.04 * k, dz * 0.24)]), 3),
			0.04, 0.0, 6, 0x2a2426, 0x4a4042, 0.15, float(k)))
	knot.merge(PlantBuild.lathe(PackedVector2Array([Vector2(0.13, 0.04), Vector2(0.11, 0.1), Vector2(0.09, 0.16)]), PackedInt32Array([0x2e2a2a, 0x34402c, 0x34402c]), 12, 6, 0.15, 0.06, 1.0, false))
	_part(hips, knot, bark)
	# ---- the fronds: two leaves each side, sweeping back off the knot ----
	for i in 2:
		var sd := 1.0 if i == 0 else -1.0
		var fr := _joint(hips, "frond_%d" % i, Transform3D(Basis(Vector3.UP, PI - 0.5 * sd) * Basis(Vector3.RIGHT, 0.3), Vector3(sd * 0.14, 0.02, -0.12)))
		var lg := PlantBuild.leaf(0.75, 0.22, 0.9, 0.28, 0x1e2a18, 0x4a5e2e, 8, 3, 0x5c6c3a)
		lg.merge(PlantBuild.leaf(0.52, 0.16, 1.1, 0.25, 0x1e2a18, 0x42562a, 7, 3, 0x5c6c3a), Transform3D(Basis(Vector3.UP, 0.4 * sd) * Basis(Vector3.BACK, 0.3 * sd), Vector3(0.0, 0.03, 0.02)))
		_part(fr, lg, leaf)
	# ---- the stem: five segments, thinning as they go, an amber bead or two down the back of each ----
	var parent := hips
	for i in N_NECK:
		var nk := _joint(parent, "neck_%d" % i, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, -0.03) if i == 0 else Vector3(0.0, SEG, 0.0)))
		var r0 := lerpf(0.085, 0.05, float(i) / N_NECK)
		var r1 := lerpf(0.085, 0.05, float(i + 1) / N_NECK)
		_part(nk, PlantBuild.tube(PackedVector3Array([Vector3(0.0, -0.015, 0.0), Vector3(0.0, SEG * 0.5, 0.004), Vector3(0.0, SEG + 0.02, 0.0)]), r0, r1, 10, 0x34402c, 0x4a5636, 0.06, float(i) * 1.7), stem)
		var beads := PlantBuild.Geo.new()
		for y: float in [0.3, 0.75]:
			var rr := lerpf(r0, r1, y)
			beads.merge(PlantBuild.blob(0.026 - 0.002 * i, Vector3.ONE, 0.0, 0xffb050, 0xffd080, 0.0, 8, 6), Transform3D(Basis.IDENTITY, Vector3(0.0, SEG * y, -(rr + 0.008))))
		_part(nk, beads, bead)
		parent = nk
	# ---- the head: a bulb behind the hinge, the two lobes, the sap strands ----
	var head := _joint(parent, "head", Transform3D(Basis.IDENTITY, Vector3(0.0, SEG, 0.0)))
	_part(head, PlantBuild.blob(0.1, Vector3(1.0, 0.85, 1.25), 0.15, 0x2e3824, 0x46522e, 5.0, 12, 8).moved(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.02))), stem)
	var ju := _joint(head, "jaw_u", Transform3D(Basis.IDENTITY, HINGE))
	_lobe(ju, 1.0, lobe, lining, tooth)
	var jl := _joint(head, "jaw_l", Transform3D(Basis.IDENTITY, HINGE))
	_lobe(jl, -1.0, lobe, lining, tooth)
	for i in STRANDS.size():      # a unit strand up +Y: the view stretches it from lobe to lobe
		var sj := _joint(head, "strand_%d" % i, Transform3D(Basis.IDENTITY, HINGE))
		_part(sj, PlantBuild.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.0, 0.5, 0.0), Vector3(0.0, 1.0, 0.0)]), 0.011, 0.011, 5, 0xffc070, 0xffc070, 0.0, 0.0, false), lining)
	# ---- the stilts: placed in the world each frame (the view's IK), so they hang off the root; thigh and shin run down their joint's -Y ----
	for i in 2:
		var th := _joint(root, "thigh_%d" % i, Transform3D.IDENTITY)
		var tg := PlantBuild.tube(PlantBuild.curve(PackedVector3Array([Vector3(0.0, 0.02, 0.0), Vector3(0.0, -L1 * 0.5, 0.012), Vector3(0.0, -L1, 0.0)]), 3), 0.068, 0.046, 8, 0x3a3236, 0x2e2a2c, 0.18, 2.0 + i)
		tg.merge(PlantBuild.blob(0.07, Vector3.ONE, 0.15, 0x2a2426, 0x3e3638, 1.0 + i, 10, 6))
		tg.merge(PlantBuild.blob(0.058, Vector3(1.0, 1.0, 1.15), 0.2, 0x2a2426, 0x4a4244, 2.0 + i, 10, 6), Transform3D(Basis.IDENTITY, Vector3(0.0, -L1, 0.0)))      # the knee knob
		_part(th, tg, bark)
		var sh := _joint(root, "shin_%d" % i, Transform3D.IDENTITY)
		_part(sh, PlantBuild.tube(PlantBuild.curve(PackedVector3Array([Vector3(0.0, 0.0, 0.0), Vector3(0.0, -L2 * 0.5, -0.01), Vector3(0.0, -L2, 0.0)]), 3), 0.046, 0.03, 7, 0x2e2a2c, 0x3a3436, 0.14, 4.0 + i), bark)
		# the foot: three long root toes splayed forward and one back, down to the ground from the ankle
		var ft := _joint(root, "foot_%d" % i, Transform3D.IDENTITY)
		var fg := PlantBuild.blob(0.045, Vector3.ONE, 0.15, 0x2a2426, 0x3e3638, 6.0 + i, 8, 6)
		for a: float in [-0.5, 0.0, 0.5, PI]:
			var ln := 0.16 if a == PI else (0.34 if a == 0.0 else 0.28)
			var dx := sin(a)
			var dz := cos(a)
			fg.merge(PlantBuild.tube(PlantBuild.curve(PackedVector3Array([Vector3.ZERO, Vector3(dx * ln * 0.3, -ANKLE * 0.6, dz * ln * 0.3), Vector3(dx * ln * 0.7, -ANKLE + 0.012, dz * ln * 0.7),
				Vector3(dx * ln, -ANKLE + 0.02, dz * ln)]), 3), 0.028, 0.0, 6, 0x2a2426, 0x504646, 0.1, a * 3.0))
		_part(ft, fg, bark)
	return root


# ---------------------------------------------------------------- the view

func _init(p_r: Snapstilt) -> void:
	super._init(p_r, get_model())
	_sounds()
	var n: Dictionary = model.names
	j_hips = n["hips"]
	j_head = n["head"]
	j_jaw_u = n["jaw_u"]
	j_jaw_l = n["jaw_l"]
	for i in N_NECK:
		j_neck.append(n["neck_%d" % i])
	for i in 2:
		j_frond.append(n["frond_%d" % i])
	for i in STRANDS.size():
		j_strand.append(n["strand_%d" % i])
	for i in 2:
		var F := Foot.new()
		F.side = 1.0 if i == 0 else -1.0
		F.j_thigh = n["thigh_%d" % i]
		F.j_shin = n["shin_%d" % i]
		F.j_foot = n["foot_%d" % i]
		feet.append(F)
	for i in model.rest.size():
		rest_rot.append(model.rest[i].basis.orthonormalized())
	j_spine = j_hips
	j_el_l = j_head
	j_muzzle = j_head
	var d := batch.data
	var o := row * batch.stride
	d[o + 12 + CH_MOUTH] = 1.0
	_col(d, o + 16 + CH_MOUTH * 4, 0xff7a20)
	prev_state = p_r.state


func sprite_world(_i: int) -> Vector3:
	return pose.world[j_head].origin


## a bone's turn: its -Y runs from a to b (the stilts hang down their joints; the strands, set from the upper lobe to the lower, run up theirs), +Z as near `fwd` as it can be
static func _bone(a: Vector3, b: Vector3, fwd: Vector3) -> Basis:
	var y := a - b
	if y.length_squared() < 1e-10:
		return Basis.IDENTITY
	y = y.normalized()
	var z := fwd - y * fwd.dot(y)
	if z.length_squared() < 1e-8:
		z = Vector3.FORWARD - y * Vector3.FORWARD.dot(y)
		if z.length_squared() < 1e-8:
			z = Vector3.RIGHT - y * Vector3.RIGHT.dot(y)
	z = z.normalized()
	return Basis(y.cross(z), y, z)


## two-bone IK: the knee between hip H and ankle A, bent towards `pole`
static func _knee(H: Vector3, A: Vector3, pole: Vector3) -> Vector3:
	var to := A - H
	var dist := clampf(to.length(), 0.05, L1 + L2 - 0.001)
	var dir := to.normalized() if to.length_squared() > 1e-8 else Vector3.DOWN
	var a := (L1 * L1 - L2 * L2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(0.0, L1 * L1 - a * a))
	var pp := pole - dir * pole.dot(dir)
	pp = pp.normalized() if pp.length_squared() > 1e-8 else Vector3.BACK
	return H + dir * a + pp * h


func _ground(x: float, z: float, y: float) -> float:
	var g := R.world.ground_height(x, z, 0.05, y + 0.8) if R.world != null else y
	return g if g > -1e6 else y


## the water's surface over (x, z), NAN where it is dry: the spawn's water_y, else the level's water
func _water(x: float, z: float) -> float:
	var W := R as Snapstilt
	var wy := W.water_y
	if is_nan(wy) and W.world != null and W.world.water != null:
		var s: Variant = W.world.water.call(&"at", x, z)
		wy = float(s) if s != null else NAN
	if is_nan(wy) or _ground(x, z, W.y) > wy - 0.02:
		return NAN
	return wy


## one of its own clips (two takes of each), at the head, or at its feet for a step
func _say(nm: String, gain: float, jit: float, range_m: float = 35.0) -> void:
	var sfx: Sfx = Game.sfx
	if sfx == null:
		return
	var st: Variant = _snd.get("%s_%d" % [nm, 1 if randf() < 0.5 else 2])
	if st == null:
		return
	var at := Vector3(R.x, R.y + 0.3, R.z) if nm == "wade" or nm == "mud" else (pose.world[j_head].origin if pose.world.size() > j_head else Vector3(R.x, R.y + 2.0, R.z))
	sfx.clip_at(st, at.x, at.y, at.z, {"gain": gain, "rate": randf_range(1.0 - jit, 1.0 + jit), "range": range_m, "ref": 4.0, "wet": 0.1})


func _start_death(W: Snapstilt, fwd: Vector3) -> void:
	var hd := Vector3(W.hit_x, 0.0, W.hit_z)
	fall_dir = hd.normalized() if hd.length() > 0.1 else -fwd
	fall_pivot = Vector3(W.x, W.y, W.z) + fall_dir * 0.25
	thumped = false
	kick_t = randf_range(0.85, 1.4)
	_say("death", 0.95, 0.05, 45.0)


func update(dt: float, _now: float, fx: Variant) -> void:
	var W := R as Snapstilt
	var dead := W.state == &"dead"
	t += dt
	snd_t -= dt
	var st := W.state
	var hostile := not dead and st != &"idle" and st != &"return"
	var fwd := Vector3(sin(W.yaw), 0.0, cos(W.yaw))
	var rgt := Vector3(cos(W.yaw), 0.0, -sin(W.yaw))
	var body := Vector3(W.x, W.y, W.z)
	var vel := Vector3(W.vx, 0.0, W.vz)
	var spd := 0.0 if dead else vel.length()
	var d_t := W.dead_t if dead else 0.0
	# ---- one-shot reactions: a hit, a new state, the snap ----
	if W.flash > prev_flash + 0.2 and not dead:
		sp_hit.kick(5.0 * minf(1.0, (W.last_dmg if W.last_dmg > 0.0 else 20.0) / 30.0))
		if snd_t <= 0.0:
			snd_t = 0.3
			_say("pain", 0.75, 0.08, 38.0)
	prev_flash = W.flash
	if st != prev_state:
		if st == &"alert" and (prev_state == &"idle" or prev_state == &"return" or prev_state == &"search"):
			if W.alert_why == "sight":
				_say("alert", 0.9, 0.05, 45.0)      # the one that saw him; the pack it tells rattles back
			else:
				_say("rattle", 0.45, 0.1, 35.0)
		elif st == &"windup" and W.atk == &"melee":
			_say("rattle", 0.95, 0.05, 42.0)
		elif dead:
			_start_death(W, fwd)
		prev_state = st
	if st == &"attack" and W.atk == &"melee":
		if not snapped_snd and W.state_t >= Snapstilt.STRIKE_HIT:
			snapped_snd = true
			_say("snap", 1.0 if W.snapped else 0.8, 0.05, 45.0)
	else:
		snapped_snd = false
	# ---- what it is doing, blended ----
	var run := _qq(&"run", clampf((spd - 2.0) / 2.5, 0.0, 1.0), 6.0, dt)
	var rear := _qq(&"rear", 1.0 if st == &"windup" else 0.0, 14.0, dt)
	var strike := _qq(&"strike", 1.0 if st == &"attack" else 0.0, 30.0, dt)
	var slump := _qq(&"slump", 1.0 if st == &"recover" else 0.0, 7.0, dt)
	var stag := _qq(&"stag", 1.0 if st == &"stagger" else 0.0, 10.0, dt)
	var stalking := hostile and spd < 3.0 and (st == &"alert" or st == &"pursue" or st == &"search")
	var crouch := _qq(&"crouch", 1.0 if stalking else 0.0, 4.0, dt)
	# alone and standing in water, now and then the jaw goes down to drink
	var dip_on := 0.0
	if not hostile and not dead and spd < 0.3:
		dip_wait -= dt
		if dip_wait <= 0.0 and dip_u < 0.0:
			dip_wait = randf_range(4.0, 9.0)
			if not is_nan(_water(W.x + fwd.x * 1.1, W.z + fwd.z * 1.1)):
				dip_u = 0.0
	if dip_u >= 0.0:
		dip_u += dt / 2.6
		if dip_u >= 1.0 or hostile or dead:
			dip_u = -1.0
		else:
			dip_on = pow(sin(PI * dip_u), 0.6)
	var dip := _qq(&"dip", dip_on, 6.0, dt)
	# the jaw: shut and breathing alone, half open hunting, wide for the tell, slammed in the strike
	var gape_t := 0.06 + 0.04 * sin(t * 1.3)
	if hostile:
		gape_t = 0.22 + 0.08 * sin(t * 2.6)
	match st:
		&"windup":
			gape_t = 1.0
		&"attack":
			gape_t = 1.0 - AnimKit.smooth(W.state_t / Snapstilt.STRIKE_HIT) if W.state_t < Snapstilt.STRIKE_HIT else 0.0
		&"recover":
			gape_t = 0.0
		&"stagger":
			gape_t = 0.55
	gape_t = maxf(gape_t, 0.35 * dip)
	if dead:
		gape_t = 0.0
	var gape := gape_t
	if st == &"attack":      # (the slam is never eased)
		q[&"gape"] = gape_t
	else:
		gape = _qq(&"gape", gape_t, 16.0 if st == &"windup" else 9.0, dt)
	var glow := _qq(&"glow", 1.0 if st == &"windup" else (0.8 if st == &"attack" else (0.2 if hostile else 0.0)), 12.0 if st == &"windup" else 4.0, dt)
	var rattle := _qq(&"rattle", 1.0 if st == &"windup" or (st == &"alert" and W.state_t < 0.6) else 0.0, 20.0, dt)
	var tr := rattle * (0.05 * sin(t * 61.0) + 0.03 * sin(t * 37.0))      # the rattle shakes the head and the jaw
	var head_p := (0.02 if hostile else 0.14) - 0.05 * crouch - 0.5 * rear + 0.08 * strike + 0.85 * slump + 1.2 * dip - 0.35 * stag + 0.1 * run
	# ---- the feet: each keeps its spot on the ground until the knot has gone far enough past it, then steps, one at a time (both off the ground only at a run) ----
	if not feet_ready:
		feet_ready = true
		for F in feet:
			F.at = body + rgt * (F.side * FOOT_W)
			F.at.y = _ground(F.at.x, F.at.z, W.y)
			F.yaw = W.yaw
	var swing := 0.0
	var swing_side := 0.0
	var vdir := vel / spd if spd > 0.05 else Vector3.ZERO
	var lead := clampf(spd * 0.11, 0.0, 0.6)
	for fi in feet.size():
		var F := feet[fi]
		var other := feet[1 - fi]
		var want := body + rgt * (F.side * FOOT_W) + vdir * lead + fwd * 0.04
		if Vector2(want.x - F.at.x, want.z - F.at.z).length() > 3.0:      # (it was moved, or culled a while): just put the foot there
			F.at = Vector3(want.x, _ground(want.x, want.z, W.y), want.z)
			F.u = 1.0
		if F.u >= 1.0 and not dead:
			var off := Vector2(want.x - F.at.x, want.z - F.at.z).length()
			var turn := absf(U.wrap_angle(W.yaw - F.yaw))
			var free := other.u >= 1.0 or (run > 0.5 and other.u > 0.6)
			if free and (off > (0.1 if spd < 0.1 else STEP_AT + 0.1 * run) or turn > 0.7):
				F.from = F.at
				F.u = 0.0
				F.dur = clampf(0.6 / (1.0 + spd * 0.55), 0.15, 0.6)
				F.lift = lerpf(0.36, 0.18, run) + (0.08 if not is_nan(_water(F.at.x, F.at.z)) else 0.0)      # (high steps out of the water)
				# ---- (from here on: the original view, as it survived the drive drop) ----
				F.yaw0 = F.yaw
				F.land_y = _ground(want.x, want.z, W.y)
				sp_thrust.kick(2.6 if spd < 0.9 else (1.6 if spd < 3.0 else 0.8))      # the head darts forward with each step
		if F.u < 1.0:
			if dead:
				F.u = 1.0
			else:
				F.u = minf(1.0, F.u + dt / F.dur)
				var e := AnimKit.smooth(F.u)
				var p := F.from.lerp(want, e)
				p.y = lerpf(F.from.y, F.land_y, e) + F.lift * sin(PI * pow(F.u, 0.75))
				F.at = p
				F.yaw = lerp_angle(F.yaw0, W.yaw, e)
				var sw := sin(PI * F.u)
				if sw > swing:
					swing = sw
					swing_side = F.side
				if F.u >= 1.0:      # down: a wet step
					F.at.y = F.land_y
					var wy := _water(F.at.x, F.at.z)
					var in_water := not is_nan(wy) and wy > F.land_y + 0.04
					if in_water:
						_say("wade", 0.32 if spd < 3.0 else 0.4, 0.07, 24.0)
						if fx != null:
							fx.ripple(F.at.x, wy, F.at.z, 0.55 + 0.1 * spd, 0.8, 0.18)
					else:
						_say("mud", 0.45, 0.07, 22.0)
	# ---- the knot at the hips ----
	var hip_y := HIP_Y - 0.05 * crouch - 0.07 * run - 0.18 * slump - 0.25 * dip + 0.04 * swing - 0.015 + 0.07 * rear      # (it rears UP for the tell: the legs brace, the knot rises)
	var hip_p := 0.35 * run + 0.25 * strike + 0.22 * slump - 0.12 * rear + 0.35 * dip - 0.1 * stag
	var roll := sp_roll.step(0.05 * swing * swing_side, dt)
	var hip_fwd := 0.05 * strike - 0.08 * rear + 0.03 * run
	var hips_at := body + fwd * hip_fwd + rgt * (roll * 0.4)
	# the legs must reach the planted feet: the knot comes down as far as they need
	for F in feet:
		var hp := hips_at + rgt * (F.side * HIP_W)
		var hd := Vector2(F.at.x - hp.x, F.at.z - hp.z).length()
		var reach := L1 + L2 - 0.03
		if hd < reach:
			hip_y = minf(hip_y, F.at.y + ANKLE - body.y + sqrt(reach * reach - hd * hd) + 0.07)
	if dead:      # the legs fold
		hip_y = lerpf(HIP_Y, 0.42, AnimKit.smooth(d_t / 0.35))
		hip_p = lerpf(0.0, 0.3, AnimKit.smooth(d_t / 0.5))
	hips_at.y = body.y + hip_y
	var hips_b := Basis(Vector3.UP, W.yaw) * Basis(Vector3.RIGHT, hip_p) * Basis(Vector3.BACK, roll)
	# ---- the topple: everything turns over about a point on the ground, away from the hit ----
	var top := Transform3D.IDENTITY
	var wilt := 0.0
	var k_axis := Vector3(fall_dir.z, 0.0, -fall_dir.x)
	if dead:
		var u := (d_t - 0.12) / 0.62
		var ang := 1.45 * AnimKit.clamp01(u) * AnimKit.clamp01(u)
		if u > 1.0:
			ang -= 0.08 * sin(AnimKit.clamp01((d_t - 0.74) / 0.32) * PI)      # the little bounce off the ground
		top = Transform3D(Basis.IDENTITY, fall_pivot) * Transform3D(Basis(k_axis, ang), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -fall_pivot)
		wilt = AnimKit.smooth((d_t - 0.2) / 1.0)
		if d_t > SINK_AT:
			top = Transform3D(Basis.IDENTITY, Vector3(0.0, -(d_t - SINK_AT) * 0.28, 0.0)) * top
	elif W.rise > 0.0:      # coming up out of the water (Snapstilt.RISE): the whole plant lifted from under the surface, rocking as it frees its stilts
		var sink := W.rise_sink()
		top = Transform3D(Basis(Vector3(cos(W.yaw), 0.0, -sin(W.yaw)), 0.25 * sink / Snapstilt.RISE_DEPTH * sin(t * 9.0)), Vector3(0.0, -sink, 0.0)) * top
		if not thumped and d_t > 0.72:
			thumped = true
			var hit_at := fall_pivot + fall_dir * 1.3
			var wy2 := _water(hit_at.x, hit_at.z)
			_say("wade" if not is_nan(wy2) else "mud", 0.7, 0.05)
			if fx != null:
				if not is_nan(wy2):
					fx.ripple(hit_at.x, wy2, hit_at.z, 1.8, 1.2, 0.3)
				else:
					fx.dust(Vector3(hit_at.x, body.y + 0.1, hit_at.z), 8, 1.4)
	pose.pos[j_hips] = hips_at
	pose.rot[j_hips] = hips_b
	# ---- the legs ----
	var bend := -fwd
	for F in feet:
		var H := hips_at + hips_b * Vector3(F.side * HIP_W, -0.07, 0.0)
		var A := F.at + Vector3(0.0, ANKLE, 0.0)
		if dead and d_t > kick_t and d_t < kick_t + 0.5 and F.side > 0.0:      # one last kick of a leg
			A += fwd * 0.25 * sin((d_t - kick_t) / 0.5 * PI)
		var K := _knee(H, A, (bend + rgt * F.side * 0.18).normalized())
		var A2 := K + (A - K).normalized() * L2      # (where the shin really ends if the foot is out of reach)
		pose.pos[F.j_thigh] = H
		pose.rot[F.j_thigh] = _bone(H, K, fwd)
		pose.pos[F.j_shin] = K
		pose.rot[F.j_shin] = _bone(K, A2, fwd)
		var sw2 := sin(PI * F.u) if F.u < 1.0 else 0.0
		pose.pos[F.j_foot] = A2
		pose.rot[F.j_foot] = Basis(Vector3.UP, F.yaw) * Basis(Vector3.RIGHT, 0.6 * sw2 + 0.5 * wilt)      # the toes hang and close as it lifts
		pose.scl[F.j_foot] = Vector3(1.0 - 0.38 * sw2, 1.0, 1.0 - 0.15 * sw2)
	# ---- the fronds ----
	var flare := clampf(spd / 4.5, 0.0, 1.0) * 0.8 + 0.7 * rear + 0.4 * stag - 0.5 * wilt
	for i in 2:
		var sd := 1.0 if i == 0 else -1.0
		pose.rot[j_frond[i]] = rest_rot[j_frond[i]] * Basis(Vector3.UP, -sd * flare * 0.55) * Basis(Vector3.RIGHT, -flare * 0.45 + 0.08 * run * sin(t * 26.0 + sd) + 0.04 * sin(t * 1.7 + sd))
	# ---- the head's look and its twitches ----
	twitch_t -= dt
	if twitch_t <= 0.0 and not dead:
		if hostile:
			tw_yaw = randf_range(-0.16, 0.16)
			tw_pitch = randf_range(-0.1, 0.12)
			tw_roll = randf_range(-0.18, 0.18)
			twitch_t = randf_range(0.25, 0.8)
		else:
			tw_yaw = randf_range(-0.65, 0.65)
			tw_pitch = randf_range(-0.2, 0.25)
			tw_roll = randf_range(-0.4, 0.4)      # cocking its head
			twitch_t = randf_range(0.4, 1.7)
	if st == &"windup" or st == &"attack" or st == &"recover" or dead:
		tw_yaw = 0.0
		tw_pitch = 0.0
		tw_roll = 0.0
	var look := 0.0
	var P: Player = Game.player
	if hostile and P != null:
		var kx := P.x if W.sees or W.known == null else W.known.x
		var kz := P.z if W.sees or W.known == null else W.known.z
		look = clampf(U.wrap_angle(atan2(kx - W.x, kz - W.z) - W.yaw), -1.0, 1.0)
	var lk := sp_look.step(look, dt)
	var ty := sp_tw_yaw.step(tw_yaw, dt)
	var tp := sp_tw_pitch.step(tw_pitch, dt)
	var trl := sp_tw_roll.step(tw_roll, dt)
	var thrust := sp_thrust.step(0.0, dt)
	var hit := sp_hit.step(0.0, dt)
	# ---- the stem ----
	var sum := hip_p
	var k_loc := hips_b.inverse() * k_axis      # dead: the stem keeps falling the way the body went
	for i in N_NECK:
		var p := P_IDLE[i]
		p += rear * (P_REAR[i] - P_IDLE[i]) + strike * (P_STRIKE[i] - P_IDLE[i]) + slump * (P_SLUMP[i] - P_IDLE[i]) + dip * (P_DIP[i] - P_IDLE[i])
		p += run * (P_RUN[i] - P_IDLE[i]) + stag * (P_STAG[i] - P_IDLE[i]) + wilt * (P_DEAD[i] - P_IDLE[i])
		p += (-0.06 if i < 3 else 0.14) * thrust + hit * 0.06 + 0.025 * sin(t * 1.1 + i * 0.7)
		sum += p
		var b := Basis(Vector3.UP, (lk + ty) * LOOK_K[i]) * Basis(Vector3.RIGHT, p)
		if dead:
			b = Basis(k_loc, 0.16 * wilt) * b
		pose.rot[j_neck[i]] = rest_rot[j_neck[i]] * b
	# ---- the head: points where it should whatever the stem does ----
	var hy := (lk + ty) * 0.4 + tr * 0.4
	var hpit := head_p + tp + tr - sum - hit * 0.1
	if dead:
		hpit = lerpf(hpit, 0.7, wilt)
	pose.rot[j_head] = rest_rot[j_head] * Basis(Vector3.UP, hy) * Basis(Vector3.RIGHT, hpit) * Basis(Vector3.BACK, trl + tr * 0.5)
	var gu := gape * GAPE_U + tr * 0.6
	var gl := gape * GAPE_L + tr * 0.3
	pose.rot[j_jaw_u] = rest_rot[j_jaw_u] * Basis(Vector3.RIGHT, -gu)
	pose.rot[j_jaw_l] = rest_rot[j_jaw_l] * Basis(Vector3.RIGHT, gl)
	# the sap strands, stretched from the lower lobe to the upper
	var bu := Basis(Vector3.RIGHT, -gu)
	var bl := Basis(Vector3.RIGHT, gl)
	for i in j_strand.size():
		var s: Vector3 = STRANDS[i]
		var lo := HINGE + bl * (s + Vector3(0.0, -0.012, 0.0))
		var hi := HINGE + bu * (s + Vector3(0.0, 0.012, 0.0))
		var span := hi - lo
		var ln := span.length()
		var js := j_strand[i]
		pose.pos[js] = lo
		var th := AnimKit.smooth((gape - 0.06) / 0.12) * clampf(0.2 / maxf(0.05, ln), 0.45, 1.0)      # (thinner as it stretches)
		if th < 0.02 or ln < 0.01:
			pose.scl[js] = Vector3(0.0001, 0.0001, 0.0001)
		else:
			pose.rot[js] = _bone(hi, lo, Vector3.BACK)      # (its +Y runs from the lower lobe up to the upper)
			pose.scl[js] = Vector3(th, ln, th)
	pose.compose(top)
	# ---- glow, flash, the bar ----
	var d := batch.data
	var o := row * batch.stride
	var fade := 1.0 - AnimKit.smooth((d_t - 0.1) / 1.6) if dead else 1.0
	d[o] = 0.3 * W.flash * W.flash
	d[o + 8] = fade * (0.45 + 0.12 * sin(t * 2.1 + float(row)) + 1.15 * glow + 0.35 * gape)      # (above ~2 the amber blooms out to yellow-white: amber is the swamp's danger colour)
	d[o + 9] = fade * (0.65 + 0.35 * sin(t * 3.3 + float(row) * 1.7) + 0.9 * glow)
	d[o + 19] = fade * gape * (0.3 + 0.45 * glow)
	update_bar(dt, 2.75, 0.7 / 0.86)
	upload()
