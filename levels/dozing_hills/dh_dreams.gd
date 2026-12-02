class_name DhDreams
extends Node3D
## THE DOZING HILLS' fights (dh_level.gd): the giant's bad dreams (enemies/bad_dream.gd), authored as squads. Each site's first squad is already there, pottering about where you
## can see it from above before you go down (SEEN); it wakes when one of them sees you or you walk in. Its later squads hatch where you can watch them: a dark dream bubble swells
## up out of the grass and pops, and out tumbles the dream (HATCH). One squad at a time, a breath between, each a little bigger than the last; plenty of soft ones to pop.
## THE BOWL teaches the read: three Grumbles alone first (one swing of the blade pops one, or two shots), then a squad with the first two Crusts (bullets ping off the
## shell; the blade cracks it and the next hit pops what is left: the elder says so, and a hint comes up the first time a bullet pings). THE LEDGE greets you off the last
## knoll with a mixed squad. Popped dreams burst into beads (dh_beads.gd drop) and stay popped.
## (2026-11-30, the user: no cap-spin dash; Tommy has the blade and his pistol here. The rule above replaces "the dash cracks them"; dash_hit() is gone with it.)
## Also here: the dreams' PS1 look is given its light (the level's sun and sky, enemies/bad_dream.gdshader), the hatch bubble is a flat see-through tint, and every
## dream stands on a dark blob (the PlayStation's shadow: the level has no others).

## A site: where, how near wakes it, and its squads: when each comes ("after" seconds once awake, or when the squad before is down to "left"), what, and where.
const SITES := [
	{"id": "bowl", "at": Vector2(-2.0, -18.0), "r": 15.0, "squads": [
		{"after": 0.0, "units": [["grumble", -6.0, -16.0], ["grumble", 3.0, -20.0], ["grumble", -1.0, -11.0]]},
		{"left": 1, "units": [["crust", -10.0, -24.0], ["grumble", 8.0, -14.0], ["grumble", -12.0, -12.0], ["crust", 6.0, -26.0]]},
		{"left": 1, "units": [["grumble", -14.0, -20.0], ["grumble", 10.0, -22.0], ["grumble", 0.0, -6.0]]}]},
	{"id": "ledge", "at": Vector2(2.0, 44.0), "r": 9.0, "y_min": 4.5, "squads": [
		{"after": 0.0, "units": [["grumble", -6.0, 43.5], ["grumble", 9.0, 44.0], ["crust", 2.0, 49.0]]}]},
	# (2026-12-01, the rest of the level) THE SHORE: a squad greets you as you come ashore in the north, a second hatches behind it
	{"id": "shore", "at": Vector2(0.0, 128.0), "r": 11.0, "squads": [
		{"after": 0.0, "units": [["grumble", -5.0, 131.0], ["grumble", 5.0, 133.0], ["crust", 0.0, 137.0], ["grumble", -9.0, 136.0]]},
		{"left": 1, "units": [["grumble", 12.0, 128.0], ["crust", -12.0, 130.0], ["grumble", 8.0, 139.0]]}]},
	# THE CHIN: the finale fight, under the giant's face once Granny Hush has sent you (needs). The biggest: three squads, each from a new side, out of its snore.
	{"id": "chin", "at": Vector2(0.0, 178.0), "r": 20.0, "needs": "dhTalk_keeper", "squads": [
		{"after": 0.0, "units": [["grumble", -8.0, 180.0], ["grumble", 6.0, 183.0], ["grumble", 0.0, 188.0], ["grumble", -14.0, 186.0], ["crust", 12.0, 178.0]]},
		{"left": 2, "units": [["grumble", -26.0, 172.0], ["grumble", -22.0, 166.0], ["crust", -30.0, 178.0], ["grumble", -18.0, 180.0], ["crust", -12.0, 170.0]]},
		{"left": 2, "units": [["grumble", 24.0, 170.0], ["grumble", 28.0, 180.0], ["crust", 20.0, 186.0], ["grumble", 16.0, 166.0], ["crust", 30.0, 172.0],
			["grumble", 4.0, 190.0], ["grumble", -6.0, 190.0]]}]},
]
const VALUE := {"grumble": 5, "crust": 10}
const WAKE_R := 70.0
const SLEEP_R := 95.0
const HATCH_T := 0.9
const KILL_STOP := 0.04
const SAVE_KEY := "dh_dreams"
const BLOBS := 32

