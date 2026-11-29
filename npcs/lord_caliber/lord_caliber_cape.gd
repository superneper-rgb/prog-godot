class_name LordCaliberCape
extends RefCounted
## Real-time spring-verlet cloth physics for Lord Caliber's 7-chain coat-tails (28 bones) and 3 hair locks,
## with lateral cloth cohesion constraints, body/leg capsule colliders (zero leg clipping), floor clamp, and power-aura updraft.

const COAT_CHAINS: Array = [
	[&"coat_front_1.R", &"coat_front_2.R", &"coat_front_3.R", &"coat_front_4.R"],
	[&"coat_side_1.R", &"coat_side_2.R", &"coat_side_3.R", &"coat_side_4.R"],
	[&"coat_backside_1.R", &"coat_backside_2.R", &"coat_backside_3.R", &"coat_backside_4.R"],
	[&"coat_back_1", &"coat_back_2", &"coat_back_3", &"coat_back_4"],
	[&"coat_backside_1.L", &"coat_backside_2.L", &"coat_backside_3.L", &"coat_backside_4.L"],
	[&"coat_side_1.L", &"coat_side_2.L", &"coat_side_3.L", &"coat_side_4.L"],
	[&"coat_front_1.L", &"coat_front_2.L", &"coat_front_3.L", &"coat_front_4.L"],
]
const HAIR_BONES: Array[StringName] = [&"hair_back", &"hair_side.L", &"hair_side.R"]
const STEP := 1.0 / 120.0
const MAX_STEPS := 6
const GRAVITY := 9.2
const TELEPORT := 3.0
const UP := Vector3(0.0, 1.0, 0.0)


class Joint:
	var bone := -1
	var rest_q := Quaternion.IDENTITY
	var rest_pos := Vector3.ZERO
	var seg_len := 0.12
	var p := Vector3.ZERO
	var v := Vector3.ZERO
	var stiff := 110.0
	var damp := 10.5
	var cone := 0.72


class Chain:
	var parent_bone := -1
	var anchor := Vector3.ZERO
	var last_root := Vector3.ZERO
	var joints: Array[Joint] = []
	var u_index := 0


class Capsule:
	var bone_a := -1
	var bone_b := -1
	var off_a := Vector3.ZERO
	var off_b := Vector3.ZERO
	var r := 0.09
	var wa := Vector3.ZERO
	var wb := Vector3.ZERO


var _skel: Skeleton3D
var _hips := -1
var _head := -1
var _coat: Array[Chain] = []
var _hair: Array[Chain] = []
var _caps: Array[Capsule] = []
var _lat_rest: Array = []          # [row][pair_idx] -> rest distance between adjacent coat chains
var _live := false
var _last_root := Vector3.ZERO
var _time := 0.0


