class_name SwCrystals
extends Node3D
## The swamp's DORBATELEPHINIUM (levels/swamp/swamp_level.gd): ore you break, crystals you pick up, the count the villages trade for.
## An ore is a lump of dark slate with magenta crystal growing out of it and a small magenta light. It is a combat Target that cannot be hurt (data.impervious): every bullet, blast
## or punch that lands is counted by on_hit, it shakes and sheds glittering chips, and at HP it bursts and throws out one big crystal. A crystal bobs and turns where it lands (on the
## water it floats), is pulled in when you come close and taken when you touch it. A Crystal-back spills the ones off its back the same way (drop()).
## Saves: story flags swOre_<id> (broken) and swCry_<id> (picked up). A crystal knocked out and not taken is lying there again next time. The count is the crystals taken minus what
## the villages were paid (swPaid_<village>, SwampLevel.PRICES).
## Magenta is the crystals' alone in this level: nothing else glows that colour.
## DEPOSITS (2026-11-29, with the swamp grown to Tabora's size): an ore can hold several crystals (ORES' fifth column). A big one is bigger, takes more breaking, throws its crystals out
## in a fountain, and a glow stands over it in the mist (sw_beacon.gdshader) so you can pick it out from far off. Its crystals are <id>, <id>_2, <id>_3... Taking them in a run lifts
## the chime a step each time. When a site's last guard dies, its deposit rings and swells (site_clear).

const HP := 70.0                 # a pistol clip, a few shotgun blasts, or a punch combo and a bit
const MAGENTA := Color(1.0, 0.24, 0.78)
const PULL_R := 6.5             # (4 until 2026-11-29: a fountain of five spreads wide, and walking round collecting each felt like chores)
const TAKE_R := 1.35
const HP_MORE := 32.0           # each crystal past the first adds this much breaking
const CHAIN_T := 1.4            # taken within this of the last: the chime goes a step up

class Ore:
	var id := ""
	var n := 1                     # crystals in it
	var size := 1.0
	var beacon: MeshInstance3D
	var pulse := 0.0
	var pos := Vector3.ZERO
	var root: Node3D
	var target: Target
	var light: OmniLight3D
	var solid: World.Solid          # what stops you walking through it: gone when it breaks
	var dmg := 0.0
	var shake := 0.0
	var broken := false

class Crystal:
	var id := ""
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var node: Node3D
	var flying := false
	var spin := 0.0
	var t := 0.0
	var taken := false
	var rest_y := 0.0
	var pull := 0.0

var lv: SwampLevel
var ores: Array[Ore] = []
var crystals: Array[Crystal] = []
var hud: SwCounter
var _rock_mesh: ArrayMesh
var _spike_mesh: ArrayMesh
var _gem_mesh: ArrayMesh
var _glow_mat: ShaderMaterial
var _rock_mat: ShaderMaterial
var _chips: GPUParticles3D
var _rng := RandomNumberGenerator.new()
var _beacon_mat: ShaderMaterial
var _beacon_mesh: QuadMesh
var _chain := 0
var _chain_t := 0.0


func _init(level: SwampLevel) -> void:
	lv = level
	name = "Crystals"
	_rng.seed = 2207


func build(list: Array) -> void:
	_meshes()
	_chips = _chip_particles()
	add_child(_chips)
	hud = SwCounter.new()
	add_child(hud)
	_beacon_mat = lv.shader_mat("res://levels/swamp/sw_beacon.gdshader", {})
	_beacon_mesh = QuadMesh.new()
	_beacon_mesh.size = Vector2(1.0, 1.0)
	_beacon_mesh.center_offset = Vector3(0.0, 0.5, 0.0)
	for d: Array in list:
		_ore(String(d[0]), Vector3(d[1], d[2], d[3]), int(d[4]) if d.size() > 4 else 1)
	hud.set_count(count(), false)


static func flag(k: String) -> bool:
	return Game.story_get(k)


