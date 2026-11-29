class_name PalaceFinale
extends Cutscene
## The Pervert Palace's finale (user, 2026-11-19), at the top of crane A in its man-basket, as the user wrote it: Sambo hangs himself from the crane; his pretend human body snaps off at the neck,
## leaving the head with the little alien inside; he throws a fit, seen from the stream camera's point of view with the chat scrolling, calling him a scam fraud who faked it; he says fuck it and
## presses the big red button on a remote; cut to Earth, a boojie ship comes into frame (his rich parents) and launches a drop pod; it crashes into the site and opens on a replacement mech; his
## head, still dangling from the crane, sprouts robot legs, drops down onto the site and climbs into its place as the mech's head. Then Prog drops to the slab and the fight begins.
## One clock (t) drives it all, shot by shot (the times are the constants below). The stream camera's shots wear its frame (ui/stream_chat.gd pov) and shake in the hand. It is the level's `cine`
## while `on`: the world runs; Sambo (his SamboBody, cut at the neck: npcs/sambo/sambo_body.gd split), the falling suit, the head's legs (head_legs.gd), the pod and mech (sambo_mech.gd) and
## the space shot (palace_space.gd) are all posed from t here. X skips to the fight.

const TOP_Y := 46.0                                  # the man-basket's floor at the top
const ANCHOR := Vector3(176.4, 51.35, 201.0)         # where the rope is tied to the jib's bottom chord
const ROPE := 7.0
const CAM_SHAKE := 0.012
# the noose, in his model's rest space (the head bone carries it: SamboBody.head_xf). User, 2026-11-19: "make the rope properly around his neck without z-fighting or clipping": it was a
# 8 cm torus inside a neck 9-10 cm wide, and the rope ran to the middle of his neck, through his head. Measured off the suit's mesh: the neck is narrowest where its head meets its body,
# y 1.442-1.455, +-0.093 across and +-0.098 front to back (about z 0.017); the shirt collar flares under it, the head swells over it (0.135 wide at y 1.55)
const NECK_C := Vector3(0.0, 1.452, 0.017)       # the noose's middle
const NECK_A := Vector2(0.114, 0.119)            # its half-widths (x, z) through the middle of the rope: the neck's, + 4 mm, + the rope
const ROPE_R := 0.0135
const KNOT := -0.35                              # where the knot sits on it (radians about y from +x): under his left ear, a little back (his headset is on the right)
const R1 := Vector3(0.175, 1.55, -0.03)          # the rope from the knot up the side of his head, clear of it
const R2 := Vector3(0.14, 1.7, -0.03)            # and up over it: the long rope to the jib starts here
# the clock (user, 2026-11-19: "it looks like he just floats up suddenly": he used to slide 1.1 m up onto the rail in a second and launch up off it. Now the noose goes on during
# his first line, he climbs the rails rung by rung, stands up on the top one, turns round to the stream and counts down on it, and tips over backward: about 4 s longer)
const T_LINE1 := 0.4
const T_TAKE := 3.3        # turns round to the rail, where the noose hangs tied off on the rope from the jib (it has been there since the top slab)
const T_UNTIE := T_TAKE + 0.75      # hands on it, it comes off the rail
const T_SHOW := T_TAKE + 1.6        # turns back to the stream with it, holds it up
const T_NOOSE := 6.0       # up over his head; down onto his neck 0.3 s later; pulled snug at 0.95
const T_RAIL := 8.0        # turns round to the rail and steps up to it
const T_GRAB := 8.9        # bends to it, hands on the top rail, right foot up onto the middle one
const T_UP1 := 9.6         # pushes up onto the middle rail, crouched; the left foot follows
const T_UP2 := 10.6        # right foot onto the top rail, hands onto the rope, up into a crouch on it
const T_STAND := 11.5      # stands up on the top rail, an arm out for balance
const T_TURN := 12.5       # turns along the rail, steps, and turns round to the stream
const T_LINE2 := 13.4      # "Like. Comment. Subscribe." (3.75 s), a jab at the stream on each word
const JABS: Array[float] = [0.12, 1.3, 2.8]      # when each word starts, into the line (s_hang_02); the right hand, the left, then both
const T_JUMP := T_LINE2 + 3.8      # off backward the moment "Subscribe" is out (user, 2026-11-19: "right after he says subscribe, no countdown")
const T_TAUT := T_JUMP + 1.06      # the rope goes taut (where the fall reaches ROPE from ANCHOR: start() checks it)
# the hold (user, 2026-11-22: "the camera hits hard on him hanging and he actually hangs for a second, everything kinda goes silent and then the body drops"). The suit used to tear off
# the instant the rope went taut, mid-fall, which answered "did he really do it" before anyone could ask it. Now: a hard cut to a locked shot of the whole man on the rope, the city's sound
# cut dead and the chat stopped (one "bro??"), a slow turn on the rope; then the suit lets go at the neck with a cheap plastic pop and drops out of the still frame, leaving the head.
# The side shot keeps the rope's jolt and the legs whipping down under him; the cut (and the silence with it) comes HOLD_CUT later, on him already hanging (cut on the jolt itself,
# he was still flat out and half out of the frame's corner)
const HOLD_CUT := 0.22
const HOLD := 1.95                 # from the jolt to the snap: about 1.7 s of the still, silent shot (user, 2026-11-22: "half a second longer"; it was 1.45)
const HOLD_CAM := Vector3(179.8, 43.9, 197.0)      # the locked shot of the hold: from the south, low, the whole man against the lit towers, the rope running up out of frame
const HOLD_AT := Vector3(176.2, 43.2, 201.0)
const HOLD_FOV := 36.0
const T_SNAP := T_TAUT + HOLD      # the suit lets go at the neck
const T_LAND := T_SNAP + 1.3       # (the cut to the slab just before the suit hits it: from a standing start the drop takes about 1.6 s)
const T_FIT := T_SNAP + 3.0
const T_READ1 := T_FIT + 10.4
const T_READ2 := T_FIT + 17.6
const T_READ3 := T_FIT + 23.2
const T_FUCK := T_FIT + 29.3
const T_REMOTE := T_FIT + 30.3
const T_PRESS := T_FIT + 31.8
const T_SPACE := T_FIT + 32.4
const T_SKY := T_SPACE + PalaceSpace.DUR
const T_IMPACT := T_SKY + 2.2
const T_OPEN := T_IMPACT + 2.4
const T_LEGS := T_OPEN + 2.8
const T_DROP := T_LEGS + 1.4
const T_SCUTTLE := T_DROP + 1.4
const T_CUT := T_SCUTTLE + 1.9      # the crawl is three locked shots cut together, the ground between them off screen (_crawl_shot): away from where he landed,
const T_CLIMB := T_CUT + 1.7        # in between the petals and up onto the mech's foot,
const T_SEAT := T_CLIMB + 1.7       # up over the shoulder into the collar (5.3 s; it was 11.2 s in eight shots, most of them following him)
const T_POWER := T_SEAT + 1.0
const T_STEP := T_POWER + 2.0
const T_BASKET := T_STEP + 3.8
const T_PROG := T_BASKET + 1.2
const T_END := T_PROG + 2.8

var lv: PalaceLevel
var play := false      # (core/view.gd: not a playable cutscene)
var t := 0.0
var _prev := 0.0
var space: PalaceSpace
var corpse: SamboBody            # the suit's body, once it has come off
var legs: HeadLegs
var _rope: MeshInstance3D
var _noose: MeshInstance3D       # the ring and its knot
var _stub: MeshInstance3D        # the rope from the knot up past his head (until it is cut)
var _rope_len := ROPE            # from the jib to R2 once he hangs
var _drop_from := Vector3.ZERO
var _remote: Node3D
var _button: MeshInstance3D
var _pov := false
var _shake := Vector3.ZERO
var _rng := RandomNumberGenerator.new()
var _body_v := Vector3.ZERO
var _body_p := Vector3.ZERO
var _body_spin := Vector3.ZERO
var _body_down := false
var _swing := 0.0                # the head's pendulum (radians about z) after the snap
var _swing_v := 0.0
var _head_at := Vector3.ZERO     # where the head is, world (its neck stump)
var _hang_z := 0.0               # the head's z off the anchor's, as it was when the rope went taut
var _key: SpotLight3D            # the shots' key light: the stream camera's own light when we look through it, a lamp over the slab for the rest
var _key_e := 0.0
var _snap_snd: AudioStreamPlayer
var _taut_snd: AudioStreamPlayer
var _creak_snd: AudioStreamPlayer
var _huht: AudioStream           # his grunt as the rope bites (Gemini, Sambo's voice: tools/sambo_voice/build.mjs says how it was made)
var _fall_b := Basis()           # his body's turn at the moment the rope went taut (the hold swings it down from there)
var _hang_yaw := 0.0
var _boom_snd: AudioStreamPlayer
var _click_snd: AudioStreamPlayer
var _skipped := false


