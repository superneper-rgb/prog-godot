class_name DhBeads
extends Node3D
## THE DOZING HILLS' dreambeads (dh_level.gd): the giant's good dreams, fallen into the grass as glittering beads. The collectable: trails lead you on along the paths and
## into the side places, a line hangs in the air along the first glide, clusters wait in the corners, one sits on top of each breathing knoll and rides it, and the bad dreams
## burst into a few when they pop (dh_dreams.gd drop()). Five sizes by colour: 1 blue, 2 green, 5 pink, 10 gold, 25 violet.
## Walk through one (or near: they jump to you from a short way off) and it is yours, with a chime that climbs as you take a run of them, and the count shows top right.
## Taken beads stay taken (the save's "dh_beads"); the total is fixed: what lies here plus what the bad dreams carry.

const VALUES: Array[int] = [1, 2, 5, 10, 25]
const COLS: Array[Color] = [Color("3aa6ff"), Color("34e070"), Color("ff48b0"), Color("ffc830"), Color("a048ff")]      # (saturated: Insomniac kept the gems "the brightest thing around")
const SIZES: Array[float] = [1.0, 1.1, 1.25, 1.45, 1.8]
const LIFT := 0.5                # how far over the ground a bead floats
const TAKE_R := 1.15             # walking through it
const PULL_R := 3.2              # it jumps to you from this near
const SAVE_KEY := "dh_beads"
const POD_SAVE := "dh_pods"
## THE DREAMPODS (working name; the user, 2026-11-30: "something we need to break open to get these instead of them just spammed everywhere"): fat sleepy gourds
## that grow out of the giant's fur and swell a little as it breathes. Most of the level's beads are inside them: hit one (the blade or the gun) and it pops and
## the beads spring out. A small one takes one hit and holds 10; a big ribbed one takes two blade hits and holds 30. x, z, big.
const PODS: Array = [
	[-15.0, -58.0, 0], [14.0, -84.0, 0], [0.0, -104.0, 1],                       # the tail meadow's corners; a big one behind where you start
	[-36.0, -30.0, 0], [34.0, -6.0, 0], [27.5, -37.0, 0],                         # round the bowl, behind the elder's tower
	[42.0, -53.0, 1], [38.0, -50.0, 0],                                         # the east shelf (glide to it from the meadow)
	[-28.0, 20.0, 0], [-10.0, 44.5, 0], [14.0, 41.5, 0],                          # the ravine's west slope, the far ledge
	[-10.5, 95.5, 0], [1.5, 103.0, 0], [27.0, 58.0, 0],                           # the island, the foot of the east ramp
	[-30.0, 128.0, 0], [10.0, 131.0, 0], [36.0, 126.0, 0], [-20.0, 151.0, 1],      # the north meadow
	[40.0, 154.5, 0], [27.0, 152.0, 0], [-44.0, 150.0, 1], [-24.0, 181.0, 0], [26.0, 179.0, 0], [-48.0, 158.0, 0],      # (2026-12-01) the hamlet, the ring knoll, the chin
]


class Pod:
	var id := 0
	var at := Vector3.ZERO
	var big := false
	var hp := 10.0
	var wob := 0.0
	var popped := false
	var node: MeshInstance3D
	var target: Target
	var solid: World.Solid


class Bead:
	var id := 0
	var kind := 0                # index into VALUES
	var at := Vector3.ZERO
	var knoll := -1              # rides a breathing knoll (its top + LIFT)
	var taken := false
	var pull := 0.0              # 0..1 on its way to Tommy
	var from := Vector3.ZERO
	var dyn := false             # dropped by a bad dream: springs out, then sits
	var vel := Vector3.ZERO

var lv: DozingHillsLevel
var beads: Array[Bead] = []
var hud: Counter
var _mm: MultiMesh
var _taken_ids: Dictionary = {}
var _got := 0
var _total := 0
var _streak := 0
var _streak_t := 0.0
var _snd: AudioStreamPlayer
var _snd_big: AudioStreamPlayer
var _glints: Array[MeshInstance3D] = []
var _glint_t: Array[float] = []
var _glint_i := 0
var _dyn_free: Array[int] = []    # rows kept for dropped beads
var pods: Array[Pod] = []
var _pods_gone: Dictionary = {}
var _pods_in := false