## the crystals an ore holds: its own id, then <id>_2, <id>_3...
static func ids_of(id: String, n: int) -> Array[String]:
	var out: Array[String] = [id]
	for k in range(2, n + 1):
		out.append("%s_%d" % [id, k])
	return out


## every crystal of this ore (or of this one dropped crystal) is taken
func all_taken(id: String) -> bool:
	for o: Ore in ores:
		if o.id == id:
			for c: String in ids_of(id, o.n):
				if not flag("swCry_" + c):
					return false
			return true
	return flag("swCry_" + id)


## one of these ores has been hit (a site wakes when you start on its deposit)
func struck(ids: Array) -> bool:
	for o: Ore in ores:
		if o.dmg > 0.0 and ids.has(o.id):
			return true
	return false


## a site's last guard is down: its deposits ring and swell
func site_clear(ids: Array, at: Vector3) -> void:
	var any := false
	for o: Ore in ores:
		if not ids.has(o.id) or o.broken or o.root == null:
			continue
		any = true
		o.pulse = 1.0
		_burst(o.pos + Vector3(0.0, 1.0 * o.size, 0.0), 40)
		Game.sfx.play_at("chime", o.pos.x, o.pos.y + 1.0, o.pos.z, {"range": 60.0, "gain": 0.9})
		if Game.fx != null:
			Game.fx.ripple(o.pos.x, maxf(o.pos.y, SwGround.WATER_Y), o.pos.z, 5.0 * o.size, 1.2, 0.35)
	if not any:
		Game.sfx.play_at("chime", at.x, at.y + 1.0, at.z, {"range": 60.0, "gain": 0.6})


## crystals in hand: taken minus paid
func count() -> int:
	var n := 0
	for k: String in (Game.save_data.get("story", {}) as Dictionary):
		if k.begins_with("swCry_"):
			n += 1
	for v: String in SwampLevel.PRICES:
		if flag("swPaid_" + v):
			n -= int(SwampLevel.PRICES[v])
	return n


# ---- the models (made once) ----------------------------------------------------------------------------------------------------------------------------------------------

## a crystal: a long hexagonal prism with a pointed end, pale at the tip
static func spike(r: float, h: float) -> PlantBuild.Geo:
	var prof := PackedVector2Array([Vector2(r * 0.85, -0.2), Vector2(r, 0.0), Vector2(r, h), Vector2(0.0, h + r * 1.6)])
	var cols := PackedInt32Array([0x7a1462, 0xc42a9e, 0xff5ad8, 0xffd6f4])
	return PlantBuild.lathe(prof, cols, 6)


func _meshes() -> void:
	var rock := PlantBuild.blob(0.85, Vector3(1.25, 0.62, 1.1), 0.38, 0x1d1a24, 0x3c3646, 3.0, 12, 8)
	_rock_mesh = rock.mesh()
	var sp := PlantBuild.Geo.new()
	var dirs := [[0.0, 0.0, 1.0, 0.16, 1.05], [0.7, 0.4, 0.9, 0.11, 0.75], [-0.6, 0.2, 0.85, 0.12, 0.85], [0.2, -0.7, 0.8, 0.09, 0.6], [-0.3, -0.5, 0.95, 0.1, 0.7], [0.9, -0.2, 0.55, 0.07, 0.45]]
	for d: Array in dirs:
		var up := Vector3(d[0], d[2], d[1]).normalized()
		var b := Basis(Quaternion(Vector3.UP, up))
		sp.merge(spike(d[3], d[4]), Transform3D(b, Vector3(d[0] * 0.35, 0.28, d[1] * 0.3)))
	_spike_mesh = sp.mesh()
	var gem := PlantBuild.Geo.new()
	gem.merge(spike(0.13, 0.42), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.2, 0.0)))
	gem.merge(spike(0.08, 0.24), Transform3D(Basis(Vector3.FORWARD, 0.5), Vector3(0.1, -0.22, 0.0)))
	gem.merge(spike(0.07, 0.2), Transform3D(Basis(Vector3.FORWARD, -0.6) * Basis(Vector3.UP, 1.0), Vector3(-0.09, -0.2, 0.03)))
	_gem_mesh = gem.mesh()
	_glow_mat = lv.shader_mat("res://levels/jungle_test/jungle_glow.gdshader", {"sway": 0.0, "energy": 3.4, "pulse": 0.3, "speed": 1.6})
	_rock_mat = lv.shader_mat("res://levels/jungle_test/jungle_bark.gdshader", {"noise_tex": lv.noise, "noise_nrm": lv.noise_nrm, "scale": 0.6, "stretch": 1.0, "bump": 1.8, "moss": 0.5,
		"moss_low": 0.4, "moss_color": Color(0.07, 0.15, 0.13), "vein_color": Color(1.0, 0.3, 0.85), "vein": 1.2})