func setup(level: PalaceLevel) -> void:
	lv = level
	_rng.seed = 13
	space = PalaceSpace.new()
	lv.add_child(space)
	space.build(lv)
	corpse = SamboBody.new()
	corpse.name = "SamboSuit"
	lv.add_child(corpse)
	corpse.selfie = 0.0
	corpse.ring_on = false
	corpse.visible = false
	legs = HeadLegs.fit(lv.sambo.body)
	_rope = _line_node(Color(0.32, 0.24, 0.14))
	var rope_mat := PalaceKit.plain(Color(0.32, 0.24, 0.14), 0.95)
	_noose = MeshInstance3D.new()
	_noose.name = "Noose"
	_noose.mesh = _noose_mesh(false)
	_noose.material_override = rope_mat
	_noose.top_level = true
	_noose.visible = false
	lv.add_child(_noose)
	_stub = MeshInstance3D.new()
	_stub.name = "NooseRope"
	_stub.mesh = _noose_mesh(true)
	_stub.material_override = rope_mat
	_stub.top_level = true
	_stub.visible = false
	lv.add_child(_stub)
	_remote = Node3D.new()
	_remote.name = "Remote"
	lv.add_child(_remote)
	var rb := BoxMesh.new()
	rb.size = Vector3(0.05, 0.025, 0.085)
	var rm := MeshInstance3D.new()
	rm.mesh = rb
	rm.material_override = PalaceKit.plain(Color(0.12, 0.12, 0.13), 0.4, 0.3)
	_remote.add_child(rm)
	var bt := CylinderMesh.new()
	bt.top_radius = 0.016
	bt.bottom_radius = 0.018
	bt.height = 0.012
	_button = MeshInstance3D.new()
	_button.mesh = bt
	_button.material_override = PalaceKit.glow(Color(1.0, 0.05, 0.03), 0.4)
	_button.position = Vector3(0.0, 0.017, 0.012)
	_remote.add_child(_button)
	_remote.visible = false
	# (user, 2026-11-19: "where the head falls its so dark you can barely tell what is going on at all or where it fell to": the head hung against the unlit slab 15 m down, the
	# suit landed in the dark. One shadowed spot follows what each shot is about. One light, cutscene only: it is off in the fight)
	_key = SpotLight3D.new()
	_key.name = "FinaleKey"
	_key.top_level = true
	_key.light_color = Color(1.0, 0.93, 0.84)
	_key.shadow_enabled = true
	_key.spot_attenuation = 0.8
	_key.visible = false
	lv.add_child(_key)
	# the hold's sounds: the rope catching him, one creak in the silence (stick-slip ticks), and the suit letting go: a cheap plastic pop and a velcro rip, a prop failing rather than a
	# neck (the old snap was a square-wave crack over a thump: it sounded like an impact, which is the one thing this must not be). His "huht" is a recording (_huht).
	# The catch (user, 2026-11-22: "a rope catch sound"; it was a dull thunk and a zing): the weight hitting the line (a deep thump and its body), the rope's fibres stretching tight
	# (a bandpassed rasp sweeping up, with stick-slip ticks in it) and the jib ringing faintly where it is tied off, 7 m up
	var catch_ticks: Array = [[0.0, 0.24, &"lowpass", 750.0, 110.0, 0.0, 0.5, 0.001], [0.0, 0.34, &"bandpass", 420.0, 980.0, 6.0, 0.22, 0.008], [0.0, 0.05, &"bandpass", 2200.0, 1500.0, 2.0, 0.2, 0.001]]
	for i in 9:
		catch_ticks.append([0.04 + 0.027 * i, 0.01, &"bandpass", 1300.0 + 60.0 * i, 1250.0 + 60.0 * i, 6.0, 0.14 * (1.0 - i / 10.0), 0.001])
	_taut_snd = _snd(Cutscene.synth(0.9, [[0.0, 0.45, 78.0, 38.0, &"sine", 0.7, 0.002], [0.0, 0.18, 150.0, 70.0, &"triangle", 0.25, 0.002],
		[0.012, 0.6, 312.0, 305.0, &"triangle", 0.05, 0.004], [0.012, 0.5, 627.0, 620.0, &"sine", 0.03, 0.004]], catch_ticks))
	_huht = load("res://assets/sfx/sambo/s_hang_huht.wav") as AudioStream
	var creak: Array = []
	var ct := 0.0
	for i in 14:
		creak.append([ct, 0.012, &"bandpass", 950.0 - 15.0 * i, 900.0 - 15.0 * i, 8.0, 0.13 * (0.6 + 0.4 * sin(PI * i / 13.0)), 0.001])
		ct += lerpf(0.032, 0.018, i / 13.0)
	_creak_snd = _snd(Cutscene.synth(0.6, [[0.0, 0.35, 230.0, 200.0, &"triangle", 0.025, 0.02]], creak))
	var rip: Array = [[0.0, 0.03, &"bandpass", 1800.0, 1400.0, 1.4, 0.5, 0.001]]
	var rt := 0.03
	while rt < 0.26:
		rip.append([rt, _rng.randf_range(0.006, 0.013), &"bandpass", _rng.randf_range(2600.0, 4400.0), 2400.0, 1.5, _rng.randf_range(0.18, 0.42), 0.001])
		rt += _rng.randf_range(0.007, 0.016)
	_snap_snd = _snd(Cutscene.synth(0.5, [[0.0, 0.06, 900.0, 380.0, &"sine", 0.45, 0.001], [0.01, 0.08, 520.0, 480.0, &"triangle", 0.3, 0.001]], rip))
	_boom_snd = _snd(Cutscene.synth(2.4, [[0.0, 2.0, 55.0, 24.0, &"sine", 0.9, 0.003]], [[0.0, 1.8, &"lowpass", 900.0, 90.0, 0.7, 0.9, 0.002], [0.0, 0.3, &"highpass", 3000.0, 1200.0, 0.7, 0.4, 0.001]]))
	_click_snd = _snd(Cutscene.synth(0.6, [[0.0, 0.03, 2200.0, 1800.0, &"square", 0.2, 0.001], [0.12, 0.35, 1320.0, 1320.0, &"sine", 0.18, 0.005]], []))


