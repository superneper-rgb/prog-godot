class_name SamboMech
extends Node3D
## SAMBO 2.0 (user, 2026-11-19: the replacement mech his rich parents drop; picked the "rich-kid luxury mech": white and gold, chrome, the family crest, his mannequin head on top). The model is
## assets/palace/sambo_mech.glb (tools/palace/build_palace_models.py: rigid parts on their pivots), delivered in assets/palace/drop_pod.glb. Here: the pod's fall and opening and the mech's
## power-up for the finale (levels/palace/palace_finale.gd), the head seated in the collar (Sambo's own SamboBody, the suit's head with the little alien in it, its robot legs tucked), and the
## boss fight (levels/palace/palace_level.gd "boss").
## The fight goes DOWN the building (user, 2026-11-20: "he should be trying to scale down the building while attacking you because he wants to attack FOINT CITY because he got exposed,
## and Prog is stopping him"), in three acts, a checkpoint each:
##   1 the top slab   the gatling, the jet leap onto him, the charge; the fist up close.
##                    At ACT1_TO it SMASHES DOWN through the slab (a beat: `smash`): a jet leap onto the west bay's breakaway panel (PalaceSite.PANEL), through it and floors 9 and 8's
##                    open steel to floor 6; Prog dives in after it.
##   2 floor 6        the double-height bay under floor 8's steel: the same, quicker, low leaps, and missiles.
##                    At ACT2_TO it makes for the city (a beat: `jetfail`): a run at the west edge and a jet leap off it; the jets, shot to bits, blow up on its back and throw it back in.
##   3 floor 6        crippled: no jets, its chest doors blown off and the core bare, limping: the gatling, missiles, the stomp, a limping charge. At zero it shakes itself
##                    apart; the ending plays where it falls.
## The third pass (user, 2026-11-21: "he is incredibly difficult to fight and annoying as hell to as well. Last time I fought he didnt even start walking down and when he does it
## doesnt make for an easy or really doable combat encounter"), on the lines of the Ratchet & Clank and Jak bosses: ONE attack at a time, each with its own wind-up and a mark on the
## floor (the gatling's red sight, a red ring where a leap or the fist comes down, a charge's lane as far as what it will crash into, every missile's spot from launch), each
## followed by a moment stood venting with its core open (RECOVER) and a walk before the next. The gatling's rounds are gold tracers at 26 m/s that follow him only so fast (a
## strafe outruns them; cover stops them) and a burst takes 18 hp at most (it was a hail of bolts led at him, up to 94 hp a burst). A charge into the core, a column or the rail
## stuns it. Every STAGGER_EVERY of its hp it rocks back and a health cell falls out of it; two lie by him as each act starts. And its body takes the hits it is shown taking
## (_targets: until now its own solid stopped them). A scripted player measured the second pass at 10 % of its hp in three minutes, dying three times.
## What the second pass (user, 2026-11-20: "the boss fight isn't fun, him being invulnerable and barely moving, and when he starts going down there's not really much you can do, and it looks
## really bad animation wise") changed from the first: its plating took x0.12 and each act's last stretch of hp waited for the act to end, so for long stretches nothing hurt it; it walked
## at a slow march; act 2 was a ride on its back down the west face, Prog with little to do, and the climb pose was a stiff mannequin. Now every hit counts (plating x0.4, the core x1.6 when
## its doors are open, the dome x0.75), heavy damage staggers it and knocks its doors open, parts fly off as it breaks, it never stops moving (strafing on its legs with its torso turned
## to aim, jet leaps, dashes), and the acts change at once when their hp is gone.
## The chat is on Prog's side: donations come in as it breaks.

const MODEL := "res://assets/palace/sambo_mech.glb"
const POD := "res://assets/palace/drop_pod.glb"
const HP := 6000.0               # (user, 2026-11-21, at 12000: "he takes too much damage, this isn't supposed to be a long serious boss": a scripted sloppy player took 162 s at 12000)
const BIG := 1.0e7
const ARMOUR := 0.5              # the plating (was 0.12, then 0.4)
const DOME_K := 1.0              # the glass over his head
const CORE_SHUT := 0.5
const CORE_OPEN := 2.5           # the core while its doors are open: where the fight is won (was 1.6)
const CORE_BARE := 1.6           # its doors blown off (act 3): open all the time
const BODY_R := 1.25             # its body's target: the whole of it, feet to shoulders (was r 1.15 from the hips up, inside its own 1.3 m solid: see _targets)
const SOLID_R := 0.9             # its solid, inside the body's target
const POD_AT := Vector3(166.0, 30.0, 211.0)      # where the pod comes down: the top slab's north half, clear of the core
const START := Vector3(172.4, 30.0, 207.2)       # where the mech steps out to (east of the pod: open slab; at the core's corner the step-out shot saw half of it behind the core)
const BOUNDS := Rect2(149.4, 185.4, 27.2, 31.2)  # the slabs it keeps to (x, z, w, d): the top and floor 6 are the same size
const CORE_R := Rect2(156.6, 194.6, 12.8, 12.8)  # the core with its room (it never lands in it)
const TOP := 30.0                # PalaceSite.ly(10)
const FLOOR6 := 14.0             # PalaceSite.ly(6)
const HOLE := Vector3(151.0, 30.0, 207.8)        # the middle of the top slab's breakaway bay (PalaceSite.PANEL)
const SPEED := 3.4
const TURN := 2.6
# its attacks: one at a time, each with its own wind-up and a mark on the floor, each followed by a moment standing venting with its core open (RECOVER) and a walk before the next
const GAT_WIND := 1.0            # the barrels spinning up, the laser on him
const GAT_FIRE := 2.0
const GAT_RATE := 10.0           # rounds a second
const GAT_V := 26.0              # m/s: gold tracers you can see coming (they were 40 m/s bolts led at him, 13 a second)
const GAT_DMG := 3.0
const GAT_CAP := 18.0            # the most one burst takes off him
const GAT_SIDE := 4.8            # how fast (m/s across his path) the stream can follow him: running across it outruns it (he runs at 6.2)
const RING_V := 11.0
const RING_MAX := 12.0
const RING_DMG := 10.0
const MISSILE_DMG := 12.0
const MISSILE_R := 2.4
const SLAM_DMG := 16.0
const SLAM_R := 3.0
const CHARGE_DMG := 16.0
const CHARGE_LEN := 16.0
const LAND_DMG := 20.0
const LAND_R := 2.6
const VENT_T := 3.0
const ACT1_TO := 0.67            # the smash down to floor 6
const ACT2_TO := 0.34            # the jets blow up
const STAGGER_EVERY := 0.12      # of its hp knocked off since the last stagger: it rocks back and a health cell falls out of it
const CROUCH_T := 0.6            # a jet leap's wind-up
const RECOVER := {&"gatling": 1.6, &"hop": 2.6, &"charge": 1.4, &"crash": 3.4, &"slam": 1.8, &"missiles": 2.2, &"stomp": 2.0, &"stagger": 1.0}
const CELL_HP := 30.0
const CELL_LIFE := 14.0
const SMASH_T := 4.6
const BLOW_AT := 3.55            # the jetfail: when the blower blows (after it hangs out over the drop with its jets coughing)
const JETFAIL_T := 6.0           # (1.7 s after it comes down, as before: up off its knee)
# where it can stand (its whole body clear): a grid over the slabs, read off the World at level load
const G_X0 := 149.0
const G_Z0 := 185.0
const G_CELL := 0.5
const G_NX := 58
const G_NZ := 64
const G_R := 1.45

var lv: PalaceLevel
var mech: Node3D
var pod: Node3D
var P_ := {}                     # part name -> Node3D
var R_ := {}                     # part name -> its rest Transform3D (local)
var petals: Array[Node3D] = []
var cap: Node3D
var head: SamboBody = null
var legs: HeadLegs = null
var mode := &"off"               # off | pod | idle | fight | dying | dead
var destroyed := false
var x := START.x
var z := START.z
var y := START.y
var yaw := PI                    # where its torso faces (and aims)
var hip_yaw := PI                # where its legs face (the way it walks; within 1.25 rad of yaw)
var hp := HP
var act := 1                     # 1 the top slab, 2 floor 6, 3 floor 6 crippled
var mv := &"walk"
var mv_t := 0.0
var cd := 2.0
var doors := 0.0
var vent := 0.0
var glow := 0.0
var flash := 0.0
var step_ph := 0.0
var speed := 0.0
var barrel_spin := 0.0
var lids := 0.0
var fist := 0.0
var stomp_lift := 0.0
var lean := 0.0
var crouch := 0.0                # knees bent, hips down (a leap's wind-up, a landing)
var tuck := 0.0                  # in the air: knees up
var stagger := 0.0               # rocked back
var kneel := 0.0                 # down on its right knee
var tilt := 0.0                  # the whole of it tipped back (thrown)
var jet := 0.0                   # the feet's jets
var back_jet := 0.0              # the back's (a dash, a charge)
var bare := false                # its chest doors are gone: the core always open
var bad_leg := 0.0               # its right knee, busted when the jetfail throws it down on it: act 3 limps on it (user, 2026-11-22: it came down looking busted, then fought as if it wasn't)
var dying_t := 0.0
var mercy := 0.0
var t_body: Target
var t_core: Target
var t_dome: Target
var solid: World.Solid = null
var beat := &""                  # a transition playing (the level's cine while it does): smash | jetfail
var beat_t := 0.0
var cine: Cutscene               # the beats' camera (PalaceLevel.cine)
var _registered := false
var _glow_mats: Array[StandardMaterial3D] = []
var _glow_base: Array[float] = []
var _core_mats: Array[StandardMaterial3D] = []
var _ring: MeshInstance3D
var _ring_r := -1.0
var _ring_c := Vector3.ZERO
var _ring_hit := false
var _missiles: Array[Dictionary] = []      # {from, at, t, dur, node, mark}
var _miss_pool: Array[MeshInstance3D] = []
var _mark_pool: Array[MeshInstance3D] = []
var _gat_t := 0.0
var _gat_n := 0
var _said := {}
var _say_t := 0.0
var _donated := 0
var _trail: MeshInstance3D
var _thud: AudioStreamPlayer3D
var _roar: AudioStreamPlayer3D
var _rng := RandomNumberGenerator.new()
var _strafe := 1.0
var _strafe_t := 0.0
var _last_mv := &""
var _stag := 0.0
var _spark_t := 0.0
var _hop_from := Vector3.ZERO
var _hop_to := Vector3.ZERO
var _hop_h := 0.0
var _hop_dur := 0.0
var _hop_up := false
var _landed := false
var _grid := {}                  # floor y (int) -> PackedByteArray (1 where it can stand)
var _gone := {}                  # part name -> the parent it was blown off
var _debris: Array[Dictionary] = []        # {node, v, w, floor, t}
var _chunks: Array[MeshInstance3D] = []    # the slab's pieces (the smash)
var _flames: Array[MeshInstance3D] = []    # the jets: feet L, R; back L, R
var _jet_light: OmniLight3D
var _beat_from := Vector3.ZERO
var _beat_yaw := 0.0
var _p_from := Vector3.ZERO
var _p_to := Vector3.ZERO
var _lane := 207.8               # jetfail: the line along z it runs to the edge on (a bay's middle, clear of the columns)
var _flash_t := 0.0              # the blast's light (jetfail)
var _rec := 0.0                  # a recover's time left (mv "recover": stood still, venting, its core open)
var _rec_of := &""               # what it is recovering from
var _gat_ang := 0.0              # the gatling stream's heading
var _gat_burst := 0.0            # what this burst has taken off him
var _tracers: Array[Dictionary] = []       # {node, p, v, life}
var _trc_pool: Array[MeshInstance3D] = []
var _laser: MeshInstance3D       # the gatling's sight
var _lane_mk: MeshInstance3D     # a charge's path on the floor
var _land_mk: MeshInstance3D     # where a leap comes down / where the fist lands
var _charge_dir := Vector2.ZERO
var _charge_len := 0.0
var _charge_hit := false
var _cells: Array[Dictionary] = []         # health cells it spills: {node, p, v, t}
var _cell_pool: Array[MeshInstance3D] = []