func _init(level: DozingHillsLevel) -> void:
	lv = level
	name = "Beads"


func build() -> void:
	var saved: Variant = SaveGame.level_get(Game.save_data, SAVE_KEY, [])
	if saved is Array:
		for i: Variant in saved:
			_taken_ids[int(i)] = true
	_layout()
	# rows for the bad dreams' drops (dh_dreams.gd reserves its total through reserve())
	for i in 110:
		var b := Bead.new()
		b.id = -1
		b.dyn = true
		b.taken = true
		beads.append(b)
		_dyn_free.append(beads.size() - 1)
	_mesh()
	_sounds()
	_glint_pool()
	hud = Counter.new()
	add_child(hud)
	_got = 0
	for b: Bead in beads:
		if not b.dyn:
			_total += VALUES[b.kind]
			if _taken_ids.has(b.id):
				b.taken = true
				_got += VALUES[b.kind]
	hud.set_count(_got, _total, false)
	_pods_build()


## the bad dreams' share of the total (they carry this much between them)
func reserve(value: int) -> void:
	_total += value
	hud.set_count(_got, _total, false)


## a bad dream already popped in an earlier visit: its beads were counted then
func count_taken(value: int) -> void:
	_got += value
	hud.set_count(_got, _total, false)


func total() -> int:
	return _got


# ---------------------------------------------------------------- where they lie

func _add(x: float, z: float, kind: int, y: float = NAN, knoll := -1) -> void:
	var b := Bead.new()
	b.id = beads.size()
	b.kind = kind
	var gy := lv.ground.ground_y(x, z) if is_nan(y) else y
	b.at = Vector3(x, gy + LIFT, z)
	b.knoll = knoll
	beads.append(b)


## beads every `step` metres along a path; every `every`th one the next size up
func _trail(pts: Array[Vector2], step: float, kind: int, every := 0) -> void:
	var path := PackedVector3Array()
	for p: Vector2 in pts:
		path.append(Vector3(p.x, 0.0, p.y))
	var c := PlantBuild.curve(path, 6)
	var acc := step * 0.5
	var n := 0
	for i in c.size() - 1:
		var a := c[i]
		var b := c[i + 1]
		var l := a.distance_to(b)
		while acc <= l:
			var p := a.lerp(b, acc / l)
			n += 1
			_add(p.x, p.z, kind + 1 if (every > 0 and n % every == 0) else kind)
			acc += step
		acc -= l


func _ring(c: Vector2, r: float, n: int, kind: int, y: float = NAN) -> void:
	for i in n:
		var a := TAU * i / n
		_add(c.x + sin(a) * r, c.y + cos(a) * r, kind, y)