func _snd(st: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = st
	p.bus = &"SFX"
	lv.add_child(p)
	return p


func _line_node(c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = PalaceKit.tube_mesh(5)
	mi.material_override = PalaceKit.plain(c, 0.95)
	mi.top_level = true
	mi.visible = false
	lv.add_child(mi)
	return mi


## The noose's ring and knot (stub false), or the rope from the knot up past his head (stub true): rest model space, about NECK_C
func _noose_mesh(stub: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := NECK_C + Vector3(NECK_A.x * cos(KNOT), 0.0, NECK_A.y * sin(KNOT))
	var up := (R1 - k).normalized()
	if stub:
		var pts: Array[Vector3] = []
		for i in 9:      # (a bend between the two straight runs)
			var u := float(i) / 8.0
			pts.append(k.lerp(R1, u).lerp(R1.lerp(R2, u), u))
		_tube(st, pts, [], ROPE_R, false, Vector3.RIGHT)
	else:
		var ring: Array[Vector3] = []
		for i in 40:
			var a := TAU * float(i) / 40.0
			ring.append(NECK_C + Vector3(NECK_A.x * cos(a), 0.0, NECK_A.y * sin(a)))
		_tube(st, ring, [], ROPE_R, true, Vector3.UP)
		var coil: Array[Vector3] = []      # the hangman's knot: the turns wound round the rope, from just under the ring up the side
		var rad: Array[float] = []
		for i in 13:
			var u := float(i) / 12.0
			coil.append(k + up * lerpf(-0.012, 0.1, u))
			rad.append(0.02 * (0.85 + 0.15 * absf(sin(u * PI * 6.0))) * (0.7 if i == 0 or i == 12 else 1.0))
		_tube(st, coil, rad, 0.0, false, Vector3.RIGHT)
	st.generate_normals()
	var arr := st.commit_to_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():      # (about NECK_C: the node's transform puts NECK_C where it goes)
		v[i] -= NECK_C
	arr[Mesh.ARRAY_VERTEX] = v
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


## A tube along pts (radius r, or rad[i] at each point), 8 sides; closed joins the end to the start. ref: a direction the tube never runs along, for its sides' frame
static func _tube(st: SurfaceTool, pts: Array[Vector3], rad: Array[float], r: float, closed: bool, ref: Vector3) -> void:
	var n := pts.size()
	var sides := 8
	var rings: Array[PackedVector3Array] = []
	for i in n:
		var a := pts[(i - 1 + n) % n] if (closed or i > 0) else pts[i]
		var b := pts[(i + 1) % n] if (closed or i < n - 1) else pts[i]
		var tg := (b - a).normalized()
		var nx := (ref - tg * ref.dot(tg)).normalized()
		var bx := tg.cross(nx)
		var rr: float = rad[i] if not rad.is_empty() else r
		var ring := PackedVector3Array()
		for j in sides:
			var a2 := TAU * float(j) / float(sides)
			ring.append(pts[i] + (nx * cos(a2) + bx * sin(a2)) * rr)
		rings.append(ring)
	var segs := n if closed else n - 1
	for i in segs:
		var r0 := rings[i]
		var r1 := rings[(i + 1) % n]
		for j in sides:
			var j1 := (j + 1) % sides
			st.add_vertex(r0[j])
			st.add_vertex(r1[j])
			st.add_vertex(r1[j1])
			st.add_vertex(r0[j])
			st.add_vertex(r1[j1])
			st.add_vertex(r0[j1])
	if not closed:      # (caps)
		for e: int in [0, n - 1]:
			var c := pts[e]
			var ring := rings[e]
			for j in sides:
				var j1 := (j + 1) % sides
				if e == 0:
					st.add_vertex(c)
					st.add_vertex(ring[j1])
					st.add_vertex(ring[j])
				else:
					st.add_vertex(c)
					st.add_vertex(ring[j])
					st.add_vertex(ring[j1])


## The noose round his neck (it goes on over his head: dropped from over it, wide, then pulled snug), and the rope: from the jib to his hand, to the knot by way of the side
## of his head; cut at the knot when the legs come out, its end swinging back under the jib
func _noose_pose() -> void:
	var B := lv.sambo.body
	var xn := _noose_xf(B, _pose_at(t).xf())
	var on_neck := t >= T_NOOSE + 0.3
	_noose.visible = t < T_SEAT + 0.5
	_stub.visible = on_neck and t < T_DROP
	if _noose.visible:
		_noose.global_transform = xn
		_stub.global_transform = xn
	_rope.visible = true
	var end := xn * _coil_top()      # (off his neck: the rope runs into the top of the knot's turns)
	if t >= T_DROP:
		var u := t - T_DROP
		var a := _swing * cos(u * 1.2) * exp(-u * 0.4)
		end = ANCHOR + Vector3(sin(a) * _rope_len, -cos(a) * _rope_len, _hang_z * exp(-u * 0.6))
	elif on_neck:
		end = xn * (R2 - NECK_C)
	PalaceSite.stretch(_rope, ANCHOR, end, ROPE_R)


## Where the noose is tied off on the basket's top rail, behind where he stands (the west rail, by his right): the rope comes down to it from the jib
func _noose_tie() -> Vector3:
	var r := _rails()
	return Vector3(r.x + 0.04, r.y + 1.13, r.z + 0.34)


## The top of the knot's turns, about NECK_C (where the rope comes out of the knot)
func _coil_top() -> Vector3:
	var kk := Vector3(NECK_A.x * cos(KNOT), 0.0, NECK_A.y * sin(KNOT))
	return kk + (R1 - (NECK_C + kk)).normalized() * 0.1


## The noose (its node transform: the mesh is about NECK_C) at this moment. X is his body's transform now. Hanging open under the knot where it is tied off on the rail; in his
## hands as it comes off; held up to the stream, open, at his face; up over his head; down onto his neck; pulled snug.
func _noose_xf(B: SamboBody, X: Transform3D) -> Transform3D:
	var wide := Basis().scaled(Vector3(1.7, 1.0, 1.7))
	var kk := Vector3(NECK_A.x * cos(KNOT), 0.0, NECK_A.y * sin(KNOT))
	var top := _coil_top()
	var hang_b := Basis(Vector3.UP, sin(t * 0.9) * 0.12) * Basis(Quaternion((-kk * 1.7).normalized(), Vector3.DOWN)) * wide
	var hang := Transform3D(hang_b, _noose_tie() - hang_b * top)
	if t < T_UNTIE:
		return hang
	var hold := X * Transform3D(wide, Vector3(0.0, 1.22, 0.4))      # in front of his chest, open, level
	var show := X * Transform3D(Basis(Vector3.RIGHT, 1.15) * wide, Vector3(0.0, 1.5, 0.42))      # up at his face, tipped to the lens
	var over := B.head_xf() * Transform3D(wide, NECK_C + Vector3(0.0, 0.42, 0.0))      # level over the top of his head
	if t < T_UNTIE + 0.5:
		return hang.interpolate_with(hold, ease_(seg(t, T_UNTIE, T_UNTIE + 0.5)))
	if t < T_NOOSE:
		return hold.interpolate_with(show, ease_(seg(t, T_SHOW + 0.45, T_SHOW + 0.9)))
	if t < T_NOOSE + 0.3:
		return show.interpolate_with(over, ease_(seg(t, T_NOOSE, T_NOOSE + 0.3)))
	var dy := 0.42 * (1.0 - ease_(seg(t, T_NOOSE + 0.3, T_NOOSE + 0.75)))
	var sc := lerpf(1.7, 1.0, ease_(seg(t, T_NOOSE + 0.75, T_NOOSE + 0.95)))
	return B.head_xf() * Transform3D(Basis().scaled(Vector3(sc, 1.0, sc)), NECK_C + Vector3(0.0, dy, 0.0))


## Before the finale (the top slab, the basket going up): the rope already rigged from the jib down to the basket's rail, the noose hanging off it where it is tied
func rig_rope(show: bool) -> void:
	if on:
		return
	_rope.visible = show
	_noose.visible = show
	_stub.visible = false
	if not show:
		return
	var saved := t
	t = 0.0
	var xn := _noose_xf(lv.sambo.body, Transform3D.IDENTITY)
	t = saved
	_noose.global_transform = xn
	PalaceSite.stretch(_rope, ANCHOR, xn * _coil_top(), ROPE_R)


func start() -> void:
	on = true
	t = 0.0
	_prev = -1.0
	_skipped = false
	_body_down = false
	_rope_len = ROPE
	_swing = 0.0
	_swing_v = 0.0
	enter_cine(false)
	var neck_at_taut := _pose_at(T_TAUT).neck()      # (here, not in setup(): the fall is measured off the basket, and it is only at the top now)
	if absf(neck_at_taut.distance_to(ANCHOR) - ROPE) > 0.12:
		push_warning("PalaceFinale: the fall reaches %.2f m of rope at T_TAUT, not %.1f: move T_TAUT" % [neck_at_taut.distance_to(ANCHOR), ROPE])
	lv.bo.clear_enemies()
	lv.sambo.held = true
	lv.sambo.body.split(&"all")
	lv.sambo.body.selfie = 0.0
	lv.sambo.body.ring_on = false
	lv.chat.show_chat(true)
	lv.chat.set_mood(&"hype", 3.8)
	lv.chat.add_viewers(6000.0)
	update(0.0)


## Off, and everything it touched back the way the climb has it (a checkpoint loaded from before the fight, or the crane's again): Sambo whole, upright and his own,
## no rope, no suit on the slab, no legs out of his head (a checkpoint load used to leave all that, and a Sambo the climb's rides waited for and never got)
func reset() -> void:
	if on:
		leave_cine()
	on = false
	_skipped = false
	if space.visible:
		space.shot(false)
	_pov = false
	lv.chat.pov(false)
	_quiet(false)
	camera.up = Vector3.ZERO
	_remote.visible = false
	_rope.visible = false
	_noose.visible = false
	_stub.visible = false
	_key.visible = false
	corpse.visible = false
	_body_down = false
	legs.out = 0.0
	legs.tuck = 0.0
	legs.stride = 0.0
	legs.brace = 0.0
	legs.pose()
	var B := lv.sambo.body
	B.split(&"all")
	B.rotation = Vector3.ZERO
	B.lean = 0.0
	B.head_droop = Vector2.ZERO
	B.hand_l_w = 0.0
	B.hand_r_w = 0.0
	B.foot_l_w = 0.0
	B.foot_r_w = 0.0
	B.look_on = false
	B.gesture = &""
	B.talking = false
	B.selfie = 1.0
	B.ring_on = true
	lv.sambo.held = false
	if Game.animator != null:
		Game.animator.actor.visible = true


func skip() -> void:
	if not on or _skipped:
		return
	_skipped = true
	t = T_END
	_finish()


func _crossed(at: float) -> bool:
	return _prev < at and t >= at


## The hold's silence: the city's sound cut dead, the chat stopped (the score is already out for the whole finale: PalaceMusic)
func _quiet(on_: bool) -> void:
	lv.hush = on_
	lv.chat.hush = on_


func update(dt: float) -> void:
	if not on:
		return
	if Game.ui.dlg_req or (Inp.using_pad and Inp.btn(&"attack").pressed):      # X: on to the fight
		Game.ui.dlg_req = false
		Inp.btn(&"attack").pressed = false
		skip()
		return
	_prev = t
	t += dt
	_events()
	_sambo(dt)
	_noose_pose()
	_suit(dt)
	_pod(dt)
	_prog(dt)
	_camera(dt)
	if t >= T_END:
		_finish()


# ---------------------------------------------------------------------------------------------- what happens when

func _events() -> void:
	var S := lv.sambo
	var C := lv.chat
	if _crossed(T_LINE1):
		S.say("s_hang_01")
	if _crossed(T_LINE2):
		S.say("s_hang_02")
	if _crossed(T_TAUT):
		_taut_snd.play()
		Game.fx.shake = maxf(Game.fx.shake, 0.3)
		var q := _pose_at(T_TAUT)
		_fall_b = q.xf().basis
		_hang_yaw = q.yaw
		# he hangs from where the rope went taut and swings from there (from the rope's end on the noose)
		var d := lv.sambo.body.head_xf() * R2 - ANCHOR
		_rope_len = d.length()
		_swing = atan2(d.x, -d.y)
		_hang_z = d.z
		var s := T_TAUT - T_JUMP - 0.45      # (the fall's own speed: _pose_at)
		_swing_v = Vector2(-1.5, -0.4 - 9.8 * s).dot(Vector2(cos(_swing), sin(_swing))) / _rope_len * 0.5
	if _crossed(T_TAUT + HOLD_CUT):      # the hard cut, on him at full hang: "huht", then everything stops
		_quiet(true)
		if _huht != null:
			var m := lv.sambo.body.mouth_world()
			Game.sfx.clip_at(_huht, m.x, m.y, m.z, {"range": 60.0, "ref": 6.0, "gain": 1.4, "voice": true})
	if _crossed(T_TAUT + 0.8):
		_creak_snd.play()
	if _crossed(T_TAUT + 1.3):      # the only thing anyone types
		C.push("chat_is_this_real", "bro??")
	if _crossed(T_SNAP):
		_snap_snd.play()
		_quiet(false)
		lv.sambo.body.head_droop = Vector2.ZERO      # (the head on its own is turned by _place_head)
		lv.sambo.body.split(&"head")
		corpse.split(&"body")
		corpse.visible = true
		corpse.global_transform = lv.sambo.body.global_transform
		_body_p = corpse.global_position
		_body_v = Vector3(cos(_swing), sin(_swing), 0.0) * _swing_v * _rope_len      # (from a standing start: only what is left of the swing)
		_body_spin = Vector3(0.0, 0.3, -1.0)      # (limp: tips over backward about +Z, toward -X, as it drops: about flat by the time it hits)
	if _crossed(T_SNAP + 0.2):      # and chat comes back all at once
		C.set_mood(&"scam", 6.5)
		C.add_viewers(45000.0)
		for i in 4:
			C.push(StreamChat.USERS[_rng.randi() % StreamChat.USERS.size()], ["SCAM FRAUD", "RUBBER NECK LMAOOO", "IT WAS A SUIT", "SCUM FUCK"][i])
	if _crossed(T_FIT):
		S.say("s_hang_03")
	if _crossed(T_READ1):
		S.say("s_hang_04")
	if _crossed(T_READ2):
		S.say("s_hang_05")
	if _crossed(T_READ3):
		S.say("s_hang_06")
	if _crossed(T_FUCK):
		S.say("s_hang_07")
	if _crossed(T_PRESS):
		_click_snd.play()
		(_button.material_override as StandardMaterial3D).emission_energy_multiplier = 8.0
	if _crossed(T_SPACE):
		space.shot(true)
		C.set_mood(&"ship", 4.5)
	if _crossed(T_SKY):
		space.shot(false)
		_remote.visible = false
	if _crossed(T_IMPACT):
		_boom_snd.play()
		Game.fx.explosion(PalaceMechAt.pod() + Vector3(0.0, 1.0, 0.0), 6.5)
		Game.fx.dust(PalaceMechAt.pod(), 40, 7.0)
		Game.fx.shake = maxf(Game.fx.shake, 1.2)
		C.add_viewers(60000.0)
	if _crossed(T_SCUTTLE + 0.2):      # (user, 2026-11-19) on the crawl to the mech, furious
		S.say("s_hang_09")
	if _crossed(T_POWER + 0.4):
		S.say("s_hang_08")
	if _crossed(T_STEP + 1.2):
		C.set_mood(&"boss", 4.0)
		C.push("skullet_enjoyer", "CAMERAMAN WE BELIEVE IN YOU")
	if _crossed(T_PROG + 0.4):
		lv.sambo.say("p_mech_01", 1.6)


# ---------------------------------------------------------------------------------------------- Sambo

## Sambo, his rope and his noose, then his head on its own: in the basket talking to the stream; the noose over his head; up on the rail; off; the snap; the head on the rope throwing its fit;
## the remote; then the legs, the drop, the scuttle over to the mech, the climb, the seat
func _sambo(dt: float) -> void:
	var S := lv.sambo
	var B := S.body
	var bp := lv.basket.pos
	var cam_side := Vector3(bp.x + 0.9, bp.y + 1.6, bp.z - 0.4)
	if t < T_TAUT:
		var q := _pose_at(t)
		S.pos = q.at
		S.yaw = q.yaw
		B.global_transform = q.xf()
		B.speed = q.speed
		B.lean = q.lean
		B.talking = S.talking()
		B.look_on = true
		B.look_target = cam_side
		if t > T_TAKE + 0.2 and t < T_SHOW + 0.3:      # (at the knot he is untying)
			B.look_target = _noose_tie() + Vector3(0.0, -0.1, 0.0)
		B.gesture = &""
		if t < T_TAKE - 0.4:      # pointing at the stream now and then while he talks to it
			B.gesture = &"point" if fmod(t, 4.0) > 2.6 else &""
			B.point_at = cam_side
		_limbs(B, q)
		B.update(dt)
		_head_at = q.neck()
		return
	B.lean = 0.0
	B.hand_l_w = 0.0
	B.hand_r_w = 0.0
	B.foot_l_w = 0.0
	B.foot_r_w = 0.0
	if t < T_SNAP:      # the hold: the whole man on the rope, limp. The jolt swings his legs down under him, the rope gives and springs back, then he is still but for a slow turn on it
		var u := t - T_TAUT
		var hang := _rope_end(dt, 1.4)
		hang.y -= _rope_give(u)
		var turn := 0.55 * (1.0 - exp(-u * 0.9)) + 0.04 * sin(u * 2.1)
		var hb := Basis(Vector3.BACK, _swing) * Basis(Vector3.UP, _hang_yaw + turn)      # (along the rope)
		var k := 1.0 - pow(1.0 - seg(u, 0.0, 0.3), 3.0)
		B.global_transform = Transform3D(Basis(Quaternion(_fall_b.orthonormalized()).slerp(Quaternion(hb.orthonormalized()), k)), B.global_position)
		# (user, 2026-11-22: "his head needs to be tilted down like a proper hanging"): chin dropped onto his chest, lolled over to his right, away from the knot under his left ear
		B.head_droop = Vector2(0.62, 0.32) * k
		B.speed = 0.0
		B.talking = false
		B.gesture = &""
		B.look_on = false
		B.update(dt)
		B.global_position += hang - B.head_xf() * R2      # (he hangs from the rope's end on the noose, wherever his head bone has turned it)
		_head_at = B.global_transform * Vector3(0.0, HeadLegs.HIP_Y, 0.0)
		return
	# after the snap: the head on the rope, a pendulum about the anchor, then its legs and the drop
	if t < T_DROP:
		var hang := _rope_end(dt, 0.5)      # (where the rope ends: R2 on the noose)
		if t < T_SNAP + 0.8:      # (the rope springs up as the weight comes off it)
			hang.y += 0.14 * sin((t - T_SNAP) * 12.0) * exp(-(t - T_SNAP) * 5.0)
		# turned and swinging as before, and lolled over away from the knot (its side up, as a head hangs from a noose)
		_place_head(hang, PI / 2.0 + _swing * 0.6 + sin(t * 1.3) * 0.15, Vector3(0.0, 0.0, _swing + 0.42))
		# the fit: the little alien thrashes in the hatch while he shouts; he looks up at the camera (the stream)
		var fit := t > T_FIT and t < T_PRESS + 0.6
		B.talking = S.talking()
		B.look_on = true
		var jit := Vector3(sin(t * 23.0), sin(t * 17.0) * 0.5, cos(t * 19.0)) * (0.6 if fit and B.talking else 0.1)
		B.look_target = (_over_rail() if t > T_FIT - 0.4 else cam_side) + jit      # (up into the stream camera, over the rail once the shot is on it)
		B.update(dt)
		B.global_position += hang - B.head_xf() * R2      # (the head hangs from the rope's end, wherever its bone has turned it)
		_head_at = B.global_transform * Vector3(0.0, HeadLegs.HIP_Y, 0.0)
		# the remote: up out of the hatch in his hand, the big red button pressed
		_remote.visible = t > T_REMOTE and t < T_SKY + 0.1
		if _remote.visible:
			var up := ease_(seg(t, T_REMOTE, T_REMOTE + 0.6))
			var m := B.mouth_world() + Vector3(0.1, 0.02 + 0.1 * up, 0.04)
			_remote.global_transform = Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, -0.5), m)
			var press := seg(t, T_PRESS - 0.1, T_PRESS) - seg(t, T_PRESS + 0.3, T_PRESS + 0.5)
			_button.position.y = 0.017 - 0.008 * press
		# the legs come out of the stump
		legs.out = ease_(seg(t, T_LEGS, T_LEGS + 1.0))
		legs.brace = 0.0
		legs.stride = 0.6 * legs.out
		legs.step += dt * 2.0 * legs.out
		legs.pose()
		return
	# the drop: off the rope, down to the slab, landing braced on the legs
	var land := Vector3(ANCHOR.x, PalaceSite.ly(PalaceSite.NF), ANCHOR.z)
	var stand_off := Vector3(0.0, HeadLegs.STAND + 0.02, 0.0)
	var mech := lv.mech
	if t < T_SCUTTLE:
		if _crossed(T_DROP):      # the legs cut it loose at the knot
			_drop_from = _head_at
			Game.fx.sparks(B.head_xf() * R1, 10, 2.5, Vector3.UP, 0xffffff)
		var u := seg(t, T_DROP, T_SCUTTLE - 0.25)
		_head_at = _drop_from.lerp(land + stand_off, u * u)
		_place_head(_head_at, PI / 2.0 + 0.6 * (1.0 - u), Vector3.ZERO)
		legs.out = 1.0
		legs.brace = 1.0 - seg(t, T_SCUTTLE - 0.25, T_SCUTTLE)
		legs.stride = 0.0
		legs.pose()
		if _crossed(T_SCUTTLE - 0.25):
			Game.fx.dust(land, 10, 1.5)
			Game.fx.sparks(land, 8, 3.0, Vector3.UP, 0xffffff)
		B.look_on = false
		B.update(dt)
		return
	# the crawl (user, 2026-11-19: "the animation is very sped up and poor, he runs right through some debri": it ran 14 m in 2.5 s at seven steps a second, in a straight
	# line across a petal of the pod and through the pod's base). Now it walks CRAWL, the way round: off past the suit, in between two petals, up the side of the pod's base,
	# over the mech's right foot, shin, hip and cannon arm to its collar. Its steps go with the distance it covers (HeadLegs.SWING)
	if t < T_SEAT:
		var s := _crawl_s()
		if _crossed(T_SCUTTLE):
			_crawl_yaw = PI / 2.0      # (as it landed)
			_crawl_pitch = 0.0
			_crawl_prev = 0.0
		var pd: Array = _crawl_at(s)
		var p: Vector3 = pd[0]
		var d: Vector3 = pd[1]
		var hz := Vector2(d.x, d.z).length()
		var k := 1.0 - exp(-dt * 10.0)
		if _crossed(T_CUT) or _crossed(T_CLIMB):      # (a cut skips ground: no burst of steps, and he is already turned the way he goes)
			_crawl_prev = s
			k = 1.0
		if absf(d.y) > 0.55:      # up a face: turned into it (toward the mech), nose up, its legs on it
			_crawl_yaw = lerp_angle(_crawl_yaw, atan2(SamboMech.POD_AT.x - p.x, SamboMech.POD_AT.z - p.z), k)
			_crawl_pitch = lerpf(_crawl_pitch, asin(clampf(d.y, -1.0, 1.0)), k)
		else:
			if hz > 0.2:
				_crawl_yaw = lerp_angle(_crawl_yaw, atan2(d.x, d.z), k)
			_crawl_pitch = lerpf(_crawl_pitch, atan2(d.y, maxf(hz, 0.001)), k)
		var v := clampf((s - _crawl_prev) / maxf(dt, 1e-4), 0.0, 3.0)
		_crawl_prev = s
		legs.out = 1.0
		legs.brace = 0.0
		legs.stride = clampf(v / 1.0, 0.0, 1.0)
		legs.step += dt * v / (4.0 * HeadLegs.SWING)
		legs.pose()
		_head_at = p + Vector3(0.0, 0.012 * absf(sin(legs.step * TAU)), 0.0)      # (a little bob with each step)
		_place_head(_head_at, _crawl_yaw, Vector3(-_crawl_pitch, 0.0, 0.0))
		B.talking = S.talking()
		B.look_on = true      # (the little alien looks where it is going, so the head does too)
		B.look_target = _head_at + d * 3.0 + Vector3(0.0, 0.3, 0.0)
		B.update(dt)
		return
	if mech.head == null:
		mech.seat_head(B, legs)
	var su := ease_(seg(t, T_SEAT, T_SEAT + 0.5))
	var from_xf := Transform3D(Basis(Vector3.UP, mech.yaw), _head_at - Vector3(0.0, HeadLegs.HIP_Y, 0.0))
	mech.head_to_socket(su, from_xf)
	legs.tuck = su
	legs.stride = 0.0
	legs.pose()
	B.look_on = true
	B.look_target = Game.camera.global_position
	B.talking = S.talking()
	B.update(dt)


## How far the rope has stretched under him, u s after it went taut (m, down): it gives, springs back and bounces him a few times, the bounce carrying on into the still shot
## (user, 2026-11-22: "more of a bounce style swing for the hang like we're hanging with him"; it was gone within 0.4 s, before the cut). The hold's camera rides it too.
static func _rope_give(u: float) -> float:
	return 0.0 if u < 0.0 else 0.45 * sin(u * 7.0) * exp(-u * 1.9)


## The rope's end (R2 on the noose) this frame: a damped pendulum about the anchor, swinging in x (z stays where it was when the rope went taut)
func _rope_end(dt: float, damp: float) -> Vector3:
	var g := 9.8 / _rope_len
	_swing_v += (-g * sin(_swing) - damp * _swing_v) * dt
	_swing += _swing_v * dt
	return ANCHOR + Vector3(sin(_swing) * _rope_len, -cos(_swing) * _rope_len, _hang_z)


## Where he stands (his feet) and how he is turned before the rope goes taut: a pure function of the clock, so start() can check where the fall reaches the rope's length
class Pose:
	var at := Vector3.ZERO
	var yaw := 0.0
	var pitch := 0.0           # < 0 tipped over backward
	var roll := 0.0
	var lean := 0.0
	var speed := 0.0

	func xf() -> Transform3D:
		return Transform3D(Basis.from_euler(Vector3(pitch, yaw, roll)), at)

	func neck() -> Vector3:
		return xf() * Vector3(0.0, HeadLegs.HIP_Y, 0.0)


## The rails he climbs, from the basket (it holds still at the top until T_BASKET): the west side's line, its floor, the middle of the side
func _rails() -> Vector3:
	var bp := lv.basket.pos
	return Vector3(bp.x - 1.7, bp.y, bp.z + 0.1)


func _pose_at(tt: float) -> Pose:
	var q := Pose.new()
	var r := _rails()
	var rx := r.x
	var y0 := r.y
	var z0 := r.z
	q.at = Vector3(rx + 0.55, y0, z0)
	q.yaw = PI / 2.0
	# the noose: round to the rail where it is tied off, a step back to it, bent over it untying it; round again to the stream with it
	q.yaw += PI * ease_(seg(tt, T_TAKE, T_TAKE + 0.55)) - PI * ease_(seg(tt, T_SHOW, T_SHOW + 0.55))
	var back := ease_(seg(tt, T_TAKE + 0.2, T_UNTIE - 0.1)) * (1.0 - ease_(seg(tt, T_SHOW + 0.1, T_SHOW + 0.6)))
	q.at = q.at.lerp(Vector3(rx + 0.4, y0, z0 + 0.12), back)
	q.lean = 0.3 * ease_(seg(tt, T_TAKE + 0.35, T_UNTIE)) * (1.0 - ease_(seg(tt, T_UNTIE + 0.2, T_UNTIE + 0.6)))
	if (tt > T_TAKE + 0.1 and tt < T_UNTIE - 0.15) or (tt > T_SHOW + 0.1 and tt < T_SHOW + 0.55):
		q.speed = 0.4
	# turns round (left) to the rail and steps up to it; bends to it
	q.yaw += PI * ease_(seg(tt, T_RAIL, T_RAIL + 0.55))
	q.at = q.at.lerp(Vector3(rx + 0.42, y0, z0), ease_(seg(tt, T_RAIL + 0.35, T_GRAB)))
	if tt > T_RAIL and tt < T_GRAB - 0.05:
		q.speed = 0.5
	q.lean += 0.45 * ease_(seg(tt, T_GRAB, T_GRAB + 0.4))
	# up onto the middle rail, crouched over the top one
	var e := ease_(seg(tt, T_UP1, T_UP1 + 0.8))
	q.at = q.at.lerp(Vector3(rx + 0.14, y0 + 0.27, z0), e)
	q.lean += 0.25 * e
	# up onto the top rail into a crouch, then standing on it, wobbling
	e = ease_(seg(tt, T_UP2 + 0.3, T_STAND))
	q.at = q.at.lerp(Vector3(rx + 0.03, y0 + 0.75, z0), e)
	q.lean += 0.1 * e
	e = ease_(seg(tt, T_STAND, T_STAND + 0.8))
	q.at = q.at.lerp(Vector3(rx + 0.03, y0 + 1.1, z0), e)
	q.lean *= 1.0 - 0.95 * e
	q.roll = sin(tt * 2.3) * 0.045 * seg(tt, T_STAND, T_STAND + 0.5) + sin(tt * 5.1) * 0.012 * seg(tt, T_STAND, T_STAND + 0.5)
	# along the rail (facing +Z, his feet one before the other), the right foot steps past, round to the stream (+X)
	q.yaw += PI / 2.0 * ease_(seg(tt, T_TURN, T_TURN + 0.4)) + PI / 2.0 * ease_(seg(tt, T_TURN + 0.5, T_TURN + 0.9))
	q.at.z += 0.24 * ease_(seg(tt, T_TURN + 0.4, T_TURN + 0.7))
	q.lean += 0.14 * (_jab(tt, 0) + _jab(tt, 1) + _jab(tt, 2))      # (into each jab)
	if tt < T_JUMP:
		return q
	# off backward: tips about his feet, then falls out over the slab, still turning over
	var u := tt - T_JUMP
	var feet := q.at
	q.roll *= maxf(0.0, 1.0 - u * 3.0)
	q.lean = lerpf(q.lean, -0.25, ease_(seg(u, 0.0, 0.3)))
	if u < 0.45:
		q.pitch = -0.08 - 0.9 * pow(u / 0.45, 2.0)
	else:
		var s := u - 0.45
		q.at = feet + Vector3(-1.5 * s, -0.4 * s - 4.9 * s * s, 0.0)
		q.pitch = -0.98 - 1.7 * s
	return q


## Jab i of "Like. Comment. Subscribe." at time tt: 0 .. 1 (out fast on the word, back after; the last one stays out)
func _jab(tt: float, i: int) -> float:
	var o: float = T_LINE2 + JABS[i]
	var k := ease_(seg(tt, o - 0.12, o + 0.04))
	if i < JABS.size() - 1:
		k *= 1.0 - ease_(seg(tt, o + 0.42, o + 0.75))
	return k


## His hands and feet: on the rope, the rails, out for balance, flailing as he falls (SamboBody's IK points, world)
func _limbs(B: SamboBody, q: Pose) -> void:
	var r := _rails()
	var rx := r.x
	var z0 := r.z
	var top_y := r.y + 1.1 + 0.035 + 0.075      # an ankle over the top rail
	var mid_y := r.y + 0.55 + 0.025 + 0.075
	var X := q.xf()
	B.hand_l_w = 0.0
	B.hand_r_w = 0.0
	B.foot_l_w = 0.0
	B.foot_r_w = 0.0
	# the noose (user, 2026-11-20: "the rope appears out of thin air, it should already be there and he properly wraps it round his neck"): both hands to where it is tied
	# on the rail; then on the ring's sides as it comes off, is held up to the stream, goes up over his head and down onto his neck; the left hand pulls the knot up snug by his
	# ear, the right lets go
	var xn := _noose_xf(B, X)
	var tie := _noose_tie()
	var ring_l := xn * Vector3(NECK_A.x, 0.0, 0.0)
	var ring_r := xn * Vector3(-NECK_A.x, 0.0, 0.0)
	var on_tie := ease_(seg(t, T_TAKE + 0.35, T_UNTIE - 0.1)) * (1.0 - seg(t, T_UNTIE, T_UNTIE + 0.25))
	var on_ring := seg(t, T_UNTIE, T_UNTIE + 0.25)
	var held := ease_(seg(t, T_TAKE + 0.35, T_UNTIE - 0.1)) * (1.0 - ease_(seg(t, T_NOOSE + 1.0, T_NOOSE + 1.4)))
	if held > 0.0:
		var hl := (tie + Vector3(0.0, 0.02, 0.07)).lerp(ring_l, on_ring)
		var hr := (tie + Vector3(0.0, 0.02, -0.07)).lerp(ring_r, on_ring)
		if on_tie > 0.0 and on_ring < 1.0:      # (working the knot loose)
			hl += Vector3(0.0, 0.02 * sin(t * 19.0), 0.0) * (1.0 - on_ring)
			hr += Vector3(0.0, 0.02 * sin(t * 17.0 + 1.0), 0.0) * (1.0 - on_ring)
		var kk := Vector3(NECK_A.x * cos(KNOT), 0.0, NECK_A.y * sin(KNOT))
		var up := (R1 - (NECK_C + kk)).normalized()
		var pull := ease_(seg(t, T_NOOSE + 0.7, T_NOOSE + 1.0))
		hl = hl.lerp(xn * (kk + up * lerpf(0.05, 0.13, ease_(seg(t, T_NOOSE + 0.75, T_NOOSE + 0.95)))), pull)
		B.hand_l = hl
		B.hand_r = hr
		B.hand_l_w = held
		B.hand_r_w = held * (1.0 - ease_(seg(t, T_NOOSE + 0.7, T_NOOSE + 1.0)))
	if t < T_GRAB:
		return
	var arc := func(a: Vector3, b: Vector3, k: float, h: float) -> Vector3:
		var ek := ease_(k)
		return a.lerp(b, ek) + Vector3(0.0, h * sin(PI * k), 0.0)
	# hands: on the top rail; onto the rope as he rises onto it; then out for balance
	var rope_dir := (ANCHOR - q.neck()).normalized()
	var hl := Vector3(rx, r.y + 1.14, z0 + 0.22)
	var hr := Vector3(rx, r.y + 1.14, z0 - 0.22)
	var to_rope := ease_(seg(t, T_UP2 + 0.25, T_UP2 + 0.6))
	hl = hl.lerp(q.neck() + rope_dir * 0.32, to_rope)
	hr = hr.lerp(q.neck() + rope_dir * 0.5, to_rope)
	hr = hr.lerp(X * Vector3(-0.8, 1.42, 0.12), ease_(seg(t, T_STAND + 0.2, T_STAND + 0.7)))
	hl = hl.lerp(X * Vector3(0.8, 1.42, 0.12), ease_(seg(t, T_TURN + 0.5, T_TURN + 0.9)))
	# "Like. Comment. Subscribe.": the hands come in, cocked at his chest, and jab at the stream on each word, the right, the left, then both (held as he goes over)
	var cock := ease_(seg(t, T_LINE2 - 0.45, T_LINE2 - 0.1))
	hl = hl.lerp(X * Vector3(0.2, 1.24, 0.24), cock)
	hr = hr.lerp(X * Vector3(-0.2, 1.24, 0.24), cock)
	var cam := _rails() + Vector3(2.45, 1.62, -0.52)      # (the stream camera on Prog's shoulder: cam_pov in _camera_shot)
	var reach := func(side: float) -> Vector3:      # (at the lens but angled out to its own side and up: straight down the lens the arm foreshortens to nothing)
		var sh := X * Vector3(0.29 * side, 1.39, 0.0)
		var aim := (cam - sh).normalized() + X.basis.x.normalized() * side * 0.55 + Vector3.UP * 0.22
		return sh + aim.normalized() * 0.55
	hr = hr.lerp(reach.call(-1.0), _jab(t, 0) + _jab(t, 2))
	hl = hl.lerp(reach.call(1.0), _jab(t, 1) + _jab(t, 2))
	B.hand_l = hl
	B.hand_r = hr
	B.hand_l_w = ease_(seg(t, T_GRAB, T_GRAB + 0.35))
	B.hand_r_w = B.hand_l_w
	# feet: planted by the rail, then up rung by rung; on the top rail through the turn (the right one steps past the left)
	var gl := Vector3(rx + 0.45, r.y + 0.09, z0 + 0.12)
	var gr := Vector3(rx + 0.45, r.y + 0.09, z0 - 0.12)
	var fl: Vector3 = arc.call(gl, Vector3(rx + 0.07, mid_y, z0 + 0.12), seg(t, T_UP1 + 0.4, T_UP1 + 0.9), 0.1)
	fl = arc.call(fl, Vector3(rx + 0.03, top_y, z0 + 0.12), seg(t, T_UP2 + 0.5, T_UP2 + 0.85), 0.1)
	var fr: Vector3 = arc.call(gr, Vector3(rx + 0.07, mid_y, z0 - 0.12), seg(t, T_GRAB + 0.3, T_UP1), 0.12)
	fr = arc.call(fr, Vector3(rx + 0.03, top_y, z0 - 0.12), seg(t, T_UP2, T_UP2 + 0.35), 0.12)
	fr = arc.call(fr, Vector3(rx + 0.03, top_y, z0 + 0.36), seg(t, T_TURN + 0.4, T_TURN + 0.7), 0.08)
	B.foot_l = fl
	B.foot_r = fr
	B.foot_l_w = 1.0
	B.foot_r_w = 1.0
	if t < T_JUMP:
		return
	# falling: the arms flail over his head, the feet leave the rail and kick
	var u := t - T_JUMP
	var fk := seg(u, 0.1, 0.4)
	B.hand_l = B.hand_l.lerp(X * Vector3(0.38 + 0.12 * sin(t * 13.0), 1.95 + 0.1 * sin(t * 11.0), 0.15 + 0.12 * cos(t * 9.0)), fk)
	B.hand_r = B.hand_r.lerp(X * Vector3(-0.38 - 0.12 * sin(t * 12.0 + 1.0), 1.95 + 0.1 * cos(t * 10.0), 0.15 + 0.12 * sin(t * 8.0)), fk)
	var lose := seg(u, 0.3, 0.45)
	B.foot_l = fl.lerp(X * Vector3(0.14, 0.3 + 0.14 * sin(t * 15.0), 0.3), lose)
	B.foot_r = fr.lerp(X * Vector3(-0.14, 0.3 + 0.14 * sin(t * 15.0 + PI), 0.3), lose)
	B.hand_l_w = 1.0
	B.hand_r_w = 1.0


## The crawl's way (its neck stump, 0.26 m off what it walks on), from where the pod comes down (SamboMech.POD_AT; the pod lands turned 0.4): on the slab from the
## landing, past the suit, between the south and the east petals; up the side of the pod's base; the mech's right foot, the outside of its shin and thigh, the cannon arm's outer face and
## top, up the front of the shoulder pad (it overhangs the cannon with no room under it), over its top to the collar (measured off the parts' bounds, the pod down)
const CRAWL: Array[Vector3] = [
	Vector3(8.9, 0.26, -9.1), Vector3(5.6, 0.26, -7.0), Vector3(2.7, 0.26, -4.4), Vector3(2.25, 0.26, -2.65),
	Vector3(2.05, 0.85, -2.45), Vector3(1.5, 1.27, -1.8), Vector3(1.2, 1.27, -1.1), Vector3(1.62, 1.6, -0.7), Vector3(1.5, 2.45, -0.7),
	Vector3(2.05, 3.2, -0.9), Vector3(1.4, 3.96, -1.5), Vector3(1.4, 4.5, -1.68), Vector3(1.2, 5.13, -1.1), Vector3(0.6, 5.4, -0.4)]
const CRAWL_FLOOR := 4                # the points from the landing to here are on the slab
var _crawl_yaw := 0.0
var _crawl_pitch := 0.0
var _crawl_prev := 0.0


func _crawl_pts() -> PackedVector3Array:
	var pts := PackedVector3Array([Vector3(ANCHOR.x, PalaceSite.ly(PalaceSite.NF) + HeadLegs.STAND + 0.02, ANCHOR.z)])
	for c: Vector3 in CRAWL:
		pts.append(SamboMech.POD_AT + c)
	return pts


## [point, direction] at s metres along the crawl
func _crawl_at(s: float) -> Array:
	var pts := _crawl_pts()
	for i in pts.size() - 1:
		var L := pts[i].distance_to(pts[i + 1])
		if s <= L or i == pts.size() - 2:
			var d := (pts[i + 1] - pts[i]) / maxf(L, 1e-4)
			return [pts[i] + d * clampf(s, 0.0, L), d]
		s -= L
	return [pts[pts.size() - 1], Vector3.FORWARD]


## How far along the crawl the head is now: the slab's stretch in two shots (a cut skips the middle), then the climb
func _crawl_s() -> float:
	var pts := _crawl_pts()
	var floor_l := 0.0
	var all_l := 0.0
	for i in pts.size() - 1:
		var L := pts[i].distance_to(pts[i + 1])
		if i < CRAWL_FLOOR:
			floor_l += L
		all_l += L
	var run := func(a: float, b: float, s0: float, s1: float) -> float:      # s0..s1 over a..b at a steady pace, getting going in its first 0.4 s
		var tau := clampf(t - a, 0.0, b - a)
		var v := (s1 - s0) / (b - a - 0.2)
		return s0 + (v * tau * tau / 0.8 if tau < 0.4 else v * (tau - 0.2))
	if t < T_CUT:      # off from where he landed
		return run.call(T_SCUTTLE, T_CUT, 0.0, 2.7)
	if t < T_CLIMB:      # the last of the slab, in between the petals, up the pod's base and onto the foot
		return lerpf(floor_l - 2.0, floor_l + 1.4, seg(t, T_CUT, T_CLIMB))
	return lerpf(all_l - 3.2, all_l, seg(t, T_CLIMB, T_SEAT))      # up over the shoulder pad into the collar


## The head on its own, its neck stump at `at`: the SamboBody is placed so its rest neck lands there, turned to `yaw`, tilted by `tilt` (radians about x, y, z)
func _place_head(at: Vector3, yaw: float, tilt: Vector3) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis.from_euler(tilt)
	lv.sambo.body.global_transform = Transform3D(b, at - b * Vector3(0.0, HeadLegs.HIP_Y, 0.0))


# ---------------------------------------------------------------------------------------------- the suit's body

## The body that came off falls to the slab, turning over, and lies there (it stays for the fight)
func _suit(dt: float) -> void:
	if t < T_SNAP or not corpse.visible:
		return
	var floor_y := PalaceSite.ly(PalaceSite.NF)
	if not _body_down:
		_body_v.y -= 9.8 * dt
		_body_p += _body_v * dt
		var b := corpse.global_transform.basis.rotated(Vector3.RIGHT, _body_spin.x * dt).rotated(Vector3.UP, _body_spin.y * dt).rotated(Vector3.FORWARD, _body_spin.z * dt)
		corpse.global_transform = Transform3D(b.orthonormalized(), _body_p)
		if _body_p.y <= floor_y + 0.25:
			_body_down = true
			_lay_suit(floor_y)
			Game.fx.dust(Vector3(_body_p.x, floor_y, _body_p.z), 18, 2.0)
			Game.fx.shake = maxf(Game.fx.shake, 0.25)
			_boom_snd.pitch_scale = 2.2
			_boom_snd.play()
	corpse.speed = 0.0
	corpse.update(dt)


func _lay_suit(floor_y: float) -> void:
	_body_p.y = floor_y + 0.18
	corpse.global_transform = Transform3D(Basis(Vector3.UP, 2.4) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.FORWARD, 0.2), Vector3(_body_p.x, _body_p.y, _body_p.z))