func setup(level: PalaceLevel) -> void:
	lv = level
	name = "SamboMech"
	_rng.seed = 2
	mech = (load(MODEL) as PackedScene).instantiate()
	add_child(mech)
	for n: Node in mech.find_children("*", "Node3D", true, false):
		P_[String(n.name)] = n
		R_[String(n.name)] = (n as Node3D).transform
	pod = (load(POD) as PackedScene).instantiate()
	add_child(pod)
	for i in 4:
		var p := pod.find_child("petal_%d" % (i + 1), true, false) as Node3D
		if p != null:
			petals.append(p)
			R_["petal_%d" % (i + 1)] = p.transform
	cap = pod.find_child("pod_cap", true, false) as Node3D
	if cap != null:
		R_["pod_cap"] = cap.transform
	# its lights and its core: own copies of their materials, so they can be dimmed and brought up
	for mi: Node in mech.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for s in m.mesh.get_surface_count():
			var src := m.get_active_material(s) as StandardMaterial3D
			if src == null:
				continue
			var nm := src.resource_name
			if nm.contains("glow_warm") or nm.contains("core_glow"):
				var c := src.duplicate() as StandardMaterial3D
				m.set_surface_override_material(s, c)
				_glow_mats.append(c)
				_glow_base.append(c.emission_energy_multiplier)
				if nm.contains("core_glow"):
					_core_mats.append(c)
	t_body = Target.new(9300, x, z, y + 0.2, {"r": BODY_R, "h": 4.2, "max": BIG, "hp": BIG, "boss": true, "heavy": true})
	t_core = Target.new(9301, x, z, y + 3.2, {"r": 0.55, "h": 0.9, "max": BIG, "hp": BIG, "boss": true})
	t_dome = Target.new(9302, x, z, y + 4.55, {"r": 0.5, "h": 0.75, "max": BIG, "hp": BIG, "boss": true})
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.0
	tm.rings = 64
	tm.ring_segments = 6
	_ring.mesh = tm
	_ring.material_override = _add_mat(Color(1.0, 0.72, 0.25, 0.9))
	_ring.visible = false
	add_child(_ring)
	var tr := CylinderMesh.new()      # the pod's fire on the way down
	tr.top_radius = 0.0
	tr.bottom_radius = 1.0
	tr.height = 1.0
	tr.radial_segments = 12
	_trail = MeshInstance3D.new()
	_trail.mesh = tr
	_trail.material_override = _add_mat(Color(1.0, 0.5, 0.15, 0.85))
	_trail.visible = false
	add_child(_trail)
	_thud = AudioStreamPlayer3D.new()
	_thud.stream = Cutscene.synth(0.7, [[0.0, 0.5, 70.0, 32.0, &"sine", 0.6, 0.004], [0.0, 0.12, 180.0, 60.0, &"triangle", 0.25, 0.002]], [[0.0, 0.25, &"lowpass", 400.0, 120.0, 0.7, 0.35, 0.002]])
	_thud.bus = &"SFX"
	_thud.unit_size = 16.0
	add_child(_thud)
	_roar = AudioStreamPlayer3D.new()      # a jet's burn: a rush of air over a low roar
	_roar.stream = Cutscene.synth(1.1, [[0.0, 1.0, 55.0, 80.0, &"sine", 0.35, 0.05]], [[0.0, 1.05, &"bandpass", 500.0, 1400.0, 0.8, 0.45, 0.04], [0.0, 1.05, &"lowpass", 260.0, 180.0, 0.7, 0.4, 0.03]])
	_roar.bus = &"SFX"
	_roar.unit_size = 18.0
	add_child(_roar)
	for i in 10:
		var mm := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.12
		cm.height = 0.7
		mm.mesh = cm
		var gm := StandardMaterial3D.new()
		gm.albedo_color = Color(0.95, 0.74, 0.3)
		gm.metallic = 1.0
		gm.roughness = 0.25
		gm.emission_enabled = true
		gm.emission = Color(1.0, 0.5, 0.15)
		gm.emission_energy_multiplier = 1.5
		mm.material_override = gm
		mm.visible = false
		add_child(mm)
		_miss_pool.append(mm)
		var mk := MeshInstance3D.new()
		var mt := TorusMesh.new()
		mt.inner_radius = 2.2
		mt.outer_radius = 2.6
		mt.rings = 40
		mt.ring_segments = 4
		mk.mesh = mt
		mk.material_override = _add_mat(Color(1.0, 0.1, 0.06, 0.8))
		mk.visible = false
		add_child(mk)
		_mark_pool.append(mk)
	# the gatling's rounds: gold tracers, long enough to read in flight
	var tm2 := StandardMaterial3D.new()
	tm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm2.albedo_color = Color(1.0, 0.78, 0.35)
	var tcm := CapsuleMesh.new()
	tcm.radius = 0.07
	tcm.height = 0.9
	tcm.radial_segments = 6
	tcm.rings = 1
	for i in 32:
		var tn := MeshInstance3D.new()
		tn.mesh = tcm
		tn.material_override = tm2
		tn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tn.visible = false
		add_child(tn)
		_trc_pool.append(tn)
	# its tells: the gatling's red sight, a charge's lane on the floor, the mark where a leap or the fist comes down
	var lm := BoxMesh.new()
	lm.size = Vector3(0.035, 0.035, 1.0)
	_laser = MeshInstance3D.new()
	_laser.mesh = lm
	_laser.material_override = _add_mat(Color(1.0, 0.12, 0.08, 0.95))
	_laser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_laser.visible = false
	add_child(_laser)
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.0, 1.0)
	_lane_mk = MeshInstance3D.new()
	_lane_mk.mesh = pm
	_lane_mk.material_override = _add_mat(Color(1.0, 0.16, 0.06, 0.45))
	_lane_mk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lane_mk.visible = false
	add_child(_lane_mk)
	var lt := TorusMesh.new()
	lt.inner_radius = 0.86
	lt.outer_radius = 1.0
	lt.rings = 48
	lt.ring_segments = 4
	_land_mk = MeshInstance3D.new()
	_land_mk.mesh = lt
	_land_mk.material_override = _add_mat(Color(1.0, 0.1, 0.06, 0.85))
	_land_mk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_land_mk.visible = false
	add_child(_land_mk)
	# the health cells it spills when it staggers: a green glow in a little cage
	var cg := StandardMaterial3D.new()
	cg.albedo_color = Color(0.08, 0.7, 0.22)
	cg.emission_enabled = true
	cg.emission = Color(0.1, 0.9, 0.3)
	cg.emission_energy_multiplier = 1.1      # (at 3 the glow burnt out to white: a lamp, not a health cell)
	var cc := StandardMaterial3D.new()
	cc.albedo_color = Color(0.85, 0.85, 0.88)
	cc.metallic = 1.0
	cc.roughness = 0.3
	var csm := SphereMesh.new()
	csm.radius = 0.27
	csm.height = 0.54
	csm.radial_segments = 12
	csm.rings = 6
	var ccm := CylinderMesh.new()
	ccm.top_radius = 0.26
	ccm.bottom_radius = 0.26
	ccm.height = 0.06
	ccm.radial_segments = 12
	for i in 6:
		var cn := MeshInstance3D.new()
		cn.mesh = csm
		cn.material_override = cg
		for dy: float in [-0.25, 0.25]:
			var band := MeshInstance3D.new()
			band.mesh = ccm
			band.material_override = cc
			band.position = Vector3(0.0, dy, 0.0)
			cn.add_child(band)
		cn.visible = false
		add_child(cn)
		_cell_pool.append(cn)
	# the slab's pieces for the smash: broken concrete, the top slab's own surface
	var conc := PalaceKit.ph("concrete_floor_worn_001", {"tile": 1.2, "tint": Color(0.62, 0.61, 0.63)})
	for i in 14:
		var ch := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(_rng.randf_range(0.5, 1.5), _rng.randf_range(0.22, 0.34), _rng.randf_range(0.5, 1.3))
		ch.mesh = bm
		ch.material_override = conc
		ch.visible = false
		add_child(ch)
		_chunks.append(ch)
	_jets()
	cine = BeatCine.new()
	cine.name = "BossBeats"
	add_child(cine)
	_set_power(0.0)
	_show(false)


func _add_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	return m


## Its jets: a flame under each foot, two out of the gold blower on its back, and one warm light at its feet while they burn
func _jets() -> void:
	var fm := _add_mat(Color(1.0, 0.62, 0.22, 0.9))
	var core := _add_mat(Color(0.75, 0.85, 1.0, 0.95))
	for spec: Array in [["foot_L", Vector3(0.95, 0.02, 0.05), Vector3.DOWN], ["foot_R", Vector3(-0.95, 0.02, 0.05), Vector3.DOWN],
			["torso", Vector3(0.2, 3.62, -1.12), Vector3(0.0, -0.35, -1.0)], ["torso", Vector3(-0.2, 3.62, -1.12), Vector3(0.0, -0.35, -1.0)]]:
		var host := P_.get(String(spec[0])) as Node3D
		if host == null:
			host = mech
		var f := MeshInstance3D.new()
		var cm := CylinderMesh.new()      # wide at the nozzle (+y), its tip down the burn
		cm.top_radius = 0.24
		cm.bottom_radius = 0.0
		cm.height = 1.0
		cm.radial_segments = 10
		cm.rings = 1
		f.mesh = cm
		f.material_override = fm
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var inner := MeshInstance3D.new()      # its white-hot middle
		var im := CylinderMesh.new()
		im.top_radius = 0.11
		im.bottom_radius = 0.0
		im.height = 0.6
		im.radial_segments = 8
		im.rings = 1
		inner.mesh = im
		inner.material_override = core
		inner.position = Vector3(0.0, 0.2, 0.0)
		inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.add_child(inner)
		host.add_child(f)
		# placed in the host's rest space: the nozzle on the point, the burn along the direction
		var to_host := (host.global_transform.affine_inverse() * mech.global_transform) if host != mech else Transform3D.IDENTITY
		var p: Vector3 = to_host * (spec[1] as Vector3)
		var d: Vector3 = (to_host.basis * (spec[2] as Vector3)).normalized()
		var bx := Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.FORWARD)      # -z along d
		f.set_meta(&"base", Transform3D(bx * Basis(Vector3.RIGHT, PI / 2.0), p))           # (the cylinder's -y down the burn)
		f.visible = false
		_flames.append(f)
	_jet_light = OmniLight3D.new()
	_jet_light.light_color = Color(1.0, 0.62, 0.3)
	_jet_light.omni_range = 9.0
	_jet_light.light_energy = 0.0
	_jet_light.shadow_enabled = false
	_jet_light.position = Vector3(0.0, 0.4, 0.0)
	mech.add_child(_jet_light)


func _show(v: bool) -> void:
	mech.visible = v
	pod.visible = v


# ---------------------------------------------------------------------------------------------- the finale's beats

## The pod on its way down: f 0 high in the sky .. 1 on the slab
func pod_fall(f: float) -> void:
	mode = &"pod"
	_show(true)
	var hi := POD_AT + Vector3(-60.0, 260.0, 140.0)
	var at := hi.lerp(POD_AT, clampf(f, 0.0, 1.0))
	pod.global_transform = Transform3D(Basis(Vector3.UP, 0.4), at)
	_place_in_pod()
	_trail.visible = f < 1.0
	if _trail.visible:
		var bk := (hi - POD_AT).normalized()
		_trail.global_transform = PalaceKit.span(at + bk * 1.0, at + bk * (12.0 + 30.0 * (1.0 - f)), 3.0, 3.0)


## The pod opens: the cap blows off, the petals fold down (u 0..1)
func pod_open(u: float) -> void:
	if cap != null:
		var c := Cutscene.seg(u, 0.0, 0.4)
		var rest: Transform3D = R_["pod_cap"]
		cap.transform = rest.translated(Vector3(0.0, c * 9.0 - c * c * 6.0, c * 3.0)).rotated_local(Vector3.RIGHT, c * 2.4)
		cap.visible = c < 0.98
	for i in petals.size():
		var rest: Transform3D = R_["petal_%d" % (i + 1)]
		var k := Cutscene.ease_out(Cutscene.seg(u, 0.18 + i * 0.04, 0.75 + i * 0.05))
		petals[i].transform = rest * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(100.0) * k), Vector3.ZERO)


func _place_in_pod() -> void:
	x = pod.global_position.x
	z = pod.global_position.z
	y = pod.global_position.y + 0.3
	yaw = pod.global_rotation.y + PI
	hip_yaw = yaw
	_pose_root()


## The mech's lights and core (0 dead .. 1 on)
func _set_power(u: float) -> void:
	glow = u
	for i in _glow_mats.size():
		_glow_mats[i].emission_energy_multiplier = _glow_base[i] * u * (1.0 + 0.6 * flash)


## The head, onto the collar: the suit's head with the little alien in it (Sambo's SamboBody, cut to its head), its legs tucked
func seat_head(sb: SamboBody, hl: HeadLegs) -> void:
	head = sb
	legs = hl
	head.split(&"head")


## Where the head sits: the collar's socket, world space (the neck stump on it)
func socket_xf() -> Transform3D:
	var s := P_.get("head_socket") as Node3D
	return s.global_transform if s != null else global_transform


## The head at the socket (its rest neck stump on the socket, facing the mech's way; tipped with the torso when it is thrown or staggers)
func head_to_socket(u: float = 1.0, from: Transform3D = Transform3D.IDENTITY) -> void:
	if head == null:
		return
	var sx := socket_xf()
	var b := Basis(Vector3.UP, yaw)
	if mode == &"fight" or mode == &"dying":
		b = Basis(Vector3.UP, hip_yaw) * Basis(Vector3.RIGHT, -tilt) * Basis(Vector3.UP, yaw - hip_yaw) * Basis(Vector3.RIGHT, _torso_pitch())
	var seated := Transform3D(b, sx.origin - b * Vector3(0.0, HeadLegs.HIP_Y - 0.02, 0.0))
	head.global_transform = from.interpolate_with(seated, u) if u < 1.0 else seated


# ---------------------------------------------------------------------------------------------- the fight

## The fight begins (the finale is over, or a checkpoint): out of the pod, powered, his head on
func begin(retry: bool, quiet: bool = false) -> void:
	destroyed = false
	hp = HP
	act = 1
	mv = &"walk"
	mv_t = 0.0
	cd = 1.6
	doors = 0.0
	vent = 0.0
	dying_t = 0.0
	_donated = 0
	_said.clear()
	_clear_missiles()
	_clear_cells()
	_end_beat()
	_mend()
	_still()
	lv.site.set_panel(true)
	_show(true)
	mech.visible = true
	if retry or mode != &"idle":
		pod.global_transform = Transform3D(Basis(Vector3.UP, 0.4), POD_AT)
		pod_open(1.0)
		x = START.x
		z = START.z
		y = START.y
		yaw = PI
		if head == null:      # (the finale's legs on his head: fitting new ones each time put a second set on it)
			seat_head(lv.sambo.body, lv.finale.legs)
		lv.sambo.held = true
		if legs != null:
			legs.out = 1.0
			legs.tuck = 1.0
			legs.pose()
	hip_yaw = yaw
	_set_power(1.0)
	mode = &"fight"
	_rec = 0.0
	if solid == null:
		solid = lv.world.add({"kind": "disc", "cx": x, "cz": z, "r": SOLID_R, "bottom": y, "top": y + 4.6, "tag": "mech", "no_cam": true})      # (inside its body's target: a shot meets the target first)
	solid.set_off(false)
	solid.set_span(y, y + 4.6)
	solid.place(x, z)
	_register()
	_bar()
	if not quiet:
		say("s_mech_11")


## Every pose and burn back to standing still
func _still() -> void:
	crouch = 0.0
	tuck = 0.0
	stagger = 0.0
	kneel = 0.0
	tilt = 0.0
	lean = 0.0
	jet = 0.0
	back_jet = 0.0
	fist = 0.0
	stomp_lift = 0.0
	lids = 0.0
	speed = 0.0
	_stag = 0.0