static func create(skel: Skeleton3D, B: Dictionary) -> LordCaliberCape:
	if not B.has("hips"):
		return null
	var sim := LordCaliberCape.new()
	sim._skel = skel
	sim._hips = B["hips"]
	sim._head = B.get("head", -1)

	# Build 7 x 4 coat-tail physics chains
	var seg_stiff: Array[float] = [145.0, 95.0, 62.0, 42.0]
	var seg_damp: Array[float] = [13.5, 11.0, 9.2, 8.0]
	var seg_cone: Array[float] = [0.58, 0.72, 0.85, 0.96]
	for ci in COAT_CHAINS.size():
		var keys: Array = COAT_CHAINS[ci]
		var ch := Chain.new()
		ch.parent_bone = sim._hips
		ch.u_index = ci
		var ok := true
		for si in keys.size():
			var bn := String(keys[si])
			if not B.has(bn):
				ok = false
				break
			var bi: int = B[bn]
			var j := Joint.new()
			j.bone = bi
			var rl := skel.get_bone_rest(bi)
			j.rest_q = rl.basis.get_rotation_quaternion().normalized()
			j.rest_pos = rl.origin
			if si == 0:
				ch.anchor = rl.origin
			if si + 1 < keys.size() and B.has(String(keys[si + 1])):
				j.seg_len = maxf(0.05, skel.get_bone_rest(B[String(keys[si + 1])]).origin.length())
			else:
				j.seg_len = ch.joints[si - 1].seg_len if si > 0 else 0.125
			j.stiff = seg_stiff[si]
			j.damp = seg_damp[si]
			j.cone = seg_cone[si]
			ch.joints.append(j)
		if ok and not ch.joints.is_empty():
			sim._coat.append(ch)

	# Measure rest lateral spacing between adjacent coat chains for smooth velvet cohesion
	if sim._coat.size() >= 2:
		var n_rows := sim._coat[0].joints.size()
		for r in n_rows:
			var row_d: Array[float] = []
			for ci in sim._coat.size() - 1:
				var p0 := sim._rest_tip(sim._coat[ci], r)
				var p1 := sim._rest_tip(sim._coat[ci + 1], r)
				row_d.append(p0.distance_to(p1))
			sim._lat_rest.append(row_d)

	# Build 3 subtle hair-sway chains (stiff & tightly clamped so hair never clips into high collar!)
	if sim._head >= 0:
		for hk in HAIR_BONES:
			var bn := String(hk)
			if not B.has(bn):
				continue
			var bi: int = B[bn]
			var ch := Chain.new()
			ch.parent_bone = sim._head
			var rl := skel.get_bone_rest(bi)
			ch.anchor = rl.origin
			var j := Joint.new()
			j.bone = bi
			j.rest_q = rl.basis.get_rotation_quaternion().normalized()
			j.rest_pos = rl.origin
			j.seg_len = 0.14
			j.stiff = 260.0
			j.damp = 16.0
			j.cone = 0.24
			ch.joints.append(j)
			sim._hair.append(ch)

	# Body & leg capsule colliders so coat-tails smoothly slide around pelvis, thighs, knees, and calves!
	sim._add_cap(B, "hips", "hips", Vector3(0.0, -0.02, 0.0), Vector3(0.0, 0.08, 0.0), 0.178)
	for sfx: String in [".L", ".R"]:
		sim._add_cap(B, "thigh" + sfx, "shin" + sfx, Vector3.ZERO, Vector3.ZERO, 0.112)
		sim._add_cap(B, "shin" + sfx, "foot" + sfx, Vector3.ZERO, Vector3(0.0, 0.03, 0.0), 0.098)
	return sim


func _add_cap(B: Dictionary, a: String, b: String, oa: Vector3, ob: Vector3, r: float) -> void:
	if not B.has(a) or not B.has(b):
		return
	var c := Capsule.new()
	c.bone_a = B[a]
	c.bone_b = B[b]
	c.off_a = oa
	c.off_b = ob
	c.r = r
	_caps.append(c)


func _rest_tip(ch: Chain, row: int) -> Vector3:
	var j := ch.joints[row]
	var g := _skel.get_bone_global_rest(j.bone)
	return g.origin + g.basis.orthonormalized() * (UP * j.seg_len)


static func _arc(f: Vector3, t: Vector3) -> Quaternion:
	var r := f.dot(t) + 1.0
	if r < 1e-7:
		if absf(f.x) > absf(f.z):
			return Quaternion(-f.y, f.x, 0.0, 0.0).normalized()
		return Quaternion(0.0, -f.z, f.y, 0.0).normalized()
	return Quaternion(f.y * t.z - f.z * t.y, f.z * t.x - f.x * t.z, f.x * t.y - f.y * t.x, r).normalized()


static func _closest_on_seg(p: Vector3, a: Vector3, b: Vector3) -> Vector3:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 1e-8:
		return a
	return a + ab * clampf((p - a).dot(ab) / l2, 0.0, 1.0)


func reset() -> void:
	_live = false