# ---------------------------------------------------------------------------------------------- the pod and the mech

func _pod(_dt: float) -> void:
	var mech := lv.mech
	if t < T_SKY:
		return
	if t < T_IMPACT:
		var u := seg(t, T_SKY, T_IMPACT)
		mech.pod_fall(u * u)
		return
	mech.pod_fall(1.0)
	mech.pod_open(seg(t, T_OPEN, T_OPEN + 1.8))
	var dome := mech.P_.get("dome") as Node3D
	if dome != null:      # open over the empty socket until the head is in, then down
		var rest: Transform3D = mech.R_["dome"]
		var open := 1.0 - ease_(seg(t, T_SEAT + 0.4, T_SEAT + 1.0))
		dome.transform = Transform3D(rest.basis * Basis(Vector3.RIGHT, -deg_to_rad(70.0) * open), rest.origin)
	mech._set_power(ease_(seg(t, T_POWER, T_POWER + 1.6)) * (0.7 + 0.3 * sin(t * 30.0) if t < T_POWER + 1.0 else 1.0))
	if t >= T_STEP:      # out of the pod and onto the slab, stomping
		var u := ease_(seg(t, T_STEP, T_STEP + 3.0))
		var from := Vector3(SamboMech.POD_AT.x, SamboMech.POD_AT.y + 0.3, SamboMech.POD_AT.z)
		var p := from.lerp(SamboMech.START, u)
		var before := Vector2(mech.x, mech.z)
		mech.x = p.x
		mech.z = p.z
		mech.y = lerpf(from.y, SamboMech.START.y, u)
		mech.yaw = lerp_angle(mech.yaw, PI, u)
		mech.speed = 2.0 if u < 1.0 else 0.0
		mech.step_ph += Vector2(mech.x, mech.z).distance_to(before) / 1.8
		mech.mode = &"idle"
	mech._pose(0.0)
	if mech.head != null and t >= T_SEAT + 0.5:
		mech.head_to_socket()