func _layout() -> void:
	# A few lie loose, as breadcrumbs along the way on (the user, 2026-11-30: "a few scattered around like in spyro but not spammed"); the rest are in the pods.
	_trail([Vector2(0.0, -75.0), Vector2(0.0, -60.0), Vector2(0.0, -46.0)], 4.8, 0, 3)
	_trail([Vector2(0.0, -42.0), Vector2(0.0, -30.0), Vector2(-6.0, -20.0), Vector2(-3.0, -12.0), Vector2(2.0, -2.0), Vector2(0.0, 3.0)], 4.8, 0, 4)
	_trail([Vector2(-8.0, -24.0), Vector2(-14.0, -26.0), Vector2(-26.0, -30.5), Vector2(-36.0, -20.0), Vector2(-34.0, -8.0)], 5.2, 1)      # round the west knoll
	_add(-27.0, -19.0, 3)                                                                  # a gold one on its top
	_trail([Vector2(4.0, -24.0), Vector2(12.0, -27.0), Vector2(18.0, -29.0)], 4.6, 1)      # to the elder's tower
	_trail([Vector2(-30.0, 9.0), Vector2(-20.0, 12.0), Vector2(-8.0, 9.0)], 5.5, 0)        # the river bank, for whoever goes down the west slope
	_add(16.0, 10.0, 3, DhGround.RIVER_Y + 0.6)
	for i in DhKnolls.KNOLLS.size():                                                       # one on each knoll, riding it
		var k: Array = DhKnolls.KNOLLS[i]
		_add(float(k[0]), float(k[1]), 2, float(k[3]), i)
	_trail(DhGround.PATH4, 4.4, 1)                                                         # up the stair to the lookout, a gold one at its lip
	_add(0.0, 60.0, 3)
	for i in 9:                                                                            # the glide: a line hanging in the air along it, falling to the island
		var u := (i + 1) / 10.0
		var p := Vector3(0.0, DhGround.LOOKOUT_Y + 1.6, 61.5).lerp(Vector3(-3.0, DhGround.ISLAND_Y + 1.0, 88.0), u)
		p.y += 2.2 * sin(u * PI) * (1.0 - u)
		_add(p.x, p.z, 1, p.y - LIFT)
	_add(-5.0, 105.2, 4, DhGround.ISLAND_Y)                                                # a violet one behind the island tower
	_trail([Vector2(24.0, 60.0), Vector2(24.0, 50.0), Vector2(22.0, 42.0)], 5.0, 0)        # the east ramp, for whoever swims back
	for q: Vector2 in [Vector2(36.0, -57.0), Vector2(39.0, -57.5), Vector2(42.0, -58.0)]:  # on the east shelf, where you can see them from the meadow
		_add(q.x, q.y, 2)
	# (2026-12-01) the north: one on each stepping stone, a trail ashore and up the hamlet's ramp, the road to the chin, a ring round Wisp on the ring knoll,
	# a line hanging along the glide from the top of the yawn to the crown, and a violet one on the crown
	for st: Array in DhNorth.STONES:
		_add(float(st[0]), float(st[1]), 1, float(st[2]) + 0.15)
	_trail(DhGround.PATH6, 4.6, 0, 4)
	_trail(DhGround.PATH5, 5.0, 0, 3)
	_ring(DhGround.MOUND_C, 4.5, 6, 2)
	for i in 8:
		var u := (i + 1) / 9.0
		var p := Vector3(DhNorth.COLUMN.x, DhNorth.COLUMN_TOP + 1.5, DhNorth.COLUMN.y + 4.0).lerp(DhNorth.CROWN + Vector3(0.0, 3.5, -6.0), u)
		_add(p.x, p.z, 2, p.y - LIFT)
	_add(DhNorth.CROWN.x + 2.5, DhNorth.CROWN.z + 2.5, 4, DhNorth.CROWN.y)


# ---------------------------------------------------------------- the pods

func _pod_mesh(big: bool) -> ArrayMesh:
	var cols := PackedInt32Array([0x6a58c8, 0xa890f0, 0xe8dcff]) if big else PackedInt32Array([0xe87aa0, 0xffc088, 0xfff0c0])
	var g := PlantBuild.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.42, 0.05), Vector2(0.62, 0.36), Vector2(0.56, 0.72), Vector2(0.3, 0.96), Vector2(0.1, 1.05), Vector2(0.0, 1.08)]),
		cols, 8, 8 if big else 6, 0.06, 0.03, 7.0 if big else 2.0)
	g.merge(PlantBuild.tube(PackedVector3Array([Vector3(0.0, 1.0, 0.0), Vector3(0.08, 1.26, 0.0), Vector3(0.22, 1.33, 0.05), Vector3(0.3, 1.2, 0.1)]), 0.06, 0.03, 5, 0x5a9a44, 0x9ad25a))
	if big:
		g = g.moved(Transform3D(Basis.from_scale(Vector3.ONE * 1.5), Vector3.ZERO))
	return g.mesh(lv.mats["vc"])


func _pods_build() -> void:
	var saved: Variant = SaveGame.level_get(Game.save_data, POD_SAVE, [])
	if saved is Array:
		for i: Variant in saved:
			_pods_gone[int(i)] = true
	var meshes: Array[ArrayMesh] = [_pod_mesh(false), _pod_mesh(true)]
	for i in PODS.size():
		var d: Array = PODS[i]
		var p := Pod.new()
		p.id = i
		p.big = int(d[2]) == 1
		var x := float(d[0])
		var z := float(d[1])
		p.at = Vector3(x, lv.ground.ground_y(x, z), z)
		p.hp = 90.0 if p.big else 10.0
		var value := 30 if p.big else 10
		reserve(value)
		pods.append(p)
		if _pods_gone.has(i):
			p.popped = true
			count_taken(value)
			continue
		p.node = MeshInstance3D.new()
		p.node.mesh = meshes[1 if p.big else 0]
		p.node.position = p.at - Vector3(0.0, 0.05, 0.0)
		p.node.rotation.y = DhGround.rnd(i, 3) * TAU
		p.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p.node)
		var r := 0.8 if p.big else 0.55
		p.target = Target.new(97600 + i, x, z, p.at.y, {"r": r, "h": 1.6 if p.big else 1.1, "max": p.hp, "hp": p.hp, "w": 0.0, "impervious": true, "on_hit": _pod_hit.bind(p)})
		p.solid = lv.world.add({"kind": "disc", "cx": x, "cz": z, "r": r * 0.85, "bottom": p.at.y - 1.0, "top": p.at.y + (1.4 if p.big else 0.95), "tag": "wall"})