## A checkpoint inside the fight: act 2 starts where it came down through the slab on floor 6; act 3 with its jets blown and its doors gone
func begin_act(n: int) -> void:
	begin(true, true)
	_say_t = 0.0
	_said.clear()
	act = n
	lv.site.set_panel(false)
	x = HOLE.x
	z = HOLE.z
	y = FLOOR6
	var P := Game.player
	yaw = atan2(P.x - x, P.z - z) if P != null else PI / 2.0
	hip_yaw = yaw
	cd = 2.0
	if n == 2:
		hp = HP * ACT1_TO
		_blow_parts(true)
	else:
		hp = HP * ACT2_TO
		_blow_parts(true)
		for nm: String in ["exhaust", "chest_door_L", "chest_door_R"]:
			_detach(nm, Vector3.ZERO, true)
		bare = true
		bad_leg = 1.0
	_donations(true)
	if solid != null:
		solid.set_span(y, y + 4.6)
		solid.place(x, z)
	_act_cells()
	_bar()


## Straight to the end (its checkpoint): already blown up on floor 6, his head where the ending finds it
func wreck() -> void:
	act = 3
	_end_beat()
	_clear_missiles()
	_clear_cells()
	_unregister()
	if lv.bo != null:
		lv.bo.boss_bar(null)
	lv.site.set_panel(false)
	mode = &"dead"
	destroyed = true
	mech.visible = false
	_jets_off()
	if solid != null:
		solid.set_off(true)
	head_to_socket()


## Back up in the sky: no pod, no mech, no fight, no head in its collar (a checkpoint loaded from before the finale)
func reset() -> void:
	mode = &"off"
	destroyed = false
	hp = HP
	_clear_missiles()
	_clear_cells()
	_unregister()
	if lv.bo != null:
		lv.bo.boss_bar(null)
	if solid != null:
		solid.set_off(true)
	head = null
	legs = null
	act = 1
	_end_beat()
	_mend()
	_still()
	lv.site.set_panel(true)
	_trail.visible = false
	_ring.visible = false
	_jets_off()
	_set_power(0.0)
	_show(false)


func _register() -> void:
	if _registered or Game.combat == null:
		return
	_registered = true
	for t: Target in [t_body, t_core, t_dome]:
		t.hp = BIG
		t.dead = false
		Game.combat.targets.append(t)


func _unregister() -> void:
	if not _registered or Game.combat == null:
		return
	_registered = false
	for t: Target in [t_body, t_core, t_dome]:
		Game.combat.targets.erase(t)


func _exit_tree() -> void:
	_unregister()


func _open() -> bool:
	return bare or doors > 0.6


func _bar() -> void:
	if lv.bo != null:
		lv.bo.boss_bar({"name": "SAMBO 2.0", "f": hp / HP, "label": "CORE EXPOSED" if _open() else ("PHASE %d" % act), "hot": _open()})


func say(id: String) -> void:
	if lv.sambo.talking() or _say_t > 0.0:
		return
	_said[id] = int(_said.get(id, 0)) + 1
	_say_t = lv.sambo.say(id) + 1.5


func say_once(id: String) -> void:
	if not _said.has(id):
		say(id)


## One of these, among the ones he has said least
func say_one_of(ids: Array) -> void:
	var n := 1 << 20
	var pick: Array[String] = []
	for id: String in ids:
		var k := int(_said.get(id, 0))
		if k < n:
			n = k
			pick.clear()
		if k == n:
			pick.append(id)
	if not pick.is_empty():
		say(pick[_rng.randi() % pick.size()])


func tick(dt: float) -> void:
	if _grid.is_empty():      # (where it can stand: read on the first frame of play, the World's solids all in by then)
		_grid[int(TOP)] = _scan(TOP)
		_grid[int(FLOOR6)] = _scan(FLOOR6)
	if mode == &"off" or not mech.visible:
		_debris_tick(dt)
		return
	_say_t = maxf(0.0, _say_t - dt)
	flash = maxf(0.0, flash - dt * 4.0)
	if mode == &"fight":
		_fight(dt)
	elif mode == &"dying":
		_dying(dt)
	if mode == &"fight" or mode == &"dying" or mode == &"idle":
		_pose(dt)
		_burn(dt)
		if head != null and mode != &"dead":
			head_to_socket()
			head.speed = 0.0
			head.update(dt)
			if legs != null:
				legs.pose()
	_missiles_tick(dt)
	_tracers_tick(dt)
	_ring_tick(dt)
	_cells_tick(dt)
	_debris_tick(dt)


func _fight(dt: float) -> void:
	var P := Game.player
	if P == null:
		return
	mercy = maxf(0.0, mercy - dt)
	_spark_t -= dt
	_damage_in()
	if mode != &"fight":
		return
	vent = maxf(0.0, vent - dt)
	doors = move_toward(doors, 1.0 if vent > 0.0 else 0.0, dt * (3.0 if vent > 0.0 else 1.6))
	mv_t += dt
	if beat != &"":
		_beat(dt, P)
	else:
		_moves(dt, P)
		_separate(P)
		if (mv == &"walk" or mv == &"recover") and _rng.randf() < dt * 0.05:      # (his patter, by act, between his attacks)
			say_one_of(BANTER[act - 1])
	_targets()
	if solid != null:
		solid.set_span(y, y + 4.6)
		solid.place(x, z)
	if act >= 2 and _rng.randf() < dt * (2.5 if act == 3 else 0.6):      # damaged: sparks from the joints
		Game.fx.sparks(Vector3(x, y + 2.5 + _rng.randf() * 1.5, z) + Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)), 6, 4.0, null, 0xffc060)
	if bad_leg > 0.5 and _rng.randf() < dt * (6.0 if absf(speed) > 0.1 else 1.5):      # the busted knee sparks, more as it walks on it
		var kn := P_.get("shin_R") as Node3D
		if kn != null:
			Game.fx.sparks(kn.global_position, 6, 4.0, null, 0xffc060)
	if bare and _rng.randf() < dt * 3.0:      # the bare core spits
		Game.fx.sparks(_core_at(), 4, 3.0, Vector3(sin(yaw), 0.2, cos(yaw)), 0xff8040)


const BANTER := [
	["s_mech_01", "s_mech_03", "s_mech_06", "s_mech_07", "s_mech_09", "s_mech_11"],
	["s_mech_17", "s_mech_04", "s_mech_06", "s_mech_09", "s_mech_03", "s_mech_07"],
	["s_mech_07", "s_mech_04", "s_mech_06", "s_mech_09", "s_mech_17"],
]
## (played as Tommy, the pools' lines about Prog are swapped for Tommy's by SamboLines.as_played)


## What Prog's hits did since last frame (its three targets are reset each frame): all of it counts. The plating x0.4, the dome x0.75, the core x1.6 while its doors are open (after
## a leap's landing, a salvo, a charge into something, a stagger; for good once they are blown off) and x0.4 shut. Sparks where it is hit; every STAGGER_EVERY of its hp it staggers.
func _damage_in() -> void:
	var body_d := BIG - t_body.hp
	var core_d := BIG - t_core.hp
	var dome_d := BIG - t_dome.hp
	for t: Target in [t_body, t_core, t_dome]:
		t.hp = BIG
		t.dead = false
	if beat != &"" or mode != &"fight":
		return
	var open := _open()
	var dmg := body_d * ARMOUR + dome_d * DOME_K + core_d * (CORE_BARE if bare else (CORE_OPEN if open else CORE_SHUT))
	if dmg <= 0.0:
		return
	var P := Game.player
	var to_p := Vector3(P.x - x, 0.0, P.z - z).normalized() if P != null else Vector3(sin(yaw), 0.0, cos(yaw))
	if core_d > 0.0 and open:
		flash = 1.0
		Game.fx.sparks(_core_at() + to_p * 0.2, 8, 5.0, to_p, 0xffb040)
		if _rng.randf() < 0.2:
			say("s_mech_05")
	if dome_d > 0.0:
		if _spark_t <= 0.0:
			Game.fx.sparks(Vector3(t_dome.x, t_dome.y + 0.3, t_dome.z) + to_p * 0.5, 5, 3.0, to_p, 0xd8f0ff)
		if _rng.randf() < 0.25:
			say("s_mech_14")
	if body_d > 0.0 and _spark_t <= 0.0:      # on the side facing him, somewhere on it
		_spark_t = 0.06
		var side := Vector3(-to_p.z, 0.0, to_p.x) * _rng.randf_range(-0.9, 0.9)
		Game.fx.sparks(Vector3(x, y + _rng.randf_range(1.0, 4.3), z) + to_p * BODY_R + side, 5, 4.0, to_p, 0xffd070)
		if _rng.randf() < 0.03:
			say("s_mech_04")
	hp = maxf(0.0, hp - dmg)
	flash = maxf(flash, 0.5)
	_stag += dmg
	_donations()
	_blow_parts(false)
	_bar()
	var f := hp / HP
	if act == 1 and f <= ACT1_TO:
		_start_beat(&"smash")
	elif act == 2 and f <= ACT2_TO:
		_start_beat(&"jetfail")
	elif act == 3 and hp <= 0.0:
		_die()
	elif _stag >= HP * STAGGER_EVERY and mv != &"stagger" and not (mv == &"hop" and _hop_up):      # rocked back, and a health cell knocked out of it, thrown his way
		_stag = 0.0
		_go(&"stagger")
		if P != null:
			_drop_cell(Vector3(x, y + 3.2, z), _cell_spot(Vector3(P.x, P.y, P.z)))


## The core's target, a metre out on the chest's front (the core sits 0.33 m in front of its middle; at 0.45 m out from that, the body's target, BODY_R round its middle, came
## in front of most of it, and a shot only met the core within a hand's width of its middle)
func _core_at() -> Vector3:
	var core := P_.get("core") as Node3D
	var f := Vector3(sin(yaw), 0.0, cos(yaw))
	return core.global_position + f * 0.7 if core != null else Vector3(x, y + 3.6, z) + f * 1.0


# ---------------------------------------------------------------------------------------------- its moves

## The moves on a slab: one attack at a time, each with its own wind-up and its mark on the floor, each followed by a moment stood venting with its core open (`recover`); between
## them it walks round him for a breath. Act 1 the gatling, the jet leap and the charge; act 2 the missiles as well, the wind-ups quicker; act 3 (no jets) the gatling, the
## missiles, the stomp and a limping charge. The fist when he is close.
## (User, 2026-11-21: "he is incredibly difficult to fight and annoying as hell". The gatling was 13 bolts a second led at him, up to 94 hp a burst; attacks ran into each other
## with no gap that was safe to shoot in; and most shots that hit its body did nothing: see _targets.)
func _moves(dt: float, P: Player) -> void:
	var to_p := Vector2(P.x - x, P.z - z)
	var dist := to_p.length()
	var want := atan2(to_p.x, to_p.y)
	match mv:
		&"walk":
			_turn_to(want, dt)
			_strafe_walk(dt, to_p, dist, SPEED * (0.7 if act == 3 else 1.0))
			if P.grounded and P.y > y + 4.0 and dist < 1.7:      # he is standing on it
				_go(&"shrug")
				return
			cd -= dt
			if cd <= 0.0:
				_pick(dist)
		&"recover":      # stood, venting steam, its doors open: the opening
			_rec -= dt
			speed = move_toward(speed, 0.0, dt * 6.0)
			crouch = move_toward(crouch, 0.0, dt * 0.6)
			_turn_to(want, dt * 0.35)
			if _rng.randf() < dt * 6.0:
				Game.fx.sparks(_core_at() + Vector3(0.0, 0.5, 0.0), 3, 2.0, Vector3.UP, 0xffe0b0)
			if _rec <= 0.0:
				crouch = 0.0
				mv = &"walk"
				mv_t = 0.0
				cd = _rng.randf_range(1.3, 2.3) * _pace()
		&"hop":
			_hop(dt, P)
		&"gatling":
			_gatling(dt, P)
		&"charge":
			_charge(dt, P)
		&"stomp":      # (act 3, its jets gone: the foot comes down instead of the whole of it)
			var tele := 0.8 * _pace()
			_turn_to(want, dt * 0.6)
			speed = 0.0
			stomp_lift = Cutscene.ease_(minf(1.0, mv_t / tele)) if mv_t < tele else maxf(0.0, 1.0 - (mv_t - tele) * 8.0)
			if mv_t < tele:
				_show_mark(Vector3(x, y, z), 3.0, 0.35 + 0.35 * absf(sin(mv_t * 14.0)))
			elif _gat_n == 0:
				_gat_n = 1
				_land_mk.visible = false
				_stomp(Vector3.INF)
			if mv_t > tele + 0.5:
				_recover(&"stomp")
		&"missiles":      # its pods open; a salvo up and over, each one's spot marked on the floor from the moment it leaves
			var tele := 0.8 * _pace()
			lids = move_toward(lids, 1.0, dt * 2.5)
			_turn_to(want, dt * 0.5)
			speed = move_toward(speed, 0.0, dt * 6.0)
			if mv_t > tele and _gat_n == 0:
				_gat_n = 1
				_salvo(P)
				if not _said.has("s_mech_08"):
					say("s_mech_08")
			if mv_t > tele + 0.6:
				lids = 0.0
				_recover(&"missiles")
		&"slam":      # the fist up, the spot it comes down on marked; down; stuck there a moment
			var tele := 0.7 * _pace()
			fist = Cutscene.ease_(minf(1.0, mv_t / tele)) if mv_t < tele else maxf(0.0, 1.0 - (mv_t - tele) * 6.0)
			lean = 0.18 * fist
			speed = move_toward(speed, 0.0, dt * 8.0)
			if mv_t < tele:
				_turn_to(want, dt * 1.4)
				_show_mark(Vector3(x, y, z) + Vector3(sin(yaw), 0.0, cos(yaw)) * 3.0, SLAM_R, 0.4 + 0.45 * absf(sin(mv_t * 16.0)))
			elif _gat_n == 0:
				_gat_n = 1
				_land_mk.visible = false
				_slam(P)
			if mv_t > tele + 0.35:
				lean = 0.0
				_recover(&"slam")
		&"stagger":      # rocked back on its heels, sparks off it, its doors knocked open
			speed = 0.0
			stagger = sin(minf(1.0, mv_t / 1.3) * PI)
			if mv_t < dt * 1.5:
				vent = VENT_T
				flash = 1.0
				Game.fx.sparks(Vector3(x, y + 3.4, z), 22, 7.0, null, 0xffc060)
				_thud_at(Vector3(x, y + 2.0, z))
				if _rng.randf() < 0.5:
					say_one_of(["s_mech_05", "s_mech_04", "s_mech_16"])
			if mv_t > 1.3:
				stagger = 0.0
				_recover(&"crash" if _rec_of == &"crash" else &"stagger")
		&"shrug":      # he is up on it: it bucks, he goes flying
			speed = 0.0
			crouch = sin(minf(1.0, mv_t / 0.45) * PI) * 0.8
			if mv_t < dt * 1.5:
				say_one_of(["s_mech_13", "s_mech_15"])
			if mv_t > 0.32 and _gat_n == 0:
				_gat_n = 1
				Game.fx.shake = maxf(Game.fx.shake, 0.4)
				if P.y > y + 3.5 and Vector2(P.x - x, P.z - z).length() < 2.2:
					var out := Vector2(P.x - x, P.z - z)
					out = out.normalized() if out.length() > 0.05 else Vector2(sin(yaw + PI), cos(yaw + PI))
					P.ix += out.x * 6.0
					P.iz += out.y * 6.0
					P.vy = 7.0
					P.grounded = false
					Game.combat.hurt_player(P, 4.0, x, z, "bolt")
			if mv_t > 0.9:
				crouch = 0.0
				_end_move(0.6)