# ---------------------------------------------------------------------------------------------- Prog

## Prog: in the basket at the top, filming; at the end the basket comes down hard and he jumps out onto the slab
func _prog(dt: float) -> void:
	var P := Game.player
	var bp := lv.basket.pos
	if t >= T_BASKET:
		var u := seg(t, T_BASKET, T_BASKET + 1.0)
		var y := lerpf(TOP_Y, PalaceSite.ly(PalaceSite.NF), u * u)
		lv.basket.move_to(Vector3(bp.x, y, bp.z))
		if _crossed(T_BASKET + 1.0):
			Game.fx.shake = maxf(Game.fx.shake, 0.5)
			lv.basket.set_gate(true)
	if t < T_PROG:
		P.x = lv.basket.pos.x + 0.55
		P.z = lv.basket.pos.z - 0.35
		P.y = lv.basket.pos.y
		P.yaw = -PI / 2.0
	else:
		var u := ease_(seg(t, T_PROG, T_PROG + 0.6))
		P.x = lerpf(lv.basket.pos.x + 0.55, 176.6, u)
		P.z = lerpf(lv.basket.pos.z - 0.35, 202.4, u)
		P.y = PalaceSite.ly(PalaceSite.NF) + sin(u * PI) * 0.8
		P.yaw = lerp_angle(-PI / 2.0, -2.4, u)
	P.vx = 0.0
	P.vz = 0.0
	P.vy = 0.0