class Site:
	var d: Dictionary
	var awake := false
	var done := false
	var out := false
	var t := 0.0
	var next := 0
	var squads: Array = []           # per squad sent: [BadDream]
	var pending: Array = []          # hatching: [seconds left, kind, x, z, squad index, bubble]

var lv: DozingHillsLevel
var sites: Array[Site] = []
var _popped: Dictionary = {}       # "site:squad:unit" -> true
var _ids: Dictionary = {}          # robot id -> that key
var _bubble_mat: StandardMaterial3D
var _bubble_mesh: SphereMesh
var _blobs: MultiMesh              # a dark disc under every dream
var _hinted := false
var _stop_until := 0
var _stopping := false


func _init(level: DozingHillsLevel) -> void:
	lv = level
	name = "Dreams"
	BadDreamView.warm()
	var saved: Variant = SaveGame.level_get(Game.save_data, SAVE_KEY, [])
	if saved is Array:
		for k: Variant in saved:
			_popped[String(k)] = true
	var total := 0
	var already := 0
	for d: Dictionary in SITES:
		var s := Site.new()
		s.d = d
		sites.append(s)
		var sq: Array = d["squads"]
		for i in sq.size():
			var units: Array = sq[i]["units"]
			for j in units.size():
				var v := int(VALUE[units[j][0]])
				total += v
				if _popped.has(_key(s, i, j)):
					already += v
		if _all_popped(s):
			s.done = true
	lv.beads.reserve(total)
	lv.beads.count_taken(already)
	# the hatch bubble: a flat see-through tint on a low-poly ball (the PS1 had plain semi-transparency: no gloss, no rim, no glow)
	_bubble_mat = StandardMaterial3D.new()
	_bubble_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bubble_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bubble_mat.albedo_color = Color(0.4, 0.22, 0.62, 0.55)
	_bubble_mesh = SphereMesh.new()
	_bubble_mesh.radius = 0.7
	_bubble_mesh.height = 1.4
	_bubble_mesh.radial_segments = 10
	_bubble_mesh.rings = 6
	_look()
	_blob_build()


## The dreams are drawn as the level's props are (enemies/bad_dream.gdshader): they take its sun, its sky and grass colours from the prop material.
func _look() -> void:
	var vc: ShaderMaterial = lv.mats["vc"]
	for c: bool in [false, true]:
		var bm := BadDreamView.get_model(c).body_mat
		for k: StringName in [&"sun_dir", &"sun_col", &"sky_col", &"ground_col"]:
			bm.set_shader_parameter(k, vc.get_shader_parameter(k))


## the blob shadows: one MultiMesh of flat dark discs, placed under the live dreams every frame (_blob_place)
func _blob_build() -> void:
	var v := PackedVector3Array()
	var n := 8
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		v.append(Vector3.ZERO)
		v.append(Vector3(cos(a1), 0.0, sin(a1)))
		v.append(Vector3(cos(a0), 0.0, sin(a0)))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.05, 0.0, 0.12, 0.34)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 2
	_blobs = MultiMesh.new()
	_blobs.transform_format = MultiMesh.TRANSFORM_3D
	_blobs.mesh = mesh
	_blobs.instance_count = BLOBS
	_blobs.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.name = "DreamBlobs"
	mi.multimesh = _blobs
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _blob_place() -> void:
	var n := 0
	for s: Site in sites:
		for sq: Array in s.squads:
			for o: Variant in sq:
				if o == null or n >= BLOBS:
					continue
				var b := o as BadDream
				if b.dead:
					continue
				var k := 0.62 if b.crust and not b.cracked else 0.46
				_blobs.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(k, 1.0, k)), Vector3(b.x, b.y + 0.04, b.z)))
				n += 1
	_blobs.visible_instance_count = n


func _key(s: Site, i: int, j: int) -> String:
	return "%s:%d:%d" % [s.d["id"], i, j]


func _all_popped(s: Site) -> bool:
	var sq: Array = s.d["squads"]
	for i in sq.size():
		for j in (sq[i]["units"] as Array).size():
			if not _popped.has(_key(s, i, j)):
				return false
	return true