## The pace of its wind-ups and its breaths between attacks, by act: quicker as it goes
func _pace() -> float:
	return 1.0 if act == 1 else (0.85 if act == 2 else 0.75)


## On its legs round him: closing in or backing off to its range, and across (its torso keeps on him; its legs go where it walks)
func _strafe_walk(dt: float, to_p: Vector2, dist: float, top: float) -> void:
	var near := 7.0 if act == 3 else 8.0
	var radial := 0.0
	if dist > 13.0:
		radial = 1.0
	elif dist < near:
		radial = -0.75
	_strafe_t -= dt
	if _strafe_t <= 0.0:
		_strafe_t = _rng.randf_range(1.6, 3.4)
		if _rng.randf() < 0.55:
			_strafe = -_strafe
	var dp := to_p / maxf(dist, 0.01)
	var mvd := dp * radial + Vector2(dp.y, -dp.x) * _strafe * 0.9
	if mvd.length() < 0.05:
		speed = move_toward(speed, 0.0, dt * 5.0)
		return
	mvd = mvd.normalized()
	speed = move_toward(speed, top, dt * 5.0)
	if not _walk(mvd * speed * dt):
		_strafe = -_strafe
		_strafe_t = 1.0
	_hips_to(mvd, dt)


## The gatling: planted, the barrels spinning up with its red sight coming in on him from one side, then a stream of gold tracers that follows him only so fast (GAT_SIDE):
## running across it outruns it, and anything solid between stops it. One burst takes GAT_CAP off him at most.
func _gatling(dt: float, P: Player) -> void:
	var wind := GAT_WIND * _pace()
	var fire := GAT_FIRE + (0.4 if act == 2 else (0.8 if act == 3 else 0.0))
	speed = move_toward(speed, 0.0, dt * 6.0)
	barrel_spin += dt * (6.0 + 30.0 * minf(1.0, mv_t / wind))
	var m := _muzzle()
	var to := Vector2(P.x - m.x, P.z - m.z)
	var want := atan2(to.x, to.y)
	if mv_t < dt * 1.5:      # the sight comes up off to one side of him
		_gat_ang = want + (0.45 if _rng.randf() < 0.5 else -0.45)
		_gat_burst = 0.0
		_gat_t = 0.0
		Game.sfx.play_at("whine.1", m.x, m.y, m.z)
	var w := GAT_SIDE * (1.0 if act == 1 else (1.12 if act == 2 else 1.2)) / maxf(4.0, to.length())      # (rad/s)
	if mv_t < wind:
		w *= 0.5
	_gat_ang += clampf(wrapf(want - _gat_ang, -PI, PI), -w * dt, w * dt)
	yaw = lerp_angle(yaw, _gat_ang, 1.0 - exp(-dt * 10.0))      # (its torso on the stream)
	hip_yaw = yaw + clampf(wrapf(hip_yaw - yaw, -PI, PI), -1.25, 1.25)
	var aim := _gat_dir(m, P)
	_show_laser(m, aim)
	if mv_t >= wind and mv_t < wind + fire:
		_gat_t -= dt
		while _gat_t <= 0.0:
			_gat_t += 1.0 / GAT_RATE
			_fire_round(m, aim)
		if not _said.has("s_mech_02") and mv_t > wind + 0.5:
			say("s_mech_02")
	if mv_t >= wind + fire:
		_recover(&"gatling")


## The stream's way: along its heading, down (or up) to his chest at his distance
func _gat_dir(m: Vector3, P: Player) -> Vector3:
	var hd := maxf(1.0, Vector2(P.x - m.x, P.z - m.z).length())
	return Vector3(sin(_gat_ang), (P.y + 1.0 - m.y) / hd, cos(_gat_ang)).normalized()


## A jet leap onto him: down into a crouch, the jets lit; up, and a red ring on the floor where he stood (it comes down there a second later): out of it. A shockwave runs
## out from where it lands (jump it), and it stays down a moment venting, its doors open. On floor 6 a low one under floor 8's steel.
func _hop(dt: float, P: Player) -> void:
	var ct := CROUCH_T * _pace()
	if mv_t < ct:
		crouch = Cutscene.ease_(mv_t / ct)
		jet = 0.25 * crouch
		speed = 0.0
		_turn_to(atan2(P.x - x, P.z - z), dt * 1.5)
		return
	if not _hop_up and not _landed:      # going up: where it comes down is fixed now, where he is
		_hop_to = _hop_spot(P)
		if _hop_to == Vector3.INF:
			crouch = 0.0
			jet = 0.0
			_go(&"gatling")
			return
		_hop_up = true
		_hop_from = Vector3(x, y, z)
		_hop_dur = clampf(Vector2(_hop_to.x - x, _hop_to.z - z).length() / 9.0, 1.0, 1.3)
		_roar_at(_hop_from)
		Game.fx.dust(_hop_from, 16, 3.0)
		Game.fx.shake = maxf(Game.fx.shake, 0.2)
	var u := (mv_t - ct) / _hop_dur
	if u < 1.0:
		var p := _hop_from.lerp(_hop_to, u)
		x = p.x
		z = p.z
		y = p.y + _hop_h * 4.0 * u * (1.0 - u)
		crouch = maxf(0.0, 1.0 - u * 5.0)
		tuck = sin(u * PI)
		jet = 1.0 if u < 0.35 else (0.45 if u < 0.7 else 0.85)      # (a burn up, a coast, a braking burn down)
		_hips_to(Vector2(_hop_to.x - _hop_from.x, _hop_to.z - _hop_from.z), dt * 3.0)
		_turn_to(atan2(P.x - x, P.z - z), dt * 1.5)
		_show_mark(_hop_to, LAND_R, 0.45 + 0.45 * absf(sin(mv_t * 12.0)))
		return
	if not _landed:      # down: its weight on the spot, a shockwave, its doors vent
		_landed = true
		_hop_up = false
		_land_mk.visible = false
		x = _hop_to.x
		y = _hop_to.y
		z = _hop_to.z
		tuck = 0.0
		jet = 0.0
		Game.fx.shake = maxf(Game.fx.shake, 0.7)
		Game.fx.dust(Vector3(x, y, z), 30, 5.5)
		_thud_at(Vector3(x, y, z))
		_stomp(Vector3(x, y, z))
		if Vector2(P.x - x, P.z - z).length() < LAND_R and absf(P.y - y) < 2.0:
			_ring_hit = true      # (caught under it: the shockwave does not hit him as well)
			_hit(P, LAND_DMG, 6.0)
	var k := mv_t - ct - _hop_dur
	crouch = maxf(0.0, 1.0 - k * 1.8) * 0.85
	_turn_to(atan2(P.x - x, P.z - z), dt)
	if k > 0.35:
		_recover(&"hop")


## Where a leap comes down: where he stands, or the nearest place to it a body its size can stand (Vector3.INF if none)
func _hop_spot(P: Player) -> Vector3:
	var want := Vector2(P.x, P.z)
	for r: float in [0.0, 1.0, 2.0, 3.0]:
		for k in (1 if r == 0.0 else 8):
			var a := TAU * k / 8.0
			var p := want + Vector2(sin(a), cos(a)) * r
			if _ok(p.x, p.y) and not _in_core(p) and p.distance_to(Vector2(x, z)) > 3.0:
				return Vector3(p.x, y, p.y)
	return Vector3.INF


## The charge: it digs in and turns to him, then locks its line, and the line lights up on the floor as far as whatever it will run into; then it runs it on its back jets.
## Out of its way, it runs on and brakes; into the core, a column or the rail it crashes and is stunned with its doors knocked open: the biggest opening it gives.
func _charge(dt: float, P: Player) -> void:
	var tele := 0.9 * _pace()
	var run_v := 7.5 if act == 3 else 11.0
	if mv_t < tele:
		speed = 0.0
		lean = Cutscene.ease_(mv_t / tele) * 0.28
		crouch = lean
		back_jet = 0.0 if act == 3 else Cutscene.ease_(mv_t / tele) * 0.6
		if mv_t < tele * 0.4:
			_turn_to(atan2(P.x - x, P.z - z), dt * 2.5)
			return
		if _charge_len <= 0.0:      # locked: its line, and how far along it before it meets something
			_charge_dir = Vector2(sin(yaw), cos(yaw))
			_charge_len = _clear_run(_charge_dir, CHARGE_LEN)
			if _charge_len < 4.0:      # (a column or the core just in front of it: no run worth making, the gun instead)
				lean = 0.0
				crouch = 0.0
				back_jet = 0.0
				_go(&"gatling")
				return
			if act != 3:
				_roar_at(Vector3(x, y + 3.0, z))
		hip_yaw = lerp_angle(hip_yaw, yaw, 1.0 - exp(-dt * 8.0))
		_show_lane(Vector2(x, z), _charge_dir, _charge_len + 1.3, 0.2 + 0.2 * absf(sin(mv_t * 14.0)))
		return
	_lane_mk.visible = false
	speed = run_v
	back_jet = 0.0 if act == 3 else 1.0
	crouch = move_toward(crouch, 0.0, dt * 3.0)
	_hips_to(_charge_dir, dt)
	var nxt := Vector2(x, z) + _charge_dir * speed * dt
	if not _ok(nxt.x, nxt.y) or _in_core(nxt + _charge_dir * 1.2):      # into the core, a column, the rail: stunned
		lean = 0.0
		back_jet = 0.0
		Game.fx.shake = maxf(Game.fx.shake, 0.5)
		Game.fx.sparks(Vector3(x, y + 3.0, z) + Vector3(_charge_dir.x, 0.0, _charge_dir.y) * 1.4, 22, 6.0, null, 0xffd070)
		_thud_at(Vector3(x, y, z))
		_go(&"stagger")
		_rec_of = &"crash"
		return
	_walk(_charge_dir * speed * dt)
	if not _charge_hit and mercy <= 0.0 and Vector2(P.x - x, P.z - z).length() < 2.1 and absf(P.y - y) < 2.5:      # run down: thrown out of its way
		_charge_hit = true
		mercy = 0.8
		var side := Vector2(-_charge_dir.y, _charge_dir.x)
		side *= signf(side.dot(Vector2(P.x - x, P.z - z)) + 0.001)
		if Game.combat.hurt_player(P, CHARGE_DMG, x, z, "melee"):
			P.ix += side.x * 7.0
			P.iz += side.y * 7.0
	if mv_t > tele + _charge_len / run_v + 0.15:      # its line run out with nothing in the way: it brakes
		lean = 0.0
		back_jet = 0.0
		_recover(&"charge")


## How far it can run along d (up to `most`) before it meets something
func _clear_run(d: Vector2, most: float) -> float:
	var L := 0.0
	while L < most:
		var p := Vector2(x, z) + d * (L + 0.25)
		if not _ok(p.x, p.y) or _in_core(p + d * 1.2):
			return L
		L += 0.25
	return most


func _pick(dist: float) -> void:
	var m := &"slam"
	if dist < 4.5:
		m = &"stomp" if act == 3 and _rng.randf() < 0.5 else &"slam"
	else:
		var pool: Array[StringName] = [&"gatling", &"hop", &"charge"]
		if act == 2:
			pool.append(&"missiles")
		elif act == 3:
			pool = [&"gatling", &"missiles", &"stomp", &"charge"]
		pool.erase(_last_mv)      # (never the same one twice running)
		m = pool[_rng.randi() % pool.size()]
	_go(m)


## Into a move
func _go(m: StringName) -> void:
	_tells_off()
	mv = m
	mv_t = 0.0
	_gat_n = 0
	_gat_t = 0.0
	_rec_of = &""
	stomp_lift = 0.0
	fist = 0.0
	if m == &"hop":
		_hop_up = false
		_landed = false
		_hop_h = 5.5 if act == 1 else 1.4      # (floor 6: floor 8's steel is 7.5 m over the slab)
	elif m == &"charge":
		_charge_len = 0.0
		_charge_hit = false
	if m != &"stagger" and m != &"shrug":
		_last_mv = m


## An attack is over: it stands, venting, its doors open (RECOVER's seconds for what it did), then walks again
func _recover(kind: StringName) -> void:
	_tells_off()
	mv = &"recover"
	mv_t = 0.0
	_rec_of = kind
	_rec = float(RECOVER.get(kind, 1.5)) * (1.0 if act < 3 else 0.85)
	vent = _rec + 0.3
	fist = 0.0
	stomp_lift = 0.0
	tuck = 0.0
	jet = 0.0
	back_jet = 0.0
	lean = 0.0