func pose_player(an: Animator) -> void:
	an.actor.visible = not _pov


# ---------------------------------------------------------------------------------------------- the camera

## The crawl, cut up. User, 2026-11-20, first: "still weak because it doesn't use dynamic cinematic camera angles, it's just a long shot dragging on and on" (three long shots then,
## 11.6 s); then, on the eight-shot version that followed: "still too much time of him crawling to it, not that it needs to be faster but less camera time to get there; I don't like
## the tracking shots of him crawling, I like the movie cinematic angles". Now three set-ups that hold still while he crosses them, the ground between them skipped at the cuts (5.3 s
## from his landing to the collar), and the seat:
##   1 AWAY    low on the slab behind where he landed: the little head scuttling off toward the mech standing in its pod
##   2 GAP     low out by the petals: in between them, up the pod's base, onto the mech's foot
##   3 COLLAR  over the shoulder, looking down: up over the pad and into the collar
##   4 SEAT    close on the collar: down into the socket, the legs fold away
func _crawl_shot(_dt: float) -> void:
	var fy := PalaceSite.ly(PalaceSite.NF)
	var h := _head_at
	var m := lv.mech
	var m_fwd := Vector3(sin(m.yaw), 0.0, cos(m.yaw))
	var m_right := Vector3(-cos(m.yaw), 0.0, sin(m.yaw))      # (the side it climbs: east)
	var sock := m.socket_xf().origin
	var pts := _crawl_pts()
	if t < T_CUT:      # 1 AWAY
		var land := pts[0]
		var to_pod := Vector3(SamboMech.POD_AT.x - land.x, 0.0, SamboMech.POD_AT.z - land.z).normalized()
		var cam := Vector3(land.x, fy + 0.24, land.z) - to_pod * 1.5 - Vector3(-to_pod.z, 0.0, to_pod.x) * 1.0      # (north of his line: the core and the basket both out of the frame)
		shot(cam, SamboMech.POD_AT + Vector3(1.6, 1.9, -1.4), 40.0)
		_light(cam + Vector3(0.0, 2.6, 0.0), h, 3.5, 34.0, 8.0)
	elif t < T_CLIMB:      # 2 GAP
		var cam := Vector3(171.7, fy + 0.4, 205.3)
		shot(cam, Vector3(168.2, fy + 0.8, 208.0), 36.0)
		_light(Vector3(170.2, fy + 4.5, 205.8), h, 4.0, 32.0, 10.0)
	elif t < T_SEAT:      # 3 COLLAR
		var cam := sock + Vector3(0.0, 1.5, 0.0) + m_right * 1.0 + m_fwd * 0.55
		shot(cam, (pts[12] + pts[14]) * 0.5, 50.0)
		_light(cam + Vector3(0.0, 1.5, 0.0), h, 3.5, 34.0, 8.0)
	else:      # 4 SEAT
		var cam := sock + m_fwd * 1.6 + m_right * 0.75 + Vector3(0.0, 0.35, 0.0)
		shot(cam, sock + Vector3(0.0, 0.22, 0.0), 42.0)
		_light(cam + Vector3(0.0, 1.8, 0.0), sock, 4.0 * (1.0 - seg(t, T_SEAT + 0.4, T_POWER)), 30.0, 8.0)