func update(dt: float) -> void:
	_hold()
	_blob_place()
	var P := Game.player
	for s: Site in sites:
		if s.done:
			continue
		if s.d.has("needs") and not Game.story_get(String(s.d["needs"])):
			continue
		var c: Vector2 = s.d["at"]
		var dist := Vector2(P.x - c.x, P.z - c.y).length()
		if not s.awake:
			if not s.out and dist < WAKE_R:
				_put_out(s)
			elif s.out and dist > SLEEP_R:
				_take_in(s)
			var near := dist < float(s.d["r"]) and P.y > float(s.d.get("y_min", -99.0))
			if near or (s.out and _stirred(s)):
				_wake(s)
			else:
				continue
		s.t += dt
		_send(s)
		_hatch(s, dt)
		_reap(s)
		if s.next >= (s.d["squads"] as Array).size() and s.pending.is_empty() and _alive(s) == 0:
			s.done = true
	# the first ping off a shell: the one hint
	if not _hinted and not Game.story_get("dhShellHint"):
		for s: Site in sites:
			for sq: Array in s.squads:
				for r: BadDream in sq:
					if r != null and r.crust and r.ping_t > 0.0:
						_hinted = true
						Game.story_set("dhShellHint")
						Game.hud.toast("Bullets bounce off the shell. Crack it open with the blade.", 4.5)


## a site's dreams are all popped (dh_north.gd: the chin's, for the yawn)
func site_done(id: String) -> bool:
	for s: Site in sites:
		if String(s.d["id"]) == id:
			return s.done
	return false


## The bells ring from the crown (dh_north.gd): every bad dream still out pops into beads where it stands. Sites not yet woken are left as they are.
func pop_all() -> void:
	for s: Site in sites:
		for sq: Array in s.squads:
			for r: Variant in sq:
				if r == null or (r as Robot).dead:
					continue
				var b := r as BadDream
				b.data["impervious"] = false
				b.data.erase("on_hit")
				Game.combat.damage(b, b.hp + 1.0, Vector3(b.x, b.y, b.z - 1.0), 0.0, Vector3(b.x, b.y + 0.6, b.z), true)
		for p: Array in s.pending:
			(p[6] as MeshInstance3D).queue_free()
		s.pending.clear()
		s.next = (s.d["squads"] as Array).size() if s.awake else s.next


## the squad's first units stand about the site (seen from the slope above), skipping any popped in an earlier visit
func _put_out(s: Site) -> void:
	s.out = true
	s.squads.clear()
	var first: Dictionary = (s.d["squads"] as Array)[0]
	var list: Array = []
	var units: Array = first["units"]
	for j in units.size():
		if _popped.has(_key(s, 0, j)):
			list.append(null)
			continue
		var u: Array = units[j]
		list.append(_spawn(String(u[0]), float(u[1]), float(u[2]), s, 0, j, false))
	s.squads.append(list)
	s.next = 1


func _take_in(s: Site) -> void:
	for sq: Array in s.squads:
		for r: Variant in sq:
			if r != null and not (r as Robot).dead:
				Game.despawn_enemy(r)
	s.squads.clear()
	s.out = false
	s.next = 0


func _stirred(s: Site) -> bool:
	for sq: Array in s.squads:
		for r: Variant in sq:
			if r != null and ((r as Robot).state != &"idle" or (r as Robot).dead):
				return true
	return false


func _wake(s: Site) -> void:
	s.awake = true
	s.t = 0.0
	if not s.out:
		_put_out(s)
	var P := Game.player
	for sq: Array in s.squads:
		for r: Variant in sq:
			if r != null and not (r as Robot).dead:
				var b := r as BadDream
				b._know(P.x, P.z)
				b.wake(false)


func _alive(s: Site) -> int:
	var n := s.pending.size()
	for sq: Array in s.squads:
		for r: Variant in sq:
			if r != null and not (r as Robot).dead:
				n += 1
	return n