## a hit on a pod (Combat.damage calls it: the pod is "impervious", so combat itself draws no damage on it)
func _pod_hit(_pt: Variant, _from: Variant, amount: float, p: Pod) -> void:
	if p.popped:
		return
	p.hp -= amount
	p.wob = 1.0
	if p.hp <= 0.0:
		_pod_pop(p)


func _pod_pop(p: Pod) -> void:
	p.popped = true
	p.node.visible = false
	Game.combat.targets.erase(p.target)
	p.solid.set_off(true)
	var at := p.at + Vector3(0.0, 0.6, 0.0)
	_burst(at, 2 if p.big else 1, 6 if p.big else 5)
	Game.fx.sparks(at, 16, 3.2, null, 0xffe0f4)
	if _snd_big != null:
		_snd_big.play()
	_pods_gone[p.id] = true
	SaveGame.level_set(Game.save_data, POD_SAVE, _pods_gone.keys())


## n beads of one size spring out of a popped pod
func _burst(at: Vector3, kind: int, n: int) -> void:
	for k in n:
		if _dyn_free.is_empty():
			return
		var i: int = _dyn_free.pop_back()
		var b := beads[i]
		b.id = i
		b.kind = kind
		b.taken = false
		b.pull = 0.0
		b.at = at
		var a := TAU * (k + randf() * 0.6) / n
		b.vel = Vector3(sin(a) * randf_range(2.2, 3.6), randf_range(5.5, 7.5), cos(a) * randf_range(2.2, 3.6))
		_mm.set_instance_color(i, COLS[kind].srgb_to_linear())


func _pods_update(dt: float) -> void:
	if not _pods_in and Game.combat != null:      # (combat does not exist yet while the level is built: the pods join its targets on the first frame)
		_pods_in = true
		for p: Pod in pods:
			if not p.popped:
				Game.combat.targets.append(p.target)
	var t := Time.get_ticks_msec() * 0.001
	for p: Pod in pods:
		if p.popped:
			continue
		p.wob = maxf(0.0, p.wob - dt * 3.0)
		var k := 0.05 * lv.breath + 0.16 * p.wob * sin(t * 34.0)
		p.node.scale = Vector3(1.0 + k, 1.0 - k * 0.8, 1.0 + k)


func _exit_tree() -> void:
	for p: Pod in pods:
		if p.target != null and Game.combat != null:
			Game.combat.targets.erase(p.target)


# ---------------------------------------------------------------- the look

func _mesh() -> void:
	# a bead: a fat six-sided ring stood on edge, so it flashes wide and thin as it turns (the user, 2026-11-30: something more interesting than a teardrop)
	var loop := PackedVector3Array()
	for k in 7:
		loop.append(Vector3(sin(TAU * k / 6.0) * 0.2, 0.0, cos(TAU * k / 6.0) * 0.2))
	var g := PlantBuild.tube(loop, 0.09, 0.09, 4, 0xffffff, 0xffffff, 0.0, 0.0, false).moved(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.08, 0.0)))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://levels/dozing_hills/dh_bead.gdshader")
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = g.mesh(mat)
	_mm.instance_count = beads.size()
	for i in beads.size():
		var b := beads[i]
		_mm.set_instance_color(i, COLS[b.kind].srgb_to_linear())      # (the shader works in linear light: handed over as they are, the colours came out washed and grey)
		_place(i)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Dreambeads"
	mmi.multimesh = _mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 32.0
	add_child(mmi)


func _place(i: int) -> void:
	var b := beads[i]
	if b.taken and b.pull <= 0.0:
		_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0.0, -500.0, 0.0)))
		return
	var s := SIZES[b.kind] * (1.0 - 0.6 * b.pull)
	_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s), _pos(b)))