## The stream camera once Sambo has gone over: Prog at the basket's gate rail (its west side, the head's side), the camera held out past it
func _over_rail() -> Vector3:
	var bp := lv.basket.pos
	return Vector3(bp.x - 1.95, bp.y + 1.2, bp.z - 0.3)


## The key light for this frame's shot: from `from` onto `at` (a shot that sets none leaves it off)
func _light(from: Vector3, at: Vector3, energy: float, angle: float, reach: float) -> void:
	_key_e = energy
	_key.spot_angle = angle
	_key.spot_range = reach
	if from.distance_to(at) > 0.01:
		_key.global_transform = Transform3D(Basis.looking_at(at - from, Vector3.UP if absf((at - from).normalized().y) < 0.98 else Vector3.FORWARD), from)


func _camera(dt: float) -> void:
	_key_e = 0.0
	_camera_shot(dt)
	_key.light_energy = _key_e
	_key.visible = _key_e > 0.0


func _camera_shot(dt: float) -> void:
	var bp := lv.basket.pos
	var C := lv.chat
	var cam_pov := Vector3(bp.x + 0.75, bp.y + 1.62, bp.z - 0.42)      # the stream camera on his shoulder
	var pov := (t < T_JUMP + 0.2) or (t >= T_FIT - 0.4 and t < T_PRESS - 0.3)
	if pov != _pov:
		_pov = pov
		C.pov(pov)
	_shake = _shake.lerp(Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * CAM_SHAKE, 1.0 - exp(-dt * 6.0))
	var lamp := cam_pov + Vector3(0.0, 0.12, 0.0)      # (the stream camera's light)
	camera.up = Vector3.ZERO      # (level; the hold banks it)
	if t < T_JUMP + 0.2:      # STREAM: Sambo in the basket, the city behind him; up the rail; pushing in on the countdown
		var B := lv.sambo.body
		var face := B.head_world() + Vector3(0.0, 0.05, 0.0)
		var climbing := seg(t, T_RAIL, T_GRAB) * (1.0 - seg(t, T_STAND, T_TURN))
		var look := face.lerp(B.global_position + Vector3(0.0, 0.9, 0.0), 0.45 * climbing)
		var fov := lerpf(55.0, 48.0, ease_(seg(t, 0.0, 9.0)))
		fov = lerpf(fov, 38.0, ease_(seg(t, T_LINE2 - 0.5, T_JUMP)))
		shot(cam_pov + _shake, look + _shake * 4.0, fov)
		_light(lamp, face, 0.9, 30.0, 8.0)
	elif t < T_TAUT + HOLD_CUT:      # SIDE: off the rail backward, falling; the rope goes taut
		var at := _head_at.lerp(Vector3(_head_at.x, 45.0, _head_at.z), seg(t, T_TAUT - 0.3, T_TAUT + 0.3))
		shot(Vector3(178.9, 46.2, 205.0), at.lerp(Vector3(178.0, 46.2, 201.3), 0.3), 50.0)
		_light(lamp + (_head_at - lamp).normalized() * 0.6, _head_at, 5.0, 22.0, 14.0)
	elif t < T_LAND - 0.2:      # HOLD: a hard cut, just after the jolt, to the whole man hanging; the suit drops out of the bottom of the frame and leaves the head
		# (user, 2026-11-22: "more of a bounce style swing for the hang like we're hanging with him"; it was a locked shot.) The camera rides the rope as if it hung from the jib beside him:
		# it bounces on the rope's give a beat after he does, swings with his pendulum about the anchor and banks with it, and keeps a slow sway once the bounce has died
		var u := t - T_TAUT
		var give := _rope_give(u - 0.07) * 0.8
		var uc := maxf(0.0, u - HOLD_CUT)      # (its own swing is kicked off by the cut: his pendulum on its own is only a few degrees)
		var sway := _swing * 0.75 + 0.09 * sin(uc * 3.4) * exp(-uc * 0.9)
		var rb := Basis(Vector3.BACK, sway)
		shot(ANCHOR + rb * (HOLD_CAM - ANCHOR) + Vector3(0.0, -give, 0.0), ANCHOR + rb * (HOLD_AT - ANCHOR) + Vector3(0.0, -give * 0.85, 0.0), HOLD_FOV)
		camera.up = rb * Vector3.UP
		_light(HOLD_CAM + Vector3(0.4, 1.6, 0.0), HOLD_AT + Vector3(0.0, -0.4, 0.0), 5.0, 24.0, 16.0)
	elif t < T_FIT - 0.4:      # LOW: the suit hits the slab, lit by the lamp over it
		var bpos := corpse.global_position
		var land := Vector3(176.5, 30.5, 201.7)      # (from the west-south-west: from the old spot the core's column stood between the camera and where it lands)
		shot(Vector3(172.3, 30.85, 199.3), bpos.lerp(land, 0.55) + Vector3(0.0, 0.45, 0.0), 54.0)
		_light(land + Vector3(-2.0, 7.0, -1.0), land, 6.0, 30.0, 14.0)
	elif t < T_PRESS - 0.3:      # STREAM: Prog out over the gate rail with it, down at the head on the rope, the little alien losing it, in the camera's light
		# (user, 2026-11-20: "it gets obscured by the building". From cam_pov, on the far side of the basket, the head hung just past the floor's far edge: the edge cut it off,
		# with the top slab's dark mass behind it. Over the rail on the head's side nothing is between them, and the slab far below is behind it.)
		var over := _over_rail()
		var h := _head_at + Vector3(0.0, 0.08, 0.0)
		var zoom := ease_(seg(t, T_FIT, T_READ3 + 4.0))
		shot(over + _shake * 1.5, h + _shake * 3.0, lerpf(29.0, 19.0, zoom))
		_light(over + Vector3(0.0, 0.12, 0.0), _head_at, 3.5, 18.0, 10.0)
	elif t < T_SPACE:      # CLOSE: the remote and the big red button
		var m := _remote.global_position
		shot(m + Vector3(0.5, 0.25, 0.55), m, 34.0)
		_light(lamp, m, 3.0, 16.0, 12.0)
	elif t < T_SKY:      # SPACE: Earth, the yacht, the pod
		var r: Array = space.pose(seg(t, T_SPACE, T_SKY))
		shot(r[0], r[1], 46.0)
	# (user, 2026-11-20: "when the mech lands in the cutscene it's behind a wall". These four shots were set before the core went up 6 m over the top slab with its formwork rig:
	# the fireball and the pod opening were shot from against or inside the core's walls and the impact past its corner. All four now stand north and east of the core, clear of it.)
	elif t < T_IMPACT + 0.15:      # the sky over the site: a fireball coming down, from low on the slab's east side
		var pp := lv.mech.pod.global_position
		shot(Vector3(175.5, 30.8, 207.0), pp + Vector3(0.0, 2.0, 0.0), 60.0)
	elif t < T_OPEN:      # the impact, wide, from the north-east corner: the city behind it
		shot(Vector3(177.5, 33.0, 216.5) + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), 0.0) * Game.fx.shake * 0.4, SamboMech.POD_AT + Vector3(0.0, 2.2, 0.0), 54.0)
	elif t < T_LEGS:      # the pod opens on the mech: low, in front of it, between the pod and the core
		shot(Vector3(163.2, 31.1, 205.9), SamboMech.POD_AT + Vector3(0.0, 3.2, 0.0), 56.0)
	elif t < T_DROP:      # the head on the rope grows legs
		shot(_head_at + Vector3(-1.6, 0.6, -1.9), _head_at, 38.0)
		_light(lamp, _head_at, 3.5, 14.0, 12.0)
	elif t < T_SCUTTLE:      # it drops: the camera rides down beside it and stops just over the slab, where it lands in the light
		var cam := _head_at + Vector3(-1.8, 0.5, -2.0)
		cam.y = maxf(cam.y, 30.9)
		shot(cam, _head_at + Vector3(0.0, 0.1, 0.0), 50.0)
		_light(_head_at + Vector3(-1.0, 5.0, -1.0), _head_at, 5.0, 26.0, 12.0)
	elif t < T_POWER:      # the crawl to the mech and into it
		_crawl_shot(dt)
	elif t < T_BASKET:      # it powers up and steps out, low and heroic (from the south-east, past the core's corner; it was inside the core)
		var mp := Vector3(lv.mech.x, lv.mech.y, lv.mech.z)
		shot(Vector3(176.2, 30.9, 199.2), mp + Vector3(0.0, 3.0, 0.0), 54.0)
	else:      # the basket comes down; Prog gets out
		var P := Game.player
		var pp := Vector3(P.x, P.y + 1.4, P.z)
		shot(Vector3(171.8, 31.6, 197.2), pp.lerp(Vector3(lv.mech.x, lv.mech.y + 3.0, lv.mech.z), 0.25), 52.0)