func _restart(sk_xf: Transform3D) -> void:
	for ch in _coat:
		var px := sk_xf * _skel.get_bone_global_pose(ch.parent_bone)
		var pq := px.basis.get_rotation_quaternion().normalized()
		var scl := px.basis.get_scale().x
		var root := px.origin + pq * (ch.anchor * scl)
		ch.last_root = root
		for j in ch.joints:
			var wq := (pq * j.rest_q).normalized()
			var tip := root + (wq * UP) * (j.seg_len * scl)
			j.p = tip
			j.v = Vector3.ZERO
			pq = wq
			root = tip
	for ch in _hair:
		var px := sk_xf * _skel.get_bone_global_pose(ch.parent_bone)
		var pq := px.basis.get_rotation_quaternion().normalized()
		var scl := px.basis.get_scale().x
		var root := px.origin + pq * (ch.anchor * scl)
		ch.last_root = root
		for j in ch.joints:
			var wq := (pq * j.rest_q).normalized()
			j.p = root + (wq * UP) * (j.seg_len * scl)
			j.v = Vector3.ZERO
			pq = wq
			root = j.p
	_last_root = (sk_xf * _skel.get_bone_global_pose(_hips)).origin
	_live = true


func _step_chain(ch: Chain, h: float, sk_xf: Transform3D, floor_y: float, aura: float, use_caps: bool) -> void:
	var px := sk_xf * _skel.get_bone_global_pose(ch.parent_bone)
	var pq := px.basis.get_rotation_quaternion().normalized()
	var scl := px.basis.get_scale().x
	var root := px.origin + pq * (ch.anchor * scl)
	var root_v := (root - ch.last_root) / h
	ch.last_root = root
	var sp := root_v.length()
	var air := root_v * (-0.85 * 5.5 / sp if sp > 5.5 else -0.85)
	var hips_c := (sk_xf * _skel.get_bone_global_pose(_hips)).origin

	for si in ch.joints.size():
		var j := ch.joints[si]
		var wq := (pq * j.rest_q).normalized()
		var rest_dir := (wq * UP).normalized()
		var len_s := j.seg_len * scl
		var target := root + rest_dir * len_s

		var nxt := j.p + root_v * h
		var force := (target - nxt) * j.stiff + (j.v - root_v) * (-j.damp) + air
		force.y -= GRAVITY * (0.35 if use_caps else 0.18)

		# Power-aura swirling updraft billows the velvet cape outward & upward!
		if use_caps and aura > 0.01:
			var out := Vector3(j.p.x - hips_c.x, 0.0, j.p.z - hips_c.z)
			out = out.normalized() if out.length_squared() > 1e-5 else Vector3(0.0, 0.0, -1.0)
			var swirl := sin(_time * 7.5 + float(ch.u_index) * 1.15 + float(si) * 0.9)
			force += (out * (4.2 + 2.2 * swirl) + Vector3(0.0, 5.2 + 1.8 * cos(_time * 6.0 + float(si)), 0.0)) * aura * (0.45 + 0.55 * float(si) / 3.0)

		j.v += force * h
		nxt = j.p + j.v * h

		# Cone limit around rest direction
		var dir := (nxt - root).normalized()
		var cs := dir.dot(rest_dir)
		if cs < cos(j.cone):
			var perp := dir - rest_dir * cs
			if perp.length_squared() > 1e-8:
				dir = rest_dir * cos(j.cone) + perp.normalized() * sin(j.cone)
			else:
				dir = rest_dir
		nxt = root + dir * len_s

		# Leg & pelvis capsule deflection (zero coat-through-leg clipping!)
		if use_caps:
			for c in _caps:
				var cl := _closest_on_seg(nxt, c.wa, c.wb)
				var push := nxt - cl
				var d := push.length()
				var rr := c.r * scl
				if d < rr and d > 1e-6:
					nxt += push * ((rr - d) / d)
					dir = (nxt - root).normalized()
					nxt = root + dir * len_s
			# Floor clearance so coat hem glides cleanly over the floor
			if nxt.y < floor_y + 0.032:
				nxt.y = floor_y + 0.032
				dir = (nxt - root).normalized()
				nxt = root + dir * len_s

		j.v = (nxt - j.p) / h
		var slip := j.v - root_v
		if slip.length() > 4.2:
			j.v = root_v + slip.normalized() * 4.2
		j.p = nxt
		pq = (_arc(rest_dir, dir) * wq).normalized()
		root = nxt