func _end_move(rest: float) -> void:
	_tells_off()
	mv = &"walk"
	mv_t = 0.0
	cd = rest * _pace() + _rng.randf_range(0.0, 0.6)
	stomp_lift = 0.0
	fist = 0.0
	crouch = 0.0
	tuck = 0.0
	jet = 0.0
	back_jet = 0.0


## Its tells off: the sight, the lane, the mark
func _tells_off() -> void:
	_laser.visible = false
	_lane_mk.visible = false
	_land_mk.visible = false


## The gatling's red sight, from the muzzle to whatever it meets
func _show_laser(m: Vector3, d: Vector3) -> void:
	var L := maxf(0.5, lv.world.ray_clear(m.x, m.y, m.z, d.x, d.y, d.z, 45.0, 0.01))
	var b := Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.FORWARD)
	_laser.visible = true
	_laser.global_transform = Transform3D(b * Basis.from_scale(Vector3(1.0, 1.0, L)), m + d * L * 0.5)


## A charge's line on the floor: its width, as long as it will run
func _show_lane(from: Vector2, d: Vector2, L: float, alpha: float) -> void:
	var side := Vector3(-d.y, 0.0, d.x)
	var fwd := Vector3(d.x, 0.0, d.y)
	_lane_mk.visible = true
	_lane_mk.global_transform = Transform3D(Basis(side * 2.6, Vector3.UP, fwd * L), Vector3(from.x, y + 0.05, from.y) + fwd * L * 0.5)
	(_lane_mk.material_override as StandardMaterial3D).albedo_color.a = alpha


## The red ring where something comes down (a leap, the fist, the stomp): radius r on the floor at `at`
func _show_mark(at: Vector3, r: float, alpha: float) -> void:
	_land_mk.visible = true
	_land_mk.global_transform = Transform3D(Basis.from_scale(Vector3(r, 1.0, r)), Vector3(at.x, at.y + 0.06, at.z))
	(_land_mk.material_override as StandardMaterial3D).albedo_color.a = alpha


func _turn_to(want: float, dt: float) -> void:
	yaw += clampf(wrapf(want - yaw, -PI, PI), -TURN * dt, TURN * dt)
	hip_yaw = yaw + clampf(wrapf(hip_yaw - yaw, -PI, PI), -1.25, 1.25)


## Its legs toward where it walks (backward when that is behind it: the walk runs back)
func _hips_to(d: Vector2, dt: float) -> void:
	if d.length() < 0.01:
		return
	var h := atan2(d.x, d.y)
	if absf(wrapf(h - yaw, -PI, PI)) > 1.9:
		h += PI
	hip_yaw = lerp_angle(hip_yaw, h, 1.0 - exp(-dt * 6.0))
	hip_yaw = yaw + clampf(wrapf(hip_yaw - yaw, -PI, PI), -1.25, 1.25)


func _in_core(p: Vector2) -> bool:
	return CORE_R.has_point(p)


## Can it stand here (its whole body clear of the columns, the core, the props, on the slab)? Act 1 also keeps it off the pod's open petals.
func _ok(px: float, pz: float) -> bool:
	var g: Variant = _grid.get(int(TOP) if act == 1 else int(FLOOR6))
	if g == null:
		return BOUNDS.has_point(Vector2(px, pz)) and not _in_core(Vector2(px, pz))
	var i := int(roundf((px - G_X0) / G_CELL))
	var j := int(roundf((pz - G_Z0) / G_CELL))
	if i < 0 or j < 0 or i >= G_NX or j >= G_NZ:
		return false
	if act == 1 and Vector2(px - POD_AT.x, pz - POD_AT.z).length() < 3.6:
		return false
	return (g as PackedByteArray)[j * G_NX + i] == 1


## Where it can stand on a slab, read off the World once (its own solid out of it while it looks)
func _scan(fy: float) -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(G_NX * G_NZ)
	var w := lv.world
	var mine := solid != null and not solid.off
	if mine:
		solid.set_off(true)
	for j in G_NZ:
		for i in G_NX:
			var px := G_X0 + i * G_CELL
			var pz := G_Z0 + j * G_CELL
			var ok := BOUNDS.has_point(Vector2(px, pz)) and not _in_core(Vector2(px, pz))
			if ok:
				ok = absf(w.ground_pt(px, pz, fy + 0.5) - fy) < 0.3 and not w.blocked(px, pz, fy + 0.05, 4.4, G_R, 0.5)
			g[j * G_NX + i] = 1 if ok else 0
	if mine:
		solid.set_off(false)
	return g


## The nearest place a body its size can be, to p (the ending lays his head and the little guy there; Vector3 p itself when nowhere near is free)
func clear_spot(p: Vector3) -> Vector3:
	for r in 12:
		for k in 16:
			var a := TAU * k / 16.0
			var q := Vector2(p.x + sin(a) * r * 0.5, p.z + cos(a) * r * 0.5)
			if _ok(q.x, q.y):
				return Vector3(q.x, p.y, q.y)
	return p


## A step on the slab: kept where it can stand (slides along what is in the way). False when it got (most of) nowhere.
func _walk(d: Vector2) -> bool:
	var cur := Vector2(x, z)
	var p := cur + d
	if _ok(cur.x, cur.y) and not _ok(p.x, p.y):
		var px := Vector2(p.x, z)
		var pz := Vector2(x, p.y)
		if _ok(px.x, px.y):
			p = px
		elif _ok(pz.x, pz.y):
			p = pz
		else:
			return false
	var moved := p.distance_to(cur)
	var fwd := Vector2(sin(hip_yaw), cos(hip_yaw))
	var before := step_ph
	step_ph += (1.0 if (p - cur).dot(fwd) >= 0.0 else -1.0) * moved / 1.8
	x = p.x
	z = p.y
	if floor(step_ph * 2.0) != floor(before * 2.0):      # a foot down
		_thud_at(Vector3(x, y, z))
		Game.fx.shake = maxf(Game.fx.shake, 0.06)
	return moved >= d.length() * 0.6


## It does not stand in him: a body it walks into is pushed out of the way
func _separate(P: Player) -> void:
	if P.dead or P.y > y + 4.3 or P.y < y - 1.0:
		return
	var d := Vector2(P.x - x, P.z - z)
	var L := d.length()
	if L < 1.6:
		var n := d / L if L > 0.01 else Vector2(sin(yaw), cos(yaw))
		P.x = x + n.x * 1.6
		P.z = z + n.y * 1.6


func _thud_at(p: Vector3) -> void:
	_thud.global_position = p
	_thud.pitch_scale = _rng.randf_range(0.85, 1.1)
	_thud.play()


func _roar_at(p: Vector3) -> void:
	_roar.global_position = p
	_roar.pitch_scale = _rng.randf_range(0.9, 1.15)
	_roar.play()


func _muzzle() -> Vector3:
	var m := P_.get("muzzle_R") as Node3D
	return m.global_position if m != null else Vector3(x, y + 3.0, z)


## One round from the gatling: a gold tracer down the stream (a little spread), flying GAT_V
func _fire_round(m: Vector3, aim: Vector3) -> void:
	var tn := _take(_trc_pool)
	if tn == null:
		return
	var d := (aim + Vector3(_rng.randf_range(-0.025, 0.025), _rng.randf_range(-0.02, 0.02), _rng.randf_range(-0.025, 0.025))).normalized()
	_tracers.append({"node": tn, "p": m, "v": d * GAT_V, "life": 1.8})
	tn.global_transform = _trc_xf(m, d)
	if _rng.randf() < 0.5:
		Game.fx.sparks(m, 2, 3.0, d, 0xffd070)


## The rounds in flight: on along their way; stopped by whatever solid they meet (sparks), or by him
func _tracers_tick(dt: float) -> void:
	var P := Game.player
	var i := _tracers.size() - 1
	while i >= 0:
		var t: Dictionary = _tracers[i]
		var p0: Vector3 = t.p
		var step: Vector3 = (t.v as Vector3) * dt
		var L := step.length()
		var dn := step / maxf(L, 1e-5)
		var wd := lv.world.ray_clear(p0.x, p0.y, p0.z, dn.x, dn.y, dn.z, L, 0.01)
		var p1 := p0 + dn * wd
		var gone := false
		if P != null and not P.dead and _round_hits(p0, p1, P):
			_gat_hit(P)
			gone = true
		elif wd < L - 0.001:
			Game.fx.sparks(p1, 3, 3.0, -dn, 0xffd070)
			gone = true
		t.p = p1
		t.life = float(t.life) - dt
		var tn: MeshInstance3D = t.node
		if gone or float(t.life) <= 0.0 or mode == &"off":
			tn.visible = false
			_tracers.remove_at(i)
		else:
			tn.global_transform = _trc_xf(p1, dn)
		i -= 1


## Did a round's step from a to b pass through him (his body: half a metre round his middle, from his feet to over his head)?
func _round_hits(a: Vector3, b: Vector3, P: Player) -> bool:
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var ap := Vector2(P.x - a.x, P.z - a.z)
	var s := clampf(ap.dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	var q := a.lerp(b, s)
	return Vector2(P.x - q.x, P.z - q.z).length() < 0.5 and q.y > P.y - 0.1 and q.y < P.y + 1.9


## A round hits him: GAT_DMG, while this burst has taken less than its cap
func _gat_hit(P: Player) -> void:
	var cap := GAT_CAP + (3.0 if act == 2 else (6.0 if act == 3 else 0.0))
	if _gat_burst >= cap:
		return
	_gat_burst += GAT_DMG
	Game.combat.hurt_player(P, GAT_DMG, x, z, "bolt")


## A tracer's transform: the capsule's length along d
func _trc_xf(p: Vector3, d: Vector3) -> Transform3D:
	var b := Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.FORWARD)
	return Transform3D(b * Basis(Vector3.RIGHT, -PI / 2.0), p)


## A ring of force runs out over the slab: from a landing (at), or from the stomping foot
func _stomp(at: Vector3) -> void:
	if at == Vector3.INF:
		var foot := P_.get("foot_R") as Node3D
		at = foot.global_position if foot != null else Vector3(x, y, z)
	_ring_c = at
	_ring_c.y = y + 0.05
	_ring_r = 0.5
	_ring_hit = false
	Game.fx.shake = maxf(Game.fx.shake, 0.6)
	Game.fx.dust(_ring_c, 26, 5.0)
	_thud_at(_ring_c)


func _ring_tick(dt: float) -> void:
	if _ring_r < 0.0:
		_ring.visible = false
		return
	_ring_r += RING_V * dt
	_ring.visible = true
	_ring.global_transform = Transform3D(Basis().scaled(Vector3(_ring_r, 0.6, _ring_r)), _ring_c)
	(_ring.material_override as StandardMaterial3D).albedo_color.a = 0.9 * (1.0 - _ring_r / RING_MAX)
	var P := Game.player
	if not _ring_hit and P != null and not P.dead and P.grounded and absf(P.y - _ring_c.y) < 0.8:
		var d := Vector2(P.x - _ring_c.x, P.z - _ring_c.z).length()
		if absf(d - _ring_r) < 0.7:
			_ring_hit = true
			_hit(P, RING_DMG, 6.0)
			if _rng.randf() < 0.5:
				say("s_mech_01")
	if _ring_r >= RING_MAX:
		_ring_r = -1.0


## Missiles: up out of the shoulder pods (the one it still has), then down on the marked spots round him: one where he stands, the rest a few metres off (moving clears them)
func _salvo(P: Player) -> void:
	var n := 5 if act == 2 else 7
	for i in n:
		var a := TAU * i / n + _rng.randf() * 0.5
		var r := 0.0 if i == 0 else _rng.randf_range(3.2, 7.0)
		var at := Vector3(P.x + sin(a) * r, y + 0.05, P.z + cos(a) * r)
		at.x = clampf(at.x, BOUNDS.position.x + 1.0, BOUNDS.end.x - 1.0)
		at.z = clampf(at.z, BOUNDS.position.y + 1.0, BOUNDS.end.y - 1.0)
		var pn := "pod_L" if i % 2 == 0 else "pod_R"
		if _gone.has(pn):
			pn = "pod_R" if pn == "pod_L" else "pod_L"
		var pod_n := P_.get(pn) as Node3D
		var from := pod_n.global_position + Vector3(0.0, 0.5, 0.0) if pod_n != null and not _gone.has(pn) else Vector3(x, y + 4.5, z)
		_missiles.append({"from": from, "at": at, "t": -i * 0.15, "dur": 1.8 + _rng.randf() * 0.6, "node": null, "mark": null})


func _missiles_tick(dt: float) -> void:
	var i := _missiles.size() - 1
	while i >= 0:
		var m: Dictionary = _missiles[i]
		m.t = float(m.t) + dt
		var tt: float = m.t
		if tt >= 0.0 and m.node == null:
			m.node = _take(_miss_pool)
			m.mark = _take(_mark_pool)
		var node: MeshInstance3D = m.node
		var mark: MeshInstance3D = m.mark
		if node != null:
			var u := clampf(tt / float(m.dur), 0.0, 1.0)
			var from: Vector3 = m.from
			var at: Vector3 = m.at
			var top := from + Vector3(0.0, 14.0 if act == 1 else 2.2, 0.0)      # (on floor 6 a low lob: floor 8's steel is over it)
			var p := from.lerp(top, minf(1.0, u * 2.0)) if u < 0.5 else top.lerp(at, (u - 0.5) * 2.0)
			var ahead := from.lerp(top, minf(1.0, (u + 0.02) * 2.0)) if u + 0.02 < 0.5 else top.lerp(at, (u + 0.02 - 0.5) * 2.0)
			node.visible = true
			node.global_transform = PalaceKit.span(p, p + (ahead - p).normalized() * 0.7, 1.0, 1.0)
			if _rng.randf() < 0.5:
				Game.fx.sparks(p, 1, 1.5, null, 0xff9040)
			mark.visible = true      # (from the moment it leaves, the size of what it hits: it was shown from a third of the way, at 60 % of its blast)
			mark.global_transform = Transform3D(Basis().scaled(Vector3.ONE * MISSILE_R / 2.6 * (1.0 + 0.05 * sin(tt * 18.0))), at + Vector3(0.0, 0.06, 0.0))
			if u >= 1.0:
				Game.fx.explosion(at, 2.4)
				Game.fx.shake = maxf(Game.fx.shake, 0.35)
				var P := Game.player
				if P != null and not P.dead and Vector2(P.x - at.x, P.z - at.z).length() < MISSILE_R and absf(P.y - at.y) < 2.5:
					_hit(P, MISSILE_DMG, 4.0)
				node.visible = false
				mark.visible = false
				_missiles.remove_at(i)
		i -= 1