# ---------------------------------------------------------------------------------------------- the end of it

## Everything where the fight finds it (also what a skip jumps to)
func _finish() -> void:
	on = false
	if space.visible:
		space.shot(false)
	_pov = false
	lv.chat.pov(false)
	_quiet(false)
	camera.up = Vector3.ZERO
	_remote.visible = false
	_rope.visible = false
	_noose.visible = false
	_stub.visible = false
	_key.visible = false
	var B := lv.sambo.body
	B.lean = 0.0
	B.head_droop = Vector2.ZERO
	B.hand_l_w = 0.0
	B.hand_r_w = 0.0
	B.foot_l_w = 0.0
	B.foot_r_w = 0.0
	var mech := lv.mech
	mech.pod_fall(1.0)
	mech.pod_open(1.0)
	var dome := mech.P_.get("dome") as Node3D
	if dome != null:
		dome.transform = mech.R_["dome"]
	if mech.head == null:
		lv.sambo.body.split(&"head")
		mech.seat_head(lv.sambo.body, legs)
	legs.out = 1.0
	legs.tuck = 1.0
	legs.pose()
	mech.x = SamboMech.START.x
	mech.z = SamboMech.START.z
	mech.y = SamboMech.START.y
	mech.yaw = PI
	mech.speed = 0.0
	mech.mode = &"idle"
	mech._set_power(1.0)
	mech.head_to_socket()
	if not _body_down:
		corpse.visible = true
		corpse.split(&"body")
		_body_p = Vector3(175.8, 0.0, 201.2)
		_body_down = true
		_lay_suit(PalaceSite.ly(PalaceSite.NF))
	lv.basket.move_to(Vector3(lv.basket.pos.x, PalaceSite.ly(PalaceSite.NF), lv.basket.pos.z))
	lv.basket.set_gate(true)
	var P := Game.player
	P.x = 176.6
	P.z = 202.4
	P.y = PalaceSite.ly(PalaceSite.NF)
	P.yaw = -2.4
	Game.rig.yaw = -2.4
	Game.rig.snap_to(P)
	Game.animator.actor.visible = true
	lv.chat.set_mood(&"boss", 3.6)
	leave_cine()
	lv.finale_done()


## Where the pod comes down (for the events above)
class PalaceMechAt:
	static func pod() -> Vector3:
		return SamboMech.POD_AT