func _chip_particles() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 64
	p.lifetime = 0.9
	p.one_shot = true      # (2026-11-29: it was false, so after any hit or break it went on spraying chips for ever)
	p.emitting = false
	p.explosiveness = 1.0
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-6, -3, -6), Vector3(12, 8, 12))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 70.0
	pm.initial_velocity_min = 2.5
	pm.initial_velocity_max = 6.0
	pm.gravity = Vector3(0.0, -12.0, 0.0)
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	pm.color = Color(2.4, 0.6, 1.9)
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	p.process_material = pm
	var q := PrismMesh.new()
	q.size = Vector3(0.06, 0.1, 0.06)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


func _burst(at: Vector3, n: int) -> void:
	_chips.global_position = at
	_chips.amount_ratio = clampf(n / 64.0, 0.05, 1.0)
	_chips.restart()
	_chips.emitting = true


# ---- ore ---------------------------------------------------------------------------------------------------------------------------------------------------------------------

func _ore(id: String, at: Vector3, n: int = 1) -> void:
	var o := Ore.new()
	o.id = id
	o.n = maxi(1, n)
	o.size = minf(2.4, 1.0 + 0.3 * (o.n - 1))
	var gy := lv.ground.ground_y(at.x, at.z)
	o.pos = Vector3(at.x, maxf(gy, at.y) if at.y > -50.0 else gy, at.z)
	ores.append(o)
	if flag("swOre_" + id):
		o.broken = true
		var k := 0
		for c: String in ids_of(id, o.n):      # (broken last time and not all picked up: they lie round it)
			if not flag("swCry_" + c):
				var a := TAU * k / o.n
				_spawn(c, o.pos + Vector3(sin(a) * 1.4 * o.size, 0.6, cos(a) * 1.4 * o.size), Vector3.ZERO)
			k += 1
		return
	o.root = Node3D.new()
	o.root.name = "Ore_" + id
	o.root.position = o.pos
	o.root.rotation.y = _rng.randf() * TAU
	add_child(o.root)
	var body := Node3D.new()      # (scaled with the deposit's size; the light and the glow are not)
	body.scale = Vector3.ONE * o.size
	o.root.add_child(body)
	var rk := MeshInstance3D.new()
	rk.mesh = _rock_mesh
	rk.material_override = _rock_mat
	rk.position.y = 0.15
	body.add_child(rk)
	var sp := MeshInstance3D.new()
	sp.mesh = _spike_mesh
	sp.material_override = _glow_mat
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(sp)
	for k in mini(o.n - 1, 4):      # a big one: more clusters breaking out round the first
		var a := TAU * k / maxf(1.0, mini(o.n - 1, 4)) + 0.6
		var sp2 := MeshInstance3D.new()
		sp2.mesh = _spike_mesh
		sp2.material_override = _glow_mat
		sp2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp2.transform = Transform3D(Basis(Vector3(cos(a), 0.0, -sin(a)), 0.55) * Basis(Vector3.UP, a * 2.0).scaled(Vector3.ONE * 0.7), Vector3(sin(a) * 0.55, 0.05, cos(a) * 0.55))
		body.add_child(sp2)
	o.light = OmniLight3D.new()
	o.light.position = Vector3(0.0, 1.1 * o.size, 0.0)
	o.light.light_color = MAGENTA
	o.light.light_energy = 1.6 + 0.3 * (o.n - 1)
	o.light.omni_range = 5.5 * sqrt(o.size)
	o.light.omni_attenuation = 1.4
	o.root.add_child(o.light)
	if o.n >= 3:
		o.beacon = MeshInstance3D.new()
		o.beacon.mesh = _beacon_mesh
		o.beacon.material_override = _beacon_mat.duplicate()
		o.beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.beacon.extra_cull_margin = 4.0
		o.beacon.scale = Vector3(2.2 + 0.4 * o.n, 14.0 + 2.0 * o.n, 1.0)
		o.beacon.position.y = 0.4
		o.root.add_child(o.beacon)
	o.solid = lv.world.add({"kind": "disc", "cx": o.pos.x, "cz": o.pos.z, "r": 0.85 * o.size, "bottom": o.pos.y - 1.0, "top": o.pos.y + 0.9 * o.size, "tag": "wall"})
	var hp := HP + HP_MORE * (o.n - 1)
	var tgt := Target.new(7100 + ores.size(), o.pos.x, o.pos.z, o.pos.y, {"r": 1.0 * o.size, "h": 1.5 * o.size, "max": hp, "hp": hp})
	tgt.data["impervious"] = true
	tgt.data["on_hit"] = func(_pt: Variant, _from: Variant, amt: float) -> void:
		_hit(o, amt)
	o.target = tgt


