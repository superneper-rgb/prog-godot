class_name FwhOutside
extends RefCounted
## FOINT WAREHOUSE (slice): the outside. FOINT CITY round the plant at night (a ring of towers with strip windows and red beacons, one MultiMesh), the sky dome, and the rain: the hub's
## (levels/shaders/rain.gdshader over a RainCover), so drops stop on the roof and never fall indoors. From the 11-23 level's fw_outside.gd.

const TOWER := preload("res://levels/fwh/fwh_tower.gdshader")
const RAIN := preload("res://levels/shaders/rain.gdshader")
const SPLASH := preload("res://levels/shaders/rain_splash.gdshader")
const SKY := preload("res://levels/fwh/fwh_sky.gdshader")
const GROUND := preload("res://levels/fwh/fwh_ground.gdshader")

var level: Node3D
var world: World
var cover: RainCover
var rain: MeshInstance3D
var splash: MeshInstance3D
var rain_sound: AudioStreamPlayer
var ground_mi: MeshInstance3D
var _beacons: MultiMeshInstance3D


func _init(p_level: Node3D, w: World) -> void:
	level = p_level
	world = w


## The city: `n` towers between radius r0 and r1 round `centre` (none inside `keep`, a rectangle x0, z0, x1, z1 the plant stands in).
func city(centre: Vector3, r0: float, r1: float, n: int, keep: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4410
	var xforms: Array[Transform3D] = []
	var tops: Array[Vector3] = []
	var tries := 0
	while xforms.size() < n and tries < n * 20:
		tries += 1
		var a := rng.randf() * TAU
		var r := sqrt(lerpf(r0 * r0, r1 * r1, rng.randf()))
		var p := centre + Vector3(sin(a) * r, 0.0, cos(a) * r)
		if keep.has_point(Vector2(p.x, p.z)):
			continue
		var w := rng.randf_range(14.0, 34.0)
		var d := rng.randf_range(14.0, 34.0)
		var h := rng.randf_range(60.0, 260.0) * (1.25 if r > (r0 + r1) * 0.5 else 1.0)
		var base := -40.0
		var b := Basis(Vector3.UP, rng.randf() * 0.4 - 0.2).scaled(Vector3(w, h, d))
		xforms.append(Transform3D(b, Vector3(p.x, base + h * 0.5, p.z)))
		tops.append(Vector3(p.x, base + h + 1.0, p.z))
		if rng.randf() < 0.45:      # a setback crown on the taller ones
			var h2 := h * rng.randf_range(0.12, 0.3)
			xforms.append(Transform3D(Basis(Vector3.UP, b.get_euler().y).scaled(Vector3(w * 0.6, h2, d * 0.6)), Vector3(p.x, base + h + h2 * 0.5, p.z)))
			tops[-1] = Vector3(p.x, base + h + h2 + 1.0, p.z)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = BoxMesh.new()
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mat := ShaderMaterial.new()
	mat.shader = TOWER
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "FointCity"
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(mmi)
	# red beacons on the tops
	var bm := MultiMesh.new()
	bm.transform_format = MultiMesh.TRANSFORM_3D
	var sph := SphereMesh.new()
	sph.radius = 1.1
	sph.height = 2.2
	sph.radial_segments = 8
	sph.rings = 4
	bm.mesh = sph
	bm.instance_count = tops.size()
	for i in tops.size():
		bm.set_instance_transform(i, Transform3D(Basis.IDENTITY, tops[i]))
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color(1.0, 0.12, 0.08)
	red.disable_fog = true
	_beacons = MultiMeshInstance3D.new()
	_beacons.name = "FointBeacons"
	_beacons.multimesh = bm
	_beacons.material_override = red
	_beacons.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(_beacons)


## The streets the towers stand in, and the mist over them.
func ground(y: float) -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(2300.0, 2300.0)
	var m := ShaderMaterial.new()
	m.shader = GROUND
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	mi.mesh = pm
	mi.material_override = m
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(mi)
	ground_mi = mi


## The sky: a dome round everything.
func sky() -> MeshInstance3D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.012
	n.fractal_octaves = 5
	n.seed = 88
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.noise = n
	t.generate_mipmaps = true
	var sp := SphereMesh.new()
	sp.radius = 1150.0
	sp.height = 2300.0
	sp.radial_segments = 32
	sp.rings = 16
	var m := ShaderMaterial.new()
	m.shader = SKY
	m.set_shader_parameter(&"noise_tex", t)
	m.render_priority = -100
	var mi := MeshInstance3D.new()
	mi.name = "Sky"
	mi.mesh = sp
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 16384.0
	level.add_child(mi)
	return mi


## The rain round the camera (n drops), stopping on whatever solid is topmost.
func build_rain(n: int = 1500) -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	v.resize(n * 4)
	uv.resize(n * 4)
	idx.resize(n * 6)
	var r := RandomNumberGenerator.new()
	r.seed = 9182
	for i in n:
		var p := Vector3(r.randf() * 40.0, r.randf() * 28.0, r.randf() * 40.0)
		for c in 4:
			v[i * 4 + c] = p
		uv[i * 4] = Vector2(0.0, 0.0)
		uv[i * 4 + 1] = Vector2(1.0, 0.0)
		uv[i * 4 + 2] = Vector2(1.0, 1.0)
		uv[i * 4 + 3] = Vector2(0.0, 1.0)
		var o := i * 6
		idx[o] = i * 4
		idx[o + 1] = i * 4 + 1
		idx[o + 2] = i * 4 + 2
		idx[o + 3] = i * 4
		idx[o + 4] = i * 4 + 2
		idx[o + 5] = i * 4 + 3
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	cover = RainCover.new(world)
	var rm := ShaderMaterial.new()
	rm.shader = RAIN
	rm.set_shader_parameter(&"cover", cover.tex)
	rm.set_shader_parameter(&"opacity", 0.34)
	rm.set_shader_parameter(&"slant", -0.06)
	rm.set_shader_parameter(&"drift", 0.06)
	m.surface_set_material(0, rm)
	rain = MeshInstance3D.new()
	rain.name = "Rain"
	rain.mesh = m
	rain.extra_cull_margin = 16384.0
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(rain)
	var sn := maxi(n / 10, 150)
	var sv := PackedVector3Array()
	var suv := PackedVector2Array()
	sv.resize(sn * 6)
	suv.resize(sn * 6)
	var corners: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for i in sn:
		for c in 6:
			sv[i * 6 + c] = Vector3(float(i) * 0.173 + 3.0, 0.0, 0.0)
			suv[i * 6 + c] = corners[c]
	var sarr: Array = []
	sarr.resize(Mesh.ARRAY_MAX)
	sarr[Mesh.ARRAY_VERTEX] = sv
	sarr[Mesh.ARRAY_TEX_UV] = suv
	var smesh := ArrayMesh.new()
	smesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sarr)
	var sm := ShaderMaterial.new()
	sm.shader = SPLASH
	sm.set_shader_parameter(&"cover", cover.tex)
	sm.set_shader_parameter(&"opacity", 0.2)
	smesh.surface_set_material(0, sm)
	splash = MeshInstance3D.new()
	splash.name = "RainSplashes"
	splash.mesh = smesh
	splash.extra_cull_margin = 16384.0
	splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(splash)
	rain_sound = AudioStreamPlayer.new()
	var st: AudioStream = load("res://assets/sfx/city-rain.mp3")
	if st is AudioStreamMP3:
		(st as AudioStreamMP3).loop = true
	rain_sound.stream = st
	rain_sound.volume_db = -60.0
	rain_sound.bus = &"Master"
	level.add_child(rain_sound)


## Each frame, with the camera placed: the rain's cover follows it, and the rain's sound is loud outside and a drum on the roof from inside.
func update(cam: Vector3, outside: float, dt: float) -> void:
	if cover != null:
		cover.update(cam)
	if rain_sound != null:
		if not rain_sound.playing:
			rain_sound.play()
		var want := lerpf(-30.0, -9.0, outside)
		rain_sound.volume_db = move_toward(rain_sound.volume_db, want, dt * 30.0)