func _pos(b: Bead) -> Vector3:
	var p := b.at
	if b.knoll >= 0:
		p.y = lv.knolls.top_of(b.knoll) + LIFT
	if b.pull > 0.0:
		var P := Game.player
		var to := Vector3(P.x, P.y + 0.9, P.z)
		p = b.from.lerp(to, b.pull * b.pull)
	return p


func _sounds() -> void:
	var p := "res://assets/sfx/dozing_hills/bead.wav"
	if ResourceLoader.exists(p):
		_snd = AudioStreamPlayer.new()
		_snd.stream = load(p)
		_snd.bus = &"SFX"
		_snd.volume_db = -6.0
		_snd.max_polyphony = 4
		add_child(_snd)
	p = "res://assets/sfx/dozing_hills/bead_big.wav"
	if ResourceLoader.exists(p):
		_snd_big = AudioStreamPlayer.new()
		_snd_big.stream = load(p)
		_snd_big.bus = &"SFX"
		_snd_big.volume_db = -4.0
		add_child(_snd_big)


func _glint_pool() -> void:
	var qm := QuadMesh.new()
	qm.size = Vector2(1.4, 1.4)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _star_tex()
	mat.no_depth_test = false
	for i in 12:
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.material_override = mat.duplicate()
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_glints.append(mi)
		_glint_t.append(1.0)