func _hit(o: Ore, amt: float) -> void:
	if o.broken:
		return
	o.dmg += amt
	o.shake = 1.0
	_burst(o.pos + Vector3(0.0, 0.9, 0.0), 10)
	Game.sfx.play_at("boltHit", o.pos.x, o.pos.y + 0.8, o.pos.z, {"range": 35.0})
	if o.dmg >= HP + HP_MORE * (o.n - 1):
		_break(o)


func _break(o: Ore) -> void:
	o.broken = true
	o.target.dead = true
	Game.combat.targets.erase(o.target)
	o.root.queue_free()
	o.root = null
	if o.solid != null:      # (2026-11-29: it was left standing, an invisible wall where the deposit had been)
		lv.world.remove(o.solid)
		o.solid = null
	_burst(o.pos + Vector3(0.0, 0.7, 0.0), 64)
	Game.sfx.play_at("shieldBreak", o.pos.x, o.pos.y + 0.8, o.pos.z, {"range": 50.0})
	if Game.fx != null:
		Game.fx.shake = maxf(Game.fx.shake, 0.12 + 0.05 * o.n)
	Game.story_set("swOre_" + o.id)
	var a0 := _rng.randf() * TAU
	var k := 0
	for c: String in ids_of(o.id, o.n):      # a fountain: one goes up and out, the rest round it
		var a := a0 + TAU * k / o.n + _rng.randf_range(-0.3, 0.3)
		var out := 1.6 if o.n == 1 else _rng.randf_range(2.2, 3.6)
		_spawn(c, o.pos + Vector3.UP * (0.9 * o.size), Vector3(sin(a) * out, _rng.randf_range(6.0, 8.5), cos(a) * out))
		k += 1


## a Crystal-back's crystal (or any other): thrown out at `at`
func drop(id: String, at: Vector3) -> void:
	if flag("swCry_" + id):
		return
	Game.story_set("swOre_" + id)
	var a := _rng.randf() * TAU
	_spawn(id, at, Vector3(sin(a) * 2.0, 8.0, cos(a) * 2.0))


# ---- crystals ------------------------------------------------------------------------------------------------------------------------------------------------------------