func _apply_lateral_cohesion(scl: float) -> void:
	if _coat.size() < 2 or _lat_rest.is_empty():
		return
	var n_rows := _coat[0].joints.size()
	for r in n_rows:
		var row_d: Array = _lat_rest[r]
		for ci in _coat.size() - 1:
			var a := _coat[ci].joints[r]
			var b := _coat[ci + 1].joints[r]
			var delta := b.p - a.p
			var dist := delta.length()
			if dist < 1e-5:
				continue
			var rest_d: float = float(row_d[ci]) * scl
			# Soft cloth stretch limit (allows graceful flaring up to 1.35x, prevents tangling below 0.75x)
			var lo := rest_d * 0.78
			var hi := rest_d * 1.38
			var corr := 0.0
			if dist < lo:
				corr = (lo - dist) * 0.35
			elif dist > hi:
				corr = (hi - dist) * 0.35
			if absf(corr) > 1e-5:
				var nrm := delta / dist
				a.p -= nrm * corr
				b.p += nrm * corr


func _write_chain(ch: Chain, sk_xf: Transform3D) -> void:
	var px := sk_xf * _skel.get_bone_global_pose(ch.parent_bone)
	var pq := px.basis.get_rotation_quaternion().normalized()
	var scl := px.basis.get_scale().x
	var root := px.origin + pq * (ch.anchor * scl)
	for j in ch.joints:
		var wq := (pq * j.rest_q).normalized()
		var rest_dir := (wq * UP).normalized()
		var dir := (j.p - root).normalized()
		var new_wq := (_arc(rest_dir, dir) * wq).normalized()
		var loc_q := (pq.inverse() * new_wq).normalized()
		_skel.set_bone_pose_rotation(j.bone, loc_q)
		pq = new_wq
		root += dir * (j.seg_len * scl)


func update(dt: float, floor_y: float = 0.0, aura: float = 0.0) -> void:
	if _coat.is_empty() and _hair.is_empty():
		return
	_time += dt
	var sk_xf := _skel.global_transform
	var cur_root := (sk_xf * _skel.get_bone_global_pose(_hips)).origin
	if not _live or cur_root.distance_to(_last_root) > TELEPORT:
		_restart(sk_xf)

	if dt > 0.0:
		# Update world capsule endpoints from current skeletal leg/hip poses
		for c in _caps:
			var xa := sk_xf * _skel.get_bone_global_pose(c.bone_a)
			var xb := sk_xf * _skel.get_bone_global_pose(c.bone_b)
			c.wa = xa * c.off_a
			c.wb = xb * c.off_b
		var scl := sk_xf.basis.get_scale().x
		var n := mini(MAX_STEPS, ceili(dt / STEP - 1e-6))
		var h := dt / float(n)
		for _s in n:
			for ch in _coat:
				_step_chain(ch, h, sk_xf, floor_y, aura, true)
			_apply_lateral_cohesion(scl)
			for ch in _hair:
				_step_chain(ch, h, sk_xf, floor_y, 0.0, false)
		_last_root = cur_root

	for ch in _coat:
		_write_chain(ch, sk_xf)
	for ch in _hair:
		_write_chain(ch, sk_xf)


func kick(impulse: Vector3) -> void:
	for ch in _coat:
		for si in ch.joints.size():
			ch.joints[si].v += impulse * (0.4 + 0.6 * float(si) / 3.0)