func _send(s: Site) -> void:
	var sq: Array = s.d["squads"]
	if s.next >= sq.size():
		return
	var d: Dictionary = sq[s.next]
	var go := false
	if d.has("after"):
		go = s.t >= float(d["after"])
	elif d.has("left"):
		go = _alive(s) <= int(d["left"])
	if not go:
		return
	var i := s.next
	s.next += 1
	s.squads.append([])
	var units: Array = d["units"]
	for j in units.size():
		if _popped.has(_key(s, i, j)):
			(s.squads[i] as Array).append(null)
			continue
		(s.squads[i] as Array).append(null)
		var u: Array = units[j]
		var x := float(u[1])
		var z := float(u[2])
		s.pending.append([HATCH_T + 0.25 * j, String(u[0]), x, z, i, j, _bubble(x, z)])


## a dark dream bubble swells up out of the grass, wobbles, pops: the dream tumbles out
func _bubble(x: float, z: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _bubble_mesh
	mi.material_override = _bubble_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(x, lv.ground.ground_y(x, z), z)
	mi.scale = Vector3.ONE * 0.05
	add_child(mi)
	return mi


func _hatch(s: Site, dt: float) -> void:
	for k in range(s.pending.size() - 1, -1, -1):
		var p: Array = s.pending[k]
		p[0] = float(p[0]) - dt
		var mi: MeshInstance3D = p[6]
		var u := clampf(1.0 - float(p[0]) / HATCH_T, 0.0, 1.0)
		var wob := 1.0 + 0.08 * sin(Time.get_ticks_msec() * 0.02 + k)
		mi.scale = Vector3(wob, 1.0 / wob, wob) * lerpf(0.05, 1.0, u * u * (3.0 - 2.0 * u))
		mi.position.y = lv.ground.ground_y(float(p[2]), float(p[3])) + 0.7 * u
		if float(p[0]) <= 0.0:
			Game.fx.sparks(mi.position, 10, 2.6, null, 0x9a70d8)
			mi.queue_free()
			var r := _spawn(String(p[1]), float(p[2]), float(p[3]), s, int(p[4]), int(p[5]), true)
			(s.squads[int(p[4])] as Array)[int(p[5])] = r
			s.pending.remove_at(k)


func _spawn(kind: String, x: float, z: float, s: Site, i: int, j: int, angry: bool) -> BadDream:
	var P := Game.player
	var gy := lv.ground.ground_y(x, z)
	var c: Vector2 = s.d["at"]
	var face := atan2(P.x - x, P.z - z) if angry else randf() * TAU
	var r := Game.spawn_enemy({"x": x, "y": gy, "z": z, "yaw": face}, {"kind": kind, "no_respawn": true}) as BadDream
	if r == null:
		return null
	r.zone = {"x": c.x, "z": c.y, "leash": float(s.d["r"]) + 12.0}
	r.drop_value = int(VALUE[kind])
	_ids[r.id] = _key(s, i, j)
	if angry:
		r._know(P.x, P.z)
		r.seen_t = 0.0
		r.alert_why = "called"
		r.set_(&"alert")
	return r


## the popped: beads out, remembered, the corpse taken away once it has burst
func _reap(s: Site) -> void:
	for sq: Array in s.squads:
		for k in sq.size():
			var r: Variant = sq[k]
			if r == null:
				continue
			var b := r as BadDream
			if not b.dead:
				continue
			if not b.has_meta("reaped"):
				b.set_meta("reaped", true)
				lv.beads.drop(Vector3(b.x, b.y, b.z), b.drop_value)
				var key: String = _ids.get(b.id, "")
				if key != "":
					_popped[key] = true
					SaveGame.level_set(Game.save_data, SAVE_KEY, _popped.keys())
				_stop_until = Time.get_ticks_usec() + int(KILL_STOP * 1e6)
			if b.dead_t > b.corpse_t:
				Game.despawn_enemy(b)
				sq[k] = null


## a pop holds the frame for a hair (the hit lands; as the swamp does it: Game.time_scale)
func _hold() -> void:
	if Time.get_ticks_usec() < _stop_until:
		if not _stopping and Game.time_scale == 1.0:
			_stopping = true
			Game.time_scale = 0.04
	elif _stopping:
		_stopping = false
		Game.time_scale = 1.0


func _exit_tree() -> void:
	if _stopping:
		Game.time_scale = 1.0