func _spawn(id: String, at: Vector3, vel: Vector3) -> void:
	for c: Crystal in crystals:
		if c.id == id and not c.taken:
			return
	var c := Crystal.new()
	c.id = id
	c.pos = at
	c.vel = vel
	c.flying = vel.length() > 0.01
	c.rest_y = _rest_y(at)
	if not c.flying:
		c.pos.y = c.rest_y
	c.node = Node3D.new()
	c.node.name = "Crystal_" + id
	add_child(c.node)
	var mi := MeshInstance3D.new()
	mi.mesh = _gem_mesh
	mi.material_override = _glow_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * 1.5
	c.node.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = MAGENTA
	l.light_energy = 1.2
	l.omni_range = 3.5
	l.position.y = 0.2
	c.node.add_child(l)
	c.node.position = c.pos
	crystals.append(c)


## where a crystal comes to rest: on the floor, or floating on the water
func _rest_y(at: Vector3) -> float:
	var g := lv.ground.ground_y(at.x, at.z)
	return maxf(g, SwGround.WATER_Y) + 0.65


func update(dt: float) -> void:
	for o: Ore in ores:      # (Combat rebuilds its list between levels: the ore joins it once play is on)
		if o.target != null and not o.broken and Game.combat != null and not Game.combat.targets.has(o.target):
			Game.combat.targets.append(o.target)
	_chain_t -= dt
	for o: Ore in ores:
		if o.root == null:
			continue
		if o.shake > 0.0 or o.pulse > 0.0:
			o.shake = maxf(0.0, o.shake - dt * 5.0)
			o.pulse = maxf(0.0, o.pulse - dt * 0.45)
			var k := o.shake * 0.06
			o.root.position = o.pos + Vector3(_rng.randf_range(-k, k), 0.0, _rng.randf_range(-k, k))
			o.light.light_energy = 1.6 + 0.3 * (o.n - 1) + o.shake * 2.0 + o.pulse * 4.0
			if o.beacon != null:
				(o.beacon.material_override as ShaderMaterial).set_shader_parameter(&"pulse", o.pulse)
	var P := Game.player
	var pp := Vector3(P.x, P.y + 0.9, P.z)
	for c: Crystal in crystals:
		if c.taken:
			continue
		c.t += dt
		if c.flying:
			c.vel.y -= 18.0 * dt
			c.pos += c.vel * dt
			c.rest_y = _rest_y(c.pos)
			if c.vel.y < 0.0 and c.pos.y <= c.rest_y:
				c.pos.y = c.rest_y
				c.flying = false
				_burst(c.pos, 8)
		else:
			var d := pp.distance_to(c.pos)
			if d < PULL_R and c.t > 0.5:      # pulled in, faster the closer it gets
				c.pull = minf(1.0, c.pull + dt * 2.5)
				c.pos = c.pos.move_toward(pp, dt * lerpf(18.0, 5.0, d / PULL_R) * (0.4 + 0.6 * c.pull))
			else:
				c.pos.y = move_toward(c.pos.y, c.rest_y + 0.12 * sin(c.t * 2.2), dt * 2.0)
			if d < TAKE_R and c.t > 0.5:
				_take(c)
				continue
		c.spin += dt * (2.2 if not c.flying else 9.0)
		c.node.position = c.pos
		c.node.rotation = Vector3(0.25 * sin(c.t * 1.3), c.spin, 0.0)
	hud.update(dt)


func _take(c: Crystal) -> void:
	c.taken = true
	c.node.queue_free()
	Game.story_set("swCry_" + c.id)
	_chain = _chain + 1 if _chain_t > 0.0 else 0
	_chain_t = CHAIN_T
	Game.sfx.play("pickup")
	Game.sfx.play("chime", {"gain": 0.6, "rate": pow(2.0, minf(_chain, 9) * 2.0 / 12.0)})      # (a whole tone up for each one in the run)
	_burst(c.pos, 24)
	hud.set_count(count(), true)