func _take(pool: Array[MeshInstance3D]) -> MeshInstance3D:
	for n in pool:
		if not n.visible:
			n.visible = true
			return n
	return null


## Everything it has in the air off, and its tells (a beat, a checkpoint, the end)
func _clear_missiles() -> void:
	for m: Dictionary in _missiles:
		if m.node != null:
			(m.node as MeshInstance3D).visible = false
		if m.mark != null:
			(m.mark as MeshInstance3D).visible = false
	_missiles.clear()
	for t: Dictionary in _tracers:
		(t.node as MeshInstance3D).visible = false
	_tracers.clear()
	_ring_r = -1.0
	_tells_off()


## The health cells gone (the fight starts again)
func _clear_cells() -> void:
	for c: Dictionary in _cells:
		(c.node as MeshInstance3D).visible = false
	_cells.clear()


## A health cell knocked out of it: thrown from `from` to the floor at `land`, where it waits CELL_LIFE seconds; he walks into it for CELL_HP (when he is hurt)
func _drop_cell(from: Vector3, land: Vector3) -> void:
	var cn := _take(_cell_pool)
	if cn == null:
		return
	_cells.append({"node": cn, "a": from, "b": land, "t": 0.0})
	cn.global_position = from


## Where a cell thrown out of it toward him lands: 3-4.5 m out on his side, somewhere it can lie (its own spot when nowhere is)
func _cell_spot(toward: Vector3) -> Vector3:
	var d := Vector2(toward.x - x, toward.z - z)
	d = d.normalized() if d.length() > 0.1 else Vector2(sin(yaw), cos(yaw))
	for k in 8:
		var q := Vector2(x, z) + d.rotated(_rng.randf_range(-0.8, 0.8)) * _rng.randf_range(3.0, 4.5)
		if absf(lv.world.ground_pt(q.x, q.y, y + 0.5) - y) < 0.3 and not _in_core(q):
			return Vector3(q.x, y, q.y)
	return Vector3(x, y, z) + Vector3(d.x, 0.0, d.y) * 1.8


## Two cells by him as an act begins (after the smash and the jetfail, and at their checkpoints)
func _act_cells() -> void:
	var P := Game.player
	if P == null:
		return
	var put: Array[Vector2] = []
	for k in 16:
		if put.size() >= 2:
			break
		var a := TAU * k / 16.0 + 0.3
		var q := Vector2(P.x, P.z) + Vector2(sin(a), cos(a)) * 3.2
		if absf(lv.world.ground_pt(q.x, q.y, y + 0.5) - y) < 0.3 and not _in_core(q) and q.distance_to(Vector2(x, z)) > 4.0 and (put.is_empty() or q.distance_to(put[0]) > 3.0):
			_drop_cell(Vector3(q.x, y + 3.0, q.y), Vector3(q.x, y, q.y))
			put.append(q)


func _cells_tick(dt: float) -> void:
	var P := Game.player
	var i := _cells.size() - 1
	while i >= 0:
		var c: Dictionary = _cells[i]
		c.t = float(c.t) + dt
		var t: float = c.t
		var cn: MeshInstance3D = c.node
		var a: Vector3 = c.a
		var b: Vector3 = c.b
		var p := b + Vector3(0.0, 0.45 + sin(t * 3.0) * 0.08, 0.0)
		if t < 0.8:      # (in the air, on its way out)
			var u := t / 0.8
			p = a.lerp(b + Vector3(0.0, 0.45, 0.0), u) + Vector3(0.0, 2.2 * 4.0 * u * (1.0 - u), 0.0)
		cn.global_transform = Transform3D(Basis(Vector3.UP, t * 2.2), p)
		cn.visible = t < CELL_LIFE - 2.0 or fmod(t, 0.25) < 0.16      # (it blinks before it goes)
		var got := t > 0.5 and P != null and not P.dead and P.hp < P.max_hp and Vector2(P.x - p.x, P.z - p.z).length() < 1.3 and absf(P.y + 0.6 - p.y) < 1.6
		if got:
			P.hp = minf(P.max_hp, P.hp + CELL_HP)
			Game.sfx.play("pickup")
			Game.fx.sparks(p, 14, 3.0, Vector3.UP, 0x60ff90)
		if got or t > CELL_LIFE:
			cn.visible = false
			_cells.remove_at(i)
		i -= 1


## The gold fist comes down in front of it
func _slam(P: Player) -> void:
	var f := Vector3(sin(yaw), 0.0, cos(yaw))
	var at := Vector3(x, y, z) + f * 3.0
	Game.fx.shake = maxf(Game.fx.shake, 0.5)
	Game.fx.dust(at, 20, 3.5)
	Game.fx.sparks(at + Vector3(0.0, 0.3, 0.0), 18, 6.0, Vector3.UP, 0xffd070)
	_thud_at(at)
	if Vector2(P.x - at.x, P.z - at.z).length() < SLAM_R and absf(P.y - y) < 2.0:
		_hit(P, SLAM_DMG, 5.0)


## A blow lands on him: the damage and a shove away from it (a little hop with it; it was 5 m/s up, enough to throw him over the slab's rail). A moment's mercy after.
func _hit(P: Player, dmg: float, push: float) -> void:
	if mercy > 0.0:
		return
	mercy = 0.8
	if Game.combat.hurt_player(P, dmg, x, z, "bolt") and push > 0.0:
		var d := Vector2(P.x - x, P.z - z)
		if d.length() < 0.01:
			d = Vector2(sin(yaw), cos(yaw))
		d = d.normalized()
		P.ix += d.x * push
		P.iz += d.y * push
		P.vy = maxf(P.vy, 3.0)
		P.grounded = false


## Where its targets are this frame: the body, all of it from its feet to its shoulders; the core on the chest's front; the dome over his head. (User, 2026-11-21. The body's
## target was r 1.15 from its hips up, inside its own solid, r 1.3: a shot stops at the World's first surface and counts a target only up to 0.12 m past it, so nearly every
## shot at its body hit the solid and did nothing. Only the core and the dome ever took damage. The solid is now SOLID_R, inside BODY_R.)
func _targets() -> void:
	var f := Vector3(sin(yaw), 0.0, cos(yaw))
	var cp := _core_at()
	t_body.x = x
	t_body.z = z
	t_body.y = y + 0.2
	t_core.x = cp.x
	t_core.z = cp.z
	t_core.y = cp.y - 0.45
	var d := P_.get("dome") as Node3D
	var dp := d.global_position if d != null else Vector3(x, y + 4.8, z)
	t_dome.x = x + f.x * 0.2
	t_dome.z = z + f.z * 0.2
	t_dome.y = dp.y - 0.2
	for t: Target in [t_body, t_core, t_dome]:      # (Combat.update puts a plain target at its patrol base, bx / bz, plus its knockback, kx / kz, every frame: so its base
		t.bx = t.x                                  #  moves with it and nothing knocks it about. Without this its targets stayed where it stepped out of the pod all fight:
		t.bz = t.z                                  #  shots counted only while it stood there, the "invulnerable" of both earlier passes)
		t.kx = 0.0
		t.kz = 0.0


## Donations come in as it breaks: the chat pays the cameraman (Sambo's five grand, from his viewers instead). `quiet`: a checkpoint, the ones already paid counted, not paid again.
func _donations(quiet: bool = false) -> void:
	var f := hp / HP
	var steps := [[0.8, 500, "skullet_enjoyer", "for the cameraman"], [0.55, 1000, "bald_is_beautiful", StreamChat.by_cam("BALD GOD. buy unc a gym membership", "BEAN GOD. buy lil bro a neck")], [0.3, 1500, "dave_wants_refund", "here's sambo's refund. its yours now"], [0.1, 2000, "DaddyPastafar", "RASTA PASTA SAYS FINISH HIM MON"]]
	while _donated < steps.size() and f <= float(steps[_donated][0]):
		var s: Array = steps[_donated]
		if not quiet:
			lv.chat.donate(String(s[2]), int(s[1]), String(s[3]))
			Game.add_money(float(s[1]))
		_donated += 1


# ---------------------------------------------------------------------------------------------- parts flying off

## As it breaks, its smaller parts are shot off it: a pod lid, the other, the right missile pod (the jetfail blows off the blower and the chest doors). `instant`: a checkpoint
## (gone already: not drawn)
func _blow_parts(instant: bool) -> void:
	var f := hp / HP
	for q: Array in [[0.86, "pod_lid_L"], [0.76, "pod_lid_R"], [0.5, "pod_R"]]:
		if f <= float(q[0]) and not _gone.has(String(q[1])):
			var n := P_.get(String(q[1])) as Node3D
			var out := (n.global_position - Vector3(x, n.global_position.y, z)).normalized() if n != null else Vector3.UP
			_detach(String(q[1]), out * 4.0 + Vector3(0.0, 6.0, 0.0), instant)


## A part off its parent into the world, flying (v), tumbling, down on the floor it is over
func _detach(nm: String, v: Vector3, instant: bool = false) -> void:
	var n := P_.get(nm) as Node3D
	if n == null or _gone.has(nm):
		return
	_gone[nm] = n.get_parent()
	n.reparent(self, true)
	if instant:
		n.visible = false
		return
	var p := n.global_position
	Game.fx.sparks(p, 18, 7.0, null, 0xffc060)
	Game.fx.explosion(p, 0.9)
	_thud_at(p)
	_debris.append({"node": n, "v": v, "w": Vector3(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-4.0, 4.0), _rng.randf_range(-6.0, 6.0)), "floor": y, "t": 0.0})


## Everything back on it (the fight starts again)
func _mend() -> void:
	for nm: String in _gone:
		var n := P_.get(nm) as Node3D
		var home := _gone[nm] as Node3D
		if n != null and home != null:
			n.reparent(home, false)
			n.transform = R_[nm]
			n.visible = true
	_gone.clear()
	_debris.clear()
	for c in _chunks:
		c.visible = false
	bare = false
	bad_leg = 0.0


## Flying parts and chunks: thrown, tumbling, bouncing on the floor below them, then lying there
func _debris_tick(dt: float) -> void:
	for d: Dictionary in _debris:
		var t: float = d.t
		if t > 7.0:
			continue
		d.t = t + dt
		var n: Node3D = d.node
		var v: Vector3 = d.v
		v.y -= 22.0 * dt
		var p := n.global_position + v * dt
		var fl: float = d.floor
		if not (p.x > 147.8 and p.x < 178.2 and p.z > 183.8 and p.z < 218.2):      # (off the slab's edge: down to the lot)
			fl = PalaceSite.Y0
		if p.y < fl + 0.15 and v.y < 0.0:
			p.y = fl + 0.15
			v = Vector3(v.x * 0.5, -v.y * 0.3, v.z * 0.5)
			d.w = (d.w as Vector3) * 0.5
			if v.length() < 0.6:
				v = Vector3.ZERO
				d.t = 99.0
		d.v = v
		var w: Vector3 = d.w
		var b := n.global_transform.basis
		if w.length() > 0.01:
			b = Basis(w.normalized(), w.length() * dt) * b
		n.global_transform = Transform3D(b.orthonormalized(), p)


# ---------------------------------------------------------------------------------------------- the beats between the acts

## The beats' camera: a level cine (PalaceLevel.cine) that the player does not play (core/view.gd reads `play`)
class BeatCine:
	extends Cutscene
	var play := false


## The smash (down through the top slab to floor 6) or the jetfail (its leap for the city blown up, thrown back in): the level's cine for a moment, the mech and Prog moved by hand
func _start_beat(kind: StringName) -> void:
	beat = kind
	beat_t = 0.0
	mv = &"walk"
	mv_t = 0.0
	_still()
	_clear_missiles()
	_beat_from = Vector3(x, y, z)
	_beat_yaw = yaw
	var P := Game.player
	_p_from = Vector3(P.x, P.y, P.z) if P != null else Vector3.ZERO
	cine.on = true
	cine.enter_cine(false)
	_say_t = 0.0
	if lv.sambo.talking():
		lv.sambo._voice.player.stop()
	if kind == &"smash":
		say("s_mech_12")
		lv.chat.push("rodeo_unc", "HE'S GOING THROUGH THE FLOOR")
		_hop_dur = clampf(Vector2(HOLE.x - x, HOLE.z - z).length() / 14.0, 0.8, 1.6)
		_hop_h = 7.0
		for k in 9:      # (a higher arc when its way is over the core and the formwork rig on it, 6 m over the slab)
			if _in_core(Vector2(x, z).lerp(Vector2(HOLE.x, HOLE.z), (k + 1) / 10.0)):
				_hop_h = 10.0
		_p_to = Vector3(153.2, FLOOR6, 210.2)      # (where Prog comes down: in the hole's footprint, beside it)
	else:
		say("s_mech_17")
		lv.chat.push("rodeo_unc", "HE'S GOING FOR THE CITY")
		var best := 207.8      # the bay's middle line it runs out on: the nearest of the four clear of the core that it can stand on at the edge
		var bd := 1.0e9
		for lz: float in [187.4, 194.2, 207.8, 214.6]:
			if absf(lz - z) < bd and _ok(150.4, lz):
				bd = absf(lz - z)
				best = lz
		_lane = best
		_p_to = _p_from
		if Vector2(_p_from.x - 152.0, _p_from.z - _lane).length() < 4.5:      # (out of where it lands)
			_p_to = Vector3(156.5, FLOOR6, _lane + (4.5 if _lane < 210.0 else -4.5))
	lv.chat.add_viewers(15000.0)