static func _star_tex() -> ImageTexture:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var u := (x + 0.5) / n * 2.0 - 1.0
			var v := (y + 0.5) / n * 2.0 - 1.0
			var r := sqrt(u * u + v * v)
			var rays := maxf(pow(maxf(0.0, 1.0 - absf(u) * 9.0), 2.0) * (1.0 - absf(v)), pow(maxf(0.0, 1.0 - absf(v) * 9.0), 2.0) * (1.0 - absf(u)))
			var a := clampf(maxf(rays, pow(maxf(0.0, 1.0 - r), 3.0)), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _glint(at: Vector3, c: Color, big: bool) -> void:
	var mi := _glints[_glint_i]
	_glint_t[_glint_i] = 0.0
	_glint_i = (_glint_i + 1) % _glints.size()
	mi.position = at
	mi.visible = true
	(mi.material_override as StandardMaterial3D).albedo_color = Color(c.r * 1.4, c.g * 1.4, c.b * 1.4, 1.0)
	mi.set_meta("big", big)


# ---------------------------------------------------------------- every frame

func update(dt: float) -> void:
	var P := Game.player
	var me := Vector3(P.x, P.y + 0.9, P.z)
	_streak_t -= dt
	if _streak_t <= 0.0:
		_streak = 0
	for i in beads.size():
		var b := beads[i]
		if b.dyn and b.id >= 0 and not b.taken and b.pull <= 0.0:
			_fly(b, dt)
		if b.taken and b.pull <= 0.0:
			continue
		if b.pull > 0.0:
			b.pull = minf(1.0, b.pull + dt / 0.18)
			if b.pull >= 1.0:
				_take(b)
				b.pull = 0.0
			_place(i)
			continue
		var p := _pos(b)
		var d := p.distance_to(me)
		if d < TAKE_R:
			b.from = p
			b.pull = 0.01
			_take(b)
			b.pull = 0.0
			_place(i)
		elif d < PULL_R and not P.dead:
			b.from = p
			b.pull = 0.01
		elif b.knoll >= 0 or b.dyn:
			_place(i)
	for k in _glints.size():
		if not _glints[k].visible:
			continue
		_glint_t[k] += dt / 0.45
		var u := _glint_t[k]
		if u >= 1.0:
			_glints[k].visible = false
			continue
		var s := (1.0 + 1.8 * u) * (1.8 if _glints[k].get_meta("big", false) else 1.0)
		_glints[k].scale = Vector3.ONE * s
		var m := _glints[k].material_override as StandardMaterial3D
		m.albedo_color.a = 1.0 - u * u
	_pods_update(dt)
	hud.update(dt)


func _take(b: Bead) -> void:
	b.taken = true
	var v := VALUES[b.kind]
	_got += v
	if b.id >= 0 and not b.dyn:
		_taken_ids[b.id] = true
		SaveGame.level_set(Game.save_data, SAVE_KEY, _taken_ids.keys())
	hud.set_count(_got, _total, true)
	_streak = mini(_streak + 1, 14)
	_streak_t = 1.4
	var big := b.kind >= 3
	if big and _snd_big != null:
		_snd_big.play()
	elif _snd != null:
		_snd.pitch_scale = 1.0 + 0.045 * _streak + 0.04 * b.kind
		_snd.play()
	var P := Game.player
	_glint(Vector3(P.x, P.y + 1.0, P.z), COLS[b.kind], big)


# ---------------------------------------------------------------- the bad dreams' drops

## a bad dream popped at `at`: its beads spring out of it (value: made of the fewest beads)
func drop(at: Vector3, value: int) -> void:
	var left := value
	var k := VALUES.size() - 1
	while left > 0 and not _dyn_free.is_empty():
		while k > 0 and VALUES[k] > left:
			k -= 1
		var i: int = _dyn_free.pop_back()
		var b := beads[i]
		b.id = i
		b.kind = k
		b.taken = false
		b.pull = 0.0
		b.at = at + Vector3(0.0, 0.6, 0.0)
		var a := randf() * TAU
		b.vel = Vector3(sin(a) * randf_range(1.5, 3.0), randf_range(5.0, 7.0), cos(a) * randf_range(1.5, 3.0))
		_mm.set_instance_color(i, COLS[k].srgb_to_linear())
		left -= VALUES[k]


func _fly(b: Bead, dt: float) -> void:
	if b.vel == Vector3.ZERO:
		return
	b.vel.y -= 22.0 * dt
	b.at += b.vel * dt
	var gy := lv.ground.ground_y(b.at.x, b.at.z) + LIFT
	if b.at.y < gy and b.vel.y < 0.0:
		b.at.y = gy
		b.vel = Vector3.ZERO if b.vel.length() < 3.0 else Vector3(b.vel.x * 0.4, -b.vel.y * 0.35, b.vel.z * 0.4)


# ---------------------------------------------------------------- the count on screen

class Counter:
	extends CanvasLayer
	const SHOW := 3.0
	var _box: HBoxContainer
	var _gem: Label
	var _num: Label
	var _of: Label
	var _show_t := 0.0
	var _pop := 0.0

	func _init() -> void:
		layer = 5
		name = "DhCounter"
		_box = HBoxContainer.new()
		_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_box.offset_left = -330.0
		_box.offset_right = -36.0
		_box.offset_top = 82.0      # (under the HUD's CASH box, which has this corner: the two used to draw over each other)
		_box.alignment = BoxContainer.ALIGNMENT_END
		_box.add_theme_constant_override("separation", 10)
		_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_box)
		var f := CrtTheme.font(&"raj700")
		_gem = _label(f, 36, Color("ff9ad8"))
		_gem.text = "◆"
		_num = _label(f, 42, Color(1.0, 0.95, 0.85))
		_of = _label(f, 26, Color(1.0, 0.85, 0.7, 0.85))
		_box.add_child(_gem)
		_box.add_child(_num)
		_box.add_child(_of)
		_box.modulate.a = 0.0

	func _label(f: Font, size: int, col: Color) -> Label:
		var l := Label.new()
		l.add_theme_font_override("font", f)
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_color_override("font_color", col)
		l.add_theme_color_override("font_outline_color", Color(0.22, 0.06, 0.2))
		l.add_theme_constant_override("outline_size", 9)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return l

	func set_count(n: int, total: int, show: bool) -> void:
		_num.text = str(n)
		_of.text = "/ %d" % total
		if show:
			_show_t = SHOW
			_pop = 1.0

	func update(dt: float) -> void:
		_show_t = maxf(0.0, _show_t - dt)
		_pop = maxf(0.0, _pop - dt * 3.5)
		var want := 1.0 if _show_t > 0.0 else 0.0
		_box.modulate.a = move_toward(_box.modulate.a, want, dt / 0.5)
		var s := 1.0 + 0.3 * _pop * _pop
		_box.pivot_offset = _box.size * Vector2(1.0, 0.5)
		_box.scale = Vector2(s, s)
		var hue := fmod(Time.get_ticks_msec() * 0.0002, 1.0)
		_gem.modulate = Color.from_hsv(hue, 0.35, 1.0).lerp(Color(1.6, 1.5, 1.6), _pop)
