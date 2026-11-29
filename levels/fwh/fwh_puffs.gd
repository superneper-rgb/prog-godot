class_name FwhPuffs
extends RefCounted
## FOINT WAREHOUSE (slice): soft fire, smoke and steam for the launch cannons, in one ring of billboards (fwh_puff.gdshader does each one's whole life). The game's own particles are for fights up close; a
## gun eight metres across needs bigger, softer ones.

const N := 320

var mm := MultiMesh.new()
var now := 0.0
var _mat := ShaderMaterial.new()
var _i := 0


func _init(parent: Node3D) -> void:
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.03
	fn.fractal_octaves = 4
	fn.seed = 12
	var im := fn.get_seamless_image(128, 128)
	im.generate_mipmaps()
	_mat.shader = preload("res://levels/fwh/fwh_puff.gdshader")
	_mat.set_shader_parameter(&"noise", ImageTexture.create_from_image(im))
	_mat.render_priority = 4
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = N
	for i in N:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3(0.01, 0.0, 0.0), Vector3(-100.0, 0.0, 1.0)), Vector3.ZERO))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Puffs"
	mi.multimesh = mm
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-300, -50, -300), Vector3(600, 300, 600))
	parent.add_child(mi)


func update(dt: float) -> void:
	now += dt
	_mat.set_shader_parameter(&"now", now)


## One puff. col.a: how thick. add: 0 smoke .. 1 fire (it only brightens). s0 -> s1: how wide it is born and how wide it dies.
func puff(p: Vector3, v: Vector3, life: float, s0: float, s1: float, col: Color, add: float = 0.0, rise: float = 0.0, drag: float = 1.6, late: float = 0.0) -> void:
	mm.set_instance_transform(_i, Transform3D(Basis(v, Vector3(life, s0, s1), Vector3(now + late, rise, drag)), p))
	mm.set_instance_color(_i, col)
	mm.set_instance_custom_data(_i, Color(add, 0.0, 0.0, 0.0))
	_i = (_i + 1) % N


static func _j(k: float) -> Vector3:
	return Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 2.0 * k


## A launch cannon's muzzle at m, firing along d.
func gun(m: Vector3, d: Vector3) -> void:
	puff(m + d * 1.2, d * 4.0, 0.14, 5.0, 7.5, Color(3.4, 2.5, 1.4, 1.0), 1.0)
	for k in 5:
		puff(m + d * (1.0 + 1.5 * float(k)) + _j(0.5), d * (10.0 + 7.0 * float(k)), randf_range(0.2, 0.34), 3.4 - 0.4 * float(k), 5.0, Color(2.6, 1.25, 0.38, 1.0), 1.0, 0.0, 2.6)
	for k in 9:
		puff(m + d * 0.6 + _j(0.9), d * randf_range(6.0, 20.0) + _j(5.5), randf_range(0.3, 0.6), randf_range(1.6, 2.6), randf_range(2.8, 4.2), Color(1.7, 0.62, 0.16, 0.9), 1.0, 0.4, 2.2)
	for k in 16:
		puff(m + d * randf_range(0.0, 3.0) + _j(0.8), d * randf_range(3.0, 16.0) + _j(3.4), randf_range(1.6, 3.2), randf_range(1.8, 2.6), randf_range(4.2, 6.8), Color(0.15, 0.12, 0.17, 0.5), 0.0, randf_range(0.4, 1.2), 1.5, randf_range(0.03, 0.16))


## The breech's valves after a shot (inside): steam.
func vent(p: Vector3, d: Vector3) -> void:
	for k in 9:
		puff(p + _j(0.6), d * randf_range(2.0, 6.5) + _j(1.6), randf_range(0.7, 1.4), randf_range(0.5, 0.8), randf_range(1.5, 2.4), Color(0.62, 0.52, 0.42, 0.3), 0.0, 0.7, 2.0, randf_range(0.0, 0.1))


## Behind a parcel in flight, from a to b: fire close on its tail, thin smoke left hanging.
func trail(a: Vector3, b: Vector3, t: float) -> void:
	for k in 2:
		puff(a.lerp(b, 0.5 * float(k)) + _j(0.2), _j(0.8), 0.2, 2.0, 0.6, Color(1.9, 0.85, 0.28, 0.85 * clampf(1.6 - t, 0.0, 1.0)), 1.0, 0.0, 1.0)
	if randf() < 0.45:
		puff(b + _j(0.3), _j(0.5), randf_range(0.9, 1.5), 1.0, 2.8, Color(0.2, 0.16, 0.22, 0.3), 0.0, 0.5, 1.0)