func _end_beat() -> void:
	if beat != &"" and cine.on:
		cine.leave_cine()
	beat = &""
	cine.on = false


func _crossed(at: float, dt: float) -> bool:
	return beat_t >= at and beat_t - dt < at


func _beat(dt: float, P: Player) -> void:
	beat_t += dt
	if beat == &"smash":
		_smash(dt, P)
	else:
		_jetfail(dt, P)


## Through the slab: down into a crouch facing the bay, a jet leap onto it, the panel gives, it drops through floors 9 and 8 (sparks off their steel) onto floor 6; Prog after it
func _smash(dt: float, P: Player) -> void:
	var u := beat_t
	var t_up := 0.5
	var t_hit := t_up + _hop_dur
	var t_down := t_hit + 0.95
	if u < t_up:      # crouched, turning to the bay, the jets lighting
		crouch = Cutscene.ease_(u / t_up)
		jet = crouch * 0.5
		yaw = lerp_angle(_beat_yaw, atan2(HOLE.x - _beat_from.x, HOLE.z - _beat_from.z), Cutscene.ease_(u / t_up))
		hip_yaw = yaw
		if _crossed(t_up - 0.05, dt):
			_roar_at(_beat_from)
			Game.fx.dust(_beat_from, 18, 3.0)
	elif u < t_hit:      # the leap
		var k := (u - t_up) / _hop_dur
		var p := _beat_from.lerp(HOLE, k)
		x = p.x
		z = p.z
		y = p.y + _hop_h * 4.0 * k * (1.0 - k)
		crouch = maxf(0.0, 1.0 - k * 5.0)
		tuck = sin(k * PI) * 0.8
		jet = 1.0 if k < 0.4 else 0.6
		yaw = lerp_angle(yaw, -PI / 2.0 + 0.3, dt * 2.0)      # (turning in the air to come down facing back into the slab)
		hip_yaw = yaw
	elif u < t_down:      # the panel gives; down through the open steel
		if _crossed(t_hit, dt):
			x = HOLE.x
			z = HOLE.z
			lv.site.set_panel(false)
			_slab_burst()
			Game.fx.shake = maxf(Game.fx.shake, 1.0)
			_thud_at(HOLE)
		var k2 := (u - t_hit) / (t_down - t_hit)
		var before := y
		y = lerpf(TOP, FLOOR6, k2 * k2)
		tuck = 0.3
		crouch = 0.0
		jet = 0.0
		for fy: float in [26.0, 22.0]:      # floors 9 and 8's steel round the bay: sparks as it goes past
			if before + 4.0 > fy and y + 4.0 <= fy:
				for sd: float in [-1.0, 1.0]:
					Game.fx.sparks(Vector3(HOLE.x + sd * 2.6, fy, HOLE.z), 14, 6.0, null, 0xffd070)
					Game.fx.sparks(Vector3(HOLE.x, fy, HOLE.z + sd * 3.0), 10, 6.0, null, 0xffd070)
				_thud_at(Vector3(HOLE.x, fy, HOLE.z))
	else:
		if _crossed(t_down, dt):      # down on floor 6: everything shakes
			y = FLOOR6
			tuck = 0.0
			Game.fx.shake = maxf(Game.fx.shake, 1.2)
			Game.fx.dust(Vector3(x, y, z), 44, 7.0)
			Game.fx.sparks(Vector3(x, y + 0.3, z), 30, 8.0, Vector3.UP, 0xffd070)
			_thud_at(Vector3(x, y, z))
			for c in _chunks:      # (the slab's pieces it brought down settle round it)
				if c.visible:
					c.global_position = Vector3(x + _rng.randf_range(-3.2, 3.2), FLOOR6 + 0.12, z + _rng.randf_range(-3.0, 3.0))
		crouch = maxf(0.0, 1.0 - (u - t_down) * 1.4) * 0.95
		var to_p := Vector2(_p_to.x - x, _p_to.z - z)
		yaw = lerp_angle(yaw, atan2(to_p.x, to_p.y), 1.0 - exp(-dt * 3.0))
		hip_yaw = yaw
	_chunks_fall(dt, u - t_hit)
	# Prog: to the hole's rim while the camera is on the mech, in after it, down beside it
	var rim := Vector3(151.6, TOP, 203.6)
	var t_jump := t_down + 0.35
	var t_land := t_jump + 1.0
	var pp := _p_from
	if u < t_jump:
		pp = _p_from.lerp(rim, Cutscene.ease_(Cutscene.seg(u, t_hit + 0.1, t_jump)))
	elif u < t_land:
		var k3 := Cutscene.seg(u, t_jump, t_land)
		pp = rim.lerp(_p_to, k3)
		pp.y = lerpf(TOP, FLOOR6, k3 * k3) + sin(minf(1.0, k3 * 3.0) * PI) * 0.8 * (1.0 - k3)
	else:
		pp = _p_to
		if _crossed(t_land, dt):
			Game.fx.dust(_p_to, 14, 2.4)
			Game.fx.shake = maxf(Game.fx.shake, 0.3)
	P.x = pp.x
	P.y = pp.y
	P.z = pp.z
	P.vy = 0.0
	P.grounded = u >= t_land
	P.yaw = atan2(x - P.x, z - P.z) if u >= t_jump else atan2(rim.x - _p_from.x, rim.z - _p_from.z)
	# the camera: off the slab's edge as it comes at it; on floor 6, low, looking up the hole as it comes down; then Prog dropping in behind it
	if u < t_up + 0.3:      # beside it as it crouches and goes up (the side away from the core)
		var to_h := Vector2(HOLE.x - _beat_from.x, HOLE.z - _beat_from.z)
		to_h = to_h.normalized() if to_h.length() > 0.1 else Vector2(-1.0, 0.0)
		var sd := Vector2(-to_h.y, to_h.x)
		if _in_core(Vector2(_beat_from.x, _beat_from.z) + sd * 4.0):
			sd = -sd
		var cam1 := _beat_from + Vector3(sd.x, 0.0, sd.y) * 6.2 + Vector3(to_h.x, 0.0, to_h.y) * 2.4 + Vector3(0.0, 1.1, 0.0)
		cine.shot(cam1, Vector3(x, y + 2.8, z), 56.0)
	elif u < t_hit + 0.08:
		var away := Vector2(HOLE.x - _beat_from.x, HOLE.z - _beat_from.z)
		away = away.normalized() if away.length() > 0.1 else Vector2(-1.0, 0.0)
		var cam := HOLE + Vector3(away.x, 0.0, away.y) * 6.8 + Vector3(-away.y, 0.0, away.x) * 2.2 + Vector3(0.0, 1.5, 0.0)
		if _in_core(Vector2(cam.x, cam.z)) or cam.x > 156.0:      # (it started west of the bay: the camera goes out past the west edge instead)
			cam = HOLE + Vector3(-6.8, 1.5, 2.2)
		cine.shot(cam, Vector3(x, y + 3.2, z).lerp(HOLE + Vector3(0.0, 2.5, 0.0), 0.35), 58.0)
	elif u < t_down + 0.7:
		cine.shot(Vector3(154.6, FLOOR6 + 0.9, 205.4) + _cam_shake(), Vector3(x, maxf(y + 2.4, FLOOR6 + 2.4), z), 64.0)
	else:      # (from the south-east, clear of the columns at the bay's corners)
		cine.shot(Vector3(156.0, FLOOR6 + 1.4, 204.6) + _cam_shake(), Vector3(P.x, P.y + 1.2, P.z).lerp(Vector3(x, y + 2.8, z), 0.45), 56.0)
	if u >= t_land + 0.9:
		act = 2
		y = FLOOR6
		crouch = 0.0
		cd = 1.2
		_face_cam(P, atan2(x - P.x, z - P.z))
		_end_beat()
		lv.chat.set_mood(&"boss", 4.0)
		say("s_mech_17")
		_act_cells()
		_bar()


func _cam_shake() -> Vector3:
	return Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * Game.fx.shake * 0.12


## The panel goes: its pieces thrown up and out round where it came down, dust
func _slab_burst() -> void:
	for c in _chunks:
		c.visible = true
		c.global_transform = Transform3D(Basis.from_euler(Vector3(_rng.randf() * TAU, _rng.randf() * TAU, _rng.randf() * TAU)), HOLE + Vector3(_rng.randf_range(-2.6, 2.6), -0.1, _rng.randf_range(-3.0, 3.0)))
		c.set_meta(&"v", Vector3(_rng.randf_range(-3.0, 3.0), _rng.randf_range(-2.0, 4.0), _rng.randf_range(-3.0, 3.0)))
		c.set_meta(&"w", Vector3(_rng.randf_range(-5.0, 5.0), _rng.randf_range(-5.0, 5.0), _rng.randf_range(-5.0, 5.0)))
	Game.fx.dust(HOLE, 40, 6.0)
	Game.fx.dust(HOLE + Vector3(0.0, -2.0, 0.0), 20, 4.0)
	Game.fx.sparks(HOLE, 26, 8.0, Vector3.UP, 0xffd070)


## The slab's pieces falling with it (k: seconds since the panel gave)
func _chunks_fall(dt: float, k: float) -> void:
	if k < 0.0:
		return
	for c in _chunks:
		if not c.visible or c.global_position.y <= FLOOR6 + 0.13:
			continue
		var v: Vector3 = c.get_meta(&"v", Vector3.ZERO)
		var w: Vector3 = c.get_meta(&"w", Vector3.ZERO)
		v.y -= 26.0 * dt
		c.set_meta(&"v", v)
		var p := c.global_position + v * dt
		if p.y <= FLOOR6 + 0.13:
			p.y = FLOOR6 + 0.13
		c.global_transform = Transform3D((Basis(w.normalized(), w.length() * dt) * c.global_transform.basis).orthonormalized(), p)


## For the city: it runs out along a bay's middle line to the west edge on its back jets, crouches and leaps; out over the drop the blower blows up on its back, the doors come off,
## and it is thrown back in, down on its knee on the slab, the core bare. Cut to the edge (the run is off camera), so the columns between need no path round them.
func _jetfail(dt: float, P: Player) -> void:
	var u := beat_t
	var edge := Vector3(150.4, FLOOR6, _lane)
	var run_from := Vector3(155.6, FLOOR6, _lane)
	var out := Vector3(141.0, FLOOR6 + 4.2, _lane)      # (9 m out and up over the drop: it was 4 m out, 2.6 up)
	var back_at := Vector3(152.4, FLOOR6, _lane)
	if u < 1.1:      # it turns to the city, crouches, its jets light
		yaw = lerp_angle(_beat_yaw, -PI / 2.0, Cutscene.ease_(Cutscene.seg(u, 0.0, 0.7)))
		hip_yaw = yaw
		crouch = Cutscene.ease_(Cutscene.seg(u, 0.3, 1.0)) * 0.6
		back_jet = Cutscene.seg(u, 0.4, 1.0)
		if _crossed(0.6, dt):
			_roar_at(Vector3(x, y + 3.0, z))
	elif u < 2.0:      # (cut) the last of the run to the edge, then the leap
		if _crossed(1.1, dt):
			x = run_from.x
			z = run_from.z
			y = FLOOR6
			_roar_at(run_from)
		var k := Cutscene.seg(u, 1.1, 1.7)
		var p := run_from.lerp(edge, k)
		var before := step_ph
		step_ph += (p - Vector3(x, y, z)).length() / 1.8
		if floor(step_ph * 2.0) != floor(before * 2.0):
			_thud_at(p)
		x = p.x
		z = p.z
		speed = 8.0 if k < 1.0 else 0.0
		back_jet = 1.0
		crouch = Cutscene.seg(u, 1.6, 1.85) * 0.8
		yaw = -PI / 2.0
		hip_yaw = yaw
	elif u < 2.65:      # off the edge, well out over the drop, its jets roaring
		speed = 0.0
		var k := Cutscene.seg(u, 2.0, 2.65)
		var p := edge.lerp(out, Cutscene.ease_out(k))
		x = p.x
		y = p.y
		z = p.z
		crouch = 0.0
		tuck = k * 0.7
		jet = 1.0
		back_jet = 1.0
	elif u < BLOW_AT:      # out there the jets cough (shot to bits in the fight): they cut out and catch, it sags and bobs, pops of fire off the blower
		# (user, 2026-11-22: it used to go 4 m out and blow up at once, then slide back in a moment beside a column: it read as hitting a wall and bouncing off it)
		var k := Cutscene.seg(u, 2.65, BLOW_AT)
		var cough := 1.0 if fmod(u * 7.0, 1.0) < 0.55 - k * 0.3 else 0.15
		jet = cough
		back_jet = cough
		x = out.x
		z = out.z
		y = out.y - k * k * 1.2 + sin(u * 19.0) * 0.12
		tuck = 0.7 - k * 0.3
		tilt = sin(u * 13.0) * 0.06
		if _rng.randf() < dt * 9.0:
			var bl := P_.get("exhaust") as Node3D
			var at := bl.global_position if bl != null else Vector3(x, y + 3.5, z)
			Game.fx.explosion(at + Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.3, 0.5), _rng.randf_range(-0.5, 0.5)), 0.9)
			Game.fx.sparks(at, 10, 6.0, null, 0xffc060)
		if _crossed(2.75, dt):
			_roar_at(Vector3(x, y + 3.0, z))
	elif u < BLOW_AT + 0.75:      # the blower blows: fire on its back, the doors off, the blast throws it back in over the edge, tipping back
		if _crossed(BLOW_AT, dt):
			var blower := P_.get("exhaust") as Node3D
			var bp := blower.global_position if blower != null else Vector3(x, y + 3.5, z)
			Game.fx.explosion(bp, 4.0)
			Game.fx.explosion(bp + Vector3(0.6, 0.6, 0.0), 2.6)
			Game.fx.explosion(Vector3(x, y + 0.6, z), 2.2)      # (and its foot jets with it)
			Game.fx.sparks(bp, 40, 10.0, null, 0xffc060)
			Game.fx.shake = maxf(Game.fx.shake, 1.2)
			_flash_t = 0.35
			_detach("exhaust", Vector3(7.0, 9.0, _rng.randf_range(-2.0, 2.0)))      # (all of it thrown back in with it, onto the slab)
			_detach("chest_door_L", Vector3(6.5, 7.0, 3.0))
			_detach("chest_door_R", Vector3(6.5, 7.0, -3.0))
			bare = true
			for dd: Dictionary in _debris:      # (they come down on floor 6, not on the air over the drop)
				dd.floor = FLOOR6
			_set_power(0.5)
			say("s_mech_16")
		if _rng.randf() < dt * 14.0:      # (burning as it goes)
			Game.fx.explosion(Vector3(x + _rng.randf_range(0.2, 1.0), y + _rng.randf_range(2.5, 4.0), z + _rng.randf_range(-0.8, 0.8)), 1.2)
		var k := Cutscene.seg(u, BLOW_AT, BLOW_AT + 0.75)
		var p := out.lerp(back_at, Cutscene.ease_out(k))      # (thrown: fastest as the blast goes off)
		x = p.x
		z = p.z
		var y0 := out.y - 1.2
		y = y0 + (FLOOR6 - y0) * k * k + sin(k * PI) * 2.0
		jet = 0.0
		back_jet = 0.0
		tuck = 0.5
		tilt = sin(k * PI * 0.5) * 0.45
	else:      # down hard, on its knee, sparking; up again
		if _crossed(BLOW_AT + 0.75, dt):
			y = FLOOR6
			x = back_at.x
			z = back_at.z
			Game.fx.shake = maxf(Game.fx.shake, 1.0)
			Game.fx.dust(back_at, 36, 6.0)
			Game.fx.sparks(back_at + Vector3(0.0, 0.4, 0.0), 30, 8.0, Vector3.UP, 0xffd070)
			_thud_at(back_at)
		bad_leg = 1.0 - kneel      # (it gets up on the busted knee: the limp takes over as the kneel lets go)
		tuck = 0.0
		var u2 := u - (BLOW_AT + 0.75 - 2.9)      # (the old times from here: the landing was at 2.9)
		tilt = maxf(0.0, 0.45 - (u2 - 2.9) * 2.5)
		kneel = 1.0 - Cutscene.ease_(Cutscene.seg(u2, 3.7, 4.5))
		_set_power(0.5 + 0.5 * Cutscene.seg(u2, 3.4, 4.2) * (0.6 + 0.4 * sin(u * 40.0)))
		if _rng.randf() < dt * 10.0:
			Game.fx.sparks(Vector3(x, y + _rng.randf_range(1.5, 4.0), z) + Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)), 8, 5.0, null, 0xffc060)
		var to_p := Vector2(P.x - x, P.z - z)
		yaw = lerp_angle(yaw, atan2(to_p.x, to_p.y), 1.0 - exp(-dt * 2.0))
		hip_yaw = lerp_angle(hip_yaw, yaw, 1.0 - exp(-dt * 2.0))
	# Prog: where he was (out of where it comes down)
	P.x = _p_to.x
	P.y = _p_to.y
	P.z = _p_to.z
	P.vy = 0.0
	P.yaw = atan2(x - P.x, z - P.z)
	# the camera: from Prog's side as it turns for the city; outside the building, looking in at the edge as it leaps out at the camera and blows up; low on the slab as it comes down
	var sd := 1.0 if _lane < 210.0 else -1.0
	if u < 1.1:
		var to_p2 := Vector2(_p_to.x - _beat_from.x, _p_to.z - _beat_from.z)
		to_p2 = to_p2.normalized() if to_p2.length() > 0.1 else Vector2(1.0, 0.0)
		var cam := _beat_from + Vector3(to_p2.x, 0.0, to_p2.y) * 6.0 + Vector3(-to_p2.y, 0.0, to_p2.x) * 1.8 + Vector3(0.0, 1.6, 0.0)
		if CORE_R.grow(0.6).has_point(Vector2(cam.x, cam.z)):      # (the core between them: from its west side instead)
			cam = _beat_from + Vector3(-5.5, 1.6, 2.4)
		cine.shot(cam, _beat_from + Vector3(0.0, 3.2, 0.0), 54.0)
	elif u < BLOW_AT + 0.2:      # (out past where it hangs, a little below it, looking back in at the building)
		cine.shot(Vector3(134.5, FLOOR6 + 2.2, _lane - 7.0 * sd) + _cam_shake(), Vector3(x, y + 3.0, z).lerp(Vector3(146.0, FLOOR6 + 3.6, _lane), 0.4), 58.0)
	else:
		cine.shot(Vector3(156.8, FLOOR6 + 0.6, _lane + 3.6 * sd) + _cam_shake(), Vector3(x, y + 2.4, z), 56.0)
	if u >= JETFAIL_T:
		act = 3
		y = FLOOR6
		kneel = 0.0
		bad_leg = 1.0
		tilt = 0.0
		cd = 1.0
		_set_power(1.0)
		_face_cam(P, atan2(x - P.x, z - P.z))
		_end_beat()
		lv.chat.set_mood(&"boss", 5.0)
		lv.chat.push("bald_is_beautiful", "HIS JETS EXPLODED LMAOOOO")
		_act_cells()
		_bar()


## Prog and the camera turned to `yaw_` (when a beat hands him back)
func _face_cam(P: Player, yaw_: float) -> void:
	P.yaw = yaw_
	Game.rig.yaw = yaw_
	Game.rig.pitch = 0.22
	Game.rig.snap_to(P)


# ---------------------------------------------------------------------------------------------- the end of it

func _die() -> void:
	mode = &"dying"
	dying_t = 0.0
	mv = &"walk"
	speed = 0.0
	_still()
	_clear_missiles()
	_unregister()
	if lv.bo != null:
		lv.bo.boss_bar(null)
	say("s_mech_10")
	lv.chat.set_mood(&"boss", 6.0)
	lv.chat.add_viewers(80000.0)


func _dying(dt: float) -> void:
	dying_t += dt
	kneel = Cutscene.ease_(minf(1.0, dying_t / 1.2))
	lean = minf(0.35, dying_t * 0.1)
	vent = 1.0
	doors = 1.0
	if _rng.randf() < dt * 7.0:      # it shakes itself apart: sparks and little blasts all over it
		var p := Vector3(x, y + _rng.randf_range(1.0, 4.5), z) + Vector3(_rng.randf_range(-1.4, 1.4), 0.0, _rng.randf_range(-1.4, 1.4))
		Game.fx.sparks(p, 14, 7.0, null, 0xffc060)
		if _rng.randf() < 0.35:
			Game.fx.explosion(p, 1.0)
	Game.fx.shake = maxf(Game.fx.shake, 0.15)
	_set_power(1.0 if fmod(dying_t, 0.2) < 0.1 else 0.2)
	if dying_t > 3.6:
		Game.fx.explosion(Vector3(x, y + 2.8, z), 5.5)
		Game.fx.explosion(Vector3(x, y + 1.2, z), 4.0)
		Game.fx.shake = maxf(Game.fx.shake, 1.0)
		mode = &"dead"
		destroyed = true
		mech.visible = false
		_jets_off()
		if solid != null:
			solid.set_off(true)


# ---------------------------------------------------------------------------------------------- pose

func _pose_root() -> void:
	var m := P_.get("mech_root") as Node3D
	var root := m if m != null else mech
	mech.global_transform = Transform3D(Basis(Vector3.UP, hip_yaw) * Basis(Vector3.RIGHT, -tilt), Vector3(x, y, z))
	if root != mech:
		root.transform = R_[String(root.name)]


func _part(nm: String, rot: Vector3, off: Vector3 = Vector3.ZERO) -> void:
	if _gone.has(nm):
		return
	var n := P_.get(nm) as Node3D
	if n == null:
		return
	var rest: Transform3D = R_[nm]
	n.transform = Transform3D(rest.basis * Basis.from_euler(rot), rest.origin + off)


## The torso's pitch over its hips (+ forward): what its lean, crouch, stagger and kneel add up to
func _torso_pitch() -> float:
	return lean + 0.22 * crouch - 0.34 * stagger + 0.08 * tuck + 0.16 * kneel


## Every part from the moment. The legs: the walk (thighs, shins and feet in turn, the hips bobbing; run backward when it backs off), folded into a crouch (thigh +a, shin -2a, foot +a
## and the hips down by what that takes, so the feet stay on the slab), tucked in the air, down on the right knee. The torso turned on the hips to aim, leaning, rocked back. The arms
## swinging, back for a leap, out when it staggers; the gatling's spin, the stomp's raised foot, the fist, the doors, the pod lids.
func _pose(_dt: float) -> void:
	if mode != &"fight" and mode != &"dying":
		hip_yaw = yaw
	_pose_root()
	var s := sin(step_ph * TAU)
	var c := cos(step_ph * TAU)
	var on_feet := tuck < 0.05 and kneel < 0.05
	var walking := absf(speed) > 0.1 and on_feet
	var amp := clampf(absf(speed) / SPEED, 0.0, 1.25) * 0.34 if walking else 0.0
	var bob := absf(s) * 0.25 * amp
	var a := 0.75 * crouch
	var kn := kneel
	var drop := 1.74 * (1.0 - cos(a)) + kn * 0.85
	var twist := clampf(wrapf(yaw - hip_yaw, -PI, PI), -1.25, 1.25)
	var st := stagger
	var tk := tuck
	# the limp (act 3, the busted right knee): that leg stiff and dragged, its knee held bent and the foot turned in; the hips list to it, and drop hard each time its weight goes on it
	var bl := bad_leg * (1.0 - kn)
	var sag := bl * (0.12 + 0.3 * maxf(0.0, -s) * clampf(amp / 0.34, 0.0, 1.0))
	_part("pelvis", Vector3(lean * 0.3 - st * 0.12, 0.0, s * 0.1 * amp + bl * 0.07 + sag * 0.25), Vector3(0.0, -bob - drop - sag, -st * 0.18))
	_part("torso", Vector3(_torso_pitch() + bl * 0.08, twist, -s * 0.12 * amp + bl * 0.06 + sag * 0.2))
	_part("thigh_L", Vector3(-s * amp + a + tk * 0.6 + kn * 1.45 + sag * 0.5, 0.0, 0.0))
	_part("shin_L", Vector3(maxf(0.0, c) * amp * 1.3 - 2.0 * a - tk * 1.0 - kn * 1.45 - sag * 1.0, 0.0, 0.0))
	_part("foot_L", Vector3(s * amp * 0.5 + a + tk * 0.35 + sag * 0.5, 0.0, 0.0))
	var lift := stomp_lift
	var swing_r := 1.0 - 0.55 * bl
	_part("thigh_R", Vector3(s * amp * swing_r - lift * 0.9 + a + tk * 0.45 - kn * 0.1 + bl * 0.22, 0.0, 0.0))
	_part("shin_R", Vector3(maxf(0.0, -c) * amp * 1.3 * (1.0 - 0.8 * bl) + lift * 1.1 - 2.0 * a - tk * 0.85 - kn * 1.6 - bl * 0.45, 0.0, -bl * 0.12))
	_part("foot_R", Vector3(-s * amp * 0.5 * swing_r - lift * 0.2 + a + tk * 0.3 + kn * 0.55 + bl * 0.25, bl * 0.25, 0.0))
	var aim := -0.15 if mv == &"gatling" else 0.0
	var swing := c * 0.18 * (amp / 0.34) if walking else 0.0
	var arm_r := aim - swing - 0.5 * crouch + 0.55 * tk + 0.9 * st + 0.35 * back_jet - 0.3 * kn
	var arm_l := -fist * 1.5 + swing - 0.5 * crouch + 0.55 * tk - 0.6 * st + 0.35 * back_jet + 0.4 * kn
	_part("upper_arm_R", Vector3(arm_r, 0.0, -0.25 * st - 0.2 * tk))
	_part("upper_arm_L", Vector3(arm_l, 0.0, 0.25 * st + 0.2 * tk))
	_part("forearm_L", Vector3(-fist * 0.6 + 0.3 * st + 0.4 * kn, 0.0, 0.0))
	_part("barrels_R", Vector3(0.0, 0.0, barrel_spin))
	var dr := deg_to_rad(100.0) * Cutscene.ease_(doors)
	_part("chest_door_L", Vector3(0.0, dr, 0.0))
	_part("chest_door_R", Vector3(0.0, -dr, 0.0))
	_part("pod_lid_L", Vector3(-deg_to_rad(110.0) * lids, 0.0, 0.0))
	_part("pod_lid_R", Vector3(-deg_to_rad(110.0) * lids, 0.0, 0.0))
	for m in _core_mats:
		m.emission_energy_multiplier = 6.0 * glow * (1.0 + 1.5 * (1.0 if bare else doors) + flash * 2.0)


## The jets' flames, flickering with their burn
func _burn(_dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in _flames.size():
		var f := _flames[i]
		var k := jet if i < 2 else (back_jet if not _gone.has("exhaust") else 0.0)
		f.visible = k > 0.03
		if f.visible:
			var base: Transform3D = f.get_meta(&"base")
			var L := k * (1.6 + 0.35 * sin(t * 47.0 + i * 1.7)) * (1.0 if i < 2 else 0.8)
			var wd := 0.75 + 0.35 * k
			f.transform = base * Transform3D(Basis().scaled(Vector3(wd, L, wd)), Vector3(0.0, -L * 0.5, 0.0))
	_flash_t = maxf(0.0, _flash_t - _dt)
	_jet_light.light_energy = maxf(jet, back_jet * 0.6) * (5.0 + sin(t * 31.0)) + _flash_t * 70.0
	_jet_light.omni_range = 9.0 + _flash_t * 50.0


func _jets_off() -> void:
	jet = 0.0
	back_jet = 0.0
	for f in _flames:
		f.visible = false
	if _jet_light != null:
		_jet_light.light_energy = 0.0
